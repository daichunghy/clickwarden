#!/bin/sh
# End-to-end check: real software clicks and Return presses, with ClickWarden off and on.
# Posts real input, so run it only on a machine nobody is using (CI).
cd "$(dirname "$0")/.."
# The released app binary, and a copy whose model is a stand-in (says SAFE only to "saved").
app=${APP:-dist/ClickWarden.app/Contents/MacOS/ClickWarden}
swiftc -D TEST_MODEL clickwarden.swift -o clickwarden-testmodel || exit 1
failed=0
warden=
stop_warden() {
  if [ -n "$warden" ]; then
    kill "$warden" 2>/dev/null || true
    wait "$warden" 2>/dev/null || true
    warden=
  fi
}
trap 'stop_warden' EXIT
trap 'exit 1' HUP INT TERM
start_warden() { # start_warden <log> <expected ready message> <command> [args...]
  log=$1; ready=$2; shift 2
  "$@" > "$log" 2>&1 &
  warden=$!
  attempt=0
  while [ "$attempt" -lt 30 ]; do
    if ! kill -0 "$warden" 2>/dev/null; then break; fi
    if grep -Fq "$ready" "$log"; then return 0; fi
    attempt=$((attempt + 1))
    sleep 1
  done
  echo "FAIL: ClickWarden did not become ready"
  cat "$log"
  exit 1
}
check() { # check <expected presses> <testapp arguments...>
  want=$1; shift
  code=0
  got=$(./testapp "$@" 2>&1) || code=$?
  case " $* " in *" trace-key "*)
    printf '%s\n' "$got" | grep '^TRACE ' || true
    got=$(printf '%s\n' "$got" | sed '/^TRACE /d')
    ;; esac
  if [ "$code" -eq 0 ] && [ "$got" = "button pressed $want time(s)" ]; then echo "ok   testapp $* -> $got"
  else echo "FAIL testapp $* -> $got (exit $code, expected $want)"; failed=1; fi
}
check_dry() {
  before=$(grep -c '^WOULD BLOCK ' dry.log)
  check 1 "$@"
  after=$(grep -c '^WOULD BLOCK ' dry.log)
  if [ "$after" -le "$before" ]; then
    echo "FAIL testapp $*: no dry-run observation"
    failed=1
  fi
}
echo "-- ClickWarden off"
check 1
check 1 key trace-key
check 1 cmd-delete
check 1 textarea
echo "-- ClickWarden dry run"
start_warden dry.log "ClickWarden is watching (dry run)." ./clickwarden --dry
check_dry
check_dry key trace-key
check_dry cmd-delete
check_dry textarea
check_dry dialog "This will delete every file in the project."
stop_warden
cat dry.log
# Passing actions alone would also pass if the tap were missing. Verify that
# the observer actually saw risky actions and logged them without blocking.
if grep -q '^BLOCKED ' dry.log; then
  echo "FAIL: dry run logged a blocked event"
  failed=1
fi
echo "-- ClickWarden on"
start_warden clickwarden.log "ClickWarden is on." ./clickwarden
check 0
check 0 key
check 0 cmd-delete
check 0 textarea
check 1 textarea shift-return
check 0 dialog "This will delete every file in the project."
check 1 dialog "Your window layout was saved."
check 0 alert "This will delete every file in the project."
check 1 alert "Your window layout was saved."
stop_warden
cat clickwarden.log
echo "-- ClickWarden.app (menu bar build)"
start_warden app.log "ClickWarden is on." "$app"
check 0
check 0 key
stop_warden
cat app.log
echo "-- hold and press again, with a stand-in model"
start_warden model.log "ClickWarden is on." ./clickwarden-testmodel --ai
check 1 dialog "Your window layout was saved."
check 0 dialog "Your history will be gone for good."
check 1 alert "Your window layout was saved."
stop_warden
cat model.log
exit $failed
