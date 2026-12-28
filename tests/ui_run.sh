#!/bin/zsh
# Interfaz en un REAPER PROPIO (-newinst). Uso: tests/ui_run.sh           pruebas con el mouse (no tocar la Mac, ~3 min)
#                                                tests/ui_run.sh archivo.py   otro script de tests/ sin mouse (capturas)
cd "$(dirname "$0")/.."; PY=${NUBE_PY:-python3}; S=${1:-ui_test.py}
python3 tools/build.py >/dev/null || exit 1; mkdir -p tests/out
DEV="$HOME/Library/Application Support/REAPER/Effects/Nube Synth UI"; mkdir -p "$DEV"; cp nube_synth.jsfx "$DEV/nube_synth.jsfx"
echo "JS:Nube Synth UI/nube_synth.jsfx" > tests/out/fx.txt
python3 -c "import sys; sys.path.insert(0, 'tools'); import build; print([x[0] for x in build.library()].index('${NUBE_PRESET:-Pad - Nube (supersaw)}') + 1)" > tests/out/ui_preset.txt || exit 1
if [ $S = ui_test.py ]; then   # mueve el mouse de verdad: espera 20 s sin teclado ni mouse
  for i in $(seq 1 360); do [ $(ioreg -c IOHIDSystem | awk '/HIDIdleTime/ {print int($NF/1000000000); exit}') -ge 20 ] && break; sleep 5; done
fi
until mkdir /tmp/nube-reaper.lock 2>/dev/null; do sleep 5; done
rm -f tests/out/ui.txt tests/out/cmd.txt tests/out/dump.txt
/Applications/REAPER.app/Contents/MacOS/REAPER -newinst -nosplash "$PWD/tests/ui_server.lua" > tests/out/reaper.txt 2>&1 & RP=$!
trap 'ps -o command= -p $RP 2>/dev/null | grep -q "REAPER -newinst" && kill $RP; rmdir /tmp/nube-reaper.lock 2>/dev/null; rm -f "$DEV/nube_synth.jsfx"; rmdir "$DEV" 2>/dev/null' EXIT
sleep 3; grep -q "activating running instance" tests/out/reaper.txt && { echo "ABORTADO: el script fue a otro REAPER"; exit 1; }
for i in $(seq 1 40); do grep -q done tests/out/ui.txt 2>/dev/null && break; sleep 1; done; sleep 3
POS=$(osascript -e "tell application \"System Events\" to get position of (first window of (first process whose unix id is $RP) whose name starts with \"JS:\")" | tr -d ' ')
swiftc -O tests/winid.swift -o tests/out/winid 2>/dev/null
NUBE_PID=$RP NUBE_WINPOS=$POS NUBE_WINID=$(tests/out/winid $RP) $PY "tests/$S"
