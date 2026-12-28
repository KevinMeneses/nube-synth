#!/bin/zsh
# Rueda de modulacion: contra la version anterior (nulo), guardar y reabrir, presets. REAPER propio (-newinst).
# Uso: tests/rueda.sh [commit anterior, por defecto 336b486 = 1.3.0]
cd "$(dirname "$0")/.."; PY=${NUBE_PY:-python3}; python3 tools/build.py >/dev/null || exit 1
DEV="$HOME/Library/Application Support/REAPER/Effects/Nube Synth Dev"; O=tests/out/rueda; mkdir -p $O "$DEV"; rm -f $O/*(N)
git show "${1:-336b486}:nube_synth.jsfx" > $O/v13.jsfx
python3 tests/seeded.py $O/v13.jsfx "$DEV/seed_old.jsfx"; python3 tests/seeded.py nube_synth.jsfx "$DEV/seed_new.jsfx"
until mkdir /tmp/nube-reaper.lock 2>/dev/null; do sleep 5; done
trap 'rmdir /tmp/nube-reaper.lock; rm -f "$DEV/seed_old.jsfx" "$DEV/seed_new.jsfx"; rmdir "$DEV" 2>/dev/null' EXIT
/Applications/REAPER.app/Contents/MacOS/REAPER -newinst -nosplash "$PWD/tests/rueda.lua" > $O/reaper.txt 2>&1 & RP=$!
for i in $(seq 1 90); do grep -q 'done\|ERROR' $O/log.txt 2>/dev/null && break; sleep 1; done
sleep 1; ps -o command= -p $RP | grep -q "REAPER -newinst" && kill $RP
cat $O/log.txt; $PY tests/rueda.py
