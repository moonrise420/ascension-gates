--[[
	Ra's pyramid ship (the 1994 film) - Ascension Gates' own model and code, designed after the film.
	Its four corner shells slide apart when it lands, and four clamps under the hull swing down onto what it stands on - as in
	the film it can sit on top of a pyramid. Everything else: agp_mothership_base.
]]
ENT.Type = "vehicle"
ENT.Base = "agp_mothership_base"
ENT.Spawnable = false -- in our spawn tab
ENT.PrintName = "Ra's Ship"
if (SGLanguage ~= nil and SGLanguage.GetMessage ~= nil) then ENT.PrintName = SGLanguage.GetMessage("ent_ship_raship") end
ENT.WireDebugName = ENT.PrintName
ENT.Author = "Ascension Gates"
ENT.Category = "Ships"
if (SGLanguage ~= nil and SGLanguage.GetMessage ~= nil) then ENT.Category = SGLanguage.GetMessage("cat_capital_ship") end
list.Set("CAP.Entity", ENT.PrintName, ENT)
ENT.AGPModelPath = "models/agp/goauld_ships/agp_ra_ship.mdl"
ENT.AGPLayout = "RaShip"
ENT.AGPParts = { "shells", "clamps" }
ENT.AGPHull = 24000
ENT.AGPExitBeside = true   -- (the hull is hollow underneath: it sits over a pyramid. Never let the pilot out in there)
ENT.AGPShield = { model = "models/iziraider/shields/8x8x7.mdl", yaw = 0, offset = Vector(0, 0, 700), scale = Vector(1.35, 1.35, 0.83), bounds = Vector(2700, 2700, 1450), color = { 1, 0.85, 0.5 } }
ENT.AGPShieldHP, ENT.AGPShieldBeamTime = 18000, 18
ENT.AGPSpawnUp, ENT.AGPClear = 42, 1800
ENT.AGPCamBack, ENT.AGPCamUp = 2.2, 0.85   -- (the camera above the tip: the crosshair stands free over the ship)
ENT.AGPSpeeds = { 1500, 700, 2000, 700, 600 }
ENT.AGPGuns = { Vector(1535, 1100, 185), Vector(1535, -1100, 185), Vector(1535, 500, 185), Vector(1535, -500, 185) }
ENT.AGPGunEvery, ENT.AGPGunDamage = 0.35, 260
ENT.AGPGunSound = "glider/hatak_blast.wav"
ENT.AGPPartSounds = {
	shells = { open = "dakara/dakara_door.wav", close = "dakara/dakara_door.wav" },
	clamps = { open = "pulse_weapon/staff_cannon_open.wav", stop = "doors/drawbridge_stop1.wav" },
}
ENT.AGPVolley = { down = true, class = "energy_pulse", count = 8, size = 9, damage = 350, cool = 8, front = 0.65, wide = 0.35, color = Color(255, 190, 110), sound = "weapons/hatak_fire.mp3", level = 100 }

