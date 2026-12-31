--[[
	Stargate (Wormhole X-Treme!), server - Ascension Gates' own code. Everything else comes from CAP's Stargate Atlantis
	gate (the base class): only our models, the class's own spawning (with its ramp) and the duplicator entry are set here.
]]
if (StarGate == nil or StarGate.CheckModule == nil or not StarGate.CheckModule("base")) then return end
AddCSLuaFile("cl_init.lua")
AddCSLuaFile("shared.lua")
include("shared.lua")

ENT.Models = {
	Base = "models/agp/gates/agp_wxt_base.mdl",
	Chevron = "models/agp/gates/agp_wxt_chevron.mdl",
	Dial = {
		"models/agp/gates/agp_wxt_dial_part1.mdl",
		"models/agp/gates/agp_wxt_dial_part2.mdl",
	},
	Incoming = {
		"models/agp/gates/agp_wxt_incoming_part1.mdl",
		"models/agp/gates/agp_wxt_incoming_part2.mdl",
	},
}
ENT.RampModel = "models/agp/gates/agp_wxt_ramp.mdl"

-- like the Atlantis gate's, but straight on to the gate base: the Atlantis gate calls self.BaseClass.Initialize, and
-- for a class built on the Atlantis gate that is the Atlantis gate's own Initialize again (endless, a stack overflow)
function ENT:Initialize()
	util.PrecacheModel(self.Models.Base)
	util.PrecacheModel(self.Models.Chevron)
	for i = 1, 2 do
		util.PrecacheModel(self.Models.Dial[i])
		util.PrecacheModel(self.Models.Incoming[i])
	end
	self:SetModel(self.Models.Base)
	self:PhysicsInit(SOLID_VPHYSICS)
	self:SetMoveType(MOVETYPE_VPHYSICS)
	self:SetSolid(SOLID_VPHYSICS)
	self:Fire("skin", 1)
	baseclass.Get("stargate_base").Initialize(self)
	self:AddRing()
	self:AddChevron()
	self.SpinLight = 1
	self.AtlType = false
	self.AtlTypeAct = false
	self.FasterDial = false
	self.Owner = nil
	timer.Create("AtlTypeThink" .. self:EntIndex(), 5.0, 0, function() if IsValid(self) then self:AtlTypeThink() end end)
end

-- the running light: two of its 36 places share one number plate, two plates stand between two chevrons, and a chevron's
-- own place belongs to the plate before it. Turning backwards the last step therefore lit the plate behind the chevron for
-- a moment before the chevron locked: that way round every place is shown one further on, so it stops in front of it
function ENT:RingLight(light, inbound, shutdown, atlantis)
	if not inbound then
		local last = self.AGPWxtLast
		if shutdown or light == 0 and last ~= 1 then
			self.AGPWxtLast = nil
			self.AGPLastLight = nil   -- (the light goes out: after place 1 the Atlantis gate took that for one more step over the top)
		else
			self.AGPWxtLast = light
			if last and light == last - 1 then light = light % 36 + 1 end
		end
	end
	baseclass.Get("stargate_atlantis").RingLight(self, light, inbound, shutdown, atlantis)
end

-- the ramp's rope lights (its skin 1: bulbs that chase toward the gate) run while any chevron is lit - dialling out,
-- dialling in and open - and go dark with the last chevron, as the series' drawing has it ("rope light to chase toward
-- portal" along the ramp's edges). Only ramps welded to this gate (spawned with it, or the gate snapped onto them).
local RAMP = "models/agp/gates/agp_wxt_ramp.mdl"
function ENT:ActivateChevron(chev, b, inbound, body, fasterdial)
	baseclass.Get("stargate_atlantis").ActivateChevron(self, chev, b, inbound, body, fasterdial)
	-- the outbound dial sequences call this with the gate's Lua table (its GetTable()), not the entity: take the entity
	-- from it (.Entity)
	local ent = isentity(self) and self or (istable(self) and self.Entity)
	if not IsValid(ent) then return end
	timer.Create("AGP_WXTRamp" .. ent:EntIndex(), 0.1, 1, function()
		if not IsValid(ent) or not ent.Chevron then return end
		local on = false
		for i = 1, 9 do
			local c = ent.Chevron[i]
			if IsValid(c) and c:GetSkin() == 3 then on = true break end
		end
		for _, c in pairs(constraint.FindConstraints(ent, "Weld")) do
			local o = c.Ent1 == ent and c.Ent2 or c.Ent1
			if IsValid(o) and o:GetModel() == RAMP then o:SetSkin(on and 1 or 0) end
		end
	end)
end

-- the ramp alone, standing on the ground at pos (its lowest point there), frozen; the pack's ramp class when it is loaded
local function spawnRamp(p, pos, ang)
	local r = ents.Create("ramp")
	if not IsValid(r) then r = ents.Create("prop_physics") end
	if not IsValid(r) then return end
	r:SetModel(RAMP)
	r:SetPos(pos)
	r:SetAngles(ang)
	r:Spawn()
	r:Activate()
	local phys = r:GetPhysicsObject()
	if IsValid(phys) then phys:EnableMotion(false) end
	r:SetPos(pos - Vector(0, 0, r:OBBMins().z))
	return r
end

-- spawning from the menu: "both" (gate standing on its ramp - the series' drawing is one device), "gate" (the gate
-- alone; aimed at a ramp, ours or one of the pack's, it snaps onto it as other gates do) or "ramp" (the ramp alone;
-- a gate spawned onto it later snaps there)
function ENT.SpawnWXT(p, t, mode)
	if (not t.Hit) then return end
	local ang = IsValid(p) and p:GetAimVector():Angle() or Angle(0, 0, 0); ang.p = 0; ang.r = 0; ang.y = (ang.y + 180) % 360
	local ramp
	if (mode == "both" and not IsValid(t.Entity)) or mode == "ramp" then
		if not util.IsValidModel(RAMP) then return end
		ramp = spawnRamp(p, t.HitPos, ang)
		if mode == "ramp" then return ramp end
		if IsValid(ramp) and IsValid(p) then
			undo.Create("Ramp") undo.AddEntity(ramp) undo.SetPlayer(p) undo.Finish()
			p:AddCleanup("props", ramp)
		end
	end
	local e = ents.Create("stargate_wormholex")
	if not IsValid(e) then return end
	e:SetPos(t.HitPos + Vector(0, 0, 90))
	e:Spawn()
	e:Activate()
	e:SetAngles(ang)
	e:SetGateGroup("M@")
	e:SetLocale(true)
	if IsValid(ramp) then
		e:CartersRamps({ Entity = ramp, HitPos = ramp:GetPos(), HitNormal = Vector(0, 0, 1) })
	elseif not e:CartersRamps(t) then
		-- alone on the ground: the ring stands on it, 1 unit above (as every gate, stargate_base); spawned at the aim
		-- point + 90 its lower third was in the ground
		e:StandOnGround(t, p)
	end
	e:SetWire("Dialing Mode", -1)
	return e
end

function ENT:SpawnFunction(p, t)
	return self.SpawnWXT(p, t, "both")
end

if (StarGate and StarGate.CAP_GmodDuplicator) then
	duplicator.RegisterEntityClass("stargate_wormholex", StarGate.CAP_GmodDuplicator, "Data")
end
