--[[
	Stargate Lib for GarrysMod10
	Copyright (C) 2007-2009  aVoN

	This program is free software: you can redistribute it and/or modify
	it under the terms of the GNU General Public License as published by
	the Free Software Foundation, either version 3 of the License, or
	(at your option) any later version.

	This program is distributed in the hope that it will be useful,
	but WITHOUT ANY WARRANTY; without even the implied warranty of
	MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
	GNU General Public License for more details.

	You should have received a copy of the GNU General Public License
	along with this program.  If not, see <http://www.gnu.org/licenses/>.
]]
-- AGP: "Server settings" only for admins. The page can be built at game start before the player exists
-- (LocalPlayer():IsAdmin() then was an error that stopped the page): the button follows the admin state while shown.
function AGP_AdminOnly(b)
    if (not IsValid(b)) then return b end
    local function admin() local lp = LocalPlayer(); return IsValid(lp) and lp.IsAdmin and lp:IsAdmin() or game.SinglePlayer() end
    b:SetVisible(admin())
    b.AGPAdminNext = 0
    local think = b.Think
    b.Think = function(s)
        if (think) then think(s) end
        if (CurTime() < s.AGPAdminNext) then return end
        s.AGPAdminNext = CurTime() + 1
        local v = admin()
        if (s:IsVisible() ~= v) then s:SetVisible(v); if (IsValid(s:GetParent())) then s:GetParent():InvalidateLayout() end end
    end
    return b
end
--[[
	Carter's Addon Pack Tab for GarrysMod10
	Copyright (C) 2010  Llapp
]]
--################# Loads the menues #################
--################ Check for visuals (used in effects) @aVoN
function StarGate.VisualsShips(str)
    if (LocalPlayer() and LocalPlayer().GetInfo and util.tobool(LocalPlayer():GetInfo("cl_stargate_visualsship")) and util.tobool(LocalPlayer():GetInfo(str))) then return true end

    return false
end

function StarGate.VisualsWeapons(str)
    if (LocalPlayer() and LocalPlayer().GetInfo and util.tobool(LocalPlayer():GetInfo("cl_stargate_visualsweapon")) and util.tobool(LocalPlayer():GetInfo(str))) then return true end

    return false
end

function StarGate.VisualsMisc(str, ignore)
    if (LocalPlayer() and LocalPlayer().GetInfo and (util.tobool(LocalPlayer():GetInfo("cl_stargate_visualsmisc")) or ignore) and util.tobool(LocalPlayer():GetInfo(str))) then return true end

    return false
end

--################ Reset values to 0, if this user just updated to this version @aVoN
-- The reason is, some dynamic lights crash players. So I want to have them disabled by default.
-- But sadly they already have the necessary CVAR set to 1. So I reset it to 0 once.
-- Now if they reset it to 1 it will keep of course at 1.
local ResetDynamicLights = CreateClientConVar("cl_reset_dynamic_lights", 0, true, false)

function StarGate.Hook.ResetDynamicLights(_, key)
    if (key ~= "+menu") then return end

    if (not ResetDynamicLights:GetBool()) then
        local dynlights = {"cl_stargate_dynlights", "cl_shield_dynlights", "cl_harvester_dynlights", "cl_supergate_dynlights", "cl_applecore_light", "cl_jumper_dynlights", "cl_chair_dynlights", "cl_zat_dynlights", "cl_staff_dynlights", "cl_staff_dynlights_flight", "cl_gate_nuke_dynlights", "cl_overloader_dynlights", "cl_asuran_dynlights", "cl_oribeam_dynlights"}

        for _, v in pairs(dynlights) do
            RunConsoleCommand(v, "0")
        end

        RunConsoleCommand("cl_reset_dynamic_lights", 1)
    end

    hook.Remove("PlayerBindPress", "StarGate.Hook.ResetDynamicLights")
end

hook.Add("PlayerBindPress", "StarGate.Hook.ResetDynamicLights", StarGate.Hook.ResetDynamicLights)

-- AGP: the horizon's refraction ("Draw ripple on the Eventhorizon") became on by default. A config saved before
-- keeps CAP's old 0, so it is switched on once; a player who turns it off afterwards keeps it off.
local RippleDefaultOn = CreateClientConVar("agp_ripple_default_on", 0, true, false)
hook.Add("InitPostEntity", "AGP.RippleDefaultOn", function()
    if (RippleDefaultOn:GetBool()) then return end
    RunConsoleCommand("cl_stargate_ripple", "1")
    RunConsoleCommand("agp_ripple_default_on", "1")
end)

spawnmenu.AddContentType("cap_npc", function(container, obj)
    if (not obj.material) then return end
    if (not obj.nicename) then return end
    if (not obj.spawnname) then return end
    local gmod_npcweapon = GetConVar("gmod_npcweapon") or CreateConVar("gmod_npcweapon", "", {FCVAR_ARCHIVE})

    if (not obj.weapon) then
        obj.weapon = gmod_npcweapon:GetString()
    end

    local icon = vgui.Create("ContentIcon", container)
    icon:SetContentType("npc")
    icon:SetSpawnName(obj.spawnname)
    icon:SetName(obj.nicename)
    icon:SetMaterial(obj.material)

    icon.SetAdminOnly = function(self, admin)
        if (admin) then
            self.imgAdmin = vgui.Create("DImage", self)
            self.imgAdmin:SetImage("icon16/shield.png")
            self.imgAdmin:SetSize(16, 16)
            self.imgAdmin:SetPos(self:GetWide() - 22, 5)
            self.imgAdmin:SetTooltip((AGP and AGP.L and AGP.L("agp_ui_admin_only", "Admin only") or "Admin only"))
        end
    end

    icon:SetAdminOnly(obj.admin)
    icon:SetNPCWeapon(obj.weapon)
    icon:SetColor(Color(244, 164, 96, 255))
    local Tooltip = Format("%s", obj.nicename)

    if (obj.author) then
        Tooltip = Format("%s\n" .. SGLanguage.GetMessage("cap_menu_author") .. ": %s", Tooltip, obj.author)
    end

    icon:SetTooltip(Tooltip)

    icon.DoClick = function()
        local weapon = obj.weapon

        if (gmod_npcweapon:GetString() ~= "") then
            weapon = gmod_npcweapon:GetString()
        end

        RunConsoleCommand("cap_spawnnpc", obj.spawnname, weapon)
        surface.PlaySound("ui/buttonclickrelease.wav")
    end

    icon.OpenMenu = function(icon)
        local menu = DermaMenu()
        local weapon = obj.weapon

        if (gmod_npcweapon:GetString() ~= "") then
            weapon = gmod_npcweapon:GetString()
        end

        menu:AddOption((AGP and AGP.L and AGP.L("agp_ui_copy", "Copy to clipboard") or "Copy to clipboard"), function()
            SetClipboardText(obj.spawnname)
        end)

        menu:AddOption((AGP and AGP.L and AGP.L("agp_ui_spawn_toolgun", "Spawn with the tool gun") or "Spawn with the tool gun"), function()
            RunConsoleCommand("gmod_tool", "cap_creator")
            RunConsoleCommand("cap_creator_type", "2")
            RunConsoleCommand("cap_creator_name", obj.spawnname)
            RunConsoleCommand("cap_creator_arg", weapon)
        end)

        menu:Open()
    end

    if (IsValid(container)) then
        container:Add(icon)
    end

    return icon
end)

spawnmenu.AddContentType("cap_entity", function(container, obj)
    if (not obj.material) then return end
    if (not obj.nicename) then return end
    if (not obj.spawnname) then return end
    local icon = vgui.Create("ContentIcon", container)
    icon:SetContentType("entity")
    icon:SetSpawnName(obj.spawnname)
    icon:SetName(obj.nicename)
    icon:SetMaterial(obj.material)

    icon.SetAdminOnly = function(self, admin)
        if (admin) then
            self.imgAdmin = vgui.Create("DImage", self)
            self.imgAdmin:SetImage("icon16/shield.png")
            self.imgAdmin:SetSize(16, 16)
            self.imgAdmin:SetPos(self:GetWide() - 22, 5)
            self.imgAdmin:SetTooltip((AGP and AGP.L and AGP.L("agp_ui_admin_only", "Admin only") or "Admin only"))
        end
    end

    icon:SetAdminOnly(obj.admin)
    local Tooltip = Format("%s", obj.nicename)

    if (obj.author) then
        Tooltip = Format("%s\n" .. SGLanguage.GetMessage("cap_menu_author") .. ": %s", Tooltip, obj.author)
    end

    if (obj.info and obj.info ~= "") then
        Tooltip = Format("%s\n\n%s", Tooltip, obj.info)
    end

    icon:SetTooltip(Tooltip)
    icon:SetColor(Color(205, 92, 92, 255))

    icon.DoClick = function()
        RunConsoleCommand("cap_spawnsent", obj.spawnname)
        surface.PlaySound("ui/buttonclickrelease.wav")
    end

    icon.OpenMenu = function(icon)
        local menu = DermaMenu()

        menu:AddOption((AGP and AGP.L and AGP.L("agp_ui_copy", "Copy to clipboard") or "Copy to clipboard"), function()
            SetClipboardText(obj.spawnname)
        end)

        menu:AddOption((AGP and AGP.L and AGP.L("agp_ui_spawn_toolgun", "Spawn with the tool gun") or "Spawn with the tool gun"), function()
            RunConsoleCommand("gmod_tool", "cap_creator")
            RunConsoleCommand("cap_creator_type", "0")
            RunConsoleCommand("cap_creator_name", obj.spawnname)
        end)

        menu:Open()
    end

    if (IsValid(container)) then
        container:Add(icon)
    end

    return icon
end)

