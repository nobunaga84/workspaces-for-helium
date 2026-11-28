param([ValidateSet("Default", "Dcheck")][string]$OutDir = "Default", [string]$Tag = "w8", [double]$IdleMinutes = 15)
# Wish 8 (patch 116, <local-path>\Helium-workspace\wish8-design.md): a restart loads no page. On a throwaway copy of the smoke
# profile (made-up data; Sessions emptied, no Favorites of its own), every page is check-c14's local\c14-pages\page.html
# (?name, titled "name" with spaces) served by local\w8-server.py (http.server + Cache-Control: no-store, so no load can
# come from the disk cache unseen), whose stderr -- one "GET /page.html?<name> " line per request -- is the request
# log: a page that loads is a line there, whatever the browser says. Real keys and one
# right-click menu (the Favorite), so it starts only when <local-path>\Helium-workspace\e17-pc-free.ps1 says FREE (a person
# starting it passes -IdleMinutes 0 and lets go of the mouse and keyboard). Every restart passes --restore-last-session
# and must log exactly one new session restore with a window (Chromium's sessions.event_log), else the row FAILs.
#   S   first start, in Canary (not Home: Home is also the fallback): w8-a, w8-b, w8-fav opened, w8-fav made a Favorite,
#       w8-c opened and in front; the browser closed with its X.
#   R1  restart: 0 page requests; the log's "restart: a stand-in New Tab in '<Canary>'"; the window on Canary; the tab
#       in front VISIBLE (a hidden window -- the display off -- loads nothing either, so 0 alone proves nothing); all
#       four pages still open. Red before 116: a request (which page is printed -- the owner's "first favorite").
#   R2  w8-c shown through DevTools: exactly 1 request (w8-c); "the untouched stand-in New Tab closed"; no New Tab page
#       left; no "archived" line. Closed.
#   R3  restart, an address typed into the stand-in (Ctrl+L, w8-d, Enter), w8-a shown: w8-d stays (a used stand-in is a
#       normal tab), no "closed" line. Then w8-fav shown, closed with the Favorite in front.
#   R4  restart: 0 requests; the stand-in in Home ('default'), the window on Home -- today's restart with a Favorite in
#       front lands on Home too.
#   R5  (wish 8b, patch 117) in R4's start, Shift+Alt+2 (Work: never visited since the restart, its only tab on screen
#       the sleeping Favorite w8-fav): 0 page requests; "switch: a stand-in New Tab in '<Work>'"; the window on Work; a
#       New Tab page in front. Red before 117: 1 request (w8-fav, the top Favorite).
#   R6  Shift+Alt+1 (Home), then Shift+Alt+2 (Work), each stand-in left untouched: 0 requests; the restart's stand-in
#       closed once, a switch's closed twice, 3 "switch: a stand-in" lines; as many New Tab pages as after R5.
#   R7  restart (not on Canary), w8-fav shown (1 request: w8-fav), Shift+Alt+3 (Canary, a first visit): no other
#       request, no switch stand-in, w8-fav still in front (an awake page wins). Passes before 117 too: a guard.
#   R8  w8-a shown (1 request), Shift+Alt+2, Shift+Alt+3: no other request, w8-a in front, the window on Canary (a later
#       visit keeps its place). Passes before 117 too: a guard.
#   Z   0 crash markers (case-sensitive) in every run log.
# Logs: <local-path>\Helium-workspace\<Tag>[-dcheck]-<s|r1|r3|r4|r7>-run.log, requests <Tag>[-dcheck]-requests.txt.
#   pwsh -NoProfile -File <local-path>\Helium-workspace\helium\local\check-w8.ps1 [-OutDir Dcheck] [-IdleMinutes 0]
. "$PSScriptRoot\e18-lib.ps1"
$ws     = "<local-path>\Helium-workspace"
$here   = $PSScriptRoot
$src    = "$ws\helium-windows\build\src"
$bin    = "$src\out\$OutDir"
$exe    = "$bin\chrome.exe"
$smoke  = "$ws\testprofile-e15b-smoke"
$suffix = "$(if ($OutDir -eq 'Dcheck') { '-dcheck' })"
$prof   = "$ws\testprofile-$Tag$suffix"
$reqLog = "$ws\$Tag$suffix-requests.txt"
$homeWs = "default"
$canary = "1e3d7c57-09e3-4b83-b510-5b2ccaad0b56"
$slow   = if ($OutDir -eq "Dcheck") { 3 } else { 1 }
$active = "\[workspaces\] active workspace -> '([^']*)'"
$wsLine = "\[workspaces\] (?:active workspace ->|a window opens on workspace) '([^']*)'"
$standIn = "\[workspaces\] restart: a stand-in New Tab in '([^']*)'"
$closed = "\[workspaces\] restart: the untouched stand-in New Tab closed"
$work   = "2ab592d4-a80b-4a1d-aeaa-6acd51c12134"
$swIn   = "\[workspaces\] switch: a stand-in New Tab in '([^']*)'"
$swClosed = "\[workspaces\] switch: the untouched stand-in New Tab closed"
$markers = "Check failed|FATAL|ReentrancyCheck|NOTREACHED|dangling"
$script:log = ""; $script:failed = 0; $script:passed = 0; $script:bpid = 0; $script:port = 0; $script:pagePort = 0
$script:server = $null; $script:main = [IntPtr]::Zero; $script:since = 0; $script:markerTotal = 0; $script:markerLogs = @()
function Say([string]$s) { Write-Host $s }
function Verdict($name, $ok) { if ($ok) { Say "PASS  $name"; $script:passed++ } else { Say "FAIL  $name"; $script:failed++ } }
function Abort([string]$why) { Say "ABORT: $why"; exit 1 }
function Count([string]$re) { if (-not (Test-Path -LiteralPath $script:log)) { return 0 }; @(Select-String -LiteralPath $script:log -Pattern $re).Count }
function WaitLog([string]$re, [int]$n = 1, [int]$s = 15) {
    $t0 = Get-Date
    while (((Get-Date) - $t0).TotalSeconds -lt $s * $slow) { if ((Count $re) -ge $n) { return $true }; Start-Sleep -Milliseconds 300 }
    $false
}
function Last([string]$re) { if (Test-Path -LiteralPath $script:log) { @(Select-String -LiteralPath $script:log -Pattern $re | Select-Object -Last 1 | ForEach-Object { $_.Matches[0] }) } }
function Grp([string]$re) { $m = @(Last $re); if ($m.Count) { @($m[0].Groups | ForEach-Object { $_.Value }) } else { @() } }
function ActiveWs { $g = Grp $active; if ($g.Count) { $g[1] } else { "" } }
# The window's workspace: the last switch, or the one it opened on when it never switched.
function WindowWs { $g = Grp $wsLine; if ($g.Count) { $g[1] } else { "" } }
function Msaa([IntPtr]$h, [object[]]$a) { & powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$here\msaa-press.ps1" -Profile $prof -Window ([long]$h) @a }
function Nodes([IntPtr]$h) { ParseMsaaNodes @(Msaa $h @("-List", "-Rect")) }
# The first shown node matching `re` in the browser's other windows (a menu), pressed via MSAA (check-c14's).
function OtherPress([IntPtr]$main, [string]$re) {
    $t0 = Get-Date
    do {
        foreach ($w in [E18Input]::Others([uint32]$script:bpid, $main)) {
            $n = @(Nodes $w | Where-Object { $_.shown -and $_.name -match $re }) | Select-Object -First 1
            if ($n) { return "'$($n.name)' $(Msaa $w @('-Name', $n.name, '-Role', $n.role))" }
        }
        Start-Sleep -Milliseconds 500
    } while (((Get-Date) - $t0).TotalSeconds -lt 5 * $slow)
    "nothing matching '$re'"
}
# Keys to the browser's window in front, through SendKeys ("%+3" is Shift+Alt+3) -- never to another window.
function Keys([string]$k) {
    if ([W8Fg]::Pid() -ne $script:bpid) { return "not sent: the window in front is not the browser's" }
    [System.Windows.Forms.SendKeys]::SendWait($k); Start-Sleep -Milliseconds (500 * $slow); "sent"
}
# A workspace by its shortcut; the run stops when it does not show.
function Go([string]$k, [string]$guid) {
    $c = Count $active; $r = Keys $k
    if (-not ((WaitLog $active ($c + 1) 10) -and (ActiveWs) -eq $guid)) { throw "$k did not show workspace '$guid' ($r)" }
    Start-Sleep (1 * $slow)
}
# check-114's Serve, through w8-server.py (Cache-Control: no-store: a restored tab cannot come from the disk cache
# unseen, as it did in the first red run), with the server's stderr (its request log) kept and no window of its own.
function Serve([string]$dir) {
    $l = [System.Net.Sockets.TcpListener]::new([System.Net.IPAddress]::Loopback, 0); $l.Start(); $script:pagePort = $l.LocalEndpoint.Port; $l.Stop()
    Remove-Item -LiteralPath $reqLog, "$reqLog.out" -EA SilentlyContinue
    $p = Start-Process python -ArgumentList "-u", "$here\w8-server.py", $script:pagePort, $dir -NoNewWindow -RedirectStandardError $reqLog -RedirectStandardOutput "$reqLog.out" -PassThru
    foreach ($i in 1..20) {
        Start-Sleep -Milliseconds 500
        try { if ((Invoke-WebRequest -UseBasicParsing -TimeoutSec 3 "http://127.0.0.1:$($script:pagePort)/page.html").StatusCode -eq 200) { return $p } } catch {}
    }
    Stop-Process -Id $p.Id -EA SilentlyContinue
    $null
}
# The request log: lines so far, and the page names requested after line `from` (the probe's bare /page.html is no page).
function Mark { if (Test-Path -LiteralPath $reqLog) { @(Get-Content -LiteralPath $reqLog).Count } else { 0 } }
function Requests([int]$from) {
    if (-not (Test-Path -LiteralPath $reqLog)) { return @() }
    @(Get-Content -LiteralPath $reqLog | Select-Object -Skip $from | Where-Object { $_ -match 'GET /page\.html\?([\w-]+) ' } | ForEach-Object { $Matches[1] })
}
function Url([string]$n) { "http://127.0.0.1:$($script:pagePort)/page.html?$n" }
function Base { "http://127.0.0.1:$($script:port)/json" }
function Targets { try { @((Invoke-RestMethod -TimeoutSec 10 "$(Base)/list") | Where-Object { $_.type -eq "page" }) } catch { @() } }
function Short([string]$u) { if ($u -match '/page\.html\?([\w-]+)') { $Matches[1] } else { $u } }
function Target([string]$n) { @(Targets | Where-Object { (Short $_.url) -eq $n }) | Select-Object -First 1 }
function Has([string]$n) { @(Targets | Where-Object { (Short $_.url) -eq $n }).Count }
function NewTab([string]$n) {
    $t = try { Invoke-RestMethod -Method Put -TimeoutSec 10 -Uri "$(Base)/new?$([uri]::EscapeDataString((Url $n)))" } catch { $null }
    if (-not $t) { throw "DevTools opened no tab for '$n'" }
    $t0 = Get-Date
    while (-not (PageReady (Base) $t ($n -replace "-", " ")) -and ((Get-Date) - $t0).TotalSeconds -lt 10 * $slow) { Start-Sleep -Milliseconds 300 }
    Start-Sleep -Milliseconds (500 * $slow)
    $t
}
function Show($t) { if ($t) { try { $null = Invoke-RestMethod -TimeoutSec 10 "$(Base)/activate/$($t.id)" } catch {} }; Start-Sleep -Milliseconds (500 * $slow) }
# The tab in front, by document.visibilityState: the target that says "visible" ("none" when none does, "a+b" when two
# do). -Restart asks only New Tab pages and the pages in `loaded` (the request log's): after a restart the session's
# tabs are asleep, and a DevTools evaluate on a tab with no page waits out its timeouts (and must not be what wakes it).
function FrontState([switch]$Restart, [string[]]$loaded = @()) {
    $v = @(Targets | Where-Object { -not $Restart -or $_.url -match '^chrome://(newtab|new-tab-page)' -or (Short $_.url) -in $loaded } | Where-Object { (Evaluate $_.webSocketDebuggerUrl "document.visibilityState") -eq "visible" } | ForEach-Object { Short $_.url })
    if ($v.Count) { $v -join "+" } else { "none" }
}
# Page `n`'s row made a favorite, as check-114 does: a right-click on its Today row, the menu's Add to Favorites.
function Favorite([IntPtr]$main, [string]$n) {
    $title = $n -replace "-", " "
    $row = @(Nodes $main | Where-Object { $_.shown -and $_.role -eq 0x25 -and $_.name -like "$title*" }) | Select-Object -First 1
    $m = if ($row) { [E18Input]::Click($main, $row.l + [int]($row.w / 3), $row.t + [int]($row.h / 2), $true) } else { "no Today tab '$title' drawn" }
    Start-Sleep -Milliseconds (800 * $slow)
    $m += "; $(OtherPress $main '^Add to Favorites$')"
    Start-Sleep (1 * $slow)
    @($m, [bool]@(Nodes $main | Where-Object { $_.role -eq 0x25 -and $_.name -like "$title*Pinned*" }).Count)
}
# check-b1's record of Chromium's own session restores (sessions.event_log, type 1 kRestore with a window).
function Prefs([string[]]$a) { & python -I "$here\prefs.py" "$prof\Default\Preferences" @a }
function EventLog { @("$(Prefs @('sessions.event_log'))" | ConvertFrom-Json) }
function LastEventTime { [int64](@(EventLog | ForEach-Object { [int64]$_.time }) + 0 | Measure-Object -Maximum).Maximum }
function RestoresSince([int64]$since) { @(EventLog | Where-Object { [int64]$_.time -gt $since -and $_.type -eq 1 -and $_.window_count -ge 1 -and -not $_.errored_reading }).Count }

# One start: its own log, the window drawn and placed, the DevTools port read.
function Start-Browser([string]$row, [switch]$Restore) {
    $script:log = "$ws\$Tag$suffix-$row-run.log"
    Remove-Item -LiteralPath $script:log, "$prof\DevToolsActivePort" -EA SilentlyContinue
    $script:since = LastEventTime
    $argv = @("--user-data-dir=$prof", "--enable-logging", "--log-file=`"$($script:log)`"", "--v=0", "--remote-debugging-port=0", "--no-first-run", "--no-default-browser-check")
    if ($Restore) { $argv += "--restore-last-session" }
    $script:bpid = (Start-Process $exe -PassThru -ArgumentList $argv).Id
    $script:main = [IntPtr]::Zero; $t0 = Get-Date
    while ($script:main -eq [IntPtr]::Zero -and ((Get-Date) - $t0).TotalSeconds -lt 30 * $slow) { Start-Sleep 1; $p = Get-Process -Id $script:bpid -EA SilentlyContinue; if ($p) { $script:main = $p.MainWindowHandle } }
    if ($script:main -eq [IntPtr]::Zero) { throw "$row`: no browser window" }
    if (-not (WaitLog "pins: drew \d+ row\(s\) of '" 1 30)) { throw "$row`: the window was not drawn" }
    [E18Input]::Place($script:main, 40, 40, 1400, 900)
    Start-Sleep (2 * $slow)
    $script:port = [int](Get-Content -LiteralPath "$prof\DevToolsActivePort" -TotalCount 1)
    Say "  $row`: browser $($script:bpid), DevTools $($script:port), pages $($script:pagePort), log $($script:log)"
}
# The browser closed with its windows' X (the session written), all its processes gone; then this start's markers and,
# for a restart, whether Chromium recorded exactly one restore with a window.
function Stop-Browser([string]$row, [switch]$Restore) {
    foreach ($w in [E18Input]::Windows([uint32]$script:bpid)) { [E18Input]::CloseWindow($w) }
    $t0 = Get-Date; while ((Get-Process -Id $script:bpid -EA SilentlyContinue) -and ((Get-Date) - $t0).TotalSeconds -lt 60 * $slow) { Start-Sleep 1 }
    $t0 = Get-Date
    while (@(Get-Process chrome -EA SilentlyContinue | Where-Object { $_.Path -like "$bin\*" }).Count -and ((Get-Date) - $t0).TotalSeconds -lt 30) { Start-Sleep 1 }
    Get-Process chrome -EA SilentlyContinue | Where-Object { $_.Path -like "$bin\*" } | Stop-Process -Force -EA SilentlyContinue
    $script:bpid = 0
    $m = @(Select-String -LiteralPath $script:log -CaseSensitive -Pattern $markers).Count
    $script:markerTotal += $m; $script:markerLogs += "$row $m"
    if ($Restore) {
        $n = RestoresSince $script:since
        if ($n -ne 1) { Verdict "$row restored: $n new session restore(s) with a window (1 expected -- the row tested no restore)" $false }
    }
}

# ==== the run =====================================================================================================
if (Get-Process chrome -EA SilentlyContinue | Where-Object { $_.Path -like "$ws\*" }) { Abort "a fork browser is already running" }
if (-not (Test-Path -LiteralPath $exe)) { Abort "no $exe" }
$sr = "$src\chrome\browser\sessions\session_restore.cc"
Say "build: $OutDir\chrome.dll of $((Get-Item "$bin\chrome.dll").LastWriteTime); patch 116 in the tree: $([bool](Select-String -LiteralPath $sr -SimpleMatch 'wish 8' -Quiet)); session_restore.cc $((Get-Item $sr).LastWriteTime)"
$free = "$(& pwsh -NoProfile -File "$ws\e17-pc-free.ps1" -IdleMinutes $IdleMinutes | Select-Object -Last 1)"
Say "gate: $free"
if ($free -notlike "FREE*") { Abort "the PC is not free for real keys ($free)" }
E18InputType
Add-Type -AssemblyName System.Windows.Forms
Add-Type -TypeDefinition 'using System; using System.Runtime.InteropServices; public static class W8Fg { [DllImport("user32.dll")] static extern IntPtr GetForegroundWindow(); [DllImport("user32.dll")] static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid); public static uint Pid() { uint p; GetWindowThreadProcessId(GetForegroundWindow(), out p); return p; } }'
if (Test-Path -LiteralPath $prof) { Remove-Item -LiteralPath $prof -Recurse -Force }
$null = robocopy $smoke $prof /E /NFL /NDL /NJH /NP /R:1 /W:1
if (-not (Test-Path -LiteralPath "$prof\Default\Preferences")) { Abort "the copy of $smoke failed" }
Get-ChildItem -LiteralPath "$prof\Default\Sessions" -File -EA SilentlyContinue | Remove-Item -Force
$script:server = Serve "$here\c14-pages"
if (-not $script:server) { Abort "the local pages were not served" }
try {
    # S: the session to restore.
    Start-Browser "s"
    Go "%+3" $canary
    $null = NewTab "w8-a"; $null = NewTab "w8-b"; $null = NewTab "w8-fav"
    $fv = Favorite $script:main "w8-fav"
    $tc = NewTab "w8-c"; Show $tc
    $front = FrontState
    Verdict "S  in Canary ('$(ActiveWs)'): w8-a, w8-b, w8-c open, w8-fav a Favorite ($($fv[0]); pinned: $($fv[1])); in front: $front (w8-c)" ($fv[1] -and $front -eq "w8-c" -and (ActiveWs) -eq $canary)
    Stop-Browser "s"

    # R1: the restart.
    $m = Mark
    Start-Browser "r1" -Restore
    Start-Sleep (10 * $slow)
    $got = @(Requests $m); $si = @(Grp $standIn); $front = FrontState -Restart $got; $on = WindowWs
    $open = "a $(Has 'w8-a'), b $(Has 'w8-b'), c $(Has 'w8-c'), fav $(Has 'w8-fav')"
    Verdict "R1 restart: page requests $($got.Count) (0; loaded: $(if ($got.Count) { $got -join ', ' } else { 'none' })); stand-in line: $(if ($si.Count) { "in '$($si[1])'" } else { 'none' }); window on '$on' (Canary); in front, visible: $front (a New Tab page); open: $open (each 1)" ($got.Count -eq 0 -and $si.Count -and $si[1] -eq $canary -and $on -eq $canary -and $front -match '^chrome://(newtab|new-tab-page)' -and (Has 'w8-a') -eq 1 -and (Has 'w8-b') -eq 1 -and (Has 'w8-c') -eq 1 -and (Has 'w8-fav') -eq 1)

    # R2: one tab woken. New Tab pages are counted before and after: the session holds its own (the first start's in
    # Home, the one an empty Canary spawned on the switch -- the first green run's "2 left", 11-27), the stand-in is the
    # one that must go.
    $ntpRe = '^chrome://(newtab|new-tab-page)'
    $ntp0 = @(Targets | Where-Object { $_.url -match $ntpRe }).Count
    $m = Mark; $c0 = Count $closed; $a0 = Count "\[workspaces\] archived"
    Show (Target "w8-c"); Start-Sleep (5 * $slow)
    $got = @(Requests $m)
    $ntp = @(Targets | Where-Object { $_.url -match $ntpRe }).Count
    Verdict "R2 w8-c shown: requests $(if ($got.Count) { $got -join ', ' } else { 'none' }) (w8-c once); stand-in closed: $((Count $closed) - $c0) (1); New Tab pages $ntp0 -> $ntp (one fewer); archived lines: $((Count '\[workspaces\] archived') - $a0) (0)" ($got.Count -eq 1 -and $got[0] -eq "w8-c" -and (Count $closed) -eq $c0 + 1 -and $ntp -eq $ntp0 - 1 -and (Count "\[workspaces\] archived") -eq $a0)
    Stop-Browser "r1" -Restore

    # R3: a used stand-in stays; then the Favorite in front at the close.
    Start-Browser "r3" -Restore
    # The stand-in must be what is typed into: without it (the red build) the keys go to a session tab and prove nothing.
    # Typed only once its New Tab page shows, and the typing proven by the request log, once more if w8-d was never
    # asked for: on 11-27 04:35 the keys went nowhere 3 s after the start, the stand-in stayed untouched and was rightly
    # closed -- a miss of the check's, which "typed" now tells apart from the patch's.
    $t0 = Get-Date
    while ((FrontState -Restart) -notmatch '^chrome://(newtab|new-tab-page)' -and ((Get-Date) - $t0).TotalSeconds -lt 15 * $slow) { Start-Sleep 1 }
    Start-Sleep (1 * $slow)
    $si3 = Count $standIn
    $m3 = Mark; $k = ""
    foreach ($try in 1..2) {
        $k += "try $try $(Keys '^l')"; Start-Sleep -Milliseconds (700 * $slow)
        $k += "/$(Keys "$(Url 'w8-d'){ENTER}"); "
        $t0 = Get-Date
        while (-not (@(Requests $m3) -contains "w8-d") -and ((Get-Date) - $t0).TotalSeconds -lt 10 * $slow) { Start-Sleep -Milliseconds 500 }
        if (@(Requests $m3) -contains "w8-d") { break }
    }
    $typed = @(Requests $m3) -contains "w8-d"
    $t0 = Get-Date; while ((Has "w8-d") -lt 1 -and ((Get-Date) - $t0).TotalSeconds -lt 10 * $slow) { Start-Sleep -Milliseconds 500 }
    Show (Target "w8-a"); Start-Sleep (3 * $slow)
    Verdict "R3 an address typed in the stand-in (stand-in lines: $si3, want 1; typed: $typed; keys $k), w8-a shown: w8-d open $(Has 'w8-d') (1); stand-in closed lines: $(Count $closed) (0)" ($si3 -eq 1 -and $typed -and (Has "w8-d") -eq 1 -and (Count $closed) -eq 0)
    Show (Target "w8-fav"); Start-Sleep (2 * $slow)
    $front = FrontState
    Stop-Browser "r3" -Restore

    # R4: restarted with the Favorite in front.
    $m = Mark
    Start-Browser "r4" -Restore
    Start-Sleep (10 * $slow)
    $got = @(Requests $m); $si = @(Grp $standIn); $on = WindowWs
    Verdict "R4 restart after a close with the Favorite in front ($front): requests $($got.Count) (0; loaded: $(if ($got.Count) { $got -join ', ' } else { 'none' })); stand-in line: $(if ($si.Count) { "in '$($si[1])'" } else { 'none' }) ('default'); window on '$on' (default)" ($got.Count -eq 0 -and $si.Count -and $si[1] -eq $homeWs -and $on -eq $homeWs)

    # R5 (wish 8b): the first switch after the restart, to Work: nothing loads, a stand-in instead.
    $m = Mark
    Go "%+2" $work
    Start-Sleep (3 * $slow)
    $got = @(Requests $m); $sw = @(Grp $swIn); $front = FrontState -Restart $got
    Verdict "R5 restart, then the first switch, to Work: page requests $($got.Count) (0; loaded: $(if ($got.Count) { $got -join ', ' } else { 'none' })); switch stand-in line: $(if ($sw.Count) { "in '$($sw[1])'" } else { 'none' }) (Work); window on '$(ActiveWs)' (Work); in front, visible: $front (a New Tab page)" ($got.Count -eq 0 -and $sw.Count -and $sw[1] -eq $work -and (ActiveWs) -eq $work -and $front -match $ntpRe)

    # R6: Home, then Work again, each stand-in left untouched: each closes, one stand-in open at a time.
    $ntp5 = @(Targets | Where-Object { $_.url -match $ntpRe }).Count
    $m = Mark; $sc0 = Count $swClosed
    Go "%+1" $homeWs
    Go "%+2" $work
    $null = WaitLog $swClosed ($sc0 + 2) 10
    Start-Sleep (2 * $slow)
    $got = @(Requests $m); $ntp6 = @(Targets | Where-Object { $_.url -match $ntpRe }).Count
    Verdict "R6 Home, then Work, the stand-ins untouched: page requests $($got.Count) (0); the restart's stand-in closed $(Count $closed) (1); a switch's closed $((Count $swClosed) - $sc0) (2); switch stand-in lines $(Count $swIn) (3); New Tab pages $ntp5 -> $ntp6 (the same)" ($got.Count -eq 0 -and (Count $closed) -eq 1 -and ((Count $swClosed) - $sc0) -eq 2 -and (Count $swIn) -eq 3 -and $ntp6 -eq $ntp5)
    Stop-Browser "r4" -Restore

    # R7: a page woken after the restart, then a first visit elsewhere: the awake page stays in front, nothing loads.
    Start-Browser "r7" -Restore
    Start-Sleep (10 * $slow)
    $m = Mark
    Show (Target "w8-fav"); Start-Sleep (3 * $slow)
    $woke = @(Requests $m); $sw0 = Count $swIn
    Go "%+3" $canary
    Start-Sleep (3 * $slow)
    $got = @(Requests $m); $front = FrontState -Restart $got
    Verdict "R7 (guard) w8-fav shown after the restart (requests: $($woke -join ', '); w8-fav), then the first visit to Canary: requests in all $(if ($got.Count) { $got -join ', ' } else { 'none' }) (w8-fav only); switch stand-ins $((Count $swIn) - $sw0) (0); in front, visible: $front (w8-fav)" ($woke.Count -eq 1 -and $woke[0] -eq "w8-fav" -and $got.Count -eq 1 -and ((Count $swIn) -eq $sw0) -and $front -eq "w8-fav")

    # R8: a page used in Canary, then away and back: the later visit lands on it, nothing loads.
    $m = Mark
    Show (Target "w8-a"); Start-Sleep (3 * $slow)
    $woke = @(Requests $m)
    Go "%+2" $work
    Go "%+3" $canary
    Start-Sleep (2 * $slow)
    $got = @(Requests $m); $front = FrontState -Restart @("w8-fav", "w8-a")
    Verdict "R8 (guard) w8-a shown (requests: $($woke -join ', '); w8-a), Work, back to Canary: requests in all $(if ($got.Count) { $got -join ', ' } else { 'none' }) (w8-a only); in front, visible: $front (w8-a); window on '$(ActiveWs)' (Canary)" ($woke.Count -eq 1 -and $woke[0] -eq "w8-a" -and $got.Count -eq 1 -and $front -eq "w8-a" -and (ActiveWs) -eq $canary)
    Stop-Browser "r7" -Restore
} catch {
    Say "ERROR: $_"; $script:failed++
} finally {
    if ($script:bpid -and (Get-Process -Id $script:bpid -EA SilentlyContinue)) {
        foreach ($w in [E18Input]::Windows([uint32]$script:bpid)) { [E18Input]::CloseWindow($w) }
        $t0 = Get-Date; while ((Get-Process -Id $script:bpid -EA SilentlyContinue) -and ((Get-Date) - $t0).TotalSeconds -lt 30 * $slow) { Start-Sleep 1 }
        Get-Process chrome -EA SilentlyContinue | Where-Object { $_.Path -like "$bin\*" } | Stop-Process -Force -EA SilentlyContinue
    }
    if ($script:server) { Stop-Process -Id $script:server.Id -EA SilentlyContinue }
}
Verdict "Z  crash markers (case-sensitive): $($script:markerLogs -join ', ')" ($script:markerTotal -eq 0)
Say "RESULT $Tag$suffix pass=$($script:passed) fail=$($script:failed) verdict=$(if ($script:failed) { 'FAIL' } else { 'PASS' })"
exit [int]($script:failed -gt 0)
