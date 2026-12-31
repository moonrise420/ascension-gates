--[[
	The collision of a ramp's standing arms (Ascension Gates): a hidden part of agp_lit_ramp that is solid only while the arms stand,
	so that nothing invisible is left in the way when they lie folded at the floor. Also the standing clamps of a ramp (AGPSeen), drawn and solid.
]]
ENT.Type = "anim"
ENT.Base = "base_anim"
ENT.PrintName = "Ramp Part"
ENT.Author = "Ascension Gates"
ENT.Spawnable = false
ENT.AdminSpawnable = false
ENT.PhysgunDisabled = true
ENT.NotTeleportable = true
ENT.NoDissolve = true
ENT.DoNotDuplicate = true   -- (a copied ramp makes its own)

if SERVER then
	AddCSLuaFile()

	function ENT:Initialize()
		self:PhysicsInitStatic(SOLID_VPHYSICS)
		self:SetMoveType(MOVETYPE_NONE)
		self:SetSolid(SOLID_VPHYSICS)
		self:SetUseType(SIMPLE_USE)
		local seen = self:GetNWBool("AGPSeen")
		self:DrawShadow(seen)
		self:SetNotSolid(not seen)
		self.m_tblToolsAllowed = {}   -- (tools work on the ramp, not on this)
	end

	function ENT:Use(...)
		local r = self.AGPRamp
		if (IsValid(r)) then r:Use(...) end
	end
end

if CLIENT then
	function ENT:Draw() if (self:GetNWBool("AGPSeen")) then self:DrawModel() end end
end
