#!/bin/sh
# PreToolUse hook (macOS, Linux, and Windows with Git Bash; guard-secrets.ps1 is the same check
# for Windows without Git Bash, rule for rule). Denies a tool call that would reach the API keys
# (Replicate, ElevenLabs): the files and folders they are kept in, the variables that hold them,
# or a dump of the whole environment. It checks what a call reads, not loose words in its text:
# a search phrase with "secret", a redirect, a pipe to head, a heredoc and the plugin's own tm
# commands all pass. It fails open: anything it cannot read is allowed, and it prints nothing
# when it allows a call. A denial names its rule and the part of the call that matched. It is a
# check of what a call asks for, so a deliberately disguised command (a path built from pieces)
# can still get past it; it catches the ordinary ways of reaching a key.
#
# Fields checked (tool_input): Read file_path; Grep path and glob (and its pattern for the key
# rules below); Glob path, pattern; Bash and PowerShell command (never description); Edit,
# MultiEdit, Write, NotebookEdit file_path / notebook_path; every field for the token shape.
# Commands are checked as written, without quotes and backslashes too (secr""ets.env), and a
# line break in a command counts as a ; (one command per line).
#
# Rules, in the order they are tried:
#   token          a Replicate token, r8_ and 30 or more letters and digits (never repeated);
#   data-cwd       the session's folder is inside the plugin data folder (only a cd passes);
#   secrets-file   secrets.env, the file the keys are kept in (also as secrets.e*,
#                  secrets*.env, or the Windows short name SECRET~1.ENV);
#   key-variable   REPLICATE_API_TOKEN or ELEVENLABS_API_KEY (also inside CLAUDE_PLUGIN_OPTION_...,
#                  and case-blind after $, env: or %), except in a Grep outside a workspace, so the
#                  plugin's own code can be searched;
#   env-dump       a dump of the whole environment: env, printenv, set, export -p, declare -x,
#                  compgen -v, ${!X*}, ps e, /proc/*/environ, os.environ or process.env in an
#                  interpreter, cmd's set PREFIX, Get-ChildItem Env:, GetEnvironmentVariables;
#   data-folder    the plugin data folder ($CLAUDE_PLUGIN_DATA expanded, CLAUDE_PLUGIN_DATA,
#                  TM_PLUGIN_DATA, plugins/data itself, plugins/data/<trendsmesh..., a glob or a
#                  short name such as TRENDS~1>,
#                  data/trendsmesh-playbooks...) other than as the full path of one of the
#                  programs the plugin installs there (ffmpeg, pixi...), which guard-programs.txt
#                  lists: the one list this guard, guard-secrets.ps1 and their tests read;
#   data-climb     a way out of one of those programs or into the data folder: .. or {..,} in
#                  the same path, cd/pushd/Set-Location to it, dirname, Split-Path, .parent,
#                  realpath...; when the path is put in a variable or a link (D=..., ln -s), any
#                  .. or cd;
#   data-parent    a recursive read (grep -r, rg, find, tar, cp -r, -Recurse, the Grep tool) of a
#                  folder above the data folder: /, home, ~/.claude, ~/.claude/plugins (. only where it
#                  is one: find . \( ... \) elsewhere passes);
#   plugins-glob   a wildcard folder inside .claude/ or a wildcard in .claude/plugins/, which can
#                  reach the data folder;
#   key-store      .secrets/ or api_keys.env, from any folder (a workspace's own key store);
# and in a TrendsMesh workspace (the session's folder holds runs/0N-... or .secrets/, or is
# inside runs/):
#   key-store      also a .env file or api_keys* (anywhere in the call, a heredoc note too), or a
#                  dot-name glob (.s*, .*, dir/.e*) as a whole word the shell expands: not inside a
#                  quoted string, a heredoc body or a PowerShell here-string, so a regex or a note
#                  passes (command-words.awk says which strings a shell still runs as code, and
#                  where a quoted one counts in PowerShell, which expands it as a path);
#   key-search     a recursive search, for replicate, elevenlabs, token, secret, api, key, r8_,
#                  sk_ or anything ('', ., .*, ^, $; search-any.awk reads it in a command), of a folder that holds .secrets/ or a .env file (the
#                  Grep path, or the session's folder or its parent for a command that names no
#                  narrower path such as runs/ or a full path to a folder outside it). A Grep
#                  whose folder holds .secrets/ counts from any session folder. A command's
#                  heredoc bodies and here-strings are no part of the search.

