"""Capturas de la rueda sin usar el mouse: tests/ui_run.sh captura_ui.py -> tests/out/rueda_*.png"""
import sys, os, time
sys.path.insert(0, os.path.dirname(__file__))
from ui import *
front(); shot(OUT / "rueda_0.png")
cmd("cc", 1, 80); cmd("bend", 12288); time.sleep(0.5); r = dump(); print([l for l in r.splitlines() if l.startswith("109")]); shot(OUT / "rueda_1.png")
for s, v in ((76, 7), (77, 1), (78, 30), (79, 7), (80, 7), (81, -20)): cmd("set", s, v)
cmd("bend", 8192); time.sleep(0.5); shot(OUT / "rueda_2.png")
for s in (56, 78, 81): cmd("set", s, 0)
cmd("set", 109, 35); time.sleep(0.5); shot(OUT / "rueda_3.png")
