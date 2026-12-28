"""Verifica los renders de tests/rueda.sh."""
import pathlib, sys, numpy as np, soundfile as sf
D = pathlib.Path(__file__).parent / "out/rueda"; bad = 0
rd = lambda n: sf.read(D / f"{n}.wav", always_2d=True)[0]
def ok(name, c, got): 
    global bad; bad += not c; print("OK " if c else "MAL", name, got)
def null(a, b, lim, name):
    x, y = rd(a), rd(b); d = 20 * np.log10(np.abs(x - y).max() + 1e-20); ok(name, len(x) == len(y) and np.abs(x).max() > 0.01 and d <= lim, f"{d:.1f} dB")
L = {l.split()[0]: l.split()[1:] for l in (D / "log.txt").read_text().splitlines()}
W = 100 * 76 / 127
null("old_quieta", "new_quieta", -390, "sin rueda = version anterior, identico")
null("old_rampa", "new_rampa", -390, "CC1 grabado = version anterior, identico")
null("old_cc127", "new_cc127", -390, "CC1 fijo = version anterior, identico")
null("old_cc127", "new_puesta", -140, "posicion puesta sin MIDI = CC1 en el mismo punto")
null("new_puesta", "new_reabierta", -100, "guardar y reabrir conserva el sonido")
x, y = rd("new_quieta"), rd("new_cc127"); ok("(la rueda si cambia el sonido)", np.abs(x - y).max() > 0.01, f"{np.abs(x - y).max():.2f}")
for k, w in (("tras_rampa", W), ("puesta", 100), ("reabierto", 100), ("tras_preset", 100), ("midi_reabierto", W)):
    ok(f"posicion {k}", abs(float(L[k][0]) - w) < 0.01, f"{L[k][0]} (esperado {w:.4f})")
ok("la rueda MIDI no crea automatizacion", L["tras_rampa"][2] == "0", L["tras_rampa"][2])
print("FALLAS:", bad); sys.exit(bad > 0)
