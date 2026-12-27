# Guidance for AI agents and contributors

## Purpose and observed case

This is an unofficial local-network helper for a TV owner recovering a forgotten LG webOS Kids / Family Care PIN using LG's documented master-password flow. The observed case was an LG OLED65C32LA (C3): Kids was active, the PIN was forgotten, and the standard Settings entry displayed “Function temporarily unavailable.” A paired network client could launch `com.webos.app.familycare`, exposing the reset control.

On that particular TV, one Up highlighted the Reset Password icon. Channel up/up/down/up opened the master-password dialog. After `0313`, the screen returned to Family Care; Up and OK opened new-PIN entry. A new PIN was entered and confirmed by the owner. Do not generalize this observation into a guarantee for other models or software versions. The TV screen is not available to the helper. Full Auto has only been tested against a simulated TV, not end-to-end on physical hardware.

## Files and execution

- `LG-Kids-Pomoc.ps1`: CLI, bilingual prompts, SSDP discovery, pairing, TV remote, Auto, Auto Guided and Manual. It uses a .NET Framework-compatible implementation under Windows PowerShell 5.1 and a .NET implementation under PowerShell 7.
- `Start-Windows.cmd`: starts the built-in Windows PowerShell 5.1. Windows does not need to download PowerShell 7.
- `start.sh` / `Start-macOS.command`: use an installed PowerShell 7 or download a pinned, SHA-256-verified Microsoft portable archive for supported macOS/Linux architectures. `sh ./start.sh` works even without executable bits.
- `windows/Launcher.cs` / `windows/build-exe.cmd`: standalone Windows EXE embeds the main script; it uses the built-in .NET Framework and Windows PowerShell.
- `tests/Smoke.ps1`: tests simulated Auto, Guided and cancellation without contacting a TV. Run with `pwsh -NoProfile -File ./tests/Smoke.ps1`; also test in Windows PowerShell 5.1 when possible.
- `.github/workflows/test.yml`: CI across Windows, Ubuntu and macOS, including Windows 5.1 and launcher compilation.

## Operating constraints

The computer and TV must be on the same local LAN; SSDP discovery can fail and manual IPv4 entry must remain available. Port 3001 uses a TV self-signed certificate accepted without verified identity. This is scoped to the selected TV connection (and on Windows PowerShell 5.1 to matching TV-host requests in the current process). Do not broaden TLS exceptions or suggest using untrusted networks.

Pairing is approved on the TV; credentials must remain in memory and must not be logged, committed or uploaded. Never commit actual TV IP/MAC addresses, serial numbers, pairing keys or PINs. Do not add PIN guessing, automated retries, rooting, exploits or silent factory reset. These are not the project goal. Do not change calibration or service settings.

Auto is intentionally the default per the author's request, and sends a tested-layout sequence without seeing the screen. Preserve the prominent warning and foreground-app checks; do not claim these checks detect a dialog or prove success. Auto Guided must stop if the user cannot confirm the expected screen. After any actual reset, require the user to verify that the desired PIN works and Kids is disabled.

Prefer deterministic simulated tests for remote actions. Never run a live PIN reset against a TV during CI. Test OS-specific startup behavior separately and report accurately which hardware and platforms were tested. Do not silently publish or upload files without explicit user authorization.

## Attribution

Author: Paweł Potoniec — https://www.pawelpotoniec.pl. The source is MIT licensed; preserve the copyright and permission notices as required by `LICENSE`. LG and webOS are third-party names; the project is not affiliated with or endorsed by LG.