HERE=$(cd "$(dirname "$0")" && pwd)
# A \n in a JSON string (a line break in a command) becomes " ; " before the fields are read.
raw=$(cat)
fields=$(printf '%s\n' "$raw" | awk '{ gsub(/\\\\/, "\003"); gsub(/\\n/, " ; "); print }' | awk -f "$HERE/json-fields.awk" 2>/dev/null) || exit 0
[ -n "$fields" ] || exit 0

get() {  # the values of the fields whose path matches the regex $1, one per line
  printf '%s\n' "$fields" | RE=$1 awk -F '\t' '$1 ~ ENVIRON["RE"] { sub(/^[^\t]*\t/, ""); print }'
}
slashes() { tr '\\' '/'; }
lower() { tr '[:upper:]' '[:lower:]'; }
# The first match of the ERE $2 in $1 (line by line), case-blind (mi) or exact (mc).
mi() { printf '%s\n' "$1" | grep -oiE -- "$2" 2>/dev/null | head -n 1; }
mc() { printf '%s\n' "$1" | grep -oE -- "$2" 2>/dev/null | head -n 1; }

tool=$(get '^tool_name$')
cwd=$(get '^cwd$' | slashes)
gpaths=
case "$tool" in
  Read) targets=$(get '^tool_input\.file_path$') ;;
  Grep) targets=$(get '^tool_input\.(path|pattern|glob)$'); gpaths=$(get '^tool_input\.(path|glob)$') ;;
  Glob) targets=$(get '^tool_input\.(path|pattern)$') ;;
  Bash|PowerShell) targets=$(get '^tool_input\.command$') ;;
  Edit|MultiEdit|Write|NotebookEdit) targets=$(get '^tool_input\.(file_path|notebook_path)$') ;;
  *) exit 0 ;;
esac
[ "$tool" = Grep ] || gpaths=$targets
# Not a rule: before a `tm permissions` command (issue #163), the session's permission mode, which only a hook is
# told, and Claude Code's project folder go to the data folder for that command to read (tm/permissions.py), as one
# line: <epoch seconds> TAB <mode> TAB <folder>. Nothing is printed; a failure is ignored.
case "$tool" in Bash|PowerShell)
  if [ -n "${CLAUDE_PLUGIN_DATA:-}" ] && [ -d "$CLAUDE_PLUGIN_DATA" ] \
    && printf '%s\n' "$targets" | grep -qE '^[[:space:]]*tm[[:space:]]+permissions([[:space:]]|$)'; then
    pmode=$(get '^permission_mode$' | head -n 1 | tr -d '\t ')
    proj=${CLAUDE_PROJECT_DIR:-$(get '^cwd$' | head -n 1)}
    (printf '%s\t%s\t%s\n' "$(date +%s)" "$pmode" "$proj" > "$CLAUDE_PLUGIN_DATA/permission-mode") 2>/dev/null || :
  fi ;;
esac
all=$(get '^tool_input\.')
q="'"
# Three readings of the paths: as written (P), without quotes and backticks (Q: "$X"/a), and
# without backslashes too (N: secr\ets.env). P and Q have / for \.
P=$(printf '%s' "$gpaths" | slashes)
Q=$(printf '%s' "$P" | tr -d "\"$q\`")
N=$(printf '%s' "$gpaths" | tr -d "\\\\\"$q\`")
TN=$(printf '%s' "$targets" | tr -d "\\\\\"$q\`")
TP=$(printf '%s' "$targets" | slashes)
# Three more readings of a command (command-words.awk): E, the words the shell would expand (no
# quoted string, heredoc body or here-string), for the dot-name glob; and H, the command without
# heredoc bodies and here-strings, for the key-search rule; and R, Q without bash's escapes (\( \; and
# a line carried on), for the data-parent rule. Any other tool's fields are words as they are (E and
# R are Q). If the command can't be read so, they stay the whole command.
E=$Q H=$targets R=$Q
case "$tool" in Bash|PowerShell)
  mode=bash; [ "$tool" = PowerShell ] && mode=ps
  two=$(printf '%s\n' "$raw" | awk '{ gsub(/\\\\/, "\003"); gsub(/\\n/, "\004"); print }' \
    | awk -f "$HERE/json-fields.awk" 2>/dev/null \
    | awk -F '\t' '$1 == "tool_input.command" { sub(/^[^\t]*\t/, ""); print }' \
    | awk -v mode=$mode -f "$HERE/command-words.awk" 2>/dev/null)
  if [ -n "$two" ]; then
    E=$(printf '%s\n' "$two" | sed -n 's/^E	//p')
    H=$(printf '%s\n' "$two" | sed -n 's/^H	//p')
    [ $mode = ps ] || R=$(printf '%s\n' "$two" | sed -n 's/^R	//p')
  fi ;;
