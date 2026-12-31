--[[
	The lost piece of the address in the Pyramid of Ra (Ascension Gates): a small stone with the point of origin of Abydos. It lies
	hidden in the pyramid; in the empty field of the address on the wall it opens the hidden room. The pyramid makes it.
]]
ENT.Type = "anim"
ENT.Base = "base_anim"
ENT.PrintName = "Glyph Stone"
ENT.Author = "Ascension Gates"
ENT.Spawnable = false
ENT.AdminSpawnable = false
ENT.RenderGroup = RENDERGROUP_BOTH
ENT.NoDissolve = true
ENT.DoNotDuplicate = true   -- (a copied pyramid hides its own)
ENT.Model = "models/agp/goauld_ships/agp_ra_secret_stone.mdl"

if SERVER then
	AddCSLuaFile()

	function ENT:Initialize()
		self:SetModel(self.Model)
		self:PhysicsInit(SOLID_VPHYSICS)
		self:SetMoveType(MOVETYPE_VPHYSICS)
		self:SetSolid(SOLID_VPHYSICS)
		self:SetUseType(SIMPLE_USE)
		self:DrawShadow(false)
		self:SetNWEntity("AGPPyramid", self.AGPPyramid)
		self:AGPHold(true)
	end

	-- hold: it lies where the pyramid puts it (hidden, or in the wall). Then it belongs to the pyramid: things do not collide with their
	-- owner (an unfrozen pyramid rubbed against its own stone, never came to rest and was too heavy for the physgun)
	function ENT:AGPHold(on)
		self.AGPHeld = on
		self:SetOwner(on and IsValid(self.AGPPyramid) and self.AGPPyramid or NULL)
		self:CollisionRulesChanged()
		local ph = self:GetPhysicsObject()
		if (IsValid(ph)) then ph:EnableMotion(not on) if (not on) then ph:Wake() end end
	end

	function ENT:Use(ply)
		if (not (IsValid(ply) and ply:IsPlayer()) or self:IsPlayerHolding()) then return end
		local p = self.AGPPyramid
		if (self.AGPInWall) then
			if (not IsValid(p) or not p:AGPSecretTakeStone()) then return end
		else
			self:AGPHold(false)
		end
		ply:PickupObject(self)
	end

	hook.Add("OnPhysgunPickup", "AGP.GlyphStone", function(_, e) if (e:GetClass() == "agp_ra_secret_stone") then e:AGPHold(false) end end)
	-- (the gravity gun moves nothing that is held)
	hook.Add("GravGunPickupAllowed", "AGP.GlyphStone", function(_, e) if (e:GetClass() == "agp_ra_secret_stone" and e.AGPHeld and not e.AGPInWall) then e:AGPHold(false) end end)
end

if CLIENT then
	-- the engine lights it like the open air: inside the pyramid it gets the light of the fire bowls
	local function inside(self)
		local p = self:GetNWEntity("AGPPyramid")
		return IsValid(p) and p.AGPInsideBox and p:AGPInsideBox(self:GetPos())
	end

	function ENT:Draw()
		if (inside(self)) then
			render.SetColorModulation(0.5, 0.36, 0.24)
			self:DrawModel()
			render.SetColorModulation(1, 1, 1)
		else
			self:DrawModel()
		end
	end

	function ENT:DrawTranslucent()
		if (self:GetPos():DistToSqr(EyePos()) > 1500 * 1500) then return end
		cam.Start3D2D(self:LocalToWorld(Vector(0, 0, 2.12)), self:GetAngles(), 6.2 / 128)
		draw.SimpleText("#", "AGPSecretGlyph", 0, 0, Color(26, 13, 6, 240), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		cam.End3D2D()
	end
end
