--[[
	Gate ramps with lights that follow their Stargate (Ascension Gates): the platform of the third Alpha Site with its red warning lamps
	(after "Gemini") and the cradle in which a Universe gate rolls (own design). Placed with the ramp tool; skin 1 = lit.
	The SGC's ramp of the far future with its blue lines and the red clamps that hold the gate (after "1969"); the clamps are made for the
	ring of the SG-1 gate (Movie, Atlantis, Infinity and Virgo have it too) and stay away while a gate of another shape stands in the ramp.
	Wire: Lights (1 = on, -1 = off, 0 = follow the gate).
	A kind with `arms` holds its gate with jointed arms (after "Exodus"): a gate that comes near them is pulled into its place, also out
	of a physics gun, and welded to them; it cannot fall or tip over any more. E or the wire input Hold (1 = hold, -1 = let go,
	0 = by itself) opens and closes them. A gate they let go is taken again when it has been away.
]]
ENT.Type = "anim"
ENT.Base = "base_anim"
ENT.PrintName = "Lit Gate Ramp"
ENT.Author = "Ascension Gates"
ENT.Category = "Ascension Gates"
ENT.Spawnable = false
ENT.AdminSpawnable = false
ENT.IsRamp = true

-- what each model has: lamps (their centres), the colour of their light, rollers { centre, radius }, the gate's rim they roll on
local KIND = {}
--@KIND
KIND["models/agp/wishes/alpha3_ramp.mdl"] = {
	color = Color(255, 92, 26), glow = 30,
	lamps = { Vector(51, 129, 59.1), Vector(32, 122, 59.1), Vector(13, 115, 59.1), Vector(51, -129, 59.1), Vector(32, -122, 59.1), Vector(13, -115, 59.1) },
	lights = { Vector(32, 122, 68), Vector(32, -122, 68) },
}
KIND["models/agp/wishes/roller_cradle.mdl"] = {
	color = Color(196, 226, 255), glow = 12,
	lamps = { Vector(21.6, 154, 38), Vector(21.6, 161.5, 38), Vector(-21.6, 154, 38), Vector(-21.6, 161.5, 38), Vector(0, 172, 40), Vector(21.6, -154, 38), Vector(21.6, -161.5, 38), Vector(-21.6, -154, 38), Vector(-21.6, -161.5, 38), Vector(0, -172, 40), Vector(83, 0, 12.4), Vector(65, 0, 28.4), Vector(47, 0, 44.4), Vector(-83, 0, 12.4), Vector(-65, 0, 28.4), Vector(-47, 0, 44.4) },
	lights = { Vector(90, 0, 40), Vector(-90, 0, 40) },
	rollers = { { Vector(0, 74.65, 18.402), 10 }, { Vector(0, 129.298, 73.05), 10 }, { Vector(0, -74.65, 18.402), 10 }, { Vector(0, -129.298, 73.05), 10 } }, rollerModel = "models/agp/wishes/roller_cradle_roller.mdl", rim = 139.3,
}
-- the SGC's ramp in the far future (after "1969"): its blue lines always burn, brighter while the gate is open; skins 0 lines, 1 bright, 2 off
KIND["models/agp/wishes/future_ramp.mdl"] = {
	color = Color(76, 148, 255), glow = 14, always = true,
	lamps = { Vector(-88, 59.5, -81.85), Vector(-30, 59.5, -81.85), Vector(40, 59.5, -81.85), Vector(150, 59.5, -88.61), Vector(240, 59.5, -101.85), Vector(340, 59.5, -116.56), Vector(-88, -59.5, -81.85), Vector(-30, -59.5, -81.85), Vector(40, -59.5, -81.85), Vector(150, -59.5, -88.61), Vector(240, -59.5, -101.85), Vector(340, -59.5, -116.56), Vector(-103.5, 28, -81.85), Vector(-103.5, -28, -81.85) },
	lights = { Vector(30, 0, -48), Vector(250, 0, -69.47) },
	clamps = { model = "models/agp/wishes/agp_future_clamps.mdl", fits = { stargate_sg1 = true, stargate_movie = true, stargate_atlantis = true, stargate_infinity = true, stargate_virgo = true } },
}
KIND["models/agp/wishes/gate_clamps.mdl"] = {
	arms = { gate = Vector(0, 0, 142), solid = "models/agp/wishes/gate_clamps_arms.mdl", mins = Vector(-14, -217, 0), maxs = Vector(46, 217, 103) },
}
-- the first, slender arms, a second entry of their own
KIND["models/agp/wishes/thin_clamps.mdl"] = {
	arms = { gate = Vector(0, 0, 142), solid = "models/agp/wishes/thin_clamps_arms.mdl", mins = Vector(-14, -215, 0), maxs = Vector(46, 215, 106) },
}
--@END
ENT.AGPKind = KIND

