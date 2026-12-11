//! The JNI glue between FlClash's `:core` module and Concord's C ABI.

#[cfg(target_os = "android")]
mod concord;
#[cfg(target_os = "android")]
mod glue;
#[cfg(target_os = "android")]
mod logcat;
mod open;
#[cfg_attr(not(target_os = "android"), allow(dead_code))]
mod tether_socks;
#[cfg(unix)]
#[cfg_attr(not(target_os = "android"), allow(dead_code))]
mod tether_tun;
