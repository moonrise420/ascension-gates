--[[
	DHD (Pegasus concept) - Ascension Gates' own code: a spawn-menu entry only. It spawns CAP's City DHD (dhd_city) on
	the planetside Atlantean DHD stand after James Robbins' concept art for the Atlantis pilot (a player's wish), leaning
	back so its panel faces the player and its base sunk a little into the ground; nothing of this class ever stands in
	the world.
]]
ENT.Type = "anim"
ENT.Base = "base_anim"
ENT.PrintName = "DHD (Pegasus concept)"
ENT.Author = "Ascension Gates; CAP's City DHD (Madman07, ZsDaniel, AlexALX)"
ENT.Category = "Ascension Gates: Gates and Rings"
ENT.Spawnable = false
ENT.AdminSpawnable = false
list.Set("CAP.Entity", ENT.PrintName, ENT)

if CLIENT then
	if (SGLanguage ~= nil and SGLanguage.GetMessage ~= nil) then
		ENT.Category = SGLanguage.GetMessage("stargate_category")
		ENT.PrintName = SGLanguage.GetMessage("dhd_city_concept")
	end
	return
end

if (StarGate == nil or StarGate.CheckModule == nil or not StarGate.CheckModule("base")) then return end
AddCSLuaFile()

function ENT:SpawnFunction(p, t)
	local city = scripted_ents.Get("dhd_city")
	if not (city and city.SpawnFunction) then return end
	local e = city:SpawnFunction(p, t, "dhd_city")
	if not (IsValid(e) and e.SetAGPConceptLook) then return e end
	e:SetAGPConceptLook(true)
	local ang = e:GetAngles()
	e:SetAngles(Angle(e.AGPConceptPitch or 12, ang.y, 0))
	e:SetPos(t.HitPos + Vector(0, 0, e.AGPConceptGround or 9))
	local ph = e:GetPhysicsObject()
	if IsValid(ph) then ph:EnableMotion(false) end
	return e
end

function ENT:Initialize() self:Remove() end   -- never meant to exist on its own
