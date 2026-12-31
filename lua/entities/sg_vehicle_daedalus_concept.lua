--[[
	The first Daedalus design - Ascension Gates' own model and code, after James Robbins' concept drawing for Stargate SG-1 (seen as a
	preview in "Moebius"), not the Daedalus of Atlantis (that one is sg_vehicle_daedalus). Everything the big ships share: agp_mothership_base.
	Mouse1: two missiles out of the hatches on the stern deck, they fly to the crosshair. Mouse2 (hold): the rail guns.
]]
ENT.Type = "vehicle"
ENT.Base = "agp_mothership_base"
ENT.Spawnable = false -- in our spawn tab
ENT.PrintName = "Daedalus (Concept)"
if (SGLanguage ~= nil and SGLanguage.GetMessage ~= nil) then ENT.PrintName = SGLanguage.GetMessage("ent_ship_daedalus_concept") end
ENT.WireDebugName = ENT.PrintName
ENT.Author = "Ascension Gates"
ENT.Category = "Ships"
if (SGLanguage ~= nil and SGLanguage.GetMessage ~= nil) then ENT.Category = SGLanguage.GetMessage("cat_capital_ship") end
list.Set("CAP.Entity", ENT.PrintName, ENT)
ENT.AGPModelPath = "models/agp/ships/daedalus_concept.mdl"
ENT.AGPLayout = "DaedalusConcept"
ENT.AGPHull = 28000
ENT.AGPShieldHP, ENT.AGPShieldBeamTime = 28000, 28
--@NUMBERS (from the model's notes)
ENT.AGPShield = { model = "models/iziraider/shields/8x8x7.mdl", yaw = 0, offset = Vector(-125, 0, -20), scale = Vector(1.15, 0.54, 0.434), bounds = Vector(2300, 1080, 760), color = { 0.6, 0.8, 1 } }
ENT.AGPSpawnUp, ENT.AGPClear = 400, 1950
ENT.AGPBowAt = Vector(-450, 0, 495)      -- the view on key 1: out of the main bridge's front windows, over the conning tower
ENT.AGPGuns = { Vector(-1290, 384, 315), Vector(-1190, -384, 315), Vector(-1090, 384, 315), Vector(-990, -384, 315),
	Vector(-1290, -384, 315), Vector(-1190, 384, 315), Vector(-1090, -384, 315), Vector(-990, 384, 315) }   -- the missile hatches
-- the rail guns' muzzles: the turrets on the pods, the neck and the stern deck; the last four under the big pods, for what is below
local RAILS = { Vector(-142, 657, -81), Vector(-142, -657, -81), Vector(1408, 355, -176), Vector(1408, -355, -176), Vector(123, 0, 160),
	Vector(-1242, 657, -81), Vector(-1242, -657, -81), Vector(-1618, 0, 306),
	Vector(200, 657, -400), Vector(200, -657, -400), Vector(-800, 657, -400), Vector(-800, -657, -400) }
local DRIVE = { { Vector(-1800, 176.5, -42.5), 90 }, { Vector(-1800, -176.5, -42.5), 90 } }
local BAYS = { Vector(725, 170, -24), Vector(725, -170, -24) }
--@END
ENT.AGPCamBack, ENT.AGPCamUp = 1.5, 0.42
ENT.AGPSpeeds = { 1500, 750, 2100, 700, 600 }
ENT.AGPGunEvery, ENT.AGPGunDamage = 2, 400
ENT.AGPSecondWire = "Rails"

if SERVER then
	AddCSLuaFile()
	DEFINE_BASECLASS("agp_mothership_base")

	function ENT:Initialize()
		-- the missiles (302missile) read these from their ship: how long they may home, where to
		self.TrackTime, self.MissileMaxVel = 1000000, 10000000
		self.Target, self.Track = Vector(0, 0, 0), false
		BaseClass.Initialize(self)
		self:SetSkin(1)
	end

	-- (every 0.1 s, before the guns) where the missiles fly; the engines glow while someone flies it
	function ENT:AGPMoving()
		local at = IsValid(self.Pilot) and self.Inflight and AGP.ShipCrosshair(self) or self.WireTarget
		if (at) then self.Target, self.Track = at, true else self.Track = false end
		local skin = self.Inflight and 0 or 1
		if (self:GetSkin() ~= skin) then self:SetSkin(skin) end
	end

	-- two missiles, straight up out of the next two hatches, then to the target
	function ENT:FireGuns()
		if (CurTime() < self.NextGuns) then return end
		self.NextGuns = CurTime() + self.AGPGunEvery
		local up = self:GetUp()
		for _ = 1, 2 do
			self.GunIndex = self.GunIndex % #self.AGPGuns + 1
			local e = ents.Create("302missile")
			if (not IsValid(e)) then return end
			e.Parent = self
			e:SetPos(self:LocalToWorld(self.AGPGuns[self.GunIndex]))
			e:SetAngles(up:Angle())
			e:Spawn()
			e:Activate()
			e:SetVelocity(up * self.MissileMaxVel)
			e:SetCollisionGroup(COLLISION_GROUP_PROJECTILE)
			e:SetOwner(self)
			e.Damage = self.AGPGunDamage * self:AGPForce()
			e.AGPSweep = true      -- it hits whatever lies on its path
			self.AGPShotsFired = (self.AGPShotsFired or 0) + 1
		end
		self:EmitSound("eap/ship/armes/firemissile2.wav", 110, 100, 1, CHAN_AUTO)
	end

	-- the next turret that sees the target past the own hull
	function ENT:AGPNextRail(target)
		local me = { self }
		for _ = 1, #RAILS do
			self.AGPRail = (self.AGPRail or 0) % #RAILS + 1
			local from = self:LocalToWorld(RAILS[self.AGPRail])
			local dir = (target - from):GetNormalized()
			if (not util.TraceLine({ start = from, endpos = from + dir * 3600, filter = me, whitelist = true, ignoreworld = true }).Hit) then return from, dir end
		end
	end

	-- (the streak from the muzzle to where the bullet really went)
	local function streak(_, tr)
		local fx = EffectData()
		fx:SetOrigin(tr.StartPos)
		fx:SetStart(tr.HitPos)
		fx:SetFlags(tr.HitSky and 1 or 0)
		util.Effect("agp_ship_rail", fx, true, true)
	end

	-- the rail guns: two turrets at a time. The bullets go out through the own raised shield (traced right there: for that
	-- moment its bubble is not solid)
	function ENT:AGPSecond(pilot)
		local target
		if (pilot and pilot:KeyDown(self.Vehicle, "TRACK")) then target = AGP.ShipCrosshair(self)
		elseif (self.WireSecond) then target = self.WireTarget or self:GetPos() + self:GetForward() * 20000 end
		if (not target or CurTime() < (self.AGPNextRails or 0)) then return end
		self.AGPNextRails = CurTime() + 0.09
		local own = AGP.ShipShieldEntity and AGP.ShipShieldEntity(self)
		local opened = IsValid(own) and own:IsSolid()
		if (opened) then own:SetNotSolid(true) end
		local shot
		for _ = 1, 2 do
			local from, dir = self:AGPNextRail(target)
			if (from) then
				shot = true
				self:FireBullets({ Num = 1, Src = from, Dir = dir, Spread = Vector(0.01, 0.01, 0), Tracer = 0,
					Force = 1, Damage = 25 * self:AGPForce(), Attacker = IsValid(pilot) and pilot or self, IgnoreEntity = self, Callback = streak })
				self.AGPShotsFired = (self.AGPShotsFired or 0) + 1
			end
		end
		if (opened and IsValid(own)) then own:SetNotSolid(false) end
		if (shot) then self:EmitSound("eap/ship/armes/heavyrail.wav", 105, math.random(95, 105), 1, CHAN_AUTO) end
	end

	if (StarGate and StarGate.CAP_GmodDuplicator) then
		duplicator.RegisterEntityClass("sg_vehicle_daedalus_concept", StarGate.CAP_GmodDuplicator, "Data")
	end
end

if CLIENT then
	ENT.Sounds = { Engine = Sound("eap/ship/moteur/bc303.wav") }
	if (AGP and AGP.MothershipKeys) then AGP.MothershipKeys("DaedalusConcept") end

	-- the two engines: a soft halo while someone flies it, a plume while it flies forward (seen by everyone)
	local HALO, col = Material("sprites/light_glow02_add"), Color(0, 0, 0)
	local PLUME, LONG = 26, 760
	function ENT:DrawTranslucent()
		local k = self:AGPEngineLevel()
		if (self:GetSkin() ~= 0 and k < 0.02) then return end
		render.SetMaterial(HALO)
		local back = -self:GetForward()
		for _, n in ipairs(DRIVE) do
			local p, r = self:LocalToWorld(n[1]), n[2]
			-- (this sprite ignores alpha: it is dimmed by its colour)
			col.r, col.g, col.b = 90 + 60 * k, 140 + 60 * k, 200 + 55 * k
			render.DrawSprite(p, r * (3.4 + k), r * (3.4 + k), col)
			if (k > 0.02) then
				for i = 1, PLUME do
					local t = i / PLUME
					local c = k * (1 - t) ^ 1.3 * 0.42
					col.r, col.g, col.b = 130 * c, 190 * c, 255 * c
					local size = r * (3.2 - 1.7 * t)
					render.DrawSprite(p + back * (LONG * k * t), size, size, col)
				end
			end
		end
	end

	-- (called by the shared Think) the lamps in the two F-302 bays, for who is near enough to see them
	function ENT:AGPClientThink()
		if (self:GetSkin() == 2 or EyePos():DistToSqr(self:GetPos()) > 16e6) then return end
		for k, b in ipairs(BAYS) do
			local d = DynamicLight(self:EntIndex() + k * 8192)
			if (d) then d.pos, d.r, d.g, d.b, d.brightness, d.size, d.decay, d.dietime = self:LocalToWorld(b), 255, 236, 190, 2, 260, 1000, CurTime() + 0.2 end
		end
	end
end
