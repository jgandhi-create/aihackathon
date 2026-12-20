#!/usr/bin/env bash
# =====================================================================
# scan-sensitive.sh: keeps client and firm-sensitive content out of
# this PUBLIC repository. See DATA_POLICY.md.
#
# Usage:
#   scan-sensitive.sh --staged          files staged for commit (pre-commit hook)
#   scan-sensitive.sh --all             every tracked + untracked, non-ignored file
#   scan-sensitive.sh --message FILE    a commit message (commit-msg hook)
#   scan-sensitive.sh --history         all past commits: private terms + secrets (CI)
#
# Exit 0 = clean, 1 = blocked.
# Uses only bash, git, grep, awk (works in Git Bash on Windows, macOS, Linux).
# When CI=true, matched text is never printed (CI logs on public repos are public).
# =====================================================================
set -u

MODE="${1:---staged}"
ROOT="$(git rev-parse --show-toplevel 2>/dev/null)" || { echo "Not inside a git repository." >&2; exit 1; }
cd "$ROOT" || exit 1

DENYLIST=".guardrails/denylist.local.txt"
MAX_BYTES=1048576   # 1 MB
REDACT=0; [ "${CI:-}" = "true" ] && REDACT=1

TMPDIR_SCAN="$(mktemp -d 2>/dev/null || mktemp -d -t scan)"
trap 'rm -rf "$TMPDIR_SCAN"' EXIT
TERMS="$TMPDIR_SCAN/terms.txt"
FINDINGS="$TMPDIR_SCAN/findings.txt"
: > "$FINDINGS"

# ---------- Rules ----------------------------------------------------
# Files allowed to *mention* confidentiality markings and internal hosts
# (they explain the policy). They are still checked for everything else.
POLICY_FILES_RE='^(DATA_POLICY\.md|CLAUDE\.md|scripts/scan-sensitive\.sh|scripts/test-guardrails\.sh|\.github/pull_request_template\.md|\.guardrails/denylist\.example\.txt)$'

SECRET_RE='sk-ant-[A-Za-z0-9_-]{20,}|AKIA[0-9A-Z]{16}|gh[pousr]_[A-Za-z0-9]{36,}|github_pat_[A-Za-z0-9_]{40,}|xox[abprs]-[A-Za-z0-9-]{10,}|AIza[0-9A-Za-z_-]{35}|-----BEGIN [A-Z ]*PRIVATE KEY-----|(api[_-]?key|secret|token|passwd|password)["'"'"' ]*[:=][ ]*["'"'"'][^"'"'"' ]{12,}["'"'"']'
EMAIL_RE='[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}'
EMAIL_ALLOW_RE='(@example\.(com|org|net)$|@users\.noreply\.github\.com$|^noreply@anthropic\.com$|^noreply@github\.com$)'
PHONE_RE='(^|[^0-9])(\+?1[ .-]?)?\(?[2-9][0-9]{2}\)?[ .-][0-9]{3}[ .-][0-9]{4}([^0-9]|$)'
SSN_RE='(^|[^0-9])[0-9]{3}-[0-9]{2}-[0-9]{4}([^0-9]|$)'
HOST_RE='sharepoint\.com|onedrive\.live\.com|1drv\.ms|teams\.microsoft\.com|teams\.live\.com|granola\.ai|docs\.google\.com|drive\.google\.com|mail\.google\.com|chat\.google\.com|slack\.com/archives|outlook\.office|office\.com/'
MARKER_RE='private and confidential|proprietary and confidential|strictly confidential|confidential information|attorney[- ]client|privileged (and|&) confidential|do not (distribute|forward)|internal use only|not for distribution'

BLOCKED_EXT_RE='\.(xlsx|xlsm|xlsb|xls|docx|doc|pptx|ppt|pdf|msg|eml|pst|one|vtt|srt|zip|7z|rar|tar|gz|pem|key|p12|pfx|sqlite|db|parquet)$'
DATA_EXT_RE='\.(csv|tsv)$'
IMAGE_EXT_RE='\.(png|jpe?g|gif|heic|webp|bmp|tiff?)$'
SECRET_PATH_RE='(^|/)(\.env(\.[^/]*)?|id_rsa[^/]*|(credentials|secrets?|service[-_]account)[^/]*\.(json|ya?ml|txt))$'

# ---------- Helpers --------------------------------------------------
add() { printf '%s\n' "$1" >> "$FINDINGS"; }

# report LABEL RULE GREP_OUTPUT_LINES ("lineno:text")
report() {
  local label="$1" rule="$2" line num txt
  while IFS= read -r line; do
    [ -z "$line" ] && continue
    num="${line%%:*}"; txt="${line#*:}"
    if [ "$REDACT" = "1" ]; then
      add "  $label:$num  [$rule]"
    else
      txt="$(printf '%s' "$txt" | tr -d '\r' | sed 's/^[[:space:]]*//' | cut -c1-100)"
      add "  $label:$num  [$rule]  $txt"
    fi
  done
}

