--[[
	Ascension Gates: out of phase (after "Crystal Skull"). Whoever looks into the crystal skull for too long is still there, but nobody
	sees or hears him, and he goes through people and doors. He cannot touch, use, shoot or build anything, and nothing can hurt him.
	  AGP.PhaseOut(ply, by)   he goes (by = the skull)
	  AGP.PhaseBack(ply)      he comes back
	Ways back: look into a crystal skull again, step into the field of an anti-phase device, die, or wait (agp_skull_time seconds,
	0 = no limit); when the last skull is gone he comes back at once.
	Who has been out of phase before sees others who are: as pale ghosts.
]]
AddCSLuaFile()
AGP = AGP or {}

local KEY, KNOWS = "AGPPhased", "AGPPhaseKnows"
function AGP.IsPhased(e) return IsValid(e) and e:IsPlayer() and e:GetNWBool(KEY, false) end

-- what he goes through: people and doors, never the floor he stands on
local DOORS = { prop_door_rotating = true, func_door = true, func_door_rotating = true, cap_doors = true, cap_doors_frame = true, stargate_iris = true, agp_earth_door = true }
hook.Add("ShouldCollide", "AGP.Phased", function(a, b)
	local p, o
	if (a:IsPlayer() and a:GetNWBool(KEY, false)) then p, o = a, b elseif (b:IsPlayer() and b:GetNWBool(KEY, false)) then p, o = b, a end
	if (p and (o:IsPlayer() or o:IsNPC() or o:IsNextBot() or DOORS[o:GetClass()])) then return false end
end)

-- no attack, no use, no reload: his hands go through everything
hook.Add("StartCommand", "AGP.Phased", function(ply, cmd)
	if (ply:GetNWBool(KEY, false)) then cmd:RemoveKey(IN_ATTACK) cmd:RemoveKey(IN_ATTACK2) cmd:RemoveKey(IN_RELOAD) cmd:RemoveKey(IN_USE) end
end)
hook.Add("PlayerSwitchWeapon", "AGP.Phased", function(ply, _, new) if (ply:GetNWBool(KEY, false) and IsValid(new)) then return true end end)
for _, h in ipairs({ "PhysgunPickup", "GravGunPickupAllowed", "GravGunPunt", "PlayerUse", "CanTool", "CanProperty", "CanPlayerEnterVehicle" }) do
	hook.Add(h, "AGP.Phased", function(ply) if (IsValid(ply) and ply:GetNWBool(KEY, false)) then return false end end)
end

