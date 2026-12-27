# LG webOS Kids Recovery

Created by **Paweł Potoniec** · [pawelpotoniec.pl](https://www.pawelpotoniec.pl)

An unofficial helper for recovering a forgotten LG webOS Kids / Family Care PIN using LG's documented reset flow. It connects to a TV on your local network and offers English and Polish interfaces. It does not perform a factory reset.

> This project is not affiliated with LG. It cannot see the TV screen and cannot guarantee that a given model or webOS version supports this flow. **Auto is the default and sends keys without asking**: it assumes the tested LG C3 layout and timing and can select unintended options on other TVs. Choose Auto Guided if you need to verify each step.

## When this tool may help

This project grew out of a real recovery attempt on an **LG OLED65C32LA (C3)**. webOS Kids was active, its PIN was forgotten, and attempting to open normal TV settings displayed a message equivalent to **“This function is temporarily unavailable.”** As a result, LG's standard instructions were difficult to follow: they assume you can reach the Family Care password-reset control.

The TV could still pair with a local network remote. Opening **Family Care / Usage Monitoring** directly made it possible to reach its **Reset Password** control. On that TV, one Up highlighted the control; channel up/up/down/up opened the master-password window. After entering `0313`, the TV returned to the Family Care screen. Up and OK opened the new-password flow, where a new PIN was entered and confirmed. The owner verified that a new PIN was set. The exact menu, navigation and default PIN can differ by webOS version.

Use this helper when you own or manage an LG webOS TV, have forgotten the Kids / Family Care PIN, can pair a local remote and need help reaching LG's documented reset flow. **It is not a guaranteed unlock tool.** Pairing, app access or the reset sequence can be blocked or differ on another TV. The full Auto sequence has been tested with a simulated TV, not end-to-end on physical hardware; the documented recovery was performed interactively on the C3.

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

- **Auto** sends the sequence without questions: open Family Care; press Up; send channel up/up/down/up and `0313`; then send Right, OK, Up three times, OK, `0000`, OK and Home, waiting one second after each of those keys. The intended PIN after a successful reset is `0000`. The app cannot see dialogs or verify that the PIN changed or Kids was disabled; check both on the TV. The sequence depends on the TV layout and may behave differently on other models.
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

### Kiedy warto użyć programu

Program powstał podczas próby odzyskania dostępu do telewizora **LG OLED65C32LA (C3)**. Włączony był webOS Kids, kod PIN został zapomniany, a próba wejścia do zwykłych ustawień kończyła się komunikatem **„Funkcja tymczasowo niedostępna”**. Instrukcja LG zakładała dostęp do panelu Family Care, którego nie dało się wtedy otworzyć zwykłą drogą.

Telewizor pozwolił jednak sparować pilota przez sieć. Bezpośrednie otwarcie **Monitoringu użytkowania / Family Care** umożliwiło przejście do ikony **„Resetuj hasło”**. Na tym modelu jedna strzałka w górę ją zaznaczała, a sekwencja kanałów góra/góra/dół/góra otwierała okno hasła głównego. Po wpisaniu `0313` ekran wrócił do Monitoringu; kolejne **góra i OK** otworzyły ustawianie nowego PIN-u. Nowy kod został wpisany i potwierdzony przez właściciela. Układ i zachowanie innych wersji webOS mogą się różnić.

Użyj narzędzia, jeśli zarządzasz swoim telewizorem LG, nie znasz PIN-u Kids / Family Care, możesz sparować z nim pilota sieciowego i potrzebujesz pomocy w przejściu oficjalnej procedury LG. **Program nie gwarantuje odblokowania.** Pełny tryb Auto sprawdzono na symulowanym TV; na fizycznym C3 procedurę wykonano interaktywnie.

Komputer i włączony telewizor muszą być w **tej samej sieci lokalnej LAN**. Telewizor może być połączony przez Wi-Fi, a komputer kablem, jeśli oba są w tej samej sieci. Sieć gościnna, izolacja urządzeń albo zapora mogą blokować połączenie. Program próbuje wykryć LG przez SSDP; jeśli nie znajdzie urządzenia, podaj jego adres IPv4, np. z listy urządzeń routera. Port TCP 3001 telewizora musi być dostępny.

1. Rozpakuj paczkę. Na Windows uruchom `Start-Windows.cmd` lub samodzielny EXE z wydania. Na macOS albo Debianie otwórz Terminal w folderze programu i wpisz `sh ./start.sh`.
2. Przy starcie wybierz **2 — Polski**, wybierz wykryty TV albo wpisz IP i zaakceptuj prośbę o połączenie na telewizorze.
3. Wybierz **Auto**, **Auto Guided** albo **Manual**. Domyślny tryb Auto wysyła sekwencję bez pytań: po kodzie `0313` naciska PRAWO, OK, trzy razy GÓRA, OK, `0000`, OK i HOME, z sekundową przerwą po każdym z tych przycisków. Jeśli reset się powiedzie, docelowy PIN to `0000`; sprawdź na telewizorze, czy działa i czy Kids jest wyłączony. Program nie widzi ekranu, więc na innym modelu lub przy opóźnieniu może wybrać niewłaściwą opcję. Jeśli chcesz kontrolować kolejne ekrany, wybierz **Auto Guided**.
4. W trybie Auto Guided program otworzy **Monitoring użytkowania / Family Care**.
5. W panelu Monitoringu **zaznacz u góry ikonę „Resetuj hasło”**, ale nie wciskaj OK. Na testowanym telewizorze jedna strzałka w górę wystarczała do jej zaznaczenia. Jeśli u Ciebie jest inaczej, użyj własnej sekwencji strzałek albo zaznacz ją ręcznie. Nie chodzi o X na głównym ekranie webOS Kids.
6. Potwierdź zaznaczenie ikony. Program wyśle kolejno **kanał w górę, w górę, w dół, w górę**. Gdy wyświetli się okno **hasła głównego**, potwierdź to w programie; wyśle wtedy `0313`.
7. Jeśli po `0313` TV wróci do Monitoringu, wybierz odpowiednią opcję w programie. Wyśle ponownie strzałkę w górę, poprosi o sprawdzenie zaznaczenia i naciśnie OK. Gdy pojawi się okno nowego hasła, może wpisać i powtórzyć wybrany PIN, np. `0000`. Sprawdź wynik na TV i wyłącz Kids, jeśli chcesz.

Program nie widzi ekranu. Jeśli oczekiwane okno się nie pojawi, odpowiedz **nie**, aby zatrzymać sekwencję. Nie wpisuj kodu głównego do zwykłego okna PIN-u.

## Privacy and security

The TV's self-signed TLS certificate is accepted without verifying the TV's identity. Use this tool only with your own TV on a trusted network. Pairing keys remain in memory and are not intentionally saved. The TV can refuse requested permissions or fail to show its pairing dialog in Kids mode. The helper does not use or require root, SSH, firmware modification, or PIN guessing. The optional portable runtime is verified against pinned SHA-256 hashes before execution.

The Windows EXE is unsigned and may produce a Windows reputation warning. Its source is `windows/Launcher.cs`; the executable contains the main script as an embedded resource. Build it with `windows/build-exe.cmd` on Windows with .NET Framework 4's C# compiler.

LG's documented PIN procedure: [LG support](https://www.lg.com/pl/wsparcie/informacje-o-gwarancji/rozwiazywanie-problemow/help-library/cs-CT52007311-20155625457041/).

## License and attribution

Created by [Paweł Potoniec](https://www.pawelpotoniec.pl). Copyright (c) 2026 Paweł Potoniec. Released under the [MIT License](LICENSE). Copies or substantial portions of the software must retain the copyright notice and permission notice. MIT permits commercial use and does not require the author's name to appear in an application's user interface.
