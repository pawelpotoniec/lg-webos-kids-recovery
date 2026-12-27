<# LG webOS Kids: lokalny pilot i instrukcja odzyskania kodu.
   Nie zapisuje klucza parowania. Uzywaj tylko ze swoim telewizorem. #>
param([string]$AdresIP)

$ErrorActionPreference = 'Stop'
try { [Console]::OutputEncoding = [System.Text.UTF8Encoding]::new() } catch { }

if ($PSVersionTable.PSVersion.Major -lt 7) {
Add-Type -AssemblyName System.Web.Extensions
Add-Type -ReferencedAssemblies 'System.Web.Extensions.dll' -TypeDefinition @'
using System;
using System.Collections.Generic;
using System.IO;
using System.Net;
using System.Net.Security;
using System.Net.Sockets;
using System.Net.WebSockets;
using System.Security.Cryptography.X509Certificates;
using System.Text;
using System.Threading;
using System.Threading.Tasks;
using System.Web.Script.Serialization;

public sealed class LgKidsClient : IDisposable {
    readonly string ip;
    readonly ClientWebSocket ws = new ClientWebSocket();
    readonly JavaScriptSerializer json = new JavaScriptSerializer();
    readonly RemoteCertificateValidationCallback previousCallback;
    ClientWebSocket remote;
    int number;
    public LgKidsClient(string address) {
        IPAddress parsed;
        if (!IPAddress.TryParse(address, out parsed) || parsed.AddressFamily != AddressFamily.InterNetwork)
            throw new ArgumentException("Please enter a valid IPv4 address.");
        ip = parsed.ToString();
        json.MaxJsonLength = 1024 * 1024;
        previousCallback = ServicePointManager.ServerCertificateValidationCallback;
        ServicePointManager.ServerCertificateValidationCallback = ValidateCertificate;
    }
    bool ValidateCertificate(object sender, X509Certificate cert, X509Chain chain, SslPolicyErrors errors) {
        HttpWebRequest request = sender as HttpWebRequest;
        if (request != null && request.RequestUri.Host == ip) return true;
        return previousCallback != null ? previousCallback(sender, cert, chain, errors) : errors == SslPolicyErrors.None;
    }
    static async Task Send(ClientWebSocket sock, string message, CancellationToken token) {
        byte[] bytes = Encoding.UTF8.GetBytes(message);
        await sock.SendAsync(new ArraySegment<byte>(bytes), WebSocketMessageType.Text, true, token);
    }
    static async Task<string> Receive(ClientWebSocket sock, CancellationToken token) {
        using (var buffer = new MemoryStream()) {
            byte[] bytes = new byte[16384]; WebSocketReceiveResult result;
            do {
                result = await sock.ReceiveAsync(new ArraySegment<byte>(bytes), token);
                if (result.MessageType == WebSocketMessageType.Close) throw new IOException("The TV closed the connection.");
                buffer.Write(bytes, 0, result.Count);
                if (buffer.Length > 1024 * 1024) throw new IOException("TV response is too large.");
            } while (!result.EndOfMessage);
            return Encoding.UTF8.GetString(buffer.ToArray());
        }
    }
    Dictionary<string,object> Parse(string text) { return (Dictionary<string,object>)json.DeserializeObject(text); }
    public void Connect() { ConnectAsync().GetAwaiter().GetResult(); }
    async Task ConnectAsync() {
        using (var timeout = new CancellationTokenSource(TimeSpan.FromSeconds(90))) {
            await ws.ConnectAsync(new Uri("wss://" + ip + ":3001/"), timeout.Token);
            var payload = new { pairingType = "PROMPT", forcePairing = true,
                manifest = new { manifestVersion = 1, appVersion = "1.0",
                    permissions = new[] { "LAUNCH", "CONTROL_MOUSE_AND_KEYBOARD", "CONTROL_INPUT_TEXT", "READ_RUNNING_APPS" } } };
            await Send(ws, json.Serialize(new { id="pair", type="register", payload=payload }), timeout.Token);
            while (true) {
                var root = Parse(await Receive(ws, timeout.Token));
                string type = root.ContainsKey("type") ? root["type"] as string : "";
                if (type == "registered") break;
                if (type == "error") throw new IOException(root.ContainsKey("error") ? Convert.ToString(root["error"]) : "Pairing rejected");
            }
            var pointer = Parse(await RequestAsync("ssap://com.webos.service.networkinput/getPointerInputSocket", new { }, timeout.Token));
            var pointerPayload = (Dictionary<string,object>)pointer["payload"];
            var uri = new Uri(Convert.ToString(pointerPayload["socketPath"]));
            if (uri.Host != ip || uri.Scheme != "wss") throw new IOException("The TV returned an unexpected remote address.");
            remote = new ClientWebSocket();
            await remote.ConnectAsync(uri, timeout.Token);
        }
    }
    async Task<string> RequestAsync(string uri, object payload, CancellationToken token) {
        string id = "request-" + (++number).ToString();
        await Send(ws, json.Serialize(new { id=id, type="request", uri=uri, payload=payload }), token);
        while (true) {
            string reply = await Receive(ws, token); var root = Parse(reply);
            if (!root.ContainsKey("id") || Convert.ToString(root["id"]) != id) continue;
            if (root.ContainsKey("type") && Convert.ToString(root["type"]) == "error")
                throw new IOException(root.ContainsKey("error") ? Convert.ToString(root["error"]) : "Request rejected");
            if (root.ContainsKey("payload")) {
                var p = root["payload"] as Dictionary<string,object>;
                if (p != null && p.ContainsKey("returnValue") && p["returnValue"] is bool && !(bool)p["returnValue"])
                    throw new IOException("The TV did not execute the request.");
            }
            return reply;
        }
    }
    public void OpenFamily() {
        using (var timeout = new CancellationTokenSource(TimeSpan.FromSeconds(12)))
            RequestAsync("ssap://system.launcher/launch", new { id="com.webos.app.familycare" }, timeout.Token).GetAwaiter().GetResult();
    }
    public string Foreground() {
        using (var timeout = new CancellationTokenSource(TimeSpan.FromSeconds(12))) {
            var root = Parse(RequestAsync("ssap://com.webos.applicationManager/getForegroundAppInfo", new { }, timeout.Token).GetAwaiter().GetResult());
            var payload = (Dictionary<string,object>)root["payload"];
            return payload.ContainsKey("appId") ? Convert.ToString(payload["appId"]) : "";
        }
    }
    public void Button(string button) {
        if (remote == null || remote.State != WebSocketState.Open) throw new IOException("Remote is not connected.");
        using (var timeout = new CancellationTokenSource(TimeSpan.FromSeconds(5)))
            Send(remote, "type:button\nname:" + button + "\n\n", timeout.Token).GetAwaiter().GetResult();
        Thread.Sleep(250);
    }
    public void Dispose() {
        if (remote != null) remote.Dispose(); ws.Dispose();
        ServicePointManager.ServerCertificateValidationCallback = previousCallback;
    }
}
'@
} else {
Add-Type -TypeDefinition @'
using System;
using System.Collections.Generic;
using System.IO;
using System.Net;
using System.Net.Sockets;
using System.Net.WebSockets;
using System.Text;
using System.Text.Json;
using System.Threading;
using System.Threading.Tasks;

public sealed class LgKidsClient : IDisposable {
    readonly string ip;
    readonly ClientWebSocket ws = new ClientWebSocket();
    ClientWebSocket remote;
    int number;
    public LgKidsClient(string address) {
        if (!IPAddress.TryParse(address, out var parsed) || parsed.AddressFamily != AddressFamily.InterNetwork)
            throw new ArgumentException("Podaj prawidlowy adres IPv4 telewizora.");
        ip = parsed.ToString();
        // Telewizory LG czesto uzywaja certyfikatu z podpisem wlasnym.
        // Wyjatek dotyczy tylko tych dwoch polaczen z adresem wybranym przez uzytkownika.
        ws.Options.RemoteCertificateValidationCallback = (s,c,ch,e) => true;
    }
    static async Task Send(ClientWebSocket sock, string message, CancellationToken token) {
        byte[] bytes = Encoding.UTF8.GetBytes(message);
        await sock.SendAsync(new ArraySegment<byte>(bytes), WebSocketMessageType.Text, true, token);
    }
    static async Task<string> Receive(ClientWebSocket sock, CancellationToken token) {
        using var buffer = new MemoryStream();
        byte[] bytes = new byte[16384]; WebSocketReceiveResult result;
        do {
            result = await sock.ReceiveAsync(new ArraySegment<byte>(bytes), token);
            if (result.MessageType == WebSocketMessageType.Close) throw new IOException("Telewizor zamknal polaczenie.");
            buffer.Write(bytes, 0, result.Count);
            if (buffer.Length > 1024 * 1024) throw new IOException("Odpowiedz telewizora jest zbyt duza.");
        } while (!result.EndOfMessage);
        return Encoding.UTF8.GetString(buffer.ToArray());
    }
    public void Connect() => ConnectAsync().GetAwaiter().GetResult();
    async Task ConnectAsync() {
        using var timeout = new CancellationTokenSource(TimeSpan.FromSeconds(90));
        await ws.ConnectAsync(new Uri($"wss://{ip}:3001/"), timeout.Token);
        var payload = new { pairingType = "PROMPT", forcePairing = true,
            manifest = new { manifestVersion = 1, appVersion = "1.0",
                permissions = new[] { "LAUNCH", "CONTROL_MOUSE_AND_KEYBOARD", "CONTROL_INPUT_TEXT", "READ_RUNNING_APPS" } } };
        await Send(ws, JsonSerializer.Serialize(new { id="pair", type="register", payload }), timeout.Token);
        while (true) {
            using var doc = JsonDocument.Parse(await Receive(ws, timeout.Token));
            var root = doc.RootElement;
            string type = root.GetProperty("type").GetString();
            if (type == "registered") break;
            if (type == "error") throw new IOException(root.TryGetProperty("error", out var error) ? error.GetString() : "Parowanie odrzucone");
        }
        string reply = await RequestAsync("ssap://com.webos.service.networkinput/getPointerInputSocket", new { }, timeout.Token);
        using var pointer = JsonDocument.Parse(reply);
        var uri = new Uri(pointer.RootElement.GetProperty("payload").GetProperty("socketPath").GetString());
        if (uri.Host != ip || uri.Scheme != "wss") throw new IOException("Telewizor zwrocil nieoczekiwany adres pilota.");
        remote = new ClientWebSocket();
        remote.Options.RemoteCertificateValidationCallback = (s,c,ch,e) => true;
        await remote.ConnectAsync(uri, timeout.Token);
    }
    async Task<string> RequestAsync(string uri, object payload, CancellationToken token) {
        string id = "request-" + (++number).ToString();
        await Send(ws, JsonSerializer.Serialize(new { id, type="request", uri, payload }), token);
        while (true) {
            string reply = await Receive(ws, token);
            using var doc = JsonDocument.Parse(reply); var root = doc.RootElement;
            if (!root.TryGetProperty("id", out var responseId) || responseId.GetString() != id) continue;
            if (root.GetProperty("type").GetString() == "error")
                throw new IOException(root.TryGetProperty("error", out var e) ? e.GetString() : "Polecenie odrzucone");
            if (root.TryGetProperty("payload", out var p) && p.TryGetProperty("returnValue", out var ok) && ok.ValueKind == JsonValueKind.False)
                throw new IOException("Telewizor nie wykonal polecenia: " + p.ToString());
            return reply;
        }
    }
    public void OpenFamily() {
        using var timeout = new CancellationTokenSource(TimeSpan.FromSeconds(12));
        RequestAsync("ssap://system.launcher/launch", new { id="com.webos.app.familycare" }, timeout.Token).GetAwaiter().GetResult();
    }
    public string Foreground() {
        using var timeout = new CancellationTokenSource(TimeSpan.FromSeconds(12));
        string reply = RequestAsync("ssap://com.webos.applicationManager/getForegroundAppInfo", new { }, timeout.Token).GetAwaiter().GetResult();
        using var doc = JsonDocument.Parse(reply);
        var payload = doc.RootElement.GetProperty("payload");
        return payload.TryGetProperty("appId", out var appId) ? appId.GetString() : "";
    }
    public void Button(string button) {
        if (remote == null || remote.State != WebSocketState.Open) throw new IOException("Pilot nie jest polaczony.");
        using var timeout = new CancellationTokenSource(TimeSpan.FromSeconds(5));
        Send(remote, "type:button\nname:" + button + "\n\n", timeout.Token).GetAwaiter().GetResult();
        Thread.Sleep(250);
    }
    public void Dispose() { if (remote != null) remote.Dispose(); ws.Dispose(); }
}
'@
}

