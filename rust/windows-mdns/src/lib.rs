#![deny(unsafe_op_in_unsafe_fn)]

mod discovery_services;
mod discovery_txt;
mod mdns_responder;
mod mdns_wire;

use discovery_services::{DiscoveryServices, build_service_txt, prepare_service_names};
use discovery_txt::TxtRecordInputs;
#[cfg(windows)]
use mdns_responder::default_route_hardware_address;
use mdns_responder::MdnsResponder;
use std::ffi::c_char;
use std::slice;
use std::sync::{Mutex, OnceLock};

static RESPONDER: OnceLock<Mutex<Option<MdnsResponder>>> = OnceLock::new();

fn responder() -> &'static Mutex<Option<MdnsResponder>> {
    RESPONDER.get_or_init(|| Mutex::new(None))
}

unsafe fn bytes<'a>(pointer: *const c_char, length: usize) -> Option<&'a [u8]> {
    if pointer.is_null() && length != 0 {
        return None;
    }
    if length == 0 {
        return Some(&[]);
    }
    // SAFETY: The C ABI caller promises a readable buffer of `length` bytes.
    Some(unsafe { slice::from_raw_parts(pointer.cast::<u8>(), length) })
}

#[unsafe(no_mangle)]
pub unsafe extern "C" fn uxplay_rust_mdns_start(
    name: *const c_char,
    name_len: usize,
    hardware_address: *const u8,
    hardware_address_len: usize,
    pin_mode: u8,
    features1: u32,
    features2: u32,
    public_key: *const c_char,
    public_key_len: usize,
    raop_port: u16,
    airplay_port: u16,
) -> i32 {
    std::panic::catch_unwind(|| {
        let Some(name) = (unsafe { bytes(name, name_len) }) else {
            return -1;
        };
        let Some(public_key) = (unsafe { bytes(public_key, public_key_len) }) else {
            return -1;
        };
        if hardware_address.is_null() && hardware_address_len != 0 {
            return -1;
        }
        // SAFETY: The C ABI caller promises a readable MAC buffer of this length.
        let hardware_address = if hardware_address_len == 0 {
            &[][..]
        } else {
            unsafe { slice::from_raw_parts(hardware_address, hardware_address_len) }
        };
        let Ok(public_key) = std::str::from_utf8(public_key) else {
            return -1;
        };
        let Ok(instance_name) = std::str::from_utf8(name) else {
            return -1;
        };

        let txt = match build_service_txt(TxtRecordInputs {
            model: "AppleTV3,2",
            version: "220.68",
            public_key,
            hardware_address,
            features1,
            features2,
            pin_mode,
        }) {
            Ok(txt) => txt,
            Err(_) => return -1,
        };
        let host_name = host_name();
        let host_name = host_name.as_deref().map_or(Err(()), Ok);
        let names =
            match prepare_service_names(instance_name.as_bytes(), hardware_address, host_name) {
                Ok(names) => names,
                Err(_) => return -1,
            };
        let mut services = DiscoveryServices::new(names);
        if services.register_raop(raop_port, &txt.raop, 0).is_err()
            || services
                .register_airplay(airplay_port, &txt.airplay, 0)
                .is_err()
        {
            return -1;
        }


        let mut slot = responder()
            .lock()
            .unwrap_or_else(std::sync::PoisonError::into_inner);
        if slot.is_some() {
            return -2;
        }
        #[cfg(windows)]
        let started = mdns_responder::start_windows(services);
        #[cfg(not(windows))]
        let started = {
            let (addresses, scope_id) = mdns_responder::default_host_addresses();
            MdnsResponder::start(services, addresses, scope_id).inspect(|r| { let _ = r.announce(4500); })
        };
        match started {
            Ok(responder) => {
                *slot = Some(responder);
                0
            }
            Err(_) => -3,
        }
    })
    .unwrap_or(-4)
}

#[unsafe(no_mangle)]
pub extern "C" fn uxplay_rust_mdns_stop() {
    let mut slot = responder()
        .lock()
        .unwrap_or_else(std::sync::PoisonError::into_inner);
    if let Some(mut responder) = slot.take() {
        responder.stop();
    }
}

#[cfg(windows)]
#[unsafe(no_mangle)]
pub unsafe extern "C" fn uxplay_rust_mdns_default_hardware_address(
    output: *mut u8,
    capacity: usize,
) -> isize {
    let Some(address) = default_route_hardware_address() else {
        return 0;
    };
    if output.is_null() || capacity < address.len() {
        return -1;
    }
    // SAFETY: The caller supplied at least six writable bytes.
    unsafe { std::ptr::copy_nonoverlapping(address.as_ptr(), output, address.len()) };
    address.len() as isize
}

#[cfg(windows)]
fn host_name() -> Result<Vec<u8>, ()> {
    // `GetComputerNameA` uses the active Windows system code page; UxPlay's
    // original C backend uses the same byte-oriented hostname source.
    use windows_sys::Win32::System::WindowsProgramming::GetComputerNameA;
    let mut buffer = [0u8; 128];
    let mut length = buffer.len() as u32;
    // SAFETY: The buffer is writable and the API receives its full capacity.
    let result = unsafe { GetComputerNameA(buffer.as_mut_ptr(), &mut length) };
    if result == 0 {
        Err(())
    } else {
        Ok(buffer[..length as usize].to_vec())
    }
}

#[cfg(unix)]
fn host_name() -> Result<Vec<u8>, ()> {
    let mut buffer = [0i8; 128];
    // SAFETY: The buffer is writable; one byte is reserved for the terminator.
    let result = unsafe { libc::gethostname(buffer.as_mut_ptr(), buffer.len() - 1) };
    if result != 0 {
        return Err(());
    }
    let bytes = buffer
        .iter()
        .take_while(|byte| **byte != 0)
        .map(|byte| *byte as u8)
        .collect();
    Ok(bytes)
}

#[cfg(not(any(unix, windows)))]
fn host_name() -> Result<Vec<u8>, ()> {
    Err(())
}
