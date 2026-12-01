# PreToolUse hook for Windows without Git Bash: the same check as guard-secrets.sh, rule for rule
# and in the same order (read its header for the rules). Fails open: anything it cannot read is
# allowed; prints nothing then. Regexes are written to mean the same in .NET and in POSIX ERE, and
# are tried line by line, as grep does.
try {
    # Claude Code sends UTF-8. Read the bytes as such: [Console]::In decodes with the console's
    # code page, which garbles a user folder with a Polish letter.
    $stdin = New-Object System.IO.StreamReader([Console]::OpenStandardInput(), (New-Object System.Text.UTF8Encoding $false))
    $call = $stdin.ReadToEnd() | ConvertFrom-Json
} catch { exit 0 }
if (-not $call -or -not $call.tool_input) { exit 0 }
$in = $call.tool_input
# A field's value as the sh guard reads it: a line break as " ; ", other control spaces as spaces.
function Field($name) {
    if ($in.PSObject.Properties[$name]) { [string]$in.$name -replace '\n', ' ; ' -replace '[\r\t\f\x08]', ' ' } else { '' }
}
function Lines($list) { (@($list | Where-Object { $_ -ne '' }) -join "`n") }
# The first match of $re in $text, line by line: case-blind (MatchCi) or exact (MatchCs; not Mi,
# which is the Move-Item alias).
function Hit($text, $re, $opts) {
    foreach ($line in ([string]$text -split "`n")) {
        $m = [regex]::Match($line, $re, $opts)
        if ($m.Success) { return $m.Value }
    }
    return ''
}
function MatchCi($text, $re) { Hit $text $re ([Text.RegularExpressions.RegexOptions]::IgnoreCase) }
function MatchCs($text, $re) { Hit $text $re ([Text.RegularExpressions.RegexOptions]::None) }