if SERVER then
	AddCSLuaFile()

	-- the four clamps hang on hinges under the hull and reach 306 out; down on a pyramid's slope they stand at 52 degrees
	local HINGE, REACH, DOWN = 1024, 306, 52

	-- how far the clamps can swing before one touches the ground or a prop: 0 folded .. 1 all the way
	function ENT:AGPClampRoom()
		for i = 1, 10 do
			local a = math.rad(DOWN * i / 10)
			for q = 0, 3 do
				local side = Angle(0, 90 * q, 0):Forward()
				local from = side * HINGE - Vector(0, 0, 20)
				local to = side * (HINGE + math.cos(a) * REACH) - Vector(0, 0, 20 + math.sin(a) * REACH)
				if (util.TraceLine({ start = self:LocalToWorld(from), endpos = self:LocalToWorld(to), filter = self }).Hit) then return (i - 1) / 10 end
			end
		end
		return 1
	end

	-- in landing mode over the Pyramid of Ra (agp_ra_pyramid) it lands by itself: up over the point if it is lower, over the middle with its
	-- front to the temple gate, then down, slower and slower, until the hull lies on the slopes. A flying key takes it away from there
	-- for as long as it is held; the LAND key ends it.
	local AWAY = { "FWD", "BACK", "LEFT", "RIGHT", "UP" }
	local WIDE, OVER = 4500, 380   -- so far to the side it still finds the pyramid; so high over its place it flies the last bit
	local TIP, STEEP = 1420, 1.5   -- the pyramid's tip stands 1240 over the place, inside the hollow hull: over it first, then down as steep as its sides
	function ENT:AGPDockTo()
		local at, now = self:GetPos(), CurTime()
		if (now >= (self.AGPNextDock or 0)) then
			self.AGPNextDock, self.AGPDockOn = now + 0.5, nil
			local near
			for _, e in ipairs(ents.FindByClass("agp_ra_pyramid")) do
				local l = e:WorldToLocal(at)
				local d = l:Length2D()
				if (e:GetUp().z > 0.9 and d < WIDE and l.z > e.AGPShipRest - 400 and (not near or d < near)) then self.AGPDockOn, near = e, d end
			end
		end
		local e = self.AGPDockOn
		if (not IsValid(e)) then return end
		for _, k in ipairs(AWAY) do if (self.Pilot:KeyDown(self.Vehicle, k)) then return end end
		local rest = e:LocalToWorld(Vector(0, 0, e.AGPShipRest))
		local side, h = Vector(rest.x - at.x, rest.y - at.y, 0), at.z - rest.z
		local off = side:Length()
		local over = math.Clamp(off * STEEP, OVER, TIP)
		local turn = e:GetAngles()
		local round = math.abs(math.AngleDifference(self:GetAngles().y, turn.y))   -- (first turned, then down: its rim would scrape the slopes)
		local way
		local gap = math.max(off, math.abs(h))
		if (gap < 3 and math.abs(self:GetAngles().p) < 0.5 and math.abs(self:GetAngles().r) < 0.5) then self.AGPSettled = true elseif (gap > 15) then self.AGPSettled = nil end
		if (off <= 40 and not self.AGPSettled) then self.AGPDocking = now end
		if (off > 40 or h > 60 and round > 4) then
			way = side * math.min(1, (90 + off * 0.6) / math.max(off, 1))
			way = way:GetNormalized() * math.min(way:Length(), 900)
			if (off > 40 and h < over * 0.97) then way = way * math.Clamp((h / over - 0.85) / 0.12, 0, 1) end   -- (up first)
			way.z = math.Clamp(over - h, -700, 300)
			turn = Angle(0, turn.y, 0)
		else
			way = side + Vector(0, 0, -math.Clamp(h, -200, 45 + math.max(h, 0) * 0.45))
			if (h > 200) then turn = Angle(0, turn.y, 0) end
		end
		return at + way, turn
	end

	-- the hollow hull fits over the point like a cup over a cone, with 28 units of play: a little to the side or tilted it wedged there,
	-- 60 too high. On its last way down it is steered to its place, so hull and pyramid do not touch meanwhile. They do again as soon as it
	-- sits there or the pilot flies it away, if it stands clear of the slopes.
	function ENT:AGPDockPair()
		local e = self.AGPDockOn
		local on = CurTime() - (self.AGPDocking or -9) < 0.15 and IsValid(e)
		local pair = self.AGPPair
		if (on and (not IsValid(pair) or self.AGPPairWith ~= e)) then
			if (IsValid(pair)) then pair:Input("EnableCollisions") pair:Remove() end
			local a, c = self:GetPhysicsObject(), e:GetPhysicsObject()
			if (not IsValid(a) or not IsValid(c)) then return end
			pair = ents.Create("logic_collision_pair")
			pair:SetKeyValue("startdisabled", 1)
			pair:SetPhysConstraintObjects(a, c)
			pair:Spawn()
			pair:Activate()
			pair:Input("DisableCollisions")
			self:DeleteOnRemove(pair)
			self.AGPPair, self.AGPPairWith = pair, e
		elseif (not on and IsValid(pair)) then
			local w = self.AGPPairWith
			if (IsValid(w)) then
				local l = w:WorldToLocal(self:GetPos())
				local d = math.max(math.abs(l.x), math.abs(l.y))
				if (d < 3700 and l.z - w.AGPShipRest < d * 1.28 - 30) then return end   -- (still in its slopes)
			end
			pair:Input("EnableCollisions")
			pair:Remove()
			self.AGPPair, self.AGPPairWith = nil, nil
		end
	end

	-- landed on the pyramid the pilot gets out on the terrace in front of the temple gate: beside the hull they stood on the steep
	-- side, slid down and got hurt
	function ENT:AGPExitSpots()
		for _, e in ipairs(ents.FindByClass("agp_ra_pyramid")) do
			local l = e:WorldToLocal(self:GetPos())
			if (math.max(math.abs(l.x), math.abs(l.y), math.abs(l.z - e.AGPShipRest)) < 60) then
				return { e:LocalToWorld(Vector(2470, 0, 163)), e:LocalToWorld(Vector(2470, 60, 163)), e:LocalToWorld(Vector(2470, -60, 163)), e:LocalToWorld(Vector(3200, 0, 40)) }
			end
		end
		-- anywhere else on its own terrace, in front of the portal: steps lead down to the ground
		if (self:GetUp().z > 0.95) then return { self:LocalToWorld(Vector(1185, 0, 243)), self:LocalToWorld(Vector(1185, 80, 243)), self:LocalToWorld(Vector(1185, -80, 243)) } end
	end

	-- the places under the hollow hull where something it stands on is looked for: its middle, a ring half way out (a
	-- pyramid's sides, also when the ship is turned against them) and the rim
	local UNDER = { Vector(0, 0, 590) }
	for a = 0, 315, 45 do
		local d = Angle(0, a, 0):Forward()
		UNDER[#UNDER + 1] = d * 525 + Vector(0, 0, 295)
		UNDER[#UNDER + 1] = d * 1050
	end

	-- landed: standing (nobody has flown it yet, or its engines hold it in landing mode) with something close under the hull
	function ENT:AGPMoving()
		self:AGPDockPair()
		if (CurTime() >= (self.AGPNextLook or 0)) then
			self.AGPNextLook = CurTime() + 0.5
			local landed = (self.LandingMode or not self.Inflight) and self:GetVelocity():Length() < 40
			if (landed) then
				local down = -self:GetUp()
				landed = false
				for _, at in ipairs(UNDER) do
					local from = self:LocalToWorld(at)
					if (util.TraceLine({ start = from, endpos = from + down * 250, filter = self }).Hit) then landed = true break end
				end
			end
			self.AGPLanded = landed
			self.AGPClampTo = landed and self:AGPClampRoom() or 0
		end
		self:AGPMovePart("shells", self.AGPLanded and 1 or 0, 0.35)
		self:AGPMovePart("clamps", self.AGPClampTo or 0, 0.4)
	end

	if (StarGate and StarGate.CAP_GmodDuplicator) then
		duplicator.RegisterEntityClass("sg_vehicle_raship", StarGate.CAP_GmodDuplicator, "Data")
	end
end

if CLIENT and AGP and AGP.MothershipKeys then
	AGP.MothershipKeys("RaShip")

	-- the portal in the front has its own lamp
	function ENT:AGPClientThink()
		if (self:GetPos():DistToSqr(EyePos()) > 49000000) then return end
		local d = DynamicLight(self:EntIndex())
		if (not d) then return end
		d.pos = self:LocalToWorld(Vector(1160, 0, 400))
		d.r, d.g, d.b, d.brightness, d.size, d.decay, d.dietime = 255, 190, 110, 2, 700, 1000, CurTime() + 0.5
	end
end
