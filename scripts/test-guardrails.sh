#!/usr/bin/env bash
# Self-test for the data guards. Builds a throwaway repo in a temp folder,
# tries commits that should be blocked and ones that should pass, and reports.
# Test strings are assembled at runtime so this file itself passes the scanner.
# Usage: bash scripts/test-guardrails.sh
set -u
SRC="$(git rev-parse --show-toplevel)"
T="$(mktemp -d 2>/dev/null || mktemp -d -t guardtest)"
trap 'rm -rf "$T"' EXIT
cd "$T" || exit 1
git init -q
git config core.hooksPath .githooks
git config user.name "Test User"
git config user.email "123+tester@users.noreply.github.com"
git config commit.gpgsign false
mkdir -p scripts .githooks .guardrails data/sample docs/images
cp "$SRC/scripts/scan-sensitive.sh" scripts/
cp "$SRC/.githooks/"* .githooks/
cp "$SRC/.gitignore" .
write_terms() { mkdir -p .guardrails; printf '# test terms\nContoso Pharma\nJane Realperson\n' > .guardrails/denylist.local.txt; }
write_terms
git add -A >/dev/null 2>&1; git commit -q -m "setup" >/dev/null 2>&1 || { echo "Setup commit was blocked: the guard files themselves fail the scan."; bash scripts/scan-sensitive.sh --staged; exit 1; }

PASS=0; FAIL=0
AT='@'
expect() { # expect block|pass "description" file content [commit message]
  local want="$1" desc="$2" file="$3" content="$4" msg="${5:-test commit}" got
  mkdir -p "$(dirname "$file")"; printf '%s\n' "$content" > "$file"
  git add -f "$file" >/dev/null 2>&1
  if out="$(git commit -q -m "$msg" 2>&1)"; then got=pass; else got=block; fi
  if [ "$got" = "$want" ]; then PASS=$((PASS+1)); echo "  ok    $want  $desc"
  else FAIL=$((FAIL+1)); echo "  FAIL  expected $want, got $got: $desc"; printf '%s\n' "$out" | sed 's/^/        | /' | head -12; fi
  git reset -q --hard HEAD >/dev/null 2>&1; git clean -qfdx -e .guardrails >/dev/null 2>&1
  write_terms
}

echo "Guardrail self-test"
expect block "client name from private list"      notes.md   "Kickoff with contoso pharma next week"
expect block "person name from private list"      app.py     "owner = 'Jane Realperson'"
expect block "real email address"                 app.py     "to = 'pat.lee${AT}bigclient.com'"
expect block "phone number"                       notes.md   "call 415-""555-0134"
expect block "Claude API key"                     app.py     "KEY = 'sk-ant-""api03-abcdefghijklmnopqrstuvwxyz012345'"
expect block "generic hardcoded password"         app.py     "pass""word = 'hunter2hunter2hunter2'"
expect block "internal doc link"                  notes.md   "see https://acme.share""point.com/sites/x"
expect block "AI meeting notes link"              notes.md   "https://notes.gran""ola.ai/t/abc"
expect block "confidentiality marking"            notes.md   "Private and ""confidential"
expect block "Office file"                        deck.pptx  "x"
expect block "csv outside data/sample"            orders.csv "name,diet"
expect block "image outside docs/images"          shot.png   "x"
expect block ".env file"                          .env       "X=1"
expect block "term list file itself"              .guardrails/denylist.local.txt "Contoso Pharma"
expect block "client name in commit message"      msg1.md     "hello" "fix contoso pharma bug"
expect block "client name in file path"           contoso-pharma/x.md "hi"
expect block "client name joined (camelCase)"     app.py     "class ContosoPharmaReport: pass"
expect block "client name with underscore"        app.py     "contoso_pharma_budget = 1"
expect pass  "synthetic code"                     app.py     "people = ['Alex Sample', 'Jordan Test']"
expect pass  "example.com email"                  app.py     "to = 'alex.sample${AT}example.com'"
expect pass  "csv in data/sample"                 data/sample/people.csv "name,diet"
expect pass  "screenshot in docs/images"          docs/images/demo.png "x"
expect pass  "Claude co-author trailer"           msg2.md     "hello" "$(printf 'Add tool\n\nCo-Authored-By: Claude <noreply%santhropic.com>' "$AT")"

git config user.email "someone${AT}somefirm.com"
expect block "work email as commit author"        msg3.md     "hello"

echo ""
echo "Passed: $PASS   Failed: $FAIL"
[ "$FAIL" -eq 0 ]
