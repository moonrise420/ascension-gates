-- Ascension Gates: the names of the spawn menu's items in the player's language. Many items carry a fixed English name in
-- their own file; here every item has the text it is shown with, so the menu follows a change of the language at once.
-- AGP.ItemName(class, fallback): the translated name, else the fallback.
AGP = AGP or {}

local KEY = {
    ag_3 = "entity_ag3", agp_antarctic_gate = "agp_antarctic_gate", agp_anti_phase = "agp_ent_anti_phase", agp_brazier = "agp_item_brazier",
    agp_crystal_skull = "ent_crystal_skull", agp_destiny_walkin = "ent_ship_destiny_walk", agp_dhd_laptop = "agp_dhd_laptop",
    agp_earth_gate = "agp_earth_gate", agp_film_gate_abydos = "agp_film_gate_abydos", agp_film_gate_giza = "agp_film_gate_giza", agp_film_gate_concept = "agp_film_gate_concept", agp_film_glider = "agp_film_glider", agp_film_malp = "agp_film_malp", agp_film_malp_six = "agp_film_malp_six", agp_tollan_gate_concept = "agp_tollan_gate_concept",
    agp_force_field = "agp_item_force_field", agp_furling_door = "ent_furling_door", agp_goauld_door = "agp_item_goauld_door",
    agp_goauld_power_crystal = "agp_item_power_crystal", agp_goauld_power_hub = "agp_item_power_hub", agp_hatak = "ent_ship_hatak",
    agp_orlin_gate_full = "agp_orlin_gate_full", agp_orlin_gate_concept = "agp_orlin_gate_concept", agp_destiny_gate_concept = "agp_destiny_gate_concept", agp_pegasus_gate_mw = "agp_pegasus_gate_mw", agp_pegasus_gate_u = "agp_pegasus_gate_u",
    agp_orban_reactor = "ent_orban_reactor", agp_pin_orb = "ent_pin_orb", agp_ra_pyramid = "ent_ra_pyramid", agp_ra_pyramid_abydos = "ent_ra_pyramid_abydos",
    agp_reactor_core = "agp_ent_reactor_core", agp_replicator = "agp_ent_rep_bug", agp_replicator_block = "agp_ent_rep_block",
    agp_replicator_queen = "agp_ent_rep_queen", agp_thors_hammer = "ent_thors_hammer", agp_thors_hammer_arch = "ent_thors_hammer_arch",
    ancient_obelisk = "entity_obelisk", anti_prior = "entity_antiprior", apple_core = "entity_apple_core", arthur_mantle = "entity_arthurs_mantle",
    asgard_beam = "entity_asgard_beam", asgard_ion_generator = "agp_ent_asgard_ion_gen", asuran_gate_weapon = "agp_item_gate_weapon",
    atlantis_transporter = "entity_atlantist", attero_device = "agp_item_attero", black_hole_power = "entity_black_hole",
    call_forwarding_device = "entity_cfd", comstones_stone = "entity_stone", comstones_tablet = "entity_stone_tablet",
    control_chair = "entity_control_chair", dakara_building = "entity_dakara", destiny_console = "entity_dest_console",
    destiny_node = "agp_ent_destiny_node", destiny_timer = "entity_dest_timer", dhd_atlantis = "dhd_atlantis", dhd_city = "dhd_city",
    dhd_city_concept = "dhd_city_concept", dhd_city_mw = "dhd_city_mw", dhd_concept = "dhd_concept", dhd_infinity = "dhd_infinity",
    dhd_movie = "agp_dhd_movie", dhd_movie_altar = "agp_dhd_movie_altar", dhd_sg1 = "dhd_sg1", dhd_tollan = "dhd_tollan",
    dhd_universe = "dhd_universe", dhd_virgo = "agp_item_dhd_virgo", directional_nuke = "entity_directional_nuke",
    gate_overloader = "entity_overloader", goauld_armory = "ent_goauld_ammo", hatak_staff_cannon = "agp_item_hatak_cannon",
    horizon = "entity_horizon_missile", industrial_molecular_construction_device = "entity_imcd", ion_generator = "agp_ent_ion_gen",
    iris_computer = "entity_iris_comp", kino_dispenser = "entity_kino_dis", lantean_holo = "entity_lant_holo", launcher_drones = "entity_drone",
    malp = "entity_malp", minidrone_platform = "entity_minidrone", molecular_construction_device = "entity_mcd", ori_beam_cannon = "entity_ori_beam",
    ori_satellite = "entity_ori_satellite", powercell_small = "agp_ui_powercell_title", puddle_jumper = "entity_jumper",
    ring_base_ancient = "ring_ancient", ring_base_goauld = "ring_goauld", ring_base_ori = "ring_ori", ring_base_film = "ring_film", ring_panel_ancient = "ring_panel_ancient",
    ring_panel_goauld = "ring_panel_goauld", ring_panel_ori = "ring_panel_ori", sarcophagus = "ent_goauld_sarcophage",
    sg_turret_destmain = "entity_dest_main", sg_turret_destmed = "entity_dest_med", sg_turret_destsmall = "entity_dest_small",
    sg_turret_shiprail = "entity_shiprail", sg_turret_tollan = "entity_ion_cannon", sg_vehicle_alkesh = "ent_ship_alkesh",
    sg_vehicle_anubisship = "ent_ship_anubisship", sg_vehicle_apophisship = "ent_ship_apophisship", sg_vehicle_aurora = "ent_ship_aurora",
    sg_vehicle_daedalus = "entity_daedalus", sg_vehicle_daedalus_concept = "ent_ship_daedalus_concept", sg_vehicle_dart = "entity_dart", sg_vehicle_destiny = "ent_ship_destiny",
    sg_vehicle_f302 = "entity_f302", sg_vehicle_gadmeer = "ent_ship_gadmeer", sg_vehicle_gate_glider = "entity_gate_glider",
    sg_vehicle_gateseeder = "ent_ship_gateseeder", sg_vehicle_glider = "entity_death_glider", sg_vehicle_oneill = "ent_ship_oneill",
    sg_vehicle_orims = "ent_ship_orims", sg_vehicle_prometheus = "ent_ship_prometheus", sg_vehicle_raship = "ent_ship_raship",
    sg_vehicle_replicator = "ent_ship_replicator", sg_vehicle_shuttle = "entity_dest_shuttle", sg_vehicle_teltac = "entity_teltak",
    sg_vehicle_traveler = "ent_ship_traveler", sg_vehicle_wraithcruiser = "ent_ship_wraithcruiser", shield_core = "entity_shield_core",
    ship_hangar = "entity_ship_hangar", sodan_obelisk = "entity_sodan_obelisk", staff_stationary = "entity_staff_weapon",
    stargate_alteran = "stargate_alteran", stargate_asuran = "entity_asuran_satellite", stargate_atlantis = "stargate_atlantis",
    stargate_infinity = "stargate_infinity", stargate_movie = "stargate_movie", stargate_orlin = "stargate_orlin", stargate_sg1 = "stargate_sg1",
    stargate_supergate = "stargate_supergate", stargate_tollan = "stargate_tollan", stargate_ori = "stargate_ori", stargate_ori_gate = "stargate_ori_gate", stargate_universe = "stargate_universe",
    stargate_virgo = "stargate_virgo", stargate_wormholex = "stargate_wormholex", stargate_wormholex_gate = "stargate_wormholex_gate",
    stargate_wormholex_ramp = "stargate_wormholex_ramp", stationary_railgun = "entity_stat_railgun", tauri_armory = "ent_tauri_ammo",
    telchak = "entity_telchak", transporter = "entity_asgart_trans", vanir_plasma_cannon = "agp_item_vanir_cannon",
    wraith_plasma_cannon = "agp_item_wraith_cannon", zpm_analyser = "agp_item_zpm_analyser", zpm_analyser_mk2 = "agp_item_zpm_analyser2",
    adria_dialer = "agp_item_adria_dialer", agp_asgard_dialer = "wp_asgard_dialer", agp_tollan_phase = "agp_wp_tollan_phase",
    ata_gene = "agp_item_ata_gene", atanik_armband = "weapon_misc_atanik", dagger = "weapon_dagger", fnp90 = "weapon_p90",
    goauld_dhd = "weapon_misc_gdhd", goauld_healing_device = "wp_goauld_medical", goauld_larva = "wp_goa_symb", goauld_pain_stick = "wp_goauld_stick",
    kinoremote = "weapon_misc_kino", lsd = "weapon_misc_lsd", lucian_door_opener_wep = "weapon_misc_lucian_door_opener", mimetisor = "wp_mimetisor",
    nox_hands = "weapon_misc_nox", ori_hand_weapon = "wp_ori_hand", ori_staff_weapon = "weapon_ori_staff", personal_shield = "weapon_misc_shield",
    sg_adrenaline = "weapon_misc_adrenaline", sg_arg = "agp_arg_name", sg_medkit = "weapon_misc_atl_medkit", sg_repair_tool = "agp_item_repair_tool",
    sodan_cloak = "weapon_misc_sodan", tretonine = "wp_tretonine", v_virus = "weapon_misc_virus", weapon_asura = "weapon_asuran",
    weapon_beretta = "wp_m9_berreta", weapon_dexgun = "weapon_ronongun", weapon_gdo = "weapon_misc_gdo", weapon_hand_device = "weapon_hand_device",
    weapon_jumper_remote = "weapon_misc_jumper", weapon_malp_remote = "weapon_misc_malp", weapon_ringcaller = "weapon_misc_ring",
    weapon_sg_tac = "weapon_tac", weapon_staff = "weapon_staff", weapon_wraith = "weapon_wraith", weapon_zat = "weapon_zat",
    wraith_blaster = "weapon_wraith_blaster", wraith_enzyme = "wp_wraith_enzyme", wraith_grenade = "weapon_wraith_grenade",
}