if SERVER then
	if (StarGate == nil or StarGate.CheckModule == nil or not StarGate.CheckModule("extra")) then return end
	AddCSLuaFile()

	function ENT:Initialize()
		self.AGPArms = (KIND[(self:GetModel() or ""):lower()] or {}).arms
		if (self.AGPArms) then self.AutomaticFrameAdvance = true self:SetUseType(SIMPLE_USE) self:ResetSequence("idle_open") end
		self:PhysicsInit(SOLID_VPHYSICS)
		self:SetMoveType(MOVETYPE_VPHYSICS)
		self:SetSolid(SOLID_VPHYSICS)
		if (WireAddon) then self.Inputs = WireLib.CreateInputs(self, { self.AGPArms and "Hold" or "Lights" }) end
		self.AGPWireLights = 0
		local ph = self:GetPhysicsObject()
		if (IsValid(ph)) then ph:EnableMotion(false) ph:SetMass(self.AGPArms and 32000 or 5000) end   -- (as heavy as the gate they hold)
		if (self.AGPArms and self.AGPArms.solid) then self.AGPArmSolid = self:AGPAddPart(self.AGPArms.solid) end
		self.AGPClampKind = (KIND[(self:GetModel() or ""):lower()] or {}).clamps
		if (self.AGPClampKind) then self:AGPShowClamps(true) end
	end

	function ENT:AGPAddPart(model, seen)
		local e = ents.Create("agp_lit_ramp_arms")
		if (not IsValid(e)) then return end
		e.AGPRamp = self
		e:SetModel(model)
		e:SetPos(self:GetPos())
		e:SetAngles(self:GetAngles())
		e:SetNWBool("AGPSeen", seen == true)
		e:Spawn()
		e:SetParent(self)
		self:DeleteOnRemove(e)
		return e
	end

	-- standing clamps: there, or gone with their collision
	function ENT:AGPShowClamps(on)
		if (on == IsValid(self.AGPClampPart)) then return end
		if (on) then self.AGPClampPart = self:AGPAddPart(self.AGPClampKind.model, true)
		else self.AGPClampPart:Remove() self.AGPClampPart = nil end
	end

	function ENT:TriggerInput(k, v)
		if (k == "Lights") then self.AGPWireLights = v
		elseif (k == "Hold") then self.AGPWireHold = v end
	end

	function ENT:Use(ply)
		if (not self.AGPArms or CurTime() < (self.AGPArmBusy or 0)) then return end
		self.AGPLetGo = self.AGPHolding
		self.AGPForce = not self.AGPHolding
	end

	function ENT:AGPInArms(p)   -- (beside the gate, where the lower arms stand)
		local l = self:WorldToLocal(p:GetPos())
		return l.x > 5 and l.x < 60 and math.abs(l.y) > 98 and math.abs(l.y) < 180 and l.z < 55
	end

	-- a gate of the usual size, free to be taken: not one that is fixed to something or stands in another ramp
	local REACH, PULL = 230, 0.7
	function ENT:AGPCanHold(g, at)
		if (not g.IsStargate or g.IsSupergate or IsValid(g:GetParent()) or IsValid(g.AGPClamps) and g.AGPClamps ~= self) then return false end
		-- nor a gate of the map that nobody may move, nor one that the owner of the arms may not touch
		if (g.GateSpawnerProtected) then return false end
		local own = self.CPPIGetOwner and self:CPPIGetOwner()
		if (IsValid(own) and g.CPPICanPhysgun and g:CPPICanPhysgun(own) == false and not self:AGPWeldTo(g)) then return false end
		local r = g:OBBMaxs().z
		if (r < 115 or r > 180) then return false end
		if (constraint.FindConstraintEntity(g, "Weld") ~= NULL and not self:AGPWeldTo(g)) then return false end
		local d = g:GetPos():DistToSqr(at)
		for _, o in ipairs(ents.FindInSphere(g:GetPos(), 260)) do
			if (o ~= self and o.IsRamp and o:GetClass() ~= "agp_lit_ramp_arms" and o:GetPos():DistToSqr(g:GetPos()) < self:GetPos():DistToSqr(g:GetPos())) then return false end
		end
		return true, d
	end

	function ENT:AGPWeldTo(g)
		for _, c in ipairs(constraint.FindConstraints(self, "Weld")) do if (c.Ent1 == g or c.Ent2 == g) then return c.Constraint end end
	end

	-- takes it, pulls it into its place, keeps it there
	function ENT:AGPHoldGate(now)
		local at = self:LocalToWorld(self.AGPArms.gate)
		local g = self.AGPHeldGate
		if (g and not IsValid(g)) then self:AGPDropGate() g = nil end   -- (its gate was removed: free for the next one)
		if (g and g:GetPos():DistToSqr(at) > 400 * 400) then g = nil end   -- (carried off by something stronger)
		local open = self.AGPLetGo or (self.AGPWireHold or 0) < 0
		if (g ~= self.AGPHeldGate or open and self.AGPHeldGate) then
			self:AGPDropGate()
			if (open) then self.AGPLetGone = g end
			self.AGPForce = nil
			g = nil
		end
		-- (the one just let go stays free until it has been away)
		if (not open) then self.AGPLetGone = nil elseif (self.AGPLetGo and not self.AGPLetGone) then self.AGPLetGo = nil end
		local gone = self.AGPLetGone
		if (gone and (not IsValid(gone) or gone:GetPos():DistToSqr(at) > (REACH + 40) ^ 2)) then self.AGPLetGone, self.AGPLetGo = nil, nil end
		if (not g and not open and now > (self.AGPArmLook or 0)) then
			self.AGPArmLook = now + 0.1
			local best
			for _, e in ipairs(ents.FindInSphere(at, REACH)) do
				if (e.IsStargate and e ~= self.AGPLetGone) then
					local can, d = self:AGPCanHold(e, at)
					if (can and (not best or d < best)) then g, best = e, d end
				end
			end
			if (g) then
				self.AGPHeldGate, g.AGPClamps = g, self
				self.AGPPull = { at = now, pos = self:WorldToLocal(g:GetPos()), ang = self:WorldToLocalAngles(g:GetAngles()) }
				if (self:AGPWeldTo(g)) then self.AGPPull = nil end   -- (a copy or a save: it hangs in them already)
				if (IsValid(self.AGPArmSolid)) then self.AGPArmSolid:SetOwner(g) end   -- (the arms do not push the gate they hold)
			end
		end
		local pull = self.AGPPull
		if (not g or not pull) then
			if (g and now > (self.AGPWeldLook or 0)) then   -- (its weld was taken off with a tool: once more)
				self.AGPWeldLook = now + 0.5
				if (not self:AGPWeldTo(g)) then self.AGPPull = { at = now, pos = self:WorldToLocal(g:GetPos()), ang = self:WorldToLocalAngles(g:GetAngles()) } end
			end
			return
		end
		local ph = g:GetPhysicsObject()
		g:ForcePlayerDrop()
		if (IsValid(ph)) then ph:EnableMotion(false) end
		local k = math.min(1, (now - pull.at) / PULL)
		k = k * k * (3 - 2 * k)
		g:SetPos(self:LocalToWorld(LerpVector(k, pull.pos, self.AGPArms.gate)))
		g:SetAngles(self:LocalToWorldAngles(LerpAngle(k, pull.ang, angle_zero)))
		if (k >= 1) then
			self.AGPPull = nil
			constraint.Weld(self, g, 0, 0, 0, true)
		end
	end

	function ENT:AGPDropGate()
		local g = self.AGPHeldGate
		self.AGPHeldGate, self.AGPPull = nil, nil
		if (IsValid(self.AGPArmSolid)) then self.AGPArmSolid:SetOwner(NULL) end
		if (not IsValid(g)) then return end
		if (g.AGPClamps == self) then g.AGPClamps = nil end
		local w = self:AGPWeldTo(g)
		if (IsValid(w)) then w:Remove() end
	end

	-- the arms: closed round a gate that stands in them, else folded at the floor
	function ENT:AGPMoveArms(now)
		self:AGPHoldGate(now)
		-- they stand on their plates and never tip over
		if (not self.AGPUpright and now > self:GetCreationTime() + 0.5) then
			self.AGPUpright = true
			if (not constraint.FindConstraint(self, "Keepupright")) then constraint.Keepupright(self, Angle(0, self:GetAngles().y, 0), 0, 999999) end
		end
		if (now < (self.AGPArmBusy or 0)) then return end
		-- solid while they stand; not while somebody stands in them
		local e = self.AGPArmSolid
		if (IsValid(e) and e:IsSolid() ~= (self.AGPHolding or false)) then
			local free = true
			if (self.AGPHolding) then
				for _, p in ipairs(ents.FindInBox(e:WorldSpaceAABB())) do if ((p:IsPlayer() and p:Alive() and p:GetMoveType() == MOVETYPE_WALK or p:IsNPC()) and self:AGPInArms(p)) then free = false end end
			end
			if (free) then e:SetNotSolid(not self.AGPHolding) end
		end
		local wire = self.AGPWireHold or 0
		local hold = wire > 0 or wire == 0 and (self.AGPForce or IsValid(self.AGPHeldGate)) and not self.AGPLetGo
		if (hold == (self.AGPHolding or false)) then
			local idle = self:LookupSequence(hold and "idle_grip" or "idle_open")
			if (idle >= 0 and self:GetSequence() ~= idle) then self:ResetSequence(idle) end
			return
		end
		self.AGPHolding = hold
		local s, len = self:LookupSequence(hold and "grip" or "release")
		if (s < 0) then return end
		self:ResetSequence(s)
		self:SetCycle(0)
		self:SetPlaybackRate(1)
		self.AGPArmBusy = now + len
	end

	function ENT:Think()
		local now, g = CurTime(), self.Gate
		if (self.AGPArms) then
			self:AGPMoveArms(now)
			self:NextThink(now)
			return true
		end
		if (not IsValid(g) or now > (self.AGPLookAt or 0)) then
			self.AGPLookAt = now + 2
			g = nil
			for _, e in pairs(StarGate.GetConstrainedEnts(self, 2) or {}) do if (IsValid(e) and e.IsStargate) then g = e end end
			self.Gate = g
			self:SetNWEntity("AGPGate", g or NULL)
			if (self.AGPClampKind) then self:AGPShowClamps(not g or self.AGPClampKind.fits[g:GetClass()] == true and not g.AGPConcept) end
		end
		if (IsValid(g) and (g.IsOpen or g.NewActive or g.Active)) then self.AGPLitUntil = now + 2.5 end
		local on = self.AGPWireLights > 0 or self.AGPWireLights == 0 and now < (self.AGPLitUntil or 0)
		local skin = on and 1 or 0
		if (self.AGPWireLights < 0 and (KIND[(self:GetModel() or ""):lower()] or {}).always) then skin = 2 end
		if (self:GetSkin() ~= skin) then self:SetSkin(skin) end
		self:NextThink(now + 0.2)
		return true
	end

	function ENT:PreEntityCopy() if (StarGate.WireRD) then StarGate.WireRD.PreEntityCopy(self) end end
	function ENT:PostEntityPaste(ply, ent, created)
		if (StarGate.WireRD) then StarGate.WireRD.PostEntityPaste(self, ply, ent, created) end
		if (StarGate.NotSpawnable("anim_ramps", ply, "tool")) then self:Remove() return end
		if (not IsValid(ply)) then return end
		if (ply:GetCount("CAP_anim_ramps") + 1 > GetConVar("sbox_maxanim_ramps"):GetInt()) then
			ply:SendLua("GAMEMODE:AddNotify((SGLanguage and SGLanguage.GetMessage and SGLanguage.GetMessage(\"stool_ramp_anim_limit\")) or \"Anim ramp limit reached!\", NOTIFY_ERROR, 5); surface.PlaySound( \"buttons/button2.wav\" )")
			self:Remove()
			return
		end
		ply:AddCount("CAP_anim_ramps", self)
	end
	if (StarGate.CAP_GmodDuplicator) then duplicator.RegisterEntityClass("agp_lit_ramp", StarGate.CAP_GmodDuplicator, "Data") end
