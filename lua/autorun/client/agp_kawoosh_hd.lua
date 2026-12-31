-- Ascension Gates - HD kawoosh, opening and closing of the event horizon.
-- The same effects as before: only their pictures are swapped for 4x sharper versions made from the old ones
-- (materials/agp/effects/kawoosh_hd/). The smoke's normal map has crisper dots, so the drops of the burst look finer.
-- Used while the client setting cl_stargate_eh_hd ("HD event horizons") is 1.
-- AGPKawooshHD.Off = true gives the old materials at once (tests). A missing HD material falls back to the old one.

AGPKawooshHD = AGPKawooshHD or {}
local HD = AGPKawooshHD

local DIR = "agp/effects/kawoosh_hd/"
-- old material (lower case) -> its HD twin
local TWIN = {
	["particle/smoke01_l"] = "smoke01_l", -- the kawoosh's refracting smoke
	["particle/smoke01_l_u"] = "smoke01_l_u", -- ... of the Universe gates
	["particle/smoke01_g"] = "smoke01_g", -- ... with cl_kawoosh_material 0
	["zup/stargate/eh_closing"] = "eh_closing", -- the patches of the opening and the closing (18 frames)
	["zup/stargate/eventhorizon_establish"] = "eventhorizon_establish", -- the white layer
}
local mats = {}
for old,name in pairs(TWIN) do -- (loaded with the game, not in the middle of the first kawoosh)
	local m = Material(DIR..name)
	if (not m:IsError()) then mats[old] = m end
end

local cv
function HD.On()
	if (HD.Off) then return false end
	cv = cv or GetConVar("cl_stargate_eh_hd")
	return cv ~= nil and cv:GetBool()
end
-- the HD material for an old material's name, or nil (off, or no HD twin)
function HD.Mat(old)
	if (not HD.On()) then return end
	return mats[string.lower(old)]
end
-- the same for places that take a name (emitter:Add): the HD name, or the old one unchanged
function HD.Name(old)
	if (not HD.On()) then return old end
	local key = string.lower(old)
	if (not mats[key]) then return old end
	return DIR..TWIN[key]
end
