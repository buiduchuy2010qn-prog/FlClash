use std::collections::HashMap;
use std::future::poll_fn;
use std::io;
use std::net::{IpAddr, Ipv4Addr, SocketAddr, SocketAddrV4};
use std::os::fd::{AsRawFd, FromRawFd, OwnedFd};
use std::sync::atomic::{AtomicBool, Ordering};
use std::sync::{Arc, Mutex, OnceLock};

use async_trait::async_trait;
use bytes::Bytes;
use concord_common::{Address, BoxStream, FlowKey, Network, Tasks, UdpReply};
use concord_tun::{
    Congestion, DeviceSource, DnsHijack, FlowSink, Prefix, TunDeps, TunOptions, TunRunner, Verdict,
};
use tokio::io::{AsyncReadExt, AsyncWriteExt};
use tokio::net::{TcpStream, UdpSocket};
use tokio::runtime::{Builder, Runtime};
use tokio::sync::mpsc;
use tokio::time::{Duration, Instant, timeout};
use tokio_util::sync::CancellationToken;
use tokio_util::task::TaskTracker;

use crate::tether_socks::{
    decode_socks5_udp_datagram, encode_socks5_udp_datagram, is_blocked_quic_port, parse_credential,
    parse_tether_options, socks5_connect, socks5_tcp_dns_exchange, socks5_udp_associate,
    socks5_udp_exchange,
};

const MAX_UDP_SESSIONS: usize = 512;
const UDP_SESSION_QUEUE: usize = 128;
const UDP_IDLE_TIMEOUT: Duration = Duration::from_secs(65);
const DNS_EXCHANGE_TIMEOUT: Duration = Duration::from_millis(2500);
const TCP_DNS_TIMEOUT: Duration = Duration::from_millis(3000);
const STOP_TIMEOUT: Duration = Duration::from_secs(2);

static LIFECYCLE_LOCK: Mutex<()> = Mutex::new(());
static ACTIVE_TETHER: Mutex<Option<ActiveTether>> = Mutex::new(None);
static IS_RUNNING: AtomicBool = AtomicBool::new(false);
static TETHER_RUNTIME: OnceLock<Runtime> = OnceLock::new();

struct ActiveTether {
    stop: CancellationToken,
    tracker: TaskTracker,
    runner: TunRunner,
}

fn tether_runtime() -> io::Result<&'static Runtime> {
    if let Some(rt) = TETHER_RUNTIME.get() {
        return Ok(rt);
    }
    let rt = Builder::new_multi_thread()
        .worker_threads(2)
        .thread_name("flclash-tether")
        .enable_all()
        .build()?;
    let _ = TETHER_RUNTIME.set(rt);
    Ok(TETHER_RUNTIME.get().unwrap_or_else(|| unreachable!()))
}

fn set_cloexec(fd: &OwnedFd) {
    // SAFETY: fcntl F_GETFD / F_SETFD on a valid owned file descriptor.
    unsafe {
        let flags = libc::fcntl(fd.as_raw_fd(), libc::F_GETFD);
        if flags >= 0 {
            let _ = libc::fcntl(fd.as_raw_fd(), libc::F_SETFD, flags | libc::FD_CLOEXEC);
        }
    }
}

type UdpPacketTx = mpsc::Sender<(SocketAddr, Bytes)>;

struct TetherFlowSink {
    socks_addr: SocketAddr,
    creds: Option<(String, String)>,
    allow_quic: bool,
    tasks: Tasks,
    stop: CancellationToken,
    udp_sessions: Arc<Mutex<HashMap<SocketAddr, UdpPacketTx>>>,
}

impl FlowSink for TetherFlowSink {
    fn judge(&self, flow: &FlowKey, _first: &[u8]) -> Verdict {
        if is_blocked_quic_port(
            self.allow_quic,
            flow.network == Network::Udp,
            flow.dst.port(),
        ) {
            Verdict::Drop
        } else {
            Verdict::Accept
        }
    }

