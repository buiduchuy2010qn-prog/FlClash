use std::io;
use std::net::{IpAddr, Ipv4Addr, Ipv6Addr, SocketAddr, SocketAddrV4, SocketAddrV6};

use serde_json::Value;
use tokio::io::{AsyncRead, AsyncReadExt, AsyncWrite, AsyncWriteExt};
use tokio::net::{TcpStream, UdpSocket};
use tokio::time::{Duration, timeout};

const SOCKS_VERSION: u8 = 5;
const AUTH_NONE: u8 = 0;
const AUTH_USER_PASS: u8 = 2;
const AUTH_VERSION: u8 = 1;
const CMD_CONNECT: u8 = 1;
const CMD_UDP_ASSOCIATE: u8 = 3;
const ATYP_IPV4: u8 = 1;
const ATYP_DOMAIN: u8 = 3;
const ATYP_IPV6: u8 = 4;
const DEFAULT_TETHER_MTU: u32 = 1400;
const IO_TIMEOUT: Duration = Duration::from_secs(5);

#[derive(Clone, Debug, PartialEq, Eq)]
pub struct TetherTunConfig {
    pub mtu: u32,
    pub allow_quic: bool,
}

impl Default for TetherTunConfig {
    fn default() -> Self {
        Self {
            mtu: DEFAULT_TETHER_MTU,
            allow_quic: false,
        }
    }
}

pub fn parse_tether_options(raw: &str) -> Result<TetherTunConfig, String> {
    let trimmed = raw.trim();
    if trimmed.is_empty() {
        return Ok(TetherTunConfig::default());
    }
    let parsed: Value =
        serde_json::from_str(trimmed).map_err(|e| format!("invalid tether options JSON: {e}"))?;
    let Some(obj) = parsed.as_object() else {
        return Err("tether options must be a JSON object".to_string());
    };
    let mut cfg = TetherTunConfig::default();
    if let Some(mtu) = obj.get("mtu").and_then(Value::as_u64) {
        cfg.mtu = (mtu as u32).clamp(1280, 65_535);
    }
    if let Some(allow_quic) = obj.get("allow-quic").and_then(Value::as_bool) {
        cfg.allow_quic = allow_quic;
    } else if let Some(allow_quic) = obj.get("allowQuic").and_then(Value::as_bool) {
        cfg.allow_quic = allow_quic;
    }
    Ok(cfg)
}

pub fn parse_credential(raw: &str) -> Option<(String, String)> {
    let trimmed = raw.trim();
    let (user, pass) = trimmed.split_once(':')?;
    if user.is_empty() || pass.is_empty() || user.len() > 255 || pass.len() > 255 {
        return None;
    }
    Some((user.to_string(), pass.to_string()))
}

pub fn is_blocked_quic_port(allow_quic: bool, is_udp: bool, dst_port: u16) -> bool {
    !allow_quic && is_udp && (dst_port == 443 || dst_port == 853)
}

pub fn encode_socks5_udp_datagram(target: SocketAddr, payload: &[u8]) -> Vec<u8> {
    let mut out = Vec::with_capacity(22 + payload.len());
    out.extend_from_slice(&[0, 0, 0]);
    match target {
        SocketAddr::V4(v4) => {
            out.push(ATYP_IPV4);
            out.extend_from_slice(&v4.ip().octets());
            out.extend_from_slice(&v4.port().to_be_bytes());
        }
        SocketAddr::V6(v6) => {
            out.push(ATYP_IPV6);
            out.extend_from_slice(&v6.ip().octets());
            out.extend_from_slice(&v6.port().to_be_bytes());
        }
    }
    out.extend_from_slice(payload);
    out
}