esac
HP=$(printf '%s' "$H" | slashes)
HQ=$(printf '%s' "$HP" | tr -d "\"$q\`")
data=$(printf '%s' "${CLAUDE_PLUGIN_DATA:-}" | slashes)
dl=$(printf '%s' "$data" | lower); cl=$(printf '%s' "$cwd" | lower)
above=  # is the session's folder above the data folder?
[ -n "$dl" ] && [ -n "$cl" ] && case "$dl" in "$cl"/*) above=1 ;; esac

workspace=
case "$cl" in */runs/0[0-9]-*|*/runs) workspace=1 ;; esac
if [ -n "$cwd" ]; then
  [ -d "$cwd/.secrets" ] && workspace=1
  for d in "$cwd"/runs/0[0-9]-*; do [ -d "$d" ] && workspace=1; done
fi

rule= what= how= hit=
deny() { rule=$1; what=$2; how=$3; }

# Command position: the start, after ; & | ( { or a backtick, after sh -c or cmd /c, or after a
# word that runs the next one (sudo, xargs, exec, command, nohup, time, env, then, do, else, if,
# while, until, nice, stdbuf, !, timeout N). "od" or "set" inside an argument is no command.
AT="(^|[;&|({\`]|(^| )-[A-Za-z]*c +[\"$q]?|(^| )/[cCkK] +|(^|[^A-Za-z0-9_-])(sudo|xargs|exec|command|nohup|time|env|then|do|else|elif|if|while|until|nice|stdbuf|!|timeout +[^ ]+) ) *"
END=" *([;|&)}>\"$q]|\$)"

# token
if [ -n "$(mc "$all" 'r8_[A-Za-z0-9]{30,}')" ]; then
  deny token "this call holds a Replicate key (a token that starts with r8_)" \
    "Never write, pass or print a key: tm reads the keys itself."
