-- Stargate (Ori), client - Ascension Gates' own code; the rest comes from CAP's Tollan gate.
include("shared.lua")
ENT.ChevronColor = Color(150, 200, 255)   -- the light of the chevrons' stones
if (SGLanguage ~= nil and SGLanguage.GetMessage ~= nil) then
	ENT.Category = SGLanguage.GetMessage("stargate_category")
	ENT.PrintName = SGLanguage.GetMessage("stargate_ori")
end

-- the nine stones, in the order of the chevrons (7 = the big one at the top)
ENT.SpritePositions = {
	Vector(5, 74.11, 88.32), Vector(5, 113.55, 20.02), Vector(5, 99.85, -57.65),
	Vector(5, -99.85, -57.65), Vector(5, -113.55, 20.02), Vector(5, -74.11, 88.32),
	Vector(5.6, 0, 115.3), Vector(5, 39.43, -108.35), Vector(5, -39.43, -108.35),
}
ENT.LightPositions = ENT.SpritePositions