if SERVER then
	local cvTime = CreateConVar("agp_skull_time", "300", FCVAR_ARCHIVE, "Crystal skull: after so many seconds out of phase a player comes back by himself (0 = only by the skull, an anti-phase device or death)", 0, 3600)
	util.AddNetworkString("AGP.Phased")
	local out = {}   -- player -> { till, weapon, notarget, by }

	for _, h in ipairs({ "PlayerCanPickupWeapon", "PlayerCanPickupItem", "AllowPlayerPickup", "PlayerSpawnProp", "PlayerSpawnSENT", "PlayerSpawnSWEP", "PlayerGiveSWEP", "PlayerSpawnNPC", "PlayerSpawnVehicle", "PlayerSpawnRagdoll", "PlayerSpawnEffect" }) do
		hook.Add(h, "AGP.Phased", function(ply) if (IsValid(ply) and ply:GetNWBool(KEY, false)) then return false end end)
	end
	-- (what falls out of the map must still die)
	hook.Add("EntityTakeDamage", "AGP.Phased", function(e, d)
		local a = d:GetAttacker()
		local pit = IsValid(a) and a:GetClass() == "trigger_hurt"   -- (a pit of the map kills him too: see falls())
		if (e:IsPlayer() and e:GetNWBool(KEY, false) and d:GetDamage() < (pit and 90 or 5000)) then return true end
		if (IsValid(a) and a:IsPlayer() and a:GetNWBool(KEY, false) and a ~= e) then return true end
	end)
	hook.Add("PlayerFootstep", "AGP.Phased", function(ply) if (ply:GetNWBool(KEY, false)) then return true end end)
	hook.Add("PlayerSpray", "AGP.Phased", function(ply) if (ply:GetNWBool(KEY, false)) then return true end end)

	local function flash(ply)
		net.Start("AGP.Phased") net.WriteEntity(ply) net.Broadcast()
	end

	local function thin(ply)
		ply:SetActiveWeapon(NULL)
		AGP.Hide(ply, "phased", true)
		ply:DrawShadow(false)
		ply:SetNotSolid(true)   -- (shots, beams and the light of devices go through him)
		ply:SetCustomCollisionCheck(true)
		ply:CollisionRulesChanged()
	end

	function AGP.PhaseOut(ply, by)
		if (not IsValid(ply) or not ply:IsPlayer() or not ply:Alive() or ply.Stunned or ply:GetNWBool(KEY, false)) then return false end
		if (hook.Run("AGP.PhaseOut", ply, by) == false) then return false end
		if (ply:InVehicle()) then ply:ExitVehicle() end
		ply:DropObject()
		local t = cvTime:GetFloat()
		local w = ply:GetActiveWeapon()
		out[ply] = { till = t > 0 and CurTime() + t or nil, weapon = IsValid(w) and w:GetClass() or nil, shadow = true, by = by }
		ply:SetNWFloat("AGPPhasedTill", out[ply].till or 0)
		flash(ply)
		ply:SetNWBool(KEY, true)
		ply:SetNWBool(KNOWS, true)
		ply.AGPCustomCheck = ply:GetCustomCollisionCheck()
		thin(ply)
		return true
	end

	-- is he inside somebody or a door now? then the nearest free place beside it
	local function unstick(ply)
		local mn, mx = ply:GetHull()
		local function free(p) local tr = util.TraceHull({ start = p, endpos = p, mins = mn, maxs = mx, filter = ply, mask = MASK_PLAYERSOLID }) return not tr.StartSolid and not tr.Hit and util.IsInWorld(p + Vector(0, 0, 4)) end
		local at = ply:GetPos()
		if (free(at)) then return end
		for r = 24, 168, 24 do for a = 0, 330, 30 do for _, z in ipairs({ 0, 12 }) do
			local p = at + Angle(0, a, 0):Forward() * r + Vector(0, 0, z)
			if (free(p) and not util.TraceLine({ start = at + Vector(0, 0, 40), endpos = p + Vector(0, 0, 40), mask = MASK_SOLID_BRUSHONLY }).Hit) then ply:SetPos(p) return end
		end end end
	end

	AGP.PhaseUnstick = unstick   -- (Merlin's device uses it too)

	function AGP.PhaseBack(ply, quiet)
		local o = out[ply]
		out[ply] = nil
		if (not IsValid(ply) or not ply:GetNWBool(KEY, false)) then return false end
		ply:SetNWBool(KEY, false)
		ply:SetNWFloat("AGPPhasedTill", 0)
		ply:SetNotSolid(false)
		AGP.Hide(ply, "phased", false)
		ply:DrawShadow(true)
		ply:SetCustomCollisionCheck(ply.AGPCustomCheck == true)
		ply:CollisionRulesChanged()
		if (ply:Alive()) then
			unstick(ply)
			if (o and o.weapon and ply:HasWeapon(o.weapon)) then ply:SelectWeapon(o.weapon) end
			flash(ply)
			if (not quiet) then
				ply:EmitSound("agp/wishes/skull_back_series.wav", 75, 100)
				if (AGP.SayAs) then AGP.SayAs(ply, "center", "agp_phased_back", "You are back.") end
			end
		end
		return true
	end

	local function back(ply) AGP.PhaseBack(ply, true) end
	hook.Add("PlayerDeath", "AGP.Phased", back)
	hook.Add("PlayerSilentDeath", "AGP.Phased", back)
	hook.Add("PlayerSpawn", "AGP.Phased", function(ply)
		if (not ply.AGPShipLeaving) then back(ply) return end   -- (out of a wormhole or a ship: the same life goes on)
		timer.Simple(0.1, function() if (IsValid(ply) and out[ply] and ply:GetNWBool(KEY, false)) then thin(ply) end end)
	end)
	hook.Add("PlayerDisconnected", "AGP.Phased", function(ply) out[ply] = nil end)

	-- not solid means that no gate notices him: he is handed to the wormhole he walks into
	local function gates(ply)
		for _, h in ipairs(ents.FindInSphere(ply:WorldSpaceCenter(), 160)) do
			if (h:GetClass() == "event_horizon" and h.IsOpen and h:IsOpen()) then
				local l = h:WorldToLocal(ply:WorldSpaceCenter())
				local was = ply.AGPPhaseSide
				ply.AGPPhaseSide = { h, l.x }
				if (was and was[1] == h and was[2] * l.x <= 0 and was[2] ~= 0 and l:Length() < 110 and h.StartTouch) then
					ply.AGPPhaseSide = nil
					ply:SetNotSolid(false)
					h:StartTouch(ply)
					timer.Simple(0.3, function() if (IsValid(ply) and ply:GetNWBool(KEY, false)) then ply:SetNotSolid(true) end end)
				end
				return
			end
		end
		ply.AGPPhaseSide = nil
	end

	-- the same for the map's own pits and teleports: solid for a moment, so that they notice him
	local function falls(ply)
		local at = ply:WorldSpaceCenter()
		for _, c in ipairs({ "trigger_hurt", "trigger_teleport" }) do
			for _, t in ipairs(ents.FindByClass(c)) do
				local lo, hi = t:WorldSpaceAABB()
				if (at:WithinAABox(lo, hi)) then
					ply:SetNotSolid(false)
					timer.Simple(0.12, function() if (IsValid(ply) and ply:GetNWBool(KEY, false)) then ply:SetNotSolid(true) end end)
					return
				end
			end
		end
	end

	local slow = 0
	hook.Add("Think", "AGP.Phased", function()
		if (not next(out)) then return end
		local now = CurTime()
		for ply in pairs(out) do if (IsValid(ply)) then gates(ply) else out[ply] = nil end end
		if (now < slow) then return end
		slow = now + 0.25
		local skull = IsValid(ents.FindByClass("agp_crystal_skull")[1])
		for ply, o in pairs(out) do
			local home = o.till and now >= o.till or not skull
			if (not home) then
				for _, e in ipairs(ents.FindByClass("agp_anti_phase")) do
					local r = e.PhaseRadius or 600
					if (e.GetOn and e:GetOn() and e:GetPos():DistToSqr(ply:GetPos()) <= r * r) then home = true break end
				end
			end
			if (home) then AGP.PhaseBack(ply)
			else
				if (IsValid(ply:GetActiveWeapon())) then ply:SetActiveWeapon(NULL) end
				falls(ply)
			end
		end
	end)
	return
end

-- ------------------------------------------------------------------------------------------------------------ client
local STREAK = Material("effects/spark")

-- can I see him? (a ghost, for those who know the skull)
local function ghostFor(ply) local me = LocalPlayer() return me:GetNWBool(KNOWS, false) end

-- on his own game too he goes through people and doors: the server does not send this flag (on a server he jerked at every door)
local checkWas, checked
hook.Add("Think", "AGP.PhasedCollide", function()
	local me = LocalPlayer()
	if (not IsValid(me)) then return end
	if (me:GetNWBool(KEY, false)) then
		if (not checked) then checked, checkWas = true, me:GetCustomCollisionCheck() end
		if (not me:GetCustomCollisionCheck()) then me:SetCustomCollisionCheck(true) me:CollisionRulesChanged() end
	elseif (checked) then
		checked = nil
		me:SetCustomCollisionCheck(checkWas == true) me:CollisionRulesChanged()
	end
end)

local ghost = false
hook.Add("PrePlayerDraw", "AGP.Phased", function(ply)
	if (not ply:GetNWBool(KEY, false)) then return end
	if (ply ~= LocalPlayer() and not ghostFor(ply)) then return true end
	-- (cloaked as well: whoever hides him next would leave the pale colour on everything drawn after him)
	if (ply ~= LocalPlayer() and (ply:GetNWBool("pCloaked", false) or ply:GetNWBool("ArthurCloaked", false))) then return end
	ghost = true
	render.SetBlend(ply == LocalPlayer() and 0.45 or 0.28)
	render.SetColorModulation(0.75, 0.88, 1)
end)
hook.Add("PostPlayerDraw", "AGP.Phased", function() if (ghost) then ghost = false render.SetBlend(1) render.SetColorModulation(1, 1, 1) end end)
hook.Add("HUDDrawTargetID", "AGP.Phased", function()
	local tr = LocalPlayer():GetEyeTrace()
	if (IsValid(tr.Entity) and AGP.IsPhased(tr.Entity)) then return false end
end)

local on, flare = 0, nil
hook.Add("RenderScreenspaceEffects", "AGP.Phased", function()
	local me = LocalPlayer()
	on = math.Approach(on, me:GetNWBool(KEY, false) and 1 or 0, RealFrameTime() * 1.2)
	if (on > 0) then
		DrawColorModify({
			["$pp_colour_addr"] = 0, ["$pp_colour_addg"] = 0.012 * on, ["$pp_colour_addb"] = 0.03 * on, ["$pp_colour_brightness"] = -0.02 * on,
			["$pp_colour_contrast"] = 1 + 0.06 * on, ["$pp_colour_colour"] = 1 - 0.62 * on, ["$pp_colour_mulr"] = 0, ["$pp_colour_mulg"] = 0, ["$pp_colour_mulb"] = 0 })
	end
	if (flare) then
		local k = 1 - (CurTime() - flare) / 1.4
		if (k <= 0) then flare = nil else surface.SetDrawColor(255, 236, 190, 235 * k * k) surface.DrawRect(0, 0, ScrW(), ScrH()) end
	end
end)

hook.Add("HUDPaint", "AGP.Phased", function()
	local me = LocalPlayer()
	if (not me:GetNWBool(KEY, false) or not me:Alive()) then return end
	local till = me:GetNWFloat("AGPPhasedTill", 0)
	local text = AGP.L("agp_phased_hud", "Out of phase: nobody sees you. Look into the crystal skull again to come back.")
	local y = ScrH() - 96
	draw.SimpleTextOutlined(text, "DermaLarge", ScrW() / 2, y, Color(200, 228, 255, 235), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 1, Color(0, 0, 0, 190))
	if (till > 0) then
		local s = math.max(0, math.ceil(till - CurTime()))
		draw.SimpleTextOutlined(string.format("%d:%02d", math.floor(s / 60), s % 60), "DermaLarge", ScrW() / 2, y + 30, Color(255, 232, 170, 235), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 1, Color(0, 0, 0, 190))
	end
end)

net.Receive("AGP.Phased", function()
	local ply = net.ReadEntity()
	if (not IsValid(ply)) then return end
	if (ply == LocalPlayer()) then flare = CurTime() end
	local at = ply:WorldSpaceCenter()
	local em = ParticleEmitter(at)
	if (em) then
		for _ = 1, 46 do
			local dir = VectorRand()
			local p = em:Add(STREAK, at + dir * 14 + Vector(0, 0, math.Rand(-28, 28)))
			if (p) then
				p:SetVelocity(dir * math.Rand(60, 240)) p:SetDieTime(math.Rand(0.4, 1)) p:SetStartAlpha(255) p:SetEndAlpha(0)
				p:SetStartSize(math.Rand(1, 3)) p:SetEndSize(0) p:SetStartLength(math.Rand(8, 22)) p:SetEndLength(2) p:SetColor(255, 224, 150) p:SetAirResistance(90)
			end
		end
		em:Finish()
	end
	local d = DynamicLight(ply:EntIndex())
	if (d) then d.pos = at d.r, d.g, d.b = 255, 226, 160 d.brightness = 4 d.size = 300 d.decay = 500 d.dietime = CurTime() + 0.8 end
end)
