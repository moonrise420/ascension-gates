--[[
	DHD (Movie, Altar) - Ascension Gates' second film-style DHD: a painted sandstone offering altar (winged sun disc,
	papyrus-bundle columns, striped cornice) with cream keys and the film's symbols in lapis blue. Dials and switches
	between the Abydos and Giza symbols like DHD (Movie); the address plate on the front follows the keys.
	Models and textures: Ascension Gates (models/agp/dhd_movie_altar).
]]
if (StarGate ~= nil and StarGate.LifeSupportAndWire ~= nil) then
	StarGate.LifeSupportAndWire(ENT)
end

ENT.Type = "anim"
ENT.Base = "dhd_movie"
ENT.PrintName = "DHD (Movie, Altar)"
ENT.Author = "Ascension Gates; CAP's DHD (aVoN, Madman07, Llapp, Rafael De Jongh, MarkJaw, AlexALX)"
ENT.Category = "StarGates and Rings"
list.Set("CAP.Entity", ENT.PrintName, ENT)
ENT.IsDHD = true
ENT.IsDHDSg1 = true
ENT.IsDHDMovie = true
ENT.AGPBodySkins = true   -- body skin 0 = address plate in Abydos symbols, 1 = Giza
ENT.AGPDarkLetters = true -- dark letters with a light edge (as on the concept stand): white ones vanished on the cream keys

ENT.Color = {
	chevron = "160 210 255"
}

if CLIENT then
	if (SGLanguage ~= nil and SGLanguage.GetMessage ~= nil) then
		ENT.Category = SGLanguage.GetMessage("stargate_category")
		ENT.PrintName = SGLanguage.GetMessage("agp_dhd_movie_altar")
	end
	ENT.RenderGroup = RENDERGROUP_BOTH
	return
end

if (StarGate == nil or StarGate.CheckModule == nil or not StarGate.CheckModule("base")) then return end
AddCSLuaFile()

ENT.Model = "models/agp/dhd_movie_altar/dhd_movie_altar_base.mdl"
ENT.ModelBroken = "models/agp/dhd_movie_altar/dhd_movie_altar_open.mdl"
ENT.SkinNumber = 0

ENT.ChevronModel = { -- the same keys in the same order as dhd_base (each key keeps its address character), the altar's models
	"models/agp/dhd_movie_altar/buttons/b33.mdl",
	"models/agp/dhd_movie_altar/buttons/b34.mdl",
	"models/agp/dhd_movie_altar/buttons/b35.mdl",
	"models/agp/dhd_movie_altar/buttons/b36.mdl",
	"models/agp/dhd_movie_altar/buttons/b37.mdl",
	"models/agp/dhd_movie_altar/buttons/b38.mdl",
	"models/agp/dhd_movie_altar/buttons/b20.mdl",
	"models/agp/dhd_movie_altar/buttons/b21.mdl",
	"models/agp/dhd_movie_altar/buttons/b22.mdl",
	"models/agp/dhd_movie_altar/buttons/b23.mdl",
	"models/agp/dhd_movie_altar/buttons/b24.mdl",
	"models/agp/dhd_movie_altar/buttons/b25.mdl",
	"models/agp/dhd_movie_altar/buttons/b26.mdl",
	"models/agp/dhd_movie_altar/buttons/b27.mdl",
	"models/agp/dhd_movie_altar/buttons/b28.mdl",
	"models/agp/dhd_movie_altar/buttons/b29.mdl",
	"models/agp/dhd_movie_altar/buttons/b30.mdl",
	"models/agp/dhd_movie_altar/buttons/b31.mdl",
	"models/agp/dhd_movie_altar/buttons/b32.mdl",
	"models/agp/dhd_movie_altar/buttons/b14.mdl",
	"models/agp/dhd_movie_altar/buttons/b15.mdl",
	"models/agp/dhd_movie_altar/buttons/b16.mdl",
	"models/agp/dhd_movie_altar/buttons/b17.mdl",
	"models/agp/dhd_movie_altar/buttons/b18.mdl",
	"models/agp/dhd_movie_altar/buttons/b19.mdl",
	"models/agp/dhd_movie_altar/buttons/b1.mdl",
	"models/agp/dhd_movie_altar/buttons/b2.mdl",
	"models/agp/dhd_movie_altar/buttons/b3.mdl",
	"models/agp/dhd_movie_altar/buttons/b4.mdl",
	"models/agp/dhd_movie_altar/buttons/b5.mdl",
	"models/agp/dhd_movie_altar/buttons/b6.mdl",
	"models/agp/dhd_movie_altar/buttons/b7.mdl",
	"models/agp/dhd_movie_altar/buttons/b8.mdl",
	"models/agp/dhd_movie_altar/buttons/b9.mdl",
	"models/agp/dhd_movie_altar/buttons/b10.mdl",
	"models/agp/dhd_movie_altar/buttons/b11.mdl",
	"models/agp/dhd_movie_altar/buttons/b12.mdl",
	"models/agp/dhd_movie_altar/buttons/b13.mdl",
	"models/agp/dhd_movie_altar/buttons/dial.mdl",
}

-- (the spawn menu reads SpawnFunction from this file's own table, not from the base)
function ENT:SpawnFunction(p, tr, cls)
	local base = scripted_ents.GetStored("dhd_movie")
	if (not (base and base.t.SpawnFunction)) then return end
	return base.t.SpawnFunction(self, p, tr, "dhd_movie_altar")
end

if (StarGate and StarGate.CAP_GmodDuplicator) then
	duplicator.RegisterEntityClass("dhd_movie_altar", StarGate.CAP_GmodDuplicator, "Data")
end
