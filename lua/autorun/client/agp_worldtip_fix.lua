--[[
	Ascension Gates: the hover texts of the older devices.
	- Red errors when something with a hover text is removed while the player looks at it: sandbox keeps the text for 0.05 seconds and
	  takes its place from the thing itself; once that is gone there is no place left (cl_worldtips.lua: attempt to index field 'pos').
	  The text gets the place it had when it was made.
	- The server writes these texts in English; every player reads them in the language of their own game.
]]
local function L(key, text) return AGP and AGP.L and AGP.L(key, text) or text end

local function state(s)   -- "(On)", "(Off)", "(Active)", "(Online)", "(Offline)"
	local on = s:find("%(On%)") or s:find("%(Active%)") or s:find("%(Online%)")
	if (not on and not s:find("%(Off")) then return "" end
	return " (" .. (on and L("hud_sts_on", "On") or L("hud_sts_off", "Off")) .. ")"
end
local function number(s, before) return s:match(before .. "%s*:?%s*(%-?[%d%.]+)") end
local function line(key, text, value) return value and ("\n" .. string.format(L(key, text), value)) or "" end
local function sized(key, name)
	return function(s)
		local size = number(s, "Size")
		return L(key, name) .. state(s) .. (size and ("\n" .. L("agp_ui_size", "Size") .. ": " .. size) or "")
	end
end

local TIPS = {
	mobile_dhd = function() return L("stool_mdhd", "Mobile DHD") end,
	agp_dhd_laptop = function() return L("agp_dhd_laptop", "DHD (Laptop)") end,
	supergate_dhd = function() return L("stool_sdhd", "Supergate DHD") end,
	cloaking_generator = sized("stargate_cap_sbox_18", "Cloaking Generator"),
	jamming_device = sized("stool_jamming", "Jamming Device"),
	tollan_disabler = sized("stool_tolland", "Tollan Weapon Disabler"),
	shield_identifier = function(s) return L("shieldid_title", "Shield Identifier") .. state(s) end,
	wraith_harvester = function(s) return L("stargate_cap_sbox_25", "Wraith Harvester") .. state(s) .. line("agp_tip_stored", "Stored: %s", number(s, "Entities")) end,
	staff_weapon_glider = function(s) return L("stool_staff", "Staff Weapon") .. state(s) .. line("agp_tip_shots", "Shots: %s", number(s, "Shots")) end,
	naquadah_bottle = function(s)
		local name, percent = L("stool_naq_bottle", "Naquadah Bottle"), s:match("(%-?[%d%.]+)%%")
		if (s:find("Depleted", 1, true)) then return name .. "\n" .. L("hud_sts_depleted", "Depleted") end
		return name .. state(s) .. (percent and ("\n" .. percent .. "%") or "")
	end,
	drone_launcher = function(s)
		local left = s:match("(%S+) left")
		return L("entity_drone", "Drone Launcher") .. state(s) .. (s:find("Tracking", 1, true) and (" - " .. L("agp_tip_tracking", "Tracking")) or "")
			.. line("agp_tip_left", "%s left", left == "INF" and "∞" or left)
	end,
	call_forwarding_device = function(s)
		return L("agp_tip_module", "Module") .. state(s) .. "\n"
			.. (s:find("can't", 1, true) and L("agp_tip_humans_cant", "People cannot go through the gate") or L("agp_tip_humans_can", "People can go through the gate"))
			.. line("agp_tip_code", "Unlock code: %s", s:match("Unlock Code %((.-)%)"))
	end,
}

hook.Add("OnGamemodeLoaded", "AGP.WorldTipPos", function()
	local add = AddWorldTip
	if (not add) then return end   -- (not a sandbox gamemode)
	function AddWorldTip(a, text, b, pos, ent)
		if (IsValid(ent)) then
			pos = pos or ent:GetPos()
			local tip = TIPS[ent:GetClass()]
			if (tip and isstring(text)) then
				-- (on a server the game adds a last line with the owner's name)
				local own, owner = text:match("^(.*)(\n%([^\n]*%))$")
				local ok, new = pcall(tip, own or text)
				if (ok and new) then text = new .. (owner or "") end
			end
		end
		return add(a, text, b, pos, ent)
	end
end)
