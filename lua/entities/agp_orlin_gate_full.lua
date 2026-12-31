--[[
	Stargate (Orlin, Full Size) - Ascension Gates' own code: a spawn-menu entry only. It spawns the Orlin gate (stargate_orlin) as
	big as a normal Stargate, standing in the full size ramp; nothing of this class ever stands in the world.
]]
ENT.Type = "anim"
ENT.Base = "base_anim"
ENT.PrintName = "Stargate (Orlin, Full Size)"
ENT.Author = "Ascension Gates; CAP's Orlin gate (aVoN, Madman07, Llapp, Rafael De Jongh, Assassin21, AlexALX, Iziraider)"
ENT.Category = "Ascension Gates: Gates and Rings"
ENT.Spawnable = false
ENT.AdminSpawnable = false
list.Set("CAP.Entity", ENT.PrintName, ENT)

if CLIENT then
	if (SGLanguage ~= nil and SGLanguage.GetMessage ~= nil) then
		ENT.Category = SGLanguage.GetMessage("stargate_category")
		ENT.PrintName = SGLanguage.GetMessage("agp_orlin_gate_full")
	end
	return
end

if (StarGate == nil or StarGate.CheckModule == nil or not StarGate.CheckModule("extra")) then return end
AddCSLuaFile()

function ENT:SpawnFunction(p, t)
	if (StarGate.NotSpawnable and StarGate.NotSpawnable("stargate_orlin", p)) then return end   -- a server that blocks the Orlin gate blocks this too
	local gate = scripted_ents.Get("stargate_orlin")
	if not (gate and gate.AGPSpawnFull) then return end
	return gate:AGPSpawnFull(p, t)
end

function ENT:Initialize() self:Remove() end   -- never meant to exist on its own
