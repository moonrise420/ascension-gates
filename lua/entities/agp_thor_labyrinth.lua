--[[
	The labyrinth of Thor's Hammer - Ascension Gates' own code and models, after the series (the caves of Cimmeria): whoever the
	obelisk (agp_thors_hammer) judges arrives in its hall. The only way out leads under the hammer: there the symbiote dies, and the
	daylight behind it takes him back to the obelisk. A Goa'uld NPC is freed as he arrives: an SG team member stands there.
	One for the whole map, in a free place of it; built when it is first needed, gone with the last obelisk.
]]
ENT.Type = "anim"
ENT.Base = "base_anim"
ENT.PrintName = "Labyrinth of Thor's Hammer"
ENT.Author = "Ascension Gates"
ENT.Spawnable = false
ENT.DoNotDuplicate = true
ENT.NotTeleportable = true

--@NUMBERS (from the models' notes)
local MINS, MAXS = Vector(-680, -746, -36), Vector(1926, 1130, 340)
local ROOMS = { "lab_hall", "lab_cave_west", "lab_mine", "lab_cave_east", "lab_exit" }
local ARRIVE, ARRIVE_YAW = Vector(-330, 0, 0), 0
local ARCH, ARCH_YAW = Vector(1650, 300, 0), 0
local OUT_MIN, OUT_MAX = Vector(1838, 200, -10), Vector(1900, 400, 170)      -- the daylight
local LAMPS = {   -- { place, r, g, b, reach }
	{ Vector(195, 296, 208), 255, 193, 112, 340 },
	{ Vector(40, -296, 208), 255, 193, 112, 340 },
	{ Vector(-270, 296, 208), 255, 193, 112, 340 },
	{ Vector(-240, -296, 208), 255, 193, 112, 340 },
	{ Vector(396, 110, 208), 255, 193, 112, 340 },
	{ Vector(396, -110, 208), 255, 193, 112, 340 },
	{ Vector(-396, 125, 208), 255, 193, 112, 340 },
	{ Vector(-396, -125, 208), 255, 193, 112, 340 },
	{ Vector(1392, 458, 196), 255, 193, 112, 320 },
	{ Vector(1404, 142, 196), 255, 193, 112, 320 },
	{ Vector(1200, 300, 196), 255, 193, 112, 320 },
	{ Vector(62, -326, 58), 255, 117, 35, 220 },
	{ Vector(-6, -326, 58), 255, 117, 35, 220 },
	{ Vector(1618, 468, 58), 255, 117, 35, 220 },
	{ Vector(1618, 132, 58), 255, 117, 35, 220 },
	{ Vector(-72, 451, 76), 255, 117, 35, 300 },
	{ Vector(-127, 761, 76), 255, 117, 35, 300 },
	{ Vector(-236, 876, 76), 255, 117, 35, 300 },
	{ Vector(256, -498, 76), 255, 117, 35, 300 },
	{ Vector(815, -430, 76), 255, 117, 35, 300 },
	{ Vector(972, 262, 76), 255, 117, 35, 300 },
	{ Vector(1722, 408, 76), 255, 117, 35, 300 },
	{ Vector(-470, 915, 200), 33, 76, 255, 260 },
	{ Vector(-560, 1010, 150), 33, 76, 255, 260 },
	{ Vector(26, 640, 112), 33, 76, 255, 260 },
	{ Vector(452, -700, 96), 33, 76, 255, 260 },
	{ Vector(806, -330, 96), 33, 76, 255, 260 },
	{ Vector(770, 14, 108), 33, 76, 255, 260 },
	{ Vector(600, 0, 108), 33, 76, 255, 260 },
	{ Vector(872, 420, 104), 33, 76, 255, 260 },
	{ Vector(1050, 300, 108), 33, 76, 255, 260 },
	{ Vector(640, -655, 92), 33, 76, 255, 260 },
	{ Vector(772, -150, 92), 33, 76, 255, 260 },
	{ Vector(205, -480, 92), 33, 76, 255, 260 },
	{ Vector(1850, 300, 90), 198, 224, 255, 320 },
}
--@END
local HOME_AFTER = 30   -- a freed NPC goes back when no player has been in here that long

function ENT:AGPInside(p) return self:WorldToLocal(p):WithinAABox(MINS, MAXS) end

if SERVER then
	AddCSLuaFile()

	AGP = AGP or {}
	local on = CreateConVar("agp_hammer_labyrinth", "1", { FCVAR_ARCHIVE, FCVAR_NOTIFY }, "Thor's Hammer sends a Goa'uld into its labyrinth (0 = only to a way out placed by hand).", 0, 1)

	-- the map's labyrinth (built when there is none yet); nil when it is switched off or the map has no room for it
	local nextTry = 0
	function AGP.ThorLabyrinth(build)
		if (not on:GetBool()) then return end
		local it = ents.FindByClass("agp_thor_labyrinth")[1]
		if (IsValid(it) or not build or CurTime() < nextTry) then return IsValid(it) and it or nil end
		if (not (AGP.Interior and AGP.Interior.FindSpot) or not util.IsValidModel("models/agp/wishes/" .. ROOMS[1] .. ".mdl")) then return end
		local spot = AGP.Interior.FindSpot(MINS, MAXS)
		if (not spot) then nextTry = CurTime() + 60 return end
		it = ents.Create("agp_thor_labyrinth")
		if (not IsValid(it)) then return end
		it:SetPos(spot)
		it:Spawn()
		it:Activate()
		return it
	end
	hook.Add("PostCleanupMap", "AGP.ThorLabyrinth", function() nextTry = 0 end)

	local function add(self, e, pos, yaw)
		e:SetPos(self:LocalToWorld(pos))
		e:SetAngles(Angle(0, yaw, 0))
		e.DoNotDuplicate, e.NoDissolve, e.AGPLab = true, true, self
		e:Spawn()
		e:Activate()
		e:SetNWEntity("AGPLab", self)
		local ph = e:GetPhysicsObject()
		if (IsValid(ph)) then ph:EnableMotion(false) end
		e.PhysgunPickup = function() return false end
		e.CanTool = function() return false end
		e.CanProperty = function() return false end
		self:DeleteOnRemove(e)
		self.Parts[#self.Parts + 1] = e
		return e
	end

	function ENT:Initialize()
		self:SetModel("models/hunter/blocks/cube025x025x025.mdl")   -- (never seen)
		self:SetNoDraw(false)
		self:DrawShadow(false)
		self:SetSolid(SOLID_NONE)
		self:SetMoveType(MOVETYPE_NONE)
		self.Parts, self.Guests, self.Shown = {}, {}, {}
		for _, name in ipairs(ROOMS) do
			local e = ents.Create("agp_hatak_prop")
			if (IsValid(e)) then
				e.PropModel = "models/agp/wishes/" .. name .. ".mdl"
				add(self, e, vector_origin, 0)
			end
		end
		local a = ents.Create("agp_thors_hammer_arch")
		if (IsValid(a)) then self.Arch = add(self, a, ARCH, ARCH_YAW) end
		if (AGP.LS and AGP.LS.Interiors) then
			local me = self
			table.insert(AGP.LS.Interiors, { ent = self,
				contains = function(p) return IsValid(me) and me:AGPInside(p) end, outside = function() end,
				inside = function() if (IsValid(me)) then return { name = "Cimmeria", breathable = true, gravity = 1, temp = 285, space = false, interior = me } end end })
		end
	end
	function ENT:PhysgunPickup() return false end
	function ENT:CanTool() return false end
	function ENT:CanProperty() return false end

	-- only somebody in it (or on the way there) is sent its rooms
	function ENT:AGPShow(p, show)
		if (self.Shown[p] == show) then return end
		self.Shown[p] = show
		self:SetPreventTransmit(p, not show)
		for _, e in ipairs(self.Parts) do if (IsValid(e)) then e:SetPreventTransmit(p, not show) end end
	end

	local LO, HI = Vector(-16, -16, 0), Vector(16, 16, 72)
	local function free(at, ignore, down)
		local tr = util.TraceHull({ start = at + Vector(0, 0, 24), endpos = at - Vector(0, 0, down), mins = LO, maxs = HI, filter = ignore, mask = MASK_PLAYERSOLID })
		if (tr.Hit and not tr.StartSolid) then return tr.HitPos + Vector(0, 0, 1) end
	end
	-- a free place beside the obelisk
	local function beside(ob, ignore)
		for _, r in ipairs({ 90, 140, 200, 280 }) do for i = 0, 7 do
			local at = free(ob:LocalToWorld(Angle(0, i * 45, 0):Forward() * r + Vector(0, 0, 40)), ignore, 200)
			if (at and util.IsInWorld(at) and not util.TraceLine({ start = ob:LocalToWorld(Vector(0, 0, 120)), endpos = at + Vector(0, 0, 40), filter = { ob, ignore }, mask = MASK_SOLID }).Hit) then return at end
		end end
	end

	-- a Goa'uld NPC arrives: the symbiote is gone, an SG team member stands there
	function AGP.GoauldNPCFree(npc)
		if (npc.AGPGoauldHost and AGP.GoauldFree) then
			AGP.GoauldFree(npc)
			if (AGP_NPC_SIDE and AGP_NPC_SIDE[npc.AGPNPC] == "tauri") then return npc end   -- (one of ours: himself again)
		end
		local data
		for _, n in ipairs(AGP_NPCS or {}) do if (n[1] == "agp_npc_sg") then data = n end end
		if (not data) then return npc end
		local e = ents.Create(data[3])
		if (not IsValid(e)) then return npc end
		e:SetPos(npc:GetPos())
		e:SetAngles(Angle(0, npc:GetAngles().y, 0))
		for k, v in pairs(data[7]) do e:SetKeyValue(k, v) end
		e:SetKeyValue("additionalequipment", data[5])
		local mdl = data[4][math.random(#data[4])]
		e:SetModel(mdl)
		e:Spawn()
		e:Activate()
		e:SetModel(mdl)
		local owner = npc.CPPIGetOwner and npc:CPPIGetOwner()
		if (IsValid(owner) and e.CPPISetOwner) then e:CPPISetOwner(owner) end
		undo.ReplaceEntity(npc, e)
		cleanup.ReplaceEntity(npc, e)
		for _, h in ipairs({ "AGP.OurNPCs", "AGP.GoauldHost" }) do   -- (whom he likes and whom not)
			local f = (hook.GetTable().PlayerSpawnedNPC or {})[h]
			if (f) then f(owner, e) end
		end
		npc:Remove()
		return e
	end

	-- the obelisk `ob` sends somebody here; what stands here then (a Goa'uld NPC turns into somebody else)
	function ENT:AGPArrive(e, ob)
		local at
		for _, d in ipairs({ { 0, 0 }, { 0, 50 }, { 0, -50 }, { 60, 0 }, { 60, 50 }, { 60, -50 }, { -50, 0 }, { 120, 0 }, { 120, 60 }, { 120, -60 } }) do
			at = free(self:LocalToWorld(ARRIVE + Vector(d[1], d[2], 0)), e, 40)
			if (at) then break end
		end
		at = at or self:LocalToWorld(ARRIVE + Vector(0, 0, 2))
		local from = e:GetPos()
		if (e:IsPlayer()) then
			self:AGPShow(e, true)
			e:SetPos(at)
			e:SetEyeAngles(Angle(0, ARRIVE_YAW, 0))
			e:SetLocalVelocity(vector_origin)
			-- (held for a moment: the rooms have to reach his game first)
			e:Freeze(true)
			timer.Simple(0.7, function() if (IsValid(e)) then e:Freeze(false) end end)
			self.LastPlayer = CurTime()
		else
			e:SetPos(at)
			e:SetAngles(Angle(0, ARRIVE_YAW, 0))
			StarGate.AGPJumped(e)
			e = AGP.GoauldNPCFree(e)
		end
		self.Guests[e] = { ob = ob, from = from, at = CurTime() }
		return e
	end

	-- back into the daylight, beside the obelisk
	function ENT:AGPLeave(e)
		local g = self.Guests[e] or {}
		self.Guests[e] = nil
		local ob = g.ob
		if (not IsValid(ob)) then ob = ents.FindByClass("agp_thors_hammer")[1] end
		local at = IsValid(ob) and beside(ob, e) or g.from
		if (e:IsPlayer()) then
			if (at) then e:SetPos(at) e:SetLocalVelocity(vector_origin) else e:Spawn() end
			e:ScreenFade(SCREENFADE.IN, Color(235, 243, 255, 255), 1.4, 0.2)
			self:AGPShow(e, false)
		elseif (at) then
			e:SetPos(at)
			StarGate.AGPJumped(e)
		else
			e:Remove()
		end
		if (at) then sound.Play("tech/asgard_teleport.mp3", at + Vector(0, 0, 40), 78, 100) end
	end

	function ENT:Think()
		local now, players = CurTime(), 0
		for _, p in ipairs(player.GetAll()) do
			local l = self:WorldToLocal(p:GetPos() + Vector(0, 0, 20))
			local inside = l:WithinAABox(MINS, MAXS)
			self:AGPShow(p, inside)
			if (inside and p:Alive()) then
				players = players + 1
				if (p:GetMoveType() ~= MOVETYPE_NOCLIP and l:WithinAABox(OUT_MIN, OUT_MAX)) then self:AGPLeave(p) end
			elseif (self.Guests[p] and not inside) then
				self.Guests[p] = nil   -- (died, or found another way)
			end
		end
		if (players > 0) then self.LastPlayer = now end
		local last = players == 0 and #ents.FindByClass("agp_thors_hammer") == 0   -- (no obelisk left: everybody goes home at once)
		for e, g in pairs(self.Guests) do
			if (not IsValid(e)) then self.Guests[e] = nil
			elseif (e:IsNPC() and (last or self:WorldToLocal(e:GetPos() + Vector(0, 0, 20)):WithinAABox(OUT_MIN, OUT_MAX) or now - math.max(g.at, self.LastPlayer or 0) > HOME_AFTER)) then self:AGPLeave(e) end
		end
		if (last and not next(self.Guests)) then self:Remove() return end
		self:NextThink(now + 0.1)
		return true
	end

	function ENT:OnRemove()
		for _, e in ipairs(ents.FindInBox(self:LocalToWorld(MINS), self:LocalToWorld(MAXS))) do
			if (e:IsPlayer() and e:Alive() or e:IsNPC()) then self:AGPLeave(e) end
		end
	end
end

if CLIENT then
	ENT.RenderGroup = RENDERGROUP_OPAQUE
	function ENT:Draw() end
	function ENT:AGPInnerLight(pos)   -- (agp_inner_light: people in it; warm in the two halls, dark and blue in the caves)
		if (not self:AGPInside(pos)) then return end
		local l = self:WorldToLocal(pos)
		if (l.x > 1130 or l.x > -450 and l.x < 450 and math.abs(l.y) < 350) then return 0.2, 0.155, 0.1 end
		return 0.085, 0.105, 0.17
	end

	-- the air of the caves, very quiet, and a drop of water now and then; only somebody in it hears them
	local AIR_SND, DRIP_SND = "ambient/atmosphere/tone_quiet.wav", "ambient/water/drip3.wav"
	function ENT:AGPAir(inside, eye, now)
		if (not inside) then
			if (self.AGPAirSound) then self.AGPAirSound:FadeOut(1) self.AGPAirSound = nil end
			return
		end
		if (not self.AGPAirSound) then
			self.AGPAirSound = CreateSound(self, AIR_SND)
			self.AGPAirSound:SetSoundLevel(0)
			self.AGPAirSound:PlayEx(0.25, 100)
			self.AGPDripAt = now + math.Rand(2, 5)
		end
		if (now > self.AGPDripAt) then
			self.AGPDripAt = now + math.Rand(4, 11)
			local a = math.Rand(0, 360)
			sound.Play(DRIP_SND, eye + Vector(math.cos(a), math.sin(a), 0) * math.Rand(120, 320) - Vector(0, 0, 40), 65, math.random(92, 108), 0.6)
		end
	end
	function ENT:OnRemove() if (self.AGPAirSound) then self.AGPAirSound:Stop() self.AGPAirSound = nil end end

	-- nobody sees it from outside: its rooms are drawn for somebody in it only
	function ENT:Think()
		local eye, now = EyePos(), RealTime()
		local show = self:AGPInside(eye)
		self:AGPAir(show, eye, now)
		if (not self.AGPParts or now > (self.AGPPartsAt or 0)) then
			self.AGPPartsAt, self.AGPParts = now + 0.5, {}
			for _, e in ipairs(ents.FindInBox(self:LocalToWorld(MINS), self:LocalToWorld(MAXS))) do
				if (e:GetNWEntity("AGPLab") == self) then self.AGPParts[#self.AGPParts + 1] = e end
			end
		end
		for _, e in ipairs(self.AGPParts) do if (IsValid(e) and e:GetNoDraw() == show) then e:SetNoDraw(not show) end end
		if (show) then
			-- the nearest lamps shine on people and weapons too
			local near = {}
			for i, l in ipairs(LAMPS) do
				local p = self:LocalToWorld(l[1])
				local d = p:DistToSqr(eye)
				if (d < 490000) then near[#near + 1] = { d, i, p, l } end
			end
			table.sort(near, function(a, b) return a[1] < b[1] end)
			for k = 1, math.min(#near, 4) do
				local n = near[k]
				local d = DynamicLight(self:EntIndex() * 32 + n[2])
				if (d) then
					local l = n[4]
					local f = 1 + math.sin(now * 9 + n[2] * 3) * 0.06 + math.sin(now * 23 + n[2]) * 0.05
					d.pos, d.r, d.g, d.b, d.brightness, d.size, d.decay, d.dietime = n[3], l[2], l[3], l[4], 0.7 * f, l[5] or 300, 1000, CurTime() + 0.2
				end
			end
		end
		self:SetNextClientThink(CurTime())
		return true
	end
end
