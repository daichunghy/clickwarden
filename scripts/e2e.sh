#!/bin/sh
# End-to-end check: real software clicks and Return presses, with ClickWarden off and on.
# Posts real input, so run it only on a machine nobody is using (CI).
cd "$(dirname "$0")/.."
failed=0
check() { # check <expected presses> <testapp arguments...>
  want=$1; shift
  got=$(./testapp "$@" 2>&1)
  if [ "$got" = "button pressed $want time(s)" ]; then echo "ok   testapp $* -> $got"
  else echo "FAIL testapp $* -> $got (expected $want)"; failed=1; fi
}
echo "-- ClickWarden off"
check 1
check 1 key
./clickwarden > clickwarden.log 2>&1 &
warden=$!
sleep 2
echo "-- ClickWarden on"
check 0
check 0 key
check 0 dialog "This will delete every file in the project."
check 1 dialog "Your window layout was saved."
kill $warden
cat clickwarden.log
exit $failed
