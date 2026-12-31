--[[
	Stargate (Destiny, Concept) - Ascension Gates' own code: a spawn-menu entry only. It spawns the Universe gate
	(stargate_universe) with the look of the early drawings for the series; nothing of this class ever stands in the world.
]]
ENT.Type = "anim"
ENT.Base = "base_anim"
ENT.PrintName = "Stargate (Destiny, Concept)"
ENT.Author = "Ascension Gates; after CAP's Universe gate (Llapp, AlexALX, The Sniper 9, Iziraider)"
ENT.Category = "Ascension Gates: Gates and Rings"
ENT.Spawnable = false
ENT.AdminSpawnable = false
list.Set("CAP.Entity", ENT.PrintName, ENT)

if CLIENT then
	if (SGLanguage ~= nil and SGLanguage.GetMessage ~= nil) then
		ENT.Category = SGLanguage.GetMessage("stargate_category")
		ENT.PrintName = SGLanguage.GetMessage("agp_destiny_gate_concept")
	end
	return
end

if (StarGate == nil or StarGate.CheckModule == nil or not StarGate.CheckModule("base")) then return end
AddCSLuaFile()

function ENT:SpawnFunction(p, t)
	if (StarGate.NotSpawnable and StarGate.NotSpawnable("stargate_universe", p)) then return end   -- a server that blocks the Universe gate blocks this too
	local gate = scripted_ents.Get("stargate_universe")
	if not (gate and gate.SpawnFunction) then return end
	local e = gate:SpawnFunction(p, t, "stargate_universe")
	if IsValid(e) then
		e:AGPSetConcept()
	end
	return e
end

function ENT:Initialize() self:Remove() end   -- never meant to exist on its own
