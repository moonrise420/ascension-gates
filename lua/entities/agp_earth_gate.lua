--[[
	Stargate (Earth-Built, Small) - Ascension Gates' own code: a spawn-menu entry only. It spawns the small Orlin gate
	(stargate_orlin) with our own model of a gate built properly on Earth; it never burns out. Nothing of this class ever
	stands in the world.
]]
ENT.Type = "anim"
ENT.Base = "base_anim"
ENT.PrintName = "Stargate (Earth-Built, Small)"
ENT.Author = "Ascension Gates; after CAP's Orlin gate (aVoN, Madman07, Llapp, Rafael De Jongh, Assassin21, AlexALX, Iziraider)"
ENT.Category = "Ascension Gates: Gates and Rings"
ENT.Spawnable = false
ENT.AdminSpawnable = false
list.Set("CAP.Entity", ENT.PrintName, ENT)

if CLIENT then
	if (SGLanguage ~= nil and SGLanguage.GetMessage ~= nil) then
		ENT.Category = SGLanguage.GetMessage("stargate_category")
		ENT.PrintName = SGLanguage.GetMessage("agp_earth_gate")
	end
	return
end

if (StarGate == nil or StarGate.CheckModule == nil or not StarGate.CheckModule("extra")) then return end
AddCSLuaFile()

function ENT:SpawnFunction(p, t)
	if (StarGate.NotSpawnable and StarGate.NotSpawnable("stargate_orlin", p)) then return end   -- a server that blocks the Orlin gate blocks this too
	local gate = scripted_ents.Get("stargate_orlin")
	if (not (gate and gate.AGPSetEarth and t.Hit) or not util.IsValidModel(gate.Models.Earth)) then return end
	local e = gate:AGPSpawnSmall(p, t, true)
	if (not IsValid(e)) then return end
	e:SetPrivate(false)   -- it has an address, so other gates may list and dial it
	e:SetLocale(true)   -- (as the SG-1 gate)
	e:SetGateName("Stargate Earth")
	return e
end

function ENT:Initialize() self:Remove() end   -- never meant to exist on its own
