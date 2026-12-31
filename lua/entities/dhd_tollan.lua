--[[
	DHD (Tollan) - a player's wish: a white / light grey Milky Way DHD with blue glows, the horns pointing down and
	towards the user, to stand beside the Tollan gate (stargate_tollan).
	The SG-1 DHD's dialling, keys and symbols (dhd_base); pressed keys, the centre and its ring glow blue.
	Models and textures: Ascension Gates (models/agp/dhd_tollan, materials/agp/dhd_tollan), made from CAP's Milky Way
	DHD shape (models/markjaw/dhd_new, by MarkJaw). The key symbols are CAP's Milky Way set.
]]
if (StarGate ~= nil and StarGate.LifeSupportAndWire ~= nil) then
	StarGate.LifeSupportAndWire(ENT)
end

ENT.Type = "anim"
ENT.Base = "dhd_base"
ENT.PrintName = "DHD (Tollan)"
ENT.Author = "Ascension Gates; CAP's DHD (aVoN, Madman07, Llapp, Rafael De Jongh, MarkJaw, AlexALX)"
ENT.Category = "StarGates and Rings"
list.Set("CAP.Entity", ENT.PrintName, ENT)
ENT.IsDHD = true
ENT.IsDHDSg1 = true -- (the SG-1 DHD's wire inputs, menu entries and ring handling)
ENT.IsDHDTollan = true

ENT.Color = {
	chevron = "90 200 255" -- (the letters over the pressed keys)
}

if CLIENT then
	if (SGLanguage ~= nil and SGLanguage.GetMessage ~= nil) then
		ENT.Category = SGLanguage.GetMessage("stargate_category")
		if (SGLanguage.ValidMessage == nil or SGLanguage.ValidMessage("dhd_tollan")) then ENT.PrintName = SGLanguage.GetMessage("dhd_tollan") end
	end
	ENT.RenderGroup = RENDERGROUP_BOTH -- (as the SG-1 DHD: avoids the clipping bug)
	return
end

if (StarGate == nil or StarGate.CheckModule == nil or not StarGate.CheckModule("base")) then return end
AddCSLuaFile()

ENT.PlorkSound = "stargate/dhd_sg1.mp3"
ENT.ChevSounds = { Sound("stargate/dhd/sg1/press.mp3"), Sound("stargate/dhd/sg1/press_2.mp3"), Sound("stargate/dhd/sg1/press_3.mp3"), Sound("stargate/dhd/sg1/press_4.mp3"), Sound("stargate/dhd/sg1/press_5.mp3"), Sound("stargate/dhd/sg1/press_6.mp3"), Sound("stargate/dhd/sg1/press_7.mp3") }

ENT.Model = "models/agp/dhd_tollan/agp_dhd_tollan.mdl"
ENT.ModelBroken = "models/agp/dhd_tollan/agp_dhd_tollan_open.mdl"
-- skins of the keys and of the centre: even = dark, odd = lit (dhd_base uses SkinNumber and SkinNumber + 1; the centre 0 and 1)
ENT.SkinNumber = 0

ENT.ChevronModel = { -- the same keys in the same order as dhd_base (each key keeps its address character), our models
	"models/agp/dhd_tollan/buttons/b33.mdl",
	"models/agp/dhd_tollan/buttons/b34.mdl",
	"models/agp/dhd_tollan/buttons/b35.mdl",
	"models/agp/dhd_tollan/buttons/b36.mdl",
	"models/agp/dhd_tollan/buttons/b37.mdl",
	"models/agp/dhd_tollan/buttons/b38.mdl",
	"models/agp/dhd_tollan/buttons/b20.mdl",
	"models/agp/dhd_tollan/buttons/b21.mdl",
	"models/agp/dhd_tollan/buttons/b22.mdl",
	"models/agp/dhd_tollan/buttons/b23.mdl",
	"models/agp/dhd_tollan/buttons/b24.mdl",
	"models/agp/dhd_tollan/buttons/b25.mdl",
	"models/agp/dhd_tollan/buttons/b26.mdl",
	"models/agp/dhd_tollan/buttons/b27.mdl",
	"models/agp/dhd_tollan/buttons/b28.mdl",
	"models/agp/dhd_tollan/buttons/b29.mdl",
	"models/agp/dhd_tollan/buttons/b30.mdl",
	"models/agp/dhd_tollan/buttons/b31.mdl",
	"models/agp/dhd_tollan/buttons/b32.mdl",
	"models/agp/dhd_tollan/buttons/b14.mdl",
	"models/agp/dhd_tollan/buttons/b15.mdl",
	"models/agp/dhd_tollan/buttons/b16.mdl",
	"models/agp/dhd_tollan/buttons/b17.mdl",
	"models/agp/dhd_tollan/buttons/b18.mdl",
	"models/agp/dhd_tollan/buttons/b19.mdl",
	"models/agp/dhd_tollan/buttons/b1.mdl",
	"models/agp/dhd_tollan/buttons/b2.mdl",
	"models/agp/dhd_tollan/buttons/b3.mdl",
	"models/agp/dhd_tollan/buttons/b4.mdl",
	"models/agp/dhd_tollan/buttons/b5.mdl",
	"models/agp/dhd_tollan/buttons/b6.mdl",
	"models/agp/dhd_tollan/buttons/b7.mdl",
	"models/agp/dhd_tollan/buttons/b8.mdl",
	"models/agp/dhd_tollan/buttons/b9.mdl",
	"models/agp/dhd_tollan/buttons/b10.mdl",
	"models/agp/dhd_tollan/buttons/b11.mdl",
	"models/agp/dhd_tollan/buttons/b12.mdl",
	"models/agp/dhd_tollan/buttons/b13.mdl",
	"models/agp/dhd_tollan/buttons/dial.mdl",
}

function ENT:SpawnFunction(p, tr, cls)
	if (not tr.Hit) then return end
	local e = ents.Create(cls or self.ClassName or "dhd_tollan")
	e:SetPos(tr.HitPos - Vector(0, 0, 7.8 + 7))
	e:Spawn()
	e:Activate()
	local ang = p:GetAimVector():Angle()
	ang.p = 15
	ang.r = 0
	ang.y = (ang.y + 180) % 360
	e:SetAngles(ang)
	e:CartersRampsDHD(tr)
	return e
end

if (StarGate and StarGate.CAP_GmodDuplicator) then
	duplicator.RegisterEntityClass("dhd_tollan", StarGate.CAP_GmodDuplicator, "Data")
end
