--[[
	Ascension Gates: key page for the big ships (spawn menu > Ascension Gates > Keybinders > Big ships).
	The small craft have their own pages (stargate/client/ship_settings.lua); the big ships (Al'kesh, Aurora, Destiny,
	O'Neill, Prometheus, ...) had changeable key layouts but no page to change them. One page with a ship list, the rows
	come from the ship HUD's description of each ship (lua/autorun/client/agp_ship_hud_ships.lua), so names and keys stay
	the same as on the HUD.
]]
local function L(key, fallback)
	if (SGLanguage and SGLanguage.ValidMessage and SGLanguage.ValidMessage(key)) then
		local ok, m = pcall(SGLanguage.GetMessage, key)
		if (ok and m) then return m end
	end
	return fallback
end

-- pages that already exist for these layouts (ship_settings.lua)
local OWN_PAGE = { Daedalus = true, Dart = true, GateGlider = true, DeathGlider = true, F302 = true, PuddleJumper = true, MALP = true, Shuttle = true, Teltak = true }
-- one row per action where the HUD groups several keys in one line
local ONE = {
	FWD = { "key_move_forward", "Forward" }, BACK = { "key_move_back", "Back" }, LEFT = { "key_move_left", "Left" }, RIGHT = { "key_move_right", "Right" },
	UP = { "key_move_up", "Up" }, DOWN = { "key_move_down", "Down" },
	RL = { "key_roll_left", "Roll left" }, RR = { "key_roll_right", "Roll right" }, RROLL = { "key_roll_reset", "Level out" },
	["Z+"] = { "key_view_zoomin", "Zoom in" }, ["Z-"] = { "key_view_zoomout", "Zoom out" }, ["A+"] = { "key_view_up", "View up" }, ["A-"] = { "key_view_down", "View down" },
}
local MOVE = { FWD = true, BACK = true, LEFT = true, RIGHT = true, UP = true, DOWN = true, SPD = true, RL = true, RR = true, RROLL = true }
local VIEW = { VIEW = true, ["Z+"] = true, ["Z-"] = true, ["A+"] = true, ["A-"] = true }

local function ships()
	local out = {}
	local S = AGP and AGP.HUD and AGP.HUD.Ships or {}
	for class, spec in pairs(S) do
		if (istable(spec) and spec.layout and not OWN_PAGE[spec.layout] and istable(spec.title)) then
			out[#out + 1] = { class = class, layout = spec.layout, name = L(spec.title[1], spec.title[2]), spec = spec }
		end
	end
	table.sort(out, function(a, b) return a.name < b.name end)
	return out
end

-- the rows of one ship: { group, label, action } in the HUD's order
local function rows(spec)
	local keys = spec.keys
	if (isfunction(keys)) then
		local fake = setmetatable({}, { __index = function() return function() return false end end })   -- outside the ship: its flying keys
		local ok, k = pcall(keys, fake)
		keys = ok and k or {}
	end
	local out, seen = {}, {}
	for _, k in ipairs(keys or {}) do
		local acts = istable(k[1]) and k[1] or { k[1] }
		for _, a in ipairs(acts) do
			if (not seen[a]) then
				seen[a] = true
				local lab = (#acts > 1 and ONE[a]) and L(ONE[a][1], ONE[a][2]) or L(k[2], k[3])
				out[#out + 1] = { MOVE[a] and 1 or VIEW[a] and 3 or 2, lab, a }
			end
		end
	end
	return out
end

local function build(panel)
	panel:ClearControls()
	if (not (StarGate and StarGate.KeyBoard)) then return end
	panel:Help(L("agp_keys_big_help", "Pick a ship, then click a key to change it."))
	local list = ships()
	local cb = panel:ComboBox(L("agp_keys_big_ship", "Ship"))
	if (AGP and AGP.StyleCombo) then AGP.StyleCombo(cb) end
	for i, s in ipairs(list) do cb:AddChoice(s.name, i) end
	local holder = vgui.Create("DPanel", panel)
	holder:SetPaintBackground(false)
	holder.AGPNoFit = true   -- the rows lay themselves out (the fitting pass put the keys under their names)
	holder:SetTall(10)
	holder.PerformLayout = function(self)   -- (as tall as its rows: a long name takes two lines)
		local h = 0
		for _, c in ipairs(self:GetChildren()) do
			local _, t, _, b = c:GetDockMargin()
			h = h + c:GetTall() + t + b
		end
		if (h > 0 and self:GetTall() ~= h + 4) then self:SetTall(h + 4) panel:InvalidateLayout() end
	end
	panel:AddItem(holder)
	local function show(i)
		holder:Clear()
		local s = list[i]
		if (not s) then return end
		cookie.Set("agp_keys_big_ship", s.class)
		if (StarGate.CFG and StarGate.CFG.Get and StarGate.CFG:Get("cap_disabled_ent", s.class, false)) then
			local l = vgui.Create("DLabel", holder); l:Dock(TOP); l:SetText(L("agp_ui_this_ship_are_disabled_on_server", "This ship is disabled on the server!"))
			holder:SetTall(24)
			return
		end
		local titles = { L("key_move_title", "Movement"), L("key_act_title", "Actions"), L("key_view_title", "View") }
		local r = rows(s.spec)
		local h = 0
		for g = 1, 3 do
			local first = true
			for _, row in ipairs(r) do
				if (row[1] == g) then
					if (first) then
						first = false
						local t = vgui.Create("DLabel", holder)
						t:Dock(TOP); t:DockMargin(0, g == 1 and 0 or 8, 0, 2); t:SetText(titles[g]); t:SetFont("DermaDefaultBold")
						if (AGP and AGP.Colors) then t:SetTextColor(AGP.Colors.text) end
						h = h + 24 + (g == 1 and 0 or 8)
					end
					local key = vgui.Create("SKeyboardKey", holder)
					key:SetData(s.layout, row[2], row[3])
					key:Dock(TOP); key:DockMargin(0, 1, 0, 1)
					h = h + key:GetTall() + 2
				end
			end
		end
		holder:SetTall(h + 4)
		holder:InvalidateLayout(true)
		panel:InvalidateLayout(true)
	end
	cb.OnSelect = function(_, _, _, i) show(i) end
	local want, pick = cookie.GetString("agp_keys_big_ship", ""), 1
	for i, s in ipairs(list) do if (s.class == want) then pick = i end end
	if (list[pick]) then cb:ChooseOptionID(pick) end
end

hook.Add("PopulateToolMenu", "AGP_ShipKeysBig", function()
	if (not (StarGate and StarGate.CheckModule and (StarGate.CheckModule("base") or StarGate.CheckModule("ships")))) then return end
	spawnmenu.AddToolMenuOption("Stargate", "Keybinders", "agp_keys_big", " " .. L("agp_keys_big", "Big ships"), "", "", build)
end)
