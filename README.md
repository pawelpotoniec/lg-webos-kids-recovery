# LG webOS Kids Recovery

An unofficial helper for recovering a forgotten LG webOS Kids / Family Care PIN using LG's documented reset flow. It connects to a TV on your local network and offers English and Polish interfaces. It does not perform a factory reset.

> This project is not affiliated with LG. It cannot see the TV screen and cannot guarantee that a given model or webOS version supports this flow. **Auto is the default and sends keys without asking**: it assumes the tested LG C3 layout and timing and can select unintended options on other TVs. Choose Auto Guided if you need to verify each step.

## Network requirements

Connect the computer and the powered-on TV to the **same local LAN**. Wi-Fi and Ethernet can work together if they belong to the same LAN; guest networks, access-point isolation, firewalls or separate subnets can prevent discovery or control. The helper looks for LG televisions using SSDP. Discovery is not guaranteed: if none appears, enter the TV's IPv4 address manually, e.g. from your router's device list. The local WebSocket service on TCP port 3001 must be reachable.

## Start

Download a release archive and extract all files to the same directory.

- **Windows 10/11:** run `Start-Windows.cmd` or the standalone Windows EXE in Releases. Both use the built-in Windows PowerShell 5.1; no PowerShell 7 download is needed on Windows. The EXE includes the main PowerShell script and needs the built-in .NET Framework 4.
- **macOS:** in Terminal, `cd` to the extracted folder and run `sh ./start.sh`. To use `Start-macOS.command` by double click, first run `chmod +x Start-macOS.command start.sh` in Terminal if executable permissions were lost during extraction.
- **Debian/Linux:** in a terminal, `cd` to the extracted folder and run `sh ./start.sh`. Linux x86-64 and ARM64 are supported by the bootstrapper; other architectures need an existing PowerShell 7 installation.

On Linux/macOS, the launcher finds PowerShell 7 or downloads a **pinned PowerShell 7.5.13 portable archive from Microsoft's official GitHub release**, verifies its SHA-256, and caches it for the current user. Downloading requires internet access; the recovery itself uses the local network. Linux/macOS require `curl` or `wget`, `tar`, and `sha256sum` or `shasum`. An installed PowerShell 7 can also run the script directly:

```powershell
pwsh -NoProfile -File ./LG-Kids-Pomoc.ps1 -AdresIP 192.168.1.100
```

The launchers support Windows x86/x64/ARM64, macOS Intel/Apple Silicon, and Linux x86-64/ARM64. Linux and macOS bootstrap paths have not yet been tested on physical devices; OS version and runtime dependencies may matter. Windows 10/11 are the intended Windows versions. Please report platform-specific failures with OS version, architecture, and error text; do **not** post pairing keys, PINs, serial numbers, or IP addresses.

## Modes

After pairing, choose **Auto** (default), **Auto Guided**, or **Manual**.

- **Auto** sends the C3 sequence without questions: open Family Care; press Up; send channel up/up/down/up and `0313`; press Up and OK after returning to Family Care; enter and confirm `0000`; and attempt to exit Kids with `0000`. It checks the foreground app at several stages, but cannot detect dialogs or confirm that the PIN was changed or Kids was disabled. Verify the result on the television.
- **Auto Guided** asks you to verify the highlighted icon and each relevant TV screen. You may set a different four-digit PIN and choose a different navigation sequence.
- **Manual** exposes remote buttons and individual reset steps.

## Auto Guided

1. Select **English** (default) or **Polski**, choose the TV, and approve the pairing prompt on its screen.
2. Select **Guided automatic mode**. The helper opens **Family Care / Usage Monitoring** (`Monitoring użytkowania`).
3. In the Family Care panel, **highlight the Reset Password icon** at the top without selecting it. On the TV used to develop this helper, one **Up** from the starting selection highlights it. Other TVs may differ: choose manual pointing or enter a custom arrow sequence. This is not the X on the webOS Kids home screen.
4. Confirm the correct icon is highlighted. The helper sends **channel up, channel up, channel down, channel up**.
5. Only when the TV displays the **master password** window, confirm it in the helper. It sends `0313`, the LG-documented master code.
6. If the TV returns to Family Care, choose that option in the helper. It presses Up to highlight Reset Password again, then asks you to confirm before pressing OK. Once the new-PIN window is visible, the helper can send a chosen four-digit PIN such as `0000` and repeat it when prompted. On some versions the password instead resets to `0000` or `1234`. Verify the result on your TV, then turn off Kids if desired.

