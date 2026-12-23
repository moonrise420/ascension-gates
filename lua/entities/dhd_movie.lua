--[[
	DHD (Movie) - Ascension Gates' own DHD in the style of the 1994 film's gate (the film itself never showed a DHD):
	the SG-1 DHD's shape and dialling (dhd_base) in the film gate's weathered silver, the film's symbols on the keys and
	a quartz centre. The keys show the Abydos symbols when the gate beside it has Abydos as its point of origin (or no
	gate is near), else the Giza (Earth) symbols.
	Models and textures: Ascension Gates (models/agp/dhd_movie), made from CAP's DHD shape (MarkJaw).
]]
if (StarGate ~= nil and StarGate.LifeSupportAndWire ~= nil) then
	StarGate.LifeSupportAndWire(ENT)
end

ENT.Type = "anim"
ENT.Base = "dhd_base"
ENT.PrintName = "DHD (Movie)"
ENT.Author = "Ascension Gates; CAP's DHD (aVoN, Madman07, Llapp, Rafael De Jongh, MarkJaw, AlexALX)"
ENT.Category = "StarGates and Rings"
list.Set("CAP.Entity", ENT.PrintName, ENT)
ENT.IsDHD = true
ENT.IsDHDSg1 = true
ENT.IsDHDMovie = true

ENT.Color = {
	chevron = "160 210 255"
}

if CLIENT then
	if (SGLanguage ~= nil and SGLanguage.GetMessage ~= nil) then
		ENT.Category = SGLanguage.GetMessage("stargate_category")
		ENT.PrintName = SGLanguage.GetMessage("agp_dhd_movie")
	end
	ENT.RenderGroup = RENDERGROUP_BOTH -- (as the SG-1 DHD: avoids the clipping bug)
	return
end

if (StarGate == nil or StarGate.CheckModule == nil or not StarGate.CheckModule("base")) then return end
AddCSLuaFile()

ENT.PlorkSound = "stargate/dhd_sg1.mp3"
ENT.ChevSounds = { Sound("stargate/dhd/sg1/press.mp3"), Sound("stargate/dhd/sg1/press_2.mp3"), Sound("stargate/dhd/sg1/press_3.mp3"), Sound("stargate/dhd/sg1/press_4.mp3"), Sound("stargate/dhd/sg1/press_5.mp3"), Sound("stargate/dhd/sg1/press_6.mp3"), Sound("stargate/dhd/sg1/press_7.mp3") }

ENT.Model = "models/agp/dhd_movie/dhd_movie_base.mdl"
ENT.ModelBroken = "models/agp/dhd_movie/dhd_movie_open.mdl"
-- skins of the keys: 0/1 Abydos dark/lit, 2/3 Giza dark/lit (dhd_base uses SkinNumber and SkinNumber + 1)
ENT.SkinNumber = 0

ENT.ChevronModel = { -- the same keys in the same order as dhd_base (each key keeps its address character), our models
	"models/agp/dhd_movie/buttons/b33.mdl",
	"models/agp/dhd_movie/buttons/b34.mdl",
	"models/agp/dhd_movie/buttons/b35.mdl",
	"models/agp/dhd_movie/buttons/b36.mdl",
	"models/agp/dhd_movie/buttons/b37.mdl",
	"models/agp/dhd_movie/buttons/b38.mdl",
	"models/agp/dhd_movie/buttons/b20.mdl",
	"models/agp/dhd_movie/buttons/b21.mdl",
	"models/agp/dhd_movie/buttons/b22.mdl",
	"models/agp/dhd_movie/buttons/b23.mdl",
	"models/agp/dhd_movie/buttons/b24.mdl",
	"models/agp/dhd_movie/buttons/b25.mdl",
	"models/agp/dhd_movie/buttons/b26.mdl",
	"models/agp/dhd_movie/buttons/b27.mdl",
	"models/agp/dhd_movie/buttons/b28.mdl",
	"models/agp/dhd_movie/buttons/b29.mdl",
	"models/agp/dhd_movie/buttons/b30.mdl",
	"models/agp/dhd_movie/buttons/b31.mdl",
	"models/agp/dhd_movie/buttons/b32.mdl",
	"models/agp/dhd_movie/buttons/b14.mdl",
	"models/agp/dhd_movie/buttons/b15.mdl",
	"models/agp/dhd_movie/buttons/b16.mdl",
	"models/agp/dhd_movie/buttons/b17.mdl",
	"models/agp/dhd_movie/buttons/b18.mdl",
	"models/agp/dhd_movie/buttons/b19.mdl",
	"models/agp/dhd_movie/buttons/b1.mdl",
	"models/agp/dhd_movie/buttons/b2.mdl",
	"models/agp/dhd_movie/buttons/b3.mdl",
	"models/agp/dhd_movie/buttons/b4.mdl",
	"models/agp/dhd_movie/buttons/b5.mdl",
	"models/agp/dhd_movie/buttons/b6.mdl",
	"models/agp/dhd_movie/buttons/b7.mdl",
	"models/agp/dhd_movie/buttons/b8.mdl",
	"models/agp/dhd_movie/buttons/b9.mdl",
	"models/agp/dhd_movie/buttons/b10.mdl",
	"models/agp/dhd_movie/buttons/b11.mdl",
	"models/agp/dhd_movie/buttons/b12.mdl",
	"models/agp/dhd_movie/buttons/b13.mdl",
	"models/agp/dhd_movie/buttons/dial.mdl",
}

function ENT:SpawnFunction(p, tr, cls)
	if (not tr.Hit) then return end
	local e = ents.Create(cls or self.ClassName or "dhd_movie")
	e:SetPos(tr.HitPos - Vector(0, 0, 7.8 + 7))
	e:Spawn()
	e:Activate()
	local ang = p:GetAimVector():Angle()
	ang.p = 15
	ang.r = 0
	ang.y = (ang.y + 180) % 360
	e:SetAngles(ang)
	e:CartersRampsDHD(tr)
	e:AGPFilmSet()
	return e
end

-- Abydos keys when the gate is Abydos (or no gate is near), else Giza; only switched while nothing is dialled
function ENT:AGPFilmSet()
	local g = self:FindGate()
	local abydos = not IsValid(g) or g:GetNWInt("AGP_PoO", g:GetNWInt("Point_of_Origin", 0)) == 2
	local want = abydos and 0 or 2
	if (want == self.SkinNumber) then return end
	if (self.busy or (self.DialledAddress and #self.DialledAddress > 0)) then return end
	if (IsValid(g) and (g.IsOpen or g.Dialling)) then return end
	self.SkinNumber = want
	self:ResetButtons()
	if (self.AGPBodySkins) then self:SetSkin(want == 0 and 0 or 1) end   -- a body with the address plate in both symbol sets
end

timer.Create("AGP_DHDMovieSet", 2, 0, function()
	for _, cls in ipairs({ "dhd_movie", "dhd_movie_altar" }) do
		for _, d in ipairs(ents.FindByClass(cls)) do
			if (IsValid(d) and d.AGPFilmSet and not d.Destroyed) then d:AGPFilmSet() end
		end
	end
end)

if (StarGate and StarGate.CAP_GmodDuplicator) then
	duplicator.RegisterEntityClass("dhd_movie", StarGate.CAP_GmodDuplicator, "Data")
end
