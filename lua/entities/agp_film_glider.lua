--[[
	Death Glider (Movie) - Ascension Gates' own code: a spawn-menu entry only. It spawns the Death Glider
	(sg_vehicle_glider) in the body the 1994 film gave it (a player's wish); nothing of this class ever stands in the world.
]]
ENT.Type = "anim"
ENT.Base = "base_anim"
ENT.PrintName = "Death Glider (Movie)"
ENT.Author = "Ascension Gates; flies like CAP's Death Glider (RononDex, Iziraider, Rafael De Jongh)"
ENT.Category = "Ships"
ENT.Spawnable = false
ENT.AdminSpawnable = false
list.Set("CAP.Entity", ENT.PrintName, ENT)

if CLIENT then
	if (SGLanguage ~= nil and SGLanguage.GetMessage ~= nil) then
		ENT.Category = SGLanguage.GetMessage("entity_ships_cat")
		ENT.PrintName = SGLanguage.GetMessage("agp_film_glider")
	end
	return
end

if (StarGate == nil or StarGate.CheckModule == nil or not StarGate.CheckModule("ship")) then return end
AddCSLuaFile()

function ENT:SpawnFunction(p, t)
	if (StarGate.NotSpawnable and StarGate.NotSpawnable("sg_vehicle_glider", p)) then return end   -- a server that blocks it blocks this one too
	local e = scripted_ents.Get("sg_vehicle_glider")
	if (e and e.SpawnFunction) then return e:SpawnFunction(p, t, "sg_vehicle_glider", true) end
end

function ENT:Initialize() self:Remove() end   -- never meant to exist on its own