pub fn decode_socks5_udp_datagram(packet: &[u8]) -> Option<(SocketAddr, &[u8])> {
    if packet.len() < 4 || packet[2] != 0 {
        return None;
    }
    let atyp = packet[3];
    let rest = &packet[4..];
    match atyp {
        ATYP_IPV4 => {
            if rest.len() < 6 {
                return None;
            }
            let ip = Ipv4Addr::new(rest[0], rest[1], rest[2], rest[3]);
            let port = u16::from_be_bytes([rest[4], rest[5]]);
            Some((SocketAddr::V4(SocketAddrV4::new(ip, port)), &rest[6..]))
        }
        ATYP_IPV6 => {
            if rest.len() < 18 {
                return None;
            }
            let mut octets = [0u8; 16];
            octets.copy_from_slice(&rest[..16]);
            let ip = Ipv6Addr::from(octets);
            let port = u16::from_be_bytes([rest[16], rest[17]]);
            Some((
                SocketAddr::V6(SocketAddrV6::new(ip, port, 0, 0)),
                &rest[18..],
            ))
        }
        ATYP_DOMAIN => {
            let domain_len = usize::from(*rest.first()?);
            if rest.len() < 1 + domain_len + 2 {
                return None;
            }
            let host = std::str::from_utf8(&rest[1..1 + domain_len]).ok()?;
            let port = u16::from_be_bytes([rest[1 + domain_len], rest[2 + domain_len]]);
            let addr = host
                .parse::<IpAddr>()
                .map(|ip| SocketAddr::new(ip, port))
                .unwrap_or_else(|_| SocketAddr::V4(SocketAddrV4::new(Ipv4Addr::UNSPECIFIED, port)));
            Some((addr, &rest[3 + domain_len..]))
        }
        _ => None,
    }
}

async fn write_user_pass_auth<S>(io: &mut S, user: &str, pass: &str) -> io::Result<()>
where
    S: AsyncRead + AsyncWrite + Unpin,
{
    let mut buf = Vec::with_capacity(3 + user.len() + pass.len());
    buf.push(AUTH_VERSION);
    buf.push(user.len() as u8);
    buf.extend_from_slice(user.as_bytes());
    buf.push(pass.len() as u8);
    buf.extend_from_slice(pass.as_bytes());
    io.write_all(&buf).await?;
    io.flush().await?;

    let mut reply = [0u8; 2];
    io.read_exact(&mut reply).await?;
    if reply[1] != 0 {
        return Err(io::Error::new(
            io::ErrorKind::PermissionDenied,
            "socks5 credential rejected",
        ));
    }
    Ok(())
}

async fn socks5_handshake<S>(io: &mut S, creds: Option<&(String, String)>) -> io::Result<()>
where
    S: AsyncRead + AsyncWrite + Unpin,
{
    if creds.is_some() {
        io.write_all(&[SOCKS_VERSION, 2, AUTH_NONE, AUTH_USER_PASS])
            .await?;
    } else {
        io.write_all(&[SOCKS_VERSION, 1, AUTH_NONE]).await?;
    }
    io.flush().await?;

    let mut chosen = [0u8; 2];
    io.read_exact(&mut chosen).await?;
    if chosen[0] != SOCKS_VERSION {
        return Err(io::Error::new(
            io::ErrorKind::InvalidData,
            "unexpected socks version",
        ));
    }
    match chosen[1] {
        AUTH_NONE => Ok(()),
        AUTH_USER_PASS => {
            let Some((user, pass)) = creds else {
                return Err(io::Error::new(
                    io::ErrorKind::PermissionDenied,
                    "socks5 requires credentials",
                ));
            };
            write_user_pass_auth(io, user, pass).await
        }
        _ => Err(io::Error::new(
            io::ErrorKind::PermissionDenied,
            "no acceptable socks5 auth method",
        )),
    }
}

fn push_cmd_addr(buf: &mut Vec<u8>, target: SocketAddr) {
    match target {
        SocketAddr::V4(v4) => {
            buf.push(ATYP_IPV4);
            buf.extend_from_slice(&v4.ip().octets());
            buf.extend_from_slice(&v4.port().to_be_bytes());
        }
        SocketAddr::V6(v6) => {
            buf.push(ATYP_IPV6);
            buf.extend_from_slice(&v6.ip().octets());
            buf.extend_from_slice(&v6.port().to_be_bytes());
        }
    }
}