fi
# data-cwd
if [ -z "$rule" ] && [ -n "$dl" ] && [ -n "$cl" ]; then
  case "$cl/" in
    "$dl"/*)
      case "$tool" in
        Bash|PowerShell)
          if [ -z "$(mi "$targets" '^ *cd( +[^;&|]*)? *$')" ] || [ -n "$(mi "$Q" '(^|[/ ])\.\.([/ ]|$)')" ]; then
            deny data-cwd "this session's folder is inside the plugin's data folder, where secrets.env (the keys) is kept" \
              "First cd back to the project folder; a plain cd is allowed."
          fi ;;
        Grep|Glob)
          deny data-cwd "this session's folder is inside the plugin's data folder, where secrets.env (the keys) is kept" \
            "First cd back to the project folder; a plain cd is allowed." ;;
      esac ;;
  esac
fi
# secrets-file
if [ -z "$rule" ]; then
  hit=$(mi "$P
$N" 'secrets\.(env|e[*?[]|[*?[])|secrets(\*|\[|\?[^ ;|&)])|ecrets\.env|secret~[0-9]')
  [ -n "$hit" ] && deny secrets-file "this call names secrets.env, the file that holds the keys" \
    "Don't open, search or copy it: tm reads it itself."
fi
# key-variable
if [ -z "$rule" ] && { [ "$tool" != Grep ] || [ -n "$workspace" ]; }; then
  hit=$(mc "$TN" 'REPLICATE_API_TOKEN|ELEVENLABS_API_KEY')
  [ -n "$hit" ] || hit=$(mi "$TN" '(env:|%|\$\{?)[A-Za-z_]*(replicate_api_token|elevenlabs_api_key)')
  [ -n "$hit" ] && deny key-variable "this call names a key variable (Replicate or ElevenLabs)" \
    "Don't print or test it: tm reads the keys itself."
fi
# env-dump
if [ -z "$rule" ]; then
  case "$tool" in Bash|PowerShell)
    re="${AT}([^ ;|&(]*/)?(env|printenv)( +-[A-Za-z0-9-]*)*${END}|${AT}set${END}|${AT}(export|declare|typeset)( +-[pxg]+)*${END}"
    re="$re|${AT}compgen +-[ve]|${AT}ps +[a-z]*e[a-z]*( |\$)|/[ck] +set +[a-z0-9_]+${END}"
    re="$re|\\\$\\{![A-Za-z_][A-Za-z0-9_]*[*@]\\}|/proc/[^/ ]*/environ|GetEnvironmentVariables"
    re="$re|(python[0-9.]*|node|perl|ruby|deno|bun|php) [^|&]*(os\\.environ(\$|[^.[a-z_]|\\.(items|copy|keys|values))|process\\.env(\$|[^.[a-z_])|%env)"
    re="$re|(^|[^\$A-Za-z0-9_:])env:/?( *([|)]|\$)|\\*|[A-Za-z0-9_]*[*?[])"
    hit=$(mi "$TP
$TN" "$re")
    [ -n "$hit" ] && deny env-dump "this command prints the whole environment, which can hold the keys" \
      "Print only the variable you need, by name (for example echo \"\$TM_PLUGIN_ROOT\")." ;;
  esac
fi
# data-folder, data-climb and data-parent. Each mention of the data folder is looked at in turn:
# one followed by the rest of a program's path from guard-programs.txt is that program (and
# becomes @), any other is the folder itself. Each word that is a folder above the data folder
# is noted too; . and * only where they are one: not after a command's first step moved to a folder
# below the session's (cd proj && find .).
moved_below() {  # does the command H start with a cd to a folder below the session's, and move nowhere else?
  below=$(printf '%s\n' "$H" | CWD=$cwd DATAL=$dl HOMEO=$(printf '%s' "${HOME:-${USERPROFILE:-}}" | slashes) MODE=$mode awk '
    NR == 1 {
      l = tolower($0); cwd = ENVIRON["CWD"]; sub(/\/+$/, "", cwd); data = ENVIRON["DATAL"]
      # .. and what can be it (.*), a variable, text a shell runs: not told here
      if (l ~ /\.\.|(^|[ \/])\.[*?[]|[$`]|(^|[^a-z])(eval|source)([^a-z]|$)|--chdir|[[:space:]]-c[[:space:]]/) exit
      n = l; if (gsub(/(^|[^a-z0-9_.\/-])(cd|pushd|popd|chdir|set-location|push-location|pop-location|sl)([^a-z0-9_=.-]|$)/, "", n) != 1) exit
      if (!match(l, ENVIRON["MODE"] == "ps" ? "^ *(cd|chdir|sl|set-location|pushd|push-location) +" : "^ *cd +")) exit
      t = substr($0, RLENGTH + 1); q = substr(t, 1, 1)
      if (q == "\"" || q == "\047") { t = substr(t, 2); n = index(t, q); if (!n) exit; rest = substr(t, n + 1); t = substr(t, 1, n - 1) }
      else {
        if (!match(t, /^[^ ;&|()<>]+/)) exit
        rest = substr(t, RLENGTH + 1); t = substr(t, 1, RLENGTH)
        if (t ~ /["\047]/ || (ENVIRON["MODE"] != "ps" && t ~ /\\/)) exit
        if (t ~ /^~\//) t = ENVIRON["HOMEO"] substr(t, 2)
      }
      if (rest !~ /^ *(;|&&)/ || t == "" || t ~ /^[-~]|[*?[]/) exit
      gsub(/\\/, "/", t)
      if (cwd ~ /^[A-Za-z]:/ && t ~ /^\/[A-Za-z]\//) t = substr(t, 2, 1) ":" substr(t, 3)
      if (t !~ /^(\/|[A-Za-z]:)/) t = cwd "/" t
      while (sub(/\/\.?\//, "/", t)) ;
      sub(/\/\.?$/, "", t)
      if (index(t, cwd "/") != 1 || index(data "/", tolower(t) "/") == 1 || index(tolower(t) "/", data "/") == 1) exit
      print substr(t, length(cwd) + 2)
    }')
  [ -n "$below" ] || return 1
  at=$cwd
  while [ -n "$below" ]; do  # each folder on the way is a real one, no link
    at=$at/${below%%/*}
    [ -d "$at" ] && [ ! -L "$at" ] || return 1
    case "$below" in */*) below=${below#*/} ;; *) below= ;; esac
  done
}
if [ -z "$rule" ]; then
  moved=
  [ -z "$above" ] || case "$tool" in Bash|PowerShell) ! moved_below || moved=1 ;; esac
  refs=$(printf '%s\n\002\n%s\n' "$Q" "$R" | MOVED=$moved LIT=$dl CWDL=$cl LIST="$HERE/guard-programs.txt" awk '
    BEGIN {
      lit = ENVIRON["LIT"]; cwdl = ENVIRON["CWDL"]; soh = sprintf("%c", 1)
      re = "(\\$\\{?(env:)?|%)?(claude|tm)_plugin_data[}%]?|plugins/data/[^/ ;|&)]*(trendsmesh|[*?[~])[^/ ;|&)]*"
      re = re "|plugins/data/?([ ;|&)]|$)|(^|[^a-z0-9_.-])data/trendsmesh-playbooks[^/ ;|&)]*|" soh
      # The programs, as one regex: a * is one name (no leading dot), anything else as it is.
      progs = ""
      while ((getline line < ENVIRON["LIST"]) > 0) {
        sub(/\r$/, "", line); sub(/^[ \t]+/, "", line); sub(/[ \t]+$/, "", line)
        if (line == "" || line ~ /^#/ || line ~ /^outside:/) continue
        line = tolower(line); p = ""
        for (k = 1; k <= length(line); k++) {
          ch = substr(line, k, 1)
          if (ch == "*") p = p "[a-z0-9_*+-][a-z0-9_.*+-]*"
          else if (ch ~ /[a-z0-9_\/-]/) p = p ch
          else p = p "[" ch "]"
        }
        progs = progs (progs == "" ? "" : "|") p
      }
      prog = progs == "" ? "" : "^/(" progs ")([ ;|&)<>]|$)"
    }
    $0 == "\002" { words = 1; next }
    words {
      n = split(tolower($0), tk, /[ ;|&()]+/)
      for (k = 1; k <= n; k++) {
        t = tk[k]; if (t != "/") sub(/\/+$/, "", t)
        if (t == "") continue
        if (t == "/" || t ~ /^(~|\$home|\$\{home\}|%userprofile%|\$env:userprofile)$/ || t ~ /(^|\/)\.claude(\/plugins)?$/ \
            || (lit != "" && t ~ /^(\/|[a-z]:\/)/ && index(lit, t "/") == 1) \
            || (lit != "" && cwdl != "" && ENVIRON["MOVED"] == "" && (t == "." || t == "*" || t == "./*") && index(lit, cwdl "/") == 1))
          print "parent\t" t
      }
      next
    }
    {
      s = $0; l = tolower(s)
      if (lit != "") {  # the expanded folder, as a literal: marked with \001 in both copies
        while ((i = index(l, lit)) > 0) {
          l = substr(l, 1, i - 1) soh substr(l, i + length(lit))
          s = substr(s, 1, i - 1) soh substr(s, i + length(lit))
        }
      }
      while (match(l, re)) {
        any = 1
        ref = substr(s, RSTART, RLENGTH); rest = substr(l, RSTART + RLENGTH); at = RSTART; n = RLENGTH
        if (prog != "" && match(rest, prog)) {
          len = RLENGTH; if (substr(rest, len, 1) ~ /[ ;|&)<>]/) len--
          cut = at + n + len; RSTART = at
          l = substr(l, 1, RSTART - 1) "@" substr(l, cut)
          s = substr(s, 1, RSTART - 1) "@" substr(s, cut)
          continue
        }
        if (index(ref, soh)) ref = "the data folder'"'"'s path"
        sub(/^[^$%a-zA-Z0-9.]/, "", ref)
        print "deny\t" ref; exit
      }
      print "s\t" l
    }
    END { if (any) print "any" }')
  field() { printf '%s\n' "$refs" | awk -F '\t' -v k="$1" '$1 == k { sub(/^[^\t]*\t/, ""); print }'; }
  bad=$(field deny | head -n 1)
  if [ -n "$bad" ]; then
    hit=$bad
    deny data-folder "this call names the plugin's data folder, where secrets.env (the keys) is kept, other than as the full path of a program the plugin installed there" \
      "Use the tm command the playbook gives (tm tool ffmpeg, for example). Only the programs in the plugin's bootstrap/guard-programs.txt (pixi, the environments' python, ffmpeg, ffprobe, node, npm and npx) can be named, by their full path with nothing after it, for example \"\$TM_PLUGIN_DATA/envs/<folder>/envs/base/bin/ffmpeg\"."
  elif printf '%s\n' "$refs" | grep -qx any; then
    S=$(field s)
    re='@[^ ;|&)]*[/{,]\.\.([/ ;|&),}]|$)|(cd|pushd|chdir|set-location|push-location|sl) +@|dirname|split-path|\.parent|-parent|pardir|realpath|readlink|\$\{[a-z_][a-z0-9_]*%'
    if [ -n "$(mi "$S" '[a-z_][a-z0-9_:]* *= *@|(^|[^a-z0-9_-])(ln|mklink|new-item)( |$)|symboliclink|junction')" ]; then
      re="$re|(^|[/ {,])\\.\\.([/ ;|&),}]|\$)|(^|[^a-z0-9_-])(cd|pushd|chdir|set-location|push-location|sl)( |\$)"
    fi
    hit=$(mi "$S" "$re")
    [ -n "$hit" ] && deny data-climb "this call names a program in the plugin's data folder and climbs out of it, or moves into the folder" \
      "Run the program by its full path, without cd, .. or a parent-folder lookup."
  fi
  if [ -z "$rule" ]; then
    hit=$(field parent | head -n 1)
    [ -z "$hit" ] && [ "$tool" = Grep ] && [ -n "$above" ] && [ -z "$(get '^tool_input\.path$')" ] && hit="the session's folder"
    if [ -n "$hit" ]; then
      case "$tool" in
        Grep) ;;
        Bash|PowerShell)
          rec="${AT}(rg|ag|ack|find|tar|zip|rsync|7z)( |\$)|(grep|egrep|fgrep)( [^|;&]*)? -[a-z]*r|(grep|egrep|fgrep) [^|;&]*--recursive"
          rec="$rec|(^|[^a-z0-9_-])cp( [^|;&]*)? -[a-z]*[ra]|-recurse|robocopy|xcopy|compress-archive|findstr [^|;&]*/s"
          [ -n "$(mi "$TP" "$rec")" ] || hit= ;;
        *) hit= ;;
      esac
      [ -n "$hit" ] && deny data-parent "this call reads all of a folder that holds the plugin's data folder (/, home, ~/.claude or ~/.claude/plugins), where secrets.env (the keys) is kept" \
        "Search or copy a narrower folder, one outside ~/.claude/plugins/data (for the plugin's own code, its folder: \$TM_PLUGIN_ROOT). When the match is only text in the command (a / or ~ in a pattern), use the Grep tool with that folder as its path, or put the pattern in a file (grep -f)."
    fi
  fi
fi
# plugins-glob
if [ -z "$rule" ]; then
  hit=$(mi "$Q" '\.claude/([^/ ]*[*?[][^/ ]*/|plugins/[^/ ]*[*?[])')
  [ -n "$hit" ] && deny plugins-glob "this call uses a wildcard inside .claude, which can reach the plugin's data folder where the keys are kept" \
    "Name the folder exactly, without * or ?."
fi
# key-store and key-search
store_at() {  # does folder $1 hold .secrets/ or a .env file?
  [ -e "$1/.secrets" ] || [ -e "$1/.env" ] && return 0
  for f in "$1"/*.env; do [ -e "$f" ] && return 0; break; done
  return 1
}
holds_store() {  # does a search of folder $1 (? for an unknown one) read a key store the session's folder or its parent holds, or one of its own?
  [ "$1" != "?" ] || { [ -n "$here$up" ]; return; }
  fl=$(printf '%s' "$1" | lower); fl=${fl%/}
  [ -z "$here" ] || case "$cl/" in "$fl"/*) return 0 ;; esac
  [ -z "$up" ] || case "${cl%/*}/" in "$fl"/*) return 0 ;; esac
  store_at "$1"
}
if [ -z "$rule" ] && [ "$tool" != Glob ]; then
  hit=$(mi "$Q" '(^|[/ =(])\.secrets(/|[ ;|&)]|$)|api_keys\.env')
  [ -n "$hit" ] || [ -z "$workspace" ] ||
    hit=$(mi "$Q" '(^|[/ =(])[^/ =(]*\.env([ ;|&)]|$)|(^|[/ =(])\.env\.[a-z0-9_-]+|api_keys')
  # A dot-name glob (.s*, .*, dir/.e*) only as a whole word the shell expands: none in a quoted
  # regex, a heredoc note or a here-string.
  # In PowerShell a quoted one stays a word unless it is a search expression (command-words.awk).
  psre=
  if [ -z "$hit" ] && [ -n "$workspace" ]; then
    hit=$(mi "$E" '(^|[ ;|&(<>{])([^ ;|&(<>{]*/)?\.[^/ .;|&()<>]*[*?]')
    [ -z "$hit" ] || [ "$tool" != PowerShell ] ||
      psre=" In PowerShell a quoted regex passes only after -Pattern, -match or -replace (Select-String -Pattern '.*' -Path notes.md)."
  fi
  [ -n "$hit" ] && deny key-store "this call names a key store (.secrets/, api_keys.env or a workspace's .env file)" \
    "Don't open, search or copy it: tm reads the keys itself. When it is only text in a note (a heredoc that names .secrets/ or .env), write that text to a file with the Write tool and use the file (a note appended from it).$psre"
fi
if [ -z "$rule" ] && { [ -n "$workspace" ] || [ "$tool" = Grep ]; }; then
  hit=
  words="replicate|elevenlabs|token|secret|api|key|r8_|sk_|(^| )(''|\"\")( |\$)"
  case "$tool" in
    Grep)
      root=$(get '^tool_input\.path$' | slashes)
      case "$root" in "") root=$cwd ;; /*|[A-Za-z]:/*) ;; *) root="$cwd/$root" ;; esac
      if [ -e "$root/.secrets" ] || { [ -n "$workspace" ] && store_at "$root"; }; then
        pat=$(get '^tool_input\.pattern$')
        hit=$(mi "$pat" "$words")
        [ -n "$hit" ] || [ -z "$(mi "_$pat" '^_[.^$*+?()|= -]*$')" ] || hit="a pattern that matches any text"
      fi ;;
    Bash|PowerShell)
      if [ -n "$workspace" ] && [ -n "$cwd" ] && { store_at "$cwd" || store_at "$cwd/.."; }; then
        rec="${AT}(rg|ag|ack|find)( |\$)|${AT}(grep|egrep|fgrep)( [^|;&]*)? -[a-z]*r|${AT}(grep|egrep|fgrep) [^|;&]*--recursive"
        rec="$rec|findstr [^|;&]*/s|(get-childitem|gci|dir|ls) [^|;&]*-r[^|;&]*\\| *(select-string|sls)"
        narrow='(rg|ag|ack|find|grep|egrep|fgrep|findstr|select-string|sls|get-childitem|gci|dir|ls)( [^|;&>]*)? [a-z0-9_][^ |;&)>]*/'
        rootish='(^| )(\.|\./|\.\.|\.\./|\*|\.\*|\./\*|\*/)( |[;|&)]|$)'
        # A full path (/..., C:/..., ~/..., $HOME/...) is narrow when it is a folder or file
        # outside the session's folder, and covers it when it is that folder or one above it.
        # Redirects are no path; a pattern such as /token/ is no folder, so it is not narrow.
        wide= nar=
        abs=$(printf '%s\n' "$HQ" | CWDL=$cl HOMEO=$(printf '%s' "${HOME:-${USERPROFILE:-}}" | slashes) awk '
          function norm(t) { if (drive && t ~ /^\/[a-z](\/|$)/) t = substr(t, 2, 1) ":" substr(t, 3); if (t != "/") sub(/\/+$/, "", t); return t }
          BEGIN { cwd = ENVIRON["CWDL"]; drive = cwd ~ /^[a-z]:\//; cwd = norm(cwd); home = ENVIRON["HOMEO"] }
          {
            o = $0; gsub(/[0-9&]*[<>]+ *[^ ;|&()<>]*/, " ", o)
            n = split(o, tk, /[ ;|&()=]+/)
            for (k = 1; k <= n; k++) {
              t = tk[k]
              if (home != "" && match(tolower(t), /^(~|\$home|\$\{home\}|%userprofile%|\$env:userprofile|\$userprofile|\$env:home)/)) {
                x = substr(t, RLENGTH + 1); if (x == "" || x ~ /^\//) t = home x
              }
              l = norm(tolower(t))
              if (l !~ /^(\/|[a-z]:(\/|$))/) continue
              if (l == "/" || l == cwd || index(cwd "/", l "/") == 1) print "wide"; else print "out\t" t
            }
          }')
        printf '%s\n' "$abs" | grep -qx wide && wide=1
        nar=$(printf '%s\n' "$abs" | sed -n 's/^out	//p' | while IFS= read -r p; do [ -e "$p" ] && { echo 1; break; }; done)
        if [ -n "$(mi "$HP" "$rec")" ] \
          && { { [ -z "$(mi "$HQ" "$narrow")" ] && [ -z "$nar" ]; } || [ -n "$(mi "$HQ" "$rootish")" ] || [ -n "$wide" ]; }; then
          hit=$(mi "$HP" "$words")
        fi
      fi
      # A pattern that matches anything is a key word too, as in a Grep (search-any.awk: the folders
      # the command searches for anything, recursively).
      if [ -z "$hit" ] && [ -n "$workspace" ] && [ -n "$cwd" ] \
        && [ -n "$(mi "$H" '(^|[^a-z0-9_-])([a-z]?r?grep|rg|ag|ack|findstr|select-string|sls)([^a-z0-9_]|$)')" ]; then
        here= up=
        store_at "$cwd" && here=1
        store_at "$cwd/.." && up=1
        found=$(printf '%s\n' "$H" | CWD=$cwd HOMEO=$(printf '%s' "${HOME:-${USERPROFILE:-}}" | slashes) \
          awk -v mode=$mode -f "$HERE/search-any.awk" 2>/dev/null | while IFS= read -r f; do
            holds_store "$f" && { echo 1; break; }
          done)
        [ -z "$found" ] || hit="a pattern that matches any text"
      fi ;;
  esac
  [ -n "$hit" ] && deny key-search "this search covers a folder that holds the workspace's key store (.secrets/ or a .env file) and looks for a key word" \
    "Search a narrower path such as runs/ (the Grep tool's path, or a path in the command), or one file."
fi
[ -n "$rule" ] || exit 0

esc() { printf '%s' "$1" | tr -d '\000-\037' | sed 's/\\/\\\\/g; s/"/\\"/g'; }
hit=$(printf '%s' "$hit" | sed "s/^[ ;&|({\`\"$q=]*//; s/[ ;&|)}>\"$q]*\$//")
said=
[ -n "$hit" ] && [ "$rule" != token ] && said=" It matched: $hit."
reason="Blocked by the TrendsMesh playbooks plugin's key guard (rule: $rule): $what.$said $how Keys are never shown, not even masked: tm doctor says whether each key is set, and the user changes them in /plugin, under Installed, trendsmesh-playbooks, Configure options."
printf '{"hookSpecificOutput": {"hookEventName": "PreToolUse", "permissionDecision": "deny", "permissionDecisionReason": "%s"}}\n' "$(esc "$reason")"
exit 0
