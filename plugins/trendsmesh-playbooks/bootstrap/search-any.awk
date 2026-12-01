# Reads one shell command (the reading H of command-words.awk) and prints the folders it searches
# for anything, for guard-secrets.sh's key-search rule (guard-secrets.ps1 does the same in
# PowerShell, function SearchAny). A search for anything is a recursive one (grep -r, rg, ag, ack,
# findstr /s, or a grep, findstr or Select-String fed by find, Get-ChildItem -Recurse, dir /s or
# ls -R) whose pattern matches every line: ., .*, ^, $, (.*), an empty one and the like, as the
# Grep tool's rule reads a pattern. One line for each folder:
#   <folder>   as a full path, or ? when the command doesn't say it (a variable, $(...), a brace list)
# What it can't place is taken to search the session's folder: a search that names no path, an
# option it doesn't know, and every cd counts beside the session's folder. POSIX awk; mode is bash
# (the default) or ps; CWD and HOMEO in the environment are the session's folder and the home, with
# / for \.
function low(t) { return tolower(t) }
function base(t) { gsub(/\\/, "/", t); sub(/.*\//, "", t); t = low(t); sub(/\.(exe|cmd)$/, "", t); return t }
function isin(names, t) { return index(names, " " t " ") > 0 }
function anything(t) { return t ~ /^[.^$*+?()|= -]*$/ }
function word(d) {   # the word in hand is done
  if (WH[d]) { if (SK[d]) SK[d] = 0; else { SN[d]++; SW[d, SN[d]] = WV[d]; SQ[d, SN[d]] = WQ[d] } }
  WV[d] = ""; WH[d] = 0; WQ[d] = 0
}
function add(d, t) { WV[d] = WV[d] t; WH[d] = 1 }
function open(d, kind) { d++; ST[d] = kind; SN[d] = 0; SP[d] = 0; WV[d] = ""; WH[d] = 0; WQ[d] = 0; SK[d] = 0; SC[d] = 0; return d }
function done(d, piped) {   # the simple command in hand is done
  word(d); SK[d] = 0
  if (SN[d]) { seg(d, SP[d]); SC[d]++ }
  if (piped) SP[d] = 1
  else if (SN[d]) SP[d] = 0   # an empty one (a line break after a pipe) keeps the pipe
  SN[d] = 0
}
function shut(d,   k, i, all) {   # the ) of level d: what it gives the level around it; returns that level
  word(d); k = d - 1
  all = mode == "ps" && SN[d] > 0 && !SC[d]
  for (i = 1; i <= SN[d]; i++) if (SW[d, i] != COMMA && !SQ[d, i]) all = 0
  if (all && (WV[k] == "" || WV[k] == "@")) {   # PowerShell's ('a', 'b') and @('a', 'b') are the strings
    WV[k] = ""; WH[k] = 0
    for (i = 1; i <= SN[d]; i++) { SN[k]++; SW[k, SN[k]] = SW[d, i]; SQ[k, SN[k]] = SQ[d, i] }
    return k
  }
  done(d, 0); add(k, "$(x)"); return k
}
function later(t, m) { NQ++; QT[NQ] = t; QM[NQ] = m }   # text a shell runs: read after this one
function scan(s, mode,   i, L, c, x, d, t, j, ansi, r) {
  d = open(0, ""); L = length(s)
  for (i = 1; i <= L; i++) {
    c = substr(s, i, 1); x = substr(s, i + 1, 1)
    if (c == " " || c == "\t") { word(d); continue }
    if (c == (mode == "ps" ? "`" : "\\")) { add(d, x); i++; continue }
    if (c == "`") { done(d, 0); continue }
    ansi = mode != "ps" && c == "$" && x == "'"
    if (ansi) { i++; c = x }
    if (c == "'" || c == "\"") {
      t = ""
      for (j = i + 1; j <= L; j++) {
        x = substr(s, j, 1)
        if (mode == "ps" && x == c && substr(s, j + 1, 1) == c) { t = t c; j++; continue }
        if (mode == "ps" ? (c == "\"" && x == "`") : (x == "\\" && (ansi || c == "\""))) {
          r = substr(s, j + 1, 1); j++
          t = t (mode == "ps" || r ~ /["\\$`]/ ? "" : x) r; continue
        }
        if (x == c) break
        t = t x
      }
      i = j; add(d, t); WQ[d] = 1
      if (c == "\"" && (t ~ /\$\(/ || (mode != "ps" && t ~ /`/))) later(t, mode)
      continue
    }
    if (mode == "ps" && c == "$" && x == "{") {
      j = index(substr(s, i), "}"); if (!j) j = L
      add(d, substr(s, i, j)); i += j - 1; continue
    }
    if (c == "&" && x == ">") { i++; c = ">"; x = substr(s, i + 1, 1) }
    if (c == "<" || c == ">") {   # a redirect: its target is no argument
      if (WV[d] ~ (mode == "ps" ? "^[0-9*]$" : "^[0-9]+$")) { WV[d] = ""; WH[d] = 0 }
      word(d)
      if (x == "(") continue
      while (substr(s, i + 1, 1) ~ /[<>&|-]/) i++
      SK[d] = 1; continue
    }
    if (c == "|") {
      if (x == "|") { i++; done(d, 0) }
      else { if (x == "&") i++; done(d, 1) }
      continue
    }
    if (c == ";" || c == "&") { done(d, 0); continue }
    if (c == "(") { d = open(d, "("); continue }
    if (c == ")") { if (ST[d] == "(") d = shut(d); else done(d, 0); continue }
    if (mode == "ps") {
      if (c == "{") { word(d); d = open(d, "{"); continue }
      if (c == "}") { done(d, 0); if (ST[d] == "{") d--; continue }
      if (c == ",") { word(d); SN[d]++; SW[d, SN[d]] = COMMA; continue }
      if (c == "=" && (SN[d] == 0 || (SN[d] == 1 && SW[d, 1] ~ /^\$/))) { SN[d] = 0; WV[d] = ""; WH[d] = 0; continue }
    }
    else if ((c == "{" || c == "}") && !WH[d] && (x == " " || x == ";" || x == "")) { done(d, SP[d]); continue }
    add(d, c)
  }
  while (d > 0) { done(d, 0); d-- }
}
function seg(d, piped,   n, k, p, nm, i, fed, code, m) {   # one simple command
  n = 0
  for (i = 1; i <= SN[d]; i++) w[++n] = SW[d, i]
  for (k = 1; k <= n && (w[k] ~ /^[A-Za-z_][A-Za-z0-9_]*=/ || w[k] == COMMA); k++) ;
  if (k > n) return
  nm = base(w[k])
  if (isin(CDS, nm)) {
    for (i = k + 1; i <= n && w[i] ~ /^-[A-Za-z]/; i++) ;
    NB++; BASE[NB] = i <= n && nm != "popd" && nm != "pop-location" ? w[i] : (nm == "cd" && i > n ? "~" : "?")
    return
  }
  p = 0
  if (isin(SEARCH, nm)) p = k
  else if (isin(LISTS, nm)) lister(nm, k, n)
  if (!p && isin(WRAPS, nm)) {
    for (i = k; i <= n; i++) {
      m = base(w[i])
      if (isin(SEARCH, m)) { p = i; break }
      if (isin(FEEDS, m)) fed = 1
      if (isin(SHELLS, m)) code = m
      if (i > k && isin(LISTS, m)) lister(m, i, n)
    }
    if (code != "")
      for (i = k + 1; i <= n; i++)
        if (w[i] ~ / /) later(w[i], isin(" pwsh powershell iex invoke-expression ", code) ? "ps" : "bash")
  }
  if (p) search(base(w[p]), p, n, fed, piped)
}
function listed(t) { NL++; LP[NL] = t }
function lister(nm, p, n,   i, t, v, rec, np) {   # a command that lists files through folders
  if (nm == "find") {
    for (i = p + 1; i <= n; i++) {
      if (!np && w[i] ~ /^-[HLPEXdsx]+$/) continue
      if (w[i] ~ /^[-(!]/ || w[i] == "$(x)") break
      listed(w[i]); np++
    }
    if (!np) listed(".")
    return
  }
  if (nm == "for" && low(w[p + 1]) != "/r") return
  if (nm == "for" || nm == "fd" || nm == "fdfind" || nm == "forfiles") { listed("."); return }
  NR2 = 0
  for (i = p + 1; i <= n; i++) {
    t = low(w[i])
    if (w[i] == COMMA) continue
    if (t ~ /^\/[a-z](:.*)?$/) { if (t ~ /^\/s/) rec = 1; continue }   # cmd's dir /s
    if (t !~ /^-./) { RP[++NR2] = w[i]; continue }
    if (mode != "ps") {   # ls and dir -R (a value of -I or -w is no folder)
      if (w[i] ~ /^-[A-Za-z0-9]*R/ || t == "--recursive") rec = 1
      if (w[i] ~ /^-[A-Za-z0-9]*[IwT]$/) i++
      if (t !~ /^-(r|rec[a-z]*|s)$/) continue
    }
    v = ""
    if (match(t, /:/)) { v = substr(w[i], RSTART + 1); t = substr(t, 1, RSTART - 1) }
    if (t ~ /^-(r[a-z]*|s|dep[a-z]*)$/ && t !~ /^-read/) rec = 1
    if (t ~ /^-(p[a-z]*|lit[a-z]*|lp)$/) {   # its value is a folder, as a positional one is
      if (v != "") RP[++NR2] = v
      continue
    }
    if (t ~ /^-(r[a-z]*|s[a-z]*|fo[a-z]*|file|di[a-z]*|h[a-z]*|n[a-z]*|u[a-z]*|ad|af|ah|ar|as)$/) continue
    if (v == "") i++   # the option's value, or an option it doesn't know
    while (i < n && w[i + 1] == COMMA) i += 2
  }
  if (!rec) return
  if (!NR2) RP[++NR2] = "."
  for (i = 1; i <= NR2; i++) listed(RP[i])
}
function search(nm, p, n, fed, piped,   i, j, t, v, kind, rec, has, opts, np, unk, pat, hit, vals, from, pos, inpipe) {
  kind = nm == "rg" ? "r" : isin(" ag ack ack-grep ", nm) ? "a" : nm == "findstr" ? "f" : isin(" select-string sls ", nm) ? "s" : "g"
  rec = kind == "r" || kind == "a" || nm == "rgrep"
  opts = 1; hit = 0; np = 0
  # PO: the positional arguments; hit: a pattern an option gives matches anything; has: an option gives a pattern
  for (i = p + 1; i <= n; i++) {
    t = w[i]
    if (t == COMMA) continue
    if (kind == "f") {
      if (low(t) ~ /^(\/+|-)[a-z]+(:.*)?$/ && low(t) !~ /^\/[a-z][a-z]+\//) {
        v = low(t); sub(/:.*/, "", v); sub(/^[\/-]+/, "", v)
        if (v == "c") { has = 1; t = substr(t, index(t, ":") + 1); if (anything(t)) hit = 1; continue }
        if (v == "g") has = 1
        if (v ~ /^[a-z]*s[a-z]*$/ && v !~ /^(offline|offl|off)$/) rec = 1
        if (w[i] ~ /:/ || v ~ /^[bexlrhsinvmop]+$|^offl/) continue
      }
      PO[++np] = t; continue
    }
    if (kind == "s") {
      if (t ~ /^-[A-Za-z]/) {
        v = ""; pos = low(t)
        if (match(pos, /:/)) { v = substr(t, RSTART + 1); pos = substr(pos, 1, RSTART - 1) }
        if (pos ~ /^-(cas[a-z]*|q[a-z]*|lis[a-z]*|not[a-z]*|al[a-z]*|raw|r|si[a-z]*|noe[a-z]*)$/) continue
        if (match(w[i], /:/)) { if (v == "" && pos !~ /^-patt/) { i++; v = w[i] } }
        else { i++; v = w[i] }
        if (pos ~ /^-p(a|at|att[a-z]*)?$/ && pos !~ /^-path/) { has = 1; if (anything(v)) hit = 1 }
        if (pos ~ /^-(p|pa|pat|path|pspath|lit[a-z]*|lp)$/) { from++; PO2[from] = v }
        while (i < n && w[i + 1] == COMMA) {
          i += 2; if (i > n) break
          if (pos ~ /^-p(a|at|att[a-z]*)?$/) { if (anything(w[i])) hit = 1 }
          if (pos ~ /^-(p|pa|pat|path|pspath|lit[a-z]*|lp)$/) { from++; PO2[from] = w[i] }
        }
        continue
      }
      if (i > p + 1 && w[i - 1] == COMMA && np == 1) { if (anything(t)) PO[1] = t; continue }   # a list of patterns
      PO[++np] = t; continue
    }
    if (!opts || t !~ /^-./) { if (t != "-") PO[++np] = t; continue }
    if (t == "--") { opts = 0; continue }
    if (t ~ /^--/) {
      v = ""; j = index(t, "="); if (j) { v = substr(t, j + 1); t = substr(t, 1, j - 1) }
      if (t ~ /^--(dereference-)?recursive$/ || (t == "--directories" && (v == "recurse" || (!j && w[i + 1] == "recurse")))) rec = 1
      if (t ~ /^--rege?xp?$/ || t == "--file") {
        has = 1
        if (!j) { i++; v = w[i] }
        if (t != "--file" && anything(v)) hit = 1
        continue
      }
      if (t == "--files") inpipe = 1
      if (j) continue
      if (isin(LONGV, substr(t, 3))) i++
      else if (!isin(LONGF, substr(t, 3))) unk++   # it may take the next word as its value
      continue
    }
    vals = kind == "g" ? "efmABCdD" : kind == "r" ? "efgtTmABCjMrEd" : "ABCgGmpW"
    for (j = 2; j <= length(t); j++) {
      pos = substr(t, j, 1)
      if (kind == "g" && (pos == "r" || pos == "R")) rec = 1
      if (!index(vals, pos)) continue
      v = substr(t, j + 1)
      if (v == "") { i++; v = w[i] }
      if (kind != "a" && (pos == "e" || pos == "f")) { has = 1; if (pos == "e" && anything(v)) hit = 1 }
      if (kind == "g" && pos == "d" && v == "recurse") rec = 1
      break
    }
  }
  if (inpipe) { for (i = 1; i <= np; i++) listed(PO[i]); if (!np) listed("."); return }   # rg --files lists them
  # The first positional argument is the pattern when no option gives one (with an option it doesn't
  # know before it, so may be the next one).
  j = 0
  if (!has) {
    for (j = 1; j <= np && j <= 1 + unk; j++) {
      if (kind == "f" && PO[j] != "") { t = split(PO[j], part, / +/); for (i = 1; i <= t; i++) if (part[i] != "" && anything(part[i])) hit = 1 }
      else if (anything(PO[j])) hit = 1
    }
    j = 1
  }
  if (!hit) return
  NR2 = 0
  for (i = j + 1; i <= np; i++) RP[++NR2] = PO[i]
  for (i = 1; i <= from; i++) RP[++NR2] = PO2[i]
  if (unk && np <= j + unk) RP[++NR2] = "."
  if (kind == "s") rec = 0
  if (rec && !NR2 && (kind == "f" || kind != "g" && piped) && !fed) return   # it reads what is piped in
  if (rec && (NR2 || !fed)) {
    if (!NR2) RP[++NR2] = "."
    for (i = 1; i <= NR2; i++) DP[++ND] = RP[i]
    return
  }
  # Not recursive by itself: it reads what a lister gives it, through xargs, find -exec, a pipe
  # (Select-String) or a variable.
  if (kind == "s" && !NR2) fed = 1
  for (i = 1; i <= NR2; i++) if (RP[i] ~ /[$%{]/) fed = 1
  if (fed) FED = 1
}
function full(t, b,   o, n, k, pc, r, l) {   # t as a full path, from the folder b; "?" when it can't be told
  gsub(/\\/, "/", t)
  if (match(low(t), /^(~|\$home|\$\{home\}|%userprofile%|\$env:userprofile|\$env:home)(\/|$)/)) t = HOMEO substr(t, RLENGTH + (substr(t, RLENGTH, 1) == "/" ? 0 : 1))
  else if (match(low(t), /^(\$pwd|\$\{pwd\}|%cd%)(\/|$)/)) t = "." substr(t, RLENGTH + (substr(t, RLENGTH, 1) == "/" ? 0 : 1))
  if (t ~ /[$%{]|::/ || t ~ /^~/) return "?"
  if (DRIVE && t ~ /^\/[A-Za-z](\/|$)/) t = substr(t, 2, 1) ":" substr(t, 3)
  if (t ~ /^[A-Za-z]:($|[^\/])/) { if (t !~ /^[A-Za-z]:$/) return "?" }
  else if (t ~ /^\// && DRIVE && t !~ /^\/\//) t = substr(CWD, 1, 2) t
  else if (t !~ /^\// && t !~ /^[A-Za-z]:\//) { if (b == "?") return "?"; t = b "/" t }
  n = split(t, pc, "/"); r = ""; l = 0
  for (k = 1; k <= n; k++) {
    if (pc[k] ~ /[*?[]/) break   # a wildcard: the folder it is in
    if (pc[k] == "" || pc[k] == ".") continue
    if (pc[k] == "..") { if (l > 0) l--; continue }
    o[++l] = pc[k]
  }
  for (k = 1; k <= l; k++) r = r (r == "" && o[k] ~ /^[A-Za-z]:$/ ? "" : "/") o[k]
  return r == "" ? "/" : r
}
function show(t,   i, f) {
  for (i = 0; i <= NB; i++) { f = full(t, BF[i]); if (!(f in SEEN)) { SEEN[f] = 1; print f } }
}
BEGIN {
  COMMA = sprintf("%c", 5)
  CWD = ENVIRON["CWD"]; HOMEO = ENVIRON["HOMEO"]; DRIVE = CWD ~ /^[A-Za-z]:/
  SEARCH = " grep egrep fgrep zgrep ggrep rgrep rg ag ack ack-grep findstr select-string sls "
  LISTS = " find fd fdfind forfiles for get-childitem gci dir ls "
  CDS = " cd chdir pushd popd set-location push-location pop-location sl "
  FEEDS = " xargs gxargs parallel find fd fdfind forfiles "
  SHELLS = " sh bash zsh dash ksh mksh fish pwsh powershell cmd eval iex invoke-expression "
  WRAPS = FEEDS SHELLS " sudo doas exec command builtin nohup time env then do else elif if while until nice ionice stdbuf ! timeout gtimeout foreach for return busybox winpty measure-command try . & "
  LONGV = " max-count context after-context before-context include exclude exclude-dir exclude-from label binary-files devices directories glob iglob type type-not max-depth threads replace sort sortr encoding max-columns max-filesize pre pre-glob ignore-file path-separator engine colors "
  LONGF = " recursive dereference-recursive ignore-case no-ignore-case smart-case case-sensitive line-number no-line-number no-filename with-filename no-messages files-with-matches files-without-match only-matching count quiet silent invert-match word-regexp line-regexp fixed-strings extended-regexp basic-regexp perl-regexp pcre2 text null null-data color colour heading no-heading hidden no-ignore no-ignore-vcs no-config unrestricted follow stats json multiline multiline-dotall trim vimgrep column byte-offset line-buffered initial-tab files "
}
{
  scan($0, mode)
  for (qi = 1; qi <= NQ && qi <= 50; qi++) { mode = QM[qi]; scan(QT[qi], mode) }
}
END {
  BF[0] = full(CWD, CWD)
  for (i = 1; i <= NB; i++) BF[i] = full(BASE[i], BF[i - 1] == "?" ? BF[0] : BF[i - 1])
  for (i = 1; i <= ND; i++) show(DP[i])
  if (FED) for (i = 1; i <= NL; i++) show(LP[i])
}