async fn read_socks5_reply<S>(io: &mut S) -> io::Result<SocketAddr>
where
    S: AsyncRead + Unpin,
{
    let mut head = [0u8; 4];
    io.read_exact(&mut head).await?;
    if head[0] != SOCKS_VERSION {
        return Err(io::Error::new(
            io::ErrorKind::InvalidData,
            "invalid socks5 reply version",
        ));
    }
    if head[1] != 0 {
        return Err(io::Error::other(format!(
            "socks5 request failed: rep={}",
            head[1]
        )));
    }
    let ip = match head[3] {
        ATYP_IPV4 => {
            let mut addr = [0u8; 4];
            io.read_exact(&mut addr).await?;
            IpAddr::V4(Ipv4Addr::from(addr))
        }
        ATYP_IPV6 => {
            let mut addr = [0u8; 16];
            io.read_exact(&mut addr).await?;
            IpAddr::V6(Ipv6Addr::from(addr))
        }
        ATYP_DOMAIN => {
            let len = usize::from(io.read_u8().await?);
            let mut discard = vec![0u8; len];
            io.read_exact(&mut discard).await?;
            IpAddr::V4(Ipv4Addr::UNSPECIFIED)
        }
        _ => {
            return Err(io::Error::new(
                io::ErrorKind::InvalidData,
                "unsupported socks5 bind atyp",
            ));
        }
    };
    let mut port_bytes = [0u8; 2];
    io.read_exact(&mut port_bytes).await?;
    Ok(SocketAddr::new(ip, u16::from_be_bytes(port_bytes)))
}

pub async fn socks5_connect(
    socks_addr: SocketAddr,
    target: SocketAddr,
    creds: Option<&(String, String)>,
) -> io::Result<TcpStream> {
    let mut stream = timeout(IO_TIMEOUT, TcpStream::connect(socks_addr))
        .await
        .map_err(|_| io::Error::new(io::ErrorKind::TimedOut, "socks5 connect timeout"))??;
    let _ = stream.set_nodelay(true);
    timeout(IO_TIMEOUT, async {
        socks5_handshake(&mut stream, creds).await?;
        let mut req = Vec::with_capacity(22);
        req.extend_from_slice(&[SOCKS_VERSION, CMD_CONNECT, 0]);
        push_cmd_addr(&mut req, target);
        stream.write_all(&req).await?;
        stream.flush().await?;
        read_socks5_reply(&mut stream).await?;
        Ok::<(), io::Error>(())
    })
    .await
    .map_err(|_| io::Error::new(io::ErrorKind::TimedOut, "socks5 handshake timeout"))??;
    Ok(stream)
}

pub async fn socks5_udp_associate(
    socks_addr: SocketAddr,
    creds: Option<&(String, String)>,
) -> io::Result<(TcpStream, SocketAddr)> {
    let mut stream = timeout(IO_TIMEOUT, TcpStream::connect(socks_addr))
        .await
        .map_err(|_| io::Error::new(io::ErrorKind::TimedOut, "socks5 udp associate timeout"))??;
    let _ = stream.set_nodelay(true);
    let bnd = timeout(IO_TIMEOUT, async {
        socks5_handshake(&mut stream, creds).await?;
        let any_target = match socks_addr {
            SocketAddr::V4(_) => SocketAddr::V4(SocketAddrV4::new(Ipv4Addr::UNSPECIFIED, 0)),
            SocketAddr::V6(_) => SocketAddr::V6(SocketAddrV6::new(Ipv6Addr::UNSPECIFIED, 0, 0, 0)),
        };
        let mut req = Vec::with_capacity(22);
        req.extend_from_slice(&[SOCKS_VERSION, CMD_UDP_ASSOCIATE, 0]);
        push_cmd_addr(&mut req, any_target);
        stream.write_all(&req).await?;
        stream.flush().await?;
        read_socks5_reply(&mut stream).await
    })
    .await
    .map_err(|_| io::Error::new(io::ErrorKind::TimedOut, "socks5 udp handshake timeout"))??;

    let relay_ip = if bnd.ip().is_unspecified() {
        socks_addr.ip()
    } else {
        bnd.ip()
    };
    Ok((stream, SocketAddr::new(relay_ip, bnd.port())))
}

