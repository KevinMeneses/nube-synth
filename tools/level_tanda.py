"""Nivel de una tanda de presets nuevos a partir de sus frases de escucha (demos/tandaN): cada preset contra la REF 1.2
de su misma frase. Uso: python tools/level_tanda.py demos/tandaN [--aplicar] [--lineal]. Necesita numpy, soundfile, ffmpeg."""
# nivela los presets de una tanda contra la referencia 1.2 de su misma frase (REF keys / REF arpegio), pico <= -3 dBFS
# uso: nivel2.py carpeta [--aplicar] [--lineal]   (--lineal: ajuste exacto sobre el archivo, sin recorte)
import soundfile as sf, numpy as np, subprocess, re, pathlib, json, sys
ROOT=pathlib.Path.home()/"Music/NubeSynth/.claude/worktrees/motor"
D=pathlib.Path(sys.argv[1]); apply="--aplicar" in sys.argv; lin="--lineal" in sys.argv
LV=ROOT/"src/preset_levels.json"; tr=json.loads(LV.read_text())
def lufs(p):
    r=subprocess.run(["ffmpeg","-nostats","-i",str(p),"-af","ebur128","-f","null","-"],capture_output=True,text=True).stderr
    return float(re.findall(r"I:\s+(-?[\d.]+) LUFS",r)[-1])
files=sorted(D.glob("*.wav")); ref={}
for p in files:                       # REF por tipo (primera palabra del nombre: Keys, Pluck, Lead...); con varias, el promedio
    if "REF" in p.stem: ref.setdefault(p.stem.split(" - ", 1)[1].split(" ")[0], []).append(lufs(p))
ref={k: sum(v) / len(v) for k, v in ref.items()}
print("referencias", ref)
for p in files:
    nm=p.stem[3:]
    if nm.startswith("REF"): continue
    x,sr=sf.read(p); L=lufs(p); pk=20*np.log10(np.abs(x).max()+1e-12)
    d=min(ref[nm.split(" ")[0]]-L,-3-pk); clip=pk>-0.05
    if clip: d-=2
    d=round(d,1)
    print(f"{nm[:36]:36s} {L:6.1f} LUFS pk {pk:+5.1f} ajuste {d:+5.1f}{' (recortaba)' if clip else ''}")
    key=re.sub(r"(\d)-(\d)", r"\1/\2", nm)                 # el archivo cambia "/" por "-" (1/8T -> 1-8T)
    if apply and abs(d)>0.2:
        tr[key]=round(tr.get(key,0)+d,1)
        if lin: sf.write(p, x*10**(d/20), sr, subtype=sf.info(p).subtype)
if apply: LV.write_text(json.dumps(tr,indent=1,ensure_ascii=False)+"\n")
