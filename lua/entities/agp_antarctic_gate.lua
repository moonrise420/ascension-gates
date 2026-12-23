--[[
	Stargate (SG-1, Antarctic) - Ascension Gates' own code: a spawn-menu entry only. It spawns the SG-1 gate (stargate_sg1)
	as Earth's second gate, found in Antarctica: point of origin Antarctic (right-click menu); nothing of this class ever
	stands in the world.
]]
ENT.Type = "anim"
ENT.Base = "base_anim"
ENT.PrintName = "Stargate (SG-1, Antarctic)"
ENT.Author = "Ascension Gates; CAP's SG-1 gate (aVoN, Madman07, Llapp, Rafael De Jongh, AlexALX)"
ENT.Category = "Ascension Gates: Gates and Rings"
ENT.Spawnable = false
ENT.AdminSpawnable = false
list.Set("CAP.Entity", ENT.PrintName, ENT)

if CLIENT then
	if (SGLanguage ~= nil and SGLanguage.GetMessage ~= nil) then
		ENT.Category = SGLanguage.GetMessage("stargate_category")
		ENT.PrintName = SGLanguage.GetMessage("agp_antarctic_gate")
	end
	return
end

if (StarGate == nil or StarGate.CheckModule == nil or not StarGate.CheckModule("base")) then return end
AddCSLuaFile()

function ENT:SpawnFunction(p, t)
	if (StarGate.NotSpawnable and StarGate.NotSpawnable("stargate_sg1", p)) then return end   -- a server that blocks the SG-1 gate blocks this too
	local gate = scripted_ents.Get("stargate_sg1")
	if not (gate and gate.SpawnFunction) then return end
	local e = gate:SpawnFunction(p, t, "stargate_sg1")
	if IsValid(e) then
		e:TriggerInput("Set Point of Origin", 3)   -- Antarctic: its symbol on the ring's top and on the DHD's "#"
	end
	return e
end

function ENT:Initialize() self:Remove() end   -- never meant to exist on its own
