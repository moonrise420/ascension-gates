--[[
	Wormhole X-Treme! gate only - Ascension Gates' own code: a spawn-menu entry only. It spawns the Wormhole X-Treme! gate without its ramp (stargate_wormholex; aimed at a ramp it snaps onto it); nothing of this class ever stands in the world.
]]
ENT.Type = "anim"
ENT.Base = "base_anim"
ENT.PrintName = "Wormhole X-Treme! gate only"
ENT.Author = "Ascension Gates"
ENT.Category = "Ascension Gates: Gates and Rings"
ENT.Spawnable = false
ENT.AdminSpawnable = false
list.Set("CAP.Entity", ENT.PrintName, ENT)

if CLIENT then
	if (SGLanguage ~= nil and SGLanguage.GetMessage ~= nil) then
		ENT.Category = SGLanguage.GetMessage("stargate_category")
		ENT.PrintName = SGLanguage.GetMessage("stargate_wormholex_gate")
	end
	return
end

if (StarGate == nil or StarGate.CheckModule == nil or not StarGate.CheckModule("base")) then return end
AddCSLuaFile()

function ENT:SpawnFunction(p, t)
	local gate = scripted_ents.Get("stargate_wormholex")
	if not (gate and gate.SpawnWXT) then return end
	return gate.SpawnWXT(p, t, "gate")
end

function ENT:Initialize() self:Remove() end   -- never meant to exist on its own
