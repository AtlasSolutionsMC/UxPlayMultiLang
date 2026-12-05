UxPlay Portable for Windows

Files
- run-uxplay-portable.bat : start UxPlay
- setup-firewall.bat : run once as Administrator to allow Windows Firewall
- build\uxplay.exe : program

How to use
1. Extract this folder anywhere.
2. Run setup-firewall.bat as Administrator.
3. Run run-uxplay-portable.bat.
4. On iPhone/iPad/Mac, open Screen Mirroring and choose UxPlay-LowLatency.

Default settings (portable/config.txt)
- 1920x1200 @ 60 Hz
- 60 fps
- HEVC enabled
- d3d11videosink and D3D11 hardware decoding
- wasapisink

Requirements
- Same local network as the Apple device
- Built-in mDNS discovery (Rust responder on configured Windows builds; C fallback if Rust startup fails)

Notes
- If connection is visible but fails, the most common cause is Windows Firewall.
- To require a pairing PIN, run:
  run-uxplay-portable.bat -pin
