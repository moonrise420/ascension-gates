--[[
	The naquadah reactor of the Orbanians - Ascension Gates' own code and model, after "Learning Curve": the small one Merrin builds at the
	SGC. A generator like the Naquadah Generator Mk2 (naq_gen_mk2 does the work), stronger than the Mk1 and weaker than the Mk2.
	E switches it on and off; while it runs its core glows blue. Shot to pieces it only bursts.
	Wire: ON/OFF, Disable Use / Active, Naquadah, Naquadah %, Energy, Health.
]]
ENT.Type = "anim"
ENT.Base = "naq_gen_mk2"
ENT.PrintName = "Orbanian Naquadah Reactor"
ENT.Author = "Ascension Gates; Naquadah Generator Mk2 by RononDex"
ENT.Category = "Ascension Gates"
if (SGLanguage ~= nil and SGLanguage.GetMessage ~= nil) then
	ENT.PrintName = SGLanguage.GetMessage("ent_orban_reactor")
	ENT.Category = SGLanguage.GetMessage("entity_main_cat")
end
ENT.Spawnable = false   -- in our own spawn tab
ENT.AdminSpawnable = false
list.Set("CAP.Entity", ENT.PrintName, ENT)
ENT.AGPTitle = "ent_orban_reactor"
ENT.Model = "models/agp/wishes/orban_reactor.mdl"

if SERVER then
	if (StarGate == nil or StarGate.CheckModule == nil or not StarGate.CheckModule("energy")) then return end
	AddCSLuaFile()

	local NAQUADAH, STORE, BURN, MULTI = 140000, 40000, 700, 25   -- (full power for 200 seconds)

	function ENT:SpawnFunction(ply, tr, class)
		if (not tr.Hit) then return end
		local e = ents.Create(class or "agp_orban_reactor")
		if (not IsValid(e)) then return end
		e:SetPos(tr.HitPos + tr.HitNormal)
		e:SetAngles(Angle(0, (ply:GetPos() - tr.HitPos):Angle().y, 0))
		e:Spawn()
		e:Activate()
		e.Owner = ply
		return e
	end

	function ENT:Initialize()
		self:SetModel(self.Model)
		self:PhysicsInit(SOLID_VPHYSICS)
		self:SetMoveType(MOVETYPE_VPHYSICS)
		self:SetSolid(SOLID_VPHYSICS)
		self:SetUseType(SIMPLE_USE)
		self.Naquadah, self.MaxEnergy, self.Generate, self.GenMulti = NAQUADAH, NAQUADAH, BURN, MULTI
		self.AllowNuke = false
		self:AddResource("energy", STORE)
		self:CreateWireInputs("ON/OFF", "Disable Use")
		self:CreateWireOutputs("Active", "Naquadah", "Naquadah %", "Energy", "Health")
		self.EntHealth, self.MaxHealth = 100, 100
		self:SetWire("Health", self.EntHealth)
		self.Countdown, self.ActiveTime, self.Detonation, self.Exploded, self.depleted = 5, 0, 60, false, false
		local ph = self:GetPhysicsObject()
		if (IsValid(ph)) then ph:SetMass(20) ph:Wake() end
	end

	function ENT:PostEntityPaste(ply, ent, created)
		if (StarGate.NotSpawnable(self:GetClass(), ply)) then self:Remove() return end
		if (IsValid(ply)) then self.Owner = ply end
		StarGate.WireRD.PostEntityPaste(self, ply, ent, created)
	end
	if (StarGate.CAP_GmodDuplicator) then duplicator.RegisterEntityClass("agp_orban_reactor", StarGate.CAP_GmodDuplicator, "Data") end
	return
end

if (SGLanguage ~= nil and SGLanguage.GetMessage ~= nil) then language.Add("agp_orban_reactor", SGLanguage.GetMessage("ent_orban_reactor")) end

-- the light that comes out between the strips: a soft glow on the four long sides and the ends, and one round the whole box
-- that shows from far away that it runs (it fades out as one comes near: the metalwork stays sharp)
ENT.RenderGroup = RENDERGROUP_BOTH
local GLOW = Material("sprites/light_glow02_add")
local SIDES = { { Vector(13, 0, 11), 62, 40 }, { Vector(-13, 0, 11), 62, 40 }, { Vector(0, 0, 24), 62, 40 }, { Vector(0, 24, 11), 34, 34 }, { Vector(0, -24, 11), 34, 34 } }
local MID, col, halo = Vector(0, 0, 11), Color(0, 0, 0), Color(0, 0, 0)
function ENT:DrawTranslucent()
	if (self:GetSkin() == 0) then return end
	local k = 1 + 0.1 * math.sin(CurTime() * 5)
	local eye = self:WorldToLocal(EyePos())
	local far = math.Clamp((eye:Length() - 130) / 450, 0, 1)
	render.SetMaterial(GLOW)
	-- (this sprite ignores alpha: it is dimmed by its colour)
	for _, s in ipairs(SIDES) do
		local p = s[1]
		local face = Vector(p.x, p.y, p.z - MID.z)
		local see = math.Clamp((eye - p):GetNormalized():Dot(face:GetNormalized()) * 1.6, 0, 1) * k
		if (see > 0.02) then
			see = see * (0.22 + 0.78 * far)
			col.r, col.g, col.b = 55 * see, 85 * see, 140 * see
			render.DrawSprite(self:LocalToWorld(p), s[2], s[3], col)
		end
	end
	self.AGPVis = self.AGPVis or util.GetPixelVisibleHandle()
	local at = self:LocalToWorld(MID)
	local vis = util.PixelVisible(at + (EyePos() - at):GetNormalized() * 30, 12, self.AGPVis) * k * (0.12 + 0.88 * far)
	if (vis > 0.01) then
		halo.r, halo.g, halo.b = 45 * vis, 75 * vis, 150 * vis
		render.DrawSprite(at + (EyePos() - at):GetNormalized() * 30, 150, 120, halo)
	end
end

function ENT:Think()
	if (self:GetSkin() == 0 or self:GetPos():DistToSqr(EyePos()) > 9000000) then return end
	local d = DynamicLight(self:EntIndex())
	if (not d) then return end
	d.pos = self:LocalToWorld(MID)
	d.r, d.g, d.b = 90, 140, 255
	d.brightness, d.size, d.decay, d.dietime = 2.4 + 0.2 * math.sin(CurTime() * 5), 200, 1000, CurTime() + 0.2
end
