# UxPlay SuperFast for Windows


Launch UxPlay from the Windows package. On an Apple device on the same local network, select **UxPlay-LowLatency** under Screen Mirroring. Bonjour and MSYS2 are not required to run the installed app.

The portable configuration defaults to 1920x1200 at 60 Hz, 60 fps, HEVC, D3D11 hardware decoding, and WASAPI. Windows builds use the Rust mDNS responder when Cargo and the Rust target matching the CMake compiler are available; the embedded C responder remains the build-time and runtime fallback. Rust uses the first ranked LAN adapter's MAC for receiver identity. At startup it skips common VPN and virtual adapters, prefers IPv4 addresses with a gateway and lower interface metric, and sends a DNS-SD query on each candidate until a peer replies (up to 200 ms each). A reply gives that adapter priority. If no peer replies, it tries the ranked list. A socket, membership or announcement error advances to the next adapter. The selected IP appears in the terminal. Windows route settings stay unchanged.

A successful send only confirms local acceptance. A peer reply does not prove that the intended Apple device can see the receiver. Restart after switching networks. The embedded C fallback uses its own interface selection.

The first launch can take longer while GStreamer scans bundled plugins and builds its local cache. The terminal reports initialization and mDNS timings. No Rust packages are installed at launch.

Set `UXPLAY_RUST_MDNS=OFF` at CMake configure time to force the embedded C responder.

See the [upstream README](README.md) for UxPlay documentation.

## GitHub Release updates

The installed Terminal launcher checks for a newer stable release at startup when a
GitHub repository is configured. Successful checks are cached per user, repository and installed version for 24 hours. The manual check bypasses this cache. It asks before downloading and opening Setup.
If there is no update, the network is unavailable, or the user declines, the
receiver starts normally. Run `run-uxplay-portable.bat --check-update` to check on demand.

Build from the `installer` directory with:

```powershell
makensis /DAPP_VERSION=1.74.2 /DAPP_FILE_VERSION=1.74.2.0 UxPlay-Portable.nsi
```

Create a stable GitHub Release with the matching tag (for example, `v1.74.2`) and
upload `dist/UxPlay.exe` as a release asset. The updater
checks the asset name, size, and GitHub's SHA-256 before launching it. Setup uses
the existing installation directory and preserves `config.txt`. Setup defaults
to `AtlasSolutionsMC/UxPlayMultiLang`. Forks can pass `/DRELEASE_REPO=OWNER/REPO`
when building. Portable copies without `release-repo.txt` skip the update check.
