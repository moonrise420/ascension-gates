--[[
	Pyramid of Ra (Ascension Gates): the pyramid of Abydos Ra's ship lands on, as in the series and the 1994 film. Own model.
	Fly the ship over the top and press the LAND key: the point goes into its hollow hull and its clamps lie on the slopes.
	It is hollow: [E] slides the stone door aside; a passage and a pillar hall lead to a room for a Stargate and a DHD.
	A wall of the hall shows the address of Abydos without its seventh symbol. The stone with it lies hidden in the pyramid: put
	into the empty field it opens a hidden room, whose back wall shows the address of a gate on this map.
]]
ENT.Type = "anim"
ENT.Base = "base_anim"
if (StarGate and StarGate.LifeSupportAndWire) then StarGate.LifeSupportAndWire(ENT) end
ENT.PrintName = "Pyramid of Ra"
ENT.Author = "Ascension Gates"
ENT.Category = "Ascension Gates"
if (SGLanguage ~= nil and SGLanguage.GetMessage ~= nil) then
	ENT.PrintName = SGLanguage.GetMessage("ent_ra_pyramid")
	ENT.Category = SGLanguage.GetMessage("entity_main_cat")
end
ENT.Spawnable = false   -- in our own spawn tab
ENT.AdminSpawnable = false
list.Set("CAP.Entity", ENT.PrintName, ENT)
ENT.RenderGroup = RENDERGROUP_BOTH
ENT.Model = "models/agp/goauld_ships/agp_ra_pyramid.mdl"
ENT.AGPShipRest = 1256   -- the ship's origin over ours when it sits on it
ENT.AGPSpawnRadius = 3050   -- (StarGate.SpawnClear: the ramp and the obelisks reach further out than the middle of the model tells)

ENT.NoDissolve = true   -- (the kawoosh of the gate inside never dissolves the building)
ENT.AGPIsGround = true   -- a gate stands in its floor as in the map's ground, one walks straight in (stargate_base, StandOnGround)
ENT.NotTeleportable = true   -- (an open gate in the gate room does not take the building along)

local DOOR = Vector(2048, 0, 160)   -- the shut door's place; it slides SLIDE to the side, into the wall
local SLIDE, SLIDE_TIME = 118, 3.4

-- the hidden room behind the hall's wall (places from the model's plan)
local SLAB, SLAB_SLIDE, SLAB_TIME = Vector(920, 445.6, 160), 76, 4.2
local ROOM = Vector(920, 562, 160)
local SOCKET, SOCKET_ANG = Vector(991, 433.5, 206), Angle(0, 0, 90)
local HIDDEN = { { Vector(-486, -396, 218), -12 }, { Vector(1408, 428, 162), -62 }, { Vector(414, -428, 162), 35 }, { Vector(384, 430, 176), 8 }, { Vector(-486, 396, 218), 12 }, { Vector(1408, -428, 162), 62 } }

