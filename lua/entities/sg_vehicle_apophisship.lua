--[[
	Apophis' mothership (end of season 4, start of season 5) - Ascension Gates' own model and code, designed after the series:
	a red pyramid on a dark hull with long arms. Everything else: agp_mothership_base.
]]
ENT.Type = "vehicle"
ENT.Base = "agp_mothership_base"
ENT.Spawnable = false -- in our spawn tab
ENT.PrintName = "Apophis' Mothership"
if (SGLanguage ~= nil and SGLanguage.GetMessage ~= nil) then ENT.PrintName = SGLanguage.GetMessage("ent_ship_apophisship") end
ENT.WireDebugName = ENT.PrintName
ENT.Author = "Ascension Gates"
ENT.Category = "Ships"
if (SGLanguage ~= nil and SGLanguage.GetMessage ~= nil) then ENT.Category = SGLanguage.GetMessage("cat_capital_ship") end
list.Set("CAP.Entity", ENT.PrintName, ENT)
ENT.AGPModelPath = "models/agp/goauld_ships/agp_apophis_ship.mdl"
ENT.AGPLayout = "ApophisShip"
ENT.AGPHull = 30000
ENT.AGPShield = { model = "models/iziraider/shields/8x8x7.mdl", yaw = 0, offset = Vector(0, 0, 345), scale = Vector(1.755, 2.77, 0.81), bounds = Vector(3510, 5540, 1417), color = { 1, 0.85, 0.5 } }
ENT.AGPShieldHP, ENT.AGPShieldBeamTime = 28000, 28
ENT.AGPSpawnUp, ENT.AGPClear = 880, 4600
ENT.AGPCamBack, ENT.AGPCamUp = 1.6, 0.4   -- (the crosshair stands free over the pyramid)
ENT.AGPSpeeds = { 1500, 700, 2100, 650, 550 }
-- its broad side is the front (as in the series), the long arms reach out to the sides: the guns sit at the ends of the
-- armour on the four arms that point forward
ENT.AGPGuns = { Vector(2012, 982, -104), Vector(2012, -982, -104), Vector(1852, 2680, -12), Vector(1852, -2680, -12) }
ENT.AGPGunEvery, ENT.AGPGunDamage = 0.3, 260
ENT.AGPVolley = { down = true, class = "energy_pulse", count = 10, size = 10, damage = 320, cool = 8, front = 0.33, wide = 0.45, color = Color(255, 180, 100), sound = "weapons/hatak_fire.mp3", level = 100 }

if SERVER then
	AddCSLuaFile()

	if (StarGate and StarGate.CAP_GmodDuplicator) then
		duplicator.RegisterEntityClass("sg_vehicle_apophisship", StarGate.CAP_GmodDuplicator, "Data")
	end
end

if CLIENT and AGP and AGP.MothershipKeys then
	AGP.MothershipKeys("ApophisShip")
end