function Find-LgTv {
    $udp = [Net.Sockets.UdpClient]::new()
    try {
        $udp.Client.ReceiveTimeout = 800
        $query = "M-SEARCH * HTTP/1.1`r`nHOST: 239.255.255.250:1900`r`nMAN: `"ssdp:discover`"`r`nMX: 2`r`nST: ssdp:all`r`n`r`n"
        $bytes = [Text.Encoding]::ASCII.GetBytes($query)
        [void]$udp.Send($bytes, $bytes.Length, '239.255.255.250', 1900)
        $deadline = [DateTime]::UtcNow.AddSeconds(4)
        $found = @{}
        while ([DateTime]::UtcNow -lt $deadline) {
            try {
                $ep = [Net.IPEndPoint]::new([Net.IPAddress]::Any, 0)
                $answer = [Text.Encoding]::UTF8.GetString($udp.Receive([ref]$ep))
                if ($answer -match '(?i)lge|webos|lg smart|lg electronics') { $found[$ep.Address.ToString()] = $true }
            } catch [Net.Sockets.SocketException] { }
        }
        return @($found.Keys | Sort-Object)
    } finally { $udp.Dispose() }
}

$text = @{
 en = @{
  title='LG webOS Kids - PIN recovery'; intro='Connect this computer and the powered-on TV to the same network. Pairing keys are not saved.'
  cert='The TV certificate is accepted without identity verification. Use a trusted network and your own TV.'
  searching='Searching for LG TVs via SSDP...'; pick='Enter a list number or TV IPv4 address'; none='No TV found automatically. You can enter its IP address manually.'; ip='TV IPv4 address'
  connect='Connecting to {0}. Approve the connection request on the TV.'; connected='Connected. Availability depends on TV model and webOS version.'
  menu='[1] Auto (default)    [2] Auto Guided    [3] Manual    [0] Exit'; choose='Choose an option (1/2/3/0; Enter = Auto)'; bad='Unknown option.'
  opening='Opening Family Care (Usage Monitoring)...'; openerror='The TV could not open Family Care: {0}'
  opencheck='Is Family Care visible and ready to select Reset Password? (y/n)'; nav='Highlight the reset icon: [1] one UP (default)  [2] manual cursor  [3] custom arrows  [0] cancel'; navprompt='Your choice'; custom='Enter arrows separated by spaces, e.g. UP UP RIGHT'; invalid='Invalid sequence. Allowed: UP DOWN LEFT RIGHT (maximum 20 keys).'
  manualplace='Highlight Reset Password / Back in Family Care using the TV remote, without pressing OK.'
  selected='Is the correct reset icon highlighted on the TV? (y/n)'; channels='Sending CHANNEL UP, UP, DOWN, UP...'; mastercheck='Is the MASTER PASSWORD entry window visible? (y/n)'; master='Sending the LG master code 0313...'
  after='On the TV: [1] New PIN entry is open  [2] Returned to Family Care  [3] Reset finished  [0] Cancel'; pin='Enter the new four-digit PIN (default 0000)'; invalidpin='The PIN must contain exactly four digits.'
  reselect='Highlighting Reset Password again with UP...'; pinwindow='Is the new-PIN entry window visible? (y/n)'
  autowarn='AUTO sends keys without seeing the screen. It assumes the tested LG C3 layout and sets PIN 0000. Other layouts or delays may cause unintended actions. Use Auto Guided if unsure.'
  autostart='Running automatic reset...'; autostop='Stopped: Family Care is not the active app or cannot be verified.'; autoexit='Trying to exit Kids with the new PIN...'; autoexitmanual='Could not confirm the Kids screen. Exit Kids manually with PIN 0000 if the reset succeeded.'; autofinish='Sequence sent. Verify on the TV that Kids is off and the new PIN 0000 works; success is not detected automatically.'
  okcheck='Does the TV require pressing OK for these digits? (y/n)'; repeatcheck='Does the TV ask you to enter the new PIN again? (y/n)'; verify='Check the TV result. If successful, turn off Kids and verify the new PIN in Family Care.'
  canceled='Stopped. No further buttons were sent.'; manualhead='MANUAL REMOTE'; manualhelp='Commands: FAMILY, UP, DOWN, LEFT, RIGHT, OK, BACK, HOME, 0-9, CHANNELS, MASTER, HELP, MENU.'
  command='Command'; familySent='Launch requested. Check the TV.'; channelsSent='Sequence sent. Check the TV.'; masterSent='0313 sent. Check the TV.'; manualMaster='Is the MASTER PASSWORD entry window visible? (y/n)'; error='TV error: {0}'
  fail='Connection failed: {0}'; failhint='Check the TV IP, network and TV pairing prompt. The model or webOS version may not support this method.'; press='Press Enter to return to the menu'; yes='y'
 }
 pl = @{
  title='LG webOS Kids - odzyskiwanie PIN-u'; intro='Komputer i wlaczony TV musza byc w tej samej sieci. Klucze parowania nie sa zapisywane.'
  cert='Certyfikat TV jest akceptowany bez weryfikacji tozsamosci. Uzywaj w zaufanej sieci i ze swoim TV.'
  searching='Szukam telewizorow LG przez SSDP...'; pick='Podaj numer z listy albo adres IPv4 TV'; none='Nie znaleziono TV automatycznie. Mozesz wpisac adres IP recznie.'; ip='Adres IPv4 TV'
  connect='Lacze z {0}. Zatwierdz prosbe o polaczenie na telewizorze.'; connected='Polaczono. Dostepnosc funkcji zalezy od modelu i wersji webOS.'
  menu='[1] Auto (domyslnie)    [2] Auto Guided    [3] Manual    [0] Koniec'; choose='Wybor (1/2/3/0; Enter = Auto)'; bad='Nieznana opcja.'
  opening='Otwieram Monitoring uzytkowania (Family Care)...'; openerror='Telewizor nie otworzyl Monitoringu: {0}'
  opencheck='Czy widzisz Monitoring i mozesz zaznaczyc Resetuj haslo? (t/n)'; nav='Zaznaczanie ikony resetu: [1] raz GORA (domyslnie)  [2] recznie kursorem  [3] wlasne strzalki  [0] anuluj'; navprompt='Wybor'; custom='Podaj strzalki oddzielone spacjami, np. GORA GORA PRAWO'; invalid='Nieprawidlowa sekwencja. Dozwolone: GORA DOL LEWO PRAWO (maks. 20).'
  manualplace='Zaznacz na TV Resetuj haslo / Wstecz w Monitoringu, bez naciskania OK.'
  selected='Czy wlasciwa ikona resetu jest zaznaczona na TV? (t/n)'; channels='Wysylam KANAL GORA, GORA, DOL, GORA...'; mastercheck='Czy widzisz okno HASLA GLOWNEGO? (t/n)'; master='Wysylam kod glowny LG 0313...'
  after='Na TV: [1] Otwarte nowe haslo  [2] Powrot do Monitoringu  [3] Reset zakonczony  [0] Anuluj'; pin='Podaj nowy czterocyfrowy PIN (domyslnie 0000)'; invalidpin='PIN musi zawierac dokladnie cztery cyfry.'
  reselect='Zaznaczam Resetuj haslo ponownie strzalka GORA...'; pinwindow='Czy widzisz okno wpisania nowego PIN-u? (t/n)'
  autowarn='AUTO wysyla klawisze bez podgladu. Zaklada uklad przetestowanego LG C3 i ustawia PIN 0000. Inny uklad lub opoznienia moga spowodowac niezamierzone dzialania. W razie watpliwosci wybierz Auto Guided.'
  autostart='Uruchamiam automatyczny reset...'; autostop='Przerwano: Monitoring uzytkowania nie jest aktywny lub nie mozna tego sprawdzic.'; autoexit='Probuje wyjsc z Kids nowym PIN-em...'; autoexitmanual='Nie udalo sie potwierdzic ekranu Kids. Jesli reset sie udal, wyjdz z Kids recznie PIN-em 0000.'; autofinish='Wyslano sekwencje. Sprawdz na TV, czy Kids jest wylaczony i czy nowy PIN 0000 dziala; program nie potwierdza sukcesu automatycznie.'
  okcheck='Czy telewizor wymaga nacisniecia OK po cyfrach? (t/n)'; repeatcheck='Czy TV prosi o ponowne wpisanie nowego PIN-u? (t/n)'; verify='Sprawdz komunikat na TV. Po sukcesie wylacz Kids i sprawdz nowy PIN w Family Care.'
  canceled='Przerwano. Nie wyslano dalszych przyciskow.'; manualhead='PILOT RECZNY'; manualhelp='Polecenia: FAMILY, GORA, DOL, LEWO, PRAWO, OK, WSTECZ, HOME, 0-9, KANALY, MASTER, POMOC, MENU.'
  command='Polecenie'; familySent='Wyslano polecenie otwarcia. Sprawdz ekran TV.'; channelsSent='Wyslano sekwencje. Sprawdz ekran TV.'; masterSent='Wyslano 0313. Sprawdz ekran TV.'; manualMaster='Czy widzisz okno HASLA GLOWNEGO? (t/n)'; error='Blad TV: {0}'
  fail='Nie udalo sie polaczyc: {0}'; failhint='Sprawdz IP, siec i prosbe o parowanie na TV. Nie kazdy model/webOS obsluguje te metode.'; press='Nacisnij Enter, aby wrocic do menu'; yes='t'
 }
}
Write-Host "`n[1] English (default)    [2] Polski" -ForegroundColor Cyan
$languageInput = Read-Host 'Language / Jezyk'
$language = if ($languageInput -eq '2' -or $languageInput -match '^(pl|polski)$') { 'pl' } else { 'en' }
$t = $text[$language]
function Show-Header([string]$title) {
    Write-Host "`n============================================================" -ForegroundColor Cyan
    Write-Host ("  " + $title) -ForegroundColor Cyan
    Write-Host "============================================================" -ForegroundColor Cyan
}
function Confirm-Tv([string]$prompt) {
    $answer = Read-Host $prompt
    if ($null -eq $answer) { return $false }
    return ($answer.Trim().ToLowerInvariant() -in @($t.yes, 'yes', 'tak'))
}
function Send-Channels { foreach ($k in @('CHANNELUP','CHANNELUP','CHANNELDOWN','CHANNELUP')) { $client.Button($k) } }
function Send-Digits([string]$digits) { foreach ($digit in $digits.ToCharArray()) { $client.Button([string]$digit) } }
function Test-FamilyForeground {
    try { return $client.Foreground() -eq 'com.webos.app.familycare' } catch { return $false }
}
function Invoke-Auto {
    Show-Header 'AUTO'
    Write-Host $t.autowarn -ForegroundColor Yellow
    Write-Host $t.autostart
    $client.OpenFamily()
    Start-Sleep -Seconds 2
    if (-not (Test-FamilyForeground)) { Write-Host $t.autostop -ForegroundColor Red; return }
    $client.Button('UP')
    Send-Channels
    Start-Sleep -Seconds 1
    Send-Digits '0313'
    Start-Sleep -Seconds 2
    if (-not (Test-FamilyForeground)) { Write-Host $t.autostop -ForegroundColor Red; return }
    $client.Button('UP')
    $client.Button('ENTER')
    Start-Sleep -Seconds 1
    if (-not (Test-FamilyForeground)) { Write-Host $t.autostop -ForegroundColor Red; return }
    Send-Digits '0000'
    $client.Button('ENTER')
    Start-Sleep -Seconds 1
    if (-not (Test-FamilyForeground)) { Write-Host $t.autostop -ForegroundColor Red; return }
    Send-Digits '0000'
    $client.Button('ENTER')
    Start-Sleep -Seconds 2
    $front = $client.Foreground()
    if ($front -eq 'com.webos.app.familycare') {
        $client.Button('BACK')
        Start-Sleep -Seconds 2
        $front = $client.Foreground()
    }
    if ($front -ne 'com.webos.app.kidshome') { Write-Host $t.autoexitmanual -ForegroundColor Yellow; return }
    Write-Host $t.autoexit
    $client.Button('UP')
    $client.Button('UP')
    $client.Button('ENTER')
    Start-Sleep -Seconds 1
    Send-Digits '0000'
    $client.Button('ENTER')
    Write-Host $t.autofinish -ForegroundColor Yellow
}
function Invoke-Guided {
    Show-Header $t.title
    Write-Host $t.opening
    try { $client.OpenFamily() } catch { Write-Host ($t.openerror -f $_.Exception.GetBaseException().Message) -ForegroundColor Red; return }
    if (-not (Confirm-Tv $t.opencheck)) { Write-Host $t.canceled; return }
    Write-Host $t.nav
    $nav = Read-Host $t.navprompt
    if ($null -eq $nav -or $nav -eq '0') { Write-Host $t.canceled; return }
    switch ($nav) {
      { $_ -in @('', '1') } { $client.Button('UP') }
      '2' { Write-Host $t.manualplace }
      '3' {
        $seq = Read-Host $t.custom
        if ([string]::IsNullOrWhiteSpace($seq)) { Write-Host $t.invalid; return }
        $map = @{ UP='UP'; DOWN='DOWN'; LEFT='LEFT'; RIGHT='RIGHT'; GORA='UP'; DOL='DOWN'; LEWO='LEFT'; PRAWO='RIGHT' }
        $keys = @($seq.ToUpperInvariant().Trim() -split '[\s,]+')
        if ($keys.Count -gt 20 -or @($keys | Where-Object { -not $map.ContainsKey($_) }).Count -gt 0) { Write-Host $t.invalid; return }
        foreach ($key in $keys) { $client.Button($map[$key]) }
      }
      default { Write-Host $t.bad; return }
    }
    if (-not (Confirm-Tv $t.selected)) { Write-Host $t.canceled; return }
    Write-Host $t.channels
    Send-Channels
    if (-not (Confirm-Tv $t.mastercheck)) { Write-Host $t.canceled; return }
    Write-Host $t.master
    Send-Digits '0313'
    Write-Host $t.after
    $step = Read-Host $t.navprompt
    if ($step -eq '2') {
        Write-Host $t.reselect
        $client.Button('UP')
        if (-not (Confirm-Tv $t.selected)) { Write-Host $t.canceled; return }
        $client.Button('ENTER')
        if (-not (Confirm-Tv $t.pinwindow)) { Write-Host $t.canceled; return }
        $step = '1'
    }
    if ($step -eq '1') {
        $pin = Read-Host $t.pin
        if ([string]::IsNullOrWhiteSpace($pin)) { $pin = '0000' }
        if ($pin -notmatch '^\d{4}$') { Write-Host $t.invalidpin; return }
        Send-Digits $pin
        if (Confirm-Tv $t.okcheck) { $client.Button('ENTER') }
        if (Confirm-Tv $t.repeatcheck) { Send-Digits $pin; if (Confirm-Tv $t.okcheck) { $client.Button('ENTER') } }
    } elseif ($step -ne '3') { Write-Host $t.canceled; return }
    Write-Host $t.verify -ForegroundColor Yellow
}
function Invoke-Manual {
    Show-Header $t.manualhead
    Write-Host $t.manualhelp
    while ($true) {
        $line = Read-Host $t.command
        if ($null -eq $line) { return }
        $command = $line.Trim().ToUpperInvariant()
        if ($command -in @('MENU','EXIT','KONIEC','Q')) { return }
        try {
            switch -Regex ($command) {
                '^FAMILY$' { $client.OpenFamily(); Write-Host $t.familySent; break }
                '^(CHANNELS|KANALY)$' { Send-Channels; Write-Host $t.channelsSent; break }
                '^MASTER$' { if (Confirm-Tv $t.manualMaster) { Send-Digits '0313'; Write-Host $t.masterSent } else { Write-Host $t.canceled }; break }
                '^(UP|GORA)$' { $client.Button('UP'); break }
                '^(DOWN|DOL)$' { $client.Button('DOWN'); break }
                '^(LEFT|LEWO)$' { $client.Button('LEFT'); break }
                '^(RIGHT|PRAWO)$' { $client.Button('RIGHT'); break }
                '^OK$' { $client.Button('ENTER'); break }
                '^(BACK|WSTECZ)$' { $client.Button('BACK'); break }
                '^HOME$' { $client.Button('HOME'); break }
                '^[0-9]$' { $client.Button($command); break }
                '^(HELP|POMOC)$' { Write-Host $t.manualhelp; break }
                default { Write-Host $t.bad }
            }
        } catch { Write-Host ($t.error -f $_.Exception.GetBaseException().Message) -ForegroundColor Red }
    }
}
Show-Header $t.title
Write-Host $t.intro
Write-Host $t.cert
if (-not $AdresIP) {
    Write-Host "`n$($t.searching)"
    $devices = @(Find-LgTv)
    if ($devices.Count -gt 0) {
        for ($i=0; $i -lt $devices.Count; $i++) { Write-Host ("  {0}. {1}" -f ($i+1), $devices[$i]) }
        $selection = Read-Host $t.pick
        $n = 0
        if ([int]::TryParse($selection, [ref]$n) -and $n -ge 1 -and $n -le $devices.Count) { $AdresIP = $devices[$n-1] }
        else { $AdresIP = $selection }
    } else {
        Write-Host $t.none
        $AdresIP = Read-Host $t.ip
    }
}

$client = $null
$exitCode = 0
try {
    $client = [LgKidsClient]::new($AdresIP.Trim())
    Write-Host ("`n" + ($t.connect -f $AdresIP)) -ForegroundColor Yellow
    $client.Connect()
    Write-Host $t.connected -ForegroundColor Green
    while ($true) {
        Show-Header $t.title
        Write-Host $t.autowarn -ForegroundColor Yellow
        Write-Host $t.menu
        $choice = Read-Host $t.choose
        if ($null -eq $choice -or $choice -eq '0') { break }
        try {
            switch ($choice) {
                { $_ -in @('', '1') } { Invoke-Auto }
                '2' { Invoke-Guided }
                '3' { Invoke-Manual }
                default { Write-Host $t.bad }
            }
        } catch { Write-Host ($t.error -f $_.Exception.GetBaseException().Message) -ForegroundColor Red }
    }
} catch {
    $exitCode = 1
    Write-Host ($t.fail -f $_.Exception.GetBaseException().Message) -ForegroundColor Red
    Write-Host $t.failhint
} finally { if ($null -ne $client) { $client.Dispose() } }
if ($exitCode -ne 0) { exit $exitCode }
