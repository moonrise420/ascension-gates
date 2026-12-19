--[[
	Destiny (the Ancient ship of Stargate Universe) - Ascension Gates' own code. Model and
	code are ours (EAP's model and code are gone). The class name stays "sg_vehicle_destiny", so
	saves and dupes keep working. Built on:
	  * the ship base sg_vehicle_base (CAP, RononDex): flying, getting in / out, the camera
	  * CAP's energy_pulse (aVoN, Madman07) for the shots, in Destiny's yellow
	  * CAP's Destiny main weapon models (Madman07, Rafael De Jongh: models/madman07/main_weapon), hung under the hull
	  * our own ship systems (lua/autorun/agp_ship_shield.lua, agp_ship_hyperdrive.lua): shield, hull damage,
	    aiming, FTL drive, the Supergate / Stargate dial menu
	Weapons as in the series: the main weapon under the hull (three big barrels side by side, a shorter, wider one
	below them) fires straight ahead; the triple-barrelled turrets along the hull (dorsal and ventral) shoot at the
	crosshair. Shield in Destiny's yellow.
	Keys: Mouse1 main weapon, hold Mouse2 = turrets at the crosshair, G shield,
	H FTL drive (hold), R dial menu, 1 bridge view.
	The walk-in Destiny (Destiny 2.0): 1 = the ship menu (agp_destiny_menu.lua), the noclip key (V) = the cockpit view from
	the command chair, out through the bridge window of the inside (first person "clearly from inside, able to see
	something"; 1 must never change the view there).
]]
ENT.Type = "vehicle"
ENT.Base = "sg_vehicle_base"
ENT.Spawnable = false -- in our spawn tab
ENT.PrintName = "Destiny"
if (SGLanguage ~= nil and SGLanguage.GetMessage ~= nil) then ENT.PrintName = SGLanguage.GetMessage("ent_ship_destiny") end
ENT.Author = "Ascension Gates"
ENT.Category = "Ships"
if (SGLanguage ~= nil and SGLanguage.GetMessage ~= nil) then ENT.Category = SGLanguage.GetMessage("cat_capital_ship") end
ENT.AGPHudEntHealth = true      -- the HUD shows ship.EntHealth
ENT.AGPHullInEntHealth = true   -- AGP.ShipHullDamage keeps the hull in ship.EntHealth
ENT.AGPSupergateDHD = true      -- R: dial menu of the nearest Supergate (or Stargate)
ENT.AGPHyperRange = 30000       -- FTL drive (H): longest jump
ENT.AGPHyperFTL = true          -- Destiny's FTL sounds, the short blue-white flash
ENT.AGPCamBack, ENT.AGPCamUp = 1.1, 0.2
list.Set("CAP.Entity", ENT.PrintName, ENT)

-- our own model, designed after the series
local MODEL = "models/agp/destiny/agp_destiny.mdl"
function ENT:AGPModel() return MODEL end

-- the shield bubble: a flat ellipsoid over the hull, wide enough for the wing tips; yellow as in the series
ENT.AGPShield = { model = "models/iziraider/shields/4x4x3.mdl", yaw = 0, offset = Vector(-2, 0, 48), scale = Vector(1.22, 0.9, 0.26), color = { 1, 0.8, 0.35 } }   -- fitted round every point of the hull (balance,
-- the series' order: Ori > O'Neill > Aurora > Daedalus > Destiny > Prometheus > Al'kesh > Tel'tak) the shield holds
-- 24000 damage (a beam: 24 s)
ENT.AGPShieldHP, ENT.AGPShieldBeamTime = 24000, 24

local HULL = 24000
local YELLOW = Color(255, 210, 90)

-- the main weapon: CAP's Destiny main weapon, put together as CAP's sg_turret_destmain does (stand, turning housing
-- at +17, barrels turned round: they fire along the stand's +X), then hung upside down under the neck at GUN_SCALE,
-- the stand flush on the mounting plate of our model (no gap between weapon and hull). Parts: { model,
-- position on the stand, angles }; MUZZLE_AT: the muzzle of each barrel on the stand.
local GUN_ORIGIN, GUN_SCALE, GUN_FLIP = Vector(0, 0, -33.9), 0.38, Angle(0, 0, 180)
local MW = "models/madman07/main_weapon/"
local GUN_PARTS = {
	{ MW .. "main_stand.mdl", Vector(0, 0, 0), Angle(0, 0, 0) },
	{ MW .. "main_turn.mdl", Vector(0, 0, 17), Angle(0, 180, 0) },
	{ MW .. "big_barrel.mdl", Vector(20, 60, 87), Angle(0, 180, 0), MW .. "big_barrel_light.mdl", 1 },
	{ MW .. "big_barrel.mdl", Vector(20, 0, 87), Angle(0, 180, 0), MW .. "big_barrel_light.mdl", 2 },
	{ MW .. "big_barrel.mdl", Vector(20, -60, 87), Angle(0, 180, 0), MW .. "big_barrel_light.mdl", 3 },
	{ MW .. "small_barrel.mdl", Vector(20, 0, 161), Angle(0, 180, 0), MW .. "small_barrel_light.mdl", 4 },
}
local MUZZLE_AT = { Vector(712, 60, 87), Vector(712, 0, 87), Vector(712, -60, 87), Vector(336, 0, 161) }

-- a point on the weapon's stand -> ship model space
local function gunLocal(p)
	local pos = LocalToWorld(p * GUN_SCALE, Angle(), GUN_ORIGIN, GUN_FLIP)
	return pos
end

-- model space (+X = bow, +Y = port; measured on agp_destiny.mdl): the turrets with the side they face (1 = up, -1 = down)
local TURRETS = {
	{ Vector(640, -32, 39), 1 }, { Vector(640, 32, 39), 1 }, { Vector(440, -41, 40), 1 }, { Vector(440, 41, 40), 1 },
	{ Vector(240, -51, 40), 1 }, { Vector(240, 51, 40), 1 }, { Vector(40, -64, 40), 1 }, { Vector(40, 64, 40), 1 },
	{ Vector(-300, -115, 56), 1 }, { Vector(-300, 115, 56), 1 }, { Vector(-430, -220, 36), 1 }, { Vector(-430, 220, 36), 1 },
	{ Vector(-640, -420, 36), 1 }, { Vector(-640, 420, 36), 1 }, { Vector(-700, -250, 36), 1 }, { Vector(-700, 250, 36), 1 },
	{ Vector(560, -36, -27), -1 }, { Vector(560, 36, -27), -1 }, { Vector(420, -42, -27), -1 }, { Vector(420, 42, -27), -1 },
	{ Vector(-160, -90, -31), -1 }, { Vector(-160, 90, -31), -1 }, { Vector(-420, -200, -34), -1 }, { Vector(-420, 200, -34), -1 },
	{ Vector(-640, -400, -33), -1 }, { Vector(-640, 400, -33), -1 },
}

-- what is drawn under the hull but had no collision, so it went into the ground where the ship lay: the main weapon
-- (client-side models, down to 107 under the hull's middle, 44 below the hull's collision) and the stern's keel fin
-- (down to 96, 43 below). Pieces in model space, measured on the models' vertices (suite dstfall); added to the model's
-- own collision.
local function box(x0, y0, z0, x1, y1, z1)
	local t = {}
	for _, x in ipairs({ x0, x1 }) do for _, y in ipairs({ y0, y1 }) do for _, z in ipairs({ z0, z1 }) do t[#t + 1] = Vector(x, y, z) end end end
	return t
end
local UNDER_HULL = {
	{ Vector(-52, -58, -39), Vector(-51, -60, -40), Vector(-51, -60, -34), Vector(-51, 60, -40), Vector(-51, 60, -34), Vector(-50, 61, -39),
		Vector(-13, -8, -104), Vector(-13, 10, -104), Vector(11, -6, -105), Vector(13, -8, -104), Vector(50, -61, -39), Vector(51, -60, -34),
		Vector(51, 60, -34), Vector(86, -43, -49), Vector(86, -43, -47), Vector(86, 43, -49), Vector(86, 43, -47), Vector(89, 17, -53),
		Vector(93, -26, -42), Vector(94, -27, -43), Vector(94, -26, -44), Vector(94, 27, -43) },   -- the weapon's stand and turning housing
	box(-23, -34, -77, 271, 34, -56),   -- the three big barrels
	box(-5, -12, -107, 128, 12, -84),   -- the small barrel below them
	{ Vector(-800, -7, -45), Vector(-800, 7, -45), Vector(-790, -7, -68), Vector(-790, 7, -68), Vector(-760, -7, -96), Vector(-760, 7, -96),
		Vector(-680, -7, -94), Vector(-680, 7, -94), Vector(-620, -7, -80), Vector(-620, 7, -80), Vector(-600, -7, -45), Vector(-600, 7, -45) },   -- the keel fin
}

if SERVER then
	AddCSLuaFile()

	-- the model's collision pieces plus UNDER_HULL (only the physics: traces, bullets and walking on the hull stay on the
	-- model's own collision as before)
	function ENT:AGPFullCollision()
		local ph = self:GetPhysicsObject()
		if (not IsValid(ph) or not ph.GetMeshConvexes) then return end
		local convexes = {}
		for _, conv in ipairs(ph:GetMeshConvexes() or {}) do
			local pts = {}
			for _, v in ipairs(conv) do pts[#pts + 1] = v.pos end
			if (#pts >= 4) then convexes[#convexes + 1] = pts end
		end
		if (#convexes == 0) then return end
		for _, piece in ipairs(UNDER_HULL) do convexes[#convexes + 1] = piece end
		if (self:PhysicsInitMultiConvex(convexes) == false) then self:PhysicsInit(SOLID_VPHYSICS) return end
		ph = self:GetPhysicsObject()
		if (IsValid(ph)) then ph:SetMaterial("metal") end
		self.AGPUnderHull = true
	end

	-- a new ship from the spawn menu: level, its lowest point 2 units over the highest ground under it, and frozen there
	-- until someone flies it (Enter unfreezes it). Before, it was dropped from 260 units, rocked, and lay with the weapon
	-- and fin in the ground; on a slope it could slide.
	local LOW
	function ENT:AGPPlaceOnGround(top)
		local ph = self:GetPhysicsObject()
		if (not IsValid(ph)) then return end
		if (not LOW) then   -- the lowest collision point per 40-unit cell (the same for every Destiny)
			local cells = {}
			for _, conv in ipairs(ph:GetMeshConvexes() or {}) do
				for _, v in ipairs(conv) do
					local p = v.pos
					local k = math.floor(p.x / 40) .. ":" .. math.floor(p.y / 40)
					if (not cells[k] or p.z < cells[k].z) then cells[k] = p end
				end
			end
			LOW = {}
			for _, p in pairs(cells) do LOW[#LOW + 1] = p end
		end
		local need
		for _, p in ipairs(LOW) do
			local w = self:LocalToWorld(p)
			local tr = util.TraceLine({ start = Vector(w.x, w.y, top), endpos = Vector(w.x, w.y, w.z - 4000), mask = MASK_SOLID_BRUSHONLY })
			if (tr.Hit and not tr.StartSolid) then
				local d = tr.HitPos.z + 2 - w.z
				if (not need or d > need) then need = d end
			end
		end
		if (need) then self:SetPos(self:GetPos() + Vector(0, 0, need)) end
		ph:EnableMotion(false)
		ph:Sleep()
		self.HoverPos = self:GetPos()
	end

	function ENT:SpawnFunction(ply, tr)
		if (not tr.HitWorld) then return end
		local limit = GetConVar("CAP_ships_max")
		if (limit and ply:GetCount("CAP_ships") + 1 > limit:GetInt()) then
			ply:SendLua("GAMEMODE:AddNotify(SGLanguage.GetMessage(\"entity_limit_ships\"), NOTIFY_ERROR, 5); surface.PlaySound(\"buttons/button2.wav\")")
			return
		end
		local e = ents.Create("sg_vehicle_destiny")
		e:SetPos(tr.HitPos + Vector(0, 0, 260))
		e:SetAngles(Angle(0, ply:GetAimVector():Angle().y, 0))
		e:Spawn()
		e:Activate()
		e:SetVar("Owner", ply)
		ply:AddCount("CAP_ships", e)
		local top = tr.HitPos.z + 600
		e:AGPPlaceOnGround(top)
		-- (the spawn menu then moves a big ship ahead, off the player: placed again where it ends up)
		timer.Simple(0, function() if (IsValid(e) and not e.Inflight) then e:AGPPlaceOnGround(math.max(top, e:GetPos().z + 300)) end end)
		return e
	end

	function ENT:Initialize()
		self:SetModel(self:AGPModel())
		self:PhysicsInit(SOLID_VPHYSICS)
		self:AGPFullCollision()
		self:SetMoveType(MOVETYPE_VPHYSICS)
		self:SetSolid(SOLID_VPHYSICS)
		self:SetUseType(SIMPLE_USE)
		self:StartMotionController()
		self.Vehicle = "Destiny"
		self.EntHealth, self.MaxHealth = HULL, HULL
		self.ExitPos = self:GetPos() + Vector(0, 0, 250)
		self.On, self.Roll = 0, 0
		self.HoverPos, self.NextLand = self:GetPos(), CurTime()   -- what the base's Initialize sets (the LAND key needs it)
		-- flight: a long, heavy ship - slow to speed up and to turn
		self.Accel = { FWD = 0, RIGHT = 0, UP = 0, SpeedForward = 7, SpeedRight = 4, SpeedUp = 4 }
		self.ForwardSpeed, self.BackwardSpeed = 1500, -400
		self.MaxSpeed, self.RightSpeed, self.UpSpeed = 2000, 500, 500
		self.RollSpeed = 2.5
		self.Hover, self.GoesRight, self.GoesUp, self.CanRoll = true, true, true, true
		self.ShouldRotorwash = false
		self.NextMain, self.NextTurret, self.TurretIndex = 0, 0, 0
		-- the same Wire names as before (dupes keep their wiring), and a fire input
		if (self.CreateWireInputs) then self:CreateWireInputs("Fire", "Shield", "Hyperspace [VECTOR]") end
		if (self.CreateWireOutputs) then self:CreateWireOutputs("Health", "Shield Strength", "Shield Enabled") end
		local phys = self:GetPhysicsObject()
		if (IsValid(phys)) then
			phys:SetMass(50000)
			phys:EnableMotion(true)
			phys:Wake()
		end
		self:AGPSetWire("Health", HULL)
		-- the hull mends slowly while nothing hits it
		timer.Create("AGP.DestinyRepair" .. self:EntIndex(), 2, 0, function()
			if (not IsValid(self)) then return end
			if (CurTime() - (self.AGPLastHit or 0) > 10 and self.EntHealth < HULL) then
				self.EntHealth = math.min(HULL, self.EntHealth + 50)
				self:AGPSetWire("Health", math.floor(self.EntHealth))
			end
		end)
	end

	function ENT:AGPSetWire(name, v)
		if (self.SetWire) then self:SetWire(name, v) end
	end

	function ENT:OnTakeDamage(dmg)
		if (self.AGPHyperTravelling) then return end   -- away in FTL (walk-in Destiny): nothing reaches it
		self.AGPLastHit = CurTime()
		self:AGPHullDamage(dmg)
		self:AGPSetWire("Health", math.max(0, math.floor(self.EntHealth or 0)))
	end

	function ENT:OnRemove()
		self.AGPRemoving = true
		timer.Remove("AGP.DestinyRepair" .. self:EntIndex())
		if (AGP and AGP.ShipShieldRemove) then AGP.ShipShieldRemove(self) end
		if (self.AGPWalkIn and AGP and AGP.DestinyWalkIn) then AGP.DestinyWalkIn.Removed(self) end   -- its interior and crew
		self.BaseClass.OnRemove(self)
	end

	-- the walk-in Destiny (lua/autorun/agp_destiny_walkin.lua, spawn entry "Destiny (walk-in)"): the same ship with a
	-- walkable inside, flown only from the bridge chair. E on its hull tells how to get in; getting up from the helm puts
	-- the pilot beside the chair. Without an inside (no room on the map) it flies with E like the plain one.
	function ENT:AGPMakeWalkIn(ply, data)
		if (AGP and AGP.DestinyWalkIn) then AGP.DestinyWalkIn.Make(self, ply, data) end
	end

	function ENT:Use(p)
		if (self.AGPWalkIn and IsValid(self.AGPInterior)) then
			if (IsValid(p) and p:IsPlayer() and AGP and AGP.DestinyWalkIn) then AGP.DestinyWalkIn.UseHull(self, p) end
			return
		end
		self.BaseClass.Use(self, p)
	end

	-- getting up from the helm (also while the ship flies, moves or turns): beside the command chair, on the floor of the
	-- bridge, checked with hull traces (agp_destiny_menu.lua M.StandUp, a player was put on the outer hull)
	function ENT:Exit(kill)
		local p = self.Pilot
		self.BaseClass.Exit(self, kill)
		if (kill or self.AGPRemoving or not self.AGPWalkIn or not IsValid(p) or not AGP) then return end
		local M = AGP.DestinyMenu
		if (M and M.StandUp and IsValid(self.AGPInterior)) then
			if (not M.StandUp(self, p)) and AGP.DestinyWalkIn then AGP.DestinyWalkIn.PutBack(self, p) end
		elseif (AGP.DestinyWalkIn) then AGP.DestinyWalkIn.PutBack(self, p) end
	end

	function ENT:ToggleShield()
		if (AGP and AGP.ShipShieldToggle) then AGP.ShipShieldToggle(self) end
	end

	function ENT:TriggerInput(k, v)
		if (k == "Fire") then self.WireFire = (v ~= 0)
		elseif (k == "Shield" and AGP and AGP.ShipShieldToggle) then AGP.ShipShieldToggle(self, v ~= 0)
		elseif (AGP and AGP.ShipHyperdriveInput and AGP.ShipHyperdriveInput(self, k, v)) then return
		elseif (self.BaseClass.TriggerInput) then self.BaseClass.TriggerInput(self, k, v) end
	end

	local function bolt(self, from, dir, size, speed, damage)
		local e = ents.Create("energy_pulse")
		if (not IsValid(e)) then return end
		self.AGPShotsFired = (self.AGPShotsFired or 0) + 1
		e:PrepareBullet(dir, 10, speed, size, { self })
		e:SetPos(from)
		e:SetOwner(self)
		e.Owner = self
		e:Spawn()
		e:Activate()
		e:SetColor(YELLOW)
		e.Damage = damage   -- its own damage (the size only sets the look)
	end

	-- one salvo of the main weapon: the three barrels one after the other, then the wide lower one with a heavier
	-- shot (in the series it charges and fires a little after the others). Straight ahead: it cannot turn sideways.
	function ENT:FireMain()
		if (self.AGPWeaponsOff) then return end   -- (walk-in Destiny: weapons switched off / no power, agp_destiny_menu.lua)
		if (CurTime() < self.NextMain) then return end
		self.NextMain = CurTime() + 2.5
		for i, m in ipairs(MUZZLE_AT) do
			timer.Simple(i == 4 and 0.55 or (i - 1) * 0.14, function()
				if (not IsValid(self)) then return end
				local from = self:LocalToWorld(gunLocal(m))
				-- AGP: still straight ahead, but within 8 degrees it meets the crosshair (the camera sits above and behind
				-- the guns, so dead ahead missed what the crosshair showed, most in the bridge view)
				local fwd = AGP.ShipAimCone and AGP.ShipAimCone(self, from, 8) or self:GetForward()
				bolt(self, from + fwd * 10, fwd, i == 4 and 40 or 25, 14000, i == 4 and 600 or 380)
				self:SetNWFloat("AGPGunShot" .. i, CurTime())
				self:EmitSound(i == 4 and "weapons/dest_main_cannon2.wav" or "weapons/dest_main_cannon.wav", 100, math.random(92, 105))
			end)
		end
	end

	-- the turrets: while Mouse2 is held, two at a time fire at the crosshair - the ones on the side (top / bottom) that
	-- faces it, taken in turn along the hull
	function ENT:FireTurrets(aim)
		if (self.AGPWeaponsOff) then return end   -- (walk-in Destiny: weapons switched off / no power, agp_destiny_menu.lua)
		if (CurTime() < self.NextTurret) then return end
		self.NextTurret = CurTime() + 0.4
		local up = self:GetUp()
		local fired = 0
		for _ = 1, #TURRETS do
			self.TurretIndex = self.TurretIndex % #TURRETS + 1
			local t = TURRETS[self.TurretIndex]
			local from = self:LocalToWorld(t[1])
			local dir = (aim - from):GetNormalized()
			if (dir:Dot(up) * t[2] > -0.05) then   -- not through the hull
				bolt(self, from + dir * 15, (dir + VectorRand() * 0.008):GetNormalized(), 10, 16000, 60)
				fired = fired + 1
				if (fired >= 2) then break end
			end
		end
		if (fired > 0) then self:EmitSound("weapons/dest_single.wav", 90, math.random(100, 115)) end
	end

	function ENT:Think()
		self.BaseClass.Think(self)
		if (AGP and AGP.ShipShieldThink) then AGP.ShipShieldThink(self) end
		if (AGP and AGP.ShipHyperdriveThink) then AGP.ShipHyperdriveThink(self) end
		self.ExitPos = self:GetPos() + self:GetUp() * 200
		local p = self.Pilot
		local away = self.AGPHyperTravelling   -- in FTL (walk-in Destiny): no shots
		if (IsValid(p) and self.Inflight and not away) then
			if (p:KeyDown(self.Vehicle, "FIRE")) then self:FireMain() end
			local aim = AGP and AGP.ShipAimPoint and AGP.ShipAimPoint(self)
			if (aim) then self:FireTurrets(aim) end
		end
		if (self.WireFire and not away) then self:FireMain() end
		self:AGPSetWire("Shield Enabled", self.AGPShielded and 1 or 0)
		local gen = AGP and AGP.ShipShieldGen and AGP.ShipShieldGen(self)
		self:AGPSetWire("Shield Strength", IsValid(gen) and math.floor(tonumber(gen.Strength) or 0) or 0)
		self:NextThink(CurTime() + 0.1)
		return true
	end

	if (StarGate and StarGate.CAP_GmodDuplicator) then
		duplicator.RegisterEntityClass("sg_vehicle_destiny", StarGate.CAP_GmodDuplicator, "Data")
	end
end

if CLIENT then
	if (StarGate == nil or StarGate.KeyBoard == nil or StarGate.KeyBoard.New == nil) then return end
	-- the keys, the same layout as the other big ships
	local KBD = StarGate.KeyBoard:New("Destiny")
	local B = StarGate.KeyBoard.BINDS
	KBD:SetDefaultKey("FWD", B["+forward"] or "W")
	KBD:SetDefaultKey("BACK", B["+back"] or "S")
	KBD:SetDefaultKey("LEFT", B["+moveleft"] or "A")
	KBD:SetDefaultKey("RIGHT", B["+moveright"] or "D")
	KBD:SetDefaultKey("UP", B["+jump"] or "SPACE")
	KBD:SetDefaultKey("DOWN", B["+duck"] or "CTRL")
	KBD:SetDefaultKey("SPD", B["+speed"] or "SHIFT")
	KBD:SetDefaultKey("RL", "MWHEELDOWN")
	KBD:SetDefaultKey("RR", "MWHEELUP")
	KBD:SetDefaultKey("RROLL", "MOUSE3")
	KBD:SetDefaultKey("FIRE", B["+attack"] or "MOUSE1")
	KBD:SetDefaultKey("TRACK", B["+attack2"] or "MOUSE2")
	KBD:SetDefaultKey("SHIELD", "G")
	KBD:SetDefaultKey("DHD", "R")
	KBD:SetDefaultKey("HYPERSPACE", "H")
	KBD:SetDefaultKey("LAND", "ENTER")
	KBD:SetDefaultKey("BOOM", "BACKSPACE")
	KBD:SetDefaultKey("VIEW", "1")
	KBD:SetDefaultKey("Z+", "UPARROW")
	KBD:SetDefaultKey("Z-", "DOWNARROW")
	KBD:SetDefaultKey("A+", "LEFTARROW")
	KBD:SetDefaultKey("A-", "RIGHTARROW")
	KBD:SetDefaultKey("EXIT", B["+use"] or "E")

	ENT.Sounds = { Engine = Sound("eap/ship/moteur/destiny.wav") }

	function ENT:Initialize()
		self.BaseClass.Initialize(self)
		self.KBD = self.KBD or KBD:CreateInstance(self)
		self.Vehicle = "Destiny"
		self.Dist, self.UDist = -900, 220
		-- the main weapon hangs a little below the hull's box
		local mn, mx = self:OBBMins(), self:OBBMaxs()
		self:SetRenderBounds(mn - Vector(0, 0, 12), mx)
	end

	local function piloting(self)
		local ship = LocalPlayer():GetNWEntity("ScriptedVehicle", NULL)
		return IsValid(ship) and ship == self
	end

	-- the drive along the stern: 16 modules in a line; while it flies forward they glow blue-white, a little blurred
	-- (seen by everyone)
	local DRIVE = { Vector(-647, 626, -15), Vector(-713, 562, -9), Vector(-770, 490, -5), Vector(-814, 409, -2), Vector(-844, 321, -2),
		Vector(-866, 231, -2), Vector(-880, 139, -2), Vector(-887, 46, -2), Vector(-887, -46, -2), Vector(-880, -139, -2),
		Vector(-866, -231, -2), Vector(-844, -321, -2), Vector(-814, -409, -2), Vector(-770, -490, -5), Vector(-713, -562, -9),
		Vector(-647, -626, -15) }
	-- the main weapon's parts: client-side models of CAP's main weapon, drawn with the ship; a barrel glows for a
	-- moment after it fired
	local function gunModel(self, key, mdl)
		self.AGPGunModels = self.AGPGunModels or {}
		local cm = self.AGPGunModels[key]
		if (not IsValid(cm)) then
			cm = ClientsideModel(mdl, RENDERGROUP_OPAQUE)
			if (not IsValid(cm)) then return end
			cm:SetNoDraw(true)
			cm:SetModelScale(GUN_SCALE, 0)
			self.AGPGunModels[key] = cm
		end
		return cm
	end
	function ENT:DrawMainWeapon()
		for i, part in ipairs(GUN_PARTS) do
			local lp, la = LocalToWorld(part[2] * GUN_SCALE, part[3], GUN_ORIGIN, GUN_FLIP)
			local wp, wa = LocalToWorld(lp, la, self:GetPos(), self:GetAngles())
			local cm = gunModel(self, i, part[1])
			if (cm) then cm:SetPos(wp); cm:SetAngles(wa); cm:SetupBones(); cm:DrawModel() end
			local since = part[5] and CurTime() - self:GetNWFloat("AGPGunShot" .. part[5], -10)
			if (since and since < 0.7) then
				local glow = gunModel(self, "l" .. i, part[4])
				if (glow) then
					glow:SetPos(wp); glow:SetAngles(wa); glow:SetupBones()
					render.SetBlend(1 - since / 0.7); glow:DrawModel(); render.SetBlend(1)
				end
			end
		end
	end

	function ENT:OnRemove()
		for _, cm in pairs(self.AGPGunModels or {}) do if (IsValid(cm)) then cm:Remove() end end
		self.AGPGunModels = nil
		if (self.BaseClass.OnRemove) then self.BaseClass.OnRemove(self) end
	end

	function ENT:Draw()
		self.BaseClass.Draw(self)
		self:DrawMainWeapon()
	end
	ENT.RenderGroup = RENDERGROUP_BOTH
	function ENT:DrawTranslucent()
		self:AGPEngineLine(DRIVE, { 170, 205, 255 }, 22)
	end

	-- the walk-in Destiny's cockpit view: from the command chair of the inside, out through the bridge window (an
	-- agp_portal: it shows the view ahead of the bow). The view angle is the aim turned from the hull into the inside's
	-- frame, so the window shows where the ship flies.
	local function walkInside(self) return self:GetNWBool("AGPWalkInside") end
	local function cockpitEye(self)
		local it = self:GetNWEntity("AGPInterior", NULL)
		if (not IsValid(it) or it:IsDormant()) then return end
		local M = AGP and AGP.DestinyMenu
		return it, it:LocalToWorld(M and M.COCKPIT_EYE or Vector(3016, 0, 66))
	end
	function ENT:AGPCockpitView(aimVec)
		if (not walkInside(self)) then return end
		local it, eye = cockpitEye(self)
		if (not it) then return end
		return eye, it:LocalToWorldAngles(self:WorldToLocalAngles(aimVec:Angle()))
	end
	-- (agp_ship_aim.lua: in the cockpit view the crosshair's line starts at the bridge of the hull, along the aim)
	function ENT:AGPAimCamera()
		if (not (walkInside(self) and self.FirstPerson and cockpitEye(self))) then return end
		local mx = self:OBBMaxs()
		return self:LocalToWorld(Vector(mx.x * 0.8, 0, mx.z * 0.5)), LocalPlayer():GetAimVector()
	end
	-- the walk-in pilot: the noclip key (V) switches the cockpit view (1 is the ship menu there)
	hook.Add("PlayerBindPress", "AGP.DestinyCockpitKey", function(ply, bind, pressed)
		if (bind ~= "noclip") then return end
		local ship = ply:GetNWEntity("ScriptedVehicle", NULL)
		if (not (IsValid(ship) and ship:GetClass() == "sg_vehicle_destiny" and walkInside(ship))) then return end
		if (pressed) then ship.FirstPerson = not ship.FirstPerson end
		return true
	end)

	function ENT:Think()
		self.BaseClass.Think(self)
		local mine = piloting(self)
		self.KBD:SetActive(mine)
		if (not mine) then return end
		local p = LocalPlayer()
		-- camera distance / height on the arrow keys, bridge view on 1
		if (p:KeyDown("Destiny", "Z+")) then self.Dist = self.Dist - 10 elseif (p:KeyDown("Destiny", "Z-")) then self.Dist = self.Dist + 10 end
		if (p:KeyDown("Destiny", "A+")) then self.UDist = self.UDist + 10 elseif (p:KeyDown("Destiny", "A-")) then self.UDist = self.UDist - 10 end
		if (walkInside(self)) then   -- (1 = the ship menu; the view: the noclip key, or V when nothing is bound to noclip)
			if (not input.LookupBinding("noclip")) then
				local v = input.IsKeyDown(KEY_V) and not vgui.GetKeyboardFocus() and not gui.IsGameUIVisible()
				if (v and not self.AGPViewHeld) then self.FirstPerson = not self.FirstPerson end
				self.AGPViewHeld = v
			end
			return
		end
		local view = p:KeyDown("Destiny", "VIEW")
		if (view and not self.AGPViewHeld) then self.FirstPerson = not self.FirstPerson end
		self.AGPViewHeld = view
	end
end
