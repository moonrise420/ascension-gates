--[[
	Stargate (Ori), server - Ascension Gates' own code. Everything else comes from CAP's Tollan gate (the base class):
	only our models, the class's own spawning (with its stone base) and the duplicator entry are set here.
]]
if (StarGate == nil or StarGate.CheckModule == nil or not StarGate.CheckModule("extra")) then return end
AddCSLuaFile("cl_init.lua")
AddCSLuaFile("shared.lua")
include("shared.lua")

ENT.Models = {
	Base = "models/agp/gates/agp_ori_gate_ring.mdl",
	Chevron = "models/agp/gates/agp_ori_gate_chevron.mdl",
}
local PLINTH = "models/agp/gates/agp_ori_gate_base.mdl"

-- like the Tollan gate's, but straight on to the gate base: the Tollan gate calls self.BaseClass.Initialize, and for a
-- class built on the Tollan gate that is the Tollan gate's own Initialize again (endless, a stack overflow)
function ENT:Initialize()
	util.PrecacheModel(self.Models.Base)
	util.PrecacheModel(self.Models.Chevron)
	self:SetModel(self.Models.Base)
	self:PhysicsInit(SOLID_VPHYSICS)
	self:SetMoveType(MOVETYPE_VPHYSICS)
	self:SetSolid(SOLID_VPHYSICS)
	baseclass.Get("stargate_base").Initialize(self)
	self:AddChevron()
end

-- the chevron at the top is the big one
function ENT:AddChevron()
	baseclass.Get("stargate_tollan").AddChevron(self)
	if (IsValid(self.Chevron[7])) then self.Chevron[7]:SetBodygroup(0, 1) end
end

-- the stone base alone, standing on the ground, frozen; the pack's ramp class when it is loaded
local function spawnPlinth(pos, ang)
	if (not util.IsValidModel(PLINTH)) then return end
	local r = ents.Create("ramp")
	if (not IsValid(r)) then r = ents.Create("prop_physics") end
	if (not IsValid(r)) then return end
	r:SetModel(PLINTH)
	r:SetPos(pos)
	r:SetAngles(ang)
	r:Spawn()
	r:Activate()
	local phys = r:GetPhysicsObject()
	if (IsValid(phys)) then phys:EnableMotion(false) end
	return r
end

-- from the menu: the gate standing in its base, or (alone) only the gate. Aimed at a ramp it snaps onto that one.
function ENT.SpawnOri(p, t, alone)
	if (not t.Hit) then return end
	local ang = IsValid(p) and p:GetAimVector():Angle() or Angle(0, 0, 0); ang.p = 0; ang.r = 0; ang.y = (ang.y + 180) % 360
	local plinth
	if (not alone and not IsValid(t.Entity)) then
		plinth = spawnPlinth(t.HitPos, ang)
		if (IsValid(plinth) and IsValid(p)) then
			undo.Create("Ramp") undo.AddEntity(plinth) undo.SetPlayer(p) undo.Finish()
			p:AddCleanup("props", plinth)
		end
	end
	local e = ents.Create("stargate_ori")
	if (not IsValid(e)) then return end
	e:SetPos(t.HitPos + Vector(0, 0, 90))
	e:Spawn()
	e:Activate()
	e:SetAngles(ang)
	e:SetGateGroup("M@")
	e:SetLocale(true)
	if (IsValid(plinth)) then
		e:CartersRamps({ Entity = plinth, HitPos = plinth:GetPos(), HitNormal = Vector(0, 0, 1) })
	elseif (not e:CartersRamps(t)) then
		e:StandOnGround(t, p)
	end
	e:SetWire("Dialing Mode", -1)
	return e
end

function ENT:SpawnFunction(p, t)
	return self.SpawnOri(p, t)
end

if (StarGate and StarGate.CAP_GmodDuplicator) then
	duplicator.RegisterEntityClass("stargate_ori", StarGate.CAP_GmodDuplicator, "Data")
end
