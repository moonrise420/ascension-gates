--[[
	Ascension Gates: players whom enemies (NPCs) do not see. Several devices hide somebody: the Sodan cloak, Merlin's device, the crystal
	skull, a cloaked puddle jumper. Each one used to switch the game's "notarget" on and off by itself, so the end of one ended all of them,
	and any parked jumper switched it off for everybody on the map, all the time.
	  AGP.Hide(ply, why, on)    why = the device's own name; the player is seen again when the last reason is gone
	  AGP.HideEnd(why)          this reason ends for everybody (the device is gone)
	What the player had before (an admin's own notarget) comes back at the end.
]]
AGP = AGP or {}
local hidden = {}   -- player -> { before, why = { [name] = true } }

function AGP.Hide(ply, why, on)
	if (not IsValid(ply)) then return end
	local h = hidden[ply]
	if (on) then
		if (not h) then h = { before = ply:IsFlagSet(FL_NOTARGET), why = {} } hidden[ply] = h end
		h.why[why] = true
		if (not ply:IsFlagSet(FL_NOTARGET)) then ply:SetNoTarget(true) end
	elseif (h and h.why[why]) then
		h.why[why] = nil
		if (next(h.why) == nil) then hidden[ply] = nil ply:SetNoTarget(h.before) end
	end
end

function AGP.HideEnd(why)
	for ply in pairs(hidden) do if (IsValid(ply)) then AGP.Hide(ply, why, false) else hidden[ply] = nil end end
end

local function died(ply)
	local h = hidden[ply]
	if (h) then hidden[ply] = nil ply:SetNoTarget(h.before) end
end
hook.Add("PlayerDeath", "AGP.Hidden", died)
hook.Add("PlayerSilentDeath", "AGP.Hidden", died)
-- getting out of a ship or a wormhole is the same life, but the game's Spawn() clears the flag
hook.Add("PlayerSpawn", "AGP.Hidden", function(ply)
	if (not hidden[ply]) then return end
	timer.Simple(0, function() if (IsValid(ply) and hidden[ply] and not ply:IsFlagSet(FL_NOTARGET)) then ply:SetNoTarget(true) end end)
end)
hook.Add("PlayerDisconnected", "AGP.Hidden", function(ply) hidden[ply] = nil end)
