#!/bin/sh
# Fail the build unless every boot test reported what it should (the boot logs are CRLF).
set -u
bad=0
want() { grep -a -q -E "$2" "$1" || { echo "FAIL $1: missing '$2'"; bad=1; }; }
for f in live-systemd.log live-vinit.log installed.log; do
    for p in Xorg openbox vdesk; do want $f "SELFTEST $p=running"; done
    want $f "SELFTEST done"
done
want live-systemd.log "SELFTEST failed units: *.?$"
want live-systemd.log "SELFTEST install=ok"
want live-vinit.log "init=vinit live=yes"
want installed.log "init=vinit live=no"
want installed.log "Vilklen OS with systemd"   # only OpenVilklen lists this
exit $bad