end

if CLIENT then
	ENT.RenderGroup = RENDERGROUP_BOTH
	if (SGLanguage ~= nil and SGLanguage.GetMessage ~= nil) then language.Add("agp_lit_ramp", SGLanguage.GetMessage("ramp_kill")) end
	local GLOW = Material("sprites/light_glow02_add")

	local function kind(self) return KIND[(self:GetModel() or ""):lower()] or {} end

	function ENT:Initialize()
		local a = kind(self).arms
		if (a) then self.AutomaticFrameAdvance = true self:SetRenderBounds(a.mins, a.maxs) end
	end

	-- the rollers turn with the ring of the gate that lies on them
	function ENT:Draw()
		self:DrawModel()
		local k = kind(self)
		if (not k.rollers) then return end
		local gate = self:GetNWEntity("AGPGate")
		local ring = IsValid(gate) and gate:GetNWEntity("EntRing") or NULL
		if (IsValid(ring)) then
			local roll = gate:WorldToLocalAngles(ring:GetAngles()).r
			self.AGPRolled = ((self.AGPRolled or 0) + math.AngleDifference(roll, self.AGPRoll or roll)) % 36000
			self.AGPRoll = roll
		end
		self.AGPRollers = self.AGPRollers or {}
		for i, r in ipairs(k.rollers) do
			local e = self.AGPRollers[i]
			if (not IsValid(e)) then
				e = ClientsideModel(k.rollerModel, RENDERGROUP_OPAQUE)
				if (not IsValid(e)) then return end
				e:SetNoDraw(true)
				self.AGPRollers[i] = e
			end
			e:SetPos(self:LocalToWorld(r[1]))
			e:SetAngles(self:LocalToWorldAngles(Angle(0, 0, -(self.AGPRolled or 0) * k.rim / r[2] % 360)))
			e:SetupBones()
			e:DrawModel()
		end
	end

	-- how strong its lights are: 1 lit, less for lines that always burn, nil = dark
	local function lit(self, k)
		local s = self:GetSkin()
		return s == 1 and 1 or s == 0 and k.always and 0.55 or nil
	end

	function ENT:DrawTranslucent()
		local k = kind(self)
		local on = lit(self, k)
		if (not on) then return end
		if (not k.lamps or EyePos():DistToSqr(self:GetPos()) > 3000 * 3000) then return end
		local c = k.color
		render.SetMaterial(GLOW)
		for _, l in ipairs(k.lamps) do render.DrawSprite(self:LocalToWorld(l), k.glow or 22, k.glow or 22, Color(c.r, c.g, c.b, 200 * on)) end
	end

	function ENT:Think()
		local k = kind(self)
		local on = lit(self, k)
		if (not on) then return end
		for i, l in ipairs(k.lights or {}) do
			local d = DynamicLight(self:EntIndex() + (i - 1) * 8192)
			if (d) then
				d.pos = self:LocalToWorld(l)
				d.r, d.g, d.b = k.color.r, k.color.g, k.color.b
				d.brightness, d.size, d.decay, d.dietime = 2 * on, 170, 1000, CurTime() + 0.2
			end
		end
	end

	function ENT:OnRemove() for _, e in pairs(self.AGPRollers or {}) do if (IsValid(e)) then e:Remove() end end end
end