spawnmenu.AddContentType("cap_weapon", function(container, obj)
    if (not obj.material) then return end
    if (not obj.nicename) then return end
    if (not obj.spawnname) then return end
    local icon = vgui.Create("ContentIcon", container)
    icon:SetContentType("weapon")
    icon:SetSpawnName(obj.spawnname)
    icon:SetName(obj.nicename)
    icon:SetMaterial(obj.material)

    icon.SetAdminOnly = function(self, admin)
        if (admin) then
            self.imgAdmin = vgui.Create("DImage", self)
            self.imgAdmin:SetImage("icon16/shield.png")
            self.imgAdmin:SetSize(16, 16)
            self.imgAdmin:SetPos(self:GetWide() - 22, 5)
            self.imgAdmin:SetTooltip((AGP and AGP.L and AGP.L("agp_ui_admin_only", "Admin only") or "Admin only"))
        end
    end

    icon:SetAdminOnly(obj.admin)
    local Tooltip = Format("%s", obj.nicename)

    if (obj.author) then
        Tooltip = Format("%s\n" .. SGLanguage.GetMessage("cap_menu_author") .. ": %s", Tooltip, obj.author)
    end

    if (obj.info and obj.info ~= "") then
        Tooltip = Format("%s\n\n%s", Tooltip, obj.info)
    end

    icon:SetTooltip(Tooltip)
    icon:SetColor(Color(135, 206, 250, 255))

    icon.DoClick = function()
        RunConsoleCommand("cap_giveswep", obj.spawnname)
        surface.PlaySound("ui/buttonclickrelease.wav")
    end

    icon.DoMiddleClick = function()
        RunConsoleCommand("cap_spawnswep", obj.spawnname)
        surface.PlaySound("ui/buttonclickrelease.wav")
    end

    icon.OpenMenu = function(icon)
        local menu = DermaMenu()

        menu:AddOption((AGP and AGP.L and AGP.L("agp_ui_copy", "Copy to clipboard") or "Copy to clipboard"), function()
            SetClipboardText(obj.spawnname)
        end)

        menu:AddOption((AGP and AGP.L and AGP.L("agp_ui_spawn_toolgun", "Spawn with the tool gun") or "Spawn with the tool gun"), function()
            RunConsoleCommand("gmod_tool", "cap_creator")
            RunConsoleCommand("cap_creator_type", "3")
            RunConsoleCommand("cap_creator_name", obj.spawnname)
        end)

        menu:Open()
    end

    if (IsValid(container)) then
        container:Add(icon)
    end

    return icon
end)

-- AGP: one clean set of categories for the entities of our tab. The entities set all kinds of names themselves
-- ("Ships", "Ascension Gates: Ships", "Misc devices", "Misc Devices", "Others" ...): each name goes to one group here,
-- a few classes get their own group by name.
local function msg(key, fallback)
    if (SGLanguage and SGLanguage.ValidMessage and SGLanguage.ValidMessage(key)) then return SGLanguage.GetMessage(key) end
    return fallback
end
local AGP_CLASS_GROUP = {
    control_chair = "weapons",            -- the Ancient drone chair is a weapon, not a ship
    agp_goauld_power_hub = "power", agp_goauld_power_crystal = "power", agp_orban_reactor = "power",
    -- two ship categories - "capital" = walk-in motherships with a TARDIS interior (bigger inside), everything else
    -- that flies (big or small, really hollow or not) is "ships"
    agp_hatak = "capital",
    agp_destiny_walkin = "capital",   --
    sg_vehicle_prometheus = "ships",
    -- "Misc devices" was one long list - split up; our energy devices go to SpaceGrid
    black_hole_power = "power", powercell_small = "power", zpm_analyser = "power", zpm_analyser_mk2 = "power",
    ancient_obelisk = "tech", sodan_obelisk = "tech", apple_core = "tech", arthur_mantle = "tech", lantean_holo = "tech",
    telchak = "tech", sarcophagus = "tech", comstones_stone = "tech", comstones_tablet = "tech", anti_prior = "tech",
    molecular_construction_device = "tech", industrial_molecular_construction_device = "tech", shield_core = "tech",
    destiny_console = "tech", destiny_timer = "tech",
    destiny_node = "power",   -- the Destiny Power Node is a network part of PowerGrid
    agp_furling_door = "transport", agp_thors_hammer = "transport", agp_thors_hammer_arch = "transport",
    atlantis_transporter = "transport", transporter = "transport", malp = "transport", agp_film_malp = "transport", agp_film_malp_six = "transport", kino_dispenser = "transport",
    agp_ra_pyramid = "buildings", agp_ra_pyramid_abydos = "buildings", ship_hangar = "buildings",   --
    call_forwarding_device = "gates", iris_computer = "gates",
    stargate_wormholex_ramp = "ramps",   -- the ramps are a group of their own
    agp_anti_phase = "tech",   -- (it stood alone under Misc devices)
    agp_pin_orb = "tech",
    agp_crystal_skull = "tech",
    agp_brazier = "base", agp_force_field = "base", agp_goauld_door = "base", goauld_armory = "base", tauri_armory = "base",
}
local AGP_NAME_GROUP = {
    ["ascension gates: gates and rings"] = "gates", ["stargates and rings"] = "gates",
    ["ascension gates: weapons"] = "weapons", ["weapons"] = "weapons",
    ["ascension gates: ships"] = "ships", ["ships"] = "ships",
    ["capital ships"] = "ships",   -- old CAP/EAP big ships are no walk-in motherships
    ["agp power"] = "power", ["grid power"] = "power", ["powergrid"] = "power",   -- PowerGrid's parts (own addon)
    ["replicators"] = "replicators",   -- our own Replicators (block, bug, queen)
}
local AGP_GROUP_NAME = {
    gates = function() return msg("agp_head_gates", "Stargates") end,
    dhds = function() return msg("agp_head_dhds", "DHDs") end,
    ramps = function() return msg("agp_head_ramps", "Ramps") end,
    rings = function() return msg("agp_head_ringramps", "Rings & Ramps") end,
    weapons = function() return msg("entity_weapon_cat", "Weapons") end,
    ships = function() return msg("agp_cat_fleet", "Fleet: Ships and Fighters") end,
    capital = function() return msg("agp_cat_walkin", "Bigger Motherships") end,
    power = function() return msg("agp_cat_spacegrid", "PowerGrid") end,
    replicators = function() return msg("agp_cat_replicators", "Replicators") end,
    tech = function() return msg("agp_cat_tech", "Ancient and Alien Tech") end,
    transport = function() return msg("agp_cat_transport", "Transport and Exploration") end,
    base = function() return msg("agp_cat_base", "Base and Ship Fittings") end,
    buildings = function() return msg("agp_cat_buildings", "Buildings") end,
    misc = function() return msg("entity_main_cat", "Misc devices") end,
}
-- already translated names: an entity's Category is translated once, when it loads. After a language switch in the
-- running game the names of the language it loaded in must still be known, or its group falls back to misc (the gates
-- were under Misc devices after switching German -> English). So every language's names seen stay remembered.
local AGP_SEEN_NAMES = {}
local function RememberNames()
    for key, grp in pairs({ stargate_category = "gates", entity_weapon_cat = "weapons", entity_ships_cat = "ships", cat_small_ship = "ships", cat_capital_ship = "ships" }) do
        local n = tostring(msg(key, "")):lower()
        if (n ~= "" and n ~= key) then AGP_SEEN_NAMES[n] = grp end
    end
end
RememberNames()
-- the two groups of hand weapons: their names are translated when a weapon loads, too
local AGP_SEEN_GUNS = { ["player weapons"] = "guns", ["misc"] = "misc", ["misc weapons"] = "misc" }
local function GunGroup(cat)
    local names = { guns = msg("weapon_cat", "Player Weapons"), misc = msg("weapon_misc_cat", "Misc") }
    for g, n in pairs(names) do AGP_SEEN_GUNS[tostring(n):lower()] = g end
    return names[AGP_SEEN_GUNS[tostring(cat or ""):lower()] or ""] or cat or names.misc
end
GunGroup()
-- the DHDs are a group of their own, too, and the rings with the ramps for rings
local function OwnGroup(cls)
    if (cls:find("^dhd_") or cls == "agp_dhd_laptop") then return "dhds" end
    if (cls:find("^ring_")) then return "rings" end
end
function StarGate.TabCategory(ent)
    local g = AGP_CLASS_GROUP[ent.ClassName or ""] or OwnGroup(tostring(ent.ClassName or ""))
    if (not g) then
        local c = tostring(ent.Category or ""):lower()
        g = AGP_NAME_GROUP[c]
        if (not g) then
            RememberNames()
            g = AGP_SEEN_NAMES[c]
        end
    end
    return AGP_GROUP_NAME[g or "misc"]()
end

-- the hints of the devices (the box that comes up over an icon), in the player's language: the text in the code -> its key
local AGP_HINT = {
    ["Use this with wiremod."] = "wire",
    ["Press USE."] = "use",
    ["Touch gate or Iris, press USE to change settings"] = "iris",
    ["Mobile Analysis Laboratory Probe"] = "malp",
    ["Place where desired, USE to set its address."] = "rings",
    ["Touch once to a Ring Transporter Base to pair, USE to begin."] = "ringpanel",
    ["Press USE to enter and to leave."] = "sarc",
    ["Kill the blue Aliens!"] = "blue",
    ["Kill the Goa'uld!"] = "goauld",
    ["Kill the Tau'ri!"] = "tauri",
    ["Kill the Wraith!"] = "wraith",
    ["Press E to use and set a frequency with the Wire Advanced"] = "shieldid",
    ["Only for Ancients."] = "ancients",
    ["May include Carter's toaster."] = "toaster",
}