load_terms() {
  : > "$TERMS"
  local src
  for src in "$DENYLIST" "${HOME:-/nonexistent}/.config/aihackathon/denylist.txt"; do
    [ -f "$src" ] && tr -d '\r' < "$src" | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//' | grep -v -E '^(#|$)' >> "$TERMS"
  done
  if [ -n "${SENSITIVE_TERMS:-}" ]; then
    printf '%s\n' "$SENSITIVE_TERMS" | tr -d '\r' | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//' | grep -v -E '^(#|$)' >> "$TERMS"
  fi
}
has_terms() { [ -s "$TERMS" ]; }

# Add variants so "Acme Widgets" also catches AcmeWidgets, acme_widgets, acme-widgets.
# Joined forms are matched anywhere (so AcmeWidgetsReport is caught); originals as whole words.
TERMS_JOINED="$TMPDIR_SCAN/terms_joined.txt"
expand_terms() {
  : > "$TERMS_JOINED"
  has_terms || return
  awk '$0 ~ /[ _-]/ { v=$0; gsub(/[ _-]+/, "", v); if (length(v) >= 6) print v }' "$TERMS" > "$TERMS_JOINED"
}
term_hits() { # term_hits FILE -> "lineno:text" lines
  grep -n -I -i -w -F -f "$TERMS" "$1" 2>/dev/null
  [ -s "$TERMS_JOINED" ] && grep -n -I -i -F -f "$TERMS_JOINED" "$1" 2>/dev/null
}

# Copy of a file with _ - . / turned into spaces (same line numbers), for term matching.
normalize() { tr '_./-' '    ' < "$1"; }

# scan_content LABEL FILE [message]
scan_content() {
  local label="$1" f="$2" kind="${3:-file}" out exempt=0
  [ "$kind" = "file" ] && printf '%s' "$label" | grep -q -E "$POLICY_FILES_RE" && exempt=1

  if has_terms; then
    normalize "$f" > "$TMPDIR_SCAN/norm"
    out="$( { term_hits "$f"; term_hits "$TMPDIR_SCAN/norm"; } | awk -F: '!seen[$1]++')"
    [ -n "$out" ] && printf '%s\n' "$out" | report "$label" "private term list"
  fi
  out="$(grep -n -I -E "$SECRET_RE" "$f" 2>/dev/null)"
  [ -n "$out" ] && printf '%s\n' "$out" | report "$label" "secret / API key"

  out="$(grep -n -I -o -E "$EMAIL_RE" "$f" 2>/dev/null | ALLOW="$EMAIL_ALLOW_RE" awk '{ e=tolower(substr($0, index($0,":")+1)); if (e !~ ENVIRON["ALLOW"]) print }')"
  [ -n "$out" ] && printf '%s\n' "$out" | report "$label" "email address"

  out="$(grep -n -I -E "$PHONE_RE" "$f" 2>/dev/null)"
  [ -n "$out" ] && printf '%s\n' "$out" | report "$label" "phone number"
  out="$(grep -n -I -E "$SSN_RE" "$f" 2>/dev/null)"
  [ -n "$out" ] && printf '%s\n' "$out" | report "$label" "ID number pattern"

  if [ "$exempt" = "0" ]; then
    out="$(grep -n -I -i -E "$HOST_RE" "$f" 2>/dev/null)"
    [ -n "$out" ] && printf '%s\n' "$out" | report "$label" "internal document link"
    out="$(grep -n -I -i -E "$MARKER_RE" "$f" 2>/dev/null)"
    [ -n "$out" ] && printf '%s\n' "$out" | report "$label" "confidentiality marking"
  fi
}

