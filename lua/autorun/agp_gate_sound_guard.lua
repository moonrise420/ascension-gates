-- Ascension Gates: a gate's opening or closing sound whose file is missing plays the gate's own sound instead.
-- Another addon can swap a Stargate's sounds for files the player does not have (a player's Pegasus gate stayed silent
-- when dialling out: "Failed to load sound junko_enoshima\sga_hd\open_atlantis_hd.mp3"). The event horizon already
-- checks its sounds when it is made (lua/entities/event_horizon/init.lua); this file checks every sound a Stargate or
-- its event horizon plays at the moment it plays, so a sound changed later, a sound changed by another addon's sound
-- hook, or an event horizon file replaced by another addon are caught too. Sounds that exist are never touched.
-- The first time a sound is replaced, the console says which file was missing and what played instead.

AGP = AGP or {}

-- each gate type's own sounds (files in Ascension Gates)
local OWN = {
	stargate_atlantis = { open = "stargate/atlantis/open.mp3", close = "stargate/stargate/eh/eh_usual_close.wav" },
	stargate_sg1 = { open = "stargate/sg1/open.mp3", close = "stargate/stargate/eh/eh_usual_close.wav" },
	stargate_movie = { open = "AlexALX/stargate/movie/open.mp3", close = "AlexALX/stargate/movie/close.mp3" },
	stargate_infinity = { open = "stargate/sg1/open.mp3", close = "stargate/stargate/eh/eh_usual_close.wav" },
	stargate_tollan = { open = "stargate/sg1/open.mp3", close = "stargate/stargate/eh/eh_usual_close.wav" },
	stargate_ori = { open = "stargate/sg1/open.mp3", close = "stargate/stargate/eh/eh_usual_close.wav" },
	stargate_virgo = { open = "stargate/sg1/open.mp3", close = "stargate/stargate/eh/eh_usual_close.wav" },
	stargate_universe = { open = "stargate/universe/gate_open.mp3", close = "stargate/universe/gate_close.mp3" },
	stargate_orlin = { open = "stargate/orlin/orlin_open.wav", close = "stargate/orlin/orlin_close.wav" },
	stargate_supergate = { open = "stargate/supergate/supergate_open.wav", close = "stargate/supergate/supergate_close.wav" },
}
local ANY = { open = "stargate/sg1/open.mp3", close = "stargate/gate_close.mp3" }

local RATES = { [44100] = true, [22050] = true, [11025] = true }
local function wavRateOk(path)   -- the engine plays WAVs only at these rates; any other one is silent
	local fh = file.Open(path, "rb", "GAME")
	if (not fh) then return false end
	local head = fh:Read(math.min(fh:Size(), 256)) or ""
	fh:Close()
	if (head:sub(1, 4) ~= "RIFF" or head:sub(9, 12) ~= "WAVE") then return true end
	local pos = 13
	while (pos + 8 <= #head) do
		local b1, b2, b3, b4 = head:byte(pos + 4, pos + 7)
		local size = b1 + b2 * 256 + b3 * 65536 + b4 * 16777216
		if (head:sub(pos, pos + 3) == "fmt ") then
			local r1, r2, r3, r4 = head:byte(pos + 12, pos + 15)
			if (not r4) then return true end
			return RATES[r1 + r2 * 256 + r3 * 65536 + r4 * 16777216] == true
		end
		pos = pos + 8 + size + (size % 2)
	end
	return true
end

local known = {}
-- true when s names a sound file (mp3/wav/ogg) that is not there or that the engine refuses; sound script names: false
function AGP.GateSoundMissing(s)
	if (not isstring(s) or s == "") then return false end
	local f = string.lower(s):gsub("\\", "/"):gsub("^[%^#@<>%)%(%*!%$?&~%%]+", "")
	if (not (f:find("%.mp3$") or f:find("%.wav$") or f:find("%.ogg$"))) then return false end
	if (known[f] == nil) then
		local path = "sound/" .. f
		known[f] = file.Exists(path, "GAME") and (not f:find("%.wav$") or wavRateOk(path))
	end
	return not known[f]
end

local function gateOf(e)
	if (not IsValid(e)) then return nil end
	local c = e:GetClass()
	if (c == "event_horizon") then
		local g = e:GetParent()
		return IsValid(g) and g or nil
	end
	if (c:sub(1, 9) == "stargate_" and e.IsStargate) then return e end
	return nil
end

local told = {}
AGP.GateSoundFixes = AGP.GateSoundFixes or {}   -- the last replacements (for the console and the tests)
-- t: a sound hook's data table. Puts the gate type's own sound in when t names a missing file; true when it did
local function fix(t)
	local gate = gateOf(t.Entity)
	if (not gate or not AGP.GateSoundMissing(t.SoundName)) then return false end
	local own = OWN[gate:GetClass()] or ANY
	local name = string.lower(t.SoundName)
	local repl = name:find("close", 1, true) and own.close or name:find("open", 1, true) and own.open or nil
	if (not repl or AGP.GateSoundMissing(repl)) then return false end
	if (not told[name]) then
		told[name] = true
		MsgN("[Ascension Gates] Stargate sound \"" .. t.SoundName .. "\" is missing (set by another addon); playing \"" .. repl .. "\" instead.")
	end
	local log = AGP.GateSoundFixes
	log[#log + 1] = { ent = t.Entity, from = t.SoundName, to = repl }
	if (#log > 20) then table.remove(log, 1) end
	t.SoundName = repl
	return true
end
hook.Add("EntityEmitSound", "AGP_GateSoundGuard", function(t)
	if (fix(t)) then return true end
end)
-- the first sound hook that answers ends the round, so another addon's hook that swaps a gate's sound for a missing
-- file would never reach ours: such hooks (named ones) get our check after them. Nothing else of theirs changes.
local wrapped = setmetatable({}, { __mode = "k" })
local function wrapOthers()
	local list = hook.GetTable().EntityEmitSound
	if (not list) then return end
	for name, fn in pairs(list) do
		if (isstring(name) and name ~= "AGP_GateSoundGuard" and isfunction(fn) and not wrapped[fn]) then
			local function checked(t, ...)
				local r = fn(t, ...)
				if (r == true and istable(t)) then fix(t) end
				return r
			end
			wrapped[checked] = true
			hook.Add("EntityEmitSound", name, checked)
		end
	end
end
AGP.GateSoundGuardWrap = wrapOthers
hook.Add("InitPostEntity", "AGP_GateSoundGuardWrap", wrapOthers)
timer.Create("AGP_GateSoundGuardWrap", 5, 0, wrapOthers)

-- once on map start: say in the console when another addon replaced the event horizon itself
if SERVER then
	hook.Add("InitPostEntity", "AGP_GateSoundGuard", function()
		local s = scripted_ents.GetStored("event_horizon")
		if (s and s.t and s.t.AGP_CheckSounds == nil) then
			local info = isfunction(s.t.Initialize) and debug.getinfo(s.t.Initialize, "S")
			MsgN("[Ascension Gates] The Stargate event horizon comes from another addon (" .. tostring(info and info.short_src or "?") ..
				"), not from Ascension Gates. Gate sounds and wormholes may not work as described.")
		end
	end)
end