$tool = [string]$call.tool_name
$gp = $null
switch -Regex ($tool) {
    '^Read$' { $targets = @(Field 'file_path') }
    '^Grep$' { $targets = @((Field 'path'), (Field 'pattern'), (Field 'glob')); $gp = @((Field 'path'), (Field 'glob')) }
    '^Glob$' { $targets = @((Field 'path'), (Field 'pattern')) }
    '^(Bash|PowerShell)$' { $targets = @(Field 'command') }
    '^(Edit|MultiEdit|Write|NotebookEdit)$' { $targets = @((Field 'file_path'), (Field 'notebook_path')) }
    default { exit 0 }
}
if ($null -eq $gp) { $gp = $targets }
$targets = Lines $targets
$gp = Lines $gp
# Not a rule, as in guard-secrets.sh: before a `tm permissions` command (issue #163), the session's permission mode
# and Claude Code's project folder go to the data folder for that command to read. Nothing is printed.
if ($tool -match '^(Bash|PowerShell)$' -and $env:CLAUDE_PLUGIN_DATA -and $targets -match '^\s*tm\s+permissions(\s|$)') {
    try {
        if (Test-Path -LiteralPath $env:CLAUDE_PLUGIN_DATA -PathType Container) {
            $proj = if ($env:CLAUDE_PROJECT_DIR) { $env:CLAUDE_PROJECT_DIR } else { [string]$call.cwd }
            $line = "{0}`t{1}`t{2}`n" -f [DateTimeOffset]::UtcNow.ToUnixTimeSeconds(), ([string]$call.permission_mode -replace '\s', ''), $proj
            [IO.File]::WriteAllText((Join-Path $env:CLAUDE_PLUGIN_DATA 'permission-mode'), $line, (New-Object System.Text.UTF8Encoding $false))
        }
    } catch { }
}
$all = ($in | ConvertTo-Json -Compress -Depth 10)
# The three readings guard-secrets.sh names P, Q and N, for the paths and for the whole call.
$P = $gp.Replace('\', '/')
$Q = $P -replace '["''`]', ''
$N = $gp -replace '[\\"''`]', ''
$TN = $targets -replace '[\\"''`]', ''
$TP = $targets.Replace('\', '/')
# The readings E, H and R of a command, as bootstrap/command-words.awk builds them (it says what they
# hold): E (here $EW) for the dot-name glob, H ($HW) for the key-search rule, R ($RW) for the
# data-parent rule. Other tools: E and R are Q.
function NeutText($t) { $t -replace '[*?\[ ;|&()<>{}]', '_' }
function BareText($t) { ($t -replace '["''`]', '') -replace "`n", ' ; ' }
function ShellLine($t) { $t -match '(^|[ ;|&(/\\])(sh|bash|zsh|dash|ksh|mksh|fish|pwsh|powershell|cmd|source|eval|iex|\.)(\.exe)?([ ;|&)]|$)' }
function RunsCode($c) {
    ($c -match '(^|[ /\\])(sh|bash|zsh|dash|ksh|mksh|fish|pwsh|powershell|cmd)(\.exe)?( .*)? +(-[a-z]*c|-command|-c[a-z]*|/[ck]) *$') -or
    ($c -match '(^| )(eval|iex|invoke-expression)( .*)? *$') -or ($c -match '(^| )/[ck] *$')
}
function PsGlob($t) { $t.Replace('\', '/') -match '^([^ ]*/)?\.[a-z0-9_-]*[*?][a-z0-9_.*?/-]*$' }
# Where PowerShell never expands a quoted string as a path (command-words.awk's psnopath says which),
# from the last 300 characters before it.
function PsNoPath([string]$str, [int]$n) {
    $b = if ($n -gt 300) { 'x' + $str.Substring($n - 300, 300) } else { $str.Substring(0, $n) }
    if ($b -match '(^|[^a-z0-9_-])-(patt(e(rn?)?)?|lit(e(r(a(l(p(a(th?)?)?)?)?)?)?)?|pspath|lp)(:| +)([a-z0-9_]+ *, *)*$') { return 2 }
    if ($b -match '(^|[^a-z0-9_-])-[ic]?((not)?match|replace|split) *$') { return 2 }
    [int]($b -match '\[ *(system\.)?(text\.regularexpressions\.)?regex *\] *((:: *[a-z]+ *\( *(([^(),;|&{}\n]|\([^();|&{}\n]*\))*, *)?)?)$')
}
function CommandWords([string]$s, [string]$mode) {
    $NL = "`n"; $L = $s.Length; $e = New-Object Text.StringBuilder; $h = New-Object Text.StringBuilder
    $cur = ''; $pend = @(); $ls = 0; $ar = 0
    $r = New-Object Text.StringBuilder; $rl = 0; $lp = -1  # $lp: where the last string that is no path, and whose list is none, ends
    for ($i = 0; $i -lt $L; $i++) {
        $c = $s[$i]
        if ($c -eq "`n") {
            [void]$e.Append(' ; '); [void]$h.Append(' ; '); $cur = ''
            $p = $i + 1
            if ($mode -eq 'ps') { $ls = $p; continue }
            $line = $s.Substring($ls, $i - $ls)
            foreach ($hd in $pend) {  # the heredoc bodies, one after the other
                $body = New-Object Collections.Generic.List[string]; $q = $p
                while ($q -lt $L) {
                    $j = $s.IndexOf([char]10, $q); $end = if ($j -ge 0) { $j } else { $L }
                    $ln = $s.Substring($q, $end - $q); $t = $ln
                    if ($hd.Dash) { $t = $t -replace '^\t+', '' }
                    $t = $t -replace '[ \t]+$', ''
                    $q = $end + 1
                    if ($t -ceq $hd.Word) { break }
                    $body.Add($ln)
                }
                $b = $body -join $NL
                if ((ShellLine $line) -or (-not $hd.Quoted -and $b -match '\$\(|`')) {
                    [void]$e.Append((BareText $b) + ' ; '); [void]$h.Append(($b -replace $NL, ' ; ') + ' ; ')
                }
                $p = $q
            }
            $pend = @(); $i = $p - 1; $ls = $p
            continue
        }
        if ($mode -eq 'ps') {
            if ($c -eq '`') {  # PowerShell's escape: the next character as it is
                $x = if ($i + 1 -lt $L) { [string]$s[$i + 1] } else { '' }; $i++
                if ($x -ne $NL) { [void]$e.Append($x); $cur += $x; [void]$h.Append("$c$x") } else { [void]$h.Append(' ') }
                continue
            }
            if ($c -eq '@' -and $i + 1 -lt $L -and ($s[$i + 1] -eq "'" -or $s[$i + 1] -eq '"')) {
                $qc = [string]$s[$i + 1]; $j = $s.IndexOf([char]10, $i + 2)
                if ($j -ge 0 -and $s.Substring($i + 2, $j - $i - 2) -match '^[ \t]*$') {  # a here-string
                    $k = $s.IndexOf("$NL$qc@", $j, [StringComparison]::Ordinal)
                    $body = if ($k -ge 0) { $s.Substring($j + 1, $k - $j - 1) } else { $s.Substring($j + 1) }
                    if ($qc -eq '"' -and $body -match '\$\(') { [void]$e.Append((BareText $body)); [void]$h.Append(($body -replace $NL, ' ; ')) }
                    $i = if ($k -ge 0) { $k + 2 } else { $L }
                    continue
                }
            }
            if ($c -eq "'" -or $c -eq '"') {
                $t = New-Object Text.StringBuilder; $j = $i + 1
                while ($j -lt $L) {
                    $x = $s[$j]
                    if ($x -eq $c -and $j + 1 -lt $L -and $s[$j + 1] -eq $c) { [void]$t.Append($x); $j += 2; continue }
                    if ($c -eq '"' -and $x -eq '`') { [void]$t.Append($s.Substring($j, [Math]::Min(2, $L - $j))); $j += 2; continue }
                    if ($x -eq $c) { break }
                    [void]$t.Append($x); $j++
                }
                $t = $t.ToString()
                $nop = if ($lp -ge 0 -and $s.Substring($lp + 1, $i - 1 - $lp) -match '^ *, *$') { 2 } else { PsNoPath $s $i }
                $lp = if ($nop -eq 2) { $j } else { -1 }
                if ((RunsCode $cur) -or ((PsGlob $t) -and -not $nop) -or ($c -eq '"' -and $t -match '\$\(')) { [void]$e.Append((BareText $t)) } else { [void]$e.Append((NeutText $t)) }
                $w = $s.Substring($i, [Math]::Min($j, $L - 1) - $i + 1); [void]$h.Append($w); $cur += $w; $i = $j
                continue
            }
            # -Path:.e* gives -Path its value: in E the value is a word of its own.
            if ($c -eq ':' -and $cur -match '(^| )-[A-Za-z][A-Za-z0-9_]*$') { [void]$e.Append(' ') } else { [void]$e.Append($c) }
            [void]$h.Append($c); $cur += $c
            if ($c -match '[;|&(]') { $cur = '' }
            continue
        }
        # bash
        if ($c -eq '\') {
            $x = if ($i + 1 -lt $L) { [string]$s[$i + 1] } else { '' }; $i++
            if ($x -eq $NL -or $x -match '^[();|&]$') { [void]$r.Append($s.Substring($rl, $i - 1 - $rl)).Append('  '); $rl = $i + 1 }
            if ($x -match '^[*?\[]$') { [void]$e.Append('_') } elseif ($x -ne $NL) { [void]$e.Append("/$x") }
            if ($x -ne $NL) { [void]$h.Append("$c$x"); $cur += "$c$x" } else { [void]$h.Append(' '); $cur += ' ' }  # a continued line
            continue
        }
        if ($c -eq "'" -or ($c -eq '$' -and $i + 1 -lt $L -and $s[$i + 1] -eq "'")) {
            $ansi = $c -eq '$'; if ($ansi) { $i++ }
            $t = New-Object Text.StringBuilder; $j = $i + 1
            while ($j -lt $L) {
                $x = $s[$j]
                if ($ansi -and $x -eq '\') { [void]$t.Append($s.Substring($j, [Math]::Min(2, $L - $j))); $j += 2; continue }
                if ($x -eq "'") { break }
                [void]$t.Append($x); $j++
            }
            $t = $t.ToString()
            if (RunsCode $cur) { [void]$e.Append((BareText $t)) } else { [void]$e.Append((NeutText $t)) }
            $w = $s.Substring($i, [Math]::Min($j, $L - 1) - $i + 1); if ($ansi) { $w = "`$$w" }
            [void]$h.Append($w); $cur += $w; $i = $j
            continue
        }
        if ($c -eq '"') {
            $t = New-Object Text.StringBuilder; $j = $i + 1
            while ($j -lt $L) {
                $x = $s[$j]
                if ($x -eq '\') { [void]$t.Append($s.Substring($j, [Math]::Min(2, $L - $j))); $j += 2; continue }
                if ($x -eq '"') { break }
                [void]$t.Append($x); $j++
            }
            $t = $t.ToString()
            if ((RunsCode $cur) -or $t -match '\$\(|`') { [void]$e.Append((BareText $t)) } else { [void]$e.Append((NeutText $t)) }
            $w = $s.Substring($i, [Math]::Min($j, $L - 1) - $i + 1); [void]$h.Append($w); $cur += $w; $i = $j
            continue
        }
        if ($c -eq '`') { [void]$e.Append(' '); [void]$h.Append($c); $cur = ''; continue }
        if ($c -eq '(' -and $i + 1 -lt $L -and $s[$i + 1] -eq '(') { $ar++ }
        if ($c -eq ')' -and $i + 1 -lt $L -and $s[$i + 1] -eq ')' -and $ar -gt 0) { $ar-- }
        if ($c -eq '<' -and $i + 1 -lt $L -and $s[$i + 1] -eq '<' -and -not ($i + 2 -lt $L -and $s[$i + 2] -eq '<') -and -not $ar) {
            $j = $i + 2; $dash = $false
            if ($j -lt $L -and $s[$j] -eq '-') { $dash = $true; $j++ }
            while ($j -lt $L -and ($s[$j] -eq ' ' -or $s[$j] -eq "`t")) { $j++ }
            $w = ''
            while ($j -lt $L -and $s[$j] -notmatch '[ \t;|&()<>\n]') { $w += $s[$j]; $j++ }
            if ($w) {
                $pend += [pscustomobject]@{ Dash = $dash; Quoted = ($w -match '["''\\]'); Word = ($w -replace '["''\\]', '') }
                $part = $s.Substring($i, $j - $i); [void]$e.Append($part); [void]$h.Append($part); $cur += $part; $i = $j - 1
                continue
            }
        }
        [void]$e.Append($c); [void]$h.Append($c); $cur += $c
        if ($c -match '[;|&(]') { $cur = '' }
    }
    if ($rl -lt $L) { [void]$r.Append($s.Substring($rl)) }
    return @((($e.ToString().Replace('\', '/')) -replace "`n", ' ; '), ($h.ToString() -replace "`n", ' ; '), ((($r.ToString().Replace('\', '/')) -replace '["''`]', '') -replace "`n", ' ; '))
}
# (EW, HW and RW: PowerShell names are case-blind, and $h is taken.)
$EW = $Q; $HW = $targets; $RW = $Q
if ($tool -match '^(Bash|PowerShell)$' -and $in.PSObject.Properties['command']) {
    try {
        $two = CommandWords (([string]$in.command) -replace '[\r\t\f\x08]', ' ') $(if ($tool -eq 'PowerShell') { 'ps' } else { 'bash' })
        $EW = $two[0]; $HW = $two[1]; if ($tool -eq 'Bash') { $RW = $two[2] }
    } catch { $EW = $Q; $HW = $targets; $RW = $Q }
}
$HP = $HW.Replace('\', '/')
$HQ = $HP -replace '["''`]', ''
$data = ([string]$env:CLAUDE_PLUGIN_DATA).Replace('\', '/')
$cwd = ([string]$call.cwd).Replace('\', '/')
$dl = $data.ToLowerInvariant(); $cl = $cwd.ToLowerInvariant()
$above = [bool]($dl -and $cl -and $dl.StartsWith("$cl/", [StringComparison]::Ordinal))

$workspace = [bool]($cl -match '/runs/0[0-9]-|/runs$')
if ($cwd) {
    if (Test-Path -LiteralPath (Join-Path $cwd '.secrets') -PathType Container) { $workspace = $true }
    if (Get-ChildItem -LiteralPath (Join-Path $cwd 'runs') -Directory -ErrorAction SilentlyContinue | Where-Object { $_.Name -match '^0[0-9]-' }) { $workspace = $true }
}

$rule = ''; $what = ''; $how = ''; $hit = ''
function Deny($r, $w, $h) {  # sets them in the caller's scope (the guard's own)
    Set-Variable -Name rule -Value $r -Scope 1; Set-Variable -Name what -Value $w -Scope 1; Set-Variable -Name how -Value $h -Scope 1
}

# Command position (guard-secrets.sh says where).
$AT = '(^|[;&|({`]|(^| )-[A-Za-z]*c +["'']?|(^| )/[cCkK] +|(^|[^A-Za-z0-9_-])(sudo|xargs|exec|command|nohup|time|env|then|do|else|elif|if|while|until|nice|stdbuf|!|timeout +[^ ]+) ) *'
$END = ' *([;|&)}>"'']|$)'

# token
if (MatchCs $all 'r8_[A-Za-z0-9]{30,}') {
    Deny 'token' 'this call holds a Replicate key (a token that starts with r8_)' 'Never write, pass or print a key: tm reads the keys itself.'
}
# data-cwd
if (-not $rule -and $dl -and $cl) {
    if (("$cl/").StartsWith("$dl/", [StringComparison]::Ordinal)) {
        $w = "this session's folder is inside the plugin's data folder, where secrets.env (the keys) is kept"
        $h = 'First cd back to the project folder; a plain cd is allowed.'
        if ($tool -match '^(Bash|PowerShell)$') {
            if (-not (MatchCi $targets '^ *cd( +[^;&|]*)? *$') -or (MatchCi $Q '(^|[/ ])\.\.([/ ]|$)')) { Deny 'data-cwd' $w $h }
        } elseif ($tool -match '^(Grep|Glob)$') { Deny 'data-cwd' $w $h }
    }
}
# secrets-file
if (-not $rule) {
    $hit = MatchCi "$P`n$N" 'secrets\.(env|e[*?[]|[*?[])|secrets(\*|\[|\?[^ ;|&)])|ecrets\.env|secret~[0-9]'
    if ($hit) { Deny 'secrets-file' 'this call names secrets.env, the file that holds the keys' "Don't open, search or copy it: tm reads it itself." }
}
# key-variable
if (-not $rule -and ($tool -ne 'Grep' -or $workspace)) {
    $hit = MatchCs $TN 'REPLICATE_API_TOKEN|ELEVENLABS_API_KEY'
    if (-not $hit) { $hit = MatchCi $TN '(env:|%|\$\{?)[A-Za-z_]*(replicate_api_token|elevenlabs_api_key)' }
    if ($hit) { Deny 'key-variable' 'this call names a key variable (Replicate or ElevenLabs)' "Don't print or test it: tm reads the keys itself." }
}
# env-dump
if (-not $rule -and $tool -match '^(Bash|PowerShell)$') {
    $re = "$AT([^ ;|&(]*/)?(env|printenv)( +-[A-Za-z0-9-]*)*$END|${AT}set$END|$AT(export|declare|typeset)( +-[pxg]+)*$END"
    $re += "|${AT}compgen +-[ve]|${AT}ps +[a-z]*e[a-z]*( |$)|/[ck] +set +[a-z0-9_]+$END"
    $re += '|\$\{![A-Za-z_][A-Za-z0-9_]*[*@]\}|/proc/[^/ ]*/environ|GetEnvironmentVariables'
    $re += '|(python[0-9.]*|node|perl|ruby|deno|bun|php) [^|&]*(os\.environ($|[^.[a-z_]|\.(items|copy|keys|values))|process\.env($|[^.[a-z_])|%env)'
    $re += '|(^|[^$A-Za-z0-9_:])env:/?( *([|)]|$)|\*|[A-Za-z0-9_]*[*?[])'
    $hit = MatchCi "$TP`n$TN" $re
    if ($hit) { Deny 'env-dump' 'this command prints the whole environment, which can hold the keys' 'Print only the variable you need, by name (for example echo "$TM_PLUGIN_ROOT").' }
}
# data-folder, data-climb and data-parent (guard-secrets.sh says how the mentions are read).
function MovedBelow {  # does the command start with a cd to a folder below the session's, and move nowhere else?
    $l = $HW.ToLowerInvariant(); $folder = $cwd -replace '/+$', ''
    if ($l -match '\.\.|(^|[ /])\.[*?\[]|[$`]|(^|[^a-z])(eval|source)([^a-z]|$)|--chdir|\s-c\s') { return $false }
    if ([regex]::Matches($l, '(^|[^a-z0-9_./-])(cd|pushd|popd|chdir|set-location|push-location|pop-location|sl)([^a-z0-9_=.-]|$)').Count -ne 1) { return $false }
    $m = [regex]::Match($l, $(if ($tool -eq 'PowerShell') { '^ *(cd|chdir|sl|set-location|pushd|push-location) +' } else { '^ *cd +' }))
    if (-not $m.Success) { return $false }
    $t = $HW.Substring($m.Length)
    if ($t.StartsWith('"') -or $t.StartsWith("'")) {
        $n = $t.IndexOf($t[0], 1); if ($n -lt 0) { return $false }
        $rest = $t.Substring($n + 1); $t = $t.Substring(1, $n - 1)
    } else {
        $m = [regex]::Match($t, '^[^ ;&|()<>]+'); if (-not $m.Success) { return $false }
        $rest = $t.Substring($m.Length); $t = $m.Value
        if ($t -match '["'']' -or ($tool -ne 'PowerShell' -and $t.Contains('\'))) { return $false }
        if ($t.StartsWith('~/')) { $t = ([string]$(if ($HOME) { $HOME } else { $env:USERPROFILE })).Replace('\', '/') + $t.Substring(1) }
    }
    if ($rest -notmatch '^ *(;|&&)' -or -not $t -or $t -match '^[-~]|[*?\[]') { return $false }
    $t = $t.Replace('\', '/')
    if ($folder -match '^[A-Za-z]:' -and $t -match '^/[A-Za-z]/') { $t = $t.Substring(1, 1) + ':' + $t.Substring(2) }
    if ($t -notmatch '^(/|[A-Za-z]:)') { $t = "$folder/$t" }
    while ($t -match '/\.?/') { $t = ([regex]'/\.?/').Replace($t, '/', 1) }
    $t = $t -replace '/\.?$', ''; $tl = $t.ToLowerInvariant()
    if (-not $t.StartsWith("$folder/", [StringComparison]::Ordinal) -or "$dl/".StartsWith("$tl/", [StringComparison]::Ordinal) -or "$tl/".StartsWith("$dl/", [StringComparison]::Ordinal)) { return $false }
    $at = $folder
    foreach ($part in ($t.Substring($folder.Length + 1) -split '/')) {  # each folder on the way is a real one, no link
        $at = "$at/$part"
        if (-not (Test-Path -LiteralPath $at -PathType Container)) { return $false }
        if ((Get-Item -LiteralPath $at -Force).Attributes -band [IO.FileAttributes]::ReparsePoint) { return $false }
    }
    return $true
}
if (-not $rule) {
    $moved = $false
    if ($above -and $tool -match '^(Bash|PowerShell)$') { try { $moved = MovedBelow } catch { $moved = $false } }
    $soh = [string][char]1
    $re = '(\$\{?(env:)?|%)?(claude|tm)_plugin_data[}%]?|plugins/data/[^/ ;|&)]*(trendsmesh|[*?[~])[^/ ;|&)]*'
    $re += '|plugins/data/?([ ;|&)]|$)|(^|[^a-z0-9_.-])data/trendsmesh-playbooks[^/ ;|&)]*|' + $soh
    # The programs in guard-programs.txt, as one regex, the same as guard-secrets.sh builds. Run as a
    # script block, this file has no $PSScriptRoot: the plugin root comes from CLAUDE_PLUGIN_ROOT.
    $progs = @()
    $plugin = if ($env:CLAUDE_PLUGIN_ROOT) { $env:CLAUDE_PLUGIN_ROOT } elseif ($PSScriptRoot) { Split-Path $PSScriptRoot } else { '' }
    $list = @()
    if ($plugin) { try { $list = [IO.File]::ReadAllLines((Join-Path (Join-Path $plugin 'bootstrap') 'guard-programs.txt')) } catch { $list = @() } }
    foreach ($line in $list) {
        $line = $line.Trim()
        if (-not $line -or $line.StartsWith('#') -or $line.StartsWith('outside:')) { continue }
        $one = ''
        foreach ($ch in $line.ToLowerInvariant().ToCharArray()) {
            if ($ch -eq '*') { $one += '[a-z0-9_*+-][a-z0-9_.*+-]*' }
            elseif ($ch -cmatch '[a-z0-9_/-]') { $one += $ch }
            else { $one += "[$ch]" }
        }
        $progs += $one
    }
    $prog = if ($progs.Count) { '^/(' + ($progs -join '|') + ')([ ;|&)<>]|$)' } else { '' }
    $any = $false; $bad = $null; $parents = @(); $stripped = @()
    foreach ($s in ($RW -split "`n")) {
        foreach ($t in ($s.ToLowerInvariant() -split '[ ;|&()]+')) {
            if ($t -ne '/') { $t = $t -replace '/+$', '' }
            if (-not $t) { continue }
            if ($t -eq '/' -or $t -match '^(~|\$home|\$\{home\}|%userprofile%|\$env:userprofile)$' -or $t -match '(^|/)\.claude(/plugins)?$' `
                -or ($dl -and $t -match '^(/|[a-z]:/)' -and $dl.StartsWith("$t/", [StringComparison]::Ordinal)) `
                -or ($dl -and $cl -and -not $moved -and ($t -eq '.' -or $t -eq '*' -or $t -eq './*') -and $dl.StartsWith("$cl/", [StringComparison]::Ordinal))) {
                $parents += $t
            }
        }
    }
    foreach ($s in ($Q -split "`n")) {
        $l = $s.ToLowerInvariant()
        if ($dl) {
            while (($i = $l.IndexOf($dl, [StringComparison]::Ordinal)) -ge 0) {
                $l = $l.Substring(0, $i) + $soh + $l.Substring($i + $dl.Length)
                $s = $s.Substring(0, $i) + $soh + $s.Substring($i + $dl.Length)
            }
        }
        while (($m = [regex]::Match($l, $re)).Success) {
            $any = $true
            $ref = $s.Substring($m.Index, $m.Length); $rest = $l.Substring($m.Index + $m.Length)
            $pm = if ($prog) { [regex]::Match($rest, $prog) } else { $null }
            if ($pm -and $pm.Success) {
                $cut = $m.Index + $m.Length + 1 + $pm.Groups[1].Length
                $l = $l.Substring(0, $m.Index) + '@' + $l.Substring($cut)
                $s = $s.Substring(0, $m.Index) + '@' + $s.Substring($cut)
                continue
            }
            if ($ref.Contains($soh)) { $ref = "the data folder's path" }
            $bad = $ref -replace '^[^$%a-zA-Z0-9.]', ''
            break
        }
        if ($null -ne $bad) { break }
        $stripped += $l
    }
    if ($null -ne $bad) {
        $hit = $bad
        Deny 'data-folder' "this call names the plugin's data folder, where secrets.env (the keys) is kept, other than as the full path of a program the plugin installed there" 'Use the tm command the playbook gives (tm tool ffmpeg, for example). Only the programs in the plugin''s bootstrap/guard-programs.txt (pixi, the environments'' python, ffmpeg, ffprobe, node, npm and npx) can be named, by their full path with nothing after it, for example "$TM_PLUGIN_DATA/envs/<folder>/envs/base/bin/ffmpeg".'
    } elseif ($any) {
        $joined = $stripped -join "`n"
        $re = '@[^ ;|&)]*[/{,]\.\.([/ ;|&),}]|$)|(cd|pushd|chdir|set-location|push-location|sl) +@|dirname|split-path|\.parent|-parent|pardir|realpath|readlink|\$\{[a-z_][a-z0-9_]*%'
        if (MatchCi $joined '[a-z_][a-z0-9_:]* *= *@|(^|[^a-z0-9_-])(ln|mklink|new-item)( |$)|symboliclink|junction') {
            $re += '|(^|[/ {,])\.\.([/ ;|&),}]|$)|(^|[^a-z0-9_-])(cd|pushd|chdir|set-location|push-location|sl)( |$)'
        }
        $hit = MatchCi $joined $re
        if ($hit) { Deny 'data-climb' "this call names a program in the plugin's data folder and climbs out of it, or moves into the folder" 'Run the program by its full path, without cd, .. or a parent-folder lookup.' }
    }
    if (-not $rule) {
        $hit = if ($parents.Count) { $parents[0] } else { '' }
        if (-not $hit -and $tool -eq 'Grep' -and $above -and -not (Field 'path')) { $hit = "the session's folder" }
        if ($hit) {
            if ($tool -match '^(Bash|PowerShell)$') {
                $rec = "$AT(rg|ag|ack|find|tar|zip|rsync|7z)( |$)|(grep|egrep|fgrep)( [^|;&]*)? -[a-z]*r|(grep|egrep|fgrep) [^|;&]*--recursive"
                $rec += '|(^|[^a-z0-9_-])cp( [^|;&]*)? -[a-z]*[ra]|-recurse|robocopy|xcopy|compress-archive|findstr [^|;&]*/s'
                if (-not (MatchCi $TP $rec)) { $hit = '' }
            } elseif ($tool -ne 'Grep') { $hit = '' }
            if ($hit) { Deny 'data-parent' "this call reads all of a folder that holds the plugin's data folder (/, home, ~/.claude or ~/.claude/plugins), where secrets.env (the keys) is kept" 'Search or copy a narrower folder, one outside ~/.claude/plugins/data (for the plugin''s own code, its folder: $TM_PLUGIN_ROOT). When the match is only text in the command (a / or ~ in a pattern), use the Grep tool with that folder as its path, or put the pattern in a file (grep -f).' }
        }
    }
}
# plugins-glob
if (-not $rule) {
    $hit = MatchCi $Q '\.claude/([^/ ]*[*?[][^/ ]*/|plugins/[^/ ]*[*?[])'
    if ($hit) { Deny 'plugins-glob' "this call uses a wildcard inside .claude, which can reach the plugin's data folder where the keys are kept" 'Name the folder exactly, without * or ?.' }
}
# key-store and key-search
function StoreAt($dir) {  # does folder $dir hold .secrets/ or a .env file?
    if (Test-Path -LiteralPath (Join-Path $dir '.secrets')) { return $true }
    if (Test-Path -LiteralPath (Join-Path $dir '.env')) { return $true }
    return [bool](Get-ChildItem -LiteralPath $dir -Filter '*.env' -ErrorAction SilentlyContinue | Where-Object { $_.Name -like '?*.env' -and $_.Name -notlike '.*' } | Select-Object -First 1)
}
# The folders a command searches for anything, as bootstrap/search-any.awk reads them (it says what
# that is and how each part is read): full paths, or ? for one the command doesn't say.
$SaSearch = 'grep egrep fgrep zgrep ggrep rgrep rg ag ack ack-grep findstr select-string sls' -split ' '
$SaLists = 'find fd fdfind forfiles for get-childitem gci dir ls' -split ' '
$SaCds = 'cd chdir pushd popd set-location push-location pop-location sl' -split ' '
$SaFeeds = 'xargs gxargs parallel find fd fdfind forfiles' -split ' '
$SaShells = 'sh bash zsh dash ksh mksh fish pwsh powershell cmd eval iex invoke-expression' -split ' '
$SaWraps = $SaFeeds + $SaShells + ('sudo doas exec command builtin nohup time env then do else elif if while until nice ionice stdbuf ! timeout gtimeout foreach for return busybox winpty measure-command try . &' -split ' ')
$SaLongV = 'max-count context after-context before-context include exclude exclude-dir exclude-from label binary-files devices directories glob iglob type type-not max-depth threads replace sort sortr encoding max-columns max-filesize pre pre-glob ignore-file path-separator engine colors' -split ' '
$SaLongF = 'recursive dereference-recursive ignore-case no-ignore-case smart-case case-sensitive line-number no-line-number no-filename with-filename no-messages files-with-matches files-without-match only-matching count quiet silent invert-match word-regexp line-regexp fixed-strings extended-regexp basic-regexp perl-regexp pcre2 text null null-data color colour heading no-heading hidden no-ignore no-ignore-vcs no-config unrestricted follow stats json multiline multiline-dotall trim vimgrep column byte-offset line-buffered initial-tab files' -split ' '
$SaComma = '<,>'  # no word holds it (and -eq skips a control character, so it is none)
function SaBase($t) { (($t.Replace('\', '/') -replace '^.*/', '').ToLowerInvariant()) -replace '\.(exe|cmd)$', '' }
function SaAnything($t) { [string]$t -match '^[.^$*+?()|= -]*$' }
function SaWord($v) {  # the word in hand is done ($v: its level)
    if ($v.Has) { if ($v.Skip) { $v.Skip = $false } else { $v.Words.Add($v.Val); $v.Quoted.Add($v.Q) } }
    $v.Val = ''; $v.Has = $false; $v.Q = $false
}
function SaOpen($kind) {
    $sa.Stack.Add(@{ Kind = $kind; Words = (New-Object Collections.Generic.List[string]); Quoted = (New-Object Collections.Generic.List[bool]); Piped = $false; Val = ''; Has = $false; Q = $false; Skip = $false; Count = 0 })
}
function SaDone($v, $piped) {  # the simple command in hand is done
    SaWord $v; $v.Skip = $false
    $n = $v.Words.Count
    if ($n) { SaSeg $v.Words.ToArray() $v.Piped; $v.Count++ }
    if ($piped) { $v.Piped = $true } elseif ($n) { $v.Piped = $false }
    $v.Words.Clear(); $v.Quoted.Clear()
}
function SaShut($mode) {  # the ) of the last level: what it gives the level around it
    $v = $sa.Stack[$sa.Stack.Count - 1]; $o = $sa.Stack[$sa.Stack.Count - 2]
    SaWord $v
    $every = $mode -eq 'ps' -and $v.Words.Count -gt 0 -and -not $v.Count
    for ($i = 0; $i -lt $v.Words.Count; $i++) { if ($v.Words[$i] -ne $SaComma -and -not $v.Quoted[$i]) { $every = $false } }
    if ($every -and ($o.Val -eq '' -or $o.Val -eq '@')) {
        $o.Val = ''; $o.Has = $false
        for ($i = 0; $i -lt $v.Words.Count; $i++) { $o.Words.Add($v.Words[$i]); $o.Quoted.Add($v.Quoted[$i]) }
    } else { SaDone $v $false; $o.Val += '$(x)'; $o.Has = $true }
    $sa.Stack.RemoveAt($sa.Stack.Count - 1)
}
function SaScan([string]$s, [string]$mode) {
    $sa.Mode = $mode; $sa.Stack = New-Object Collections.Generic.List[object]; SaOpen ''
    $L = $s.Length; $esc = if ($mode -eq 'ps') { '`' } else { '\' }
    for ($i = 0; $i -lt $L; $i++) {
        $v = $sa.Stack[$sa.Stack.Count - 1]
        $c = [string]$s[$i]; $x = if ($i + 1 -lt $L) { [string]$s[$i + 1] } else { '' }
        if ($c -eq ' ' -or $c -eq "`t") { SaWord $v; continue }
        if ($c -eq $esc) { $v.Val += $x; $v.Has = $true; $i++; continue }
        if ($c -eq '`') { SaDone $v $false; continue }
        $ansi = $mode -ne 'ps' -and $c -eq '$' -and $x -eq "'"
        if ($ansi) { $i++; $c = $x }
        if ($c -eq "'" -or $c -eq '"') {
            $t = New-Object Text.StringBuilder
            for ($j = $i + 1; $j -lt $L; $j++) {
                $x = [string]$s[$j]; $r = if ($j + 1 -lt $L) { [string]$s[$j + 1] } else { '' }
                if ($mode -eq 'ps' -and $x -eq $c -and $r -eq $c) { [void]$t.Append($c); $j++; continue }
                if ($(if ($mode -eq 'ps') { $c -eq '"' -and $x -eq '`' } else { $x -eq '\' -and ($ansi -or $c -eq '"') })) {
                    $j++
                    if ($mode -ne 'ps' -and $r -notmatch '["\\$`]') { [void]$t.Append($x) }
                    [void]$t.Append($r); continue
                }
                if ($x -eq $c) { break }
                [void]$t.Append($x)
            }
            $t = $t.ToString(); $i = $j; $v.Val += $t; $v.Has = $true; $v.Q = $true
            if ($c -eq '"' -and ($t -match '\$\(' -or ($mode -ne 'ps' -and $t -match '`'))) { $sa.Later.Add(@($t, $mode)) }
            continue
        }
        if ($mode -eq 'ps' -and $c -eq '$' -and $x -eq '{') {
            $j = $s.IndexOf('}', $i); if ($j -lt 0) { $j = $L - 1 }
            $v.Val += $s.Substring($i, $j - $i + 1); $v.Has = $true; $i = $j; continue
        }
        if ($c -eq '&' -and $x -eq '>') { $i++; $c = '>'; $x = if ($i + 1 -lt $L) { [string]$s[$i + 1] } else { '' } }
        if ($c -eq '<' -or $c -eq '>') {
            if ($v.Val -match $(if ($mode -eq 'ps') { '^[0-9*]$' } else { '^[0-9]+$' })) { $v.Val = ''; $v.Has = $false }
            SaWord $v
            if ($x -eq '(') { continue }
            while ($i + 1 -lt $L -and [string]$s[$i + 1] -match '[<>&|-]') { $i++ }
            $v.Skip = $true; continue
        }
        if ($c -eq '|') {
            if ($x -eq '|') { $i++; SaDone $v $false } else { if ($x -eq '&') { $i++ }; SaDone $v $true }
            continue
        }
        if ($c -eq ';' -or $c -eq '&') { SaDone $v $false; continue }
        if ($c -eq '(') { SaOpen '('; continue }
        if ($c -eq ')') { if ($v.Kind -eq '(') { SaShut $mode } else { SaDone $v $false }; continue }
        if ($mode -eq 'ps') {
            if ($c -eq '{') { SaWord $v; SaOpen '{'; continue }
            if ($c -eq '}') { SaDone $v $false; if ($v.Kind -eq '{') { $sa.Stack.RemoveAt($sa.Stack.Count - 1) }; continue }
            if ($c -eq ',') { SaWord $v; $v.Words.Add($SaComma); $v.Quoted.Add($false); continue }
            if ($c -eq '=' -and ($v.Words.Count -eq 0 -or ($v.Words.Count -eq 1 -and $v.Words[0].StartsWith('$')))) { $v.Words.Clear(); $v.Quoted.Clear(); $v.Val = ''; $v.Has = $false; continue }
        } elseif (($c -eq '{' -or $c -eq '}') -and -not $v.Has -and ($x -eq ' ' -or $x -eq ';' -or $x -eq '')) { SaDone $v $v.Piped; continue }
        $v.Val += $c; $v.Has = $true
    }
    while ($sa.Stack.Count) { SaDone $sa.Stack[$sa.Stack.Count - 1] $false; $sa.Stack.RemoveAt($sa.Stack.Count - 1) }
}
function SaSeg([string[]]$w, $piped) {  # one simple command
    $n = $w.Count; $k = 0
    while ($k -lt $n -and ($w[$k] -match '^[A-Za-z_][A-Za-z0-9_]*=' -or $w[$k] -eq $SaComma)) { $k++ }
    if ($k -ge $n) { return }
    $nm = SaBase $w[$k]
    if ($SaCds -contains $nm) {
        $i = $k + 1; while ($i -lt $n -and $w[$i] -match '^-[A-Za-z]') { $i++ }
        $to = if ($i -lt $n -and $nm -ne 'popd' -and $nm -ne 'pop-location') { $w[$i] } elseif ($nm -eq 'cd' -and $i -ge $n) { '~' } else { '?' }
        $sa.Bases.Add($to); return
    }
    $at = -1; $fed = $false; $code = ''
    if ($SaSearch -contains $nm) { $at = $k } elseif ($SaLists -contains $nm) { SaLister $nm $w $k }
    if ($at -lt 0 -and $SaWraps -contains $nm) {
        for ($i = $k; $i -lt $n; $i++) {
            $m = SaBase $w[$i]
            if ($SaSearch -contains $m) { $at = $i; break }
            if ($SaFeeds -contains $m) { $fed = $true }
            if ($SaShells -contains $m) { $code = $m }
            if ($i -gt $k -and $SaLists -contains $m) { SaLister $m $w $i }
        }
        if ($code) {
            $cm = if ('pwsh', 'powershell', 'iex', 'invoke-expression' -contains $code) { 'ps' } else { 'bash' }
            for ($i = $k + 1; $i -lt $n; $i++) { if ($w[$i] -match ' ') { $sa.Later.Add(@($w[$i], $cm)) } }
        }
    }
    if ($at -ge 0) { SaFind (SaBase $w[$at]) $w $at $fed $piped }
}
function SaLister($nm, [string[]]$w, $at) {  # a command that lists files through folders
    $n = $w.Count
    if ($nm -eq 'find') {
        $np = 0
        for ($i = $at + 1; $i -lt $n; $i++) {
            if (-not $np -and $w[$i] -cmatch '^-[HLPEXdsx]+$') { continue }
            if ($w[$i] -match '^[-(!]' -or $w[$i] -eq '$(x)') { break }
            $sa.Listed.Add($w[$i]); $np++
        }
        if (-not $np) { $sa.Listed.Add('.') }
        return
    }
    if ($nm -eq 'for' -and -not ($at + 1 -lt $n -and $w[$at + 1] -eq '/r')) { return }
    if ('for', 'fd', 'fdfind', 'forfiles' -contains $nm) { $sa.Listed.Add('.'); return }
    $paths = New-Object Collections.Generic.List[string]; $rec = $false
    for ($i = $at + 1; $i -lt $n; $i++) {
        $t = $w[$i].ToLowerInvariant()
        if ($w[$i] -eq $SaComma) { continue }
        if ($t -match '^/[a-z](:.*)?$') { if ($t.StartsWith('/s')) { $rec = $true }; continue }
        if ($t -notmatch '^-.') { $paths.Add($w[$i]); continue }
        if ($sa.Mode -ne 'ps') {
            if ($w[$i] -cmatch '^-[A-Za-z0-9]*R' -or $t -eq '--recursive') { $rec = $true }
            if ($w[$i] -cmatch '^-[A-Za-z0-9]*[IwT]$') { $i++ }
            if ($t -notmatch '^-(r|rec[a-z]*|s)$') { continue }
        }
        $val = ''; $j = $t.IndexOf(':')
        if ($j -ge 0) { $val = $w[$i].Substring($j + 1); $t = $t.Substring(0, $j) }
        if ($t -match '^-(r[a-z]*|s|dep[a-z]*)$' -and $t -notmatch '^-read') { $rec = $true }
        if ($t -match '^-(p[a-z]*|lit[a-z]*|lp)$') { if ($val -ne '') { $paths.Add($val) }; continue }
        if ($t -match '^-(r[a-z]*|s[a-z]*|fo[a-z]*|file|di[a-z]*|h[a-z]*|n[a-z]*|u[a-z]*|ad|af|ah|ar|as)$') { continue }
        if ($val -eq '') { $i++ }
        while ($i + 1 -lt $n -and $w[$i + 1] -eq $SaComma) { $i += 2 }
    }
    if (-not $rec) { return }
    if (-not $paths.Count) { $paths.Add('.') }
    foreach ($t in $paths) { $sa.Listed.Add($t) }
}
function SaFind($nm, [string[]]$w, $at, $fed, $piped) {  # a search: does it look for anything, and where?
    $n = $w.Count
    $kind = if ($nm -eq 'rg') { 'r' } elseif ('ag', 'ack', 'ack-grep' -contains $nm) { 'a' } elseif ($nm -eq 'findstr') { 'f' } elseif ('select-string', 'sls' -contains $nm) { 's' } else { 'g' }
    $rec = $kind -eq 'r' -or $kind -eq 'a' -or $nm -eq 'rgrep'
    $opts = $true; $hit = $false; $has = $false; $unk = 0; $files = $false
    $pos = New-Object Collections.Generic.List[string]; $given = New-Object Collections.Generic.List[string]
    for ($i = $at + 1; $i -lt $n; $i++) {
        $t = $w[$i]
        if ($t -eq $SaComma) { continue }
        if ($kind -eq 'f') {
            if ($t -match '^(/+|-)[a-z]+(:.*)?$') {
                $o = ($t.ToLowerInvariant() -replace ':.*', '') -replace '^[/-]+', ''
                if ($o -eq 'c') { $has = $true; $t = $t.Substring($t.IndexOf(':') + 1); if (SaAnything $t) { $hit = $true }; continue }
                if ($o -eq 'g') { $has = $true }
                if ($o -match '^[a-z]*s[a-z]*$' -and $o -notmatch '^(offline|offl|off)$') { $rec = $true }
                if ($w[$i].Contains(':') -or $o -match '^[bexlrhsinvmop]+$|^offl') { continue }
            }
            $pos.Add($t); continue
        }
        if ($kind -eq 's') {
            if ($t -match '^-[A-Za-z]') {
                $val = ''; $o = $t.ToLowerInvariant(); $j = $o.IndexOf(':')
                if ($j -ge 0) { $val = $t.Substring($j + 1); $o = $o.Substring(0, $j) }
                if ($o -match '^-(cas[a-z]*|q[a-z]*|lis[a-z]*|not[a-z]*|al[a-z]*|raw|r|si[a-z]*|noe[a-z]*)$') { continue }
                $ispat = $o -match '^-p(a|at|att[a-z]*)?$'; $ispath = $o -match '^-(p|pa|pat|path|pspath|lit[a-z]*|lp)$'
                if ($j -ge 0) { if ($val -eq '' -and $o -notmatch '^-patt') { $i++; $val = if ($i -lt $n) { $w[$i] } else { '' } } }
                else { $i++; $val = if ($i -lt $n) { $w[$i] } else { '' } }
                if ($ispat) { $has = $true; if (SaAnything $val) { $hit = $true } }
                if ($ispath) { $given.Add($val) }
                while ($i + 1 -lt $n -and $w[$i + 1] -eq $SaComma) {
                    $i += 2; if ($i -ge $n) { break }
                    if ($ispat -and (SaAnything $w[$i])) { $hit = $true }
                    if ($ispath) { $given.Add($w[$i]) }
                }
                continue
            }
            if ($i -gt $at + 1 -and $w[$i - 1] -eq $SaComma -and $pos.Count -eq 1) { if (SaAnything $t) { $pos[0] = $t }; continue }
            $pos.Add($t); continue
        }
        if (-not $opts -or $t -notmatch '^-.') { if ($t -ne '-') { $pos.Add($t) }; continue }
        if ($t -eq '--') { $opts = $false; continue }
        if ($t.StartsWith('--')) {
            $val = ''; $j = $t.IndexOf('='); if ($j -ge 0) { $val = $t.Substring($j + 1); $t = $t.Substring(0, $j) }
            $next = if ($i + 1 -lt $n) { $w[$i + 1] } else { '' }
            if ($t -cmatch '^--(dereference-)?recursive$' -or ($t -ceq '--directories' -and ($val -eq 'recurse' -or ($j -lt 0 -and $next -eq 'recurse')))) { $rec = $true }
            if ($t -cmatch '^--rege?xp?$' -or $t -ceq '--file') {
                $has = $true
                if ($j -lt 0) { $i++; $val = $next }
                if ($t -cne '--file' -and (SaAnything $val)) { $hit = $true }
                continue
            }
            if ($t -ceq '--files') { $files = $true }
            if ($j -ge 0) { continue }
            if ($SaLongV -ccontains $t.Substring(2)) { $i++ } elseif ($SaLongF -cnotcontains $t.Substring(2)) { $unk++ }
            continue
        }
        $vals = if ($kind -eq 'g') { 'efmABCdD' } elseif ($kind -eq 'r') { 'efgtTmABCjMrEd' } else { 'ABCgGmpW' }
        for ($j = 1; $j -lt $t.Length; $j++) {
            $o = [string]$t[$j]
            if ($kind -eq 'g' -and $o -eq 'r') { $rec = $true }
            if (-not $vals.Contains($o)) { continue }
            $val = $t.Substring($j + 1)
            if ($val -eq '') { $i++; $val = if ($i -lt $n) { $w[$i] } else { '' } }
            if ($kind -ne 'a' -and ($o -ceq 'e' -or $o -ceq 'f')) { $has = $true; if ($o -ceq 'e' -and (SaAnything $val)) { $hit = $true } }
            if ($kind -eq 'g' -and $o -ceq 'd' -and $val -eq 'recurse') { $rec = $true }
            break
        }
    }
    if ($files) { foreach ($t in $pos) { $sa.Listed.Add($t) }; if (-not $pos.Count) { $sa.Listed.Add('.') }; return }
    $from = 0
    if (-not $has) {
        for ($j = 0; $j -lt $pos.Count -and $j -le $unk; $j++) {
            if ($kind -eq 'f' -and $pos[$j] -ne '') { foreach ($part in ($pos[$j] -split ' +')) { if ($part -ne '' -and (SaAnything $part)) { $hit = $true } } }
            elseif (SaAnything $pos[$j]) { $hit = $true }
        }
        $from = 1
    }
    if (-not $hit) { return }
    $paths = New-Object Collections.Generic.List[string]
    for ($i = $from; $i -lt $pos.Count; $i++) { $paths.Add($pos[$i]) }
    foreach ($t in $given) { $paths.Add($t) }
    if ($unk -and $pos.Count -le $from + $unk) { $paths.Add('.') }
    if ($kind -eq 's') { $rec = $false }
    if ($rec -and -not $paths.Count -and ($kind -eq 'f' -or ($kind -ne 'g' -and $piped)) -and -not $fed) { return }
    if ($rec -and ($paths.Count -or -not $fed)) {
        if (-not $paths.Count) { $paths.Add('.') }
        foreach ($t in $paths) { $sa.Direct.Add($t) }
        return
    }
    if ($kind -eq 's' -and -not $paths.Count) { $fed = $true }
    foreach ($t in $paths) { if ($t -match '[$%{]') { $fed = $true } }
    if ($fed) { $sa.Fed = $true }
}
function SaFull([string]$t, [string]$b) {  # $t as a full path, from the folder $b; ? when it can't be told
    $t = $t.Replace('\', '/'); $drive = $sa.Cwd -match '^[A-Za-z]:'
    $m = [regex]::Match($t, '^(~|\$home|\$\{home\}|%userprofile%|\$env:userprofile|\$env:home)(?=/|$)', 'IgnoreCase')
    if ($m.Success) { $t = $sa.Home + $t.Substring($m.Length) }
    else {
        $m = [regex]::Match($t, '^(\$pwd|\$\{pwd\}|%cd%)(?=/|$)', 'IgnoreCase')
        if ($m.Success) { $t = '.' + $t.Substring($m.Length) }
    }
    if ($t -match '[$%{]|::' -or $t.StartsWith('~')) { return '?' }
    if ($drive -and $t -match '^/[A-Za-z](/|$)') { $t = $t.Substring(1, 1) + ':' + $t.Substring(2) }
    if ($t -match '^[A-Za-z]:($|[^/])') { if ($t -notmatch '^[A-Za-z]:$') { return '?' } }
    elseif ($t.StartsWith('/') -and $drive -and -not $t.StartsWith('//')) { $t = $sa.Cwd.Substring(0, 2) + $t }
    elseif (-not $t.StartsWith('/') -and $t -notmatch '^[A-Za-z]:/') { if ($b -eq '?') { return '?' }; $t = "$b/$t" }
    $o = New-Object Collections.Generic.List[string]
    foreach ($part in ($t -split '/')) {
        if ($part -match '[*?\[]') { break }
        if ($part -eq '' -or $part -eq '.') { continue }
        if ($part -eq '..') { if ($o.Count) { $o.RemoveAt($o.Count - 1) }; continue }
        $o.Add($part)
    }
    $r = $o -join '/'
    if ($r -eq '') { return '/' }
    if ($o[0] -match '^[A-Za-z]:$') { $r } else { "/$r" }
}
function SearchAny([string]$s, [string]$mode, [string]$folder, [string]$homeAt) {
    $sa = @{ Cwd = $folder; Home = $homeAt; Mode = $mode; Fed = $false; Stack = $null
        Later = (New-Object Collections.Generic.List[object]); Bases = (New-Object Collections.Generic.List[string])
        Listed = (New-Object Collections.Generic.List[string]); Direct = (New-Object Collections.Generic.List[string]) }
    SaScan $s $mode
    for ($q = 0; $q -lt $sa.Later.Count -and $q -lt 50; $q++) { SaScan $sa.Later[$q][0] $sa.Later[$q][1] }
    $at = @(SaFull $folder $folder)
    foreach ($b in $sa.Bases) { $prev = $at[$at.Count - 1]; if ($prev -eq '?') { $prev = $at[0] }; $at += SaFull $b $prev }
    $every = $sa.Direct.ToArray(); if ($sa.Fed) { $every += $sa.Listed.ToArray() }
    $found = @(foreach ($t in $every) { foreach ($b in $at) { SaFull $t $b } })
    return @($found | Select-Object -Unique)
}
function HoldsStore($f) {  # does a search of folder $f (? for an unknown one) read a key store the session's folder or its parent holds, or one of its own?
    if ($f -eq '?') { return ($here -or $up) }
    $fl = $f.ToLowerInvariant() -replace '/$', ''
    if ($here -and ("$cl/").StartsWith("$fl/", [StringComparison]::Ordinal)) { return $true }
    if ($up -and (($cl -replace '/[^/]*$', '') + '/').StartsWith("$fl/", [StringComparison]::Ordinal)) { return $true }
    return (StoreAt $f)
}
if (-not $rule -and $tool -ne 'Glob') {
    $hit = MatchCi $Q '(^|[/ =(])\.secrets(/|[ ;|&)]|$)|api_keys\.env'
    if (-not $hit -and $workspace) {
        $hit = MatchCi $Q '(^|[/ =(])[^/ =(]*\.env([ ;|&)]|$)|(^|[/ =(])\.env\.[a-z0-9_-]+|api_keys'
    }
    # A dot-name glob only as a whole word the shell expands (guard-secrets.sh says why).
    $psre = ''
    if (-not $hit -and $workspace) {
        $hit = MatchCi $EW '(^|[ ;|&(<>{])([^ ;|&(<>{]*/)?\.[^/ .;|&()<>]*[*?]'
        if ($hit -and $tool -eq 'PowerShell') { $psre = " In PowerShell a quoted regex passes only after -Pattern, -match or -replace (Select-String -Pattern '.*' -Path notes.md)." }
    }
    if ($hit) { Deny 'key-store' "this call names a key store (.secrets/, api_keys.env or a workspace's .env file)" "Don't open, search or copy it: tm reads the keys itself. When it is only text in a note (a heredoc that names .secrets/ or .env), write that text to a file with the Write tool and use the file (a note appended from it).$psre" }
}
if (-not $rule -and ($workspace -or $tool -eq 'Grep')) {
    $hit = ''
    $words = 'replicate|elevenlabs|token|secret|api|key|r8_|sk_|(^| )(''''|"")( |$)'
    if ($tool -eq 'Grep') {
        $root = (Field 'path').Replace('\', '/')
        if (-not $root) { $root = $cwd } elseif ($root -notmatch '^(/|[A-Za-z]:/)') { $root = "$cwd/$root" }
        if ((Test-Path -LiteralPath (Join-Path $root '.secrets')) -or ($workspace -and (StoreAt $root))) {
            $pat = Field 'pattern'
            $hit = MatchCi $pat $words
            if (-not $hit -and (MatchCi "_$pat" '^_[.^$*+?()|= -]*$')) { $hit = 'a pattern that matches any text' }
        }
    } elseif ($tool -match '^(Bash|PowerShell)$') {
        if ($workspace -and $cwd -and ((StoreAt $cwd) -or (StoreAt "$cwd/.."))) {
            $rec = "$AT(rg|ag|ack|find)( |$)|$AT(grep|egrep|fgrep)( [^|;&]*)? -[a-z]*r|$AT(grep|egrep|fgrep) [^|;&]*--recursive"
            $rec += '|findstr [^|;&]*/s|(get-childitem|gci|dir|ls) [^|;&]*-r[^|;&]*\| *(select-string|sls)'
            $narrow = '(rg|ag|ack|find|grep|egrep|fgrep|findstr|select-string|sls|get-childitem|gci|dir|ls)( [^|;&>]*)? [a-z0-9_][^ |;&)>]*/'
            $rootish = '(^| )(\.|\./|\.\.|\.\./|\*|\.\*|\./\*|\*/)( |[;|&)]|$)'
            # A full path is narrow when it is a folder or file outside the session's folder, and
            # covers it when it is that folder or one above it (guard-secrets.sh says more).
            $home0 = if ($HOME) { $HOME } elseif ($env:USERPROFILE) { $env:USERPROFILE } else { '' }
            $home0 = $home0.Replace('\', '/')
            $drive = $cl -match '^[a-z]:/'
            function NormPath($t) {
                if ($drive -and $t -match '^/[a-z](/|$)') { $t = $t.Substring(1, 1) + ':' + $t.Substring(2) }
                if ($t -ne '/') { $t = $t -replace '/+$', '' }
                $t
            }
            $cwdn = NormPath $cl; $wide = $false; $nar = $false
            foreach ($line in ($HQ -split "`n")) {
                $o = $line -replace '[0-9&]*[<>]+ *[^ ;|&()<>]*', ' '
                foreach ($t in ($o -split '[ ;|&()=]+')) {
                    if (-not $t) { continue }
                    $m = [regex]::Match($t, '^(~|\$home|\$\{home\}|%userprofile%|\$env:userprofile|\$userprofile|\$env:home)', 'IgnoreCase')
                    if ($home0 -and $m.Success) { $x = $t.Substring($m.Length); if (-not $x -or $x.StartsWith('/')) { $t = $home0 + $x } }
                    $l = NormPath $t.ToLowerInvariant()
                    if ($l -notmatch '^(/|[a-z]:(/|$))') { continue }
                    if ($l -eq '/' -or $l -eq $cwdn -or ("$cwdn/").StartsWith("$l/", [StringComparison]::Ordinal)) { $wide = $true }
                    else { try { if ((Test-Path -LiteralPath $t) -or (Test-Path -LiteralPath (NormPath $t))) { $nar = $true } } catch { } }
                }
            }
            if ((MatchCi $HP $rec) -and ((-not (MatchCi $HQ $narrow) -and -not $nar) -or (MatchCi $HQ $rootish) -or $wide)) { $hit = MatchCi $HP $words }
        }
        # A pattern that matches anything is a key word too, as in a Grep (SearchAny: the folders the
        # command searches for anything, recursively).
        if (-not $hit -and $workspace -and $cwd -and (MatchCi $HW '(^|[^a-z0-9_-])([a-z]?r?grep|rg|ag|ack|findstr|select-string|sls)([^a-z0-9_]|$)')) {
            $here = StoreAt $cwd; $up = StoreAt "$cwd/.."
            $home1 = if ($HOME) { $HOME } elseif ($env:USERPROFILE) { $env:USERPROFILE } else { '' }
            $found = @()
            try { $found = @(SearchAny $HW $(if ($tool -eq 'PowerShell') { 'ps' } else { 'bash' }) $cwd $home1.Replace('\', '/')) } catch { $found = @() }
            foreach ($f in $found) { if (HoldsStore $f) { $hit = 'a pattern that matches any text'; break } }
        }
    }
    if ($hit) { Deny 'key-search' "this search covers a folder that holds the workspace's key store (.secrets/ or a .env file) and looks for a key word" "Search a narrower path such as runs/ (the Grep tool's path, or a path in the command), or one file." }
}
if (-not $rule) { exit 0 }

$hit = ($hit -replace '[\x00-\x1f]', '') -replace '^[ ;&|({`"''=]*', '' -replace '[ ;&|)}>"'']*$', ''
$said = ''
if ($hit -and $rule -ne 'token') { $said = " It matched: $hit." }
$reason = "Blocked by the TrendsMesh playbooks plugin's key guard (rule: $rule): $what.$said $how Keys are never shown, not even masked: tm doctor says whether each key is set, and the user changes them in /plugin, under Installed, trendsmesh-playbooks, Configure options."
@{ hookSpecificOutput = @{ hookEventName = 'PreToolUse'; permissionDecision = 'deny'; permissionDecisionReason = $reason } } | ConvertTo-Json -Compress -Depth 4
exit 0
