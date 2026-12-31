--[[
	The stone door of the Pyramid of Ra (Ascension Gates). The pyramid makes it, slides it and takes it away again.
]]
ENT.Type = "anim"
ENT.Base = "base_anim"
ENT.PrintName = "Pyramid Door"
ENT.Author = "Ascension Gates"
ENT.Spawnable = false
ENT.AdminSpawnable = false
ENT.PhysgunDisabled = true
ENT.NotTeleportable = true
ENT.NoDissolve = true
ENT.DoNotDuplicate = true   -- (a copied pyramid makes its own)
ENT.Model = "models/agp/goauld_ships/agp_ra_pyramid_door.mdl"

if SERVER then
	AddCSLuaFile()

	function ENT:Initialize()
		self:SetModel(self.Model)
		self:PhysicsInit(SOLID_VPHYSICS)
		self:SetMoveType(MOVETYPE_VPHYSICS)
		self:SetSolid(SOLID_VPHYSICS)
		self:SetUseType(SIMPLE_USE)
		self:DrawShadow(false)
		self.m_tblToolsAllowed = {}   -- (tools work on the pyramid, not on its door)
		local ph = self:GetPhysicsObject()
		if (IsValid(ph)) then ph:EnableMotion(false) end
	end

	function ENT:Use(ply)
		local p = self.AGPPyramid
		if (IsValid(p)) then p:AGPToggleDoor() end
	end
end
