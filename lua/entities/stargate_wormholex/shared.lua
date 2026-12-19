--[[
	Stargate (Wormhole X-Treme!) - Ascension Gates' own code and models: the set gate of the TV show inside the series
	("Wormhole X-Treme!", Stargate SG-1), built after the series' production drawings of the "Wormhole Portal Device"
	(MGM): teal blocks with gold number plates, nine red chevron lamps, a purple rim, and its ramp with the big X and
	the rope lights along its edges that chase toward the gate while it dials and stays open. It runs on CAP's Stargate Atlantis gate - its dialling, symbol lights and chevrons (aVoN, Madman07,
	Llapp, Rafael De Jongh, AlexALX) - with the Milky Way event horizon and a Milky Way address.
]]
ENT.Type = "anim"
ENT.Base = "stargate_atlantis"
ENT.PrintName = "Stargate (Wormhole X-Treme!)"
ENT.Author = "Ascension Gates; on CAP's Stargate Atlantis (aVoN, Madman07, Llapp, Rafael De Jongh, AlexALX)"
ENT.Category = "Ascension Gates: Gates and Rings"

ENT.WireDebugName = "Stargate Wormhole X-Treme"
list.Set("CAP.Entity", ENT.PrintName, ENT)

-- the timing of the Atlantis gate (its open sound), the Milky Way horizon
ENT.EventHorizonData = {
	OpeningDelay = 0.9,
	OpenTime = 2.2,
	NNFix = 0,
}