-- (a weapon's own hint was translated when the game loaded: looked up again, the language may have been changed since)
local function HintOf(ent, enttype)
    local text = ent.Instructions
    if (not text or text == "") then return text end
    if (enttype == "cap_weapon") then return AGP.WeaponHint(ent.ClassName, text) end
    return AGP_HINT[text] and AGP.L("agp_ih_" .. AGP_HINT[text], text) or text
end

-- the PowerGrid list sorted by role, inside a role by size, not by name. 1xx sources (small
-- to large, the endless ones last), 2xx storage, 3xx network, 4xx life support, 5xx tools. Classes not listed
-- here come after these, by name.
local AGP_POWER_ORDER = {}
for i, cls in ipairs({
    "agp_solar_small", "agp_solar_large", "agp_wind_turbine", "agp_hydro_generator", "agp_steam_turbine", "agp_fusion_reactor",
    "agp_heavy_water_extractor", "ion_generator", "agp_orban_reactor", "agp_goauld_power_hub",
    "black_hole_power", "asgard_ion_generator", "agp_reactor_core",
}) do AGP_POWER_ORDER[cls] = 100 + i end
for i, cls in ipairs({
    "powercell_small", "agp_cell_xs", "agp_cell_small", "agp_cell_medium", "agp_cell_large", "agp_cell_xl",
    "agp_goauld_power_crystal",
    "agp_tank_xs", "agp_tank_small", "agp_tank_medium", "agp_tank_large", "agp_tank_xl",
    "agp_blackhole_cache",
}) do AGP_POWER_ORDER[cls] = 200 + i end
for i, cls in ipairs({
    "agp_power_node_xs", "agp_power_node_small", "agp_power_node_medium", "agp_power_node_large", "destiny_node",
    "agp_power_pump", "agp_display_small", "agp_display_large",
}) do AGP_POWER_ORDER[cls] = 300 + i end
for i, cls in ipairs({
    "agp_ls_core", "agp_air_compressor", "agp_water_pump", "agp_suit_dispenser", "agp_water_splitter", "agp_fuel_cell", "agp_ram_scoop",
    "agp_ls_heater_small", "agp_ls_heater", "agp_ls_heater_large", "agp_ls_heater_xl",
    "agp_ls_cooler_small", "agp_ls_cooler", "agp_ls_cooler_large", "agp_ls_cooler_xl",
    "agp_env_probe", "agp_hydroponics_small", "agp_hydroponics_large", "agp_gravity_regulator", "agp_terraformer",
}) do AGP_POWER_ORDER[cls] = 400 + i end
for i, cls in ipairs({ "zpm_analyser", "zpm_analyser_mk2" }) do AGP_POWER_ORDER[cls] = 500 + i end

-- the entities of one group in menu order: PowerGrid by AGP_POWER_ORDER, every other group by name (as before)
local function GroupOrder(CategoryName, v)
    local out = {}
    for _, ent in pairs(v) do out[#out + 1] = ent end
    local power = (CategoryName == AGP_GROUP_NAME.power())
    local function name(ent) return tostring(ent.PrintName or ent.__ClassName or "") end
    table.sort(out, function(a, b)
        if (power) then
            local ra, rb = AGP_POWER_ORDER[a.ClassName or ""] or 9000, AGP_POWER_ORDER[b.ClassName or ""] or 9000
            if (ra ~= rb) then return ra < rb end
        end
        return name(a) < name(b)
    end)
    return out
end

--
--
--
--
local GROUP_ORDER = { "ramps", "gates", "dhds", "rings", "transport", "ships", "capital", "weapons", "tech", "buildings", "base", "misc" }

-- every group's own picture (materials/agp/menu/<name>.png, 16 px), with a stock icon should the file be missing
local GROUP_ICON = {
    gates = "bricks", dhds = "bricks", ramps = "bricks", rings = "bricks", transport = "bricks", ships = "bricks", capital = "bricks", weapons = "bricks", tech = "bricks",
    buildings = "house", base = "bricks", misc = "bricks", power = "lightning", handguns = "gun", handmisc = "gun", npcs = "monkey",
    props = "folder", info = "information",
}
local function MenuIcon(name)
    local own = "agp/menu/" .. tostring(name) .. ".png"
    if (name and file.Exists("materials/" .. own, "GAME")) then return own end
    return "icon16/" .. (GROUP_ICON[name or ""] or "bricks") .. ".png"
end
local function GroupIcon(CategoryName, enttype)
    if (enttype == "cap_npc") then return MenuIcon("npcs") end
    if (enttype == "cap_weapon") then return MenuIcon(CategoryName == msg("weapon_misc_cat", "Misc") and "handmisc" or "handguns") end
    if (CategoryName == AGP_GROUP_NAME.replicators()) then return "agp/icon16_replicator.png" end
    for id, name in pairs(AGP_GROUP_NAME) do
        if (GROUP_ICON[id] and CategoryName == name()) then return MenuIcon(id) end
    end
    return MenuIcon()
end

-- the long groups in sections, each under a headline (GMod's own "header" content type).
-- The gates and the DHDs under the same few headlines: from the series, the films, the drawings and other worlds of our own; a list's order is the order in the menu.
local ORIGIN = {
    { "series", "stargate_sg1", "agp_antarctic_gate", "agp_earth_gate", "stargate_orlin", "agp_orlin_gate_full", "stargate_tollan", "stargate_ori", "stargate_ori_gate",
        "stargate_supergate", "stargate_wormholex", "stargate_wormholex_gate", "stargate_atlantis", "agp_pegasus_gate_mw", "agp_pegasus_gate_u", "stargate_universe",
        "dhd_sg1", "agp_dhd_laptop", "dhd_tollan", "dhd_atlantis", "dhd_city", "dhd_city_mw", "dhd_universe" },
    { "movie", "stargate_movie", "agp_film_gate_giza", "agp_film_gate_abydos", "dhd_movie", "dhd_movie_altar" },
    { "concept", "agp_film_gate_concept", "agp_orlin_gate_concept", "agp_tollan_gate_concept", "agp_destiny_gate_concept", "stargate_infinity", "stargate_virgo", "stargate_alteran",
        "dhd_concept", "dhd_city_concept", "dhd_infinity", "dhd_virgo" },
}
local ORIGIN_OF, ORIGIN_RANK = {}, {}
for _, l in ipairs(ORIGIN) do for i = 2, #l do ORIGIN_OF[l[i]], ORIGIN_RANK[l[i]] = l[1], i end end
local function GateSection(cls) return ORIGIN_OF[cls] or (cls:find("^stargate_") and "series") or "devices" end
local function DHDSection(cls) return ORIGIN_OF[cls] or "series" end
local SERIES, MOVIE, CONCEPT = { "series", "agp_head_series", "Series" }, { "movie", "agp_head_movie", "Movie" }, { "concept", "agp_head_concept", "Concept" }
local SMALL_SHIPS = { puddle_jumper = true, sg_vehicle_dart = true, sg_vehicle_f302 = true, sg_vehicle_gate_glider = true, sg_vehicle_glider = true, agp_film_glider = true,
    sg_vehicle_shuttle = true, sg_vehicle_teltac = true, sg_vehicle_alkesh = true }
local WEAPON_SECTION = {
    asgard_beam = "ship", hatak_staff_cannon = "ship", ori_beam_cannon = "ship", vanir_plasma_cannon = "ship", wraith_plasma_cannon = "ship",
    sg_turret_destmain = "ship", sg_turret_destmed = "ship", sg_turret_destsmall = "ship", sg_turret_shiprail = "ship",
    ag_3 = "super", ori_satellite = "super", stargate_asuran = "super", asuran_gate_weapon = "super", attero_device = "super", dakara_building = "super",
    directional_nuke = "bomb", gate_overloader = "bomb", horizon = "bomb",
}
local GROUP_SECTIONS = {
    gates = { GateSection, SERIES, MOVIE, CONCEPT, { "devices", "agp_head_devices", "Gate devices" } },
    dhds = { DHDSection, SERIES, MOVIE, CONCEPT },
    ramps = { function() return "earth" end, { "earth", "agp_head_ramps_earth", "Earth and the SGC" }, { "atlantis", "", "Stargate Atlantis" },
        { "universe", "", "Stargate Universe" }, { "worlds", "agp_head_ramps_worlds", "Other worlds" } },
    rings = { function() return "rings" end, { "rings", "agp_head_rings", "Rings" }, { "ringramps", "stool_ring_ramps", "Ring Ramps" } },
    ships = { function(cls) return SMALL_SHIPS[cls] and "small" or "big" end, { "small", "agp_head_ships_small", "Fighters and small ships" },
        { "big", "agp_head_ships_big", "Big ships" } },
    weapons = { function(cls) return WEAPON_SECTION[cls] or "stand" end, { "stand", "agp_head_w_stand", "Stationary weapons" },
        { "ship", "agp_head_w_ship", "Ship guns" }, { "super", "agp_head_w_super", "Satellites and superweapons" }, { "bomb", "agp_head_w_bomb", "Bombs and missiles" } },
    power = { function(cls) return ({ "source", "store", "net", "life" })[math.floor((AGP_POWER_ORDER[cls] or 0) / 100)] or "tool" end,
        { "source", "agp_head_p_source", "Power sources" }, { "store", "agp_head_p_store", "Storage" }, { "net", "agp_head_p_net", "Network" },
        { "life", "agp_head_p_life", "Life support" }, { "tool", "agp_head_p_tool", "Tools and more" } },
}

-- "models/boba_fett/ramps/sgu_ramp/sgu_ramp_small.mdl" -> "SGU Ramp Small"
local RAMP_NAMES = { alpha3_ramp = { "agp_ramp_alpha3", "Alpha Site Ramp" }, roller_cradle = { "agp_ramp_cradle", "Universe Gate Cradle" },
    gate_clamps = { "agp_ramp_clamps", "Goa'uld Gate Clamps" }, thin_clamps = { "agp_ramp_clamps_thin", "Gate Clamps, Thin" }, ["agp/wishes/future_ramp"] = { "agp_ramp_future", "SGC Ramp, Future" },
    sgc_ramp_free = { "agp_ramp_noclamps", "SGC Ramp, No Clamps" }, moebius_ramp_walk = { "agp_ramp_moebius_walk", "Moebius Ramp, Walkway" },
    agp_orlin_ramp_full = { "agp_ramp_orlin_full", "Orlin Ramp, Large" }, agp_sun_dais = { "agp_ramp_abydos", "Abydos Ramp" }, agp_ori_gate_base = { "agp_ramp_ori_base", "Ori Gate Base" }, creek_ramp = { "agp_ramp_creek", "Creek Mountain Ramp" },
    sgu_ramp_old = { "agp_ramp_sgu_old", "SGU Ramp, Old" }, sgu_ramp_small = { "agp_ramp_sgu_small", "SGU Ramp, Small" },
    hover_ramp = { "agp_ramp_hover", "Hover Ramp" }, brick_01 = { "agp_ramp_brick", "Brick Ramp" },
    ring_platform = { "agp_ramp_ring_platform", "Ring Platform" }, spawn_ring = { "agp_ramp_ring_wall", "Ring Ramp with Wall" } }
local function RampName(mdl)
    local own = RAMP_NAMES[string.GetFileFromFilename(mdl):gsub("%.mdl$", "")] or RAMP_NAMES[mdl:gsub("^models/", ""):gsub("%.mdl$", "")]
    if (own) then return AGP.L(own[1], own[2]) end
    local n = string.GetFileFromFilename(mdl):gsub("%.mdl$", ""):gsub("^agp_", ""):gsub("_", " "):gsub("(%a)(%d)", "%1 %2")
    n = n:gsub("(%a)([%w]*)", function(a, b) return a:upper() .. b end)
    for _, w in ipairs({ "Sgu", "Sgc", "Sga", "Wxt" }) do n = n:gsub("%f[%a]" .. w .. "%f[%A]", w:upper()) end
    -- the word "Ramp" in the player's language: "Ramp 3", "Ring Ramp 2", "SGC Ramp"
    local num = n:match("^Ramp( ?%d*)$")
    if (num) then return AGP.L("agp_ramp_plain", "Ramp") .. num end
    num = n:match("^Ring Ramp( ?%d*)$")
    if (num) then return AGP.L("agp_ramp_ring", "Ring Ramp") .. num end
    local whose = n:match("^(.+) Ramp$")
    if (whose) then return AGP.L("agp_ramp_of", "%s Ramp", whose) end
    return n
end

-- whose world a ramp comes from (its section): by its model, the ring ramps by their tool
local RAMP_WORLD = {
    atlantis = { "sga_ramp", "hover_ramp", "midway" },
    universe = { "sgu_ramp", "roller_cradle", "icarus_ramp" },
    earth = { "agp/earth/", "agp_orlin_ramp_full", "moebius_ramp", "sgc_ramp", "2010_ramp", "alpha3_ramp", "agp/wishes/future_ramp", "creek_ramp" },
}
local function RampSection(mdl, tool)
    if (tool == "ring_ramps") then return "ringramps" end
    for world, l in pairs(RAMP_WORLD) do
        for _, part in ipairs(l) do if (mdl:find(part, 1, true)) then return world end end
    end
    return "worlds"
end

-- the ramp models of the three tools that are installed: each model once (an animated ramp before the same model
-- without animation), gate ramps by name, then the ring ramps. The Wormhole X-Treme! ramp has its own icon.
function StarGate.MenuRamps()
    local R = StarGate.Ramps or {}
    local gate, ring, seen = {}, {}, { ["models/agp/gates/agp_wxt_ramp.mdl"] = true }
    for _, l in ipairs({ { R.Anim, "anim_ramps", "stool_anim_ramps", gate }, { R.NonAnim, "non_anim_ramps", "stool_nanim_ramps", gate },
        { R.Ring, "ring_ramps", "stool_ring_ramps", ring } }) do
        for mdl in pairs(l[1] or {}) do
            mdl = mdl:lower()
            if (not seen[mdl] and file.Exists(mdl, "GAME")) then
                seen[mdl] = true
                table.insert(l[4], { model = mdl, tool = l[2], toolname = l[3], name = RampName(mdl), section = RampSection(mdl, l[2]) })
            end
        end
    end
    local function key(n) return (n:gsub("%d+", function(d) return ("%04d"):format(tonumber(d)) end)) end   -- ("Ramp 2" before "Ramp 10")
    local function byName(x, y) if (x.name ~= y.name) then return key(x.name) < key(y.name) end return x.model < y.model end
    table.sort(gate, byName)
    table.sort(ring, byName)
    -- no name twice (three makers have a "SGU Ramp"): the later ones get the next free number
    local all, used = {}, {}
    for _, l in ipairs({ gate, ring }) do for _, r in ipairs(l) do all[r.name] = true end end
    for _, l in ipairs({ gate, ring }) do
        for _, r in ipairs(l) do
            if (used[r.name]) then
                local base, k = r.name:gsub(" %d+$", ""), 2
                while (all[base .. " " .. k]) do k = k + 1 end
                r.name = base .. " " .. k
                all[r.name] = true
            end
            used[r.name] = true
        end
    end
    table.sort(gate, byName)
    table.sort(ring, byName)
    for _, r in ipairs(ring) do gate[#gate + 1] = r end
    return gate
end

-- one ramp: a tile like the gates' with our rendered picture of the whole ramp (materials/agp/rampicons/, made by
-- ); a ramp without a picture (another addon's model) gets its model's spawn icon. A click spawns it as its tool
-- does.
local function RampIcon(container, r)
    local pic = "agp/rampicons/" .. r.model:gsub("^models/", ""):gsub("%.mdl$", ""):gsub("/", "_") .. ".png"
    local icon
    if (file.Exists("materials/" .. pic, "GAME")) then
        icon = vgui.Create("ContentIcon", container)
        icon:SetSpawnName(r.model)
        icon:SetName(r.name)
        icon:SetMaterial(pic)
        icon:SetColor(Color(205, 92, 92, 255))
        if (IsValid(container)) then container:Add(icon) end
    else
        local cp = spawnmenu.GetContentType("model")
        if (not cp) then return end
        icon = cp(container, { model = r.model, wide = 128, tall = 128 })
    end
    if (not IsValid(icon)) then return end
    icon:SetTooltip(r.name .. "\n" .. msg(r.toolname, "") .. "\n" .. r.model)
    icon.DoClick = function()
        RunConsoleCommand("agp_spawn_ramp", r.model)
        surface.PlaySound("ui/buttonclickrelease.wav")
    end
    icon.OpenMenu = function()
        local menu = DermaMenu()
        menu:AddOption((AGP and AGP.L and AGP.L("agp_ui_copy", "Copy to clipboard") or "Copy to clipboard"), function()
            SetClipboardText(r.model)
        end)
        menu:AddOption((AGP and AGP.L and AGP.L("agp_ui_spawn_toolgun", "Spawn with the tool gun") or "Spawn with the tool gun"), function()
            RunConsoleCommand("gmod_tool", r.tool)
            RunConsoleCommand(r.tool .. "_model", r.model)
        end)
        menu:Open()
    end
    return icon
end

-- a group in sections: a headline per section with its icons under it; a section with nothing in it has no headline.
-- The ramps (models of the three ramp tools, spawned as the tools do: lua/stargate/server/agp_ramp_spawn.lua) go into theirs.
local function PopulateSections(panel, group, items, addIcon)
    local S, by = GROUP_SECTIONS[group], {}
    local function put(sec, draw)
        by[sec] = by[sec] or {}
        table.insert(by[sec], draw)
    end
    if (group == "gates" or group == "dhds") then -- (in the order of the lists above, anything unknown by its name after them)
        local l = {}
        for i, ent in ipairs(items) do l[i] = { ent, (ORIGIN_RANK[tostring(ent.ClassName or "")] or 100) * 1000 + i } end
        table.sort(l, function(x, y) return x[2] < y[2] end)
        items = {}
        for i, e in ipairs(l) do items[i] = e[1] end
    end
    for _, ent in ipairs(items) do put(S[1](tostring(ent.ClassName or "")), function() addIcon(ent) end) end
    if (group == "ramps" or group == "rings") then
        for _, r in ipairs(StarGate.MenuRamps()) do if ((r.section == "ringramps") == (group == "rings")) then put(r.section, function() RampIcon(panel, r) end) end end
    end
    for i = 2, #S do
        local sec = S[i]
        if (by[sec[1]]) then
            spawnmenu.CreateContentIcon("header", panel, { text = sec[2] ~= "" and msg(sec[2], sec[3]) or sec[3] })
            for _, draw in ipairs(by[sec[1]]) do draw() end
        end
    end
end

local function StargateAddTab(Categorised, pnlContent, tree, node)
    --
    -- Add a tree node for each category
    --
    -- the groups of our tab in the order of GROUP_ORDER, anything else by name after them, PowerGrid last of the entities
    -- (right above the player weapons, which follow in their own pass)
    local powerName, rank = AGP_GROUP_NAME.power(), {}
    for i, id in ipairs(GROUP_ORDER) do rank[AGP_GROUP_NAME[id]()] = i end
    rank[powerName] = 1000
    rank[msg("weapon_cat", "Player Weapons")], rank[msg("weapon_misc_cat", "Misc")] = 1001, 1002
    local order = table.GetKeys(Categorised)
    table.sort(order, function(a, b)
        local ra, rb = rank[a] or 500, rank[b] or 500
        if (ra ~= rb) then return ra < rb end
        return tostring(a) < tostring(b)
    end)

    for _, CategoryName in ipairs(order) do
        local v = Categorised[CategoryName]
        -- Add a node to the tree
        local enttype = v[1].__enttype
        local icon = GroupIcon(CategoryName, enttype)
        local adminonly, disabled = "ent_groups_only", "cap_disabled_ent"
        if (enttype == "cap_weapon") then adminonly, disabled = "swep_groups_only", "cap_disabled_swep" end
        if (enttype == "cap_npc") then adminonly, disabled = "npc_groups_only", "cap_disabled_npc" end

        if (enttype == "cap_npc") then
            -- Add a node to the tree
            local node = tree:AddNode(CategoryName, icon)

            -- When we click on the node - populate it using this function
            node.DoPopulate = function(self)
                -- If we've already populated it - forget it.
                if (self.PropPanel) then return end
                -- Create the container panel
                self.PropPanel = vgui.Create("ContentContainer", pnlContent)
                self.PropPanel:SetVisible(false)
                self.PropPanel:SetTriggerSpawnlistChange(false)

                for name, ent in SortedPairsByMemberValue(v, "Name") do
                    if (StarGate.CFG:Get(disabled, ent.__ClassName, false)) then continue end
                    local adm_only = false
                    local tbl = StarGate.CFG:Get(adminonly, ent.__ClassName, ""):TrimExplode(",")

                    if (table.HasValue(tbl, "add_shield")) then
                        adm_only = true
                    end

                    local weapon = ""

                    if (ent.Weapons) then
                        weapon = ent.Weapons[1]
                    end

                    spawnmenu.CreateContentIcon("cap_npc", self.PropPanel, {
                        nicename = ent.Name,
                        spawnname = ent.__ClassName,
                        material = "entities/" .. ent.__ClassName .. ".png",
                        weapon = weapon,
                        admin = adm_only,
                        author = ent.Author
                    })
                end
            end

            -- If we click on the node populate it and switch to it.
            node.DoClick = function(self)
                self:DoPopulate()
                pnlContent:SwitchPanel(self.PropPanel)
            end
        else
            local node = tree:AddNode(CategoryName, icon)

            -- When we click on the node - populate it using this function
            node.DoPopulate = function(self)
                -- If we've already populated it - forget it.
                if (self.PropPanel) then return end
                -- Create the container panel
                self.PropPanel = vgui.Create("ContentContainer", pnlContent)
                self.PropPanel:SetVisible(false)
                self.PropPanel:SetTriggerSpawnlistChange(false)

                local shown = {}
                for _, ent in ipairs(GroupOrder(CategoryName, v)) do
                    if (ent.ClassName == nil or StarGate.CFG:Get(disabled, ent.ClassName, false)) then continue end
                    shown[#shown + 1] = ent
                end
                local PropPanel = self.PropPanel
                local function addIcon(ent)
                    local adm_only = false
                    local tbl = StarGate.CFG:Get(adminonly, ent.ClassName, ""):TrimExplode(",")

                    if (table.HasValue(tbl, "add_shield")) then
                        adm_only = true
                    end

                    spawnmenu.CreateContentIcon(enttype, PropPanel, {
                        nicename = ent.PrintName or ent.__ClassName,
                        spawnname = ent.ClassName,
                        material = "entities/" .. ent.ClassName .. ".png",
                        admin = adm_only,
                        author = ent.Author,
                        info = HintOf(ent, enttype)
                    })
                end
                local group
                for id in pairs(GROUP_SECTIONS) do if (enttype == "cap_entity" and CategoryName == AGP_GROUP_NAME[id]()) then group = id end end
                if (group) then
                    PopulateSections(PropPanel, group, shown, addIcon)
                else
                    for _, ent in ipairs(shown) do addIcon(ent) end
                end
            end

            -- If we click on the node populate it and switch to it.
            node.DoClick = function(self)
                self:DoPopulate()
                pnlContent:SwitchPanel(self.PropPanel)
            end
        end
    end
end

hook.Add("StargateTab", "AddEntityContent", function(pnlContent, tree, node)
    local Categorised = {}
    -- Add this list into the tormoil
    local SpawnableEntities = list.Get("CAP.Entity")

    if (SpawnableEntities) then
        for k, v in pairs(SpawnableEntities) do
            v.__ClassName = k
            v.__enttype = "cap_entity"
            v.PrintName = AGP.ItemName(v.ClassName, v.PrintName)   -- (list.Get gives a copy)
            local cat = StarGate.TabCategory(v)
            Categorised[cat] = Categorised[cat] or {}
            table.insert(Categorised[cat], v)
        end
    end
    -- AGP: the Replicators get their own group right above the NPCs (after the weapons)
    local repName = AGP_GROUP_NAME.replicators()
    local Replicators = Categorised[repName]
    Categorised[repName] = nil

    StargateAddTab(Categorised, pnlContent, tree, node)
    Categorised = {}
    -- Loop through the weapons and add them to the menu
    local Weapons = list.Get("CAP.Weapon")

    -- Build into categories
    for k, weapon in pairs(Weapons) do
        weapon.__ClassName = k
        weapon.__enttype = "cap_weapon"
        weapon.PrintName = AGP.ItemName(weapon.ClassName, weapon.PrintName)
        local cat = GunGroup(weapon.Category)
        Categorised[cat] = Categorised[cat] or {}
        table.insert(Categorised[cat], weapon)
    end

    StargateAddTab(Categorised, pnlContent, tree, node)
    if (Replicators) then StargateAddTab({ [repName] = Replicators }, pnlContent, tree, node) end
    Categorised = {}
    -- Get a list of available NPCs
    local NPCList = list.Get("CAP.NPC")

    -- Categorize them
    for k, v in pairs(NPCList) do
        local Category = v.Category or "Other"
        local Tab = Categorised[Category] or {}
        --Tab[ k ] = v
        v.__enttype = "cap_npc"
        v.__ClassName = k
        Categorised[Category] = Tab
        table.insert(Categorised[Category], v)
    end

    StargateAddTab(Categorised, pnlContent, tree, node)

    if (StarGate.CheckModule("misc")) then
        local node = tree:AddNode(SGLanguage.GetMessage("cap_prop_cat"), MenuIcon("props"), true)
        local self = node
        -- If we've already populated it - forget it.
        if (self.PropPanel) then return end
        self.PropPanel = vgui.Create("ContentContainer", pnlContent)
        self.PropPanel:SetVisible(false)
        local spl = {"Misc", "CapBuild", "CatWalkBuild"} -- for order

        for i = 1, 3 do
            local spawnlist = StarGate.SpawnList[spl[i]]

            if (spawnlist) then
                local models = node:AddNode(SGLanguage.GetMessage("cap_prop_cat" .. i), "icon16/page.png")

                models.DoPopulate = function(self)
                    -- If we've already populated it - forget it.
                    if (self.PropPanel) then return end
                    self.PropPanel = vgui.Create("ContentContainer", pnlContent)
                    self.PropPanel:SetVisible(false)
                    local lines = StarGate.SpawnList[spl[i]]

                    for _, l in pairs(lines) do
                        if (not l or l == "") then continue end
                        local cp = spawnmenu.GetContentType("model")

                        if (cp) then
                            cp(self.PropPanel, {
                                model = l
                            })
                        end
                    end
                end

                models.DoClick = function(self)
                    self:DoPopulate()
                    pnlContent:SwitchPanel(self.PropPanel)
                end
            end
        end
    end

    local node = tree:AddNode(SGLanguage.GetMessage("spawninfo_title"), MenuIcon("info"), true)
    -- AGP: our info screen + the projects this pack is built on (credits); no news/forum/donate links of CAP
    local cats = {{(SGLanguage.ValidMessage("agp_wiki_menu") and SGLanguage.GetMessage("agp_wiki_menu")) or "Help (Wiki)", "agp_wiki", "icon16/book_open.png"},
        {(SGLanguage.ValidMessage("agp_about") and SGLanguage.GetMessage("agp_about")) or "About Ascension Gates", "agp_info", "icon16/star.png"},
        {"Carter's Addon Pack (GitHub)", "https://github.com/RafaelDeJongh/cap", "icon16/heart.png"},
        {"CAP Enhanced (Steam Workshop)", "https://steamcommunity.com/sharedfiles/filedetails/?id=3021712722", "icon16/heart.png"}}
    for i, l in ipairs(AGP and AGP.LinkList and AGP.LinkList() or {}) do table.insert(cats, 1 + i, { l[1], l[2], "icon16/world.png" }) end

    for k, v in pairs(cats) do
        local panel = node:AddNode(v[1], v[3])

        -- this code is buggy, can't understand why i can't enter data into textbox, so using steam browser instead.
        panel.DoClick = function(self)
            if (v[2] == "agp_info" or v[2] == "agp_wiki") then RunConsoleCommand(v[2]) else gui.OpenURL(v[2]) end
        end
    end

    -- Open on the gates (the ramps stand above them in the list), else on the first node
    local FirstNode = tree:Root():GetChildNode(0)
    for _, n in ipairs(tree:Root():GetChildNodes()) do
        if (n:GetText() == AGP_GROUP_NAME.gates()) then FirstNode = n break end
    end

    if (IsValid(FirstNode)) then
        FirstNode:InternalDoClick()
    end
end)


--################# Adds the tab to the spawnmenu @aVoN
--
function StarGate.Hook.AddToolTab()

    -- Add Tab
    -- local logo;
    -- if(file.Exists("materials/gui/cap_logo","GAME")) then logo = "gui/cap_logo" end;
    local cat_name = "Stargate"

    -- AGP: our own tab name and logo (the internal tool tab id stays "Stargate", every tool uses it)
    spawnmenu.AddCreationTab("Ascension Gates", function()
        local ctrl = vgui.Create("SpawnmenuContentPanel")
        ctrl:CallPopulateHook("StargateTab")

        return ctrl
    end, "gui/agp_logo.png", 60.01)   -- (Ascension Gates 60.01, SpaceGrid 60.02, PowerGrid 60.03 - right after the Vehicles tab, and after other addons' 60 such as VJ Base and Pills, so ours stay side by side)

    spawnmenu.AddToolTab(cat_name, "Ascension Gates", "gui/agp_logo.png")
    -- AGP: SpaceGrid, our own tab for everything energy and life support (like Spacebuild's tabs): the Grid Power parts,
    -- the energy tools (ZPMs, hubs, naquadah, Goa'uld power, power link) and the power settings
    spawnmenu.AddToolTab("SpaceGrid", "PowerGrid", "icon16/lightning.png") -- shown as "PowerGrid" (the id stays SpaceGrid for the tools)
    spawnmenu.AddToolCategory("SpaceGrid", "Connector", " " .. msg("agp_cat_connector", "Connect Power"))   -- the Grid Power Connector on its own, first
    spawnmenu.AddToolCategory("SpaceGrid", "Grid Power", " " .. msg("agp_cat_power", "PowerGrid"))
    spawnmenu.AddToolCategory("SpaceGrid", "Energy", " " .. msg("stool_cat_energy", "Energy"))
    spawnmenu.AddToolCategory("SpaceGrid", "Settings", " " .. msg("agp_cat_settings", "Settings"))
    -- Add Config Category
    local config_name = "Config"
    local keys_name = "Keybinders"

    -- AGP: the category names in the player's language (they were English only; "Config" shows as "Settings")
    local function CL(k, f) return (SGLanguage.ValidMessage(k) and SGLanguage.GetMessage(k)) or f end
    if (StarGate.CheckModule("base")) then
        spawnmenu.AddToolCategory(cat_name, config_name, " " .. CL("agp_cat_config", "Settings"))
    end

    if (StarGate.CheckModule("base")) then
        spawnmenu.AddToolCategory(cat_name, "Tech", CL("agp_cat_tech", "Tech"))
        spawnmenu.AddToolCategory(cat_name, "Energy", CL("stool_cat_energy", "Energy"))   -- right under Tech (it used to come last, made by its first tool)
    end


    if (StarGate.CheckModule("entweapon")) then
        spawnmenu.AddToolCategory(cat_name, "Weapons", CL("agp_cat_weapons", "Weapons"))
    end

    if (StarGate.CheckModule("extra")) then
        spawnmenu.AddToolCategory(cat_name, "Ramps", CL("agp_cat_ramps", "Ramps"))
    end

    if (StarGate.CheckModule("base") or StarGate.CheckModule("ships")) then
        spawnmenu.AddToolCategory(cat_name, keys_name, CL("agp_cat_keys", "Ship keys"))
    end

    local function ML(k, f) return (SGLanguage.ValidMessage(k) and SGLanguage.GetMessage(k)) or f end
    -- Add the entry for config
    spawnmenu.AddToolMenuOption(cat_name, config_name, "Credits", " " .. ((SGLanguage.ValidMessage("agp_menu_about_credits") and SGLanguage.GetMessage("agp_menu_about_credits")) or "About & Credits"), "", "", StarGate.Update_Check)
    spawnmenu.AddToolMenuOption(cat_name, config_name, "Settings/Language", " " .. ML("agp_menu_settings", "Language and chat"), "", "", StarGate_Settings)

    if (StarGate.CheckModule("entweapons") or StarGate.CheckModule("weapons")) then
        spawnmenu.AddToolMenuOption(cat_name, config_name, "Weapons Visuals", " " .. ML("agp_menu_vis_weapons", "Weapons Visuals"), "", "", StarGate.WeaponVisualSettings, {
            SwitchConVar = "cl_stargate_visualsweapon"
        })
    end

    spawnmenu.AddToolMenuOption(cat_name, config_name, "Misc Visuals", " " .. ML("agp_menu_vis_misc", "Misc Visuals"), "", "", StarGate.MiscVisualSettings, {
        SwitchConVar = "cl_stargate_visualsmisc"
    })

    if (StarGate.CheckModule("ship")) then
        spawnmenu.AddToolMenuOption(cat_name, config_name, "Ship Visuals", " " .. ML("agp_menu_vis_ships", "Ship Visuals"), "", "", StarGate.ShipVisualSettings, {
            SwitchConVar = "cl_stargate_visualsship"
        })
    end

    -- Keybinders
    if (StarGate.CheckModule("ships")) then
        spawnmenu.AddToolMenuOption(cat_name, keys_name, "Daedalus", " " .. "Daedalus", "", "", StarGate.DaedalusSettings)
        spawnmenu.AddToolMenuOption(cat_name, keys_name, "Dart", " " .. "Wraith Dart", "", "", StarGate.DartSettings)
        spawnmenu.AddToolMenuOption(cat_name, keys_name, "GateGlider", " " .. "Gate Glider", "", "", StarGate.GateGliderSettings)
        spawnmenu.AddToolMenuOption(cat_name, keys_name, "Death Glider", " " .. "Death Glider", "", "", StarGate.DeathGliderSettings)
        spawnmenu.AddToolMenuOption(cat_name, keys_name, "F302", " " .. "F-302", "", "", StarGate.F302Settings)
        spawnmenu.AddToolMenuOption(cat_name, keys_name, "Jumper", " " .. "Puddle Jumper", "", "", StarGate.JumperSettings)
    end

    if (StarGate.CheckModule("base")) then
        spawnmenu.AddToolMenuOption(cat_name, keys_name, "MALP", " " .. "MALP", "", "", StarGate.MALPSettings)
    end

    if (StarGate.CheckModule("ships")) then
        spawnmenu.AddToolMenuOption(cat_name, keys_name, "Shuttle", " " .. SGLanguage.GetMessage("stool_key_dest"), "", "", StarGate.ShuttleSettings)
        spawnmenu.AddToolMenuOption(cat_name, keys_name, "Teltak", " " .. "Tel'tak", "", "", StarGate.TeltakSettings)
    end

    -- Add our stargate tools to the tab
    local toolgun = weapons.Get("gmod_tool")

    if (toolgun and toolgun.Tool) then
        for k, v in pairs(toolgun.Tool) do
            if (not v.AddToMenu and v.Tab == "Stargate") then
                if (v.Category == "Tech") then
                    v.Category = "Tech"
                elseif (v.Category == "Energy") then
                    v.Category = "Energy"
                elseif (v.Category == "Weapons") then
                    v.Category = "Weapons"
                elseif (v.Category == "Ramps") then
                    v.Category = "Ramps"
                end

                spawnmenu.AddToolMenuOption(cat_name, v.Category or "", k, v.Name or "#" .. k, v.Command or "gmod_tool " .. k, v.ConfigName or k, v.BuildCPanel)
                -- AGP: energy tools (ZPM hubs, naquadah, power cells) also in SpaceGrid - in both tabs; an own item name
                -- there, so each tab gets its own settings panel
                if (v.Category == "Energy") then
                    spawnmenu.AddToolMenuOption("SpaceGrid", "Energy", k .. "_spacegrid", v.Name or "#" .. k, v.Command or "gmod_tool " .. k, v.ConfigName or k, v.BuildCPanel)
                end
            end
        end
    end
end

hook.Add("AddToolMenuTabs", "StarGate.Hook.AddToolTab", StarGate.Hook.AddToolTab)

-- our tool tabs side by side. GMod sorts tool tabs by their inner names (Stargate, SpaceGrid = PowerGrid's,
-- SpaceGridKit = SpaceGrid's), other addons' tabs came between them. When the tool menu is built, our tabs are
-- moved together in this order, at the place of the first of them. Only the shown tabs move: GMod's own list (tab
-- numbers) stays as it is. The same code is in Ascension Gates, PowerGrid and SpaceGrid (each works alone); the
-- first one loaded does it, once.
hook.Add("PopulateToolMenu", "AGP.OurTabOrder", function()
    local tm = vgui.GetControlTable("ToolMenu")
    if not tm or tm.AGPTabOrder then return end
    tm.AGPTabOrder = true
    local OUR = { Stargate = 1, SpaceGridKit = 2, SpaceGrid = 3 }
    local load = tm.LoadTools
    tm.LoadTools = function(self, ...)
        local r = load(self, ...)
        local rank = {}
        for i, t in ipairs(spawnmenu.GetTools()) do
            local p = self.ToolPanels and self.ToolPanels[i]
            if OUR[t.Name] and IsValid(p) then rank[p] = OUR[t.Name] end
        end
        local items, ours, first = self.Items or {}, {}, nil
        for j, it in ipairs(items) do
            if rank[it.Panel] then ours[#ours + 1] = it; first = first or j end
        end
        if #ours < 2 then return r end
        table.sort(ours, function(a, b) return rank[a.Panel] < rank[b.Panel] end)
        local new = {}
        for j, it in ipairs(items) do
            if j == first then for _, o in ipairs(ours) do new[#new + 1] = o end end
            if not rank[it.Panel] then new[#new + 1] = it end
        end
        for j = 1, #new do items[j] = new[j] end
        local sc = self.tabScroller
        if IsValid(sc) and sc.Panels then
            for j = 1, #new do sc.Panels[j] = new[j].Tab end
            sc:InvalidateLayout(true)
        end
        return r
    end
end)

--[[
	Pack Version (packversion.lua)
	Copyright (C) 2011 Madman07
]]
--
-- AGP: "Credits" panel of this pack (was CAP's online update check, CAP links and CAP's donate link)
function StarGate.Update_Check(Panel)
    local function L(k, f) return (SGLanguage.ValidMessage and SGLanguage.ValidMessage(k)) and SGLanguage.GetMessage(k) or f end
    if Panel.ClearControls then Panel:ClearControls() end   -- the menu may build this page again: never twice
    -- top: big logo (click = info screen), version, intro, About button (as before)
    local logo = vgui.Create("DPanel")
    logo:SetTall(140)
    local mat = Material("gui/agp_logo_256.png", "smooth")
    logo.Paint = function(self, w, h)
        surface.SetDrawColor(255, 255, 255, 255)
        surface.SetMaterial(mat)
        surface.DrawTexturedRect(w / 2 - 64, 6, 128, 128)
    end
    logo:SetCursor("hand")
    logo.OnMousePressed = function() RunConsoleCommand("agp_info") end
    Panel:AddItem(logo)
    Panel:Help("Ascension Gates " .. ((AGP and AGP.Version) or ""))
    Panel:Help(L("agp_info_intro", ""))
    Panel:Button(L("agp_about", "About Ascension Gates"), "agp_info")
    AGP_AdminOnly(Panel:Button(L("agp_info_btn_server", "Server settings"), "stargate_settings"))   -- AGP: the admin window; others only got "You are not an admin!"
    if AGP and AGP.UpdateCheckWanted and AGP.UpdateCheckWanted() then   -- manual (GitHub) installs; the Workshop updates by itself
        Panel:Button(L("agp_upd_button", "Check for updates")).DoClick = function() AGP.CheckForUpdate() end
    end

    -- credits: further down, smaller, one line each (text in the menu's own colour, so it stays readable)
    surface.CreateFont("AGPCreditsHead", { extended = true, font = "Roboto", size = 16, weight = 700 })
    surface.CreateFont("AGPCreditsText", { extended = true, font = "Roboto", size = 14, weight = 500 })
    local function small(text, font, top)
        local l = Panel:Help(text)
        l:SetFont(font or "AGPCreditsText")
        if top then l:DockMargin(l:GetDockMargin(), top, 0, 0) end
        return l
    end
    small(L("agp_info_credits", "Credits"), "AGPCreditsHead", 40)
    small("• " .. L("agp_info_credit_cape", "CAP Enhanced: Soren MC, Weighted Nova Kitty and Piehthyte"))
    small("• " .. L("agp_info_credit_cap", "Carter's Addon Pack team"))
    small("• " .. L("agp_info_credit_weapons", "SGC weapon models: Rotuma, romunql (CC BY 4.0)"))
    small("• " .. L("agp_info_credit_reactor", "Reactor Core model: Daniel Aucar Felipe (CC BY 4.0)"))
    -- links as small buttons in one row
    local function row(list)
        local r = vgui.Create("DPanel")
        r:SetTall(22)
        r.Paint = nil
        for _, it in ipairs(list) do
            local btn = vgui.Create("DButton", r)
            btn:SetText(it[1])
            btn.DoClick = it[2]
        end
        -- AGP: each button as wide as its text needs (equal thirds cut "Beretta 92 (romunql)")
        r.PerformLayout = function(self, w)
            local kids = self:GetChildren()
            local need, sum = {}, 0
            for i, c in ipairs(kids) do
                surface.SetFont(c:GetFont() or "DermaDefault")
                need[i] = surface.GetTextSize(c:GetText() or "") + 14
                sum = sum + need[i]
            end
            -- AGP: one line, its height never changes here. A row that wrapped onto a second line when it did not
            -- fit made the page taller, the scroll bar came and took width, the row fit again: the page shook several
            -- times a second. The rows are split so that every one fits on one line instead.
            local room = w - 4 * (#kids - 1)
            local x = 0
            for i, c in ipairs(kids) do
                local bw = math.floor(room * need[i] / math.max(sum, 1))
                c:SetPos(x, 0); c:SetSize(bw, 22)
                x = x + bw + 4
            end
        end
        Panel:AddItem(r)
    end
    local function open(url) return function() gui.OpenURL(url) end end
    row({
        { "CAP", open("https://github.com/RafaelDeJongh/cap") },
        { "CAP Enhanced", open("https://steamcommunity.com/sharedfiles/filedetails/?id=3021712722") },
    })
    row({   -- CC BY 4.0: title, author and source of the weapon models
        { "P90 (Rotuma)", open("https://sketchfab.com/3d-models/p90-82d8b9f1e02b48f9b012698dcfa3352b") },
        { "Beretta 92 (romunql)", open("https://sketchfab.com/3d-models/beretta-92-clean-bf58795f626d4251b11c5e23d2922358") },
    })
    row({ { "CC BY 4.0", open("https://creativecommons.org/licenses/by/4.0/") } })
    local own = {}
    for _, l in ipairs(AGP and AGP.LinkList and AGP.LinkList() or {}) do
        own[#own + 1] = { (l[1]:gsub("^Ascension Gates %(", ""):gsub("%)$", "")), open(l[2]) }
    end
    if #own > 0 then row(own) end
    small(L("agp_info_licence", "") .. " " .. L("agp_info_mgm", ""), nil, 8)
end

--########################
-- cl_visualssettings.lua
--########################
function StarGate.MiscVisualSettings(Panel)
    local high = SGLanguage.GetMessage("vis_fps_high")
    local medium = SGLanguage.GetMessage("vis_fps_medium")
    local low = SGLanguage.GetMessage("vis_fps_low")
    Panel:ClearControls()
    -- The HELP Button
    -- Configuration
    local disable = {}
    Panel:Button(SGLanguage.GetMessage("vis_reset_menu"), "stargate_reset_menu")
    local conf = Panel:CheckBox(SGLanguage.GetMessage("vis_title"), "cl_stargate_visualsmisc")
    conf:SetToolTip(SGLanguage.GetMessage("vis_title_desc"))

    conf.OnChange = function(self, val)
        for k, v in pairs(disable) do
            if (val) then
                v:SetDisabled(false)
            else
                v:SetDisabled(true)
            end
        end
    end

    Panel:Help("")
    -- Stargates
    table.insert(disable, Panel:Help(AGP.L("agp_ui_stargate", "Stargate")))
    table.insert(disable, Panel:CheckBox(SGLanguage.GetMessage("vis_dyn_light"), "cl_stargate_dynlights"))
    table.GetLastValue(disable):SetToolTip(high)

    -- AGP: shown always; it waited for zup/stargate/effect_03.vmt, which never existed (the refraction has its own
    -- material now, effects/eventhorizon_refract.lua), so the box was never in the menu
    table.insert(disable, Panel:CheckBox(SGLanguage.GetMessage("vis_ripple"), "cl_stargate_ripple"))
    table.GetLastValue(disable):SetToolTip(medium)

    table.insert(disable, Panel:CheckBox(SGLanguage.GetMessage("vis_kawoosh_eff"), "cl_stargate_kenter"))
    table.GetLastValue(disable):SetToolTip(low)
    Panel:CheckBox(SGLanguage.GetMessage("vis_kawoosh_mat"), "cl_kawoosh_material"):SetToolTip(SGLanguage.GetMessage("vis_kawoosh_mat_desc"))
    Panel:CheckBox(SGLanguage.GetMessage("vis_stargate_eff"), "cl_stargate_effects"):SetToolTip(SGLanguage.GetMessage("vis_stargate_eff_desc", medium))
    -- our own: wormhole travel animation on/off (only used when the server has doWormholeSequence on)
    Panel:CheckBox(SGLanguage.GetMessage("vis_wormhole"), "cl_stargate_wormhole"):SetToolTip(SGLanguage.GetMessage("vis_wormhole_desc"))
    -- AGP: HD event horizons (event_horizon/cl_init.lua); not tied to the "Draw Effects" switch
    Panel:CheckBox(SGLanguage.GetMessage("vis_eh_hd"), "cl_stargate_eh_hd"):SetToolTip(SGLanguage.GetMessage("vis_eh_hd_desc"))
    -- Stargate Universe
    Panel:Help(SGLanguage.GetMessage("stargate_universe"))
    table.insert(disable, Panel:CheckBox(SGLanguage.GetMessage("vis_dyn_light"), "cl_stargate_un_dynlights"))
    table.GetLastValue(disable):SetToolTip(high)
    -- SuperGate
    Panel:Help(SGLanguage.GetMessage("stargate_supergate"))
    table.insert(disable, Panel:CheckBox(SGLanguage.GetMessage("vis_dyn_light"), "cl_supergate_dynlights"))
    table.GetLastValue(disable):SetToolTip(high)
    -- Shield
    Panel:Help(AGP.L("agp_ui_shield", "Shield"))
    table.insert(disable, Panel:CheckBox(SGLanguage.GetMessage("vis_dyn_light"), "cl_shield_dynlights"))
    table.GetLastValue(disable):SetToolTip(high)
    table.insert(disable, Panel:CheckBox(SGLanguage.GetMessage("vis_shield_bubble"), "cl_shield_bubble"))
    table.GetLastValue(disable):SetToolTip(medium)
    table.insert(disable, Panel:CheckBox(SGLanguage.GetMessage("vis_shield_design"), "cl_shield_design"))
    table.GetLastValue(disable):SetToolTip(medium)
    table.insert(disable, Panel:CheckBox(SGLanguage.GetMessage("vis_hit_refl"), "cl_shield_hitradius"))
    table.GetLastValue(disable):SetToolTip(medium)
    table.insert(disable, Panel:CheckBox(SGLanguage.GetMessage("vis_hit_eff"), "cl_shield_hiteffect"))
    table.GetLastValue(disable):SetToolTip(low)
    -- Atl Shield
    Panel:Help(SGLanguage.GetMessage("vis_atl_shield"))
    table.insert(disable, Panel:CheckBox(SGLanguage.GetMessage("vis_refl"), "cl_shieldcore_refract"))
    table.GetLastValue(disable):SetToolTip(SGLanguage.GetMessage("vis_refl_desc", low))
    -- Harvester
    Panel:Help(AGP.L("agp_ui_harvester", "Harvester"))
    table.insert(disable, Panel:CheckBox(SGLanguage.GetMessage("vis_dyn_light"), "cl_harvester_dynlights"))
    table.GetLastValue(disable):SetToolTip(high)
    -- Cloaking
    Panel:Help(AGP.L("agp_ui_cloaking", "Cloaking"))
    table.insert(disable, Panel:CheckBox(SGLanguage.GetMessage("vis_cloak_pass"), "cl_cloaking_hitshader"))
    table.GetLastValue(disable):SetToolTip(high)
    table.insert(disable, Panel:CheckBox(SGLanguage.GetMessage("vis_cloak_eff"), "cl_cloaking_shader"))
    table.GetLastValue(disable):SetToolTip(medium)
    -- Apple Core
    Panel:Help(AGP.L("agp_ui_apple_core", "Apple Core"))
    table.insert(disable, Panel:CheckBox(SGLanguage.GetMessage("vis_dyn_light"), "cl_applecore_light"))
    table.GetLastValue(disable):SetToolTip(high)
    table.insert(disable, Panel:CheckBox(SGLanguage.GetMessage("vis_smoke"), "cl_applecore_smoke"))
    table.GetLastValue(disable):SetToolTip(medium)
    -- Huds
    Panel:Help(SGLanguage.GetMessage("vis_hud_title"))
    Panel:CheckBox(SGLanguage.GetMessage("vis_hud_energy"), "cl_draw_huds"):SetToolTip(SGLanguage.GetMessage("vis_hud_energy_desc", low))
    Panel:CheckBox(SGLanguage.GetMessage("vis_dhd_glyphs"), "cl_dhd_letters"):SetToolTip(SGLanguage.GetMessage("vis_dhd_glyphs_desc", low))
end

function StarGate.ShipVisualSettings(Panel)
    local high = SGLanguage.GetMessage("vis_fps_high")
    local medium = SGLanguage.GetMessage("vis_fps_medium")
    local low = SGLanguage.GetMessage("vis_fps_low")
    Panel:ClearControls()
    -- The HELP Button
    -- Configuration
    local disable = {}
    local conf = Panel:CheckBox(SGLanguage.GetMessage("vis_title"), "cl_stargate_visualsship")
    conf:SetToolTip(SGLanguage.GetMessage("vis_title_desc"))

    conf.OnChange = function(self, val)
        for k, v in pairs(disable) do
            if (val) then
                v:SetDisabled(false)
            else
                v:SetDisabled(true)
            end
        end
    end

    Panel:Help("")
    -- Jumper
    Panel:Help(SGLanguage.GetMessage("entity_jumper"))
    table.insert(disable, Panel:CheckBox(SGLanguage.GetMessage("vis_dyn_light"), "cl_jumper_dynlights"))
    table.GetLastValue(disable):SetToolTip(high)
    table.insert(disable, Panel:CheckBox(SGLanguage.GetMessage("vis_heatwave"), "cl_jumper_heatwave"))
    table.GetLastValue(disable):SetToolTip(medium)
    table.insert(disable, Panel:CheckBox(SGLanguage.GetMessage("vis_sprites"), "cl_jumper_sprites"))
    table.GetLastValue(disable):SetToolTip(medium)
    -- F302
    Panel:Help("F-302")
    table.insert(disable, Panel:CheckBox(SGLanguage.GetMessage("vis_heatwave"), "cl_F302_heatwave"))
    table.GetLastValue(disable):SetToolTip(medium)
    table.insert(disable, Panel:CheckBox(SGLanguage.GetMessage("vis_sprites"), "cl_F302_sprites"))
    table.GetLastValue(disable):SetToolTip(medium)
    -- Shuttle
    Panel:Help(AGP.L("agp_ui_destiny_shuttle", "Destiny Shuttle"))
    table.insert(disable, Panel:CheckBox(SGLanguage.GetMessage("vis_heatwave"), "cl_shuttle_heatwave"))
    table.GetLastValue(disable):SetToolTip(medium)
    table.insert(disable, Panel:CheckBox(SGLanguage.GetMessage("vis_sprites"), "cl_shuttle_sprites"))
    table.GetLastValue(disable):SetToolTip(medium)
    -- Wraith Dart
    Panel:Help(AGP.L("agp_ui_wraith_dart", "Wraith Dart"))
    table.insert(disable, Panel:CheckBox(SGLanguage.GetMessage("vis_heatwave"), "cl_dart_heatwave"))
    table.GetLastValue(disable):SetToolTip(medium)
    -- Control Chair
    Panel:Help(AGP.L("agp_ui_control_chair", "Control Chair"))
    table.insert(disable, Panel:CheckBox(SGLanguage.GetMessage("vis_dyn_light"), "cl_chair_dynlights"))
    table.GetLastValue(disable):SetToolTip(high)
end

function StarGate.WeaponVisualSettings(Panel)
    local high = SGLanguage.GetMessage("vis_fps_high")
    local medium = SGLanguage.GetMessage("vis_fps_medium")
    local low = SGLanguage.GetMessage("vis_fps_low")
    Panel:ClearControls()
    -- The HELP Button
    -- Configuration
    local disable = {}
    local conf = Panel:CheckBox(SGLanguage.GetMessage("vis_title"), "cl_stargate_visualsweapon")
    conf:SetToolTip(SGLanguage.GetMessage("vis_title_desc"))

    conf.OnChange = function(self, val)
        for k, v in pairs(disable) do
            if (val) then
                v:SetDisabled(false)
            else
                v:SetDisabled(true)
            end
        end
    end

    Panel:Help("")
    -- Staff Weapon and Dexgun
    Panel:Help(SGLanguage.GetMessage("vis_weap_title"))
    table.insert(disable, Panel:CheckBox(SGLanguage.GetMessage("vis_hit_dyn_light"), "cl_staff_dynlights"))
    table.GetLastValue(disable):SetToolTip(high)
    table.insert(disable, Panel:CheckBox(SGLanguage.GetMessage("vis_fly_dyn_light"), "cl_staff_dynlights_flight"))
    table.GetLastValue(disable):SetToolTip(high)
    table.insert(disable, Panel:CheckBox(SGLanguage.GetMessage("vis_smoke"), "cl_staff_smoke"))
    table.GetLastValue(disable):SetToolTip(medium)
    table.insert(disable, Panel:CheckBox(SGLanguage.GetMessage("vis_wall"), "cl_staff_scorch"))
    table.GetLastValue(disable):SetToolTip(low)
    -- Zat'nik'tel
    Panel:Help("Zat'nik'tel")
    table.insert(disable, Panel:CheckBox(SGLanguage.GetMessage("vis_dyn_light"), "cl_zat_dynlights"))
    table.GetLastValue(disable):SetToolTip(high)
    table.insert(disable, Panel:CheckBox(SGLanguage.GetMessage("vis_hit_eff"), "cl_zat_hiteffect"))
    table.GetLastValue(disable):SetToolTip(medium)
    table.insert(disable, Panel:CheckBox(SGLanguage.GetMessage("vis_diss_eff"), "cl_zat_dissolveeffect"))
    table.GetLastValue(disable):SetToolTip(medium)
    -- Drones
    Panel:Help(AGP.L("agp_ui_drones", "Drones"))
    table.insert(disable, Panel:CheckBox(SGLanguage.GetMessage("vis_glow"), "cl_drone_glow"))
    table.GetLastValue(disable):SetToolTip(low)
    -- Naquadah Bomb
    Panel:Help(AGP.L("agp_ui_naquadah_bomb", "Naquadah Bomb"))
    table.insert(disable, Panel:CheckBox(SGLanguage.GetMessage("vis_sunbeams"), "cl_gate_nuke_sunbeams"))
    table.GetLastValue(disable):SetToolTip(SGLanguage.GetMessage("vis_sunbeams_desc", high))
    table.insert(disable, Panel:CheckBox(SGLanguage.GetMessage("vis_part_rings"), "cl_gate_nuke_rings"))
    table.GetLastValue(disable):SetToolTip(high)
    table.insert(disable, Panel:CheckBox(SGLanguage.GetMessage("vis_shield_part"), "cl_gate_nuke_shieldrings"))
    table.GetLastValue(disable):SetToolTip(SGLanguage.GetMessage("vis_shield_part_desc", high))
    table.insert(disable, Panel:CheckBox(SGLanguage.GetMessage("vis_plasma"), "cl_gate_nuke_plasma"))
    table.GetLastValue(disable):SetToolTip(SGLanguage.GetMessage("vis_plasma_desc", low))
    table.insert(disable, Panel:CheckBox(SGLanguage.GetMessage("vis_plasma_light"), "cl_gate_nuke_dynlights"))
    table.GetLastValue(disable):SetToolTip(SGLanguage.GetMessage("vis_plasma_desc", medium))
    -- Stargate Overloader
    Panel:Help(AGP.L("agp_ui_gate_overloader", "Gate Overloader"))
    table.insert(disable, Panel:CheckBox(SGLanguage.GetMessage("vis_refl_rings"), "cl_overloader_refract"))
    table.GetLastValue(disable):SetToolTip(medium)
    table.insert(disable, Panel:CheckBox(SGLanguage.GetMessage("vis_part_rings"), "cl_overloader_particle"))
    table.GetLastValue(disable):SetToolTip(medium)
    table.insert(disable, Panel:CheckBox(SGLanguage.GetMessage("vis_dyn_light"), "cl_overloader_dynlights"))
    table.GetLastValue(disable):SetToolTip(high)
    -- Asuran Gun
    Panel:Help(AGP.L("agp_ui_asuran_gate_weapon", "Asuran Gate Weapon"))
    table.insert(disable, Panel:CheckBox(SGLanguage.GetMessage("vis_sm_laser"), "cl_asuran_laser"))
    table.GetLastValue(disable):SetToolTip(low)
    table.insert(disable, Panel:CheckBox(SGLanguage.GetMessage("vis_dyn_light"), "cl_asuran_dynlights"))
    table.GetLastValue(disable):SetToolTip(high)
    -- Dakara Super Weapon
    Panel:Help(AGP.L("agp_ui_dakara_weapon", "Dakara Weapon"))
    table.insert(disable, Panel:CheckBox(SGLanguage.GetMessage("vis_charge_up"), "cl_dakara_rings"))
    table.GetLastValue(disable):SetToolTip(low)
    table.insert(disable, Panel:CheckBox(SGLanguage.GetMessage("vis_refl_sphere"), "cl_dakara_refract"))
    table.GetLastValue(disable):SetToolTip(medium)
end

--##############
-- settings.lua
--##############
--[[
	Created by AlexALX (c) 2012
	Small settings tab
	For some functions what come from my addon
]]
function StarGate_Settings(Panel)
    local LAYOUT = "Convars/Limits/Language"
    local GREEN = Color(0, 255, 0, 255)
    local ORANGE = Color(255, 128, 0, 255)
    local RED = Color(255, 0, 0, 255)
    local DGREEN = Color(0, 182, 0, 255)

    -- AGP: only the language here (the server settings button is on About & Credits) AGP: and
    -- whether AGP's "[AGP] ..." messages show in chat
    Panel:CheckBox((SGLanguage.ValidMessage("agp_chat_setting") and SGLanguage.GetMessage("agp_chat_setting")) or "Messages in chat", "agp_chat")
    Panel:Help(SGLanguage.GetMessage("stargate_settings_06")):SetTextColor(DGREEN)
    local clientlang = vgui.Create("DMultiChoice", Panel)
    clientlang:SetSize(50, 20)
    local lg = SGLanguage.GetLanguageName(SGLanguage.GetClientLanguage())

    if (lg ~= "Error") then
        clientlang:SetText(lg)
    else
        clientlang:SetText(SGLanguage.GetClientLanguage())
    end

    clientlang.TextEntry:SetTooltip(SGLanguage.GetMessage("stargate_settings_07"))

    clientlang.TextEntry.OnTextChanged = function(TextEntry)
        local pos = TextEntry:GetCaretPos()
        local text = TextEntry:GetValue()
        local len = text:len()
        local letters = text:lower():gsub("[^a-z-]", "") -- Lower, remove invalid chars and split!
        TextEntry:SetText(letters)
        TextEntry:SetCaretPos(math.Clamp(pos - (len - letters:len()), 0, text:len())) -- Reset the caretpos!
        timer.Remove("SG.lang_check")

        timer.Create("SG.lang_check", 0.4, 1, function()
            local lg = SGLanguage.GetLanguageName(letters)

            if (IsValid(TextEntry) and lg ~= "Error") then
                TextEntry:SetText(lg)
                TextEntry:SetCaretPos(lg:len()) -- Reset the caretpos!
            end

            if (letters ~= "") then
                SGLanguage.SetClientLanguage(letters)
            end
        end)
    end

    clientlang.OnSelect = function(panel, index, value)
        if (value ~= "") then
            local lg = SGLanguage.GetLanguageFromName(value)
            SGLanguage.SetClientLanguage(lg)
        end
    end

    -- add exists languages
    local _, langs = file.Find("lua/data/language/*", "GAME")
    local en_count, en_msgs = SGLanguage.CountMessagesInLanguage("en", true)
    local lng_arr = {}

    for i, lang in pairs(langs) do
        local count, msgs = SGLanguage.CountMessagesInLanguage(lang, true)

        --[[ and (not msgs["global_lang_similar"] or msgs["global_lang_similar"]=="false")]]
        if (lang ~= "en") then
            for k, v in pairs(msgs) do
                --[=[ or v==en_msgs[k]]=]
                -- stop cheating!
                if (not en_msgs[k]) then
                    count = count - 1
                end
            end
        end

        count = math.Round(count * 100 / en_count)
        lng_arr[lang] = {SGLanguage.GetLanguageName(lang), count}
        clientlang:AddChoice(SGLanguage.GetLanguageName(lang))
    end

    Panel:AddPanel(clientlang)
    Panel:Help(SGLanguage.GetMessage("stargate_settings_07"))
    Panel:Help(SGLanguage.GetMessage("stargate_settings_03")):SetTextColor(DGREEN)
    local VGUI = vgui.Create("DPanel")
    -- AGP: the language list on our dark box with lighter percentage colours (red / orange on the grey box were
    -- unreadable); AGPDark tells the text fitting pass that its texts sit on dark ground
    VGUI.AGPDark = true
    VGUI.Paint = function(_, w, h) draw.RoundedBox(4, 0, 0, w, h, (AGP and AGP.Colors and AGP.Colors.panel) or Color(24, 32, 46)) end
    local i = 5

    for k, v in SortedPairs(lng_arr) do
        local count = v[2]
        local col = HSVToColor((count / 100) * 120, 0.55, 1)
        local p = vgui.Create("DLabel", VGUI)
        p:SetPos(10, i)
        p:SetText(v[1] .. " (" .. k .. ") - " .. count .. "%")
        p:SetSize(150, 15)
        p:SetAutoStretchVertical(true)
        p:SetTextColor(col)
        p:SetTall(10)
        p:DockMargin(0, 0, 0, 0)
        i = i + 15
    end

    VGUI:SetSize(150, i + 5)
    Panel:AddPanel(VGUI)
    Panel:Help(SGLanguage.GetMessage("stargate_settings_04"))
    Panel:Help("")
    -- AGP: no "help translate" button (it opened CAP's wiki)
    Panel:Help("")
    Panel:Help(SGLanguage.GetMessage("stargate_settings_08"))
    Panel:Help(SGLanguage.GetMessage("stargate_settings_09"))
end