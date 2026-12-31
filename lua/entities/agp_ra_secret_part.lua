--[[
	Parts of the Pyramid of Ra's inside that are models of their own (Ascension Gates): the stone slab before the hidden room and
	the finds in it. The pyramid makes them, moves them and takes them away again.
]]
ENT.Type = "anim"
ENT.Base = "base_anim"
ENT.PrintName = "Pyramid Part"
ENT.Author = "Ascension Gates"
ENT.Spawnable = false
ENT.AdminSpawnable = false
ENT.PhysgunDisabled = true
ENT.NotTeleportable = true
ENT.NoDissolve = true
ENT.DoNotDuplicate = true   -- (a copied pyramid makes its own)

if SERVER then
	AddCSLuaFile()

	function ENT:Initialize()
		self:PhysicsInit(SOLID_VPHYSICS)
		self:SetMoveType(MOVETYPE_VPHYSICS)
		self:SetSolid(SOLID_VPHYSICS)
		self:SetUseType(SIMPLE_USE)
		self:DrawShadow(false)
		self.m_tblToolsAllowed = {}   -- (tools work on the pyramid, not on this)
		self:SetNWEntity("AGPPyramid", self.AGPPyramid)
		local ph = self:GetPhysicsObject()
		if (IsValid(ph)) then ph:EnableMotion(false) end
	end

	function ENT:Use(ply)
		local p = self.AGPPyramid
		if (self.AGPIsSlab and IsValid(p) and IsValid(ply) and ply:IsPlayer()) then p:AGPSecretKnock(ply) end
	end
end

if CLIENT then
	function ENT:Draw()
		local p = self:GetNWEntity("AGPPyramid")
		if (IsValid(p) and p.AGPShowsInside and not p:AGPShowsInside()) then return end
		self:DrawModel()
	end
end
