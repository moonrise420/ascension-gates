--[[
	The panel that shuts a Furling Doorway (Ascension Gates): the doorway makes it, takes it away while it is open, and removes it.
]]
ENT.Type = "anim"
ENT.Base = "base_anim"
ENT.PrintName = "Furling Doorway Panel"
ENT.Author = "Ascension Gates"
ENT.Spawnable = false
ENT.AdminSpawnable = false
ENT.PhysgunDisabled = true
ENT.NotTeleportable = true
ENT.DoNotDuplicate = true   -- (a copied doorway makes its own)

if SERVER then
	AddCSLuaFile()

	function ENT:Initialize()
		self:SetModel("models/agp/wishes/furling_panel.mdl")
		self:PhysicsInit(SOLID_VPHYSICS)
		self:SetMoveType(MOVETYPE_NONE)
		self:SetSolid(SOLID_VPHYSICS)
		self:DrawShadow(false)
		self.m_tblToolsAllowed = {}   -- (tools work on the doorway, not on this)
		local ph = self:GetPhysicsObject()
		if (IsValid(ph)) then ph:EnableMotion(false) end
		-- (the doorway and its panel never push each other)
		local door = self.AGPDoor
		local pair = ents.Create("logic_collision_pair")
		if (IsValid(pair) and IsValid(door) and IsValid(ph) and IsValid(door:GetPhysicsObject())) then
			pair:SetKeyValue("startdisabled", 1)
			pair:SetPhysConstraintObjects(door:GetPhysicsObject(), ph)
			pair:Spawn()
			pair:Activate()
			pair:Input("DisableCollisions")
			self:DeleteOnRemove(pair)
		end
	end

	-- a doorway that is carried about: what the panel is for props goes with it
	function ENT:Think()
		local ph = self:GetPhysicsObject()
		if (IsValid(ph) and (ph:GetPos():DistToSqr(self:GetPos()) > 0.01 or ph:GetAngles() ~= self:GetAngles())) then
			ph:SetPos(self:GetPos())
			ph:SetAngles(self:GetAngles())
		end
		self:NextThink(CurTime() + 0.1)
		return true
	end
end

if CLIENT then
	function ENT:Draw()
		if (self:GetNWBool("AGPGone", false)) then return end
		self:DrawModel()
	end
end
