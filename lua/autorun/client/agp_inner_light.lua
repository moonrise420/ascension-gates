--[[
	Ascension Gates: people in dark rooms. The engine lights a player or an NPC with the light of the map at that place: inside a
	building or a cave made of models that is the open sky, and he shone in the dark. In such a place his model, his hands and what
	he holds get the light of the room instead (lamps, fires and flashes still shine on him).
	A room's entity gives AGPInnerLight(pos): the room's light there (r, g, b; 1 = the light of the map), or nothing when pos is outside.
]]
AGP = AGP or {}
local CLASSES = { "agp_ra_pyramid", "agp_thor_labyrinth" }
local places, nextLook = {}, 0
local function lightAt(pos)
	local now = RealTime()
	if (now > nextLook) then
		nextLook, places = now + 1, {}
		for _, c in ipairs(CLASSES) do for _, e in ipairs(ents.FindByClass(c)) do if (e.AGPInnerLight) then places[#places + 1] = e end end end
	end
	for _, e in ipairs(places) do
		if (IsValid(e)) then
			local r, g, b = e:AGPInnerLight(pos)
			if (r) then return r, g, b end
		end
	end
end
AGP.InnerLightAt = lightAt

-- On a map with HDR light the engine opens its eye in a dark room. A map without it has no such eye, and the rooms were six times too
-- dark there: their own materials and the people in them get that light here instead (both values measured against an HDR map).
local ROOM_EYE = 4.1
AGP.InnerEyePeople = 6
local ROOMS = {
	["models/agp/wishes/lab_"] = { "cave_east_bone", "cave_east_rock", "cave_east_wood", "cave_west2_rock", "cave_west_bone", "cave_west_rock",
		"cave_west_straw", "cave_west_wood", "exit2_rock", "exit_carved", "exit_rock", "exit_stone", "hall2_rock", "hall3_rock", "hall4_rock",
		"hall_carved", "hall_stone", "mine_bone", "mine_rock", "mine_wood" },
	["models/agp/goauld_ships/ra_pyramid/pyr_"] = { "inside", "inside_lo", "inside_plain", "secret", "secret_plain" },
}
local roomEye, wider = 1, 1
local function openEye()
	local hdr = render.GetHDREnabled()
	local k = hdr and 1 or ROOM_EYE
	wider = hdr and 1 or AGP.InnerEyePeople
	if (k == roomEye) then return end
	roomEye = k
	for path, names in pairs(ROOMS) do
		for _, n in ipairs(names) do
			local m = Material(path .. n)
			if (not m:IsError()) then m:SetVector("$color2", Vector(0.8, 0.8, 0.8) * k) end   -- (0.8: as in the files)
		end
	end
end
timer.Create("AGP.InnerEye", 1, 0, function()
	for _, c in ipairs(CLASSES) do if (#ents.FindByClass(c) > 0) then return openEye() end end
end)

-- (the engine cuts each colour off at 1: together they go no further than that, or the tint of the room is lost)
local function shine(r, g, b)
	local k = math.min(wider, 1 / math.max(r, g, b, 0.001))
	render.SetColorModulation(r * k, g * k, b * k)
end

local on = false
local function start(pos)
	local r, g, b = lightAt(pos)
	if (not r) then return end
	on = true
	shine(r, g, b)
end
local function stop() if (on) then on = false render.SetColorModulation(1, 1, 1) end end

hook.Add("PrePlayerDraw", "AGP.InnerLight", function(p) start(p:WorldSpaceCenter()) end)
hook.Add("PostPlayerDraw", "AGP.InnerLight", stop)
hook.Add("PreDrawPlayerHands", "AGP.InnerLight", function() start(EyePos()) end)
hook.Add("PostDrawPlayerHands", "AGP.InnerLight", stop)
hook.Add("PreDrawViewModel", "AGP.InnerLight", function() start(EyePos()) end)
hook.Add("PostDrawViewModel", "AGP.InnerLight", stop)
hook.Add("PreDrawHUD", "AGP.InnerLight", stop)   -- (another addon may leave out a hand it announced)
hook.Add("RenderScene", "AGP.InnerLight", stop)

-- NPCs have no such hook: one that stands in a dark room is drawn through this
local function drawNPC(self, flags)
	local r, g, b = lightAt(self:WorldSpaceCenter())
	if (r) then shine(r, g, b) end
	self:DrawModel(flags)
	if (r) then render.SetColorModulation(1, 1, 1) end
end
timer.Create("AGP.InnerLight", 0.5, 0, function()
	if (#places == 0 and RealTime() < nextLook) then return end
	for _, n in ipairs(ents.FindByClass("npc_*")) do
		if (n:IsNPC()) then
			local dark = lightAt(n:WorldSpaceCenter()) ~= nil
			if (dark and n.RenderOverride == nil) then n.RenderOverride = drawNPC
			elseif (not dark and n.RenderOverride == drawNPC) then n.RenderOverride = nil end
		end
	end
end)
