#!/bin/sh
# End-to-end check: real software clicks and Return presses, with ClickWarden off and on.
# Posts real input, so run it only on a machine nobody is using (CI).
cd "$(dirname "$0")/.."
# The released app binary, and a copy whose model is a stand-in (says SAFE only to "saved").
app=${APP:-dist/ClickWarden.app/Contents/MacOS/ClickWarden}
swiftc -D TEST_MODEL clickwarden.swift -o clickwarden-testmodel || exit 1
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
check 1 cmd-delete
check 1 textarea
./clickwarden > clickwarden.log 2>&1 &
warden=$!
sleep 2
echo "-- ClickWarden on"
check 0
check 0 key
check 0 cmd-delete
check 0 textarea
check 1 textarea shift-return
check 0 dialog "This will delete every file in the project."
check 1 dialog "Your window layout was saved."
check 0 alert "This will delete every file in the project."
check 1 alert "Your window layout was saved."
kill $warden; wait $warden 2>/dev/null
cat clickwarden.log
echo "-- ClickWarden.app (menu bar build)"
"$app" > app.log 2>&1 &
warden=$!
sleep 3
check 0
check 0 key
kill $warden; wait $warden 2>/dev/null
cat app.log
echo "-- hold and press again, with a stand-in model"
./clickwarden-testmodel --ai > model.log 2>&1 &
warden=$!
sleep 2
check 1 dialog "Your window layout was saved."
check 0 dialog "Your history will be gone for good."
check 1 alert "Your window layout was saved."
kill $warden; wait $warden 2>/dev/null
cat model.log
exit $failed
