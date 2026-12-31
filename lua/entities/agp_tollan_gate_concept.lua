--[[
	Stargate (Tollan, Concept) - Ascension Gates' own code: a spawn-menu entry only. It spawns the Tollan gate
	(stargate_tollan) with the look of the sketch for season 3; nothing of this class ever stands in the world.
]]
ENT.Type = "anim"
ENT.Base = "base_anim"
ENT.PrintName = "Stargate (Tollan, Concept)"
ENT.Author = "Ascension Gates; after CAP's Tollan gate (aVoN, Madman07, Llapp, Rafael De Jongh, assassin21, AlexALX)"
ENT.Category = "Ascension Gates: Gates and Rings"
ENT.Spawnable = false
ENT.AdminSpawnable = false
list.Set("CAP.Entity", ENT.PrintName, ENT)

if CLIENT then
	if (SGLanguage ~= nil and SGLanguage.GetMessage ~= nil) then
		ENT.Category = SGLanguage.GetMessage("stargate_category")
		ENT.PrintName = SGLanguage.GetMessage("agp_tollan_gate_concept")
	end
	return
end

if (StarGate == nil or StarGate.CheckModule == nil or not StarGate.CheckModule("extra")) then return end
AddCSLuaFile()

function ENT:SpawnFunction(p, t)
	if (StarGate.NotSpawnable and StarGate.NotSpawnable("stargate_tollan", p)) then return end   -- a server that blocks the Tollan gate blocks this too
	local gate = scripted_ents.Get("stargate_tollan")
	if not (gate and gate.SpawnFunction) then return end
	local e = gate:SpawnFunction(p, t, "stargate_tollan")
	if IsValid(e) then
		e:AGPSetConcept()
	end
	return e
end

function ENT:Initialize() self:Remove() end   -- never meant to exist on its own