    fn tcp(&self, flow: FlowKey, mut stream: BoxStream) {
        let socks_addr = self.socks_addr;
        let creds = self.creds.clone();
        self.tasks.spawn(async move {
            let Ok(mut upstream) = socks5_connect(socks_addr, flow.dst, creds.as_ref()).await
            else {
                return;
            };
            let _ = tokio::io::copy_bidirectional(&mut stream, &mut upstream).await;
        });
    }

    fn udp(&self, flow: FlowKey, payload: &[u8], reply: &Arc<dyn UdpReply>) {
        if is_blocked_quic_port(self.allow_quic, true, flow.dst.port()) {
            return;
        }
        let existing = self
            .udp_sessions
            .lock()
            .ok()
            .and_then(|map| map.get(&flow.src).cloned());
        if let Some(tx) = existing {
            let _ = tx.try_send((flow.dst, Bytes::copy_from_slice(payload)));
            return;
        }

        let (tx, mut rx) = mpsc::channel(UDP_SESSION_QUEUE);
        let registered = if let Ok(mut map) = self.udp_sessions.lock() {
            if let Some(prev) = map.get(&flow.src) {
                let _ = prev.try_send((flow.dst, Bytes::copy_from_slice(payload)));
                return;
            }
            if map.len() >= MAX_UDP_SESSIONS {
                if let Some(evict_key) = map.keys().next().copied() {
                    map.remove(&evict_key);
                }
            }
            map.insert(flow.src, tx.clone());
            true
        } else {
            false
        };
        if !registered {
            return;
        }

        let _ = tx.try_send((flow.dst, Bytes::copy_from_slice(payload)));
        let sessions = Arc::clone(&self.udp_sessions);
        let socks_addr = self.socks_addr;
        let creds = self.creds.clone();
        let reply = Arc::clone(reply);
        let stop = self.stop.child_token();
        let src = flow.src;

        self.tasks.spawn(async move {
            run_udp_session(socks_addr, creds, src, &mut rx, reply, stop).await;
            if let Ok(mut map) = sessions.lock() {
                if map.get(&src).is_some_and(|entry| entry.same_channel(&tx)) {
                    map.remove(&src);
                }
            }
        });
    }
}

async fn write_udp_reply(reply: &dyn UdpReply, payload: &[u8], from: SocketAddr) -> io::Result<()> {
    let addr = Address::Socket(from);
    poll_fn(|cx| reply.poll_write_back(cx, payload, &addr)).await
}

async fn run_udp_session(
    socks_addr: SocketAddr,
    creds: Option<(String, String)>,
    _src: SocketAddr,
    rx: &mut mpsc::Receiver<(SocketAddr, Bytes)>,
    reply: Arc<dyn UdpReply>,
    stop: CancellationToken,
) {
    let Ok((mut ctrl_stream, relay_addr)) = socks5_udp_associate(socks_addr, creds.as_ref()).await
    else {
        return;
    };
    let Ok(udp) = UdpSocket::bind(SocketAddr::new(socks_addr.ip(), 0)).await else {
        return;
    };
    if udp.connect(relay_addr).await.is_err() {
        return;
    }

    let mut recv_buf = vec![0u8; 65_536];
    let mut ctrl_buf = [0u8; 64];
    let deadline = tokio::time::sleep(UDP_IDLE_TIMEOUT);
    tokio::pin!(deadline);

    loop {
        tokio::select! {
            _ = stop.cancelled() => break,
            _ = &mut deadline => break,
            ctrl_read = ctrl_stream.read(&mut ctrl_buf) => {
                match ctrl_read {
                    Ok(0) | Err(_) => break,
                    Ok(_) => {}
                }
            }
            maybe_pkt = rx.recv() => {
                let Some((dst, data)) = maybe_pkt else {
                    break;
                };
                deadline.as_mut().reset(Instant::now() + UDP_IDLE_TIMEOUT);
                let frame = encode_socks5_udp_datagram(dst, &data);
                if udp.send(&frame).await.is_err() {
                    break;
                }
            }
            recv_res = udp.recv(&mut recv_buf) => {
                let Ok(n) = recv_res else {
                    break;
                };
                deadline.as_mut().reset(Instant::now() + UDP_IDLE_TIMEOUT);
                if let Some((from, payload)) = decode_socks5_udp_datagram(&recv_buf[..n]) {
                    if write_udp_reply(&*reply, payload, from).await.is_err() {
                        break;
                    }
                }
            }
        }
    }
}