function AGP.ItemName(class, fallback)
    local key = KEY[class or ""]
    if (key and SGLanguage and SGLanguage.ValidMessage and SGLanguage.ValidMessage(key)) then return SGLanguage.GetMessage(key) end
    return fallback
end

-- a weapon's hint (what each button does) and purpose, looked up afresh
local HINT = { agp_tollan_phase = "agp_wp_tollan_phase_instr", sg_arg = "agp_arg_instr", nox_hands = "weapon_misc_nox_desc",
    lucian_door_opener_wep = "weapon_misc_lucian_door_opener_desc" }
local PURPOSE = { agp_tollan_phase = "agp_wp_tollan_phase_purpose", sg_arg = "agp_arg_purpose" }
function AGP.WeaponHint(class, fallback)
    return AGP.L(HINT[class] or "agp_wp_" .. tostring(class):gsub("^agp_", "") .. "_i", fallback)
end
function AGP.WeaponPurpose(class, fallback)
    return AGP.L(PURPOSE[class] or "agp_wp_" .. tostring(class):gsub("^agp_", "") .. "_p", fallback)
end

-- names and hints are read when the game loads: after a language change the C menu, GMod's own Weapons and Entities tabs and
-- the weapon in the hand kept the old language (and some weapons their English name). Set again at the start and after a change
function AGP.RefreshNames()
    if (not (SGLanguage and SGLanguage.ValidMessage)) then return end
    for _, p in pairs(properties and properties.List or {}) do   -- AGPLabel = the text's key
        if (p.AGPLabel and SGLanguage.ValidMessage(p.AGPLabel)) then p.MenuLabel = SGLanguage.GetMessage(p.AGPLabel) end
    end
    local gm = list.GetForEdit("Weapon")
    local function weapon(t, class)
        t.PrintName = AGP.ItemName(class, t.PrintName)
        if (t.Instructions and t.Instructions ~= "") then t.Instructions = AGP.WeaponHint(class, t.Instructions) end
        if (t.Purpose and t.Purpose ~= "") then t.Purpose = AGP.WeaponPurpose(class, t.Purpose) end
    end
    local ours = {}
    for _, t in pairs(list.GetForEdit("CAP.Weapon")) do
        local class = istable(t) and t.ClassName
        if (class) then
            ours[class] = true
            weapon(t, class)
            if (gm[class]) then gm[class].PrintName = t.PrintName end
        end
    end
    for _, w in ipairs(ents.GetAll()) do
        if (w:IsWeapon() and ours[w:GetClass()]) then weapon(w:GetTable(), w:GetClass()) end
    end
    local se = list.GetForEdit("SpawnableEntities")
    for class in pairs(KEY) do
        if (se[class]) then se[class].PrintName = AGP.ItemName(class, se[class].PrintName) end
    end
end
hook.Add("AGP.ToolTextsRefreshed", "AGP.ItemNames", AGP.RefreshNames)
hook.Add("InitPostEntity", "AGP.ItemNames", function() timer.Simple(0, AGP.RefreshNames) end)
