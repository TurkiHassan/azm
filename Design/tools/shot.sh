#!/bin/zsh
# Screenshot one page of Azm in the simulator.
# usage: Design/tools/shot.sh <out.png> [app args: -page home -lang en -scheme dark ...]
# env: WAIT (seconds, default 2.5), SIM (device udid, default "Studio QA iPhone")
OUT=$1; shift
SIM=${SIM:-B99669B3-48C1-4141-8316-28FEAF5EB2A5}
xcrun simctl terminate $SIM com.turki.azm.app >/dev/null 2>&1
xcrun simctl launch $SIM com.turki.azm.app -nosave "$@" >/dev/null
sleep ${WAIT:-2.5}
xcrun simctl io $SIM screenshot "$OUT" >/dev/null 2>&1 && echo "$OUT"
