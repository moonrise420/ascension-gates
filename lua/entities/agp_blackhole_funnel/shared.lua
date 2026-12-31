-- Ascension Gates: the funnel behind a gate that is connected to a black hole (SG-1 "A Matter of Time"). The water of the
-- horizon is drawn out of the back of the ring; from the front one looks into it.
ENT.Type = "anim"
ENT.Base = "base_anim"
ENT.PrintName = "Black-hole funnel"
ENT.Spawnable = false
ENT.AdminSpawnable = false
ENT.DoNotDuplicate = true
ENT.DisableDuplicator = true
ENT.RenderGroup = RENDERGROUP_TRANSLUCENT
ENT.AutomaticFrameAdvance = false

function ENT:SetupDataTables()
	self:NetworkVar("Float", 0, "Born")   -- when it began to grow
	self:NetworkVar("Float", 2, "Gone")   -- when the gate began to close (0 = not yet)
	self:NetworkVar("Float", 1, "Size")   -- 1 = a ring with an opening of 103 units
	self:NetworkVar("Bool", 0, "Film")    -- the Movie gate's clear water vortex; from the front the horizon stays as it is
end
