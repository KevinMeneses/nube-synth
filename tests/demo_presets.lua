-- Frases para ESCUCHAR presets (tandas de revisión con el usuario): por cada preset de tests/out/demo.txt renderiza
-- una frase musical larga con su cola y la guarda como "NN Nombre.wav" en la carpeta de la primera línea.
-- demo.txt: línea 1 = carpeta de salida; línea 2 = frase por defecto (pad, acorde, keys, arpegio); después una línea por
-- preset: "número [@frase] nombre".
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
  -- keys: cada acorde (2 s) se toca largo, y dos golpes cortos; velocidades distintas
  keys = function()
    local out, t = {}, 0
    for _, ch in ipairs({{45, 60, 64, 67, 71}, {41, 60, 64, 65, 69}, {48, 60, 64, 67, 72}, {43, 59, 62, 67, 71}}) do
      for _, h in ipairs({{0, 0.95, 100}, {1.0, 0.4, 80}, {1.5, 0.45, 92}}) do
        for _, n in ipairs(ch) do out[#out + 1] = {t + h[1], t + h[1] + h[2], n, h[3]} end
      end
      t = t + 2
    end
    return out, t + 3
  end,
  -- melodia de lead en La menor (90 bpm) con notas que se pisan (glide en Legato) y una nota larga al final (vibrato)
  melodia = function()
    local m = {{0.0, 0.6, 76, 105}, {0.667, 0.4, 74, 90}, {1.0, 0.7, 72, 100}, {1.667, 0.4, 69, 88}, {2.0, 1.2, 72, 105},
               {3.1, 0.9, 74, 95}, {4.0, 0.35, 76, 100}, {4.333, 0.35, 79, 110}, {4.667, 0.35, 76, 92}, {5.0, 1.0, 74, 100},
               {5.9, 1.6, 72, 98}, {7.667, 0.3, 69, 90}, {8.0, 1.8, 69, 105}}
    local out = {}
    for _, n in ipairs(m) do out[#out + 1] = {n[1], n[1] + n[2], n[3], n[4]} end
    return out, 12.8
  end,
  -- 808 de trap con slides (notas que se pisan) y una corta
  trap808 = function()
    local m = {{0.0, 1.3, 33, 110}, {1.2, 0.6, 36, 100}, {2.0, 0.3, 33, 95}, {2.333, 1.3, 29, 110}, {3.5, 0.5, 31, 100},
               {4.0, 1.2, 33, 110}, {5.333, 0.25, 33, 90}, {5.667, 0.9, 40, 105}, {6.5, 1.3, 33, 110}}
    local out = {}
    for _, n in ipairs(m) do out[#out + 1] = {n[1], n[1] + n[2], n[3], n[4]} end
    return out, 9.8
  end,
  -- linea de bajo en corcheas (90 bpm), sincopada, dos compases
  linea = function()
    local seq, out, e = {33, 33, 0, 45, 31, 0, 36, 33, 29, 29, 0, 41, 31, 0, 43, 31}, {}, 60 / 90 / 2
    for i, n in ipairs(seq) do
      if n > 0 then out[#out + 1] = {(i - 1) * e, (i - 1) * e + e * 0.85, n, (i % 2 == 1) and 110 or 90} end
    end
    return out, #seq * e + 2.5
  end,
  -- arpegio en corcheas (90 bpm) que sube y baja sobre cada acorde
  arpegio = function()
    local out, t, e = {}, 0, 60 / 90 / 2
    for _, ch in ipairs({{57, 60, 64, 67}, {53, 57, 60, 64}, {55, 60, 64, 67}, {55, 59, 62, 67}}) do
      for i, j in ipairs({1, 2, 3, 4, 3, 2}) do
        out[#out + 1] = {t + (i - 1) * e, t + (i - 1) * e + e * 0.85, ch[j] + 12, (i == 1) and 110 or (i % 2 == 0 and 85 or 98)}
      end
      t = t + 6 * e
    end
    return out, t + 3
  end,
}
local PROJ = TAB.open(OUT, "nube_synth_demo_presets")
reaper.GetSetProjectInfo(PROJ, "PROJECT_SRATE", 48000, true)
reaper.GetSetProjectInfo(PROJ, "PROJECT_SRATE_USE", 1, true)
reaper.SetCurrentBPM(PROJ, 90, false)
reaper.InsertTrackAtIndex(0, false); local tr = reaper.GetTrack(PROJ, 0)
local function make_item(ph)
  while reaper.CountTrackMediaItems(tr) > 0 do reaper.DeleteTrackMediaItem(tr, reaper.GetTrackMediaItem(tr, 0)) end
  local notes, len = PH[ph]()
  local item = reaper.CreateNewMIDIItemInProj(tr, 0, len, false)
  local take = reaper.GetActiveTake(item)
  for _, n in ipairs(notes) do
    reaper.MIDI_InsertNote(take, false, false, reaper.MIDI_GetPPQPosFromProjTime(take, n[1]),
      reaper.MIDI_GetPPQPosFromProjTime(take, n[2]), 0, n[3], n[4], true)
  end
  reaper.MIDI_Sort(take)
end

for k = 3, #lines do
  local idx, ph, nm = lines[k]:match("^(%d+)%s+@(%S+)%s+(.+)$")
  if not idx then idx, nm = lines[k]:match("^(%d+)%s+(.+)$"); ph = PHRASE end
  idx = tonumber(idx)
  make_item(ph)
  while reaper.TrackFX_GetCount(tr) > 0 do reaper.TrackFX_Delete(tr, 0) end
  local fx = reaper.TrackFX_AddByName(tr, FX, false, -1)
  if fx < 0 then log("ERROR no cargó el FX") break end
  reaper.TrackFX_SetParam(tr, fx, P.PRESET - 1, idx)
  local name = string.format("%02d %s", k - 2, nm:gsub("/", "-"))
  reaper.GetSetProjectInfo(PROJ, "RENDER_SETTINGS", 0, true)
  reaper.GetSetProjectInfo(PROJ, "RENDER_BOUNDSFLAG", 1, true)
  reaper.GetSetProjectInfo(PROJ, "RENDER_SRATE", 48000, true)
  reaper.GetSetProjectInfo(PROJ, "RENDER_CHANNELS", 2, true)
  reaper.GetSetProjectInfo(PROJ, "RENDER_TAILFLAG", 0, true)
  reaper.GetSetProjectInfo_String(PROJ, "RENDER_FILE", DIR, true)
  reaper.GetSetProjectInfo_String(PROJ, "RENDER_PATTERN", name, true)
  os.remove(DIR .. "/" .. name .. ".wav")
  reaper.SelectProjectInstance(PROJ); reaper.Main_OnCommand(42230, 0)
  log("render", idx, ph, name)
end
TAB.close()
log("done")
logf:close()
