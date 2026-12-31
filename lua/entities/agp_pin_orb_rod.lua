-- one rod of the orb (agp_pin_orb): from the orb to where it sticks; the orb makes, holds and removes it - Ascension Gates' own code
ENT.Type = "anim"
ENT.Base = "base_anim"
ENT.PrintName = "Orb Rod"
ENT.Spawnable = false
ENT.DoNotDuplicate = true
ENT.DisableDuplicator = true
ENT.RenderGroup = RENDERGROUP_BOTH
ENT.Model = "models/agp/wishes/pin_orb_rod.mdl"
ENT.TipModel = "models/agp/wishes/pin_orb_tip.mdl"
ENT.ClawModel = "models/agp/wishes/pin_orb_claw.mdl"

ENT.PhysgunDisabled = true
ENT.m_tblToolsAllowed = {}

local FLY, LONG, FROM = 2600, 100, 6   -- (as fast as it carries its victim; the model's length; where it leaves the ball)

function ENT:SetupDataTables()
	self:NetworkVar("Vector", 0, "To")
	self:NetworkVar("Vector", 1, "On")      -- the normal of what it sticks in (0 = nothing)
	self:NetworkVar("Float", 0, "Born")
	self:NetworkVar("Float", 1, "Gone")
	self:NetworkVar("Entity", 0, "Orb")
	self:NetworkVar("Entity", 1, "Victim")
	self:NetworkVar("Bool", 0, "Hard")
	self:NetworkVar("Bool", 1, "Open")      -- it ends in the air: one sees its tip
end

-- it is solid once it is out: a thin bar from the ball to its end (the same on both sides, else walking into it would jerk)
function ENT:AGPBar()
	local len = self:GetPos():Distance(self:GetTo())
	if (len < 30) then return end
	local pts = {}
	for i = 0, 5 do
		local a = math.rad(i * 60)
		local y, z = math.cos(a) * 1.1, math.sin(a) * 1.1
		pts[#pts + 1] = Vector(12, y, z)
		pts[#pts + 1] = Vector(len, y, z)
	end
	self:PhysicsInitConvex(pts)
	self:SetMoveType(MOVETYPE_NONE)
	self:SetSolid(SOLID_VPHYSICS)
	self:EnableCustomCollisions(true)
	local ph = self:GetPhysicsObject()
	if (IsValid(ph)) then ph:EnableMotion(false) end
	return true
end

if SERVER then
	AddCSLuaFile()
	function ENT:Initialize()
		self:SetModel(self.Model)
		self:SetMoveType(MOVETYPE_NONE)
		self:SetSolid(SOLID_NONE)
		self:DrawShadow(false)
		self:SetUseType(CONTINUOUS_USE)
	end
	-- it gets solid when it has arrived and nobody stands in it
	function ENT:Think()
		if (self:GetHard() or self.AGPShort or self:GetGone() > 0) then return end
		local at, to = self:GetPos(), self:GetTo()
		if (self:GetBorn() > 0 and not IsValid(self:GetVictim()) and CurTime() - self:GetBorn() > at:Distance(to) / FLY + 0.1) then
			local free = true
			for _, e in ipairs(ents.FindAlongRay(at, to, Vector(-3, -3, -3), Vector(3, 3, 3))) do if (e:IsPlayer() or e:IsNPC()) then free = false break end end
			if (free) then
				if (self:AGPBar()) then self:SetHard(true) else self.AGPShort = true end
			end
		end
		self:NextThink(CurTime() + 0.3)
		return true
	end
	-- back into the ball
	function ENT:AGPIn()
		if (self:GetGone() > 0) then return end
		self:SetSolid(SOLID_NONE)
		self:PhysicsDestroy()
		self:SetGone(CurTime())
		SafeRemoveEntityDelayed(self, 0.6)
	end
	-- E on it near the ball, or a shot at it: as at the ball
	function ENT:Use(ply)
		local orb = self:GetOrb()
		if (IsValid(orb) and IsValid(ply) and ply:EyePos():DistToSqr(orb:GetPos()) < 130 * 130) then orb:Use(ply) end
	end
	function ENT:OnTakeDamage(d)
		local orb = self:GetOrb()
		if (IsValid(orb) and not d:IsDamageType(DMG_CRUSH)) then orb:OnTakeDamage(d) end
	end
	function ENT:UpdateTransmitState() return TRANSMIT_ALWAYS end   -- (it can be as long as the map)
	return
end

local GLOW, VEIN = Material("sprites/light_glow02_add"), Material("effects/laser1")

function ENT:Initialize() self:DrawShadow(false) end

-- how much of it is out: 0..1
function ENT:AGPOutNow()
	local now, len = CurTime(), self:GetPos():Distance(self:GetTo())
	local k = math.Clamp((now - self:GetBorn()) * FLY / math.max(len, 1), 0, 1)
	local g = self:GetGone()
	if (g > 0) then k = k * math.Clamp(1 - (now - g) / 0.45, 0, 1) end
	return k, len
end

function ENT:Think()
	local a, b = self:GetPos(), self:GetTo()
	if (self:GetHard() and not self.AGPHard and self:GetGone() == 0) then self.AGPHard, self.AGPA = true, nil self:AGPBar() end
	if (self.AGPHard and self:GetGone() > 0) then self.AGPHard = false self:SetSolid(SOLID_NONE) self:PhysicsDestroy() end
	if (a == self.AGPA and b == self.AGPB) then return end
	self.AGPA, self.AGPB = a, b
	self:SetRenderBoundsWS(a, b, Vector(80, 80, 80))
end

function ENT:Draw()
	local k, len = self:AGPOutNow()
	local at, to = self:GetPos(), self:GetTo()
	local dir = to - at
	dir:Normalize()
	local long = len * k - FROM
	if (long < 1) then return end
	local ang = dir:Angle()
	local spread = IsValid(self:GetOrb()) and self:GetOrb():GetNWFloat("AGPSpread", 0) or 0
	local blue = spread > 0.12
	self:SetSkin(blue and 1 or 0)
	local m = Matrix()
	m:Scale(Vector(long / LONG, 1, 1))
	self:EnableMatrix("RenderMultiply", m)
	self:SetRenderOrigin(at + dir * FROM)
	self:SetRenderAngles(ang)
	self:SetupBones()
	self:DrawModel()
	self:SetRenderOrigin() self:SetRenderAngles()
	-- the claw on the ball it comes out of
	local c = self.AGPClaw
	if (not IsValid(c) and file.Exists(self.ClawModel, "GAME")) then
		c = ClientsideModel(self.ClawModel, RENDERGROUP_OPAQUE)
		if (IsValid(c)) then c:SetNoDraw(true) self.AGPClaw = c end
	end
	if (IsValid(c)) then c:SetPos(at) c:SetAngles(ang) c:SetSkin(blue and 1 or 0) c:SetupBones() c:DrawModel() end
	if (k < 1 or self:GetOpen()) then   -- its tip, while it still flies
		local t = self.AGPTip
		if (not IsValid(t)) then
			t = ClientsideModel(self.TipModel, RENDERGROUP_OPAQUE)
			if (IsValid(t)) then t:SetNoDraw(true) self.AGPTip = t end
		end
		if (IsValid(t)) then t:SetPos(at + dir * (len * k)) t:SetAngles(ang) t:SetSkin(blue and 1 or 0) t:SetupBones() t:DrawModel() end
	end
end

-- the veins on the wall round the place where it sticks: branches that grow with what lives in it
function ENT:AGPVeins()
	if (self.AGPLines) then return self.AGPLines end
	local n = self:GetOn()
	if (n:IsZero()) then self.AGPLines = {} return self.AGPLines end
	local a = n:Angle()
	local u, v, o = a:Right(), a:Up(), self:GetTo() + n * 0.8
	local lines = {}
	local function grow(p, q, dir, left, born, w)
		for _ = 1, left do
			dir = dir + math.Rand(-34, 34)
			local l = math.Rand(8, 17)
			local p2, q2 = p + math.cos(math.rad(dir)) * l, q + math.sin(math.rad(dir)) * l
			local from, to = o + u * p + v * q, o + u * p2 + v * q2
			-- (only where the wall is: not over its edge)
			local tr = util.TraceLine({ start = to + n * 6, endpos = to - n * 6, mask = MASK_SOLID_BRUSHONLY })
			if (not tr.Hit) then return end
			lines[#lines + 1] = { from, to, born, w }
			born = born + 0.035
			if (w > 1.2 and math.random() < 0.34) then grow(p2, q2, dir + (math.random() < 0.5 and -50 or 50), math.random(2, 5), born, w * 0.6) end
			p, q = p2, q2
		end
	end
	for i = 0, 6 do grow(0, 0, i * 51 + math.Rand(-15, 15), math.random(7, 14), 0, 4) end
	self.AGPLines = lines
	return lines
end

function ENT:DrawTranslucent()
	local k = self:AGPOutNow()
	local orb = self:GetOrb()
	if (k < 1 or not IsValid(orb)) then return end
	local spread = orb:GetNWFloat("AGPSpread", 0)
	if (spread <= 0.01) then return end
	local to, now = self:GetTo(), CurTime()
	render.SetMaterial(VEIN)
	local pulse = 0.8 + 0.2 * math.sin(now * 2.6 + self:EntIndex())
	for _, l in ipairs(self:AGPVeins()) do
		local g = math.Clamp((spread * 0.75 + 0.02 - l[3]) / 0.04, 0, 1)
		if (g > 0) then
			render.DrawBeam(l[1], LerpVector(g, l[1], l[2]), l[4] * 2.2, 0, 1, Color(30 * pulse, 80 * pulse, 255 * pulse, 255))
			render.DrawBeam(l[1], LerpVector(g, l[1], l[2]), l[4] * 0.8, 0, 1, Color(150 * pulse, 190 * pulse, 255 * pulse, 255))
		end
	end
	render.SetMaterial(GLOW)
	render.DrawSprite(to, 30 + 30 * spread, 30 + 30 * spread, Color(70 * pulse, 110 * pulse, 225 * pulse))
end

function ENT:OnRemove()
	if (IsValid(self.AGPTip)) then self.AGPTip:Remove() end
	if (IsValid(self.AGPClaw)) then self.AGPClaw:Remove() end
end
