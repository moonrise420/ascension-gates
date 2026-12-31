--[[
	Stargate (Atlantis, Universe Symbols) - Ascension Gates' own code: a spawn-menu entry only. It spawns the
	Atlantis gate (stargate_atlantis) with the Universe gate's symbols on its ring (right-click "Ring symbols"); nothing of this
	class ever stands in the world.
]]
ENT.Type = "anim"
ENT.Base = "base_anim"
ENT.PrintName = "Stargate (Atlantis, Universe Symbols)"
ENT.Author = "Ascension Gates; CAP's Atlantis gate (aVoN, Madman07, Llapp, Rafael De Jongh, AlexALX)"
ENT.Category = "Ascension Gates: Gates and Rings"
ENT.Spawnable = false
ENT.AdminSpawnable = false
list.Set("CAP.Entity", ENT.PrintName, ENT)

if CLIENT then
	if (SGLanguage ~= nil and SGLanguage.GetMessage ~= nil) then
		ENT.Category = SGLanguage.GetMessage("stargate_category")
		ENT.PrintName = SGLanguage.GetMessage("agp_pegasus_gate_u")
	end
	return
end

if (StarGate == nil or StarGate.CheckModule == nil or not StarGate.CheckModule("base")) then return end
AddCSLuaFile()

function ENT:SpawnFunction(p, t)
	if (StarGate.NotSpawnable and StarGate.NotSpawnable("stargate_atlantis", p)) then return end   -- a server that blocks the Atlantis gate blocks this too
	local gate = scripted_ents.Get("stargate_atlantis")
	if not (gate and gate.SpawnFunction) then return end
	local e = gate:SpawnFunction(p, t, "stargate_atlantis")
	if IsValid(e) then
		e:TriggerInput("Ring Symbols", 2)
	end
	return e
end

function ENT:Initialize() self:Remove() end   -- never meant to exist on its own
