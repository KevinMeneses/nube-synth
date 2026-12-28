-- Demo de la interfaz para tests/ui_test.py y tests/captura_ui.py en un REAPER PROPIO (lo abre tests/ui_run.sh con
-- -newinst; nunca el del usuario). Pista con un acorde en loop (fader en -inf), Nube Synth con un preset, ventana flotante.
-- Atiende tests/out/cmd.txt ("N dump" | "N set slider valor" | "N stop" | "N cc numero valor" | "N bend valor") y deja
-- tests/out/dump.txt con los parametros y "done N". cc / bend = por el teclado MIDI virtual, como un controlador.
local ROOT = debug.getinfo(1, "S").source:match("^@(.*)/[^/]*$"); local OUT = ROOT .. "/out"
local P = dofile(ROOT .. "/params_gen.lua")
local function rd(f, d) local h = io.open(OUT .. "/" .. f); if not h then return d end local v = h:read("l"); h:close(); return v or d end
local FX = rd("fx.txt", "JS:Nube Synth/nube_synth.jsfx"); local PRESET = tonumber(rd("ui_preset.txt", "1"))
local n, tr, last = 0, nil, nil
local function set(s, v)
  if P.LOGP[s] then
    local mn, mx, mid = table.unpack(P.LOGP[s]); local sr = (mx - mn) / (mid - mn) - 1; local r = sr * sr
    reaper.TrackFX_SetParamNormalized(tr, 0, s - 1, math.log((v - mn) / (mx - mn) * (r - 1) + 1) / math.log(r))
  else reaper.TrackFX_SetParam(tr, 0, s - 1, v) end
end
local function serve()
  local l = rd("cmd.txt", ""); local id, op, a, b = l:match("^(%d+) (%S+) ?(%S*) ?(%S*)")
  if id and id ~= last then
    last = id; a, b = tonumber(a), tonumber(b)
    if op == "set" then set(a, b)
    elseif op == "stop" then reaper.OnStopButton()
    elseif op == "cc" then reaper.StuffMIDIMessage(0, 0xB0, a, b)
    elseif op == "bend" then reaper.StuffMIDIMessage(0, 0xE0, a % 128, a // 128) end
    local f = io.open(OUT .. "/dump.tmp", "w")
    for p = 0, P.LAST - 1 do
      local _, nm = reaper.TrackFX_GetParamName(tr, 0, p, ""); local _, v = reaper.TrackFX_GetFormattedParamValue(tr, 0, p, "")
      f:write(p + 1, " ", nm, " = ", v, "\n")
    end
    f:write("done ", id, "\n"); f:close(); os.rename(OUT .. "/dump.tmp", OUT .. "/dump.txt")
  end
  reaper.defer(serve)
end
local function go()
  n = n + 1; if n < 60 then reaper.defer(go) return end
  reaper.Main_OnCommand(40859, 0); reaper.SetCurrentBPM(0, 90, false)
  reaper.InsertTrackAtIndex(0, false); tr = reaper.GetTrack(0, 0)
  reaper.SetMediaTrackInfo_Value(tr, "D_VOL", 0)
  local item = reaper.CreateNewMIDIItemInProj(tr, 0, 8, false); local tk = reaper.GetActiveTake(item)
  local q = function(t) return reaper.MIDI_GetPPQPosFromProjTime(tk, t) end
  for _, p in ipairs({57, 60, 64, 67}) do reaper.MIDI_InsertNote(tk, false, false, q(0), q(3.6), 0, p, 100, true) end
  for _, p in ipairs({53, 57, 60, 64}) do reaper.MIDI_InsertNote(tk, false, false, q(4), q(7.6), 0, p, 100, true) end
  reaper.MIDI_Sort(tk)
  local fx = reaper.TrackFX_AddByName(tr, FX, false, -1); reaper.TrackFX_SetParam(tr, fx, 66, PRESET)
  -- entrada MIDI = solo el teclado virtual (62), todos los canales; monitor prendido
  reaper.SetMediaTrackInfo_Value(tr, "I_RECINPUT", 4096 + (62 << 5)); reaper.SetMediaTrackInfo_Value(tr, "I_RECARM", 1)
  reaper.SetMediaTrackInfo_Value(tr, "I_RECMON", 1)
  reaper.TrackFX_Show(tr, fx, 3); reaper.GetSet_LoopTimeRange(true, true, 0, 8, false); reaper.GetSetRepeat(1); reaper.OnPlayButton()
  local f = io.open(OUT .. "/ui.txt", "w"); f:write("done\n"); f:close(); serve()
end
reaper.defer(go)
