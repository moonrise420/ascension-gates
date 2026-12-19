-- Stargate (Wormhole X-Treme!), client - Ascension Gates' own code; the rest comes from CAP's Stargate Atlantis gate.
include("shared.lua")
ENT.ChevronColor = Color(255, 40, 30)   -- the red of the chevron lamps (the chevrons' dynamic light)
if (SGLanguage ~= nil and SGLanguage.GetMessage ~= nil) then
	ENT.Category = SGLanguage.GetMessage("stargate_category")
	ENT.PrintName = SGLanguage.GetMessage("stargate_wormholex")
end
