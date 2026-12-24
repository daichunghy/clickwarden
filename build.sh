#!/bin/sh
set -e
cd "$(dirname "$0")"
swiftc -O clickwarden.swift -o clickwarden
swiftc -O testapp.swift -o testapp
./clickwarden test
