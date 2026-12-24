#!/bin/sh
# Records docs/demo.gif from a real run. Posts real input, so run it on an idle machine.
cd "$(dirname "$0")/.."
frames=$(mktemp -d)
n=1000
record() { # record <testapp arguments...>
  ./testapp "$@" > testapp.out &
  app=$!
  until grep -q '^rect ' testapp.out; do sleep 0.1; done
  rect=$(sed -n 's/^rect //p' testapp.out)
  sleep 0.5
  while kill -0 $app 2>/dev/null; do
    screencapture -x -C -R"$rect" "$frames/$n.png" 2>/dev/null
    n=$((n + 1))
    sleep 0.1
  done
  cat testapp.out
}
record demo "Without ClickWarden"
./clickwarden > clickwarden.log 2>&1 &
warden=$!
sleep 2
record demo "With ClickWarden" clickwarden.log
kill $warden
mkdir -p docs
swift scripts/gif.swift "$frames" docs/demo.gif
rm -f testapp.out
ls -l docs/demo.gif
