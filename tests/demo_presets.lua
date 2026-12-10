-- Frases para ESCUCHAR presets (tandas de revisión con el usuario): por cada preset de tests/out/demo.txt renderiza
-- una frase musical larga con su cola y la guarda como "NN Nombre.wav" en la carpeta de la primera línea.
-- demo.txt: línea 1 = carpeta de salida; línea 2 = frase (pad, acorde, bajo, lead); después un número de preset por línea.
-- Correr con REAPER -newinst (tests/reaper_propio.sh de ClaudeBeats), nunca en el REAPER del usuario.
local ROOT = debug.getinfo(1, "S").source:match("^@(.*)/[^/]*$")
local OUT = ROOT .. "/out"
local P = dofile(ROOT .. "/params_gen.lua")
local TAB = dofile(ROOT .. "/tab.lua")
local FX = TAB.fx(OUT)
local logf = io.open(OUT .. "/demo_log.txt", "w")
local function log(...) local t = {} for _, v in ipairs({...}) do t[#t + 1] = tostring(v) end logf:write(table.concat(t, " "), "\n") logf:flush() end

local lines = {}
for l in io.lines(OUT .. "/demo.txt") do if l ~= "" then lines[#lines + 1] = l end end
local DIR, PHRASE = lines[1], lines[2]
os.execute('mkdir -p "' .. DIR .. '"')

-- frases (segundos): Am7 - Fmaj7 - C - G para pads; las otras para más adelante
local function chords(seq, dur, vel)
  local t, out = 0, {}
  for _, ch in ipairs(seq) do for _, n in ipairs(ch) do out[#out + 1] = {t, t + dur - 0.05, n, vel} end t = t + dur end
  return out, t
end
local PH = {
  pad = function() local n, t = chords({{57, 60, 64, 67}, {53, 57, 60, 64}, {55, 60, 64, 67}, {55, 59, 62, 67}}, 2.5, 90); return n, t + 4 end,
  acorde = function() local n, t = chords({{57, 60, 64}, {53, 57, 60}, {55, 60, 64}, {55, 59, 62}}, 1.0, 100); return n, t + 2.5 end,
}
local NOTES, LEN = PH[PHRASE]()

local PROJ = TAB.open(OUT, "nube_synth_demo_presets")
reaper.GetSetProjectInfo(PROJ, "PROJECT_SRATE", 48000, true)
reaper.GetSetProjectInfo(PROJ, "PROJECT_SRATE_USE", 1, true)
reaper.SetCurrentBPM(PROJ, 90, false)
reaper.InsertTrackAtIndex(0, false); local tr = reaper.GetTrack(PROJ, 0)
local item = reaper.CreateNewMIDIItemInProj(tr, 0, LEN, false)
local take = reaper.GetActiveTake(item)
for _, n in ipairs(NOTES) do
  reaper.MIDI_InsertNote(take, false, false, reaper.MIDI_GetPPQPosFromProjTime(take, n[1]),
    reaper.MIDI_GetPPQPosFromProjTime(take, n[2]), 0, n[3], n[4], true)
end
reaper.MIDI_Sort(take)

for k = 3, #lines do
  local idx = tonumber(lines[k]:match("^(%d+)"))
  while reaper.TrackFX_GetCount(tr) > 0 do reaper.TrackFX_Delete(tr, 0) end
  local fx = reaper.TrackFX_AddByName(tr, FX, false, -1)
  if fx < 0 then log("ERROR no cargó el FX") break end
  reaper.TrackFX_SetParam(tr, fx, P.PRESET - 1, idx)
  local name = string.format("%02d %s", k - 2, (lines[k]:match("^%d+%s+(.+)$") or ("preset " .. idx)))
  reaper.GetSetProjectInfo(PROJ, "RENDER_SETTINGS", 0, true)
  reaper.GetSetProjectInfo(PROJ, "RENDER_BOUNDSFLAG", 1, true)
  reaper.GetSetProjectInfo(PROJ, "RENDER_SRATE", 48000, true)
  reaper.GetSetProjectInfo(PROJ, "RENDER_CHANNELS", 2, true)
  reaper.GetSetProjectInfo(PROJ, "RENDER_TAILFLAG", 0, true)
  reaper.GetSetProjectInfo_String(PROJ, "RENDER_FILE", DIR, true)
  reaper.GetSetProjectInfo_String(PROJ, "RENDER_PATTERN", name, true)
  os.remove(DIR .. "/" .. name .. ".wav")
  reaper.SelectProjectInstance(PROJ); reaper.Main_OnCommand(42230, 0)
  log("render", idx, name)
end
TAB.close()
log("done")
logf:close()
