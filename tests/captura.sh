#!/bin/zsh
# Capturas de la interfaz en un REAPER PROPIO (-newinst con su propia configuración en tests/out/res, como Nube Teclado:
# copia reginfo para que no salga el aviso de licencia). Una captura por página: SINTE (0), MOD (1), FX (2).
# Uso: tests/captura.sh [preset] [páginas...]   → tests/out/cap/paginaN.png
# Necesita Grabación de pantalla para el proceso que lo corre. Nunca toca el REAPER del usuario.
cd "$(dirname "$0")/.."
OUT="$PWD/tests/out"; RES="$OUT/res"; R="$HOME/Library/Application Support/REAPER"
PRESET=${1:-0}; shift; PAGES=(${@:-0 1 2})
python3 tools/build.py >/dev/null || exit 1
rm -rf "$RES/Effects"; mkdir -p "$RES/Effects/Nube Synth Cap" "$OUT/cap"
cp "$R/reaper.ini" "$RES/reaper.ini"
for f in reaper-reginfo2.ini reaper-install-rev.txt; do [ -f "$R/$f" ] && cp "$R/$f" "$RES/"; done
# arranque de ESTA instancia (su propia carpeta de recursos): a los 2 s le da Play (el fader de la pista está en -inf),
# para que el osciloscopio y los medidores salgan vivos. Nunca usar -nonewinst para esto: iría al REAPER del usuario.
mkdir -p "$RES/Scripts"
# También vuelve a elegir el preset: el nombre en el menú (CUR_PRESET) no se guarda en el proyecto.
cat > "$RES/Scripts/__startup.lua" <<EOF2
local t0 = reaper.time_precise()
local function w()
  if reaper.time_precise() - t0 < 2 then reaper.defer(w) return end
  local tr = reaper.GetTrack(0, 0)
  if tr and $PRESET > 0 then reaper.TrackFX_SetParam(tr, 0, 66, $PRESET) end
  reaper.OnPlayButton()
end
w()
EOF2
for pg in $PAGES; do
  sed -e "s/^desc:Nube Synth - /desc:Nube Synth Cap$pg - /" -e "s/^KBO = 48;\$/KBO = 48; PAGE = $pg;/" nube_synth.jsfx \
    > "$RES/Effects/Nube Synth Cap/cap$pg.jsfx"
done
cat > "$OUT/wins.swift" <<'EOF'
import CoreGraphics
let pid = Int(CommandLine.arguments[1])!
let l = CGWindowListCopyWindowInfo([.optionOnScreenOnly], kCGNullWindowID) as! [[String: Any]]
for w in l where (w[kCGWindowOwnerPID as String] as? Int) == pid {
  let b = w[kCGWindowBounds as String] as! [String: Any]
  print(w[kCGWindowNumber as String]!, b["Width"]!, b["Height"]!, w[kCGWindowName as String] ?? "")
}
EOF
echo "$PRESET" > "$OUT/demo_opts.txt"
until mkdir /tmp/nube-reaper.lock 2>/dev/null; do sleep 5; done
trap 'rmdir /tmp/nube-reaper.lock 2>/dev/null' EXIT
# 1) el demo arma y guarda el proyecto (pista, acorde en loop, FX flotante); 2) por página se abre una copia de ese
#    proyecto (REAPER cambia de pestaña al arrancar con un script y esconde la ventana del FX)
run() { /Applications/REAPER.app/Contents/MacOS/REAPER -newinst -nosplash -cfgfile "$RES/reaper.ini" "$1" >"$OUT/reaper.txt" 2>&1 & RP=$!
  sleep 3
  if grep -q "activating running instance" "$OUT/reaper.txt" || ! ps -p $RP >/dev/null; then echo "ABORTADO: no hay REAPER propio"; exit 3; fi; }
stop() { ps -o command= -p $RP 2>/dev/null | grep -q "REAPER -newinst" && kill $RP; sleep 2; }
echo "JS:Nube Synth Cap/cap${PAGES[1]}.jsfx" > "$OUT/fx.txt"; rm -f "$OUT/ui.txt"
run "$PWD/tests/ui_demo.lua"
for i in $(seq 1 30); do [ -f "$OUT/ui.txt" ] && break; sleep 1; done; sleep 1; stop
for pg in $PAGES; do
  sed "s#Nube Synth Cap/cap[0-9].jsfx#Nube Synth Cap/cap$pg.jsfx#" "$OUT/_tab_nube_synth_demo.rpp" > "$OUT/cap/cap$pg.rpp"
  run "$OUT/cap/cap$pg.rpp"; sleep 7
  W=$(swift "$OUT/wins.swift" $RP | grep "Cap$pg" | head -1 | cut -d' ' -f1)
  if [ -n "$W" ]; then screencapture -x -o -l $W "$OUT/cap/pagina$pg.png" && echo "pagina$pg.png"
  else echo "sin ventana del FX (página $pg):"; swift "$OUT/wins.swift" $RP; fi
  stop
done
