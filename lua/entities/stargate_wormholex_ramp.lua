--[[
	Wormhole X-Treme! ramp - Ascension Gates' own code: a spawn-menu entry only. It spawns the Wormhole X-Treme! gate's ramp alone (a gate spawned onto it snaps there); nothing of this class ever stands in the world.
]]
ENT.Type = "anim"
ENT.Base = "base_anim"
ENT.PrintName = "Wormhole X-Treme! ramp"
ENT.Author = "Ascension Gates"
ENT.Category = "Ascension Gates: Gates and Rings"
ENT.Spawnable = false
ENT.AdminSpawnable = false
list.Set("CAP.Entity", ENT.PrintName, ENT)

if CLIENT then
	if (SGLanguage ~= nil and SGLanguage.GetMessage ~= nil) then
		ENT.Category = SGLanguage.GetMessage("stargate_category")
		ENT.PrintName = SGLanguage.GetMessage("stargate_wormholex_ramp")
	end
	return
end

if (StarGate == nil or StarGate.CheckModule == nil or not StarGate.CheckModule("base")) then return end
AddCSLuaFile()

function ENT:SpawnFunction(p, t)
	local gate = scripted_ents.Get("stargate_wormholex")
	if not (gate and gate.SpawnWXT) then return end
	return gate.SpawnWXT(p, t, "ramp")
end

function ENT:Initialize() self:Remove() end   -- never meant to exist on its own
