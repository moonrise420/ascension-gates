--[[
	The Goa'uld motherships' shared part (Ra's ship, Apophis' and Anubis' motherships) - Ascension Gates' own code.
	Built on:
	  * the ship base sg_vehicle_base (CAP, RononDex): flying, getting in / out, the camera
	  * CAP's energy_pulse (aVoN, Madman07) for the shots
	  * our own ship systems (lua/autorun/agp_ship_shield.lua, agp_ship_hyperdrive.lua, agp_ship_aim.lua): shield, hull
	    damage, aiming, the volley, hyperdrive, the Supergate / Stargate dial menu
	A ship sets (model space, +X = the front):
	  AGPModelPath, AGPLayout (key layout), AGPHull, AGPShield, AGPShieldHP, AGPSpawnUp (its middle above the ground),
	  AGPClear (radius kept free of the player on spawning), AGPGuns { points }, AGPGunEvery (s), AGPGunDamage,
	  AGPVolley (for AGP.ShipVolley; nil: no volley), AGPSpeeds { forward, back, boost, sideways, up }
	  optional: AGPMoving(self) (server, every 0.1 s: the moving parts), AGPSecond(self, pilot) (server: its own Mouse2)
	Keys: Mouse1 cannons, Mouse2 volley (Anubis: the dome weapon), G shield, H hyperdrive (hold), R dial menu, 1 view.
]]
ENT.Type = "vehicle"
ENT.Base = "sg_vehicle_base"
ENT.PrintName = "Goa'uld Mothership Base"
ENT.Author = "Ascension Gates"
ENT.Category = "Ships"
ENT.Spawnable = false
ENT.AdminSpawnable = false
ENT.AGPHudEntHealth = true      -- the HUD shows ship.EntHealth
ENT.AGPGunSound = "weapons/hatak_fire.mp3"
ENT.AGPHullInEntHealth = true   -- AGP.ShipHullDamage keeps the hull in ship.EntHealth
ENT.AGPSupergateDHD = true      -- R: dial menu of the nearest Supergate (or Stargate)
ENT.AGPRoundHull = true         -- the jump checks the hull's own outline, not its box
ENT.AGPHyperRange = 30000       -- hyperdrive (H): longest jump
ENT.AGPMothership = true
ENT.AutomaticFrameAdvance = true   -- (without it the clients see a moving part jump or stand still)
DEFINE_BASECLASS("sg_vehicle_base")

function ENT:AGPModel() return self.AGPModelPath end

if SERVER then
	if (StarGate == nil or StarGate.CheckModule == nil or not StarGate.CheckModule("ship")) then return end
	AddCSLuaFile()

	function ENT:SpawnFunction(ply, tr, class)
		if (not tr.HitWorld or not self.AGPModelPath) then return end
		local limit = GetConVar("CAP_ships_max")
		if (limit and ply:GetCount("CAP_ships") + 1 > limit:GetInt()) then
			ply:SendLua("GAMEMODE:AddNotify(SGLanguage.GetMessage(\"entity_limit_ships\"), NOTIFY_ERROR, 5); surface.PlaySound(\"buttons/button2.wav\")")
			return
		end
		local e = ents.Create(class or self.ClassName)
		e:SetPos(tr.HitPos + Vector(0, 0, self.AGPSpawnUp))
		e:SetAngles(Angle(0, ply:GetAimVector():Angle().y, 0))
		e:Spawn()
		e:Activate()
		if (StarGate.SpawnClear) then StarGate.SpawnClear(ply, e, self.AGPClear) end   -- not on top of the player
		e.HoverPos = e:GetPos()
		e:SetVar("Owner", ply)
		ply:AddCount("CAP_ships", e)
		return e
	end

	function ENT:Initialize()
		self:SetModel(self:AGPModel())
		self:PhysicsInit(SOLID_VPHYSICS)
		self:SetMoveType(MOVETYPE_VPHYSICS)
		self:SetSolid(SOLID_VPHYSICS)
		self:SetUseType(SIMPLE_USE)
		self:StartMotionController()
		self:ResetSequence(math.max(0, self:LookupSequence("idle")))
		self.Vehicle = self.AGPLayout
		-- the server's settings (Stargate > Config > AGP Ships): how strong the hull and the shield of a new ship are, in %
		local cv = GetConVar("agp_mothership_health")
		local k = cv and math.Clamp(cv:GetInt(), 25, 400) / 100 or 1
		local class = scripted_ents.Get(self:GetClass()) or self
		self.AGPHull = math.Round(class.AGPHull * k)
		self.AGPShieldHP, self.AGPShieldBeamTime = math.Round(class.AGPShieldHP * k), class.AGPShieldBeamTime * k
		self.EntHealth, self.MaxHealth = self.AGPHull, self.AGPHull
		self.On, self.Roll = 0, 0
		self.HoverPos, self.NextLand = self:GetPos(), CurTime()   -- what the base's Initialize sets (the LAND key needs it)
		local v = self.AGPSpeeds
		self.Accel = { FWD = 0, RIGHT = 0, UP = 0, SpeedForward = 8, SpeedRight = 6, SpeedUp = 6 }
		self.ForwardSpeed, self.BackwardSpeed = v[1], -v[2]
		self.MaxSpeed, self.RightSpeed, self.UpSpeed = v[3], v[4], v[5]
		self.RollSpeed = 5
		self.Hover, self.GoesRight, self.GoesUp, self.CanRoll = true, true, true, true
		self.NextGuns, self.GunIndex = 0, 0
		self.AGPPart = {}
		local ins = { "Fire", "Target [VECTOR]", "Shield", "Hyperspace [VECTOR]" }
		if (self.AGPSecond) then table.insert(ins, 2, self.AGPSecondWire or "Dome Weapon") end
		if (self.CreateWireInputs) then self:CreateWireInputs(unpack(ins)) end
		if (self.CreateWireOutputs) then self:CreateWireOutputs("Health", "Shield Strength", "Shield Enabled") end
		local phys = self:GetPhysicsObject()
		if (IsValid(phys)) then
			phys:SetMass(10000)
			phys:EnableDrag(false)   -- the engine's air drag holds a hull this wide so hard that it could not turn at all
			phys:EnableMotion(false)   -- stays where it was spawned until someone flies it
			phys:Wake()
		end
		self:AGPSetWire("Health", self.AGPHull)
	end

	function ENT:AGPSetWire(name, v)
		if (self.SetWire) then self:SetWire(name, v) end
	end

	function ENT:OnTakeDamage(dmg)
		self:AGPHullDamage(dmg)
		self:AGPSetWire("Health", math.max(0, math.floor(self.EntHealth or 0)))
	end

	function ENT:OnRemove()
		if (AGP and AGP.ShipShieldRemove) then AGP.ShipShieldRemove(self) end
		BaseClass.OnRemove(self)
	end

	function ENT:ToggleShield()
		if (AGP and AGP.ShipShieldToggle) then AGP.ShipShieldToggle(self) end
	end

	function ENT:TriggerInput(k, v)
		if (k == "Fire") then self.WireFire = (v ~= 0)
		elseif (k == (self.AGPSecondWire or "Dome Weapon")) then self.WireSecond = (v ~= 0)
		elseif (k == "Target") then
			v = AGP.WireClean and AGP.WireClean(v) or v
			self.WireTarget = (isvector(v) and v ~= Vector(0, 0, 0)) and Vector(v) or nil
		elseif (k == "Shield" and AGP and AGP.ShipShieldToggle) then AGP.ShipShieldToggle(self, v ~= 0)
		elseif (AGP and AGP.ShipHyperdriveInput) then AGP.ShipHyperdriveInput(self, k, v) end
	end

	-- where the guns shoot: the pilot's crosshair, else the Wire target, else straight ahead
	-- A crosshair on the ground under the ship lies behind the guns: they may shoot down at it, only never level backwards
	function ENT:AGPAimAt(from)
		local at = AGP.ShipCrosshair(self) or (not IsValid(self.Pilot) and self.WireTarget) or nil
		if (at) then
			local d = (at - from):GetNormalized()
			if (d:Dot(self:GetUp()) < -0.3) then return d end
		end
		if (not IsValid(self.Pilot) and self.WireTarget) then return AGP.ShipAimClamp(self, self.WireTarget - from) end
		return AGP.ShipAimCone(self, from)
	end

	-- the server's setting for the strength of their weapons (1 = as made)
	function ENT:AGPForce()
		local cv = GetConVar("agp_mothership_damage")
		return cv and math.Clamp(cv:GetInt(), 0, 400) / 100 or 1
	end

	function ENT:FireGuns()
		if (CurTime() < self.NextGuns) then return end
		self.NextGuns = CurTime() + self.AGPGunEvery
		self.GunIndex = self.GunIndex % #self.AGPGuns + 1
		local from = self:LocalToWorld(self.AGPGuns[self.GunIndex])
		local dir = self:AGPAimAt(from)
		local e = ents.Create("energy_pulse")
		if (not IsValid(e)) then return end
		self.AGPShotsFired = (self.AGPShotsFired or 0) + 1
		e:PrepareBullet(dir, 10, 16000, 10, { self })
		e:SetNWFloat("AGPShotLook", self.AGPShotLook or 4)
		e:SetPos(from + dir * 30)
		e:SetOwner(self)
		e.Owner = self
		e:Spawn()
		e:Activate()
		e:SetColor(Color(math.random(230, 255), 190, 110))
		e.Damage = self.AGPGunDamage * self:AGPForce()
		-- from the ship and louder: played at the gun, 1500 units and more from its pilot's camera, nobody aboard heard it
		self:EmitSound(self.AGPGunSound, 115, math.random(96, 104), 1, CHAN_AUTO)
	end

	-- the heavy sound of the hull setting down: once, when it was moving and now stands still with something right under it
	function ENT:AGPTouchdown()
		local v = self:GetVelocity():Length()
		if (v > 120) then self.AGPWasUp = true return end
		if (not self.AGPWasUp or v > 40 or (self.Inflight and not self.LandingMode) or CurTime() < (self.AGPNextDown or 0)) then return end
		self.AGPNextDown = CurTime() + 0.3
		local mid = self:OBBCenter()
		local from, to = self:LocalToWorld(mid), self:LocalToWorld(Vector(mid.x, mid.y, self:OBBMins().z - 80))
		if (not util.TraceLine({ start = from, endpos = to, filter = function(e) return not AGP.ShipPart(self, e) end }).Hit) then return end
		self.AGPWasUp = false
		self:EmitSound("doors/heavy_metal_stop1.wav", 105, 100, 1, CHAN_AUTO)
	end

	-- a moving part (a pose parameter of the model) goes to `to` at `speed` a second
	function ENT:AGPMovePart(name, to, speed)
		local now = CurTime()
		local p = self.AGPPart[name] or { at = 0, t = now }
		-- its sounds (ENT.AGPPartSounds[name]): open / close when it sets off, stop when it has arrived
		local s = self.AGPPartSounds and self.AGPPartSounds[name]
		if (s and (to > 0) ~= (p.out or false)) then
			p.out, p.going = to > 0, to > 0
			local start = p.out and s.open or not p.out and s.close
			if (start) then self:EmitSound(start, 105, 100, 1, CHAN_AUTO) end
		end
		if (p.to ~= to) then p.to = to; self:SetNWFloat("AGPPartTo_" .. name, to); self:SetNWFloat("AGPPartV_" .. name, speed) end
		p.at = math.Approach(p.at, to, speed * math.min(now - p.t, 0.5))
		p.t = now
		self.AGPPart[name] = p
		if (p.going and p.at == to) then p.going = false if (s and s.stop) then self:EmitSound(s.stop, 105, 100, 1, CHAN_AUTO) end end
		if (p.at ~= p.sent) then p.sent = p.at; self:SetPoseParameter(name, p.at); self:SetNWFloat("AGPPart_" .. name, p.at) end
		return p.at
	end

	function ENT:Think()
		BaseClass.Think(self)
		if (AGP and AGP.ShipShieldThink) then AGP.ShipShieldThink(self) end
		if (AGP and AGP.ShipHyperdriveThink) then AGP.ShipHyperdriveThink(self) end
		if (self.AGPMoving) then self:AGPMoving() end
		self:AGPTouchdown()
		local p = self.Pilot
		if (IsValid(p) and self.Inflight) then
			if (p:KeyDown(self.Vehicle, "FIRE")) then self:FireGuns() end
			if (self.AGPSecond) then self:AGPSecond(p)
			elseif (self.AGPVolley and AGP.ShipVolley) then
				local before = self.AGPNextVolley
				local f = self:AGPForce()
				if (not self.AGPVolleyNow or self.AGPVolleyForce ~= f) then
					self.AGPVolleyNow, self.AGPVolleyForce = table.Copy(self.AGPVolley), f
					self.AGPVolleyNow.damage = self.AGPVolley.damage * f
					self.AGPVolleyNow.look = self.AGPShotLook or 4
				end
				AGP.ShipVolley(self, self.AGPVolleyNow)
				if (self.AGPNextVolley ~= before) then self.AGPShotsFired = (self.AGPShotsFired or 0) + self.AGPVolley.count end
			end
		elseif (self.AGPSecond) then self:AGPSecond(nil) end
		if (self.WireFire) then self:FireGuns() end
		self:AGPSetWire("Shield Enabled", self.AGPShielded and 1 or 0)
		local gen = AGP and AGP.ShipShieldGen and AGP.ShipShieldGen(self)
		self:AGPSetWire("Shield Strength", IsValid(gen) and math.floor(tonumber(gen.Strength) or 0) or 0)
		self:NextThink(CurTime() + 0.1)
		return true
	end

	-- a hull this high above the ground is out of reach for the USE key: it also works on a mothership up to 900 units away
	hook.Add("KeyPress", "AGP.MothershipUse", function(ply, key)
		if (key ~= IN_USE or not ply:Alive() or ply:InVehicle() or IsValid(ply:GetNetworkedEntity("ScriptedVehicle", NULL))) then return end
		local from = ply:EyePos()
		local tr = util.TraceLine({ start = from, endpos = from + ply:GetAimVector() * 900, filter = function(e)
			if (e == ply) then return false end
			local up = e:GetParent()
			return not (IsValid(up) and AGP.ShipPart and (up.AGPMothership or (IsValid(up:GetParent()) and up:GetParent().AGPMothership)))
		end })
		local ship = tr.Entity
		if (not IsValid(ship) or not ship.AGPMothership or ship.Inflight or tr.HitPos:Distance(from) < 80) then return end   -- (near: the normal USE)
		if (hook.Run("PlayerUse", ply, ship) == false) then return end
		ship:Use(ply)
	end)
end

if CLIENT then
	if (StarGate == nil or StarGate.KeyBoard == nil or StarGate.KeyBoard.New == nil) then return end

	-- a ship's key layout (its own, so each can be changed for itself)
	function AGP.MothershipKeys(layout)
		local KBD = StarGate.KeyBoard:New(layout)
		local B = StarGate.KeyBoard.BINDS
		for _, k in ipairs({ { "FWD", "+forward", "W" }, { "BACK", "+back", "S" }, { "LEFT", "+moveleft", "A" }, { "RIGHT", "+moveright", "D" },
			{ "UP", "+jump", "SPACE" }, { "DOWN", "+duck", "CTRL" }, { "SPD", "+speed", "SHIFT" }, { "FIRE", "+attack", "MOUSE1" },
			{ "TRACK", "+attack2", "MOUSE2" }, { "EXIT", "+use", "E" } }) do KBD:SetDefaultKey(k[1], B[k[2]] or k[3]) end
		for k, v in pairs({ RL = "MWHEELDOWN", RR = "MWHEELUP", RROLL = "MOUSE3", SHIELD = "G", DHD = "R", HYPERSPACE = "H", LAND = "ENTER",
			BOOM = "BACKSPACE", VIEW = "1", ["Z+"] = "UPARROW", ["Z-"] = "DOWNARROW", ["A+"] = "LEFTARROW", ["A-"] = "RIGHTARROW" }) do KBD:SetDefaultKey(k, v) end
		return KBD
	end

	ENT.RenderGroup = RENDERGROUP_BOTH
	ENT.Sounds = { Engine = Sound("glider/deathglideridleoutside.wav") }

	function ENT:Initialize()
		BaseClass.Initialize(self)
		-- (the layout from the list of layouts, never a field of ENT: the game copies ENT's tables for every ship, and the
		-- copy's switch is not the one the keyboard looks at - no key worked)
		if (self.AGPLayout) then self.KBD = self.KBD or StarGate.KeyBoard:Get(self.AGPLayout):CreateInstance(self) end
		self.Vehicle = self.AGPLayout
		self.Dist, self.UDist = -1150, 220
		self.FirstPerson = false
	end

	-- right before the drawing: the game puts the server's last place into the model again and again
	function ENT:Draw()
		local moved
		for _, name in ipairs(self.AGPParts or {}) do
			local at = self["AGPPartAt_" .. name]
			if (at and math.abs(self:GetPoseParameter(name) - at) > 0.0002) then self:SetPoseParameter(name, at); moved = true end
		end
		if (moved) then self:InvalidateBoneCache() end
		self:DrawModel()
	end

	function ENT:Think()
		BaseClass.Think(self)
		if (self.AGPClientThink) then self:AGPClientThink() end
		-- the moving parts, smoothly on the screen: they go to the server's goal at the server's speed. (Followed step by step, its
		-- place comes ten times a second, a part stood still between two of them.) Its place only puts right what is far off.
		for _, name in ipairs(self.AGPParts or {}) do
			local there = self:GetNWFloat("AGPPart_" .. name, 0)
			local at = self["AGPPartAt_" .. name] or there
			at = math.Approach(at, self:GetNWFloat("AGPPartTo_" .. name, there), FrameTime() * self:GetNWFloat("AGPPartV_" .. name, 0.6))
			if (math.abs(at - there) > 0.35) then at = there end
			self["AGPPartAt_" .. name] = at
		end
		if (not self.KBD) then return end
		local mine = LocalPlayer():GetNWEntity("ScriptedVehicle", NULL) == self
		self.KBD:SetActive(mine)
		if (not mine) then return end
		local p, l = LocalPlayer(), self.AGPLayout
		-- camera distance / height on the arrow keys, the other view on 1
		if (p:KeyDown(l, "Z+")) then self.Dist = self.Dist - 10 elseif (p:KeyDown(l, "Z-")) then self.Dist = self.Dist + 10 end
		if (p:KeyDown(l, "A+")) then self.UDist = self.UDist + 10 elseif (p:KeyDown(l, "A-")) then self.UDist = self.UDist - 10 end
		local view = p:KeyDown(l, "VIEW")
		if (view and not self.AGPViewHeld) then self.FirstPerson = not self.FirstPerson end
		self.AGPViewHeld = view
	end
end
