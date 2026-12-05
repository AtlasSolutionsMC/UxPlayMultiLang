# UxPlay SuperFast for Windows


Launch UxPlay from the Windows package. On an Apple device on the same local network, select **UxPlay-LowLatency** under Screen Mirroring. Bonjour and MSYS2 are not required to run the installed app.

The portable configuration defaults to 1920x1200 at 60 Hz, 60 fps, HEVC, D3D11 hardware decoding, and WASAPI. Windows builds use the Rust mDNS responder when Cargo and the Rust target matching the CMake compiler are available; the embedded C responder remains the build-time and runtime fallback. Rust selects the adapter on the default IPv4 route and uses its MAC address for the advertised receiver identity.

Set `UXPLAY_RUST_MDNS=OFF` at CMake configure time to force the embedded C responder.

See the [upstream README](README.md) for UxPlay documentation.

## GitHub Release updates

The installed Terminal launcher checks for a newer stable release at startup once a
GitHub repository is configured. It asks before downloading and opening Setup.
If there is no update, the network is unavailable, or the user declines, the
receiver starts normally. Run `run-uxplay-portable.bat --check-update` to check on demand.

Build from the `installer` directory with:

```powershell
makensis /DAPP_VERSION=1.74.1 /DAPP_FILE_VERSION=1.74.1.0 UxPlay-Portable.nsi
```

Create a stable GitHub Release with the matching tag (for example, `v1.74.1`) and
upload `dist/UxPlay-1.74.1-Rust-mDNS-Setup.exe` as a release asset. The updater
checks the asset name, size, and GitHub's SHA-256 before launching it. Setup uses
the existing installation directory and preserves `config.txt`. Setup defaults
to `AtlasSolutionsMC/UxPlayMultiLang`. Forks can pass `/DRELEASE_REPO=OWNER/REPO`
when building. Portable copies without `release-repo.txt` skip the update check.
