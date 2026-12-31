--[[
	Ori gate only - Ascension Gates' own code: a spawn-menu entry only. It spawns the Ori gate without its base (stargate_ori; aimed at a ramp it snaps onto it); nothing of this class ever stands in the world.
]]
ENT.Type = "anim"
ENT.Base = "base_anim"
ENT.PrintName = "Ori gate only"
ENT.Author = "Ascension Gates"
ENT.Category = "Ascension Gates: Gates and Rings"
ENT.Spawnable = false
ENT.AdminSpawnable = false
list.Set("CAP.Entity", ENT.PrintName, ENT)

if CLIENT then
	if (SGLanguage ~= nil and SGLanguage.GetMessage ~= nil) then
		ENT.Category = SGLanguage.GetMessage("stargate_category")
		ENT.PrintName = SGLanguage.GetMessage("stargate_ori_gate")
	end
	return
end

if (StarGate == nil or StarGate.CheckModule == nil or not StarGate.CheckModule("base")) then return end
AddCSLuaFile()

function ENT:SpawnFunction(p, t)
	local gate = scripted_ents.Get("stargate_ori")
	if not (gate and gate.SpawnOri) then return end
	return gate.SpawnOri(p, t, true)
end

function ENT:Initialize() self:Remove() end   -- never meant to exist on its own