The helper does not know which screen is visible. If an expected dialog does not appear, answer **no** to stop instead of sending further keys. Manual mode provides navigation and remote buttons. Do not send the master code into an ordinary PIN dialog.

## Polska instrukcja

Komputer i wlaczony telewizor musza byc w **tej samej sieci lokalnej LAN**. Telewizor moze byc polaczony przez Wi-Fi, a komputer kablem, jesli oba sa w tej samej sieci. Siec goscinna, izolacja urzadzen albo zapora moga blokowac polaczenie. Program probuje wykryc LG przez SSDP; jesli nie znajdzie urzadzenia, podaj jego adres IPv4, np. z listy urzadzen routera. Port TCP 3001 telewizora musi byc dostepny.

1. Rozpakuj paczke. Na Windows uruchom `Start-Windows.cmd` lub samodzielny EXE z wydania. Na macOS albo Debianie otworz Terminal w folderze programu i wpisz `sh ./start.sh`.
2. Przy starcie wybierz **2 — Polski**, wybierz wykryty TV albo wpisz IP i zaakceptuj prosbe o polaczenie na telewizorze.
3. Wybierz **Auto**, **Auto Guided** albo **Manual**. Domyslny tryb Auto wysyla cala sekwencje bez pytan: zaklada uklad i czas dzialania testowanego LG C3, ustawia PIN `0000` i probuje wyjsc z Kids. Program nie widzi ekranu, wiec na innym modelu lub przy opoznieniu moze wybrac niewlasciwa opcje. Jesli chcesz kontrolowac kolejne ekrany, wybierz **Auto Guided**.
4. W trybie Auto Guided program otworzy **Monitoring uzytkowania / Family Care**.
5. W panelu Monitoringu **zaznacz u gory ikone „Resetuj haslo”**, ale nie wciskaj OK. Na testowanym telewizorze jedna strzalka w gore wystarczala do jej zaznaczenia. Jesli u Ciebie jest inaczej, uzyj wlasnej sekwencji strzalek albo zaznacz ja recznie. Nie chodzi o X na glownym ekranie webOS Kids.
6. Potwierdz zaznaczenie ikony. Program wysle kolejno **kanal w gore, w gore, w dol, w gore**. Gdy wyswietli sie okno **hasla glownego**, potwierdz to w programie; wysle wtedy `0313`.
7. Jesli po `0313` TV wroci do Monitoringu, wybierz odpowiednia opcje w programie. Wysle ponownie strzalke w gore, poprosi o sprawdzenie zaznaczenia i nacisnie OK. Gdy pojawi sie okno nowego hasla, moze wpisac i powtorzyc wybrany PIN, np. `0000`. Sprawdz wynik na TV i wylacz Kids, jesli chcesz.

Program nie widzi ekranu. Jesli oczekiwane okno sie nie pojawi, odpowiedz **nie**, aby zatrzymac sekwencje. Nie wpisuj kodu glownego do zwyklego okna PIN-u.

## Privacy and security

The TV's self-signed TLS certificate is accepted without verifying the TV's identity. Use this tool only with your own TV on a trusted network. Pairing keys remain in memory and are not intentionally saved. The TV can refuse requested permissions or fail to show its pairing dialog in Kids mode. The helper does not use or require root, SSH, firmware modification, or PIN guessing. The optional portable runtime is verified against pinned SHA-256 hashes before execution.

The Windows EXE is unsigned and may produce a Windows reputation warning. Its source is `windows/Launcher.cs`; the executable contains the main script as an embedded resource. Build it with `windows/build-exe.cmd` on Windows with .NET Framework 4's C# compiler.

LG's documented PIN procedure: [LG support](https://www.lg.com/pl/wsparcie/informacje-o-gwarancji/rozwiazywanie-problemow/help-library/cs-CT52007311-20155625457041/).

## License and attribution

Copyright (c) 2026 Paweł Potoniec. Released under the [MIT License](LICENSE). Copies or substantial portions of the software must retain the copyright notice and permission notice. MIT permits commercial use and does not require the author's name to appear in an application's user interface.