struct TetherDnsHijack {
    local_dns: Option<SocketAddr>,
    socks_addr: SocketAddr,
    creds: Option<(String, String)>,
}

async fn exchange_local_udp_dns(dns_addr: SocketAddr, query: &[u8]) -> io::Result<Vec<u8>> {
    let bind = SocketAddr::new(dns_addr.ip(), 0);
    let sock = UdpSocket::bind(bind).await?;
    sock.connect(dns_addr).await?;
    sock.send(query).await?;
    let mut buf = vec![0u8; 4096];
    let n = timeout(DNS_EXCHANGE_TIMEOUT, sock.recv(&mut buf))
        .await
        .map_err(|_| io::Error::new(io::ErrorKind::TimedOut, "local dns timeout"))??;
    Ok(buf[..n].to_vec())
}

async fn exchange_local_tcp_dns(dns_addr: SocketAddr, query: &[u8]) -> io::Result<Vec<u8>> {
    let len_prefix = u16::try_from(query.len())
        .map_err(|_| io::Error::new(io::ErrorKind::InvalidInput, "dns query too large"))?;
    let mut stream = timeout(DNS_EXCHANGE_TIMEOUT, TcpStream::connect(dns_addr))
        .await
        .map_err(|_| io::Error::new(io::ErrorKind::TimedOut, "local tcp dns connect timeout"))??;
    timeout(TCP_DNS_TIMEOUT, async {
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
    .map_err(|_| io::Error::new(io::ErrorKind::TimedOut, "local tcp dns timeout"))?
}

#[async_trait]
impl DnsHijack for TetherDnsHijack {
    async fn answer(&self, query: &[u8]) -> Option<Vec<u8>> {
        if let Some(local) = self.local_dns {
            if let Ok(ans) = exchange_local_udp_dns(local, query).await {
                return Some(ans);
            }
        }
        let dns_primary = SocketAddr::V4(SocketAddrV4::new(Ipv4Addr::new(1, 1, 1, 1), 53));
        let dns_backup = SocketAddr::V4(SocketAddrV4::new(Ipv4Addr::new(8, 8, 8, 8), 53));
        if let Ok(ans) = socks5_udp_exchange(
            self.socks_addr,
            self.creds.as_ref(),
            dns_primary,
            query,
            DNS_EXCHANGE_TIMEOUT,
        )
        .await
        {
            return Some(ans);
        }
        if let Ok(ans) = socks5_udp_exchange(
            self.socks_addr,
            self.creds.as_ref(),
            dns_backup,
            query,
            DNS_EXCHANGE_TIMEOUT,
        )
        .await
        {
            return Some(ans);
        }
        if let Ok(ans) = socks5_tcp_dns_exchange(
            self.socks_addr,
            self.creds.as_ref(),
            dns_primary,
            query,
            TCP_DNS_TIMEOUT,
        )
        .await
        {
            return Some(ans);
        }
        socks5_tcp_dns_exchange(
            self.socks_addr,
            self.creds.as_ref(),
            dns_backup,
            query,
            TCP_DNS_TIMEOUT,
        )
        .await
        .ok()
    }

    async fn answer_stream(&self, query: &[u8]) -> Option<Vec<u8>> {
        if let Some(local) = self.local_dns {
            if let Ok(ans) = exchange_local_tcp_dns(local, query).await {
                return Some(ans);
            }
        }
        let dns_primary = SocketAddr::V4(SocketAddrV4::new(Ipv4Addr::new(1, 1, 1, 1), 53));
        let dns_backup = SocketAddr::V4(SocketAddrV4::new(Ipv4Addr::new(8, 8, 8, 8), 53));
        if let Ok(ans) = socks5_tcp_dns_exchange(
            self.socks_addr,
            self.creds.as_ref(),
            dns_primary,
            query,
            TCP_DNS_TIMEOUT,
        )
        .await
        {
            return Some(ans);
        }
        socks5_tcp_dns_exchange(
            self.socks_addr,
            self.creds.as_ref(),
            dns_backup,
            query,
            TCP_DNS_TIMEOUT,
        )
        .await
        .ok()
    }
}

fn build_tun_options(address: &str, dns: &str, mtu: u32) -> Result<TunOptions, String> {
    let mut options = TunOptions {
        mtu,
        auto_route: false,
        strict_route: false,
        udp_timeout: Duration::from_secs(60),
        disable_icmp_forwarding: false,
        ..TunOptions::default()
    };
    for raw_prefix in address.split(',').map(str::trim).filter(|s| !s.is_empty()) {
        let prefix = Prefix::parse(raw_prefix)
            .ok_or_else(|| format!("invalid tether address {raw_prefix}"))?;
        if prefix.is_ipv4() {
            options.inet4_address.push(prefix);
        } else {
            options.inet6_address.push(prefix);
        }
    }
    if options.inet4_address.is_empty() && options.inet6_address.is_empty() {
        return Err("missing tether TUN interface address".to_string());
    }
    for raw_dns in dns.split(',').map(str::trim).filter(|s| !s.is_empty()) {
        let ip: IpAddr = raw_dns
            .parse()
            .map_err(|_| format!("invalid tether DNS IP {raw_dns}"))?;
        options.dns_hijack.push(SocketAddr::new(ip, 53).to_string());
    }
    if options.dns_hijack.is_empty() {
        options.dns_hijack.push("any:53".to_string());
    }
    Ok(options)
}

async fn teardown_active(active: ActiveTether) {
    active.stop.cancel();
    let _ = timeout(STOP_TIMEOUT, active.runner.stop()).await;
    active.tracker.close();
    let _ = timeout(STOP_TIMEOUT, active.tracker.wait()).await;
}

pub fn stop_tether_tun() {
    let _guard = LIFECYCLE_LOCK.lock().unwrap_or_else(|e| e.into_inner());
    let prev = ACTIVE_TETHER
        .lock()
        .unwrap_or_else(|e| e.into_inner())
        .take();
    IS_RUNNING.store(false, Ordering::Release);
    if let Some(active) = prev {
        if let Ok(rt) = tether_runtime() {
            rt.block_on(teardown_active(active));
        }
    }
}

pub fn is_tether_tun_running() -> bool {
    IS_RUNNING.load(Ordering::Acquire)
}

pub fn start_tether_tun(
    raw_fd: i32,
    address: &str,
    dns: &str,
    options_json: &str,
    socks_port: u16,
    dns_port: u16,
    credential: &str,
) -> bool {
    if raw_fd < 0 {
        return false;
    }
    // SAFETY: Caller hands over ownership of `raw_fd`; OwnedFd ensures it is closed on any failure.
    let owned_fd = unsafe { OwnedFd::from_raw_fd(raw_fd) };
    set_cloexec(&owned_fd);

    if socks_port == 0 {
        return false;
    }
    let Ok(cfg) = parse_tether_options(options_json) else {
        return false;
    };
    let Ok(tun_options) = build_tun_options(address, dns, cfg.mtu) else {
        return false;
    };
    let Ok(rt) = tether_runtime() else {
        return false;
    };

    let _guard = LIFECYCLE_LOCK.lock().unwrap_or_else(|e| e.into_inner());
    let prev = ACTIVE_TETHER
        .lock()
        .unwrap_or_else(|e| e.into_inner())
        .take();
    IS_RUNNING.store(false, Ordering::Release);
    if let Some(active) = prev {
        rt.block_on(teardown_active(active));
    }

    let socks_addr = SocketAddr::V4(SocketAddrV4::new(Ipv4Addr::LOCALHOST, socks_port));
    let local_dns =
        (dns_port > 0).then(|| SocketAddr::V4(SocketAddrV4::new(Ipv4Addr::LOCALHOST, dns_port)));
    let creds = parse_credential(credential);

    let stop = CancellationToken::new();
    let tracker = TaskTracker::new();
    let tasks = Tasks::new(tracker.clone(), stop.clone(), rt.handle().clone());

    let sink: Arc<dyn FlowSink> = Arc::new(TetherFlowSink {
        socks_addr,
        creds: creds.clone(),
        allow_quic: cfg.allow_quic,
        tasks: tasks.clone(),
        stop: stop.clone(),
        udp_sessions: Arc::new(Mutex::new(HashMap::new())),
    });
    let dns_hijack: Arc<dyn DnsHijack> = Arc::new(TetherDnsHijack {
        local_dns,
        socks_addr,
        creds,
    });

    let starting = TunRunner::start(
        &tun_options,
        DeviceSource::Adopt(owned_fd),
        TunDeps {
            sink,
            dns: Some(dns_hijack),
            congestion: Congestion::Cubic,
            exclusion: None,
            tasks,
        },
    );

    match rt.block_on(starting.wait()) {
        Ok(runner) => {
            *ACTIVE_TETHER.lock().unwrap_or_else(|e| e.into_inner()) = Some(ActiveTether {
                stop,
                tracker,
                runner,
            });
            IS_RUNNING.store(true, Ordering::Release);
            true
        }
        Err(_) => {
            stop.cancel();
            tracker.close();
            false
        }
    }
}

#[cfg(target_os = "android")]
mod jni_bridge {
    use jni::EnvUnowned;
    use jni::errors::{Error as JniError, LogErrorAndDefault};
    use jni::objects::{JClass, JString};
    use jni::sys::{jboolean, jint};

    use super::{is_tether_tun_running, start_tether_tun, stop_tether_tun};

    #[unsafe(no_mangle)]
    pub extern "system" fn Java_com_follow_clash_core_mobile_Mobile_startTetherTun<'local>(
        mut unowned_env: EnvUnowned<'local>,
        _class: JClass<'local>,
        fd: jint,
        address: JString<'local>,
        dns: JString<'local>,
        options: JString<'local>,
        socks_port: jint,
        dns_port: jint,
        credential: JString<'local>,
    ) -> jboolean {
        let outcome = unowned_env.with_env(|env| -> Result<jboolean, JniError> {
            let addr_str = address.try_to_string(env)?;
            let dns_str = dns.try_to_string(env)?;
            let opts_str = options.try_to_string(env)?;
            let cred_str = credential.try_to_string(env)?;
            let s_port = u16::try_from(socks_port).unwrap_or(0);
            let d_port = u16::try_from(dns_port).unwrap_or(0);
            Ok(start_tether_tun(
                fd, &addr_str, &dns_str, &opts_str, s_port, d_port, &cred_str,
            ))
        });
        outcome.resolve::<LogErrorAndDefault>()
    }

    #[unsafe(no_mangle)]
    pub extern "system" fn Java_com_follow_clash_core_mobile_Mobile_stopTetherTun<'local>(
        _env: EnvUnowned<'local>,
        _class: JClass<'local>,
    ) {
        stop_tether_tun();
    }

    #[unsafe(no_mangle)]
    pub extern "system" fn Java_com_follow_clash_core_mobile_Mobile_isTetherTunRunning<'local>(
        _env: EnvUnowned<'local>,
        _class: JClass<'local>,
    ) -> jboolean {
        is_tether_tun_running()
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn builds_tun_options_and_rejects_empty_address() {
        let opts = build_tun_options("10.129.0.1/24", "0.0.0.0", 1400).unwrap();
        assert_eq!(opts.mtu, 1400);
        assert_eq!(opts.inet4_address.len(), 1);
        assert_eq!(opts.dns_hijack, vec!["0.0.0.0:53".to_string()]);

        assert!(build_tun_options("", "0.0.0.0", 1400).is_err());
        assert!(build_tun_options("10.129.0.1/24", "not-an-ip", 1400).is_err());
    }

    #[test]
    fn start_tether_tun_rejects_invalid_fd_or_zero_socks_port() {
        assert!(!start_tether_tun(
            -1,
            "10.129.0.1/24",
            "0.0.0.0",
            "{}",
            7890,
            0,
            ""
        ));
        let pipe = std::net::UdpSocket::bind("127.0.0.1:0").unwrap();
        let raw = std::os::fd::OwnedFd::from(pipe);
        let fd = std::os::fd::IntoRawFd::into_raw_fd(raw);
        assert!(!start_tether_tun(
            fd,
            "10.129.0.1/24",
            "0.0.0.0",
            "{}",
            0,
            0,
            ""
        ));
    }
}
