--[[
	M.A.L.P. (Movie) - Ascension Gates' own code: a spawn-menu entry only. It spawns the M.A.L.P.
	(malp) in the body the 1994 film gave it (a player's wish); nothing of this class ever stands in the world.
]]
ENT.Type = "anim"
ENT.Base = "base_anim"
ENT.PrintName = "M.A.L.P. (Movie)"
ENT.Author = "Ascension Gates; drives like CAP's M.A.L.P. (RononDex, MadJawa)"
ENT.Category = "Ascension Gates"
ENT.Spawnable = false
ENT.AdminSpawnable = false
list.Set("CAP.Entity", ENT.PrintName, ENT)

if CLIENT then
	if (SGLanguage ~= nil and SGLanguage.GetMessage ~= nil) then
		ENT.Category = SGLanguage.GetMessage("entity_main_cat")
		ENT.PrintName = SGLanguage.GetMessage("agp_film_malp")
	end
	return
end

if (StarGate == nil or StarGate.CheckModule == nil or not StarGate.CheckModule("base")) then return end
AddCSLuaFile()

function ENT:SpawnFunction(p, t)
	if (StarGate.NotSpawnable and StarGate.NotSpawnable("malp", p)) then return end   -- a server that blocks it blocks this one too
	local e = scripted_ents.Get("malp")
	if (e and e.SpawnFunction) then return e:SpawnFunction(p, t, "malp", true) end
end

function ENT:Initialize() self:Remove() end   -- never meant to exist on its own