pub async fn socks5_udp_exchange(
    socks_addr: SocketAddr,
    creds: Option<&(String, String)>,
    target: SocketAddr,
    payload: &[u8],
    limit: Duration,
) -> io::Result<Vec<u8>> {
    let (_ctrl, relay_addr) = socks5_udp_associate(socks_addr, creds).await?;
    let bind_addr = SocketAddr::new(socks_addr.ip(), 0);
    let udp = UdpSocket::bind(bind_addr).await?;
    udp.connect(relay_addr).await?;
    let datagram = encode_socks5_udp_datagram(target, payload);
    udp.send(&datagram).await?;

    let mut buf = vec![0u8; 4096];
    let n = timeout(limit, udp.recv(&mut buf))
        .await
        .map_err(|_| io::Error::new(io::ErrorKind::TimedOut, "socks5 udp recv timeout"))??;
    let Some((_from, answer)) = decode_socks5_udp_datagram(&buf[..n]) else {
        return Err(io::Error::new(
            io::ErrorKind::InvalidData,
            "invalid socks5 udp response",
        ));
    };
    Ok(answer.to_vec())
}

pub async fn socks5_tcp_dns_exchange(
    socks_addr: SocketAddr,
    creds: Option<&(String, String)>,
    target: SocketAddr,
    query: &[u8],
    limit: Duration,
) -> io::Result<Vec<u8>> {
    let len_prefix = u16::try_from(query.len())
        .map_err(|_| io::Error::new(io::ErrorKind::InvalidInput, "dns query too large"))?;
    let mut stream = socks5_connect(socks_addr, target, creds).await?;
    timeout(limit, async {
        stream.write_all(&len_prefix.to_be_bytes()).await?;
        stream.write_all(query).await?;
        stream.flush().await?;
        let mut reply_len = [0u8; 2];
        stream.read_exact(&mut reply_len).await?;
        let n = usize::from(u16::from_be_bytes(reply_len));
        let mut answer = vec![0u8; n];
        stream.read_exact(&mut answer).await?;
        Ok(answer)
    })
    .await
    .map_err(|_| io::Error::new(io::ErrorKind::TimedOut, "socks5 tcp dns timeout"))?
}

#[cfg(test)]
mod tests {
    use super::*;
    use tokio::net::TcpListener;

