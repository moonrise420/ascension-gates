--[[
	Anubis' mothership (seasons 6 and 7). The model: "Inspired by Stargate SG-1 - Anubis Mothership V1" by ska-ara (Sketchfab,
	CC BY-NC-SA 4.0, see lua/agp_license.lua), made lighter for the game by us; the converted model stays under that licence.
	The code is Ascension Gates' own (MIT). Everything the ships share: agp_mothership_base.
	Mouse2: the dome weapon. The dome's six leaves open, the emitter rises and one heavy beam burns at the crosshair, from the
	emitter on top or, for a target below the ship, from the opening in the underside.
]]
ENT.Type = "vehicle"
ENT.Base = "agp_mothership_base"
ENT.Spawnable = false -- in our spawn tab
ENT.PrintName = "Anubis' Mothership"
if (SGLanguage ~= nil and SGLanguage.GetMessage ~= nil) then ENT.PrintName = SGLanguage.GetMessage("ent_ship_anubisship") end
ENT.WireDebugName = ENT.PrintName
ENT.Author = "Ascension Gates"
ENT.Category = "Ships"
if (SGLanguage ~= nil and SGLanguage.GetMessage ~= nil) then ENT.Category = SGLanguage.GetMessage("cat_capital_ship") end
list.Set("CAP.Entity", ENT.PrintName, ENT)
ENT.AGPModelPath = "models/agp/goauld_ships/agp_anubis_ship.mdl"
ENT.AGPLayout = "AnubisShip"
ENT.AGPParts = { "dome" }
ENT.AGPHull = 32000
ENT.AGPShield = { model = "models/iziraider/shields/8x8x7.mdl", yaw = 0, offset = Vector(0, 0, 0), scale = Vector(2.65, 2.65, 0.857), bounds = Vector(5300, 5300, 1500), color = { 1, 0.85, 0.5 } }
ENT.AGPShieldHP, ENT.AGPShieldBeamTime = 38000, 38
ENT.AGPSpawnUp, ENT.AGPClear = 580, 4600
ENT.AGPCamBack, ENT.AGPCamUp = 1.6, 0.32   -- (free over the open dome too)
ENT.AGPSpeeds = { 1400, 650, 2000, 600, 500 }
-- the ends of the three arms that reach forward
ENT.AGPGuns = { Vector(4490, 0, -490), Vector(3175, 3175, -490), Vector(3175, -3175, -490) }
ENT.AGPGunEvery, ENT.AGPGunDamage = 0.3, 300
ENT.AGPPartSounds = { dome = { open = "ambient/machines/floodgate_move_short1.wav", close = "ambient/machines/floodgate_move_short1.wav" } }

if SERVER then
	AddCSLuaFile()

	local OPEN_TIME, BURN, COOL = 3, 2.5, 20   -- s: until it fires, the beam, from one shot to the next
	local CHARGE = 1.25   -- s: how long the charging sound before the beam is
	local TOP, BOTTOM = Vector(0, 0, 850), Vector(0, 0, -320)

	function ENT:AGPFireDome()
		local target = AGP.ShipCrosshair(self) or self.WireTarget or self:LocalToWorld(Vector(30000, 0, 0))
		-- the hull's own disc is in the way of anything lower than about 12 degrees under the emitter
		local from = self:LocalToWorld(TOP)
		local dir = (target - from):GetNormalized()
		if (dir:Dot(self:GetUp()) < -0.2) then
			from = self:LocalToWorld(BOTTOM)
			dir = (target - from):GetNormalized()
			if (dir:Dot(self:GetUp()) > -0.05) then from = self:LocalToWorld(TOP) dir = (target - from):GetNormalized() end
		end
		local e = ents.Create("energy_beam2")
		if (not IsValid(e)) then return end
		self.AGPDomeShots = (self.AGPDomeShots or 0) + 1
		self.AGPDomeFrom = from
		e.Owner = self
		e:SetPos(from)
		e:Spawn()
		e:Activate()
		e:SetOwner(self)
		if (StarGate.MarkShot) then StarGate.MarkShot(e, self) end   -- (through the own ship and shield)
		e.AGPDamageScale = 6 * self:AGPForce()
		e:Setup(from, dir, 1500, BURN, "Ori")
		self:EmitSound("weapons/asgard_beam.wav", 110, 100, 1, CHAN_AUTO)
	end

	function ENT:AGPSecond(pilot)
		local now = CurTime()
		local cv = GetConVar("agp_mothership_dome")
		local off = cv and not cv:GetBool() or false
		if (off ~= self:GetNWBool("AGPDomeOff", false)) then self:SetNWBool("AGPDomeOff", off) end
		local press = pilot and AGP.KeyPress(self, pilot, self.Vehicle, "TRACK")
		if (not off and (press or self.WireSecond) and now >= (self.AGPNextDome or 0)) then
			self.AGPNextDome = now + COOL
			self:SetNWFloat("AGPVolleyAt", self.AGPNextDome)
			self.AGPDomeAt, self.AGPDomeShut = now + OPEN_TIME, now + OPEN_TIME + BURN + 1
			self.AGPChargeAt = now + OPEN_TIME - CHARGE
		end
		if (self.AGPChargeAt and now >= self.AGPChargeAt) then self.AGPChargeAt = nil self:EmitSound("npc/strider/charging.wav", 110, 100, 1, CHAN_AUTO) end
		if (self.AGPDomeAt and now >= self.AGPDomeAt) then self.AGPDomeAt = nil self:AGPFireDome() end
	end

	function ENT:AGPMoving()
		self:AGPMovePart("dome", (self.AGPDomeShut or 0) > CurTime() and 1 or 0, 0.38)
	end

	if (StarGate and StarGate.CAP_GmodDuplicator) then
		duplicator.RegisterEntityClass("sg_vehicle_anubisship", StarGate.CAP_GmodDuplicator, "Data")
	end
end

if CLIENT and AGP and AGP.MothershipKeys then
	AGP.MothershipKeys("AnubisShip")
end
