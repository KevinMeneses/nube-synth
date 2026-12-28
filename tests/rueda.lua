-- Rueda de modulacion (1.4): la corre tests/rueda.sh en un REAPER propio. "old" = version anterior, "new" = esta (las dos
-- con el azar sembrado). Escribe tests/out/rueda/*.wav y log.txt con el parametro 109 en cada paso.
local ROOT = debug.getinfo(1, "S").source:match("^@(.*)/[^/]*$"); local OUT = ROOT .. "/out/rueda"
local f = io.open(OUT .. "/log.txt", "w")
local function log(...) f:write(table.concat({...}, " "), "\n"); f:flush() end
local OLD, NEW = "JS:Nube Synth Dev/seed_old.jsfx", "JS:Nube Synth Dev/seed_new.jsfx"
local W = 108                                         -- indice del parametro 109
local tr, fx
-- vibrato 40 c (defecto) + ranura 1 Rueda > Corte +30 %, sierra
local P = {[5] = 2, [73] = 7, [74] = 1, [75] = 30}
local function setup(name, params, ccs)
  while reaper.CountTracks(0) > 0 do reaper.DeleteTrack(reaper.GetTrack(0, 0)) end
  reaper.InsertTrackAtIndex(0, false); tr = reaper.GetTrack(0, 0)
  local it = reaper.CreateNewMIDIItemInProj(tr, 0, 2.5, false); local tk = reaper.GetActiveTake(it)
  local q = function(t) return reaper.MIDI_GetPPQPosFromProjTime(tk, t) end
  for _, c in ipairs(ccs or {}) do reaper.MIDI_InsertCC(tk, false, false, q(c[1]), 0xB0, 0, 1, c[2]) end
  reaper.MIDI_InsertNote(tk, false, false, q(0.1), q(1.9), 0, 57, 100, true); reaper.MIDI_Sort(tk)
  fx = reaper.TrackFX_AddByName(tr, name, false, -1)
  for s, v in pairs(params) do reaper.TrackFX_SetParam(tr, fx, s - 1, v) end
end
local function render(name)
  reaper.GetSetProjectInfo(0, "PROJECT_SRATE", 48000, true); reaper.GetSetProjectInfo(0, "PROJECT_SRATE_USE", 1, true)
  reaper.GetSetProjectInfo(0, "RENDER_SETTINGS", 0, true); reaper.GetSetProjectInfo(0, "RENDER_BOUNDSFLAG", 1, true)
  reaper.GetSetProjectInfo(0, "RENDER_SRATE", 48000, true); reaper.GetSetProjectInfo(0, "RENDER_CHANNELS", 2, true)
  reaper.GetSetProjectInfo(0, "RENDER_TAILFLAG", 0, true); reaper.GetSetProjectInfo_String(0, "RENDER_FORMAT", "ZXZhdyAAAQ==", true)
  reaper.GetSetProjectInfo_String(0, "RENDER_FILE", OUT, true); reaper.GetSetProjectInfo_String(0, "RENDER_PATTERN", name, true)
  os.remove(OUT .. "/" .. name .. ".wav"); reaper.Main_OnCommand(42230, 0)
end
local RAMP = {}; for i = 0, 20 do RAMP[#RAMP + 1] = {0.2 + i * 0.05, math.floor(127 * i / 20)} end; RAMP[#RAMP + 1] = {1.5, 76}
local function wheel() return string.format("%.6f", (reaper.TrackFX_GetParam(tr, fx, W))) end
local co = coroutine.create(function()
  for _ = 1, 60 do coroutine.yield() end
  reaper.Main_OnCommand(40859, 0)
  for _, v in ipairs({{"old", OLD}, {"new", NEW}}) do
    setup(v[2], P); render(v[1] .. "_quieta")
    setup(v[2], P, RAMP); render(v[1] .. "_rampa")
    if v[1] == "new" then log("tras_rampa", wheel(), "envolventes", reaper.CountTrackEnvelopes(tr)) end
    setup(v[2], P, {{0, 127}}); render(v[1] .. "_cc127")
  end
  -- posicion puesta sin MIDI (mouse / automatizacion), guardada y reabierta
  setup(NEW, P); reaper.TrackFX_SetParam(tr, fx, W, 100)   -- REAPER redondea al paso de 0.1: 100 % es exacto en los dos
  render("new_puesta"); log("puesta", wheel())
  reaper.Main_SaveProjectEx(0, OUT .. "/guardado.rpp", 0); reaper.Main_openProject("noprompt:" .. OUT .. "/guardado.rpp")
  for _ = 1, 30 do coroutine.yield() end
  tr = reaper.GetTrack(0, 0); fx = 0; log("reabierto", wheel()); render("new_reabierta")
  -- cargar un preset no la mueve
  reaper.TrackFX_SetParam(tr, fx, 66, 40); for _ = 1, 30 do coroutine.yield() end; log("tras_preset", wheel())
  -- el estado que deja la rueda MIDI tambien queda guardado: se mueve por CC, se guarda, se reabre sin el CC
  setup(NEW, P, RAMP); render("_mueve"); reaper.Main_SaveProjectEx(0, OUT .. "/guardado2.rpp", 0)
  reaper.Main_openProject("noprompt:" .. OUT .. "/guardado2.rpp"); for _ = 1, 30 do coroutine.yield() end
  tr = reaper.GetTrack(0, 0); fx = 0; log("midi_reabierto", wheel())
  log("done"); f:close()
end)
local function loop() local ok, e = coroutine.resume(co); if not ok then log("ERROR", e); return end
  if coroutine.status(co) ~= "dead" then reaper.defer(loop) end end
loop()