if SERVER then
	AddCSLuaFile()

	-- the stone slides (2.88 s long: at these pitches as long as the way takes) and stops with a dull knock
	local SLIDE_SND, STOP_SND = "agp/wishes/pyramid_stone_slide.wav", "physics/concrete/boulder_impact_hard3.wav"
	local function slides(e, level, sec)
		e:StopSound(SLIDE_SND)
		e:EmitSound(SLIDE_SND, level, math.Clamp(288 / sec, 40, 160))
	end
	local function stops(e, level)
		e:StopSound(SLIDE_SND)
		e:EmitSound(STOP_SND, level, 72, 0.45)
	end

	local doors = setmetatable({}, { __mode = "k" })   -- pyramid -> its door (not in the entity's table: copies would take it along)

	function ENT:SpawnFunction(ply, tr, class)
		if (not tr.Hit) then return end
		local e = ents.Create(class)
		if (not IsValid(e)) then return end
		-- the temple gate towards the player
		local yaw = IsValid(ply) and (ply:GetPos() - tr.HitPos):Angle().y or 0
		e:SetPos(tr.HitPos)
		e:SetAngles(Angle(0, math.Round(yaw / 45) * 45, 0))
		e:Spawn()
		e:Activate()
		return e
	end

	function ENT:Initialize()
		self:SetModel(self.Model)
		self:PhysicsInit(SOLID_VPHYSICS)
		self:SetMoveType(MOVETYPE_VPHYSICS)
		self:SetSolid(SOLID_VPHYSICS)
		self:SetUseType(SIMPLE_USE)
		self:DrawShadow(false)   -- (the engine's one was a dark box cut off in front of the ramp)
		local ph = self:GetPhysicsObject()
		if (IsValid(ph)) then
			ph:SetMass(50000)
			ph:EnableMotion(false)
		end
		self.AGPDoorOpen = false   -- (kept in copies and saves)
		self.AGPDoorAt = 0
		if (self.CreateWireInputs) then
			self:CreateWireInputs("Open Door", "Toggle Door")
			self:CreateWireOutputs("Door Open")
		end
	end

	-- what was spawned with it (the Abydos set: ramp, gate, DHD) goes with it, also in copies and saves
	local along = setmetatable({}, { __mode = "k" })
	function ENT:AGPTakeAlong(e)
		if (not IsValid(e) or e == self) then return end
		along[self] = along[self] or {}
		along[self][#along[self] + 1] = e
		self:DeleteOnRemove(e)
	end

	-- a building that stands still hurts nobody: whoever is thrown or put against it fast took the engine's crush damage from
	-- its 50000 kg, up to death (a player set down in the gate room). Dropped or thrown it does hurt: it counts as moving
	-- until half a second after its last movement (on the ground it has stopped before the damage comes)
	function ENT:PhysicsUpdate(ph)
		if (ph:GetVelocity():LengthSqr() > 400 or ph:GetAngleVelocity():LengthSqr() > 25) then self.AGPMovedAt = CurTime() end
	end

	function ENT:AGPMoving()
		local ph = self:GetPhysicsObject()
		return IsValid(ph) and ph:IsMotionEnabled() and CurTime() - (self.AGPMovedAt or -1) < 0.5
	end

	local HARMLESS = { agp_ra_pyramid = true, agp_ra_pyramid_door = true, agp_ra_secret_part = true }
	hook.Add("EntityTakeDamage", "AGP.PyramidHarmless", function(ent, dmg)
		if (not dmg:IsDamageType(DMG_CRUSH) or not (ent:IsPlayer() or ent:IsNPC() or ent:IsNextBot())) then return end
		local by = dmg:GetInflictor()
		if (not (IsValid(by) and HARMLESS[by:GetClass()])) then by = dmg:GetAttacker() end
		if (not (IsValid(by) and HARMLESS[by:GetClass()])) then return end
		if (by:GetClass() ~= "agp_ra_pyramid" and IsValid(by.AGPPyramid)) then by = by.AGPPyramid end
		if (not (by.AGPMoving and by:AGPMoving())) then return true end
	end)

	function ENT:AGPDoor() return doors[self] end

	function ENT:AGPDoorPlace(at) return self:LocalToWorld(DOOR + Vector(0, at * SLIDE, 0)) end

	-- someone or something stands where the door has to go
	function ENT:AGPDoorBlocked()
		local door = doors[self]
		for _, e in ipairs(ents.FindInSphere(self:LocalToWorld(DOOR + Vector(0, 0, 100)), 190)) do
			if (e ~= self and e ~= door and e:GetSolid() ~= SOLID_NONE and not IsValid(e:GetParent()) and (e:IsPlayer() and e:Alive() or e:IsNPC() or e:IsNextBot() or IsValid(e:GetPhysicsObject()))) then
				local l, r = self:WorldToLocal(e:WorldSpaceCenter()) - DOOR, math.min(e:BoundingRadius(), 40)
				if (e:IsPlayer() or e:IsNPC()) then r = 18 end
				if (math.abs(l.x) < 12 + r and math.abs(l.y) < 60 + r and l.z > -10 and l.z < 270) then return true end
			end
		end
		return false
	end

	function ENT:AGPSetDoor(open)
		open = open and true or false
		if (self.AGPDoorOpen == open) then return end
		if (not open and self:AGPDoorBlocked()) then return end
		self.AGPDoorOpen = open
		local door = doors[self]
		if (IsValid(door)) then slides(door, 80, SLIDE_TIME) end
	end

	function ENT:AGPToggleDoor()
		if ((self.AGPNextDoor or 0) > CurTime()) then return end
		self.AGPNextDoor = CurTime() + 0.6
		self:AGPSetDoor(not self.AGPDoorOpen)
	end

	-- the open door is inside the wall: E on the door frame, inside or outside, shuts it
	function ENT:Use(ply)
		if (not (IsValid(ply) and ply:IsPlayer())) then return end
		local l = self:WorldToLocal(ply:GetEyeTrace().HitPos) - DOOR
		if (math.abs(l.x) < 140 and math.abs(l.y) < 200 and l.z > -10 and l.z < 300) then self:AGPToggleDoor() end
	end

	function ENT:TriggerInput(k, v)
		if (k == "Open Door") then self:AGPSetDoor(v > 0)
		elseif (k == "Toggle Door" and v > 0) then self:AGPToggleDoor() end
	end

	-- ---- the hidden room
	local secrets = setmetatable({}, { __mode = "k" })   -- pyramid -> its slab, finds and stone (not in the entity's table, as the door)

	local function part(pyr, model, slab)
		local e = ents.Create("agp_ra_secret_part")
		if (not IsValid(e)) then return end
		e:SetModel(model)
		e.AGPPyramid, e.AGPIsSlab = pyr, slab
		e:SetOwner(pyr)
		if (CPPI and pyr.CPPIGetOwner and e.CPPISetOwner) then
			local ply = pyr:CPPIGetOwner()
			if (IsValid(ply)) then e:CPPISetOwner(ply) end
		end
		return e
	end

	local function put(e, pos, ang)
		if (e:GetPos():DistToSqr(pos) > 0.0001 or e:GetAngles() ~= ang) then
			e:SetPos(pos)
			e:SetAngles(ang)
		end
	end

	function ENT:AGPSecret() return secrets[self] end

	-- someone stands under the slab
	function ENT:AGPSecretBlocked()
		for _, e in ipairs(ents.FindInSphere(self:LocalToWorld(SLAB + Vector(0, 0, 50)), 110)) do
			if (e:IsPlayer() and e:Alive() or e:IsNPC() or e:IsNextBot()) then
				local l = self:WorldToLocal(e:WorldSpaceCenter()) - SLAB
				if (math.abs(l.x) < 56 and math.abs(l.y) < 26) then return true end
			end
		end
		return false
	end

	-- the address on the back wall: a gate of this map, by chance, that the gate in here (if there is one) can dial
	function ENT:AGPSecretAddress()
		local s = secrets[self]
		if (not s) then return end
		local here
		for _, e in ipairs(ents.FindInSphere(self:LocalToWorld(Vector(-300, 0, 300)), 500)) do if (e.IsStargate and not here) then here = e end end
		local function shown(g)
			if (not (IsValid(g) and g.IsStargate and g.GetGateAddress) or g == here or g.IsSupergate or g:GetClass() == "stargate_orlin") then return end
			if (g.GetPrivate and g:GetPrivate() or g.GetBlocked and g:GetBlocked()) then return end
			local adr = g:GetGateAddress() or ""
			if (#adr ~= 6) then return end
			if (IsValid(here) and AGPDialAddress) then
				if (AGPDialLocal and AGPDialLocal(here, g)) then return end
				adr = AGPDialAddress(here, g)
			end
			if (adr:sub(-1) ~= "#") then adr = adr .. "#" end
			return #adr <= 8 and adr or nil
		end
		local now = shown(s.gate)
		if (not now) then
			local gates = {}
			for _, e in ipairs(ents.FindByClass("stargate_*")) do if (shown(e)) then gates[#gates + 1] = e end end
			s.gate = gates[math.random(math.max(#gates, 1))]
			now = shown(s.gate)
		end
		now = now or ""
		if (self:GetNWString("AGPSecretAddress", "") ~= now) then self:SetNWString("AGPSecretAddress", now) end
	end

	function ENT:AGPSecretSetStone(quiet)
		local s = secrets[self]
		if (not (s and IsValid(s.stone))) then return end
		if (s.stone:IsPlayerHolding()) then s.stone:ForcePlayerDrop() end
		s.stone:AGPHold(true)
		s.stone.AGPInWall = true
		s.stone.PhysgunDisabled = true
		self.AGPSecretSet = true
		if (quiet) then return end
		s.stone:EmitSound("physics/concrete/concrete_block_impact_hard2.wav", 75, 90)
		s.wait = CurTime() + 0.9
	end

	-- the stone comes out of the wall again; the slab shuts
	function ENT:AGPSecretTakeStone()
		local s = secrets[self]
		if (not (s and IsValid(s.stone) and self.AGPSecretSet) or (s.wait or 0) > CurTime()) then return false end
		self.AGPSecretSet = false
		s.stone.AGPInWall = false
		s.stone.PhysgunDisabled = nil
		s.away = false   -- (it has to leave the field before it goes in again)
		put(s.stone, self:LocalToWorld(SOCKET - Vector(0, 9, 0)), self:LocalToWorldAngles(SOCKET_ANG))
		s.stone:AGPHold(false)
		return true
	end

	-- E on the slab from the room opens it for whoever got shut in
	function ENT:AGPSecretKnock(ply)
		local s = secrets[self]
		if (s and self:WorldToLocal(ply:EyePos()).y > SLAB.y) then s.let = CurTime() + 8 end
	end

	function ENT:AGPSecretThink(dt)
		local s = secrets[self]
		if (not s) then
			s = { hide = math.random(#HIDDEN), at = self.AGPSecretSet and 1 or 0 }
			secrets[self] = s
		end
		local now, ang = CurTime(), self:GetAngles()
		if (not IsValid(s.slab)) then
			s.slab = part(self, "models/agp/goauld_ships/agp_ra_secret_slab.mdl", true)
			if (not IsValid(s.slab)) then return end
			s.slab:SetPos(self:LocalToWorld(SLAB + Vector(s.at * SLAB_SLIDE, 0, 0))) s.slab:SetAngles(ang) s.slab:Spawn() s.slab:Activate()
		end
		if (not IsValid(s.finds)) then
			s.finds = part(self, "models/agp/goauld_ships/agp_ra_secret_finds.mdl")
			if (not IsValid(s.finds)) then return end
			s.finds:SetPos(self:LocalToWorld(ROOM)) s.finds:SetAngles(ang) s.finds:Spawn() s.finds:Activate()
		end
		if (not IsValid(s.stone)) then   -- (also when somebody removed it: another one lies somewhere else)
			s.stone = ents.Create("agp_ra_secret_stone")
			if (not IsValid(s.stone)) then return end
			s.stone.AGPPyramid = self
			s.hide = math.random(#HIDDEN)
			s.stone:SetPos(self:LocalToWorld(HIDDEN[s.hide][1])) s.stone:Spawn() s.stone:Activate()
			s.away, s.lost = true, nil
			if (self.AGPSecretSet) then self:AGPSecretSetStone(true) end
		end

		-- the stone: in the wall, hidden, or on its way
		if (s.stone.AGPInWall) then
			put(s.stone, self:LocalToWorld(SOCKET), self:LocalToWorldAngles(SOCKET_ANG))
		elseif (s.stone.AGPHeld) then
			put(s.stone, self:LocalToWorld(HIDDEN[s.hide][1]), self:LocalToWorldAngles(Angle(0, HIDDEN[s.hide][2], 0)))
		else
			local l = self:WorldToLocal(s.stone:GetPos())
			local d = l:Distance(SOCKET - Vector(0, 6, 0))
			if (d > 40) then s.away = true end
			if (s.away and d < 17 and l.y < SOCKET.y + 2) then self:AGPSecretSetStone() end
			if (l:LengthSqr() > 5000 * 5000 and not s.stone:IsPlayerHolding()) then   -- carried off and left: it comes back after two minutes
				s.lost = s.lost or now
				if (now - s.lost > 120) then s.stone:Remove() end
			else
				s.lost = nil
			end
		end

		-- the slab
		local open = (self.AGPSecretSet or (s.let or 0) > now) and (s.wait or 0) < now
		if (not open and s.at > 0 and self:AGPSecretBlocked()) then open = true end
		local want = open and 1 or 0
		if (s.at ~= want) then
			if (s.want ~= want) then slides(s.slab, 75, SLAB_TIME) end
			s.at = math.Approach(s.at, want, dt / SLAB_TIME)
			if (s.at == want) then stops(s.slab, 72) end
		end
		s.want = want
		local moving = s.at ~= want
		if (self:GetNWBool("AGPSecretMoving", false) ~= moving) then self:SetNWBool("AGPSecretMoving", moving) end
		if (self:GetNWBool("AGPSecretOpen", false) ~= (s.at > 0)) then self:SetNWBool("AGPSecretOpen", s.at > 0) end
		put(s.slab, self:LocalToWorld(SLAB + Vector(s.at * SLAB_SLIDE, 0, 0)), ang)
		put(s.finds, self:LocalToWorld(ROOM), ang)
		if (s.at == 0) then
			s.gate = nil   -- (next time another one)
		elseif ((s.look or 0) < now) then
			s.look = now + 2
			self:AGPSecretAddress()
		end
	end

	function ENT:Think()
		local door = doors[self]
		if (not IsValid(door)) then
			door = ents.Create("agp_ra_pyramid_door")
			if (not IsValid(door)) then return end
			door.AGPPyramid = self
			door:SetOwner(self)   -- (things do not collide with their an unfrozen pyramid was pushed off by its own door)
			if (CPPI and self.CPPIGetOwner and door.CPPISetOwner) then   -- (prop protection: the door is its pyramid owner's)
				local ply = self:CPPIGetOwner()
				if (IsValid(ply)) then door:CPPISetOwner(ply) end
			end
			door:SetPos(self:AGPDoorPlace(self.AGPDoorAt or 0))
			door:SetAngles(self:GetAngles())
			door:Spawn()
			door:Activate()
			doors[self] = door
			self.AGPLast = nil
		end
		local now = CurTime()
		local dt = math.min(now - (self.AGPLast or now), 0.2)
		self.AGPLast = now
		local want, at = self.AGPDoorOpen and 1 or 0, self.AGPDoorAt or 0
		if (at ~= want) then
			if (want == 0 and self:AGPDoorBlocked()) then   -- somebody walked in: back into the wall
				self.AGPDoorOpen = true
				want = 1
				slides(door, 80, SLIDE_TIME)
			end
			at = math.Approach(at, want, dt / SLIDE_TIME)
			if (at == want) then stops(door, 75) end
			self.AGPDoorAt = at
		end
		local shut = at == 0
		if (self:GetNWBool("AGPInsideOpen", false) == shut) then
			self:SetNWBool("AGPInsideOpen", not shut)
			if (self.SetWire) then self:SetWire("Door Open", not shut) end
		end
		local pos, ang = self:AGPDoorPlace(at), self:GetAngles()
		if (door:GetPos():DistToSqr(pos) > 0.0001 or door:GetAngles() ~= ang) then
			door:SetPos(pos)
			door:SetAngles(ang)
		end
		self:AGPSecretThink(dt)
		self:NextThink(now)
		return true
	end

	function ENT:PreEntityCopy()
		if (StarGate and StarGate.WireRD) then StarGate.WireRD.PreEntityCopy(self) end
		local ids = {}
		for _, e in ipairs(along[self] or {}) do if (IsValid(e)) then ids[#ids + 1] = e:EntIndex() end end
		duplicator.StoreEntityModifier(self, "AGPPyramidSet", { ids = ids })
	end

	function ENT:PostEntityPaste(ply, ent, created)
		if (StarGate and StarGate.WireRD) then StarGate.WireRD.PostEntityPaste(self, ply, ent, created) end
		local set = ent.EntityMods and ent.EntityMods.AGPPyramidSet
		for _, id in pairs(istable(set) and istable(set.ids) and set.ids or {}) do self:AGPTakeAlong(created[id]) end
	end

	-- its own paste: the game's general one refuses it to everyone but admins and brings old times of the clock back (the door
	-- of a loaded save did not move until the new game had run as long as the old one)
	duplicator.RegisterEntityClass("agp_ra_pyramid", function(ply, data)
		if (StarGate == nil or StarGate.CAP_GmodDuplicator == nil) then return end
		if (StarGate.NotSpawnable and StarGate.NotSpawnable("agp_ra_pyramid", ply)) then return end
		local e = StarGate.CAP_GmodDuplicator(ply, data)
		if (not IsValid(e)) then return end
		e.AGPDoorOpen = data.AGPDoorOpen and true or false
		e.AGPDoorAt = math.Clamp(tonumber(data.AGPDoorAt) or 0, 0, 1)
		e.AGPSecretSet = data.AGPSecretSet and true or false
		return e
	end, "Data")

	function ENT:OnRemove()
		if (StarGate and StarGate.WireRD) then StarGate.WireRD.OnRemove(self) end
		local door = doors[self]
		if (IsValid(door)) then door:Remove() end
		local s = secrets[self]
		for _, k in ipairs({ "slab", "finds", "stone" }) do if (s and IsValid(s[k])) then s[k]:Remove() end end
	end
end

if CLIENT then
	local INSIDE = "models/agp/goauld_ships/agp_ra_pyramid_inside.mdl"
	local FIRE_LOOP = "ambient/fire/fire_small_loop1.wav"
	local BOWLS = {}   -- the foot of each flame
	for _, v in ipairs({ { 1740, 77, 258, 0.8 }, { 1160, 465, 258, 0.8 }, { 680, 465, 258, 0.8 }, { 252, 392, 304.3, 1.25 }, { -452, 392, 304.3, 1.25 } }) do
		BOWLS[#BOWLS + 1] = { Vector(v[1], v[2], v[3]), v[4] }
		BOWLS[#BOWLS + 1] = { Vector(v[1], -v[2], v[3]), v[4] }
	end
	local matFire = Material("agp/effects/flame")   -- (24 frames)
	local matGlow = Material("sprites/light_glow02_add")
	local MINS, MAXS = Vector(-520, -500, 140), Vector(2075, 670, 760)   -- (the hidden room reaches to y 662)

	-- the symbols on the two address stones
	surface.CreateFont("AGPSecretGlyph", { extended = true, font = "AGP Glyphs SG1", size = 128, weight = 400, antialias = true })
	local INK = Color(26, 13, 6, 235)
	local ABYDOS = { "4", "R", "6", "O", "X", "8" }   -- Taurus, Serpens Caput, Capricornus, Monoceros, Sagittarius, Orion
	local dust

	-- small things to discover: an open notebook with a pair of glasses in the hidden room, a chalk drawing low on a wall of the hall
	-- and a chocolate bar behind the last pillar. Only drawn, close to the eye, in the light of the fires (daylight does not reach them).
	local FINDS = {
		{ "models/agp/goauld_ships/agp_ra_find_glasses.mdl", Vector(830.6, 599.5, 197), Angle(0, 83, 0), { 0.15, 0.08, 0.03 }, room = true },
		{ "models/agp/goauld_ships/agp_ra_find_chocolate.mdl", Vector(548, 254, 176), Angle(0, 4, 0), { 0.42, 0.19, 0.07 } },
		{ "models/agp/goauld_ships/agp_ra_find_chalk.mdl", Vector(1281, -439.6, 189), Angle(0, 90, 0), chalk = true },
	}
	function ENT:AGPDrawFinds(chalk)
		local eye = self:WorldToLocal(EyePos())
		self.AGPFinds = self.AGPFinds or {}
		for k, f in ipairs(FINDS) do
			if ((f.chalk or false) == chalk and eye:DistToSqr(f[2]) < (f.chalk and 1400 or 700) ^ 2 and (not f.room or eye.y > 455 or self:GetNWBool("AGPSecretOpen", false))) then
				local m = self.AGPFinds[k]
				if (not IsValid(m)) then
					m = ClientsideModel(f[1], RENDERGROUP_OTHER)
					if (IsValid(m)) then m:SetNoDraw(true) self.AGPFinds[k] = m end
				end
				if (IsValid(m)) then
					m:SetPos(self:LocalToWorld(f[2]))
					m:SetAngles(self:LocalToWorldAngles(f[3]))
					m:SetupBones()
					local c = f[4]
					if (c) then
						render.SuppressEngineLighting(true)
						render.ResetModelLighting(c[1] * 0.45, c[2] * 0.45, c[3] * 0.45)
						render.SetModelLighting(BOX_TOP, c[1], c[2], c[3])
						render.SetModelLighting(BOX_LEFT, c[1] * 0.8, c[2] * 0.8, c[3] * 0.8)
					end
					if (chalk) then render.SetColorModulation(0.72, 0.48, 0.32) end
					m:DrawModel()
					if (chalk) then render.SetColorModulation(1, 1, 1) end
					if (c) then render.SuppressEngineLighting(false) end
				end
			end
		end
	end

	function ENT:AGPInsideBox(pos) return self:WorldToLocal(pos):WithinAABox(MINS, MAXS) end
	function ENT:AGPInnerLight(pos) if (self:AGPInsideBox(pos)) then return 0.5, 0.36, 0.25 end end   -- (agp_inner_light: people in it)

	function ENT:AGPDrawSigns(eye)
		local l = self:WorldToLocal(eye)
		local ang = self:LocalToWorldAngles(Angle(0, 0, 90))
		local function sign(at, size, c)
			cam.Start3D2D(self:LocalToWorld(at), ang, size / 128)
			draw.SimpleText(c, "AGPSecretGlyph", 0, 0, INK, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
			cam.End3D2D()
		end
		if (l.y < 432 and l:DistToSqr(SOCKET) < 1400 * 1400) then
			for i, c in ipairs(ABYDOS) do sign(Vector(991, 431.6, 293.5 - i * 12.5), 8.6, c) end
		end
		if (self:GetNWBool("AGPSecretOpen", false) or l.y > 455) then
			local adr = self:GetNWString("AGPSecretAddress", "")
			for i = 1, #adr do sign(Vector(860.5 + (i - 1) * 17, 658.1, 228), 11.5, adr:sub(i, i)) end
		end
	end

	-- dust and sand run from the lintel while the slab moves
	function ENT:AGPSecretDust()
		if (not self:GetNWBool("AGPSecretMoving", false) or (self.AGPNextDust or 0) > CurTime()) then return end
		self.AGPNextDust = CurTime() + 0.02
		dust = IsValid(dust) and dust or ParticleEmitter(self:LocalToWorld(SLAB))
		if (not IsValid(dust)) then return end
		local out = self:GetRight()
		-- a haze that sinks from the lintel and creeps over the floor
		local low = math.random() < 0.35
		local p = dust:Add("particle/particle_smokegrenade", self:LocalToWorld(Vector(math.Rand(882, 958), 434, low and 166 or 270)))
		if (p) then
			p:SetVelocity(out * math.Rand(6, low and 34 or 14) + VectorRand() * 4)
			p:SetGravity(Vector(0, 0, low and 0 or math.Rand(-46, -18)))
			p:SetAirResistance(30)
			p:SetDieTime(math.Rand(1.8, 3))
			p:SetStartAlpha(math.random(30, 55)) p:SetEndAlpha(0)
			p:SetStartSize(math.Rand(7, 12)) p:SetEndSize(math.Rand(26, 44))
			p:SetRoll(math.Rand(0, 6.28)) p:SetRollDelta(math.Rand(-0.3, 0.3))
			p:SetColor(120, 88, 52)
		end
		-- and grains of sand
		p = dust:Add("effects/fleck_cement" .. math.random(2), self:LocalToWorld(Vector(math.Rand(884, 956), 434, 271)))
		if (p) then
			p:SetVelocity(out * math.Rand(1, 7))
			p:SetGravity(Vector(0, 0, -340))
			p:SetDieTime(0.75)
			p:SetStartAlpha(220) p:SetEndAlpha(160)
			p:SetStartSize(math.Rand(0.5, 1.1)) p:SetEndSize(0.5)
			p:SetColor(176, 128, 76)
		end
	end

	-- drawn while the eye is inside, or can look in through the door
	function ENT:AGPShowsInside()
		local l = self:WorldToLocal(EyePos())
		if (l:WithinAABox(MINS, MAXS)) then return true, true end
		return self:GetNWBool("AGPInsideOpen", false) and l.x > 2000 and l:DistToSqr(DOOR) < 6000 * 6000, false
	end

	function ENT:Draw()
		self:DrawModel()
		if (not self:AGPShowsInside()) then return end
		if (not IsValid(self.AGPInside)) then
			self.AGPInside = ClientsideModel(INSIDE, RENDERGROUP_OPAQUE)
			if (not IsValid(self.AGPInside)) then return end
			self.AGPInside:SetNoDraw(true)
		end
		self.AGPInside:SetPos(self:GetPos())
		self.AGPInside:SetAngles(self:GetAngles())
		self.AGPInside:SetupBones()
		self.AGPInside:DrawModel()
		self:AGPDrawFinds(false)
	end

	function ENT:DrawTranslucent()
		if (not self:AGPShowsInside()) then return end
		local eye, up = EyePos(), self:GetUp()
		self:AGPDrawSigns(eye)
		self:AGPDrawFinds(true)
		for k, b in ipairs(BOWLS) do
			local top, z = self:LocalToWorld(b[1]), b[2]
			local t = CurTime() + k * 3.7
			local s = (1 + math.sin(t * 9) * 0.06 + math.sin(t * 23) * 0.04) * z
			local far = top:DistToSqr(eye)
			if (far < 3600 * 3600) then
				-- two flames in each other, standing upright, turned to the eye
				local n = eye - top
				n = n - up * n:Dot(up)
				n:Normalize()
				render.SetMaterial(matFire)
				for i = 1, 2 do
					matFire:SetInt("$frame", math.floor(t * 21 + i * 11) % 24)
					local w, h = 40 * z * (i == 1 and 1 or -0.8), (i == 1 and 74 or 52) * s
					local side = n:Cross(up) * (i == 1 and 0 or 3.5 * z)
					render.DrawQuadEasy(top + side + n * i + up * (h / 2 - 3 * z), n, w, h, color_white, 180)
				end
			end
			render.SetMaterial(matGlow)
			render.DrawSprite(top + up * 22 * z, 100 * s, 100 * s, Color(255, 120, 35, 45))
		end
	end

	-- the light on players, gates and props inside: the four nearest fires; one fire is heard
	function ENT:Think()
		local shows, inside = self:AGPShowsInside()
		if (not shows) then self:AGPQuiet() return end
		self:AGPSecretDust()
		local eye, near = self:WorldToLocal(EyePos()), {}
		if (self:GetNWBool("AGPSecretOpen", false) or eye.y > 455) then   -- the glowing stone in the hidden room
			local d = DynamicLight(self:EntIndex() + 8192 * 11)
			if (d) then
				d.pos = self:LocalToWorld(Vector(920, 637, 275))
				d.r, d.g, d.b, d.brightness, d.size, d.decay, d.dietime = 255, 170, 90, 1.2, 300, 1000, CurTime() + 0.2
			end
		end
		for k, b in ipairs(BOWLS) do near[k] = { k, b[1]:DistToSqr(eye) } end
		table.sort(near, function(a, b) return a[2] < b[2] end)
		for n = 1, 4 do
			local k = near[n][1]
			if (near[n][2] < 1500 * 1500) then
				local d = DynamicLight(self:EntIndex() + 8192 * k)
				if (d) then
					local t = CurTime() + k * 3.7
					d.pos = self:LocalToWorld(BOWLS[k][1] + Vector(0, 0, 14))
					d.r, d.g, d.b = 255, 140, 60
					d.brightness = 2 + math.sin(t * 11) * 0.2 + math.sin(t * 27) * 0.12
					d.size = 460
					d.decay = 1000
					d.dietime = CurTime() + 0.2
				end
			end
		end
		if (inside) then
			if (not IsValid(self.AGPEar)) then
				self.AGPEar = ClientsideModel("models/props_junk/popcan01a.mdl", RENDERGROUP_OPAQUE)
				if (IsValid(self.AGPEar)) then self.AGPEar:SetNoDraw(true) end
			end
			if (IsValid(self.AGPEar)) then
				self.AGPEar:SetPos(self:LocalToWorld(BOWLS[near[1][1]][1]))
				if (not self.AGPLoop) then
					self.AGPLoop = CreateSound(self.AGPEar, FIRE_LOOP)
					self.AGPLoop:SetSoundLevel(62)
					self.AGPLoop:PlayEx(0.5, 100)
				end
			end
		else
			self:AGPQuiet()
		end
		self:SetNextClientThink(CurTime())
		return true
	end

	function ENT:AGPQuiet()
		if (self.AGPLoop) then self.AGPLoop:Stop() self.AGPLoop = nil end
	end

	function ENT:OnRemove()
		self:AGPQuiet()
		if (IsValid(self.AGPInside)) then self.AGPInside:Remove() end
		if (IsValid(self.AGPEar)) then self.AGPEar:Remove() end
		for _, m in pairs(self.AGPFinds or {}) do if (IsValid(m)) then m:Remove() end end
	end
end
