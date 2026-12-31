--[[
	DHD (Laptop) - Ascension Gates' own code: a spawn-menu entry only. It spawns the mobile DHD (mobile_dhd) as the field
	laptop, whose screen shows its gate; nothing of this class ever stands in the world.
]]
ENT.Type = "anim"
ENT.Base = "base_anim"
ENT.PrintName = "DHD (Laptop)"
ENT.Author = "Ascension Gates; CAP's mobile DHD (aVoN, AlexALX)"
ENT.Category = "Ascension Gates: Gates and Rings"
ENT.Spawnable = false
ENT.AdminSpawnable = false
list.Set("CAP.Entity", ENT.PrintName, ENT)

if CLIENT then
	if (SGLanguage ~= nil and SGLanguage.GetMessage ~= nil) then
		ENT.Category = SGLanguage.GetMessage("stargate_category")
		ENT.PrintName = SGLanguage.GetMessage("agp_dhd_laptop")
	end
	return
end

if (StarGate == nil or StarGate.CheckModule == nil or not StarGate.CheckModule("base")) then return end
AddCSLuaFile()

function ENT:SpawnFunction(p, t)
	if (not t.Hit) then return end
	-- a server that blocks the mobile DHD or its tool blocks this too
	if (StarGate.NotSpawnable and (StarGate.NotSpawnable("mobile_dhd", p) or StarGate.NotSpawnable("stargate_dhd", p, "tool"))) then return end
	local e = ents.Create("mobile_dhd")
	if (not IsValid(e)) then return end
	e:SetModel("models/agp/earth/dial_laptop.mdl")
	e:SetPos(t.HitPos + t.HitNormal * 0.2)
	e:SetAngles(Angle(0, (p:EyeAngles().y + 180) % 360, 0))   -- its keyboard toward the player
	e:Spawn()
	e:Activate()
	return e
end

function ENT:Initialize() self:Remove() end   -- never meant to exist on its own
