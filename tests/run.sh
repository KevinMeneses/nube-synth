#!/bin/zsh
# Renderiza los casos en REAPER (pestaña temporal) y verifica contra la teoría. Uso: tests/run.sh [patrones de casos...]
cd "$(dirname "$0")/.."
PY=${NUBE_PY:-python3}   # necesita numpy, scipy y soundfile
python3 tools/build.py >/dev/null || exit 1
mkdir -p tests/out; echo "$*" > tests/out/only.txt; echo "${NUBE_FX:-JS:Nube Synth/nube_synth.jsfx}" > tests/out/fx.txt
rm -f tests/out/log.txt
# REAPER PROPIO (-newinst): con -nonewinst el script corre en el REAPER del usuario (abre pestañas, renderiza ahí)
until mkdir /tmp/nube-reaper.lock 2>/dev/null; do sleep 5; done
trap 'rmdir /tmp/nube-reaper.lock 2>/dev/null' EXIT
/Applications/REAPER.app/Contents/MacOS/REAPER -newinst -nosplash "$PWD/tests/render_cases.lua" > tests/out/reaper.txt 2>&1 & RP=$!
sleep 3
if grep -q "activating running instance" tests/out/reaper.txt || ! ps -p $RP >/dev/null; then echo "ABORTADO: no hay REAPER propio"; exit 3; fi
for i in $(seq 1 900); do grep -q done tests/out/log.txt 2>/dev/null && break; ps -p $RP >/dev/null || break; sleep 1; done
sleep 2; ps -o command= -p $RP 2>/dev/null | grep -q "REAPER -newinst" && kill $RP
grep -q done tests/out/log.txt || { echo "REAPER no terminó (¿diálogo abierto?)"; exit 1; }
grep -i error tests/out/log.txt
[ -n "$1" ] && exit 0
$PY tests/check.py; r=$?
$PY tests/compat.py > tests/out/compat.txt || r=1; tail -1 tests/out/compat.txt   # contra los renders de la 1.0 real (si están en tests/out/ref_1.0)
exit $r
