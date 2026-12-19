--[[
	DHD (City, Milky Way) - Ascension Gates' own code: a spawn-menu entry only. It spawns CAP's City DHD (dhd_city) with
	Milky Way glyphs instead of Pegasus ones (a player's wish); nothing of this class ever stands in the world.
]]
ENT.Type = "anim"
ENT.Base = "base_anim"
ENT.PrintName = "DHD (City, Milky Way)"
ENT.Author = "Ascension Gates; CAP's City DHD (Madman07, ZsDaniel, AlexALX)"
ENT.Category = "Ascension Gates: Gates and Rings"
ENT.Spawnable = false
ENT.AdminSpawnable = false
list.Set("CAP.Entity", ENT.PrintName, ENT)

if CLIENT then
	if (SGLanguage ~= nil and SGLanguage.GetMessage ~= nil) then
		ENT.Category = SGLanguage.GetMessage("stargate_category")
		ENT.PrintName = SGLanguage.GetMessage("dhd_city_mw")
	end
	return
end

if (StarGate == nil or StarGate.CheckModule == nil or not StarGate.CheckModule("base")) then return end
AddCSLuaFile()

function ENT:SpawnFunction(p, t)
	local city = scripted_ents.Get("dhd_city")
	if not (city and city.SpawnFunction) then return end
	local e = city:SpawnFunction(p, t, "dhd_city")
	if IsValid(e) and e.SetAGPMilkyWayGlyphs then e:SetAGPMilkyWayGlyphs(true) end
	return e
end

function ENT:Initialize() self:Remove() end   -- never meant to exist on its own
