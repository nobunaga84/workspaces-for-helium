param([ValidateSet("Default", "Dcheck")][string]$OutDir = "Dcheck", [string]$Tag = "w9", [double]$IdleMinutes = 15,
      [switch]$SkipOff)
# Wish 9 step 0 (the owner's brainstorm, kept outside the repo): container tabs ("boxes", Helium 0.22.6.1's vendored
# Brave containers behind chrome://flags/#helium-containers = feature "Containers") and workspaces ("spaces") together,
# on R11's build, no patch. Checks only: every row records what the fork does TODAY.
#
# A box is proven by behaviour, not by a log line: every page is check-c14's local\c14-pages\page.html (?name, titled
# "name" with spaces) served by w8-server.py on 127.0.0.1 (one server for the whole script: restored tabs keep their
# port). Each box has its own cookie jar, so each jar gets a note -- w9box=nobox / alpha / beta (max-age, so it lives
# through a restart) -- and a tab's box is whatever note its page reads ("(empty)" = a jar nobody wrote: a new box).
#
# Since R13 (Helium 0.23.4) the feature is ON by default and Helium compiles its own container menus and a settings page
# (both behind the pref helium.containers.enabled, off by default); -FlagOff passes --disable-features=Containers.
# Before R13 this build compiled NO container menu and NO containers settings page (brave/browser/ui/containers was vendored but
# nothing builds it: out\*\obj\brave\browser has only containers\). The one road into a box is Helium's own switch:
# a second launch on the same profile, "--container=<name> <url>", forwarded to the running browser
# (patches/brave/containers/command-line.patch). "Open new tabs in" has no screen either: it is the pref
# helium.containers.new_tab_target, written between runs (it only counts while helium.containers.enabled is true).
#
# The profile: a throwaway copy of the smoke profile (Home, Work, Canary, Private, Unpin; Sessions emptied) with two
# made-up boxes written to helium.containers.list (Alpha, Beta), popups allowed (a link opened by script), the
# toolbar's New Tab button off (so "New Tab" names only the sidebar's). Real keys and right-clicks: it starts only
# when <local-path>\Helium-workspace\e17-pc-free.ps1 says FREE (a person starting it passes -IdleMinutes 0 and lets go).
# Every step runs in Work (Shift+Alt+2) unless it says otherwise.
#   O   (control, flag OFF, its own copy) a plain tab notes "nobox"; a --container=Alpha tab reads "nobox" too: the
#       switch does nothing with the flag off, so the rows below tell boxes apart only because the flag is on.
#   A   the browser starts with the flag on and draws its window; no crash marker in the run (row Z).
#   B   a plain tab, a --container=Alpha tab, a --container=Beta tab: Alpha and Beta read "(empty)" before their note
#       (nothing leaks from the plain jar), and afterwards the three read nobox / alpha / beta.
#   C   the Alpha tab lands in the space on screen (Work): its row is drawn in Work, not in Canary.
#   E   Work -> Canary -> Work: the Alpha tab's row is drawn again and its page still reads alpha.
#   L   a link opened from the Alpha page (window.open) reads alpha and is drawn in Work (a link inherits its box).
#   D1  Ctrl+T, an address typed: no "open new tabs in" setting -> nobox.
#   D2  the sidebar's "+ New Tab", an address typed: -> nobox.
#   K   the Alpha tab's right-click menu: it opens, the fork's "Move tab to workspace" is there; whether any item
#       names a container is reported (this build has none to show).
#   F   a pinned page made from an Alpha tab (Shift+Alt+D): its page still reads alpha (the same tab); closed
#       (Ctrl+W), the row pressed again: which box the reopened page is in (fact 4: the pins file holds no box).
#   H   the Archive: an Alpha tab closed (Ctrl+W, archived), restored through quick search: which box (fact 7: none).
#   I   Reopen: an Alpha tab closed (Ctrl+W), Ctrl+Shift+T: which box (fact 6: the box comes back).
#   J   an Alpha tab moved by its menu's Move tab to workspace > Canary: drawn in Canary, not Work; still alpha.
#   M   from Work, quick search (Shift+Alt+F) for the moved tab, Enter: the window shows Canary, the page reads alpha.
#   G   the Alpha tab made a Favorite (its menu's Add to Favorites): its page still reads alpha.
#   -- the browser closed with its X; helium.containers.enabled=true and new_tab_target = Beta written --
#   R   restart (--restore-last-session): each tab shown and read: the Favorite alpha (and still a Favorite), the
#       moved tab alpha and drawn in Canary only, Beta beta, the plain tab nobox, the link alpha.
#   D3  Ctrl+T, an address typed: "open new tabs in" = Beta -> beta (Helium's own setting).
#   D4  the sidebar's "+ New Tab", an address typed: which box (the same road as Ctrl+T, or the fork's own).
#   -- the browser closed; Canary given the box Alpha in helium.workspaces.list (patch 119, wish 9 step 1) --
#   S1  in Canary, Ctrl+T, an address typed: alpha (the space's box beats Helium's "open new tabs in" = Beta).
#   S2  in Canary, the sidebar's "+ New Tab", an address typed: alpha.
#   S3  in Canary, a page with no source page (DevTools /json/new, as a link from another app): alpha.
#   S4  in Canary, a --container=Beta tab reads beta (the switch wins), and a link from it beta (a link keeps its box).
#   S5  in Work (no box): Ctrl+T reads beta (Helium's own setting still decides) and no "box:" line is written.
#   S6  in Canary, a pinned page made from a Beta tab, closed, its row pressed: alpha (the space's box).
#   S7  in Canary, a Beta tab archived and restored through quick search: alpha.
#   S8  in Canary, a Beta tab closed and reopened by Ctrl+Shift+T: beta (Recently Closed keeps the tab's own box).
#   S9  from Canary, the empty Unpin chip's menu > Edit workspace...: a "Container" drop-down; Alpha picked: no confirm
#       (no page awake), the log says so with 0 pages followed; in Unpin, Ctrl+T then reads alpha (not Helium's Beta);
#       None picked: the confirm asks (the typed page is awake), Reload, the log says so. (Canary's pages stay for run 4.)
#   -- the browser closed; Canary's box written as Alpha again (a no-op since S9 edits Unpin) --
#   Run 4, wish 9 step 2 (patch 120): a page lives in its space's box. A page cannot change box, so it is SWAPPED: a
#   copy of its history in the new box takes its place and the old tab closes. Moves start in Work, reads in Canary.
#   U1  a Work page with two history entries moved by its menu to Canary: "1 moved tab(s) reloaded" in Alpha, its copy
#       "(awake)" (the move shows another Work tab first); drawn in Canary only, one tab of it, reads alpha,
#       history.length still 2.
#   U1b a new Work tab on screen moved by Canary's chip menu's "Move tab here" (the selection's door): the same.
#   U2  a sleeping Work tab (D2's, restored, never shown) moved: "(asleep)", no request for it until it is shown, then
#       alpha.
#   U3  a split (two Work tabs, "New split view with current tab") moved by one half's menu: 2 reloaded, "a split made
#       again", both halves alpha and drawn side by side in Canary.
#   U4  a tab in a new group moved: 1 reloaded, alpha, its group header drawn in Canary.
#   U5  F's pinned row moved by its own menu to Canary: its open page goes with it and reloads in Alpha.
#   U6  from Canary, S1's Alpha tab moved to Work (no box): moved, no swap line, still alpha (the owner: a move into a
#       space with no box keeps the tab's box).
#   U7  Canary's Edit bubble, None picked: the confirm asks (N awake pages; Reload and Cancel drawn); Cancel: "confirm
#       cancelled", the confirm gone, no box line, the page on screen still alpha.
#   U8  None picked again, Reload: the box line, "now in 'none'" with K >= N pages followed, every copy in none, the
#       tab on screen "(on screen)"; it, the pinned page and S3's sleeping page read nobox -- S3's "(asleep)", no
#       request for it until shown; the Beta guest (S4's) still beta, the Favorite still alpha (guests stay, a Favorite
#       never moves).
#   U9  no "archived a manual close" line in run 4: a swap's close files nothing.
#   -- the browser closed; Canary given Alpha again --
#   T   (run 5, the flag OFF, restored) in Canary, Ctrl+T reads nobox; the Edit bubble has no "Container" drop-down;
#       no "box:" line in the run's log.
#   Wish 9 step 3 (patch 121): a GUEST is a tab outside its space's box. Its Today row names its box before the title
#   ("Alpha · w9 alpha", "No container · ..."); a pinned page or an Archive entry made from one remembers that box.
#   V1  (run 1) in Work (no box) the Alpha tab's row names "Alpha"; the plain tab's names no box.
#   F, H, S6, S7 changed with step 3: the pinned page / the restored tab comes back in the guest's OWN box (F, H: alpha;
#       S6, S7: beta), with a "..., its own" line. Before patch 121 they read nobox (F, H) and alpha (S6, S7).
#   V2  (run 3) in Canary (Alpha) the Beta tab's row names "Beta", S1's Alpha tab's none; Canary's chip says
#       "Container: Alpha" (its description: the tooltip's second line; the dot is the same code path), Work's does not.
#   V3  (run 3) "Preview link" on a link of S1's Alpha page: "link preview opens in" Alpha, the card's page reads alpha.
#   V4  (run 3) a link from another app (--single-argument) with Canary on screen: "little window opens in" Alpha, its
#       page reads alpha.
#   U5, U6 (run 4) changed: F's pinned row "forgot its own box" when moved into a boxed space; S1's Alpha tab moved to
#       Work is named "Alpha" there at once (the title follows the move, no reload).
#   -- the browser closed; Canary given Alpha in the file: its pages, in no box since U8, are guests --
#   V5  (run 6) in Canary a no-box page's row names "No container", the Beta tab's "Beta"; in Work the Alpha tab's "Alpha".
#   V6  (run 6) the "No container" guest archived and restored through quick search: "Archive opens in no box, its own",
#       reads nobox, still named "No container".
#   -- the browser closed; Alpha taken out of helium.containers.list and kept as a helium.containers.used snapshot --
#   V7  (run 7) a deleted box reads as no box: in Canary Ctrl+T reads beta (Helium's setting), no "new tab opens in"
#       line, the chip has no Container line, the no-box page is no guest; in Work the Alpha tab is still named "Alpha"
#       (the snapshot's name). The Edit bubble's drop-down value is said only.
#   V8  (run 7) opening that Edit bubble makes Canary forget the deleted box: one "forgot a box Helium no longer lists"
#       line, and with the browser closed the file holds no box for Canary (review fix 5).
#   W1  (run 7, patch 122) a tab renamed by its menu's "Rename tab..." has the typed title as its row's screen-reader
#       name, not the page's own.
#   -- the browser closed; the two boxes written back --
#   -- run 5 (T, above) closed; Helium's switch helium.containers.enabled written false, the flag on --
#   Option A (R13, the owner 12-19, patch 126): a workspace's box applies only while Helium's switch is on, as Helium's
#   own "open new tabs in"; what a page IS in (marks, the Archive's and pins' own box) still follows the feature.
#   Y1  (run 8, switch off) in Canary (box Alpha): Ctrl+T reads nobox (neither Alpha nor Helium's Beta); the Edit
#       bubble has no Container drop-down; no "box:" line (nothing written, nothing forgotten); the chip has no
#       Container line.
#   Y2  (switch off) a no-box Work page moved by its menu to Canary: no swap, drawn in Canary, still nobox.
#   Y3  (switch off) marks: a --container=Beta page in Canary is a guest ("Beta"), the moved no-box page is not.
#   Y4  the switch turned on while running (chrome://settings, settingsPrivate): marks redrawn -- the no-box page
#       now "No container", the Beta page "Beta"; the chip says Container: Alpha; Ctrl+T reads alpha with one
#       "new tab opens in" line; the Edit bubble has the Container drop-down again (its value said only).
#   Y5  with the browser closed, Canary's box in the file is still Alpha (kept through the switch off).
#   Z   0 crash markers (case-sensitive) in every run log.
# Rows F, H and I compare against a prediction; RoadGrade decides what a mismatch means.
# Logs: <local-path>\Helium-workspace\<Tag>[-dcheck]-<off|1|2|3|4|6|7|5|8>-run.log, requests <Tag>[-dcheck]-requests.txt.
#   pwsh -NoProfile -File <local-path>\Helium-workspace\helium\local\check-w9.ps1 [-OutDir Default] [-IdleMinutes 0] [-SkipOff]
. "$PSScriptRoot\e18-lib.ps1"
$ws     = "<local-path>\Helium-workspace"
$here   = $PSScriptRoot
$src    = "$ws\helium-windows\build\src"
$bin    = "$src\out\$OutDir"
$exe    = "$bin\chrome.exe"
$smoke  = "$ws\testprofile-e15b-smoke"
$suffix = "$(if ($OutDir -eq 'Dcheck') { '-dcheck' })"
$reqLog = "$ws\$Tag$suffix-requests.txt"
$work   = "2ab592d4-a80b-4a1d-aeaa-6acd51c12134"
$canary = "1e3d7c57-09e3-4b83-b510-5b2ccaad0b56"
$unpin  = "d7ba2239-6fc1-4d07-9750-7b250403ba4f"
$alphaId = "a1fa0000-0000-4000-8000-00000000000a"
$betaId  = "b2be0000-0000-4000-8000-00000000000b"
$alphaDict = '{"id":"' + $alphaId + '","name":"Alpha","icon":1,"background_color":-15043608}'
$betaDict  = '{"id":"' + $betaId + '","name":"Beta","icon":3,"background_color":-1754827}'
$slow   = if ($OutDir -eq "Dcheck") { 3 } else { 1 }
$active = "\[workspaces\] active workspace -> '([^']*)'"
$markers = "Check failed|FATAL|ReentrancyCheck|NOTREACHED|DanglingPtr"
$script:log = ""; $script:prof = ""; $script:failed = 0; $script:passed = 0; $script:bpid = 0; $script:port = 0
$script:pagePort = 0; $script:server = $null; $script:main = [IntPtr]::Zero; $script:markerTotal = 0; $script:markerLogs = @()
$script:findings = @(); $script:start = Get-Date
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
function Msaa([IntPtr]$h, [object[]]$a) { & powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$here\msaa-press.ps1" -Profile $script:prof -Window ([long]$h) @a }
# check-c2's Nodes (with -States: the quick search box's highlighted row).
function Nodes([IntPtr]$h) {
    @(Msaa $h @("-List", "-Rect", "-States") | ForEach-Object {
        if ($_ -match '^\s*(.*?)\|0x([0-9A-F]+)(\|INVISIBLE)?\|@(-?\d+),(-?\d+),(\d+),(\d+)(\|SELECTED)?(\|UNAVAILABLE)?$') {
            [pscustomobject]@{ name = $Matches[1]; role = [Convert]::ToInt32($Matches[2], 16); l = [int]$Matches[4]; t = [int]$Matches[5]
                               w = [int]$Matches[6]; h = [int]$Matches[7]; selected = [bool]$Matches[8]
                               shown = (-not $Matches[3]) -and [int]$Matches[6] -gt 0 -and [int]$Matches[7] -gt 0 }
        }
    })
}
function Title([string]$n) { $n -replace "-", " " }
# Today rows of page `n` drawn in the window now (a Favorite's "... - Pinned" tile not counted).
# Step 3: a guest's row is named "<box> · <title>"; the dot is matched as any run of non-word characters (Windows
# PowerShell's pipe, which msaa-press.ps1 answers through, may not carry it).
function RowRe([string]$n) { "^(?:(?:Alpha|Beta|No container) \W+ )?$([regex]::Escape((Title $n)))" }
function TodayRows([string]$n) { @(Nodes $script:main | Where-Object { $_.shown -and $_.role -eq 0x25 -and $_.name -match (RowRe $n) -and $_.name -notlike "* - Pinned*" }) }
function RowsShown([string]$n) { @(TodayRows $n).Count }
# The box page `n`'s Today row names: "Alpha", "Beta", "No container", "" (none: not a guest) or "no row".
function Guest([string]$n) {
    $row = TodayRows $n | Select-Object -First 1
    if (-not $row) { "no row" } elseif ($row.name -match '^(Alpha|Beta|No container) \W+ ') { $Matches[1] } else { "" }
}
# Workspace chip `title`'s description, as a screen reader gets it: the lines under its name in the tooltip.
function ChipDesc([string]$title) {
    @(Msaa $script:main @("-List", "-Desc") | ForEach-Object { if ($_ -match "^\s*$([regex]::Escape($title))\|0x2B\|desc=(.*)$") { $Matches[1] } }) -join " ; "
}
function TileShown([string]$n) { @(Nodes $script:main | Where-Object { $_.shown -and $_.role -eq 0x25 -and $_.name -like "$(Title $n)*Pinned*" }).Count }
function Popups { $wins = @([E18Input]::Windows([uint32]$script:bpid)); @([E18Input]::Others([uint32]$script:bpid, $script:main) | Where-Object { $wins -notcontains $_ }) }
function NoPopups { foreach ($i in 1..3) { if (-not @(Popups).Count) { return }; $null = [E18Input]::Tap([uint32]$script:bpid, 0x1B) } }
# The first shown node matching `re` in the browser's popups (a menu), pressed via MSAA.
function OtherPress([string]$re) {
    $t0 = Get-Date
    do {
        foreach ($w in Popups) {
            $n = @(Nodes $w | Where-Object { $_.shown -and $_.name -match $re }) | Select-Object -First 1
            if ($n) {
                $r = "$(Msaa $w @('-Name', $n.name, '-Role', $n.role))"
                if ($r -notmatch '^MSAA: pressed') { $r += "; $([E18Input]::Click($w, $n.l + [int]($n.w / 2), $n.t + [int]($n.h / 2), $false))" }
                return "'$($n.name)' $r"
            }
        }
        Start-Sleep -Milliseconds 500
    } while (((Get-Date) - $t0).TotalSeconds -lt 5 * $slow)
    "nothing matching '$re'"
}
# A guarded real right-click on page `n`'s Today row.
function RightClickRow([string]$n) {
    NoPopups
    $row = TodayRows $n | Select-Object -First 1
    if (-not $row) { return "no Today row '$(Title $n)' drawn" }
    $r = [E18Input]::Click($script:main, $row.l + [int]($row.w / 3), $row.t + [int]($row.h / 2), $true)
    Start-Sleep -Milliseconds (800 * $slow)
    $r
}
# Keys to the browser's window in front, through SendKeys ("%+2" is Shift+Alt+2) -- never to another window.
function Keys([string]$k) {
    if ([W9Fg]::Pid() -ne $script:bpid) { return "not sent: the window in front is not the browser's" }
    [System.Windows.Forms.SendKeys]::SendWait($k); Start-Sleep -Milliseconds (500 * $slow); "sent"
}
function Go([string]$k, [string]$guid) {
    if ((ActiveWs) -eq $guid) { return }  # already on screen: a switch to it writes no new line to wait for
    $c = Count $active; $r = Keys $k
    if (-not ((WaitLog $active ($c + 1) 10) -and (ActiveWs) -eq $guid)) { throw "$k did not show workspace '$guid' ($r)" }
    Start-Sleep (1 * $slow)
}

# ---- the pages and their boxes -----------------------------------------------------------------------------------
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
function Url([string]$n) { "http://127.0.0.1:$($script:pagePort)/page.html?$n" }
function Base { "http://127.0.0.1:$($script:port)/json" }
function Targets { try { @((Invoke-RestMethod -TimeoutSec 10 "$(Base)/list") | Where-Object { $_.type -eq "page" }) } catch { @() } }
function Short([string]$u) { if ($u -match '/page\.html\?([\w-]+)') { $Matches[1] } else { $u } }
function Target([string]$n) { @(Targets | Where-Object { (Short $_.url) -eq $n }) | Select-Object -First 1 }
function Has([string]$n) { @(Targets | Where-Object { (Short $_.url) -eq $n }).Count }
function WaitTab([string]$n, [int]$s = 15) {
    $t0 = Get-Date
    while (((Get-Date) - $t0).TotalSeconds -lt $s * $slow) { $t = Target $n; if ($t -and (PageReady (Base) $t (Title $n))) { return $t }; Start-Sleep -Milliseconds 500 }
    $null
}
function Show($t) { if ($t) { try { $null = Invoke-RestMethod -TimeoutSec 10 "$(Base)/activate/$($t.id)" } catch {} }; Start-Sleep -Milliseconds (500 * $slow) }
# A plain page through DevTools (no source page, not typed: no box), once loaded.
function NewTab([string]$n) {
    $t = try { Invoke-RestMethod -Method Put -TimeoutSec 10 -Uri "$(Base)/new?$([uri]::EscapeDataString((Url $n)))" } catch { $null }
    if (-not $t) { throw "DevTools opened no tab for '$n'" }
    if (-not (WaitTab $n)) { throw "'$n' did not load" }
    Start-Sleep -Milliseconds (500 * $slow)
}
# Page `n` opened in box `box` the one way this build has: Helium's --container switch, on a second launch that the
# running browser takes over (the forwarded command line).
function Forward([string]$box, [string]$n) {
    $p = Start-Process $exe -PassThru -ArgumentList @("--user-data-dir=$($script:prof)", "--container=$box", (Url $n))
    $null = $p.WaitForExit(30000 * $slow)
    if (-not (WaitTab $n 20)) { throw "--container=$box '$n' opened no page" }
    Start-Sleep -Milliseconds (500 * $slow)
}
# Ctrl+T or the sidebar's "+ New Tab", then page `n`'s address typed in the new tab: the box is fixed when the tab is
# made, so what the typed page reads is the new tab's box.
function TypedTab([string]$how, [string]$n) {
    $r = if ($how -eq "key") { Keys "^t" } else { "$(Msaa $script:main @('-Name', 'New Tab', '-Role', 0x2B))" }
    Start-Sleep (1 * $slow)
    $r += "; $(Keys '^l')"; Start-Sleep -Milliseconds (500 * $slow)
    $r += "; $([E18Input]::TypeEnter([uint32]$script:bpid, (Url $n)))"
    if (-not (WaitTab $n 15)) { return "$r; '$n' did not load" }
    $r
}
# The box page `n` is in: the note its page reads ("(empty)" for a jar nobody wrote), "no tab", or "unread".
# A read that errors is read again, up to three reads 2 s apart, with a NOTE line when more than one was needed. Only
# the read repeats (no second Show), so a real miss still fails. S6 (12-09) and I (12-10, Dcheck) each read 'unread'
# once though the browser had logged the open.
function Box([string]$n) {
    $t = Target $n
    if (-not $t) { return "no tab" }
    if (-not (PageReady (Base) $t (Title $n))) { Show $t; $t = WaitTab $n 15; if (-not $t) { return "unread" } }
    foreach ($i in 1..3) {
        $c = "$(Evaluate $t.webSocketDebuggerUrl 'document.cookie')"
        if ($c -notlike "error:*") { break }
        if ($i -lt 3) { Start-Sleep (2 * $slow) }
    }
    $b = if ($c -match 'w9box=(\w+)') { $Matches[1] } elseif ($c -like "error:*") { "unread" } else { "(empty)" }
    if ($i -gt 1) { Say "NOTE  '$n' read $i times (the first said 'unread', the last '$b')" }
    $b
}
function Note([string]$n, [string]$box) {
    $t = Target $n
    if ($t) { $null = Evaluate $t.webSocketDebuggerUrl "document.cookie = 'w9box=$box; max-age=2592000; path=/'; document.cookie" }
    Box $n
}
# What a row on a road the brainstorm predicted means: `got` is the box the page came back in, `predicted` the
# brainstorm's fact for that road (F: nobox, the pins file holds no box; H: nobox, the Archive holds no box; I: alpha,
# Recently Closed keeps it), `had` the box before (alpha). Returns $true for PASS, $false for FAIL; anything worth
# writing into the findings goes into $script:findings.
# Step 0 recorded today: PASS when the prediction held; a box lost on the way is a finding. Since step 3 (patch 121)
# F, H, S6 and S7 predict the guest's own box (a pinned page and the Archive remember it). Nothing read is never a pass.
function RoadGrade([string]$road, [string]$got, [string]$predicted, [string]$had) {
    if ($got -in @("unread", "no tab")) { $script:findings += "$road`: the page could not be read ($got)"; return $false }
    if ($got -ne $had) { $script:findings += "$road`: a '$had' tab came back in '$got'" }
    if ($got -ne $predicted) { $script:findings += "$road`: the brainstorm predicted '$predicted', got '$got'" }
    $got -eq $predicted
}

# A guarded real right-click on workspace chip `title`, then its menu's first item matching `re` pressed.
# The workspace bar draws only the chips between its "Previous workspaces" and "More workspaces" arrows, yet MSAA calls
# every chip shown: a chip past an arrow (Unpin, the fifth, at 1400 px) is scrolled into view by its arrow first, or
# the click lands on whatever is drawn there.
# After an arrow press the bar slides: the chip is read again until two reads 300 ms apart agree (at most 11 reads), so
# the click lands on the chip and not where it was mid-slide. S9 slipped once (12-09): "right-clicked; nothing
# matching '^Edit workspace'" after two arrow presses. A chip that had to settle is named in what the row says.
function ChipMenu([string]$title, [string]$re) {
    NoPopups
    $said = ""
    foreach ($i in 0..6) {
        $last = $null; $still = $false
        foreach ($j in 0..10) {
            $n = @(Nodes $script:main)
            $chip = @($n | Where-Object { $_.shown -and $_.role -eq 0x2B -and $_.name -eq $title } | Sort-Object t) | Select-Object -Last 1
            if (-not $said -or -not $chip) { break }
            if ($last -and $chip.l -eq $last.l -and $chip.t -eq $last.t) { $still = $true; break }
            $last = $chip
            Start-Sleep -Milliseconds 300
        }
        if ($said -and $chip -and -not $still) { $said += "; the chip still moving after 11 reads" }
        elseif ($said -and $chip -and $j -gt 1) { $said += "; the chip stood still after $($j + 1) reads" }
        if (-not $chip) { return "$said$(if ($said) { '; ' })no '$title' chip drawn" }
        $x = $chip.l + [int]($chip.w / 3)
        $more = @($n | Where-Object { $_.shown -and $_.name -eq 'More workspaces' }) | Select-Object -First 1
        $prev = @($n | Where-Object { $_.shown -and $_.name -eq 'Previous workspaces' }) | Select-Object -First 1
        if ($more -and $x -ge $more.l) { $arrow = 'More workspaces' }
        elseif ($prev -and $x -le $prev.l + $prev.w) { $arrow = 'Previous workspaces' }
        else { break }
        if ($i -eq 6) { return "$said; no '$title' chip drawn in view" }
        $said += "$(if ($said) { '; ' })'$arrow' $(Msaa $script:main @('-Name', $arrow, '-Role', 0x2B))"
        Start-Sleep -Milliseconds (500 * $slow)
    }
    $r = "$said$(if ($said) { '; ' })$([E18Input]::Click($script:main, $x, $chip.t + [int]($chip.h / 2), $true))"
    Start-Sleep -Milliseconds (800 * $slow)
    "$r; $(OtherPress $re)"
}
# The Edit workspace bubble of workspace chip `title`, opened by its menu: the popup holding the bubble's nodes, and
# what was said on the way.
function EditBubble([string]$title) {
    $r = ChipMenu $title '^Edit workspace'
    if ($r -like "*no '*' chip drawn*") { return @{ win = [IntPtr]::Zero; nodes = @(); said = $r } }
    $t0 = Get-Date
    do {
        foreach ($w in Popups) {
            $nodes = @(Nodes $w)
            if (@($nodes | Where-Object { $_.shown -and $_.name -eq 'Sites' }).Count) { return @{ win = $w; nodes = $nodes; said = $r } }
        }
        Start-Sleep -Milliseconds 500
    } while (((Get-Date) - $t0).TotalSeconds -lt 10 * $slow)
    @{ win = [IntPtr]::Zero; nodes = @(); said = "$r; no bubble" }
}
# Box `name` ("None", "Alpha", ...) picked in an open Edit bubble's Container drop-down: a guarded real click on the
# drop-down, then its item pressed.
function PickBox($bubble, [string]$name) {
    $cb = @($bubble.nodes | Where-Object { $_.shown -and $_.name -eq 'Container' -and $_.role -ne 0x29 }) | Select-Object -First 1
    if (-not $cb) { return "no Container drop-down" }
    $r = [E18Input]::Click($bubble.win, $cb.l + [int]($cb.w / 2), $cb.t + [int]($cb.h / 2), $false)
    Start-Sleep -Milliseconds (800 * $slow)
    "$r; $(OtherPress "^$name`$")"
}
# Workspace `guid`'s box in the copy's helium.workspaces.list ("" = none); the browser closed.
function SetSpaceBox([string]$guid, [string]$box) {
    $py = 'import json,sys; p,g,b=sys.argv[1:4]; d=json.load(open(p,encoding="utf-8")); l=d["helium"]["workspaces"]["list"]; e=[i for i in l["items"] if i["guid"]==g][0]; (e.__setitem__("container",b) if b else e.pop("container",None)); json.dump(d,open(p,"w",encoding="utf-8"),ensure_ascii=False,separators=(",",":")); print(e.get("container",""))'
    $got = "$(& python -I -c $py "$($script:prof)\Default\Preferences" $guid $box)"
    if ($LASTEXITCODE -ne 0 -or $got -ne $box) { throw "could not give workspace '$guid' the box '$box' ($got)" }
    Say "  wrote workspace $guid's box: '$got'"
}

# ---- step 2: moves and swaps -------------------------------------------------------------------------------------
# The page server's request log: its length now, and how often page `n` was asked for after line `from` (check-w8's).
# Nothing that attaches to a tab (Box, PageReady, Evaluate) may touch a sleeping page before its count is read.
function Mark { if (Test-Path -LiteralPath $reqLog) { @(Get-Content -LiteralPath $reqLog).Count } else { 0 } }
function Asked([int]$from, [string]$n) {
    if (-not (Test-Path -LiteralPath $reqLog)) { return 0 }
    @(Get-Content -LiteralPath $reqLog | Select-Object -Skip $from | Where-Object { $_ -match "GET /page\.html\?$n " }).Count
}
# Page `n`'s Today row moved by its menu's "Move tab(s) to workspace" > `space`.
function MenuMove([string]$n, [string]$space) {
    $r = RightClickRow $n
    $r += "; $(OtherPress '^Move tabs? to workspace')"; Start-Sleep -Milliseconds (500 * $slow)
    $r += "; $(OtherPress "^$space`$")"; Start-Sleep (1 * $slow); NoPopups
    $r
}
# Pages `a` and `b` drawn as one split row in the window now: two halves, the same top (2 px), two lefts.
function SplitShown([string]$a, [string]$b) {
    $h = @(TodayRows $a) + @(TodayRows $b)
    $h.Count -eq 2 -and [Math]::Abs($h[0].t - $h[1].t) -le 2 -and $h[0].l -ne $h[1].l
}
# The "swapped a tab into" lines after the first `from`: box and how ("on screen", "awake", "asleep"), as "box/how".
function SwapsSince([int]$from) {
    if (-not (Test-Path -LiteralPath $script:log)) { return @() }
    @(Select-String -LiteralPath $script:log -Pattern $swapped | Select-Object -Skip $from | ForEach-Object { "$($_.Matches[0].Groups[1].Value)/$($_.Matches[0].Groups[2].Value)" })
}

# ---- a run's browser ---------------------------------------------------------------------------------------------
function Fresh([string]$name) {
    $script:prof = "$ws\testprofile-$Tag$suffix$(if ($name -eq 'off') { '-off' })"
    if (Test-Path -LiteralPath $script:prof) { Remove-Item -LiteralPath $script:prof -Recurse -Force }
    $null = robocopy $smoke $script:prof /E /NFL /NDL /NJH /NP /R:1 /W:1
    if ($LASTEXITCODE -ge 8 -or -not (Test-Path -LiteralPath "$($script:prof)\Default\Preferences")) { throw "the copy of $smoke failed (robocopy $LASTEXITCODE)" }
    Get-ChildItem -LiteralPath "$($script:prof)\Default\Sessions" -File -EA SilentlyContinue | Remove-Item -Force
    & python -I "$here\prefs.py" "$($script:prof)\Default\Preferences" "helium.containers.list=[$alphaDict,$betaDict]" "profile.default_content_setting_values.popups=1" "helium.browser.show_dynamic_new_tab_button=false"
    if ($LASTEXITCODE -ne 0) { throw "prefs.py could not write the copy's prefs" }
    $show = @(& python "$here\set-workspaces-pref.py" $script:prof --show 2>&1)
    if ($LASTEXITCODE -ne 0) { $show | ForEach-Object { Say "      $_" }; throw "the copy cannot answer a workspaces question" }
    Say "  profile $($script:prof): boxes Alpha, Beta written; $(@($show | Where-Object { $_ -like 'READY*' }) -join '')"
}
function Start-Browser([string]$run, [switch]$Restore, [switch]$FlagOff) {
    $script:log = "$ws\$Tag$suffix-$run-run.log"
    Remove-Item -LiteralPath $script:log, "$($script:prof)\DevToolsActivePort" -EA SilentlyContinue
    $argv = @("--user-data-dir=$($script:prof)", "--enable-logging", "--log-file=`"$($script:log)`"", "--v=0", "--remote-debugging-port=0", "--no-first-run", "--no-default-browser-check")
    # R13 (0.23.4): Helium turns Containers ON by default, so "off" must say so (leaving the flag out = on).
    if ($FlagOff) { $argv += "--disable-features=Containers" } else { $argv += "--enable-features=Containers" }
    if ($Restore) { $argv += "--restore-last-session" }
    $script:bpid = (Start-Process $exe -PassThru -ArgumentList $argv).Id
    $script:main = [IntPtr]::Zero; $t0 = Get-Date
    while ($script:main -eq [IntPtr]::Zero -and ((Get-Date) - $t0).TotalSeconds -lt 30 * $slow) { Start-Sleep 1; $p = Get-Process -Id $script:bpid -EA SilentlyContinue; if ($p) { $script:main = $p.MainWindowHandle } }
    if ($script:main -eq [IntPtr]::Zero) { throw "$run`: no browser window" }
    if (-not (WaitLog "pins: drew \d+ row\(s\) of '" 1 30)) { throw "$run`: the window was not drawn" }
    [E18Input]::Place($script:main, 40, 40, 1400, 900)
    Start-Sleep (2 * $slow)
    $script:port = [int](Get-Content -LiteralPath "$($script:prof)\DevToolsActivePort" -TotalCount 1)
    Say "  run $run`: browser $($script:bpid), DevTools $($script:port), pages $($script:pagePort), log $($script:log)"
}
function Stop-Browser([string]$run) {
    if ($script:bpid) { foreach ($w in [E18Input]::Windows([uint32]$script:bpid)) { [E18Input]::CloseWindow($w) } }
    $t0 = Get-Date; while ($script:bpid -and (Get-Process -Id $script:bpid -EA SilentlyContinue) -and ((Get-Date) - $t0).TotalSeconds -lt 60 * $slow) { Start-Sleep 1 }
    $t0 = Get-Date
    while (@(Get-Process chrome -EA SilentlyContinue | Where-Object { $_.Path -like "$bin\*" }).Count -and ((Get-Date) - $t0).TotalSeconds -lt 30) { Start-Sleep 1 }
    Get-Process chrome -EA SilentlyContinue | Where-Object { $_.Path -like "$bin\*" } | Stop-Process -Force -EA SilentlyContinue
    $script:bpid = 0
    if ($script:log -and (Test-Path -LiteralPath $script:log)) {
        $m = @(Select-String -LiteralPath $script:log -CaseSensitive -Pattern $markers).Count
        $script:markerTotal += $m; $script:markerLogs += "$run $m ($((Get-Item -LiteralPath $script:log).Length) bytes)"
    } else { $script:markerTotal++; $script:markerLogs += "$run NO LOG" }
}

# ==== the run =====================================================================================================
if (Get-Process chrome -EA SilentlyContinue | Where-Object { $_.Path -like "$ws\*" }) { Abort "a fork browser is already running" }
if (-not (Test-Path -LiteralPath $exe)) { Abort "no $exe" }
Say "build: $OutDir\chrome.dll of $((Get-Item "$bin\chrome.dll").LastWriteTime); box menus compiled: $(Test-Path -LiteralPath "$bin\obj\brave\browser\ui\containers")"
$free = "$(& pwsh -NoProfile -File "$ws\e17-pc-free.ps1" -IdleMinutes $IdleMinutes | Select-Object -Last 1)"
Say "gate: $free"
if ($free -notlike "FREE*") { Abort "the PC is not free for real keys ($free)" }
E18InputType
Add-Type -AssemblyName System.Windows.Forms
Add-Type -TypeDefinition 'using System; using System.Runtime.InteropServices; public static class W9Fg { [DllImport("user32.dll")] static extern IntPtr GetForegroundWindow(); [DllImport("user32.dll")] static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid); public static uint Pid() { uint p; GetWindowThreadProcessId(GetForegroundWindow(), out p); return p; } }'
$script:server = Serve "$here\c14-pages"
if (-not $script:server) { Abort "the local pages were not served" }
try {
    if (-not $SkipOff) {
        Say "==== O: the control, the flag OFF"
        try {
            Fresh "off"
            Start-Browser "off" -FlagOff
            NewTab "w9-offn"; $n0 = Note "w9-offn" "nobox"
            Forward "Alpha" "w9-offa"; $a0 = Box "w9-offa"
            Verdict "O  flag off: a plain tab notes '$n0' (nobox); a --container=Alpha tab reads '$a0' (nobox: the switch does nothing)" ($n0 -eq "nobox" -and $a0 -eq "nobox")
        } catch { Say "ERROR (O): $_"; $script:failed++ } finally { Stop-Browser "off" }
    }

    Say "==== run 1: the flag on"
    Fresh "on"
    Start-Browser "1"
    Verdict "A  the browser starts with --enable-features=Containers and draws its window (pid $($script:bpid) alive: $([bool](Get-Process -Id $script:bpid -EA SilentlyContinue)))" ([bool](Get-Process -Id $script:bpid -EA SilentlyContinue))
    Go "%+2" $work

    NewTab "w9-none"; $e0 = Box "w9-none"; $n = Note "w9-none" "nobox"
    Forward "Alpha" "w9-alpha"; $ea = Box "w9-alpha"; $a = Note "w9-alpha" "alpha"
    Forward "Beta" "w9-beta"; $eb = Box "w9-beta"; $b = Note "w9-beta" "beta"
    $n2 = Box "w9-none"; $a2 = Box "w9-alpha"; $b2 = Box "w9-beta"
    Verdict "B  three jars: before their notes the plain tab read '$e0', Alpha '$ea', Beta '$eb' (each (empty)); after: plain '$n2', Alpha '$a2', Beta '$b2' (nobox, alpha, beta)" ($e0 -eq "(empty)" -and $ea -eq "(empty)" -and $eb -eq "(empty)" -and $n2 -eq "nobox" -and $a2 -eq "alpha" -and $b2 -eq "beta")

    $inWork = RowsShown "w9-alpha"
    Go "%+3" $canary; $inCanary = RowsShown "w9-alpha"
    Go "%+2" $work; $back = RowsShown "w9-alpha"; $a3 = Box "w9-alpha"
    Verdict "C  the Alpha tab landed in Work: its row drawn in Work $inWork (1), in Canary $inCanary (0)" ($inWork -eq 1 -and $inCanary -eq 0)
    Verdict "E  Work -> Canary -> Work: the row drawn again $back (1); the page reads '$a3' (alpha)" ($back -eq 1 -and $a3 -eq "alpha")
    $g1 = Guest "w9-alpha"; $g0 = Guest "w9-none"
    Verdict "V1 the mark: in Work (no box) the Alpha tab's row names '$g1' (Alpha); the plain tab's names '$g0' (none)" ($g1 -eq "Alpha" -and $g0 -eq "")

    $t = Target "w9-alpha"
    $null = Evaluate $t.webSocketDebuggerUrl "window.open('$(Url 'w9-alink')'); 1"
    $ok = [bool](WaitTab "w9-alink" 15)
    $l = Box "w9-alink"; $lr = RowsShown "w9-alink"
    Verdict "L  a link opened from the Alpha page (opened: $ok) reads '$l' (alpha); drawn in Work: $lr (1)" ($l -eq "alpha" -and $lr -eq 1)

    Show (Target "w9-none")
    $r = TypedTab "key" "w9-key1"; $k1 = Box "w9-key1"
    Verdict "D1 Ctrl+T with no 'open new tabs in' setting, an address typed ($r): reads '$k1' (nobox)" ($k1 -eq "nobox")
    $r = TypedTab "button" "w9-btn1"; $b1 = Box "w9-btn1"
    Verdict "D2 the sidebar's '+ New Tab', an address typed ($r): reads '$b1' (nobox)" ($b1 -eq "nobox")

    $r = RightClickRow "w9-alpha"
    $names = @(foreach ($w in Popups) { Nodes $w | Where-Object { $_.shown -and $_.name } | ForEach-Object { $_.name } })
    NoPopups
    $box = @($names | Where-Object { $_ -match 'ontainer' })
    Say "      K's menu: $($names -join ' | ')"
    Verdict "K  the Alpha tab's menu ($r): $($names.Count) items; 'Move tab to workspace' there: $([bool]@($names -match '^Move tab to workspace').Count); container items: $(if ($box.Count) { $box -join ', ' } else { 'none' })" (@($names -match '^Move tab to workspace').Count -ge 1)

    Forward "Alpha" "w9-apin"
    $pinned = "pins: pinned a tab as item '([^']+)'"
    $ownPinA = "\[workspaces\] box: pinned page opens in '$alphaId', its own"
    $ownArcA = "\[workspaces\] box: Archive opens in '$alphaId', its own"
    Show (Target "w9-apin"); $c = Count $pinned; $r = Keys "%+d"
    $okp = WaitLog $pinned ($c + 1) 5; $p1 = Box "w9-apin"
    $cw = "closed the page of pinned item"; $c = Count $cw; $r += "; $(Keys '^w')"
    $okc = WaitLog $cw ($c + 1) 5
    $oi = "pins: opened item '([^']+)'"; $c = Count $oi
    $r += "; $(Msaa $script:main @('-Name', (Title 'w9-apin'), '-Role', 0x24))"
    $oko = WaitLog $oi ($c + 1) 10; $null = WaitTab "w9-apin" 15; $p2 = Box "w9-apin"
    Verdict "F  pinned page: made from the Alpha tab (pinned: $okp) its page reads '$p1' (alpha); closed ($okc), the row pressed (opened: $oko; $r): reads '$p2' (alpha: a guest's pinned page keeps its own box); 'its own' lines $(Count $ownPinA) (1)" ($okp -and $p1 -eq "alpha" -and $okc -and $oko -and (Count $ownPinA) -eq 1 -and (RoadGrade "pinned page" $p2 "alpha" "alpha"))

    Forward "Alpha" "w9-arch"
    Show (Target "w9-arch")
    $arch = "archived a manual close in '$work'"; $c = Count $arch; $r = Keys "^w"
    $oka = WaitLog $arch ($c + 1) 5
    $qs = "quick search: opened an archived tab in '([^']*)'"; $c = Count $qs
    $r += "; $(Keys '%+f')"; Start-Sleep (1 * $slow)
    $r += "; $(Keys (Title 'w9-arch'))"; Start-Sleep (2 * $slow)
    $r += "; $(Keys '{ENTER}')"
    $okq = WaitLog $qs ($c + 1) 10; $null = WaitTab "w9-arch" 15; $h = Box "w9-arch"
    Verdict "H  Archive: the Alpha tab closed (archived: $oka), restored through quick search (restored: $okq; $r): reads '$h' (alpha: the Archive keeps a guest's own box); 'its own' lines $(Count $ownArcA) (1)" ($oka -and $okq -and (Count $ownArcA) -eq 1 -and (RoadGrade "Archive" $h "alpha" "alpha"))

    Forward "Alpha" "w9-areo"
    Show (Target "w9-areo")
    $r = Keys "^w"; Start-Sleep (1 * $slow); $gone = (Has "w9-areo") -eq 0
    $r += "; $(Keys '^+t')"
    $null = WaitTab "w9-areo" 15; $i = Box "w9-areo"
    Verdict "I  Reopen: the Alpha tab closed (gone: $gone), Ctrl+Shift+T ($r): reads '$i' (predicted alpha)" ($gone -and (RoadGrade "Reopen" $i "alpha" "alpha"))

    Forward "Alpha" "w9-amove"
    $r = RightClickRow "w9-amove"
    $r += "; $(OtherPress '^Move tab to workspace')"; Start-Sleep -Milliseconds (500 * $slow)
    $r += "; $(OtherPress '^Canary$')"; Start-Sleep (1 * $slow); NoPopups
    $mw = RowsShown "w9-amove"
    Go "%+3" $canary; $mc = RowsShown "w9-amove"; $mb = Box "w9-amove"
    Verdict "J  moved by its menu to Canary ($r): drawn in Work $mw (0), in Canary $mc (1); reads '$mb' (alpha: a move keeps its box today)" ($mw -eq 0 -and $mc -eq 1 -and $mb -eq "alpha")

    Go "%+2" $work
    $qo = "quick search: opened a tab in '([^']*)'"; $c = Count $qo; $ca = Count $active
    $r = Keys "%+f"; Start-Sleep (1 * $slow)
    $r += "; $(Keys (Title 'w9-amove'))"; Start-Sleep (2 * $slow)
    $r += "; $(Keys '{ENTER}')"
    $okm = (WaitLog $qo ($c + 1) 10) -and (Grp $qo)[1] -eq $canary
    $sw = (WaitLog $active ($ca + 1) 5) -and (ActiveWs) -eq $canary; $mq = Box "w9-amove"
    Verdict "M  quick search from Work for the moved tab ($r): opened in Canary $okm; the window shows Canary $sw; reads '$mq' (alpha)" ($okm -and $sw -and $mq -eq "alpha")

    Go "%+2" $work
    $r = RightClickRow "w9-alpha"; $r += "; $(OtherPress '^Add to Favorites$')"; Start-Sleep (1 * $slow); NoPopups
    $tile = TileShown "w9-alpha"; $g = Box "w9-alpha"
    Verdict "G  the Alpha tab made a Favorite ($r): its tile drawn $tile (1); reads '$g' (alpha)" ($tile -eq 1 -and $g -eq "alpha")
    Stop-Browser "1"

    # "Open new tabs in" = Beta: Helium's pref, honoured only while helium.containers.enabled is true.
    & python -I "$here\prefs.py" "$($script:prof)\Default\Preferences" "helium.containers.enabled=true" "helium.containers.new_tab_target={""container_id"":""$betaId""}"
    Say "  wrote helium.containers.enabled=true, new_tab_target = Beta: $(& python -I "$here\prefs.py" "$($script:prof)\Default\Preferences" 'helium.containers.new_tab_target')"

    Say "==== run 2: the restart"
    Start-Browser "2" -Restore
    Start-Sleep (5 * $slow)
    $ra = Box "w9-alpha"; $rt = TileShown "w9-alpha"; $rb = Box "w9-beta"; $rn = Box "w9-none"; $rl = Box "w9-alink"
    $rm = Box "w9-amove"; $null = Go "%+2" $work; $rmw = RowsShown "w9-amove"; Go "%+3" $canary; $rmc = RowsShown "w9-amove"
    Verdict "R  restart: the Favorite reads '$ra' (alpha), its tile drawn $rt (1 in Canary too: Favorites show in every space); the moved tab '$rm' (alpha), drawn in Work $rmw (0), in Canary $rmc (1); Beta '$rb' (beta); plain '$rn' (nobox); the link '$rl' (alpha)" ($ra -eq "alpha" -and $rt -eq 1 -and $rm -eq "alpha" -and $rmw -eq 0 -and $rmc -eq 1 -and $rb -eq "beta" -and $rn -eq "nobox" -and $rl -eq "alpha")

    Go "%+2" $work
    Show (Target "w9-none")
    $r = TypedTab "key" "w9-key2"; $k2 = Box "w9-key2"
    Verdict "D3 Ctrl+T with 'open new tabs in' = Beta, an address typed ($r): reads '$k2' (beta)" ($k2 -eq "beta")
    $r = TypedTab "button" "w9-btn2"; $b2b = Box "w9-btn2"
    Say "      D4 the sidebar's '+ New Tab' with the setting Beta ($r): reads '$b2b'"
    Verdict "D4 the sidebar's '+ New Tab' reads the same as Ctrl+T ('$b2b' vs '$k2')" ($b2b -eq $k2)
    Stop-Browser "2"

    # ---- step 1 (patch 119): a space names its box ----
    SetSpaceBox $canary $alphaId
    Say "==== run 3: Canary's box is Alpha"
    Start-Browser "3" -Restore
    Start-Sleep (3 * $slow)
    $boxLine = "\[workspaces\] box: "
    $newIn = "\[workspaces\] box: new tab opens in '$alphaId' \(workspace '$canary'\)"
    Go "%+3" $canary
    $c = Count $newIn
    $r = TypedTab "key" "w9-s1key"; $s1 = Box "w9-s1key"; $l1 = (Count $newIn) - $c
    Verdict "S1 in Canary, Ctrl+T, an address typed ($r): reads '$s1' (alpha); 'new tab opens in' Alpha lines $l1 (1)" ($s1 -eq "alpha" -and $l1 -eq 1)
    $c = Count $newIn
    $r = TypedTab "button" "w9-s1btn"; $s2 = Box "w9-s1btn"; $l2 = (Count $newIn) - $c
    Verdict "S2 in Canary, the sidebar's '+ New Tab', an address typed ($r): reads '$s2' (alpha); lines $l2 (1)" ($s2 -eq "alpha" -and $l2 -eq 1)
    $c = Count $newIn
    NewTab "w9-s1dev"; $s3 = Box "w9-s1dev"; $l3 = (Count $newIn) - $c
    Verdict "S3 in Canary, a page with no source page (DevTools): reads '$s3' (alpha); lines $l3 (1)" ($s3 -eq "alpha" -and $l3 -eq 1)
    Forward "Beta" "w9-s1beta"; $s4 = Box "w9-s1beta"
    $null = Evaluate (Target "w9-s1beta").webSocketDebuggerUrl "window.open('$(Url 'w9-s1link')'); 1"
    $okl = [bool](WaitTab "w9-s1link" 15); $s4l = Box "w9-s1link"
    Verdict "S4 in Canary, --container=Beta reads '$s4' (beta); a link from it (opened: $okl) reads '$s4l' (beta)" ($s4 -eq "beta" -and $s4l -eq "beta")
    $gb = Guest "w9-s1beta"; $gk = Guest "w9-s1key"; $dc = ChipDesc "Canary"; $dw = ChipDesc "Work"
    Verdict "V2 in Canary (box Alpha): the Beta tab's row names '$gb' (Beta), S1's Alpha tab's '$gk' (none); Canary's chip says '$dc' (Container: Alpha), Work's '$dw' (no Container line)" ($gb -eq "Beta" -and $gk -eq "" -and $dc -match 'Container: Alpha' -and $dw -notmatch 'Container:')

    Go "%+2" $work
    $c = Count $boxLine
    $r = TypedTab "key" "w9-s5key"; $s5 = Box "w9-s5key"; $l5 = (Count $boxLine) - $c
    Verdict "S5 in Work (no box), Ctrl+T ($r): reads '$s5' (beta: Helium's own setting); 'box:' lines $l5 (0)" ($s5 -eq "beta" -and $l5 -eq 0)

    Go "%+3" $canary
    Forward "Beta" "w9-s6pin"
    $pinLine = "\[workspaces\] box: pinned page opens in '$betaId', its own"
    Show (Target "w9-s6pin"); $c = Count $pinned; $r = Keys "%+d"
    $okp = WaitLog $pinned ($c + 1) 5; $p1 = Box "w9-s6pin"
    $c = Count $cw; $r += "; $(Keys '^w')"; $okc = WaitLog $cw ($c + 1) 5
    $c = Count $oi; $cl = Count $pinLine
    $r += "; $(Msaa $script:main @('-Name', (Title 'w9-s6pin'), '-Role', 0x24))"
    $oko = WaitLog $oi ($c + 1) 10; $null = WaitTab "w9-s6pin" 15; $p2 = Box "w9-s6pin"; $l6 = (Count $pinLine) - $cl
    Verdict "S6 in Canary, a pinned page made from a Beta tab (pinned: $okp, reads '$p1'), closed ($okc), the row pressed (opened: $oko; $r): reads '$p2' (beta: its own box); 'pinned page opens in Beta, its own' lines $l6 (1)" ($okp -and $p1 -eq "beta" -and $okc -and $oko -and $l6 -eq 1 -and (RoadGrade "a guest's pinned page" $p2 "beta" "beta"))

    Forward "Beta" "w9-s7arch"
    $archLine = "\[workspaces\] box: Archive opens in '$betaId', its own"
    Show (Target "w9-s7arch")
    $arc3 = "archived a manual close in '$canary'"; $c = Count $arc3; $r = Keys "^w"
    $oka = WaitLog $arc3 ($c + 1) 5
    $c = Count $qs; $cl = Count $archLine
    $r += "; $(Keys '%+f')"; Start-Sleep (1 * $slow)
    $r += "; $(Keys (Title 'w9-s7arch'))"; Start-Sleep (2 * $slow)
    $r += "; $(Keys '{ENTER}')"
    $okq = WaitLog $qs ($c + 1) 10; $null = WaitTab "w9-s7arch" 15; $h7 = Box "w9-s7arch"; $l7 = (Count $archLine) - $cl
    Verdict "S7 in Canary, a Beta tab archived ($oka), restored through quick search (restored: $okq; $r): reads '$h7' (beta: its own box); 'Archive opens in Beta, its own' lines $l7 (1)" ($oka -and $okq -and $l7 -eq 1 -and (RoadGrade "a guest in the Archive" $h7 "beta" "beta"))

    Go "%+3" $canary
    Forward "Beta" "w9-s8reo"
    Show (Target "w9-s8reo")
    $r = Keys "^w"; Start-Sleep (1 * $slow); $gone = (Has "w9-s8reo") -eq 0
    $r += "; $(Keys '^+t')"
    $null = WaitTab "w9-s8reo" 15; $i8 = Box "w9-s8reo"
    Verdict "S8 in Canary, a Beta tab closed (gone: $gone), Ctrl+Shift+T ($r): reads '$i8' (beta: Recently Closed keeps its own box)" ($gone -and $i8 -eq "beta")

    # Step 3 (c): a link preview opens in its tab's box. S1's Alpha page is given one link over all of it; a guarded
    # real right-click in the middle of the page, then "Preview link". The card's page is a DevTools target of no tab.
    Show (Target "w9-s1key")
    $null = Evaluate (Target "w9-s1key").webSocketDebuggerUrl "var a = document.createElement('a'); a.href = '$(Url 'w9-v3card')'; a.textContent = 'w9 link'; a.style.cssText = 'position:fixed;left:0;top:0;width:100%;height:100%;z-index:9'; document.body.appendChild(a); 1"
    $doc = @(Nodes $script:main | Where-Object { $_.shown -and $_.role -eq 0xF } | Sort-Object { $_.w * $_.h }) | Select-Object -Last 1
    $prevIn = "\[workspaces\] box: link preview opens in '$alphaId'"; $c = Count $prevIn
    NoPopups
    $r = if ($doc) { [E18Input]::Click($script:main, $doc.l + [int]($doc.w / 2), $doc.t + [int]($doc.h / 2), $true) } else { "no page area found" }
    Start-Sleep -Milliseconds (800 * $slow)
    $r += "; $(OtherPress '^Preview link$')"
    $okv = WaitLog $prevIn ($c + 1) 10; $null = WaitTab "w9-v3card" 15; $v3 = Box "w9-v3card"
    $card = { @(Nodes $script:main | Where-Object { $_.shown -and $_.role -eq 0x12 -and $_.name -eq "Link preview" }).Count }
    $up = & $card
    foreach ($i in 1..2) { if (& $card) { $r += "; $(Keys '{ESC}')"; Start-Sleep (1 * $slow) } }
    NoPopups
    Verdict "V3 'Preview link' on a link of S1's Alpha page ($r): the card drawn $up (1); 'link preview opens in' Alpha $okv; the card's page reads '$v3' (alpha); the card gone after Escape: $(-not (& $card))" ($up -eq 1 -and $okv -and $v3 -eq "alpha" -and -not (& $card))

    # Step 3 (c): a link from another app, as Windows hands one over (--single-argument last), opens in a little window
    # in the box of the space on screen in the main window (Canary: Alpha). The little window is closed afterwards.
    $litIn = "\[workspaces\] box: little window opens in '$alphaId' \(workspace '$canary'\)"; $c = Count $litIn
    $p = Start-Process $exe -PassThru -ArgumentList @("--user-data-dir=$($script:prof)", "--single-argument", (Url "w9-v4little"))
    $null = $p.WaitForExit(30000 * $slow)
    $okl = WaitLog $litIn ($c + 1) 10; $null = WaitTab "w9-v4little" 15; $v4 = Box "w9-v4little"
    $lw = @([E18Input]::Windows([uint32]$script:bpid) | Where-Object { $_ -ne $script:main })
    foreach ($w in $lw) { [E18Input]::CloseWindow($w) }
    Start-Sleep (2 * $slow); [E18Input]::Place($script:main, 40, 40, 1400, 900); Start-Sleep (1 * $slow)
    Verdict "V4 a link from another app with Canary on screen: windows besides the main one $($lw.Count) (1); 'little window opens in' Alpha $okl; its page reads '$v4' (alpha)" ($lw.Count -eq 1 -and $okl -and $v4 -eq "alpha")

    # Step 2 made a pick with awake pages ask first (U7, U8), and Canary's pages are what run 4 moves: S9 edits the
    # empty Unpin from its chip instead (Canary on screen, Unpin never shown: no stand-in tab in it yet).
    Go "%+3" $canary
    $pick = "\[workspaces\] edit workspace: box -> '([^']*)'"
    $askedU = "\[workspaces\] confirm asked: box of workspace '$unpin' -> '([^']*)', (\d+) awake page\(s\)"
    $nowU = "\[workspaces\] box: workspace '$unpin' now in '([^']*)', (\d+) page\(s\) followed"
    $eb = EditBubble "Unpin"
    $hasCb = [bool]@($eb.nodes | Where-Object { $_.shown -and $_.name -eq 'Container' -and $_.role -ne 0x29 }).Count
    $c = Count $pick; $ca = Count $askedU; $cn = Count $nowU; $r = PickBox $eb "Alpha"
    $okb = (WaitLog $pick ($c + 1) 5) -and (Grp $pick)[1] -eq $alphaId
    $okf = (WaitLog $nowU ($cn + 1) 5) -and (Grp $nowU)[1] -eq $alphaId -and (Grp $nowU)[2] -eq "0"
    $na0 = (Count $askedU) - $ca
    NoPopups
    Go "%+5" $unpin
    $r2 = TypedTab "key" "w9-s9key"; $s9 = Box "w9-s9key"
    $eb2 = EditBubble "Unpin"; $c = Count $pick; $ca = Count $askedU; $r3 = PickBox $eb2 "None"
    $oka = WaitLog $askedU ($ca + 1) 5; $na = if ($oka) { [int](Grp $askedU)[2] } else { 0 }
    Start-Sleep -Milliseconds (500 * $slow)
    $r3 += "; $(Msaa $eb2.win @('-Name', 'Reload', '-Role', 0x2B))"
    $okn = (WaitLog $pick ($c + 1) 5) -and (Grp $pick)[1] -eq ""
    Start-Sleep (1 * $slow); NoPopups
    Verdict "S9 Unpin's Edit workspace bubble, from Canary ($($eb.said)): a Container drop-down $hasCb; Alpha picked ($r): asked $na0 (0: no page awake), logged $okb, '0 page(s) followed' $okf; in Unpin, Ctrl+T ($r2) reads '$s9' (alpha: beats 'open new tabs in' = Beta); None picked ($r3): asked $oka with $na awake (1+), Reload: logged $okn" ($hasCb -and $na0 -eq 0 -and $okb -and $okf -and $s9 -eq "alpha" -and $oka -and $na -ge 1 -and $okn)
    Stop-Browser "3"

    # ---- step 2 (patch 120): the swap ----
    SetSpaceBox $canary $alphaId
    Say "==== run 4: the swap, Canary's box Alpha"
    Start-Browser "4" -Restore
    $runMark = Mark
    Start-Sleep (3 * $slow)
    $swapped  = "\[workspaces\] box: swapped a tab into '([^']*)' \(([^)]*)\)"
    $reloaded = "\[workspaces\] box: (\d+) moved tab\(s\) reloaded in '$alphaId' \(workspace '$canary'\)"
    $anyReload = "\[workspaces\] box: \d+ moved tab\(s\) reloaded"
    $splitAgain = "\[workspaces\] box: a split made again, 2 half\(s\) swapped"
    $toWork = "\[workspaces\] moved 1 tab\(s\) -> workspace '$work'"

    Go "%+2" $work
    NewTab "w9-v1"; $v0 = Box "w9-v1"
    $null = Evaluate (Target "w9-v1").webSocketDebuggerUrl "location.href = '$(Url 'w9-u1')'; 1"
    $null = WaitTab "w9-u1" 15
    $h0 = "$(Evaluate (Target 'w9-u1').webSocketDebuggerUrl 'history.length')"
    $c = Count $swapped; $cr = Count $reloaded
    $r = MenuMove "w9-u1" "Canary"
    $okr = (WaitLog $reloaded ($cr + 1) 10) -and (Grp $reloaded)[1] -eq "1"
    $how = @(SwapsSince $c) -join ","
    $uw = RowsShown "w9-u1"
    Go "%+3" $canary; $uc = RowsShown "w9-u1"; $u1 = Box "w9-u1"; $n1 = Has "w9-u1"
    $h1 = "$(Evaluate (Target 'w9-u1').webSocketDebuggerUrl 'history.length')"
    Verdict "U1 a Work page ('$v0', history $h0) moved by its menu to Canary ($r): reloaded line $okr; swaps $how ($alphaId/awake); drawn in Work $uw (0), in Canary $uc (1); open $n1 (1); reads '$u1' (alpha); history $h1 (2)" ($v0 -notin @("alpha", "unread", "no tab") -and $h0 -eq "2" -and $okr -and $how -eq "$alphaId/awake" -and $uw -eq 0 -and $uc -eq 1 -and $n1 -eq 1 -and $u1 -eq "alpha" -and $h1 -eq "2")

    Go "%+2" $work
    NewTab "w9-chip"
    $c = Count $swapped; $cr = Count $reloaded
    $r = ChipMenu "Canary" '^Move tabs? here'; Start-Sleep (1 * $slow); NoPopups
    $okr = (WaitLog $reloaded ($cr + 1) 10) -and (Grp $reloaded)[1] -eq "1"
    $how = @(SwapsSince $c) -join ","
    $kw = RowsShown "w9-chip"
    Go "%+3" $canary; $kc = RowsShown "w9-chip"; $u1b = Box "w9-chip"
    Verdict "U1b 'Move tab here' on Canary's chip, the Work tab on screen the selection ($r): reloaded 1 $okr; swaps $how ($alphaId/awake); drawn in Work $kw (0), in Canary $kc (1); reads '$u1b' (alpha)" ($okr -and $how -eq "$alphaId/awake" -and $kw -eq 0 -and $kc -eq 1 -and $u1b -eq "alpha")

    Go "%+2" $work
    $q0 = Asked $runMark "w9-btn1"
    $m2 = Mark; $c = Count $swapped; $cr = Count $reloaded
    $r = MenuMove "w9-btn1" "Canary"
    $okr = (WaitLog $reloaded ($cr + 1) 10) -and (Grp $reloaded)[1] -eq "1"
    $how = @(SwapsSince $c) -join ","
    Start-Sleep (2 * $slow); $q1 = Asked $m2 "w9-btn1"
    Go "%+3" $canary; $u2 = Box "w9-btn1"; $q2 = Asked $m2 "w9-btn1"
    Verdict "U2 a sleeping Work tab (asked for since the start: $q0, want 0) moved ($r): reloaded line $okr; swaps $how ($alphaId/asleep); asked for before shown $q1 (0), after $q2 (1+); reads '$u2' (alpha)" ($q0 -eq 0 -and $okr -and $how -eq "$alphaId/asleep" -and $q1 -eq 0 -and $q2 -ge 1 -and $u2 -eq "alpha")

    Go "%+2" $work
    NewTab "w9-u3a"; NewTab "w9-u3b"
    $r = RightClickRow "w9-u3a"; $r += "; $(OtherPress '^New split view with current tab')"; Start-Sleep (2 * $slow); NoPopups
    $sw = SplitShown "w9-u3a" "w9-u3b"
    $c = Count $swapped; $cr = Count $reloaded; $cs = Count $splitAgain
    $r += "; $(MenuMove 'w9-u3a' 'Canary')"
    $okr = (WaitLog $reloaded ($cr + 1) 10) -and (Grp $reloaded)[1] -eq "2"
    $oks = (WaitLog $splitAgain ($cs + 1) 5)
    $how = @(SwapsSince $c) -join ","
    Go "%+3" $canary; $sc = SplitShown "w9-u3a" "w9-u3b"; $u3a = Box "w9-u3a"; $u3b = Box "w9-u3b"
    Verdict "U3 a split (made: $sw) moved by one half's menu ($r): reloaded 2 $okr; split made again $oks; swaps $how; drawn as a split in Canary $sc; reads '$u3a', '$u3b' (alpha, alpha)" ($sw -and $okr -and $oks -and $sc -and $u3a -eq "alpha" -and $u3b -eq "alpha")

    Go "%+2" $work
    NewTab "w9-u4"
    $r = RightClickRow "w9-u4"; $p = OtherPress '^Add tabs? to (new )?group$'; $r += "; $p"
    if ($p -match "^'Add tabs? to group'") { $r += "; $(OtherPress '^New group$')" }
    Start-Sleep (2 * $slow); $null = Keys "{ESC}"; NoPopups
    $header = "^ ?unnamed group - .*$(Title 'w9-u4')"
    $gw = @(Nodes $script:main | Where-Object { $_.shown -and $_.name -match $header }).Count
    $c = Count $swapped; $cr = Count $reloaded
    $r += "; $(MenuMove 'w9-u4' 'Canary')"
    $okr = (WaitLog $reloaded ($cr + 1) 10) -and (Grp $reloaded)[1] -eq "1"
    $how = @(SwapsSince $c) -join ","
    Go "%+3" $canary; $gc = @(Nodes $script:main | Where-Object { $_.shown -and $_.name -match $header }).Count; $u4 = Box "w9-u4"
    Verdict "U4 a grouped tab (header in Work: $gw) moved ($r): reloaded 1 $okr; swaps $how; its group header in Canary $gc (1); reads '$u4' (alpha)" ($gw -eq 1 -and $okr -and $gc -eq 1 -and $u4 -eq "alpha")

    Go "%+2" $work
    $pm = "pins: moved '([^']+)' to workspace '$canary', (\d+) open page\(s\) with it"
    NoPopups
    $row = @(Nodes $script:main | Where-Object { $_.shown -and $_.role -eq 0x24 -and $_.name -like "$(Title 'w9-apin')*" }) | Select-Object -Last 1
    $c = Count $swapped; $cr = Count $reloaded; $cp = Count $pm
    $r = if ($row) { [E18Input]::Click($script:main, $row.l + [int]($row.w / 3), $row.t + [int]($row.h / 2), $true) } else { "no pinned row '$(Title 'w9-apin')' drawn" }
    Start-Sleep -Milliseconds (800 * $slow)
    $r += "; $(OtherPress '^Move to workspace')"; Start-Sleep -Milliseconds (500 * $slow)
    $r += "; $(OtherPress '^Canary$')"; Start-Sleep (1 * $slow); NoPopups
    $okm = (WaitLog $pm ($cp + 1) 10) -and (Grp $pm)[2] -eq "1"
    $okr = (WaitLog $reloaded ($cr + 1) 5) -and (Grp $reloaded)[1] -eq "1"
    $how = @(SwapsSince $c) -join ","
    Go "%+3" $canary; $u5 = Box "w9-apin"
    # Step 3: the pinned page was a guest of Work (F: it came back in alpha, its own box), so the row carried that box;
    # moved into a space with a box it forgets it. Its page is in Alpha already: a reload line may or may not come.
    $forgot = @(Select-String -LiteralPath $script:log -Pattern "\[workspaces\] box: pinned row '[^']+' forgot its own box \(moved to workspace '$canary'\)").Count
    Verdict "U5 F's pinned row moved by its menu to Canary ($r): with 1 open page $okm; 'forgot its own box' lines $forgot (1); a reload line $okr (either: the page was in Alpha), swaps $how; its page reads '$u5' (alpha)" ($okm -and $forgot -eq 1 -and $u5 -eq "alpha")

    $c = Count $swapped; $ca = Count $anyReload; $cw2 = Count $toWork; $gq = Guest "w9-s1key"
    $r = MenuMove "w9-s1key" "Work"
    $okw = WaitLog $toWork ($cw2 + 1) 10
    Start-Sleep (1 * $slow); $nr = (Count $anyReload) - $ca; $ns = (Count $swapped) - $c
    Go "%+2" $work; $u6w = RowsShown "w9-s1key"; $ga = Guest "w9-s1key"; $u6 = Box "w9-s1key"
    Verdict "U6 from Canary, S1's Alpha tab moved to Work ($r): moved $okw; reloaded lines $nr (0), swaps $ns (0); drawn in Work $u6w (1); reads '$u6' (alpha: no box keeps the tab's); its row named '$gq' in Canary (none), '$ga' in Work (Alpha: a guest now, named at once)" ($okw -and $nr -eq 0 -and $ns -eq 0 -and $u6w -eq 1 -and $u6 -eq "alpha" -and $gq -eq "" -and $ga -eq "Alpha")

    Go "%+3" $canary
    Show (Target "w9-u1")
    $asked = "\[workspaces\] confirm asked: box of workspace '$canary' -> '', (\d+) awake page\(s\)"
    $cancel = "\[workspaces\] confirm cancelled: box of workspace '$canary'"
    $nowIn = "\[workspaces\] box: workspace '$canary' now in 'none', (\d+) page\(s\) followed"
    $eb = EditBubble "Canary"
    $c = Count $asked; $cp = Count $pick; $r = PickBox $eb "None"
    $oka = WaitLog $asked ($c + 1) 5; $na = if ($oka) { [int](Grp $asked)[1] } else { 0 }
    Start-Sleep -Milliseconds (500 * $slow); $eb.nodes = @(Nodes $eb.win)
    $rl = [bool]@($eb.nodes | Where-Object { $_.shown -and $_.name -eq 'Reload' -and $_.role -eq 0x2B }).Count
    $cl = [bool]@($eb.nodes | Where-Object { $_.shown -and $_.name -eq 'Cancel' -and $_.role -eq 0x2B }).Count
    $said = "$(@($eb.nodes | Where-Object { $_.shown -and $_.name -match 'in the new container' } | ForEach-Object { $_.name }) | Select-Object -First 1)"
    $okt = $said -match "^$na open pages? reloads? in the new container"
    $cc = Count $cancel
    $r += "; $(Msaa $eb.win @('-Name', 'Cancel', '-Role', 0x2B))"
    $okc = WaitLog $cancel ($cc + 1) 5
    Start-Sleep -Milliseconds (500 * $slow); $eb.nodes = @(Nodes $eb.win)
    $hid = -not @($eb.nodes | Where-Object { $_.shown -and $_.name -eq 'Reload' }).Count
    $np = (Count $pick) - $cp; $u7 = Box "w9-u1"
    Verdict "U7 Canary's Edit bubble ($($eb.said)), None picked ($r): asked $oka with $na awake page(s) (1+); it says '$said' (the same count: $okt); Reload drawn $rl, Cancel drawn $cl; Cancel: logged $okc, the confirm gone $hid; box lines $np (0); the page on screen reads '$u7' (alpha)" ($oka -and $na -ge 1 -and $okt -and $rl -and $cl -and $okc -and $hid -and $np -eq 0 -and $u7 -eq "alpha")

    $q0 = Asked $runMark "w9-s1dev"
    $c = Count $asked; $cp = Count $pick; $cn = Count $nowIn; $cs = Count $swapped
    $r = PickBox $eb "None"
    $oka = WaitLog $asked ($c + 1) 5; $na2 = if ($oka) { [int](Grp $asked)[1] } else { 0 }
    Start-Sleep -Milliseconds (500 * $slow)
    $r += "; $(Msaa $eb.win @('-Name', 'Reload', '-Role', 0x2B))"
    $okp = (WaitLog $pick ($cp + 1) 5) -and (Grp $pick)[1] -eq ""
    $okn = WaitLog $nowIn ($cn + 1) 10; $k = if ($okn) { [int](Grp $nowIn)[1] } else { 0 }
    Start-Sleep (2 * $slow); NoPopups
    $sw8 = @(SwapsSince $cs)
    $allNone = $sw8.Count -gt 0 -and -not @($sw8 | Where-Object { $_ -notlike "none/*" }).Count
    $onScreen = @($sw8 | Where-Object { $_ -eq "none/on screen" }).Count
    $asleep = @($sw8 | Where-Object { $_ -eq "none/asleep" }).Count
    $q1 = Asked $runMark "w9-s1dev"
    $v1 = Box "w9-u1"; $vp = Box "w9-apin"; $vg = Box "w9-s1beta"; $vf = Box "w9-alpha"
    $vd = Box "w9-s1dev"; $q2 = Asked $runMark "w9-s1dev"
    Verdict "U8 None picked again ($r): asked $oka ($na2 awake), the box line $okp, now in none $okn with $k page(s) followed (>= $na2); swaps: $($sw8.Count), all none $allNone, on screen $onScreen (1), asleep $asleep (1+); S3's sleeping page asked for $q0 then $q1 (0, 0), after shown $q2 (1+); reads: on screen '$v1', pinned '$vp', S3's '$vd' (nobox); the guest '$vg' (beta); the Favorite '$vf' (alpha)" ($oka -and $okp -and $okn -and $k -ge $na2 -and $k -eq $sw8.Count -and $allNone -and $onScreen -eq 1 -and $asleep -ge 1 -and $q0 -eq 0 -and $q1 -eq 0 -and $q2 -ge 1 -and $v1 -eq "nobox" -and $vp -eq "nobox" -and $vd -eq "nobox" -and $vg -eq "beta" -and $vf -eq "alpha")

    $ar = Count "archived a manual close"; $ns = Count "not archived: a box swap's close"
    Verdict "U9 run 4's log: 'archived a manual close' lines $ar (0); 'not archived: a box swap's close' lines $ns (said only)" ($ar -eq 0)
    Stop-Browser "4"

    # ---- step 3 (patch 121): guests, and a box deleted in Helium ----
    SetSpaceBox $canary $alphaId
    Say "==== run 6: Canary given Alpha with the browser closed: its pages, in no box since U8, are guests"
    Start-Browser "6" -Restore
    Start-Sleep (3 * $slow)
    Go "%+3" $canary; $gn = Guest "w9-u1"; $gb = Guest "w9-s1beta"
    Go "%+2" $work; $ga = Guest "w9-s1key"
    Verdict "V5 guests after the restart: in Canary (Alpha) the no-box page's row names '$gn' (No container), the Beta tab's '$gb' (Beta); in Work (no box) the Alpha tab's '$ga' (Alpha)" ($gn -eq "No container" -and $gb -eq "Beta" -and $ga -eq "Alpha")

    Go "%+3" $canary
    $ownNone = "\[workspaces\] box: Archive opens in no box, its own \(workspace '$canary'\)"
    Show (Target "w9-u1")
    $c = Count $arc3; $r = Keys "^w"; $oka = WaitLog $arc3 ($c + 1) 5
    $c = Count $qs; $cl = Count $ownNone
    $r += "; $(Keys '%+f')"; Start-Sleep (1 * $slow)
    $r += "; $(Keys (Title 'w9-u1'))"; Start-Sleep (2 * $slow)
    $r += "; $(Keys '{ENTER}')"
    $okq = WaitLog $qs ($c + 1) 10; $null = WaitTab "w9-u1" 15; $v6 = Box "w9-u1"; $l6 = (Count $ownNone) - $cl; $g6 = Guest "w9-u1"
    Verdict "V6 the 'No container' guest archived ($oka), restored through quick search (restored: $okq; $r): 'Archive opens in no box, its own' lines $l6 (1); reads '$v6' (nobox, not Canary's alpha); its row names '$g6' (No container)" ($oka -and $okq -and $l6 -eq 1 -and $v6 -eq "nobox" -and $g6 -eq "No container")
    Stop-Browser "6"

    # Alpha deleted in Helium while Canary names it: gone from helium.containers.list, kept as a "used" snapshot (what
    # Helium keeps for a deleted box that still has tabs, and still resolves). The fork reads it as no box.
    & python -I "$here\prefs.py" "$($script:prof)\Default\Preferences" "helium.containers.list=[$betaDict]" "helium.containers.used={""$alphaId"":$alphaDict}"
    if ($LASTEXITCODE -ne 0) { throw "prefs.py could not take the box Alpha out of Helium's list" }
    Say "==== run 7: the box Alpha deleted in Helium (a used snapshot only), Canary still names it"
    Start-Browser "7" -Restore
    Start-Sleep (3 * $slow)
    Go "%+3" $canary
    $anyNew = "\[workspaces\] box: new tab opens in"; $c = Count $anyNew
    $r = TypedTab "key" "w9-v7key"; $v7 = Box "w9-v7key"; $l7 = (Count $anyNew) - $c
    $dc = ChipDesc "Canary"; $gn = Guest "w9-u1"
    $forgot = "\[workspaces\] box: workspace '$canary' forgot a box Helium no longer lists"; $cf = Count $forgot
    $eb = EditBubble "Canary"
    $okf = WaitLog $forgot ($cf + 1) 5; $lf = (Count $forgot) - $cf
    $val = "$(@(Msaa $eb.win @('-List', '-Values') | ForEach-Object { if ($_ -match '^\s*Container\|0x[0-9A-F]+.*\|=(.+)$') { $Matches[1] } }) | Select-Object -First 1)"
    NoPopups
    Go "%+2" $work; $ga = Guest "w9-s1key"
    Say "      V7 the Edit bubble ($($eb.said)): the Container drop-down's value '$val' (None; said only)"
    Verdict "V7 a deleted box reads as no box: in Canary, Ctrl+T ($r) reads '$v7' (beta: Helium's own setting, not alpha); 'new tab opens in' lines $l7 (0); Canary's chip says '$dc' (no Container line); the no-box page's row names '$gn' (none: no guest now); in Work the Alpha tab's row names '$ga' (Alpha: the snapshot's name)" ($v7 -eq "beta" -and $l7 -eq 0 -and $dc -notmatch 'Container:' -and $gn -eq "" -and $ga -eq "Alpha")
    # Patch 122: a tab's typed title (E11) is its row's screen-reader name too. The page's own title is "w9 v7key".
    Go "%+3" $canary
    $r = RightClickRow "w9-v7key"; $r += "; $(OtherPress '^Rename tab')"; Start-Sleep (1 * $slow)
    $r += "; $(Keys '^a')"; $r += "; $(Keys 'w9 named{ENTER}')"; Start-Sleep (2 * $slow); NoPopups
    # The tab is in Beta (V7) and Canary has no box now: its row is a guest's, "Beta <dot> w9 named" (RowRe takes the mark).
    $named = RowsShown "w9-named"; $gw = Guest "w9-named"; $old = RowsShown "w9-v7key"
    Verdict "W1 a renamed tab's row is named as typed: 'Rename tab' ($r) typed 'w9 named'; rows named so $named (1), with the guest mark '$gw' (Beta); rows still named by the page's title $old (0)" ($named -eq 1 -and $gw -eq "Beta" -and $old -eq 0)
    Stop-Browser "7"
    $kept = "$(& python -I -c 'import json,sys; p,g=sys.argv[1:3]; d=json.load(open(p,encoding="utf-8")); print([i for i in d["helium"]["workspaces"]["list"]["items"] if i["guid"]==g][0].get("container","<none>"))' "$($script:prof)\Default\Preferences" $canary)"
    Verdict "V8 the Edit bubble opened on a deleted box forgets it: 'forgot a box Helium no longer lists' lines $lf (1; waited: $okf); with the browser closed, Canary's box in the file is '$kept' (<none>, was $alphaId)" ($lf -eq 1 -and $kept -eq "<none>")
    & python -I "$here\prefs.py" "$($script:prof)\Default\Preferences" "helium.containers.list=[$alphaDict,$betaDict]" "helium.containers.used={}"
    if ($LASTEXITCODE -ne 0) { throw "prefs.py could not write the two boxes back" }

    SetSpaceBox $canary $alphaId
    Say "==== run 5: the flag OFF, Canary's box still Alpha"
    Start-Browser "5" -Restore -FlagOff
    Start-Sleep (3 * $slow)
    Go "%+3" $canary
    $r = TypedTab "key" "w9-t1key"; $t1 = Box "w9-t1key"
    $eb = EditBubble "Canary"
    $noCb = $eb.win -ne [IntPtr]::Zero -and -not @($eb.nodes | Where-Object { $_.shown -and $_.name -eq 'Container' }).Count
    NoPopups
    $lt = Count $boxLine
    Verdict "T  flag off, in Canary (box Alpha): Ctrl+T ($r) reads '$t1' (nobox); the Edit bubble ($($eb.said)) has no Container drop-down $noCb; 'box:' lines $lt (0)" ($t1 -eq "nobox" -and $noCb -and $lt -eq 0)
    Stop-Browser "5"

    # Option A (patch 126): the flag on, Helium's own switch off; Canary's box stays Alpha in the file.
    & python -I "$here\prefs.py" "$($script:prof)\Default\Preferences" "helium.containers.enabled=false"
    if ($LASTEXITCODE -ne 0) { throw "prefs.py could not turn Helium's containers switch off" }
    Say "==== run 8: the flag on, Helium's containers switch OFF, Canary's box still Alpha"
    Start-Browser "8" -Restore
    Start-Sleep (3 * $slow)
    Go "%+3" $canary
    $c = Count $boxLine
    $r = TypedTab "key" "w9-y1key"; $y1 = Box "w9-y1key"; $d1 = ChipDesc "Canary"
    $eb = EditBubble "Canary"
    $noCb = $eb.win -ne [IntPtr]::Zero -and -not @($eb.nodes | Where-Object { $_.shown -and $_.name -eq 'Container' }).Count
    NoPopups
    Start-Sleep (1 * $slow)
    $ly = (Count $boxLine) - $c
    Verdict "Y1 switch off, in Canary (box Alpha): Ctrl+T ($r) reads '$y1' (nobox: neither Alpha nor Helium's Beta); the Edit bubble ($($eb.said)) has no Container drop-down $noCb; 'box:' lines $ly (0); Canary's chip says '$d1' (no Container line)" ($y1 -eq "nobox" -and $noCb -and $ly -eq 0 -and $d1 -notmatch 'Container:')
    Go "%+2" $work
    $r = TypedTab "key" "w9-y2"; $b0 = Box "w9-y2"
    $s0 = @(SwapsSince 0).Count
    $r += "; $(MenuMove 'w9-y2' 'Canary')"
    Start-Sleep (2 * $slow)
    Go "%+3" $canary
    $in2 = RowsShown "w9-y2"; $y2 = Box "w9-y2"; $s2 = @(SwapsSince 0).Count - $s0
    Verdict "Y2 switch off: a Work page ('$b0') moved by its menu to Canary ($r): 'swapped' lines $s2 (0), drawn in Canary $in2 (1), reads '$y2' (nobox)" ($b0 -eq "nobox" -and $s2 -eq 0 -and $in2 -eq 1 -and $y2 -eq "nobox")
    Forward "Beta" "w9-y3"; $b3 = Box "w9-y3"
    $g3 = Guest "w9-y3"; $g2 = Guest "w9-y2"
    Verdict "Y3 switch off, marks in Canary: a --container=Beta page reads '$b3' (beta), its row names '$g3' (Beta: a guest); the moved no-box page's row names '$g2' (none: no guest)" ($b3 -eq "beta" -and $g3 -eq "Beta" -and $g2 -eq "")
    # Turned on the way Helium's settings page does it, with the browser running: the watch on the switch redraws.
    $set = OpenSettings $script:prof
    $dev = if ($set.ready) { $set.page.webSocketDebuggerUrl } else { $null }
    $on = if ($dev) { Evaluate $dev "chrome.settingsPrivate.setPref('helium.containers.enabled', true, '')" }
    $now = if ($dev) { Evaluate $dev "chrome.settingsPrivate.getPref('helium.containers.enabled').then(p => p.value)" }
    if ($set.page) { try { $null = Invoke-RestMethod -TimeoutSec 10 -Uri "$($set.base)/close/$($set.page.id)" } catch {} }
    Start-Sleep (2 * $slow)
    Go "%+3" $canary
    $g2 = Guest "w9-y2"; $g3 = Guest "w9-y3"; $d4 = ChipDesc "Canary"
    $anyNew = "\[workspaces\] box: new tab opens in"; $c = Count $anyNew
    $r = TypedTab "key" "w9-y4key"; $y4 = Box "w9-y4key"; $l4 = (Count $anyNew) - $c
    $eb = EditBubble "Canary"
    $hasCb = @($eb.nodes | Where-Object { $_.shown -and $_.name -eq 'Container' }).Count -gt 0
    $val = "$(@(Msaa $eb.win @('-List', '-Values') | ForEach-Object { if ($_ -match '^\s*Container\|0x[0-9A-F]+.*\|=(.+)$') { $Matches[1] } }) | Select-Object -First 1)"
    NoPopups
    Verdict "Y4 the switch turned on while running ($($set.note); setPref $on, getPref $now): the no-box page's row names '$g2' (No container), the Beta page's '$g3' (Beta); Canary's chip says '$d4' (Container: Alpha); Ctrl+T ($r) reads '$y4' (alpha), 'new tab opens in' lines $l4 (1); the Edit bubble ($($eb.said)) has the Container drop-down $hasCb, at '$val' (said only)" ($now -eq $true -and $g2 -eq "No container" -and $g3 -eq "Beta" -and $d4 -match 'Container: Alpha' -and $y4 -eq "alpha" -and $l4 -eq 1 -and $hasCb)
    Stop-Browser "8"
    $kept8 = "$(& python -I -c 'import json,sys; p,g=sys.argv[1:3]; d=json.load(open(p,encoding="utf-8")); print([i for i in d["helium"]["workspaces"]["list"]["items"] if i["guid"]==g][0].get("container","<none>"))' "$($script:prof)\Default\Preferences" $canary)"
    Verdict "Y5 with the browser closed, Canary's box in the file is '$kept8' ($($alphaId): kept through the switch off)" ($kept8 -eq $alphaId)
} catch {
    Say "ERROR: $_"; $script:failed++
    if ($script:bpid) { Stop-Browser "aborted" }
} finally {
    if ($script:bpid -and (Get-Process -Id $script:bpid -EA SilentlyContinue)) { Stop-Browser "cleanup" }
    if ($script:server) { Stop-Process -Id $script:server.Id -EA SilentlyContinue }
}
Verdict "Z  crash markers (case-sensitive): $($script:markerLogs -join ', ')" ($script:markerTotal -eq 0)
if ($script:findings.Count) { Say "FINDINGS:"; $script:findings | ForEach-Object { Say "  - $_" } }
# A failed run keeps its browser logs: the next run writes over the same names, and a row that slips once (S6 and S9,
# 2026-12-09) cannot be explained without them. Only logs written since this run started: a run that stops early
# leaves the later runs' logs of an earlier day behind (12-10's first Dcheck kept 12-09's runs 2-7).
if ($script:failed) {
    $keep = "$ws\$Tag$suffix-failed-$(Get-Date -Format 'MMdd-HHmmss')"
    $null = New-Item -ItemType Directory -Path $keep -Force
    Get-ChildItem -Path "$ws\$Tag$suffix-*-run.log" -EA SilentlyContinue | Where-Object { ($suffix -or $_.Name -notlike "$Tag-dcheck-*") -and $_.LastWriteTime -ge $script:start } | Copy-Item -Destination $keep
    Say "  kept the run logs of this failed run in $keep"
}
Say "RESULT $Tag$suffix pass=$($script:passed) fail=$($script:failed) verdict=$(if ($script:failed) { 'FAIL' } else { 'PASS' })"
exit [int]($script:failed -gt 0)
