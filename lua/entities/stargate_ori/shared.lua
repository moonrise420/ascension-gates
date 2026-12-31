--[[
	Stargate (Ori) - Ascension Gates' own code, models and design. The series never showed a gate of the Ori's own; this
	one is drawn in the style of their things: pale stone, dull silver ribs, blue-white light. It works like CAP's Tollan
	gate (aVoN, Madman07, Llapp, Rafael De Jongh, assassin21, AlexALX): no turning ring, nine chevrons that light up.
]]
ENT.Type = "anim"
ENT.Base = "stargate_tollan"
ENT.PrintName = "Stargate (Ori)"
ENT.Author = "Ascension Gates; on CAP's Tollan gate (aVoN, Madman07, Llapp, Rafael De Jongh, assassin21, AlexALX)"
ENT.Category = "Ascension Gates: Gates and Rings"

ENT.WireDebugName = "Stargate Ori"
list.Set("CAP.Entity", ENT.PrintName, ENT)

ENT.EventHorizonData = {
	OpeningDelay = 1.5,
	OpenTime = 2.2,
	NNFix = 1,
}