# scan_path PATH SIZE_BYTES
scan_path() {
  local p="$1" size="$2" lp
  lp="$(printf '%s' "$p" | tr '[:upper:]' '[:lower:]')"
  printf '%s' "$lp" | grep -q -E 'denylist\.local|\.guardrails/.*\.local' && add "  $p  [private term list file must never be committed]"
  printf '%s' "$lp" | grep -q -E "$BLOCKED_EXT_RE" && add "  $p  [blocked file type: Office/PDF/email/archive/key/database]"
  if printf '%s' "$lp" | grep -q -E "$DATA_EXT_RE"; then
    case "$p" in data/sample/*) ;; *) add "  $p  [data files are only allowed in data/sample/ (synthetic only)]";; esac
  fi
  if printf '%s' "$lp" | grep -q -E "$IMAGE_EXT_RE"; then
    case "$p" in docs/images/*) ;; *) add "  $p  [images are only allowed in docs/images/ (synthetic-data screenshots only)]";; esac
  fi
  if printf '%s' "$lp" | grep -q -E "$SECRET_PATH_RE"; then
    case "$lp" in *.env.example) ;; *) add "  $p  [credentials / .env file]";; esac
  fi
  if [ -n "$size" ] && [ "$size" -gt "$MAX_BYTES" ] 2>/dev/null; then
    add "  $p  [file larger than 1 MB; large files are usually data exports]"
  fi
  printf '%s\n' "$p" | tr '_./-' '    ' > "$TMPDIR_SCAN/path"
  if has_terms && [ -n "$(term_hits "$TMPDIR_SCAN/path")" ]; then
    if [ "$REDACT" = "1" ]; then add "  (a file path)  [private term list in file or folder name]"
    else add "  $p  [private term list in file or folder name]"; fi
  fi
}

finish() {
  local what="$1"
  if [ -s "$FINDINGS" ]; then
    {
      echo ""
      echo "=================================================================="
      echo " BLOCKED: possible sensitive content in $what"
      echo " This repository is PUBLIC. See DATA_POLICY.md."
      echo "=================================================================="
      cat "$FINDINGS"
      echo ""
      echo " Fix: remove the content or replace it with made-up data, then retry."
      echo " False positive? Ask the repo owner to adjust the rule."
      echo " Do NOT bypass with --no-verify."
      echo "=================================================================="
    } >&2
    exit 1
  fi
  echo "data-guard: no sensitive content found in $what."
  exit 0
}

warn_no_terms() {
  has_terms && return
  {
    echo "------------------------------------------------------------------"
    echo " WARNING: private term list not found ($DENYLIST)."
    echo " Client names and people's names will NOT be caught."
    echo " Get the list from the internal team channel (see README, step 3)."
    echo "------------------------------------------------------------------"
  } >&2
}

# ---------- Modes ----------------------------------------------------
load_terms
expand_terms

case "$MODE" in
  --staged)
    warn_no_terms
    email="$(git config user.email 2>/dev/null || true)"
    if ! printf '%s' "$email" | grep -q -i -E '@users\.noreply\.github\.com$'; then
      add "  git config user.email  [commit email is not your GitHub noreply address; it would be published in the commit]"
      add "      Fix: git config user.email \"YOUR-ID+YOUR-USERNAME@users.noreply.github.com\"  (GitHub > Settings > Emails)"
    fi
    git diff --cached --name-only --diff-filter=ACMR -z > "$TMPDIR_SCAN/files"
    while IFS= read -r -d '' p; do
      size="$(git cat-file -s ":$p" 2>/dev/null || echo 0)"
      scan_path "$p" "$size"
      git show ":$p" > "$TMPDIR_SCAN/blob" 2>/dev/null || continue
      scan_content "$p" "$TMPDIR_SCAN/blob"
    done < "$TMPDIR_SCAN/files"
    finish "staged files"
    ;;

  --all)
    warn_no_terms
    git ls-files -z --cached --others --exclude-standard > "$TMPDIR_SCAN/files"
    while IFS= read -r -d '' p; do
      [ -f "$p" ] || continue
      size="$(wc -c < "$p" | tr -d ' ')"
      scan_path "$p" "$size"
      scan_content "$p" "$p"
    done < "$TMPDIR_SCAN/files"
    finish "the repository"
    ;;

  --message)
    msgfile="${2:-}"
    [ -f "$msgfile" ] || { echo "No message file given." >&2; exit 1; }
    grep -v '^#' "$msgfile" > "$TMPDIR_SCAN/msg"
    scan_content "commit message" "$TMPDIR_SCAN/msg" message
    finish "the commit message"
    ;;

  --history)
    warn_no_terms
    git log --all -p --no-color --format='@@COMMIT %h%n%B' > "$TMPDIR_SCAN/hist" 2>/dev/null
    hits="$TMPDIR_SCAN/hits"
    : > "$hits"
    if has_terms; then term_hits "$TMPDIR_SCAN/hist" | sed 's/^\([0-9]*\):.*/\1 private-term-list/' >> "$hits"; fi
    grep -n -I -E "$SECRET_RE" "$TMPDIR_SCAN/hist" | sed 's/^\([0-9]*\):.*/\1 secret/' >> "$hits"
    if [ -s "$hits" ]; then
      awk 'NR==FNR { rule[$1]=$2; next }
           /^@@COMMIT / { c=$2 }
           (FNR in rule) { printf "  commit %s  [%s found in history]\n", c, rule[FNR] }' \
        "$hits" "$TMPDIR_SCAN/hist" | awk '!seen[$0]++' >> "$FINDINGS"
    fi
    finish "git history"
    ;;

  *)
    echo "Usage: $0 --staged | --all | --message FILE | --history" >&2
    exit 2
    ;;
esac