    #[test]
    fn parses_tether_options_and_quic_policy() {
        let cfg = parse_tether_options(r#"{"mtu":1420,"allow-quic":false}"#).unwrap();
        assert_eq!(cfg.mtu, 1420);
        assert!(!cfg.allow_quic);

        let cfg2 = parse_tether_options(r#"{"mtu":400,"allowQuic":true}"#).unwrap();
        assert_eq!(cfg2.mtu, 1280);
        assert!(cfg2.allow_quic);

        assert!(is_blocked_quic_port(false, true, 443));
        assert!(is_blocked_quic_port(false, true, 853));
        assert!(!is_blocked_quic_port(false, true, 53));
        assert!(!is_blocked_quic_port(false, false, 443));
        assert!(!is_blocked_quic_port(true, true, 443));
    }

    #[test]
    fn encodes_and_decodes_socks5_udp_ipv4_and_ipv6() {
        let v4: SocketAddr = "1.1.1.1:53".parse().unwrap();
        let encoded4 = encode_socks5_udp_datagram(v4, b"hello");
        assert_eq!(
            decode_socks5_udp_datagram(&encoded4),
            Some((v4, &b"hello"[..]))
        );

        let v6: SocketAddr = "[2001:4860:4860::8888]:853".parse().unwrap();
        let encoded6 = encode_socks5_udp_datagram(v6, b"dns6");
        assert_eq!(
            decode_socks5_udp_datagram(&encoded6),
            Some((v6, &b"dns6"[..]))
        );

        assert_eq!(
            decode_socks5_udp_datagram(&[0, 0, 1, 1, 1, 1, 1, 1, 0, 53]),
            None
        );
        assert_eq!(decode_socks5_udp_datagram(&[0, 0, 0]), None);
    }

    #[test]
    fn parses_credentials_strictly() {
        assert_eq!(
            parse_credential("user:pass"),
            Some(("user".to_string(), "pass".to_string()))
        );
        assert_eq!(parse_credential("invalid"), None);
        assert_eq!(parse_credential(":pass"), None);
        assert_eq!(parse_credential(""), None);
    }

    #[tokio::test]
    async fn socks5_connect_authenticates_and_transfers_tcp() {
        let listener = TcpListener::bind("127.0.0.1:0").await.unwrap();
        let socks_addr = listener.local_addr().unwrap();
        let server = tokio::spawn(async move {
            let (mut sock, _) = listener.accept().await.unwrap();
            let mut head = [0u8; 4];
            sock.read_exact(&mut head).await.unwrap();
            assert_eq!(head, [5, 2, 0, 2]);
            sock.write_all(&[5, 2]).await.unwrap();

            let mut auth = [0u8; 11];
            sock.read_exact(&mut auth).await.unwrap();
            assert_eq!(
                auth,
                [1, 4, b'u', b's', b'e', b'r', 4, b'p', b'a', b's', b's']
            );
            sock.write_all(&[1, 0]).await.unwrap();

            let mut req = [0u8; 10];
            sock.read_exact(&mut req).await.unwrap();
            assert_eq!(&req[..4], &[5, 1, 0, 1]);
            sock.write_all(&[5, 0, 0, 1, 127, 0, 0, 1, 0, 80])
                .await
                .unwrap();

            let mut ping = [0u8; 4];
            sock.read_exact(&mut ping).await.unwrap();
            sock.write_all(&ping).await.unwrap();
        });

        let creds = ("user".to_string(), "pass".to_string());
        let mut client = socks5_connect(socks_addr, "9.9.9.9:80".parse().unwrap(), Some(&creds))
            .await
            .unwrap();
        client.write_all(b"ping").await.unwrap();
        let mut pong = [0u8; 4];
        client.read_exact(&mut pong).await.unwrap();
        assert_eq!(&pong, b"ping");
        server.await.unwrap();
    }

    #[tokio::test]
    async fn socks5_udp_associate_substitutes_unspecified_bind_ip() {
        let ctrl_listener = TcpListener::bind("127.0.0.1:0").await.unwrap();
        let socks_addr = ctrl_listener.local_addr().unwrap();
        let udp_relay = UdpSocket::bind("127.0.0.1:0").await.unwrap();
        let udp_port = udp_relay.local_addr().unwrap().port();

        let server = tokio::spawn(async move {
            let (mut sock, _) = ctrl_listener.accept().await.unwrap();
            let mut head = [0u8; 3];
            sock.read_exact(&mut head).await.unwrap();
            sock.write_all(&[5, 0]).await.unwrap();
            let mut req = [0u8; 10];
            sock.read_exact(&mut req).await.unwrap();
            assert_eq!(req[1], CMD_UDP_ASSOCIATE);
            let mut rep = vec![5, 0, 0, 1, 0, 0, 0, 0];
            rep.extend_from_slice(&udp_port.to_be_bytes());
            sock.write_all(&rep).await.unwrap();

            let mut buf = [0u8; 256];
            let (n, peer) = udp_relay.recv_from(&mut buf).await.unwrap();
            let (dst, data) = decode_socks5_udp_datagram(&buf[..n]).unwrap();
            assert_eq!(dst, "1.1.1.1:53".parse::<SocketAddr>().unwrap());
            let back = encode_socks5_udp_datagram(dst, data);
            udp_relay.send_to(&back, peer).await.unwrap();
        });

        let ans = socks5_udp_exchange(
            socks_addr,
            None,
            "1.1.1.1:53".parse().unwrap(),
            b"query",
            Duration::from_secs(2),
        )
        .await
        .unwrap();
        assert_eq!(ans, b"query");
        server.await.unwrap();
    }
}
