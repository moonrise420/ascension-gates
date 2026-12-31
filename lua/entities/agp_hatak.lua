--[[
	Ha'tak (Ascension Gates)
	The Ha'tak hull with everything built in, placed where the 2026 Ha'tak dupe has it:
	- a ring transporter and Goa'uld ring panel on each deck (bridge, gate room, hangar); the decks are only linked by
	  the rings, as in the series. The panel's menu rings to any deck or to the nearest ring outside the ship.
	- the Stargate in the gate room
	- Goa'uld doors at the corridor entrances of the gate deck and the hangar deck, and the hangar door
	- the lower deck in the hollow pyramid under the hangar (part of the hull model): cargo hold
	  (second Stargate in clamps behind a force field, DHD, sarcophagus), corridor, engine room (power core,
	  control-crystal trays), computer core (self-destruct console), holding cells (force fields); each room has a ring
	Everything is welded to the hull. Spawns frozen.
]]
if (StarGate ~= nil and StarGate.LifeSupportAndWire ~= nil) then StarGate.LifeSupportAndWire(ENT) end
ENT.Type = "anim"
ENT.Base = "base_anim"
ENT.PrintName = "Ha'tak"
ENT.Author = "Ascension Gates"
ENT.Category = "Capital Ships"   -- our spawn tab (Ascension Gates > Capital Ships), not the Entities tab
if (SGLanguage ~= nil and SGLanguage.GetMessage ~= nil) then
	ENT.Category = SGLanguage.GetMessage("cat_capital_ship")
	ENT.PrintName = SGLanguage.GetMessage("ent_ship_hatak")
end
ENT.Spawnable = false
ENT.AdminSpawnable = false
list.Set("CAP.Entity", ENT.PrintName, ENT)

ENT.HullModel = "models/agp/hatak/agp_hatak_hull.mdl"   -- original hull + 2 glider exit slots
ENT.Decks = { "Bridge (pel'tak)", "Gate room", "Hangar" }
ENT.LowerDecks = { "Cargo hold", "Engine room", "Computer core", "Holding cells" }
-- TARDIS style: the walkable inside is a separate, still-standing copy (agp_hatak_interior: all decks + the lower deck
-- rooms, exact collision) somewhere free on the map; the flying hull keeps the original simple collision. Players get
-- in and out through the hangar mouth or the rings. Maps without room for it: everything on the hull, upper decks only.
ENT.HangarIn = { Vector(-760, -200, -660), Vector(-600, 200, -200) }     -- outside: walking into the hangar mouth
ENT.HangarOut = { Vector(-820, -200, -760), Vector(-700, 200, -300) }    -- inside: walking out past the hangar door
-- the hangar mouth as a see-through doorway (agp_portal): hull space, just outside the hangar door, the exact opening
ENT.HangarPortal = { pos = Vector(-612, 2, -400), w = 404, h = 400 }

-- the interior: bigger than the hull, built room by room
ENT.InteriorModel2 = "models/agp/hatak/agp_hatak_interior2.mdl"
ENT.Decks2 = { "Hangar deck", "Pel'tak", "Gate room", "Command deck", "Engineering" }
ENT.Layout2 = {   -- generated
	rings = { Vector(820.0, 251.0, -600.3), Vector(700.0, 376.0, 100.0), Vector(640.0, 476.0, -1400.0), Vector(700.0, -749.0, 100.0), Vector(1500.0, 251.0, -1400.0) },
	panels = { { Vector(932.0, 251.0, -538.3), 180 }, { Vector(812.0, 376.0, 162.0), 180 }, { Vector(752.0, 476.0, -1338.0), 180 }, { Vector(812.0, -749.0, 162.0), 180 }, { Vector(1612.0, 251.0, -1338.0), 180 } },
	braziers = { Vector(702.0, 133.0, -600.3), Vector(938.0, 133.0, -600.3), Vector(702.0, 369.0, -600.3), Vector(938.0, 369.0, -600.3), Vector(560.0, 45.0, -600.3), Vector(1000.0, -45.0, -600.3), Vector(1400.0, 45.0, -600.3), Vector(1512.0, -45.0, -600.3), Vector(150.0, 140.0, -600.3), Vector(150.0, -140.0, -600.3), Vector(340.0, -131.0, -600.3), Vector(1660.0, -131.0, -600.3), Vector(340.0, -1251.0, -600.3), Vector(1660.0, -1251.0, -600.3), Vector(530.0, -165.0, 100.0), Vector(530.0, 165.0, 100.0), Vector(582.0, 258.0, 100.0), Vector(818.0, 258.0, 100.0), Vector(582.0, 494.0, 100.0), Vector(818.0, 494.0, 100.0), Vector(340.0, -255.0, -1400.0), Vector(340.0, 255.0, -1400.0), Vector(1010.0, -250.0, -1400.0), Vector(1010.0, 250.0, -1400.0), Vector(620.0, -250.0, -1400.0), Vector(522.0, 358.0, -1400.0), Vector(758.0, 358.0, -1400.0), Vector(522.0, 594.0, -1400.0), Vector(758.0, 594.0, -1400.0), Vector(582.0, -867.0, 100.0), Vector(818.0, -867.0, 100.0), Vector(582.0, -631.0, 100.0), Vector(818.0, -631.0, 100.0), Vector(420.0, -955.0, 100.0), Vector(900.0, -1045.0, 100.0), Vector(1240.0, -955.0, 100.0), Vector(620.0, -1375.0, 100.0), Vector(1195.0, -1119.0, 100.0), Vector(940.0, -877.0, 100.0), Vector(1220.0, -877.0, 100.0), Vector(400.0, 253.0, -590.3), Vector(268.0, 363.0, -600.3), Vector(532.0, 363.0, -600.3), Vector(1030.0, 123.0, -600.3), Vector(1470.0, 123.0, -600.3), Vector(1382.0, 133.0, -1400.0), Vector(1618.0, 133.0, -1400.0), Vector(1382.0, 369.0, -1400.0), Vector(1618.0, 369.0, -1400.0), Vector(1330.0, -123.0, -1400.0), Vector(1700.0, -123.0, -1400.0), Vector(1380.0, 45.0, -1400.0), Vector(1820.0, -45.0, -1400.0), Vector(1730.0, 127.0, -1400.0), Vector(2270.0, 127.0, -1400.0), Vector(1850.0, -123.0, -1400.0), Vector(2270.0, -123.0, -1400.0), Vector(1850.0, -406.0, -1400.0), Vector(2270.0, -406.0, -1400.0) },
	seat = { Vector(625.0, 0.0, 100.0), -90 },
	gunnerSeat = { Vector(535.0, 125.0, 100.0), -90 },
	ents = { { "sarcophagus", Vector(470.0, -1331.0, 100.0), 90 }, { "goauld_armory", Vector(1160.0, -1271.0, 100.0), 180 }, { "naquadah_generator", Vector(1360.0, -331.0, -1400.0), 0 }, { "naquadah_generator", Vector(1715.0, -361.0, -1400.0), 180 } },
	throne = { Vector(355.0, 0.0, 132.0), 0 },
	gliders = { { Vector(850.0, -391.0, -592.3), 180 }, { Vector(850.0, -991.0, -592.3), 180 }, { Vector(1150.0, -391.0, -592.3), 0 }, { Vector(1150.0, -991.0, -592.3), 0 } },
	kelnoreem = { Vector(300.0, 253.0, -600.3), Vector(500.0, 253.0, -600.3), Vector(400.0, 161.0, -600.3), Vector(400.0, 345.0, -600.3) },
	cells = { { Vector(1802.5, 257.0, -1400.0), 153, 190, "cell 1" }, { Vector(1992.5, 257.0, -1400.0), 153, 190, "cell 2" }, { Vector(2182.5, 257.0, -1400.0), 153, 190, "cell 3" } },
	slots = { { bay = Vector(300.0, -691.0, -450.3), bayYaw = 0, hull = Vector(-1585.3, -2595.3, -510.0), hullYaw = 240.24, w = 650, h = 180 }, { bay = Vector(1700.0, -691.0, -450.3), bayYaw = 180, hull = Vector(-1588.1, 2600.1, -510.0), hullYaw = 119.76, w = 650, h = 180 } },
	-- (two spots lay under a brazier - the crystal could not be seen or taken there; moved clear)
	crystalSpots = { Vector(380.0, -35.0, -600.3), Vector(1120.0, 25.0, -600.3), Vector(1600.0, -35.0, -600.3), Vector(650.0, 430.0, -600.3), Vector(920.0, 170.0, -600.3), Vector(590.0, 480.0, 100.0), Vector(790.0, 480.0, 100.0), Vector(720.0, 150.0, 100.0), Vector(560.0, 640.0, -1400.0), Vector(700.0, 650.0, -1400.0), Vector(1030.0, 120.0, -1400.0), Vector(720.0, -200.0, -1400.0), Vector(840.0, -990.0, 100.0), Vector(650.0, -1211.0, 100.0), Vector(1100.0, -1191.0, 100.0), Vector(1780.0, 25.0, -1400.0), Vector(1650.0, -141.0, -1400.0) },
	window = { pos = Vector(779.0, 0.0, 225.0), w = 280, h = 140 },
	power = { core = { Vector(1540.0, -379.0, -1379.0), Vector(1452.0, -291.0, -1379.0), Vector(1628.0, -291.0, -1379.0) }, weapons = { Vector(1328.0, -474.0, -1336.0), Vector(1358.0, -474.0, -1336.0), Vector(1388.0, -474.0, -1336.0) }, hyperdrive = { Vector(1472.0, -474.0, -1336.0), Vector(1502.0, -474.0, -1336.0), Vector(1532.0, -474.0, -1336.0) }, engines = { Vector(1590.0, -474.0, -1336.0), Vector(1620.0, -474.0, -1336.0), Vector(1650.0, -474.0, -1336.0) }, shields = { Vector(2010.0, -434.0, -1336.0), Vector(2060.0, -434.0, -1336.0), Vector(2110.0, -434.0, -1336.0) }, spare = { Vector(1761.0, -241.0, -1336.0), Vector(1761.0, -211.0, -1336.0), Vector(1761.0, -181.0, -1336.0), Vector(1761.0, -151.0, -1336.0) }, zpm = { Vector(1540.0, -203.0, -1379.0) }, rings = { Vector(939.0, -628.0, 174.0), Vector(963.0, -628.0, 174.0), Vector(987.0, -628.0, 174.0) }, doors = { Vector(1022.0, -628.0, 174.0), Vector(1046.0, -628.0, 174.0), Vector(1070.0, -628.0, 174.0) }, sensors = { Vector(1105.0, -628.0, 174.0), Vector(1129.0, -628.0, 174.0), Vector(1153.0, -628.0, 174.0) }, comms = { Vector(1188.0, -628.0, 174.0), Vector(1212.0, -628.0, 174.0), Vector(1236.0, -628.0, 174.0) } },
	props = {
	  { "door_control", Vector(902.0, 73.4, -554.3), -90, door = "ring room A" },
	  { "door_control", Vector(902.0, 92.6, -554.3), 90, door = "ring room A" },
	  { "statue_ra", Vector(1678.0, 0.0, -600.3), 180 },
	  { "door_control", Vector(-587.4, 258.0, -554.3), 0, door = "hangar" },
	  { "door_control", Vector(-587.4, -258.0, -554.3), 0, door = "hangar" },
	  { "door_control", Vector(1182.0, -73.4, -554.3), 90, door = "glider bay" },
	  { "door_control", Vector(1182.0, -92.6, -554.3), -90, door = "glider bay" },
	  { "peltac_console", Vector(690.0, 0.0, 100.0), 0, role = "pilot" },
	  { "peltac_console", Vector(590.0, 125.0, 100.0), 0, role = "weapons" },
	  { "peltac_console", Vector(590.0, -125.0, 100.0), 0, role = "navigation" },
	  { "peltac_console", Vector(740.0, -115.0, 100.0), 0, role = "command" },
	  { "door_control", Vector(470.0, -198.4, 150.0), 90, role = "crystal_slot" },
	  { "statue_horus", Vector(362.0, -145.0, 158.0), 50 },
	  { "statue_anubis", Vector(362.0, 145.0, 158.0), -50 },
	  { "door_control", Vector(618.0, 198.4, 146.0), -90, door = "ring room B (peltak)" },
	  { "door_control", Vector(618.0, 217.6, 146.0), 90, door = "ring room B (peltak)" },
	  { "door_control", Vector(722.0, 298.4, -1354.0), -90, door = "ring room C (gate room)" },
	  { "door_control", Vector(722.0, 317.6, -1354.0), 90, door = "ring room C (gate room)" },
	  { "zat_chest", Vector(556.0, -285.0, -1400.0), 90 },
	  { "zat_chest", Vector(812.0, -285.0, -1400.0), 90 },
	  { "zat_chest", Vector(500.0, 285.0, -1400.0), 90 },
	  { "zat_chest", Vector(775.0, 285.0, -1400.0), 90 },
	  { "naq_chest", Vector(885.0, -270.0, -1400.0), 90 },
	  { "naq_chest", Vector(990.0, -150.0, -1400.0), 180 },
	  { "staff_weapon", Vector(600.0, -295.0, -1400.0), 90 },
	  { "staff_weapon", Vector(615.0, -295.0, -1400.0), 90 },
	  { "staff_weapon", Vector(630.0, -295.0, -1400.0), 90 },
	  { "goauld_grenades", Vector(990.0, -196.0, -1400.0), 0 },
	  { "door_control", Vector(782.0, -926.6, 146.0), -90, door = "ring room D (command deck)" },
	  { "door_control", Vector(782.0, -907.4, 146.0), 90, door = "ring room D (command deck)" },
	  { "door_control", Vector(642.0, -1073.4, 146.0), 90, door = "Goa'uld quarters" },
	  { "door_control", Vector(642.0, -1092.6, 146.0), -90, door = "Goa'uld quarters" },
	  { "serpent_helmet", Vector(745.0, -1149.0, 140.0), 0 },
	  { "door_control", Vector(1152.0, -1073.4, 146.0), 90, door = "armoury" },
	  { "door_control", Vector(1152.0, -1092.6, 146.0), -90, door = "armoury" },
	  { "staff_weapon", Vector(950.0, -1346.0, 100.0), 90 },
	  { "staff_weapon", Vector(965.0, -1346.0, 100.0), 90 },
	  { "staff_weapon", Vector(980.0, -1346.0, 100.0), 90 },
	  { "staff_weapon", Vector(995.0, -1346.0, 100.0), 90 },
	  { "zat_chest", Vector(935.0, -1181.0, 100.0), 0 },
	  { "zat_chest", Vector(935.0, -1251.0, 100.0), 0 },
	  { "naq_chest", Vector(1150.0, -1141.0, 100.0), 0 },
	  { "goauld_grenades", Vector(1040.0, -1321.0, 100.0), 0 },
	  { "door_control", Vector(1162.0, -926.6, 146.0), -90, door = "computer core" },
	  { "door_control", Vector(1162.0, -907.4, 146.0), 90, door = "computer core" },
	  { "peltac_console", Vector(1010.0, -814.0, 100.0), 0, role = "self_destruct" },
	  { "peltac_console", Vector(1150.0, -814.0, 100.0), 0, role = "ship_log" },
	  { "peltac_console", Vector(1010.0, -724.0, 100.0), 0, role = "database" },
	  { "peltac_console", Vector(1150.0, -724.0, 100.0), 0, role = "security" },
	  { "door_control", Vector(482.0, 73.4, -554.3), -90, door = "kel'no'reem room" },
	  { "door_control", Vector(482.0, 92.6, -554.3), 90, door = "kel'no'reem room" },
	  { "door_control", Vector(1332.0, 73.4, -554.3), -90, door = "Jaffa barracks" },
	  { "door_control", Vector(1332.0, 92.6, -554.3), 90, door = "Jaffa barracks" },
	  { "goauld_grenades", Vector(1215.0, 233.0, -564.3), 0 },
	  { "serpent_helmet", Vector(1285.0, 233.0, -564.3), 0 },
	  { "peltac_console", Vector(1060.0, 186.0, -600.3), 0, role = "bunks" },
	  { "naq_chest", Vector(1460.0, 186.0, -600.3), 180, role = "armour" },
	  { "staff_weapon", Vector(1495.0, 241.0, -600.3), 0 },
	  { "staff_weapon", Vector(1495.0, 256.0, -600.3), 0 },
	  { "staff_weapon", Vector(1495.0, 271.0, -600.3), 0 },
	  { "staff_weapon", Vector(1495.0, 286.0, -600.3), 0 },
	  { "door_control", Vector(1582.0, 73.4, -1354.0), -90, door = "ring room E (engineering)" },
	  { "door_control", Vector(1582.0, 92.6, -1354.0), 90, door = "ring room E (engineering)" },
	  { "door_control", Vector(1622.0, -73.4, -1354.0), 90, door = "engine room" },
	  { "door_control", Vector(1622.0, -92.6, -1354.0), -90, door = "engine room" },
	  { "power_hub", Vector(1540.0, -291.0, -1400.0), 0, role = "power_hub" },
	  { "power_core", Vector(1540.0, -291.0, -1370.0), 0 },
	  { "peltac_console", Vector(1380.0, -181.0, -1400.0), 0, role = "engineering" },
	  { "door_control", Vector(2082.0, 73.4, -1354.0), -90, door = "holding cells" },
	  { "door_control", Vector(2082.0, 92.6, -1354.0), 90, door = "holding cells" },
	  { "door_control", Vector(1897.0, 213.4, -1338.0), -90, role = "cell", cell = 1 },
	  { "door_control", Vector(2087.0, 213.4, -1338.0), -90, role = "cell", cell = 2 },
	  { "door_control", Vector(2277.0, 213.4, -1338.0), -90, role = "cell", cell = 3 },
	  { "door_control", Vector(2142.0, -73.4, -1354.0), 90, door = "shield room" },
	  { "door_control", Vector(2142.0, -92.6, -1354.0), -90, door = "shield room" },
	  { "peltac_console", Vector(1890.0, -181.0, -1400.0), 0, role = "shields" },
	},
	gate = { Vector(400.0, 0.0, -1211.0), 0 },
	dhd = { Vector(900.0, 170.0, -1400.0), 200 },
	doors = {
	  { pos = Vector(-598, 0, -600), w = 408, h = 404, thick = 16, hangar = true, name = "hangar" },
	  { pos = Vector(220, 3.5, -600.3), w = 112, h = 113, name = "hangar back door" },
	  { pos = Vector(820.0, 83.0, -600.3), w = 120, h = 140, yaw = 90, name = "ring room A" },
	  { pos = Vector(1100.0, -83.0, -600.3), w = 120, h = 140, yaw = 90, name = "glider bay" },
	  { pos = Vector(700.0, 208.0, 100.0), w = 120, h = 140, yaw = 90, name = "ring room B (peltak)" },
	  { pos = Vector(640.0, 308.0, -1400.0), w = 120, h = 140, yaw = 90, name = "ring room C (gate room)" },
	  { pos = Vector(700.0, -917.0, 100.0), w = 120, h = 140, yaw = 90, name = "ring room D (command deck)" },
	  { pos = Vector(560.0, -1083.0, 100.0), w = 120, h = 140, yaw = 90, name = "Goa'uld quarters" },
	  { pos = Vector(1070.0, -1083.0, 100.0), w = 120, h = 140, yaw = 90, name = "armoury" },
	  { pos = Vector(1080.0, -917.0, 100.0), w = 120, h = 140, yaw = 90, name = "computer core" },
	  { pos = Vector(400.0, 83.0, -600.3), w = 120, h = 140, yaw = 90, name = "kel'no'reem room" },
	  { pos = Vector(1250.0, 83.0, -600.3), w = 120, h = 140, yaw = 90, name = "Jaffa barracks" },
	  { pos = Vector(1500.0, 83.0, -1400.0), w = 120, h = 140, yaw = 90, name = "ring room E (engineering)" },
	  { pos = Vector(1540.0, -83.0, -1400.0), w = 120, h = 140, yaw = 90, name = "engine room" },
	  { pos = Vector(2000.0, 83.0, -1400.0), w = 120, h = 140, yaw = 90, name = "holding cells" },
	  { pos = Vector(2060.0, -83.0, -1400.0), w = 120, h = 140, yaw = 90, name = "shield room" },
	},
}

-- hull-space layout (the hull's own axes; +X = the pyramid's front)
ENT.Layout = {
	rings = { Vector(69.5, 6.8, 384.9), Vector(-279.6, 2.2, -39.1), Vector(576, 3.5, -600),
		Vector(-600, 250, -1060), Vector(-20, -540, -960), Vector(-270, 540, -960), Vector(480, 0, -960) },
	panels = { { Vector(-23.5, 3, 416.7), 2.1 }, { Vector(-193.2, -40.9, -30.6), 161.7 }, { Vector(578.1, -88.2, -581.1), 91.6 },
		{ Vector(-697, 370, -1020), 0 }, { Vector(57, -460, -920), 180 }, { Vector(-180, 657, -920), -90 }, { Vector(423, -150, -920), 0 } },
	gate = { Vector(-394.5, 2.9, -8.2), 0 },
	seat = { Vector(-235, 10, 386), -90 },   -- pilot seat on the pel'tak, facing the front
	doors = {
		{ pos = Vector(220, 2, -40), w = 112, h = 113, name = "gate deck corridor" },
		{ pos = Vector(220, 4, -600), w = 112, h = 113, name = "hangar deck corridor" },
		{ pos = Vector(-598, 0, -600), w = 408, h = 404, thick = 16, hangar = true, name = "hangar" },
		{ pos = Vector(-488, 600, -960), w = 112, h = 113, name = "cargo hold" },
		{ pos = Vector(-382, -540, -960), w = 112, h = 113, name = "engine room" },
		{ pos = Vector(-382, 540, -960), w = 112, h = 113, name = "computer core" },
	},
	-- lower deck
	cargoGate = { Vector(-640, -400, -1028), 0 },
	cargoDHD = { Vector(-530, -110, -1060), 200 },
	sarcophagus = { Vector(-600, 20, -1060), 90 },
	fields = {   -- { pos (bottom centre), yaw, width, height, name }
		{ Vector(-585, -400, -1060), 0, 300, 262, "cargo gate" },
		{ Vector(558, -160, -960), 0, 148, 260, "cell 1" },
		{ Vector(558, 0, -960), 0, 148, 260, "cell 2" },
		{ Vector(558, 160, -960), 0, 148, 260, "cell 3" },
	},
	selfDestruct = { Vector(-178, 540, -960), 180 },   -- console in front of the computer core
}

-- staff cannon points on the hull (shared: the gunner's view is made on the client)
ENT.Cannons = {   -- hull space: where the staff blasts leave the hull, and which way that cannon looks out
	-- AGP (series look): the blasts leave the dark outer ring, upper side and underside, never the gold pyramid; 2
	-- points per ring spike and side, each 1-2 units over the hull surface (measured on agp_hatak_hull.mdl), out = the
	-- surface normal tilted 25 degrees outward. (The 7 points before floated off the hull or sat inside it.)
	{ pos = Vector(-1530, -618, 125), out = Vector(-0.58, -0.24, 0.78) },    -- 1 top, front lobe, inner
	{ pos = Vector(-2258, -1086, -129), out = Vector(-0.62, -0.28, 0.73) },  -- 2 top, front lobe, spike
	{ pos = Vector(-1530, 618, 126), out = Vector(-0.58, 0.24, 0.78) },      -- 3 top, front lobe, inner
	{ pos = Vector(-2258, 1086, -129), out = Vector(-0.62, 0.28, 0.73) },    -- 4 top, front lobe, spike
	{ pos = Vector(230, 1634, 112), out = Vector(0.08, 0.62, 0.78) },        -- 5 top, right lobe, inner
	{ pos = Vector(188, 2498, -148), out = Vector(0.07, 0.68, 0.73) },       -- 6 top, right lobe, spike
	{ pos = Vector(1300, 1016, 105), out = Vector(0.49, 0.38, 0.78) },       -- 7 top, right lobe, inner
	{ pos = Vector(2070, 1412, -157), out = Vector(0.55, 0.40, 0.73) },      -- 8 top, right lobe, spike
	{ pos = Vector(1300, -1016, 103), out = Vector(0.49, -0.38, 0.78) },     -- 9 top, left lobe, inner
	{ pos = Vector(2070, -1412, -159), out = Vector(0.55, -0.40, 0.73) },    -- 10 top, left lobe, spike
	{ pos = Vector(230, -1634, 111), out = Vector(0.08, -0.62, 0.78) },      -- 11 top, left lobe, inner
	{ pos = Vector(188, -2498, -150), out = Vector(0.07, -0.68, 0.73) },     -- 12 top, left lobe, spike
	{ pos = Vector(-1530, -618, -1144), out = Vector(-0.58, -0.24, -0.78) }, -- 13 underside, front lobe, inner
	{ pos = Vector(-2258, -1086, -889), out = Vector(-0.62, -0.28, -0.73) }, -- 14 underside, front lobe, spike
	{ pos = Vector(-1530, 618, -1145), out = Vector(-0.58, 0.24, -0.78) },   -- 15 underside, front lobe, inner
	{ pos = Vector(-2258, 1086, -890), out = Vector(-0.62, 0.28, -0.73) },   -- 16 underside, front lobe, spike
	{ pos = Vector(230, 1634, -1131), out = Vector(0.08, 0.62, -0.78) },     -- 17 underside, right lobe, inner
	{ pos = Vector(188, 2498, -871), out = Vector(0.07, 0.68, -0.73) },      -- 18 underside, right lobe, spike
	{ pos = Vector(1300, 1016, -1123), out = Vector(0.49, 0.38, -0.78) },    -- 19 underside, right lobe, inner
	{ pos = Vector(2070, 1412, -862), out = Vector(0.55, 0.40, -0.73) },     -- 20 underside, right lobe, spike
	{ pos = Vector(1300, -1016, -1122), out = Vector(0.49, -0.38, -0.78) },  -- 21 underside, left lobe, inner
	{ pos = Vector(2070, -1412, -860), out = Vector(0.55, -0.40, -0.73) },   -- 22 underside, left lobe, spike
	{ pos = Vector(230, -1634, -1129), out = Vector(0.08, -0.62, -0.78) },   -- 23 underside, left lobe, inner
	{ pos = Vector(188, -2498, -869), out = Vector(0.07, -0.68, -0.73) },    -- 24 underside, left lobe, spike
}
-- the ship's front is the hangar side (-X of the hull model): FrontYaw turns "forward" around
ENT.FrontYaw = 180
ENT.CannonGroups = {   -- gunner groups (R = next); group 2 is the one a gunner starts with
	{ "Right top", { 5, 6, 7, 8 } }, { "Front top", { 1, 2, 3, 4 } }, { "Left top", { 9, 10, 11, 12 } },
	{ "Right underside", { 17, 18, 19, 20 } }, { "Front underside", { 13, 14, 15, 16 } }, { "Left underside", { 21, 22, 23, 24 } },
}

if SERVER then
	AddCSLuaFile()
	include("agp_server/sv_hatak.lua")   -- (the server part; no file over 64 KB packed reaches the players)
end

-- the Ha'tak seat: Ctrl is "down", not GMod's vehicle third-person toggle (V does the camera)
hook.Add("VehicleMove", "AGP.HatakSeatNoDuckToggle", function(ply, veh, mv)
	if (IsValid(veh) and IsValid(veh:GetNWEntity("AGPHatak"))) then return true end
end)

if CLIENT then
	-- AGP: the ship's messages in the player's language (the server sends key, English text and values; a value that
	-- is a key - "agp_hkm_p_weapons", or "key<31>value" - is translated too)
	local function hkmArg(a)
		local parts = string.Explode("", a)
		local key = parts[1]
		if (#parts > 1 or key:sub(1, 4) == "agp_") then
			table.remove(parts, 1)
			return AGP.L(key, key, unpack(parts))
		end
		return a
	end
	function AGP_HatakText(key, fallback, args)
		local t = {}
		for i, a in ipairs(args or {}) do t[i] = hkmArg(a) end
		return AGP.L(key, fallback, unpack(t))
	end
	local WHERE = { [""] = { "agp_hkm_w_ship", "Ha'tak" }, engine = { "agp_hkm_w_engine", "Ha'tak engine room" }, computer = { "agp_hkm_w_computer", "Ha'tak computer core" },
		alert = { "agp_hkm_w_alert", "Ha'tak ALERT" }, weapons = { "agp_hkm_w_weapons", "Ha'tak weapons" } }
	local center = { text = "", untilT = 0 }
	net.Receive("AGP_HatakSay", function()
		local where, key, fallback = net.ReadString(), net.ReadString(), net.ReadString()
		local args = {}
		for i = 1, net.ReadUInt(4) do args[i] = net.ReadString() end
		local isCenter = net.ReadBool()
		local text = AGP_HatakText(key, fallback, args)
		if (isCenter) then
			local w = WHERE[where] or WHERE[""]
			local line = AGP.L(w[1], w[2]) .. ": " .. text
			chat.AddText(Color(235, 190, 90), line)
			center.text, center.untilT = line, CurTime() + 4
		else
			chat.AddText(Color(235, 190, 90), "[" .. AGP.L("agp_hkm_w_ship", "Ha'tak") .. "] ", Color(230, 235, 240), text)
		end
	end)
	-- (like the game's own centre message: white, in the middle of the screen, 4 s)
	hook.Add("HUDPaint", "AGP.HatakSay", function()
		if (center.untilT < CurTime()) then return end
		local a = math.Clamp((center.untilT - CurTime()) * 255, 0, 255)
		draw.SimpleTextOutlined(center.text, "Trebuchet24", ScrW() / 2, ScrH() * 0.3, Color(255, 255, 255, a), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 1, Color(0, 0, 0, a * 0.8))
	end)
	-- cloak: the hull fades out over 2 s (and back in); fully cloaked it is not drawn at all
	ENT.RenderGroup = RENDERGROUP_BOTH
	function ENT:CloakAlpha()
		local t = self:GetNWFloat("AGPCloakT", 0)
		if (t == 0) then return 1 end
		local f = math.Clamp((CurTime() - t) / 2, 0, 1)
		return self:GetNWBool("AGPCloaked") and (1 - f) or f
	end
	function ENT:Draw()
		if (self:CloakAlpha() >= 1) then self:DrawModel() end
	end
	function ENT:DrawTranslucent()
		local a = self:CloakAlpha()
		if (a <= 0.01 or a >= 1) then return end
		render.SetBlend(a)
		self:DrawModel()
		render.SetBlend(1)
	end

	-- pilot camera, V cycles: 1 bow camera (the pel'tak has no window: a view from the ship's front tip),
	-- 2 third person behind the ship (mouse wheel = distance), 3 the seat itself
	local mode, dist, lastV = 2, 9000, false   -- starts behind and above the ship
	local MODES = 3
	local function pilotShip()
		local ply = LocalPlayer()
		local veh = IsValid(ply) and ply:GetVehicle()
		local ship = IsValid(veh) and veh:GetNWEntity("AGPHatak")
		return IsValid(ship) and ship or nil
	end
	hook.Add("Think", "AGP.HatakCameraKey", function()
		if (not pilotShip()) then return end
		local down = input.IsKeyDown(KEY_V) and not vgui.GetKeyboardFocus() and not gui.IsGameUIVisible()
		if (down and not lastV) then mode = mode % MODES + 1 end
		lastV = down
	end)
	concommand.Add("agp_hatak_camera", function() mode = mode % MODES + 1 end)   -- same as V, for own key binds
	-- AGP: every Ha'tak window is the shared ship-menu window (AGP.ShipMenuUI.MakeWindow in
	-- lua/autorun/agp_destiny_menu.lua): dragged at its top, resized at its edges and corners, place
	-- and size kept, the keyboard stays with the game (flying, walking; typing only in a text box). Key 1 swaps the
	-- mouse between the open windows and the ship; they stay open (X or Esc closes them). A refresh's answer never
	-- opens a closed window again.
	local HKW = { wins = {}, swapT = 0 }
	AGP.HatakWindows = HKW   --
	net.Receive("AGP_HatakWinGone", function() for f in pairs(table.Copy(HKW.wins)) do if (IsValid(f)) then f:Close() end end end)
	function HKW.Any()
		for f in pairs(HKW.wins) do
			if (not IsValid(f)) then HKW.wins[f] = nil elseif (f:IsVisible()) then return true end
		end
		return false
	end
	function HKW.MouseOn()
		for f in pairs(HKW.wins) do if (IsValid(f) and f:IsVisible() and f:IsMouseInputEnabled()) then return true end end
		return false
	end
	function HKW.SwapMouse()
		local on = not HKW.MouseOn()
		for f in pairs(HKW.wins) do
			if (IsValid(f)) then f:SetMouseInputEnabled(on); if (not on) then f:SetKeyboardInputEnabled(false) end end
		end
		HKW.swapT = CurTime()
		surface.PlaySound("buttons/lightswitch2.wav")
	end
	-- the server opens a window that is open already (E at its console, key 1): the mouse goes back to it - unless that key 1
	-- just swapped the mouse to the ship
	function HKW.Opened(fr)
		if (IsValid(fr) and CurTime() - HKW.swapT > 1) then fr:SetMouseInputEnabled(true); fr:MoveToFront() end
	end
	-- key 1 in a seat (helm or gunner): the master menu, sent to the server (it checks the seat; PlayerButtonDown there too).
	-- Any seat: the hull may not be sent to a client sitting in the interior, so this does not ask pilotShip().
	-- While a Ha'tak window is open (seated or walking), 1 swaps the mouse between the windows and the game.
	local last1 = false
	hook.Add("Think", "AGP.HatakMenuKey", function()
		local ply = LocalPlayer()
		if (not IsValid(ply)) then return end
		local open = HKW.Any()
		if (not open and not (ply:InVehicle() or IsValid(ply:GetNWEntity("AGPGunShip")))) then last1 = false return end
		local down = input.IsKeyDown(KEY_1) and not IsValid(vgui.GetKeyboardFocus()) and not gui.IsGameUIVisible() and not ply:IsTyping()
		if (down and not last1) then
			if (open) then HKW.SwapMouse()
			elseif (not vgui.CursorVisible()) then net.Start("AGP_HatakMenuKey"); net.SendToServer() end
		end
		last1 = down
	end)
	-- (weapon slot 1 does nothing while key 1 belongs to an open Ha'tak window)
	hook.Add("PlayerBindPress", "AGP.HatakMenuKey", function(ply, bind)
		if (bind == "slot1" and HKW.Any()) then return true end
	end)
	hook.Add("PlayerBindPress", "AGP.HatakCameraZoom", function(ply, bind, pressed)
		if (mode ~= 2 or not pilotShip()) then return end
		if (bind == "invprev") then dist = math.max(3000, dist - 600) return true end
		if (bind == "invnext") then dist = math.min(25000, dist + 600) return true end
	end)
	hook.Add("CalcView", "AGP.HatakCamera", function(ply, pos, ang, fov)
		local ship = pilotShip()
		if (not ship or mode == 3) then return end
		-- AGP: the throne and the pilot chair stand in the interior, a separate room that never turns, so the view angle
		-- is in the room's frame. Turned into the hull's frame (room +X = the ship's front, FrontYaw), the camera
		-- looks where the ship flies and turns with it; before, it always faced one map direction and W looked like
		-- flying backwards whenever the ship faced the other way
		local room = ship:GetNWEntity("AGPInterior")   -- the seats stand frozen in it (not parented); no interior: seats on the hull
		if (IsValid(room) and room ~= ship) then
			local _, la = WorldToLocal(Vector(0, 0, 0), ang, room:GetPos(), room:GetAngles())
			local _, ha = LocalToWorld(Vector(0, 0, 0), la, Vector(0, 0, 0), Angle(0, ship.FrontYaw or 180, 0))
			ang = ship:LocalToWorldAngles(ha)
		end
		if (mode == 1) then
			return { origin = ship:LocalToWorld(Vector(-3200, 0, 150)), angles = ang, fov = fov, drawviewer = true }   -- the front tip (hangar side)
		end
		local c = ship:WorldSpaceCenter()
		local tr = util.TraceLine({ start = c, endpos = c - ang:Forward() * dist + ship:GetUp() * dist * 0.3, filter = function(e) return false end, mask = MASK_SOLID_BRUSHONLY })
		return { origin = tr.HitPos + ang:Forward() * 40, angles = ang, fov = fov, drawviewer = true }
	end)

	-- ===== weapons console, radar and gunner view (Goa'uld look: gold on black, angled corners, glyph ring) =====
	local GOLD, GOLD2, DARK = Color(230, 182, 74), Color(140, 100, 36), Color(10, 8, 4, 245)
	local KIND = { player = Color(235, 75, 55), npc = Color(240, 210, 70), ship = Color(95, 165, 255), crew = Color(90, 220, 120) }
	local GLYPHS = "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789@#"
	surface.CreateFont("AGPHatakGlyph", { extended = true, font = "AGP Glyphs SG1", size = 16, weight = 400, antialias = true })
	surface.CreateFont("AGPHatakTitle", { extended = true, font = "Roboto", size = 26, weight = 800 })
	surface.CreateFont("AGPHatakText", { extended = true, font = "Roboto", size = 15, weight = 600 })
	surface.CreateFont("AGPHatakSmall", { extended = true, font = "Roboto", size = 13, weight = 500 })
	local function dist(u, short) return AGP and AGP.Units and AGP.Units.Distance and AGP.Units.Distance(u, short) or (math.Round(u * 0.0254) .. (short and "" or " m")) end
	local function unitName() return AGP and AGP.Units and AGP.Units.DistanceName and AGP.Units.DistanceName() or "m" end

	-- panel with cut corners (the Ha'tak's angled shapes)
	local function plate(x, y, w, h, cut, fill, line)
		local p = { { x = x + cut, y = y }, { x = x + w - cut, y = y }, { x = x + w, y = y + cut }, { x = x + w, y = y + h - cut },
			{ x = x + w - cut, y = y + h }, { x = x + cut, y = y + h }, { x = x, y = y + h - cut }, { x = x, y = y + cut } }
		draw.NoTexture(); surface.SetDrawColor(fill); surface.DrawPoly(p)
		surface.SetDrawColor(line)
		for i = 1, #p do local a, b = p[i], p[i % #p + 1]; surface.DrawLine(a.x, a.y, b.x, b.y) end
	end
	-- the small Ha'tak windows (hyperspace targets, rings) in the same Goa'uld look: gold on black, angled corners
	local function goauldWindow(fr)
		fr.Paint = function(_, w, h) plate(1, 1, w - 2, h - 2, 14, DARK, GOLD2) end
		if (IsValid(fr.lblTitle)) then fr.lblTitle:SetTextColor(GOLD); fr.lblTitle:SetFont("AGPHatakText") end
		if (IsValid(fr.btnMaxim)) then fr.btnMaxim:SetVisible(false) end
		if (IsValid(fr.btnMinim)) then fr.btnMinim:SetVisible(false) end
		if (IsValid(fr.btnClose)) then
			fr.btnClose.Paint = function(_, w, h) plate(0, 2, w, h - 4, 5, Color(40, 30, 12), GOLD); draw.SimpleText("X", "AGPHatakText", w / 2, h / 2, GOLD, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER) end
		end
	end
	local function goauldButton(b)
		b:SetFont("AGPHatakText")
		b.Paint = function(self2, bw, bh)
			local off = not self2:IsEnabled()
			plate(0, 0, bw, bh, 7, off and Color(20, 16, 8) or (self2:IsHovered() and Color(60, 45, 18) or Color(32, 25, 10)), off and GOLD2 or GOLD)
			self2:SetTextColor(off and GOLD2 or (self2:IsHovered() and Color(255, 235, 180) or GOLD))
		end
	end
	local function goauldList(list)
		list.Paint = function(_, w, h) draw.RoundedBox(0, 0, 0, w, h, Color(0, 0, 0)); surface.SetDrawColor(GOLD2); surface.DrawOutlinedRect(0, 0, w, h, 1) end
		for _, c in ipairs(list.Columns or {}) do
			if (IsValid(c.Header)) then c.Header:SetTextColor(GOLD); c.Header.Paint = function(_, w, h) draw.RoundedBox(0, 0, 0, w, h, Color(40, 30, 12)) end end
		end
	end
	-- AGP: a selected row's text turns light gold: red, blue and the dim gold were unreadable on the brown selection
	local function goauldLineText(ln)
		local sel = ln:IsSelected() and true or false
		if (ln.AGPSel == sel) then return end
		ln.AGPSel = sel
		for _, c in ipairs(ln.Columns) do
			c.AGPCol = c.AGPCol or c:GetTextColor()
			c:SetTextColor(sel and Color(255, 235, 180) or c.AGPCol)
		end
	end
	local function goauldLine(line, col)
		for _, c in ipairs(line.Columns) do c:SetTextColor(col) end
		line.Paint = function(ln, w, h)
			if (ln:IsSelected()) then draw.RoundedBox(0, 0, 0, w, h, Color(110, 80, 26)) elseif (ln:IsHovered()) then draw.RoundedBox(0, 0, 0, w, h, Color(45, 34, 14)) end
			goauldLineText(ln)
		end
	end
	local function goauldEntry(e)
		e:SetFont("AGPHatakText")
		e.Paint = function(s2, w, h)
			draw.RoundedBox(0, 0, 0, w, h, Color(0, 0, 0)); surface.SetDrawColor(s2:HasFocus() and GOLD or GOLD2); surface.DrawOutlinedRect(0, 0, w, h, 1)
			if (s2:GetText() == "" and not s2:HasFocus()) then draw.SimpleText(s2:GetPlaceholderText() or "", "AGPHatakText", 5, h / 2, GOLD2, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
			else s2:DrawTextEntryText(GOLD, Color(130, 95, 30), GOLD) end
		end
	end

	-- ===== the windows: the shared ship-menu window (movable, resizable, playable; see HKW above) =====
	local function textW(t, font) surface.SetFont(font) return (surface.GetTextSize(t)) end
	-- the server sends a deck's English name: shown in the player's language
	local DECKS = { ["Hangar deck"] = "agp_hk_dk_hangar", ["Gate room"] = "agp_hk_dk_gate", ["Command deck"] = "agp_hk_dk_command", ["Engineering"] = "agp_hk_dk_engineering",
		["Bridge (pel'tak)"] = "agp_hk_dk_bridge", ["Hangar"] = "agp_hk_dn_hangar" }
	local function deckName(n) return DECKS[n] and AGP.L(DECKS[n], n) or n end
	local function wrapLines(t, font, w)
		surface.SetFont(font)
		local lines, cur = {}, ""
		for gap, word in string.gmatch(t or "", "(%s*)(%S+)") do   -- (a wider gap between two values stays)
			local try = (cur == "") and word or (cur .. (#gap > 1 and gap or " ") .. word)
			if (cur ~= "" and surface.GetTextSize(try) > w) then lines[#lines + 1] = cur; cur = word else cur = try end
		end
		lines[#lines + 1] = cur
		return lines
	end
	-- a text wrapped to its width; :Place(x, y, w) puts it there and returns its height
	local function wrapLabel(parent, font, col)
		local p = vgui.Create("DPanel", parent)
		p.AGPFont, p.AGPCol, p.AGPText = font, col, ""
		p:SetMouseInputEnabled(false)
		p.Paint = function(s2, w)
			local lh = draw.GetFontHeight(s2.AGPFont) + 1
			for i, l in ipairs(wrapLines(s2.AGPText, s2.AGPFont, w)) do draw.SimpleText(l, s2.AGPFont, 0, (i - 1) * lh, s2.AGPCol) end
		end
		p.Place = function(s2, x, y, w)
			s2:SetPos(x, y); s2:SetSize(w, #wrapLines(s2.AGPText, s2.AGPFont, w) * (draw.GetFontHeight(s2.AGPFont) + 1) + 2)
			return s2:GetTall()
		end
		return p
	end
	-- the decorative glyph line after a title, cut off before xMax (it never runs under the texts on the right)
	local function glyphText(pnl, txt, x, y, xMax)
		if (xMax - x < 24) then return end
		local sx = pnl:LocalToScreen(x, 0)
		local ex = pnl:LocalToScreen(xMax, 0)
		render.SetScissorRect(sx, 0, ex, ScrH(), true)
		draw.SimpleText(txt, "AGPHatakGlyph", x, y, GOLD2)
		render.SetScissorRect(0, 0, 0, 0, false)
	end
	-- "[1] mouse to the ship / to the menu" (only when it fits in the room left for it)
	local function mouseHint(fr, x, y, room)
		if (not (AGP.ShipMenuUI and AGP.ShipMenuUI.MakeWindow)) then return end
		local on = fr:IsMouseInputEnabled()
		local t = on and AGP.L("agp_dstm_mouse_ship", "[1] mouse to the ship") or AGP.L("agp_dstm_mouse_menu", "[1] mouse to the menu")
		if (room and textW(t, "AGPHatakSmall") > room) then return end
		draw.SimpleText(t, "AGPHatakSmall", x, y, on and GOLD2 or Color(150, 230, 150), TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
	end
	-- a scrolling body: its content (cvs) gets the height it needs; taller than the room, it scrolls
	local function hkScroll(parent)
		local sc = vgui.Create("DScrollPanel", parent)
		local vb = sc:GetVBar()
		if (vb.SetHideButtons) then vb:SetHideButtons(true) end
		vb:SetWide(12)
		vb.Paint = function(_, w, h) draw.RoundedBox(0, 3, 0, w - 6, h, Color(30, 22, 8)) end
		if (IsValid(vb.btnGrip)) then vb.btnGrip.Paint = function(_, w, h) draw.RoundedBox(2, 2, 0, w - 4, h, GOLD2) end end
		local cvs = sc:Add("DPanel")
		cvs.Paint = nil
		sc.AGPCvs = cvs
		return sc, cvs
	end
	-- place the body and lay its content out: lay(cvs, W, H) places everything for the width W (H: the room) and returns
	-- the height it needs; more than the room: laid out again one scroll bar narrower
	local function hkFlow(sc, x, y, w, h, lay)
		sc:SetPos(x, y); sc:SetSize(w, h)
		local cvs = sc.AGPCvs
		local cw = w
		local need = lay(cvs, cw, h)
		if (need > h + 1) then cw = w - sc:GetVBar():GetWide() - 2; need = lay(cvs, cw, h) end
		cvs:SetPos(0, 0); cvs:SetSize(cw, math.max(1, need))
		sc:InvalidateLayout(true)
	end
	-- make fr a Ha'tak window: the shared playable window (without it: the old fixed pop-up). layout(fr) places the content
	-- for the frame's size (at once and after every resize); fr.AGPThink: the window's own Think
	local function hkWindow(fr, key, minW, minH, head, layout)
		local base = vgui.GetControlTable("DFrame")
		local UI = AGP.ShipMenuUI
		local shared = UI and UI.MakeWindow
		fr.Think = function(self2)
			if (not shared) then base.Think(self2) end
			if (self2.AGPThink) then self2:AGPThink() end
			if (input.IsKeyDown(KEY_ESCAPE) and not IsValid(vgui.GetKeyboardFocus())) then self2:Close() end
		end
		HKW.wins[fr] = true
		local close = fr.OnClose
		fr.OnClose = function(self2) HKW.wins[self2] = nil; if (close) then close(self2) end end
		if (shared) then
			UI.MakeWindow(fr, key, math.min(minW, ScrW() - 20), math.min(minH, ScrH() - 20), head, layout)
		else
			fr:Center(); fr:MakePopup()
			layout(fr)
		end
		return fr
	end

	-- hyperspace menu (pilot presses R)
	local JUMP = {}
	net.Receive("AGP_HatakJumpMenu", function()
		local ship = net.ReadEntity()
		local n = net.ReadUInt(10)
		local t = {}
		for i = 1, n do t[i] = { net.ReadString(), net.ReadBool() } end
		if (IsValid(JUMP.frame)) then JUMP.frame:Close() end   -- (one window: R again lists the targets anew)
		local fr = vgui.Create("DFrame")
		JUMP.frame = fr
		local title = AGP.L("agp_ui_hyperspace", "Hyperspace")
		fr:SetTitle(title)
		fr:SetSize(380, 520)
		goauldWindow(fr)
		fr.PaintOver = function(self2, w) mouseHint(self2, w - 40, 12, w - 40 - textW(title, "AGPHatakText") - 30) end
		local list = vgui.Create("DListView", fr)
		list:AddColumn(AGP.L("agp_ui_target", "Target"))
		goauldList(list)
		for i, v in ipairs(t) do
			local name = v[1]   -- (the server names them in English: "Mark 1", "Gate ...", "Player ...")
			local kind, rest = name:match("^(%a+) (.+)$")
			if (kind == "Mark") then name = AGP.L("agp_hk_t_mark", "Mark %s", rest)
			elseif (kind == "Gate") then name = AGP.L("agp_hk_gate", "Gate") .. " " .. rest
			elseif (kind == "Player") then name = AGP.L("agp_hk_t_player", "Player %s", rest) end
			local line = list:AddLine(name .. (v[2] and "" or "   " .. AGP.L("agp_ui_empty", "(empty)")))
			line.Index = i; line.Usable = v[2]
			goauldLine(line, v[2] and GOLD or GOLD2)   -- empty marks dimmed
		end
		list.OnRowSelected = function() end
		local jump = vgui.Create("DButton", fr)
		jump:SetText(AGP.L("agp_ui_jump_target", "Jump to the selected target")); goauldButton(jump)
		jump.DoClick = function()
			local _, line = list:GetSelectedLine()
			if (not line or not line.Usable) then return end
			net.Start("AGP_HatakJumpGo"); net.WriteEntity(ship); net.WriteString("target"); net.WriteUInt(line.Index, 10); net.SendToServer()
			fr:Close()
		end
		local saves, saveW = {}, 0
		for i = 1, 3 do
			local b = vgui.Create("DButton", fr)
			local txt = AGP.L("agp_ui_save_mark", "Save mark %d here", i)
			b:SetText(txt); goauldButton(b)
			saveW = math.max(saveW, textW(txt, "AGPHatakText"))
			b.DoClick = function() net.Start("AGP_HatakJumpGo"); net.WriteEntity(ship); net.WriteString("save"); net.WriteUInt(i, 2); net.SendToServer(); fr:Close() end
			saves[i] = b
		end
		local coord = vgui.Create("DTextEntry", fr)
		coord:SetPlaceholderText("x y z"); goauldEntry(coord)
		local cb = vgui.Create("DButton", fr)
		local cbTxt = AGP.L("agp_ui_jump_xyz", "Jump to x y z")
		cb:SetText(cbTxt); goauldButton(cb)
		local cbW = math.max(158, textW(cbTxt, "AGPHatakText") + 20)   -- (room for "Springen nach x y z")
		cb.DoClick = function()
			local x, y, z = (coord:GetValue() or ""):match("(-?[%d%.]+)[%s,;]+(-?[%d%.]+)[%s,;]+(-?[%d%.]+)")
			if (not x) then return end
			net.Start("AGP_HatakJumpGo"); net.WriteEntity(ship); net.WriteString("coord"); net.WriteVector(Vector(tonumber(x), tonumber(y), tonumber(z))); net.SendToServer()
			fr:Close()
		end
		local hint = wrapLabel(fr, "AGPHatakSmall", GOLD2)
		hint.AGPText = AGP.L("agp_ui_jump_arrive", "The ship arrives above the target. If that space is taken, it looks for free space nearby.")
		-- from the bottom up: the hint, x y z, the marks, the jump button; the list takes the rest
		local function layout(self2)
			local w, h = self2:GetSize()
			local hy = h - 8 - hint:Place(10, 0, w - 20)
			hint:SetPos(10, hy)
			local cy = hy - 6 - 26
			coord:SetPos(10, cy); coord:SetSize(w - 26 - cbW, 26)
			cb:SetPos(w - 10 - cbW, cy); cb:SetSize(cbW, 26)
			local sy = cy - 8 - 26
			local sw = math.floor((w - 32) / 3)
			for i, b in ipairs(saves) do b:SetPos(10 + (i - 1) * (sw + 6), sy); b:SetSize(sw, 26) end
			local jy = sy - 6 - 30
			jump:SetPos(10, jy); jump:SetSize(w - 20, 30)
			list:SetPos(10, 30); list:SetSize(w - 20, math.max(40, jy - 36))
		end
		local minW = math.max(380, 3 * (saveW + 14) + 32, cbW + 140)
		hkWindow(fr, "agp_hk_jump", minW, 30 + 100 + 108 + hint:Place(10, 0, minW - 20) + 8, 24, layout)
	end)

	local RING = {}
	net.Receive("AGP_HatakRingMenu", function()
		local panel = net.ReadEntity()
		local here = net.ReadUInt(4)
		local n = net.ReadUInt(4)
		local decks = {}
		for i = 1, n do decks[i] = { net.ReadString(), net.ReadString() } end
		if (IsValid(RING.frame)) then RING.frame:Close() end   -- (one window)
		local fr = vgui.Create("DFrame")
		RING.frame = fr
		local title = AGP.L("agp_ui_rings", "Rings")
		fr:SetTitle(title)
		fr:SetSize(300, math.min(ScrH() - 40, 40 + (n + 2) * 34))
		goauldWindow(fr)
		fr.PaintOver = function(self2, w) mouseHint(self2, w - 40, 12, w - 40 - textW(title, "AGPHatakText") - 30) end
		local sc, cvs = hkScroll(fr)
		local btns, maxW = {}, 0
		local function btn(text, choice, disabled)
			local b = vgui.Create("DButton", cvs)
			b:SetText(text)
			if (disabled) then b:SetEnabled(false) end
			goauldButton(b)
			b.DoClick = function()
				net.Start("AGP_HatakRingGo"); net.WriteEntity(panel); net.WriteInt(choice, 8); net.SendToServer()
				fr:Close()
			end
			btns[#btns + 1] = b
			maxW = math.max(maxW, textW(text, "AGPHatakText"))
		end
		for i, d in ipairs(decks) do
			btn(deckName(d[1]) .. (d[2] ~= "" and ("   [" .. d[2] .. "]") or "") .. (i == here and ("   " .. AGP.L("agp_hk_here", "(here)")) or ""), i, i == here)
		end
		btn(AGP.L("agp_hk_nearest_ring", "Nearest ring outside the ship"), 0)
		btn(AGP.L("agp_hk_glyph_pad", "Goa'uld glyph pad"), -1)
		local function layout(self2)
			local w, h = self2:GetSize()
			hkFlow(sc, 10, 30, w - 20, h - 38, function(_, wd)
				for i, b in ipairs(btns) do b:SetPos(0, (i - 1) * 34); b:SetSize(wd, 30) end
				return #btns * 34 - 4
			end)
		end
		hkWindow(fr, "agp_hk_rings", math.max(260, maxW + 50), 30 + 2 * 34 + 8, 24, layout)
	end)

	local W = {}   -- the weapons console / radar state (W.state: the last radar data from the server)
	local function marker(kind, x, y, s, col)
		draw.NoTexture(); surface.SetDrawColor(col)
		if (kind == "player") then surface.DrawPoly({ { x = x, y = y - s }, { x = x + s, y = y }, { x = x, y = y + s }, { x = x - s, y = y } })   -- diamond
		elseif (kind == "ship") then surface.DrawPoly({ { x = x, y = y - s }, { x = x + s, y = y + s }, { x = x - s, y = y + s } })               -- triangle
		else draw.RoundedBox(s, x - s, y - s, s * 2, s * 2, col) end                                                                           -- circle
	end

	-- ===== the map behind the radar: the floor seen from above, turned with the ship ===== A grid of
	-- brush-only traces straight down (MAPN x MAPN cells over 1.3 x the radar range, from under the ceiling above the
	-- ship), a few per frame (at most ~0.8 ms), then drawn row by row into a render target - two of them, the old
	-- picture stays until the new one is done. The disc picks its part by texture coordinates, so turning costs nothing.
	-- A new scan only after the ship has moved a quarter of the range, a new drawing after it climbed or sank 400 units;
	-- nothing while no radar is on screen. Colours: ground below (darker the deeper), ground as high as the ship or higher
	-- (orange: it would hit), walls / outside the map, water; thin gold lines where the floor steps. Space maps: no floor
	-- (or only sky) - the disc stays black, only the map's walls show.
	local MAPN, MAPPX = 80, 8
	local MAP = { rt = {}, mat = {} }
	AGP.HatakRadarMap = MAP   --
	local MAPMASK = bit.bor(MASK_SOLID_BRUSHONLY, CONTENTS_WATER, CONTENTS_SLIME)
	local WETMASK = bit.bor(CONTENTS_WATER, CONTENTS_SLIME)
	local function mapTarget(k)
		if (not MAP.rt[k]) then
			MAP.rt[k] = GetRenderTargetEx("agp_hatak_radarmap" .. k, MAPN * MAPPX, MAPN * MAPPX, RT_SIZE_LITERAL, MATERIAL_RT_DEPTH_NONE, bit.bor(4, 8), 0, IMAGE_FORMAT_RGBA8888)   -- (clamp s / t: no wrap-around at the edge)
			MAP.mat[k] = CreateMaterial("agp_hatak_radarmap_mat" .. k, "UnlitGeneric", { ["$basetexture"] = MAP.rt[k]:GetName(), ["$vertexcolor"] = 1, ["$vertexalpha"] = 1 })
		end
		return MAP.rt[k], MAP.mat[k]
	end
	local function mapStart(st, f)
		local pos = st.pos
		local up = util.TraceLine({ start = pos, endpos = pos + Vector(0, 0, 32768), mask = MASK_SOLID_BRUSHONLY })
		local top = up.StartSolid and pos.z or math.min(up.HitPos.z - 8, 16000)
		MAP.job = { ship = st.ship, c = Vector(pos.x, pos.y, 0), half = st.range * 1.3, top = top, bottom = math.max(pos.z - 32768, -16384),
			k = 0, h = {}, kind = {}, ms = 0, frames = 0 }
		if (f) then MAP.job.k, MAP.job.c, MAP.job.half, MAP.job.top, MAP.job.h, MAP.job.kind, MAP.job.ms = MAPN * MAPN, f.c, f.half, f.top, f.h, f.kind, 0 end   -- (only drawn anew)
	end
	local trOut, trIn = {}, { mask = MAPMASK }
	trIn.output = trOut
	local function mapTrace(j, budget)
		local n, cell, t0 = MAPN, j.half * 2 / MAPN, SysTime()
		while (j.k < n * n) do
			local x, y = j.c.x - j.half + (j.k % n + 0.5) * cell, j.c.y - j.half + (math.floor(j.k / n) + 0.5) * cell
			trIn.start = Vector(x, y, j.top); trIn.endpos = Vector(x, y, j.bottom)
			util.TraceLine(trIn)
			local kd, h = 0, 0   -- 0 nothing (or sky), 1 ground, 2 solid (wall, outside the map), 3 water
			if (trOut.StartSolid) then kd, h = 2, j.top
			elseif (trOut.Hit and not trOut.HitSky) then
				h = trOut.HitPos.z
				kd = bit.band(trOut.Contents or 0, WETMASK) ~= 0 and 3 or 1
			end
			j.k = j.k + 1
			j.kind[j.k], j.h[j.k] = kd, h
			if (SysTime() - t0 > budget) then break end
		end
		j.ms = j.ms + (SysTime() - t0) * 1000
	end
	local function mapColor(j, a)
		local kd = j.kind[a]
		if (kd == 0) then return 0, 0, 0 end
		if (kd == 2) then return 52, 40, 18 end
		if (kd == 3) then return 16, 38, 60 end
		local rel = j.h[a] - j.z
		if (rel > -150) then return 150, 78, 28 end
		local f = math.floor(math.Clamp(-rel / 8000, 0, 1) * 6) / 6   -- (6 shades: long runs, few rectangles)
		return math.floor(Lerp(f, 96, 30)), math.floor(Lerp(f, 72, 23)), math.floor(Lerp(f, 28, 9))
	end
	local function mapEdge(j, a, b2)
		local ka, kb = j.kind[a], j.kind[b2]
		if (ka ~= kb) then return true end
		return (ka == 1 or ka == 3) and math.abs(j.h[a] - j.h[b2]) > 192
	end
	local function mapRow(j, r)
		local n, px = MAPN, MAPPX
		local y, base = r * px, r * n
		local run, cr, cg, cb = 0, mapColor(j, base + 1)
		for i = 1, n do   -- one rectangle per stretch of the same colour
			local nr, ng, nb
			if (i < n) then nr, ng, nb = mapColor(j, base + i + 1) end
			if (i == n or nr ~= cr or ng ~= cg or nb ~= cb) then
				if (cr + cg + cb > 0) then surface.SetDrawColor(cr, cg, cb, 255); surface.DrawRect(run * px, y, (i - run) * px, px) end
				run, cr, cg, cb = i, nr, ng, nb
			end
		end
		surface.SetDrawColor(185, 138, 52, 255)   -- steps: to the right and to the row above (drawn after both are filled)
		for i = 0, n - 1 do
			local a = base + i + 1
			if (i < n - 1 and mapEdge(j, a, a + 1)) then surface.DrawRect((i + 1) * px - 1, y, 2, px) end
			if (r > 0 and mapEdge(j, a, a - n)) then surface.DrawRect(i * px, y - 1, px, 2) end
		end
	end
	local function mapBake(j, budget)
		if (not j.slot) then j.slot, j.row = (MAP.front and MAP.front.slot == 1) and 2 or 1, 0 end
		local rt, mat = mapTarget(j.slot)
		local t0 = SysTime()
		render.PushRenderTarget(rt)
		if (j.row == 0) then render.Clear(0, 0, 0, 255, true, true) end
		cam.Start2D()
		while (j.row < MAPN) do
			mapRow(j, j.row)
			j.row = j.row + 1
			if (SysTime() - t0 > budget) then break end
		end
		cam.End2D()
		render.PopRenderTarget()
		j.ms = j.ms + (SysTime() - t0) * 1000
		if (j.row < MAPN) then return end
		local cells = { 0, 0, 0, 0 }
		for a = 1, MAPN * MAPN do cells[j.kind[a] + 1] = cells[j.kind[a] + 1] + 1 end
		MAP.front = { slot = j.slot, mat = mat, ship = j.ship, c = j.c, half = j.half, top = j.top, z = j.z, h = j.h, kind = j.kind }
		MAP.job = nil
		MAP.builds = (MAP.builds or 0) + 1
		MAP.last = { ms = j.ms, frames = j.frames, empty = cells[1], ground = cells[2], solid = cells[3], water = cells[4], retraced = not j.redraw }
	end
	-- the work, while a radar is on screen (fresh data: the pilot, the gunner or the open console get it)
	hook.Add("HUDPaint", "AGP.HatakRadarMap", function()
		local st = W.state
		if (not st or not st.pos or CurTime() - st.time > 1.5 or not IsValid(st.ship)) then return end
		local f, j = MAP.front, MAP.job
		if (j and j.ship ~= st.ship) then MAP.job, j = nil, nil end
		if (not j) then
			if (not f or f.ship ~= st.ship or math.abs(f.half - st.range * 1.3) > 1 or (st.pos.x - f.c.x) ^ 2 + (st.pos.y - f.c.y) ^ 2 > (st.range * 0.25) ^ 2) then
				mapStart(st)
			elseif (math.abs(st.pos.z - f.z) > 400) then
				mapStart(st, f); MAP.job.redraw = true
			else return end
			j = MAP.job
		end
		j.frames = j.frames + 1
		if (j.k < MAPN * MAPN) then mapTrace(j, 0.0008) return end
		j.z = j.z or st.pos.z
		mapBake(j, 0.0008)
	end)
	-- the map part under the disc: each rim point is turned into the world (ship's frame -> world) and from there into the
	-- picture (the same mapping as the contacts: the ship's front up, its left to the left)
	local mapPoly = {}
	local function drawMap(st, cx, cy, R)
		local m = MAP.front
		if (not m or m.ship ~= st.ship or not st.pos) then return end
		local yaw = math.rad(st.yaw or 0)
		local cs, sn, range, size = math.cos(yaw), math.sin(yaw), st.range or 15000, m.half * 2
		local ox, oy = st.pos.x - m.c.x + m.half, st.pos.y - m.c.y + m.half
		for k = 1, 48 do
			local a = (k - 1) / 48 * math.pi * 2
			local dx, dy = math.cos(a), math.sin(a)
			local lx, ly = -dy * range, -dx * range
			local v = mapPoly[k] or {}
			mapPoly[k] = v
			v.x, v.y = cx + dx * R, cy + dy * R
			v.u, v.v = (ox + lx * cs - ly * sn) / size, (oy + lx * sn + ly * cs) / size
		end
		surface.SetMaterial(m.mat); surface.SetDrawColor(255, 255, 255, 255)
		surface.DrawPoly(mapPoly)
		draw.NoTexture()
	end
	-- height of a contact (3D radar): a line up (above the ship) or down (below) with an arrow tip, length by the radar's
	-- own scale (clamped); the big console radar also writes the height
	local function heightText(z) return math.abs(z) < 100 and "0" or ((z > 0 and "+" or "-") .. dist(math.abs(z), true)) end
	local function drawHeight(t, px, py, s, R, range, big, col)
		local z = t.z or 0
		if (math.abs(z) < 100) then return end
		local d = z > 0 and -1 or 1   -- screen up = above
		local len = math.Clamp(math.abs(z) / range * R, 5, big and 28 or 16)
		local y0, y1 = py + d * (s + 1), py + d * (s + 1 + len)
		surface.SetDrawColor(col)
		surface.DrawLine(px, y0, px, y1)
		surface.DrawLine(px - 1, y0, px - 1, y1)
		local w = big and 4 or 3
		draw.NoTexture()
		if (d < 0) then surface.DrawPoly({ { x = px, y = y1 - w }, { x = px + w, y = y1 + 1 }, { x = px - w, y = y1 + 1 } })
		else surface.DrawPoly({ { x = px - w, y = y1 - 1 }, { x = px + w, y = y1 - 1 }, { x = px, y = y1 + w } }) end
		if (big) then draw.SimpleText(heightText(z), "AGPHatakSmall", px + 6, y1, col, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER) end
	end

	-- the radar disc: ship in the middle (pyramid, nose up), the map behind, targets around it
	local function drawRadar(st, cx, cy, R, big)
		draw.NoTexture()
		surface.SetDrawColor(0, 0, 0, 230)
		local disc = {}
		for k = 0, 47 do local a = k / 48 * math.pi * 2; disc[#disc + 1] = { x = cx + math.cos(a) * R, y = cy + math.sin(a) * R } end
		surface.DrawPoly(disc)
		if (not st.blind) then drawMap(st, cx, cy, R) end   -- (no sensors: no map, no sweep)
		for k = 1, 3 do surface.DrawCircle(cx, cy, R * k / 3, GOLD2.r, GOLD2.g, GOLD2.b, 140) end
		surface.DrawCircle(cx, cy, R, GOLD.r, GOLD.g, GOLD.b, 255)
		surface.SetDrawColor(GOLD2.r, GOLD2.g, GOLD2.b, 90)
		for k = 0, 5 do local a = k / 6 * math.pi * 2 + math.pi / 2; surface.DrawLine(cx, cy, cx + math.cos(a) * R, cy + math.sin(a) * R) end
		-- sweep with a fading trail
		local sw = (CurTime() * 1.6) % (math.pi * 2)
		for k = 0, st.blind and -1 or 14 do
			local a = sw - k * 0.035
			surface.SetDrawColor(GOLD.r, GOLD.g, GOLD.b, 170 * (1 - k / 15))
			surface.DrawLine(cx, cy, cx + math.cos(a) * R, cy + math.sin(a) * R)
		end
		if (big) then   -- glyph ring around the edge
			for k = 0, 35 do
				local a = k / 36 * math.pi * 2 - math.pi / 2
				draw.SimpleText(GLYPHS:sub(k % #GLYPHS + 1, k % #GLYPHS + 1), "AGPHatakGlyph", cx + math.cos(a) * (R + 12), cy + math.sin(a) * (R + 12), GOLD2, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
			end
		end
		if (st.blind) then draw.SimpleText(AGP.L("agp_hk_sys_sensors", "SENSORS") .. ": " .. AGP.L("agp_hk_offline", "OFFLINE"), big and "AGPHatakText" or "AGPHatakSmall", cx, cy + R * 0.5, Color(255, 140, 60), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER) end
		surface.SetDrawColor(GOLD)
		surface.DrawPoly({ { x = cx, y = cy - 10 }, { x = cx + 8, y = cy + 7 }, { x = cx - 8, y = cy + 7 } })   -- the ship
		local range = st.range or 15000
		for _, t in ipairs(st.list) do
			local px, py = cx - t.y / range * R, cy - t.x / range * R   -- ship's +X up, +Y left
			local col = t.crew and KIND.crew or KIND[t.kind] or GOLD
			if (t.atk and (CurTime() * 4) % 2 < 1) then col = Color(255, 255, 255) end
			drawHeight(t, px, py, big and 5 or 3, R, range, big, col)
			marker(t.kind, px, py, big and 5 or 3, col)
			if (t.id == st.target) then   -- target brackets
				surface.SetDrawColor(255, 255, 255)
				local b = big and 10 or 7
				for _, d in ipairs({ { -1, -1 }, { 1, -1 }, { 1, 1 }, { -1, 1 } }) do
					surface.DrawLine(px + d[1] * b, py + d[2] * b, px + d[1] * (b - 4), py + d[2] * b)
					surface.DrawLine(px + d[1] * b, py + d[2] * b, px + d[1] * b, py + d[2] * (b - 4))
				end
			end
		end
	end

	local function cmd(c, fn)
		if (not W.state or not IsValid(W.state.ship)) then return end
		net.Start("AGP_HatakWeaponsCmd"); net.WriteEntity(W.state.ship); net.WriteString(c)
		if (fn) then fn() end
		net.SendToServer()
	end
	net.Receive("AGP_HatakWeapons", function()
		local s = { ship = net.ReadEntity(), purpose = net.ReadUInt(2), mode = net.ReadUInt(2), hold = net.ReadBool(), target = net.ReadUInt(16), blind = net.ReadBool(),
			cool = net.ReadFloat(), range = net.ReadFloat(), list = {}, time = CurTime() }
		for i = 1, net.ReadUInt(8) do
			s.list[i] = { id = net.ReadUInt(16), name = net.ReadString(), kind = net.ReadString(), dist = net.ReadFloat(),
				x = net.ReadFloat(), y = net.ReadFloat(), z = net.ReadFloat(), atk = net.ReadBool(), crew = net.ReadBool() }
		end
		for _, t in ipairs(s.list) do t.ent = Entity(t.id) end
		s.pos, s.yaw = net.ReadVector(), net.ReadFloat()
		W.state = s
		if (s.purpose == 1) then return end   -- radar on the pilot's / gunner's screen only
		if (IsValid(W.frame)) then W.frame:Refresh(); if (s.purpose == 0) then HKW.Opened(W.frame) end return end
		if (s.purpose == 2) then return end   -- (the answer to a closed window's last refresh: closed stays closed)
		local fr = vgui.Create("DFrame")
		W.frame = fr
		fr:SetTitle(""); fr:SetSize(760, 500); fr:ShowCloseButton(false)
		fr.Paint = function(self2, w, h)
			plate(0, 0, w, h, 22, DARK, GOLD)
			plate(6, 6, w - 12, h - 12, 18, Color(0, 0, 0, 0), GOLD2)
			local tw = draw.SimpleText(AGP.L("agp_hk_weapons", "WEAPONS"), "AGPHatakTitle", 30, 14, GOLD)
			local st = W.state
			local rw, gw = 0, 0
			if (st) then
				rw = draw.SimpleText(st.cool > 0 and AGP.L("agp_hk_charging", "CHARGING") or AGP.L("agp_hk_ready", "READY"), "AGPHatakText", w - 70, 18, st.cool > 0 and Color(255, 140, 60) or Color(120, 230, 120), TEXT_ALIGN_RIGHT)
				gw = draw.SimpleText(AGP.L("agp_hk_range", "range %s", dist(st.range)), "AGPHatakSmall", 30, h - 26, GOLD2)
			end
			-- (the glyphs after the title, however long it is in the player's language, cut off before READY)
			glyphText(self2, AGP.L("agp_hk_staff_cannons", "STAFF CANNONS"), math.max(160, 30 + tw + 24), 20, w - 86 - rw)
			mouseHint(self2, w - 30, h - 19, w - 80 - gw)
		end
		local close = vgui.Create("DButton", fr)
		close:SetSize(30, 24); close:SetText("")
		close.Paint = function(_, w, h) plate(0, 0, w, h, 6, Color(40, 30, 12), GOLD); draw.SimpleText("X", "AGPHatakText", w / 2, h / 2, GOLD, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER) end
		close.DoClick = function() fr:Close() end
		local sc, cvs = hkScroll(fr)
		local radar = vgui.Create("DPanel", cvs)
		radar.Paint = function(_, w, h) if (W.state) then drawRadar(W.state, w / 2, h / 2, w / 2 - 26, true) end end
		local list = vgui.Create("DListView", cvs)
		list:SetMultiSelect(false); list:SetHeaderHeight(20)
		list:AddColumn(AGP.L("agp_ui_target", "Target")); list:AddColumn(AGP.L("agp_hk_type", "Type")):SetFixedWidth(50); list:AddColumn(unitName()):SetFixedWidth(52)
		list:AddColumn(AGP.L("agp_hk_height", "Height")):SetFixedWidth(62)
		list.Paint = function(_, w, h) draw.RoundedBox(0, 0, 0, w, h, Color(0, 0, 0)); surface.SetDrawColor(GOLD2); surface.DrawOutlinedRect(0, 0, w, h, 1) end
		for _, c in ipairs(list.Columns) do
			c.Header:SetTextColor(GOLD)
			c.Header.Paint = function(_, w, h) draw.RoundedBox(0, 0, 0, w, h, Color(40, 30, 12)) end
		end
		list.OnRowSelected = function(_, _, line)
			if (fr.Filling) then return end
			cmd("target", function() net.WriteUInt(line.Id, 16) end)
		end
		local function button(txt, fn)
			local b = vgui.Create("DButton", cvs)
			b:SetSize(94, 30); b:SetText(""); b.Label = txt
			b.Paint = function(self2, bw, bh)
				local on = self2.On and self2:On()
				plate(0, 0, bw, bh, 7, on and Color(130, 95, 30) or (self2:IsHovered() and Color(60, 45, 18) or Color(32, 25, 10)), GOLD)
				draw.SimpleText(self2.Label, "AGPHatakText", bw / 2, bh / 2, on and Color(255, 235, 180) or GOLD, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
			end
			b.DoClick = fn
			return b
		end
		local modes = {}
		for m, name in pairs({ [0] = AGP.L("agp_hk_mode_off", "OFF"), AGP.L("agp_hk_mode_defend", "DEFEND"), AGP.L("agp_hk_mode_auto", "AUTO") }) do
			local b = button(name, function() cmd("mode", function() net.WriteUInt(m, 2) end) end)
			b.On = function() return W.state and W.state.mode == m end
			modes[m] = b
		end
		local fire = button(AGP.L("agp_hk_fire", "FIRE"), function() cmd("fire") end)
		fire.On = function() return W.state and W.state.cool > 0 end
		local hold = button(AGP.L("agp_hk_keep_firing", "KEEP FIRING"), function() cmd("hold", function() net.WriteBool(not W.state.hold) end) end)
		hold.On = function() return W.state and W.state.hold end
		local manual = button(AGP.L("agp_hk_manual", "MANUAL (GUNNER)"), function() cmd("manual"); fr:Close() end)
		local info = wrapLabel(cvs, "AGPHatakSmall", GOLD2)
		info.AGPText = AGP.L("agp_ui_radar_legend", "Diamond: players, circle: NPCs, triangle: ships. Green: crew, blinking: shot at us. %s fires only at attackers, %s also at NPCs and strangers.", AGP.L("agp_hk_mode_defend", "DEFEND"), AGP.L("agp_hk_mode_auto", "AUTO"))
		-- the buttons and the legend of the right column (or under the radar), from y down; returns the height used
		local function controls(x, y, rw)
			local bw = math.floor((rw - 10) / 3)
			for m, b in pairs(modes) do b:SetPos(x + m * (bw + 5), y); b:SetSize(bw, 30) end
			local hw = math.floor((rw - 4) / 2)
			fire:SetPos(x, y + 38); fire:SetSize(hw, 30)
			hold:SetPos(x + rw - hw, y + 38); hold:SetSize(hw, 30)
			manual:SetPos(x, y + 76); manual:SetSize(rw, 30)
			return 114 + info:Place(x, y + 114, rw)
		end
		-- wide: the radar left, the list and the buttons right; narrow: one column under each other (it scrolls)
		local function lay(_, wd, hh)
			if (wd >= 560) then
				local rw = math.Clamp(math.floor(wd * 0.42), 292, 420)
				local cx = wd - rw
				local ctrlH = controls(cx, 0, rw)
				local lh = math.max(100, hh - 14 - ctrlH)
				list:SetPos(cx, 4); list:SetSize(rw, lh)
				controls(cx, 4 + lh + 10, rw)
				local side = math.max(200, math.min(cx - 16, hh))
				radar:SetPos(0, 0); radar:SetSize(side, side)
				return math.max(side, 4 + lh + 10 + ctrlH)
			end
			local side = math.min(wd, 380)
			radar:SetPos(math.floor((wd - side) / 2), 0); radar:SetSize(side, side)
			list:SetPos(0, side + 10); list:SetSize(wd, 150)
			return side + 170 + controls(0, side + 170, wd)
		end
		local function layout(self2)
			local w, h = self2:GetSize()
			close:SetPos(w - 50, 12)
			hkFlow(sc, 20, 52, w - 40, h - 86, lay)
		end
		function fr:Refresh()
			local st = W.state
			self.Filling = true
			list:Clear()
			for _, t in ipairs(st.list) do
				local line = list:AddLine(t.name, t.kind, dist(t.dist, true), heightText(t.z or 0))
				line.Ent, line.Id = t.ent, t.id
				local col = t.crew and KIND.crew or KIND[t.kind] or GOLD
				for _, c in ipairs(line.Columns) do c:SetTextColor(col) end   -- own colours: some skins draw list text white
				line.Paint = function(ln, w, h)
					if (ln:IsSelected()) then draw.RoundedBox(0, 0, 0, w, h, Color(110, 80, 26)) elseif (ln:IsHovered()) then draw.RoundedBox(0, 0, 0, w, h, Color(45, 34, 14)) end
					goauldLineText(ln) -- AGP: light text on the selection
				end
				if (t.id == st.target) then list:SelectItem(line) end
			end
			self.Filling = nil
		end
		fr:Refresh()
		hkWindow(fr, "agp_hk_weapons", 440, 380, 46, layout)
		timer.Create("AGP_HatakWeaponsRefresh", 1, 0, function()
			if (not IsValid(fr)) then timer.Remove("AGP_HatakWeaponsRefresh") return end
			cmd("refresh")
		end)
	end)

	-- pilot / gunner: small radar at the bottom right while the data is fresh
	local function gunShip() local s = LocalPlayer():GetNWEntity("AGPGunShip") return IsValid(s) and s or nil end
	hook.Add("HUDPaint", "AGP.HatakRadar", function()
		local st = W.state
		if (not st or CurTime() - st.time > 1.5 or not IsValid(st.ship)) then return end
		local veh = LocalPlayer():GetVehicle()
		local piloting = IsValid(veh) and veh:GetNWEntity("AGPHatak") == st.ship
		local gs = gunShip()
		if (not piloting and gs ~= st.ship) then return end
		local R = 110
		local cx, cy = ScrW() - R - 40, ScrH() - R - 60
		plate(cx - R - 18, cy - R - 30, R * 2 + 36, R * 2 + 52, 14, Color(10, 8, 4, 200), GOLD2)
		draw.SimpleText("RADAR  " .. dist(st.range), "AGPHatakSmall", cx - R - 6, cy - R - 26, GOLD)
		local hull, sh = st.ship:GetNWFloat("AGPHull", 1), st.ship:GetNWBool("AGPShieldOn") and st.ship:GetNWFloat("AGPShield", 0)
		draw.SimpleText(AGP.L("agp_hk_hull", "HULL %d %%", math.ceil(hull * 100)) .. (st.ship:GetNWBool("AGPCloaked") and ("   " .. AGP.L("agp_hk_cloaked", "CLOAKED")) or (sh and ("   " .. AGP.L("agp_hk_shield_pct", "SHIELD %d %%", sh)) or "")),
			"AGPHatakSmall", cx + R + 6, cy - R - 26, hull < 0.25 and Color(235, 70, 50) or GOLD, TEXT_ALIGN_RIGHT)
		drawRadar(st, cx, cy, R, false)
		if (gs) then   -- gunner: crosshair, cannon group, charge
			local x, y = ScrW() / 2, ScrH() / 2
			-- Goa'uld sight: a thin ring of short arcs, three gold pointers (pyramid shape) and a dot in the middle
			local spin = CurTime() * 0.4
			for k = 0, 11 do
				local a0, a1 = spin + k * math.pi / 6, spin + k * math.pi / 6 + math.pi / 10
				surface.SetDrawColor(GOLD.r, GOLD.g, GOLD.b, k % 2 == 0 and 230 or 90)
				surface.DrawLine(x + math.cos(a0) * 26, y + math.sin(a0) * 26, x + math.cos(a1) * 26, y + math.sin(a1) * 26)
			end
			draw.NoTexture()
			for k = 0, 2 do
				local a = -math.pi / 2 + k * 2 * math.pi / 3
				local cx2, cy2 = math.cos(a), math.sin(a)
				local px, py = -cy2, cx2
				surface.SetDrawColor(GOLD)
				surface.DrawPoly({ { x = x + cx2 * 12, y = y + cy2 * 12 }, { x = x + cx2 * 22 + px * 5, y = y + cy2 * 22 + py * 5 }, { x = x + cx2 * 22 - px * 5, y = y + cy2 * 22 - py * 5 } })
			end
			draw.RoundedBox(2, x - 2, y - 2, 4, 4, Color(255, 230, 160))
			local names = { AGP.L("agp_hk_g_c1", "RIGHT TOP"), AGP.L("agp_hk_g_c2", "FRONT TOP"), AGP.L("agp_hk_g_c3", "LEFT TOP"), AGP.L("agp_hk_g_c4", "RIGHT UNDERSIDE"), AGP.L("agp_hk_g_c5", "FRONT UNDERSIDE"), AGP.L("agp_hk_g_c6", "LEFT UNDERSIDE") }
			local g = LocalPlayer():GetNWInt("AGPGunGroup", 2)
			plate(x - 190, ScrH() - 120, 380, 64, 12, Color(10, 8, 4, 210), GOLD)
			draw.SimpleText(AGP.L("agp_hk_cannons", "CANNONS: %s", names[g] or "?"), "AGPHatakTitle", x, ScrH() - 106, GOLD, TEXT_ALIGN_CENTER)
			draw.SimpleText(AGP.L("agp_hk_gun_keys", "LMB fire   RMB zoom   R next cannons   1 ship menu   E leave"), "AGPHatakSmall", x, ScrH() - 76, GOLD2, TEXT_ALIGN_CENTER)
			local f = math.Clamp(1 - st.cool / 1.2, 0, 1)
			draw.RoundedBox(2, x - 60, y + 44, 120, 5, Color(40, 30, 12)); draw.RoundedBox(2, x - 60, y + 44, 120 * f, 5, f >= 1 and Color(120, 230, 120) or Color(255, 150, 60))
		end
	end)

	-- control crystal: insertion progress for the one at the slot
	hook.Add("HUDPaint", "AGP.HatakCrystal", function()
		local t = LocalPlayer():GetNWFloat("AGPCrystalInsert", 0)
		if (t <= CurTime()) then return end
		local f = 1 - (t - CurTime()) / 40
		local x, y = ScrW() / 2, ScrH() * 0.7
		plate(x - 200, y - 36, 400, 72, 12, Color(10, 8, 4, 220), GOLD)
		draw.SimpleText(AGP.L("agp_hk_inserting", "INSERTING CONTROL CRYSTAL - stay at the slot"), "AGPHatakText", x, y - 26, GOLD, TEXT_ALIGN_CENTER)
		draw.RoundedBox(3, x - 180, y + 4, 360, 14, Color(40, 30, 12))
		draw.RoundedBox(3, x - 180, y + 4, 360 * f, 14, Color(235, 70, 50))
		draw.SimpleText(math.ceil(t - CurTime()) .. " s", "AGPHatakSmall", x, y + 20, GOLD2, TEXT_ALIGN_CENTER)
	end)

	-- ===== engineering console: power monitor (core hub, system trays, spare rack, routing) =====
	local PW = {}
	local function groups() return { { "core", AGP.L("agp_hk_power_core", "POWER CORE") }, { "weapons", AGP.L("agp_hk_weapons", "WEAPONS") }, { "hyperdrive", AGP.L("agp_hk_hyperdrive", "HYPERDRIVE") }, { "engines", AGP.L("agp_hk_sublight", "SUBLIGHT ENGINES") }, { "shields", AGP.L("agp_hk_shields", "SHIELDS") }, { "spare", AGP.L("agp_hk_spare", "SPARE RACK") } } end
	local function powerCmd(c, fn)
		if (not PW.state or not IsValid(PW.state.ship)) then return end
		net.Start("AGP_HatakPowerCmd"); net.WriteEntity(PW.state.ship); net.WriteString(c)
		if (fn) then fn() end
		net.SendToServer()
	end
	local function powerCol(p) return p <= 0 and Color(235, 70, 50) or (p < 0.67 and Color(255, 160, 60) or Color(120, 230, 120)) end
	local function crystalIcon(x, y, k, t)   -- k: 0 empty, 1 good, 2 burnt
		local pts = { { x = x, y = y - 14 }, { x = x + 7, y = y }, { x = x, y = y + 14 }, { x = x - 7, y = y } }
		draw.NoTexture()
		if (k == 1) then surface.SetDrawColor(255, 190, 80); surface.DrawPoly(pts)
		elseif (k == 2) then surface.SetDrawColor(70, 60, 55); surface.DrawPoly(pts) end
		surface.SetDrawColor(GOLD2)
		for i = 1, 4 do local a, b = pts[i], pts[i % 4 + 1]; surface.DrawLine(a.x, a.y, b.x, b.y) end
		if (k == 2 and t > 0) then draw.SimpleText(math.ceil(t) .. "s", "AGPHatakSmall", x, y + 18, GOLD2, TEXT_ALIGN_CENTER) end
	end
	net.Receive("AGP_HatakPower", function()
		local s = { ship = net.ReadEntity(), route = net.ReadString(), core = net.ReadFloat(), hull = net.ReadFloat(), genOn = net.ReadUInt(4), genAll = net.ReadUInt(4), g = {} }
		s.arm, s.zpm = net.ReadUInt(2), net.ReadFloat()
		for _, gr in ipairs(groups()) do
			local slots = {}
			for i = 1, net.ReadUInt(4) do slots[i] = { net.ReadUInt(2), net.ReadFloat() } end
			s.g[gr[1]] = { slots = slots, power = net.ReadFloat() }
		end
		s.crew = net.ReadBool()
		local refresh = net.ReadBool()
		if (refresh and not IsValid(PW.frame)) then return end   -- (the answer to a closed window's last refresh: closed stays closed)
		PW.state = s
		if (IsValid(PW.frame)) then if (not refresh) then HKW.Opened(PW.frame) end return end
		local fr = vgui.Create("DFrame")
		PW.frame = fr
		fr:SetTitle(""); fr:SetSize(640, 560); fr:ShowCloseButton(false)
		fr.Paint = function(self2, w, h)
			plate(0, 0, w, h, 22, DARK, GOLD)
			plate(6, 6, w - 12, h - 12, 18, Color(0, 0, 0, 0), GOLD2)
			local tw = draw.SimpleText(AGP.L("agp_hk_engineering", "ENGINEERING"), "AGPHatakTitle", 30, 14, GOLD)   -- (the glyphs after the title, however long it is in the player's language)
			glyphText(self2, AGP.L("agp_hk_power", "POWER"), math.max(210, 30 + tw + 24), 20, w - 70)
			mouseHint(self2, w - 30, h - 19, w - 60)
		end
		local close = vgui.Create("DButton", fr)
		close:SetSize(30, 24); close:SetText("")
		close.Paint = function(_, w, h) plate(0, 0, w, h, 6, Color(40, 30, 12), GOLD); draw.SimpleText("X", "AGPHatakText", w / 2, h / 2, GOLD, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER) end
		close.DoClick = function() fr:Close() end
		local sc, cvs = hkScroll(fr)
		-- the hub's texts (generators, fourth arm, hull), wrapped to the hub column
		local function hubTexts(st)
			local armTxt = ({ [0] = AGP.L("agp_hk_arm_free", "free (a ZPM or one more crystal)"), AGP.L("agp_hk_arm_crystal", "crystal (+15 %)"), AGP.L("agp_hk_arm_burnt", "burnt crystal"), AGP.L("agp_hk_arm_zpm", "ZPM %d %% - power 130 %%", math.Round(st.zpm)) })[st.arm]
			return { { AGP.L("agp_hk_generators", "Naquadah generators: %d of %d running (+%d %%)", st.genOn, st.genAll, st.genOn * 15), "AGPHatakSmall", GOLD2 },
				{ AGP.L("agp_hk_fourth_arm", "Fourth arm: %s", armTxt), "AGPHatakSmall", st.arm == 3 and Color(120, 200, 255) or GOLD2 },
				{ AGP.L("agp_hk_hull", "HULL %d %%", math.ceil(st.hull * 100)), "AGPHatakText", powerCol(st.hull < 0.25 and 0 or (st.hull < 0.6 and 0.5 or 1)), 10 } }
		end
		local function hubTextsH(st, w)
			local h = 0
			for _, t in ipairs(hubTexts(st)) do h = h + (t[4] or 0) + #wrapLines(t[1], t[2], w) * (draw.GetFontHeight(t[2]) + 1) + 3 end
			return h
		end
		local LY = {}   -- where the drawn parts go (set by lay)
		cvs.Paint = function()
			local st = PW.state
			if (not st) then return end
			-- the hub: core power ring with its 3 crystals, generators below
			local cx, cy, R = LY.hx, LY.hy, 70
			surface.DrawCircle(cx, cy, R + 8, GOLD2.r, GOLD2.g, GOLD2.b, 255)
			local f = math.Clamp(st.core, 0, 1)
			for k = 0, math.floor(f * 60) do
				local a = k / 60 * math.pi * 2 - math.pi / 2
				local c = powerCol(st.core)
				surface.SetDrawColor(c.r, c.g, c.b, 220)
				surface.DrawLine(cx + math.cos(a) * (R - 6), cy + math.sin(a) * (R - 6), cx + math.cos(a) * R, cy + math.sin(a) * R)
			end
			draw.SimpleText(math.Round(st.core * 100) .. " %", "AGPHatakTitle", cx, cy - 4, powerCol(st.core), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
			draw.SimpleText(AGP.L("agp_hk_power_core", "POWER CORE"), "AGPHatakSmall", cx, cy + 20, GOLD2, TEXT_ALIGN_CENTER)
			local core = st.g.core.slots
			for i, sl in ipairs(core) do
				local a = (i - 1) / math.max(#core, 1) * math.pi * 2 - math.pi / 2
				crystalIcon(cx + math.cos(a) * (R + 30), cy + math.sin(a) * (R + 30), sl[1], sl[2])
			end
			local y = LY.ty
			for _, t in ipairs(hubTexts(st)) do
				y = y + (t[4] or 0)
				for _, l in ipairs(wrapLines(t[1], t[2], LY.tw)) do draw.SimpleText(l, t[2], LY.tx, y, t[3]); y = y + draw.GetFontHeight(t[2]) + 1 end
				y = y + 3
			end
			-- systems: crystals, power bar
			local x0, bx, bw = LY.sx, LY.sx + 110, LY.bw
			y = LY.sy
			for _, gr in ipairs(groups()) do
				if (gr[1] ~= "core") then
					local g = st.g[gr[1]]
					draw.SimpleText(gr[2], "AGPHatakText", x0, y, GOLD)
					for i, sl in ipairs(g.slots) do crystalIcon(x0 + 10 + (i - 1) * 26, y + 38, sl[1], sl[2]) end
					if (gr[1] ~= "spare") then
						local p = g.power
						draw.RoundedBox(2, bx, y + 30, bw, 14, Color(40, 30, 12))
						draw.RoundedBox(2, bx, y + 30, bw * math.Clamp(p / 1.3, 0, 1), 14, powerCol(p))
						surface.SetDrawColor(GOLD2); surface.DrawLine(bx + bw / 1.3, y + 26, bx + bw / 1.3, y + 48)   -- 100 % mark
						draw.SimpleText(p <= 0 and AGP.L("agp_hk_offline", "OFFLINE") or (math.Round(p * 100) .. " %"), "AGPHatakText", bx + bw + 10, y + 37, powerCol(p), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
					else
						draw.SimpleText(AGP.L("agp_hk_recharge_here", "burnt crystals recharge here"), "AGPHatakSmall", x0 + 130, y + 37, GOLD2, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
					end
					y = y + 72
				end
			end
		end
		local routes = { { "balanced", AGP.L("agp_hk_balanced", "BALANCED") }, { "weapons", AGP.L("agp_hk_weapons", "WEAPONS") }, { "hyperdrive", AGP.L("agp_hk_hyperdrive", "HYPERDRIVE") }, { "engines", AGP.L("agp_hk_engines", "ENGINES") }, { "shields", AGP.L("agp_hk_shields", "SHIELDS") } }
		local rbtns, rw0 = {}, 90
		for i, r in ipairs(routes) do
			local b = vgui.Create("DButton", cvs)
			b:SetText("")
			b.Paint = function(self2, bw, bh)
				local on = PW.state and PW.state.route == r[1]
				plate(0, 0, bw, bh, 7, on and Color(130, 95, 30) or (self2:IsHovered() and Color(60, 45, 18) or Color(32, 25, 10)), GOLD)
				draw.SimpleText(r[2], "AGPHatakText", bw / 2, bh / 2, on and Color(255, 235, 180) or GOLD, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
			end
			b.DoClick = function() powerCmd("route", function() net.WriteString(r[1]) end) end
			b.Label = r[2]
			rbtns[i] = b
			rw0 = math.max(rw0, textW(r[2], "AGPHatakText") + 16)
		end
		local info = wrapLabel(cvs, "AGPHatakSmall", GOLD2)
		info.AGPText = AGP.L("agp_ui_power_route", "Route power: the chosen system gets 130 %, the others 85 %. E on a crystal pulls it, E at a free slot puts it in. Hits on the hull burn crystals out - swap them for spares.")
		-- wide: the hub left, the systems right; narrow: the systems under the hub. Then the route buttons (as many in a row
		-- as fit) and the help line
		local function lay(_, wd)
			local two = wd >= 580
			LY.hx, LY.hy = 110, 122
			LY.tx, LY.ty, LY.tw = 10, 242, two and 250 or (wd - 20)
			local leftH = LY.ty + hubTextsH(PW.state, LY.tw) + 6
			if (two) then LY.sx, LY.sy = 270, 16 else LY.sx, LY.sy = 10, leftH + 10 end
			LY.bw = math.max(80, wd - LY.sx - 170)
			local y = math.max(two and leftH or 0, LY.sy + 4 * 72 + 52) + 16
			local per = math.Clamp(math.floor((wd + 5) / (rw0 + 5)), 1, #rbtns)
			local bw = math.floor((wd - (per - 1) * 5) / per)
			for i, b in ipairs(rbtns) do b:SetPos(((i - 1) % per) * (bw + 5), y + math.floor((i - 1) / per) * 36); b:SetSize(bw, 30) end
			y = y + math.ceil(#rbtns / per) * 36
			return y + info:Place(10, y, wd - 20) + 4
		end
		local function layout(self2)
			local w, h = self2:GetSize()
			close:SetPos(w - 50, 12)
			hkFlow(sc, 20, 48, w - 40, h - 82, lay)
		end
		hkWindow(fr, "agp_hk_power", 420, 320, 46, layout)
		timer.Create("AGP_HatakPowerRefresh", 1, 0, function()
			if (not IsValid(fr)) then timer.Remove("AGP_HatakPowerRefresh") return end
			powerCmd("refresh")
		end)
	end)
	-- ===== computer core consoles: ship log, address database, security, self-destruct =====
	local CC = {}
	local function compCmd(cmd, fn)
		local st = CC.state
		if (not st or not IsValid(st.ship)) then return end
		net.Start("AGP_HatakComputerCmd"); net.WriteEntity(st.ship); net.WriteString(st.kind); net.WriteString(cmd)
		if (fn) then fn() end
		net.SendToServer()
	end
	local function compButton(parent, txt, x, y, w, fn, on)
		local b = vgui.Create("DButton", parent)
		b:SetPos(x, y); b:SetSize(w, 30); b:SetText(""); b.Label = txt   --
		b.Paint = function(self2, bw, bh)
			local lit = on and on()
			plate(0, 0, bw, bh, 7, lit and Color(130, 95, 30) or (self2:IsHovered() and Color(60, 45, 18) or Color(32, 25, 10)), GOLD)
			draw.SimpleText(isfunction(txt) and txt() or txt, "AGPHatakText", bw / 2, bh / 2, lit and Color(255, 235, 180) or GOLD, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		end
		b.DoClick = fn
		return b
	end
	local function compList(parent, x, y, w, h, cols)
		local list = vgui.Create("DListView", parent)
		list:SetPos(x, y); list:SetSize(w, h); list:SetMultiSelect(false); list:SetHeaderHeight(20)
		for _, c in ipairs(cols) do local col = list:AddColumn(c[1]); if (c[2]) then col:SetFixedWidth(c[2]) end end
		list.Paint = function(_, lw, lh) draw.RoundedBox(0, 0, 0, lw, lh, Color(0, 0, 0)); surface.SetDrawColor(GOLD2); surface.DrawOutlinedRect(0, 0, lw, lh, 1) end
		for _, c in ipairs(list.Columns) do
			c.Header:SetTextColor(GOLD)
			c.Header.Paint = function(_, hw, hh) draw.RoundedBox(0, 0, 0, hw, hh, Color(40, 30, 12)) end
		end
		list.AddGold = function(self2, col, ...)
			local line = self2:AddLine(...)
			for _, c in ipairs(line.Columns) do c:SetTextColor(col or GOLD) end   -- own colours: some skins draw list text white
			line.Paint = function(ln, lw, lh)
				if (ln:IsSelected()) then draw.RoundedBox(0, 0, 0, lw, lh, Color(110, 80, 26)) elseif (ln:IsHovered()) then draw.RoundedBox(0, 0, 0, lw, lh, Color(45, 34, 14)) end
				goauldLineText(ln) -- AGP: light text on the selection
			end
			return line
		end
		return list
	end
	local function titles() return { ship_log = { AGP.L("agp_hk_ship_log", "SHIP LOG"), 640, 470 }, database = { AGP.L("agp_hk_addresses", "ADDRESSES"), 640, 470 }, security = { AGP.L("agp_hk_security", "SECURITY"), 560, 430 }, self_destruct = { AGP.L("agp_hk_self_destruct", "SELF-DESTRUCT"), 480, 300 },
		shields = { AGP.L("agp_hk_shields_cloak", "SHIELDS + CLOAK"), 480, 340 } } end   -- (made when a window opens: in the language of now)
	local function sysNames() return { AGP.L("agp_hk_sys_rings", "RING TRANSPORTERS"), AGP.L("agp_hk_sys_doors", "DOORS"), AGP.L("agp_hk_sys_sensors", "SENSORS"), AGP.L("agp_hk_sys_comms", "COMMUNICATION") } end

	net.Receive("AGP_HatakComputer", function()
		local s = { ship = net.ReadEntity(), kind = net.ReadString(), crew = net.ReadBool(), time = CurTime() }
		if (s.kind == "ship_log") then
			s.log = {}
			for i = 1, net.ReadUInt(8) do
				local l = { net.ReadString(), net.ReadString(), net.ReadString(), net.ReadString(), {} }
				for k = 1, net.ReadUInt(4) do l[5][k] = net.ReadString() end
				if (l[3] ~= "") then l.text = AGP_HatakText(l[3], l[4], l[5]) end   -- (in the player's language)
				s.log[i] = l
			end
		elseif (s.kind == "database") then
			s.own, s.busy, s.gates = net.ReadString(), net.ReadBool(), {}
			for i = 1, net.ReadUInt(8) do s.gates[i] = { name = net.ReadString(), adr = net.ReadString(), type = net.ReadString(), dist = net.ReadFloat() } end
		elseif (s.kind == "security") then
			s.alarm, s.lockdown, s.racks, s.aboard = net.ReadBool(), net.ReadBool(), {}, {}
			for i = 1, 4 do s.racks[i] = net.ReadUInt(2) end
			for i = 1, net.ReadUInt(8) do s.aboard[i] = { net.ReadString(), net.ReadBool() } end
		elseif (s.kind == "self_destruct") then
			s.at = net.ReadFloat()
		elseif (s.kind == "shields") then
			s.on, s.up, s.strength, s.power = net.ReadBool(), net.ReadBool(), net.ReadFloat(), net.ReadFloat()
			s.auto, s.cloaked, s.cloakAllowed = net.ReadBool(), net.ReadBool(), net.ReadBool()
		end
		local refresh = net.ReadBool()
		local old = CC.state
		if (IsValid(CC.frame) and old and old.kind == s.kind) then
			CC.state = s
			if (CC.frame.Refresh) then CC.frame:Refresh() end
			if (not refresh) then HKW.Opened(CC.frame) end
			return
		end
		if (refresh) then return end   -- (the answer to a closed window's last refresh: closed stays closed)
		CC.state = s
		if (IsValid(CC.frame)) then CC.frame:Close() end
		local T = titles()[s.kind]
		local fr = vgui.Create("DFrame")
		CC.frame = fr
		fr:SetTitle(""); fr:SetSize(T[2], T[3]); fr:ShowCloseButton(false)
		local glyphs = AGP.L("agp_hk_computer_core", "COMPUTER CORE")
		fr.Paint = function(self2, w, h)
			plate(0, 0, w, h, 22, DARK, GOLD)
			plate(6, 6, w - 12, h - 12, 18, Color(0, 0, 0, 0), GOLD2)
			local tw = draw.SimpleText(T[1], "AGPHatakTitle", 30, 14, GOLD)
			surface.SetFont("AGPHatakGlyph")
			glyphText(self2, glyphs, math.max(30 + tw + 24, w - 70 - surface.GetTextSize(glyphs)), 20, w - 70)
			local ro = 0
			if (not CC.state.crew) then ro = draw.SimpleText(AGP.L("agp_hk_read_only", "read only - crew commands this console"), "AGPHatakSmall", 30, h - 26, Color(235, 120, 80)) end
			mouseHint(self2, w - 30, h - 19, w - 80 - ro)
		end
		local xb = compButton(fr, "X", fr:GetWide() - 50, 12, 30, function() fr:Close() end)
		local sc, cvs = hkScroll(fr)
		local lay   -- lay(cvs, W, H): places the content, returns its height
		local LY = {}
		if (s.kind == "ship_log") then
			local list = compList(cvs, 0, 4, 100, 100, { { AGP.L("agp_hk_time", "Time"), 70 }, { AGP.L("agp_hk_event", "Event") } })
			lay = function(_, wd, hh)
				local lh = math.max(120, hh - 4)
				list:SetPos(0, 4); list:SetSize(wd, lh)
				return 4 + lh
			end
			function fr:Refresh()
				list:Clear()
				for _, l in ipairs(CC.state.log) do
					local m = l[2]:lower()
					local col = (m:find("alarm") or m:find("attacked") or m:find("stranger") or m:find("offline") or m:find("self%-destruct")) and Color(235, 110, 80) or GOLD
					list:AddGold(col, l[1], l.text or l[2])   -- (the colour from the English line)
				end
			end
		elseif (s.kind == "database") then
			local list = compList(cvs, 0, 24, 100, 100, { { AGP.L("agp_hk_gate", "Gate") }, { AGP.L("agp_hk_address", "Address"), 110 }, { AGP.L("agp_hk_type", "Type"), 80 }, { unitName(), 70 } })
			cvs.Paint = function()
				local st = CC.state
				draw.SimpleText(AGP.L("agp_hk_own_gate", "This ship's gate: %s", st.own ~= "" and st.own or "-") .. (st.busy and ("   " .. AGP.L("agp_hk_busy", "(busy)")) or ""), "AGPHatakText", 10, 0, GOLD2)
			end
			local dial = compButton(cvs, AGP.L("agp_hk_dial_room", "DIAL FROM THE GATE ROOM"), 0, 0, 100, function()
				local _, line = list:GetSelectedLine()
				if (line) then compCmd("dial", function() net.WriteUInt(line.Index, 8) end) end
			end)
			lay = function(_, wd, hh)
				local lh = math.max(120, hh - 24 - 8 - 30)
				list:SetPos(0, 24); list:SetSize(wd, lh)
				dial:SetPos(0, 24 + lh + 8); dial:SetSize(wd, 30)
				return 24 + lh + 8 + 30
			end
			function fr:Refresh()
				local sel = list:GetSelectedLine()
				list:Clear()
				for i, g in ipairs(CC.state.gates) do
					local line = list:AddGold(nil, g.name ~= "" and g.name or AGP.L("agp_hk_no_name", "(no name)"), g.adr, g.type, dist(g.dist, true))
					line.Index = i
				end
				if (sel and list:GetLine(sel)) then list:SelectItem(list:GetLine(sel)) end
			end
		elseif (s.kind == "security") then
			local labels = { AGP.L("agp_hk_alarm_off", "ALARM OFF"), AGP.L("agp_hk_alarm", "ALARM"), AGP.L("agp_hk_lift_lockdown", "LIFT LOCKDOWN"), AGP.L("agp_hk_lockdown", "LOCKDOWN") }
			local need = 0
			for _, t in ipairs(labels) do need = math.max(need, textW(t, "AGPHatakText") + 24) end
			local alarm = compButton(cvs, function() return CC.state.alarm and labels[1] or labels[2] end, 0, 0, 100, function() compCmd("alarm") end, function() return CC.state.alarm end)
			local lock = compButton(cvs, function() return CC.state.lockdown and labels[3] or labels[4] end, 0, 0, 100, function() compCmd("lockdown") end, function() return CC.state.lockdown end)
			local list = compList(cvs, 0, 0, 100, 100, { { AGP.L("agp_hk_aboard", "Aboard") }, { "", 60 } })
			cvs.Paint = function(_, w, h)
				local st = CC.state
				local y0 = LY.racks
				draw.SimpleText(AGP.L("agp_hk_data_crystals", "DATA CRYSTALS"), "AGPHatakText", 10, y0, GOLD)
				for i, n in ipairs(st.racks) do
					local y = y0 + 32 + (i - 1) * 50
					draw.SimpleText(sysNames()[i], "AGPHatakSmall", 10, y - 8, GOLD2)
					for k = 1, 3 do crystalIcon(20 + (k - 1) * 24, y + 22, k <= n and 1 or 0, 0) end
					draw.SimpleText(n >= 2 and AGP.L("agp_hk_online", "ONLINE") or AGP.L("agp_hk_offline", "OFFLINE"), "AGPHatakText", 110, y + 22, n >= 2 and Color(120, 230, 120) or Color(235, 70, 50), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
				end
				draw.SimpleText(AGP.L("agp_hk_two_of_three", "a function needs 2 of its 3 crystals"), "AGPHatakSmall", 10, y0 + 32 + 3 * 50 + 44, GOLD2)
			end
			-- wide: the crystal racks left, who is aboard right; narrow: the list under the racks
			lay = function(_, wd, hh)
				local half = math.floor((wd - 20) / 2)
				local y = 8
				if (half >= need) then
					alarm:SetPos(0, y); alarm:SetSize(half, 30); lock:SetPos(wd - half, y); lock:SetSize(half, 30)
					y = y + 30
				else
					alarm:SetPos(0, y); alarm:SetSize(wd, 30); lock:SetPos(0, y + 38); lock:SetSize(wd, 30)
					y = y + 68
				end
				LY.racks = y + 18
				local leftEnd = LY.racks + 32 + 3 * 50 + 64
				if (wd >= 470) then
					local ly = LY.racks + 36
					local lh = math.max(120, math.max(hh, leftEnd) - ly)
					list:SetPos(wd - half, ly); list:SetSize(half, lh)
					return math.max(leftEnd, ly + lh)
				end
				local lh = math.max(140, hh - leftEnd - 10)
				list:SetPos(0, leftEnd + 10); list:SetSize(wd, lh)
				return leftEnd + 10 + lh
			end
			function fr:Refresh()
				list:Clear()
				for _, a in ipairs(CC.state.aboard) do list:AddGold(a[2] and KIND.crew or KIND.player, a[1], a[2] and AGP.L("agp_hk_crew", "crew") or AGP.L("agp_hk_stranger", "stranger")) end
			end
		elseif (s.kind == "self_destruct") then
			cvs.Paint = function(_, w)
				local st = CC.state
				local left = st.at > 0 and math.max(0, st.at - CurTime()) or 0
				draw.SimpleText(st.at > 0 and string.format("%d:%02d", math.floor(left / 60), left % 60) or AGP.L("agp_hk_safe", "SAFE"), "AGPHatakTitle", w / 2, 22,
					st.at > 0 and Color(255, 60 + 60 * math.sin(CurTime() * 8), 40) or Color(120, 230, 120), TEXT_ALIGN_CENTER)
			end
			local arms = {}
			for i, sec in ipairs({ 60, 120, 240 }) do
				arms[i] = compButton(cvs, AGP.L("agp_hk_arm_timer", "ARM %s", string.format("%d:%02d", sec / 60, sec % 60)), 0, 0, 100, function() compCmd("destruct", function() net.WriteUInt(sec, 10) end) end)
			end
			local abort = compButton(cvs, AGP.L("agp_hk_abort", "ABORT"), 0, 0, 100, function() compCmd("abort") end, function() return CC.state.at > 0 end)
			lay = function(_, wd)
				local bw = math.floor((wd - 20) / 3)
				for i, b in ipairs(arms) do b:SetPos((i - 1) * (bw + 10), 82); b:SetSize(bw, 30) end
				abort:SetPos(0, 132); abort:SetSize(wd, 30)
				return 162
			end
		elseif (s.kind == "shields") then
			cvs.Paint = function(_, w)
				local st = CC.state
				local col = st.up and Color(120, 200, 255) or (st.on and Color(235, 70, 50) or GOLD2)
				local txt = st.cloaked and AGP.L("agp_hk_cloaked", "CLOAKED") or (st.up and AGP.L("agp_hk_shields_up", "SHIELDS UP") or (st.on and (st.power <= 0 and AGP.L("agp_hatak_shields_nopower", "SHIELDS DOWN - no power") or AGP.L("agp_hk_shields_recharging", "SHIELDS DOWN - recharging")) or AGP.L("agp_hk_shields_off", "SHIELDS OFF")))
				local font = textW(txt, "AGPHatakTitle") <= w and "AGPHatakTitle" or "AGPHatakText"   -- (a narrow window: the smaller letters)
				draw.SimpleText(txt, font, w / 2, 8, st.cloaked and Color(170, 140, 255) or col, TEXT_ALIGN_CENTER)
				draw.RoundedBox(3, 20, 52, w - 40, 18, Color(40, 30, 12))
				draw.RoundedBox(3, 20, 52, (w - 40) * math.Clamp(st.strength / 100, 0, 1), 18, Color(120, 200, 255))
				draw.SimpleText(AGP.L("agp_hk_strength", "strength %d %%     shield power %d %%", math.Round(st.strength), math.Round(st.power * 100)), "AGPHatakSmall", w / 2, 78, GOLD2, TEXT_ALIGN_CENTER)
			end
			local b1 = compButton(cvs, function() return CC.state.on and AGP.L("agp_hk_lower_shields", "LOWER SHIELDS") or AGP.L("agp_hk_raise_shields", "RAISE SHIELDS") end, 0, 0, 100, function() compCmd("shield") end, function() return CC.state.on end)
			local b2 = compButton(cvs, function() return CC.state.auto and AGP.L("agp_hk_auto_attack", "AUTO: ON ATTACK") or AGP.L("agp_hk_auto_off", "AUTO: OFF") end, 0, 0, 100, function() compCmd("shieldauto") end, function() return CC.state.auto end)
			local b3 = compButton(cvs, function() return CC.state.cloakAllowed and (CC.state.cloaked and AGP.L("agp_hk_drop_cloak", "DROP CLOAK") or AGP.L("agp_hk_cloak", "CLOAK")) or AGP.L("agp_hk_cloak_off_server", "CLOAK (off on this server)") end, 0, 0, 100,
				function() compCmd("cloak") end, function() return CC.state.cloaked end)
			lay = function(_, wd)
				local half = math.floor((wd - 10) / 2)
				b1:SetPos(0, 112); b1:SetSize(half, 30)
				b2:SetPos(wd - half, 112); b2:SetSize(half, 30)
				b3:SetPos(0, 152); b3:SetSize(wd, 30)
				return 182
			end
		end
		if (fr.Refresh) then fr:Refresh() end
		local function layout(self2)
			local w, h = self2:GetSize()
			xb:SetPos(w - 50, 12)
			hkFlow(sc, 20, 48, w - 40, h - 82, lay)
		end
		local MINS = { ship_log = { 380, 260 }, database = { 420, 300 }, security = { 440, 320 }, self_destruct = { 380, 260 }, shields = { 420, 280 } }
		local mn = MINS[s.kind] or { 380, 260 }
		hkWindow(fr, "agp_hk_" .. s.kind, mn[1], mn[2], 46, layout)
		timer.Create("AGP_HatakComputerRefresh", 1, 0, function()
			if (not IsValid(fr)) then timer.Remove("AGP_HatakComputerRefresh") return end
			compCmd("refresh")
		end)
	end)

	-- pel'tak command console: a menu of every system's window
	-- the master menu: SHIP (status, helm, hyperspace, weapons, engineering), DOORS (every door), SYSTEMS (shields,
	-- cloak, alarm, lockdown, addresses, log, self-destruct). Opened at the command console or from the throne.
	local CMD = {}
	-- the doors' names in the player's language (the ship knows them by their English names)
	local HK_DOOR_KEYS = {
		["Goa'uld quarters"] = "agp_hk_dn_goauld_quarters",
		["Jaffa barracks"] = "agp_hk_dn_jaffa_barracks",
		["armoury"] = "agp_hk_dn_armoury",
		["cargo hold"] = "agp_hk_dn_cargo",
		["computer core"] = "agp_hk_dn_core",
		["engine room"] = "agp_hk_dn_engine",
		["gate deck corridor"] = "agp_hk_dn_gate_corridor",
		["glider bay"] = "agp_hk_dn_glider_bay",
		["hangar back door"] = "agp_hk_dn_hangar_back",
		["hangar deck corridor"] = "agp_hk_dn_hangar_corridor",
		["hangar"] = "agp_hk_dn_hangar",
		["holding cells"] = "agp_hk_dn_cells",
		["kel'no'reem room"] = "agp_hk_dn_kelnoreem",
		["ring room A"] = "agp_hk_dn_ring_a",
		["ring room B (peltak)"] = "agp_hk_dn_ring_b",
		["ring room C (gate room)"] = "agp_hk_dn_ring_c",
		["ring room D (command deck)"] = "agp_hk_dn_ring_d",
		["ring room E (engineering)"] = "agp_hk_dn_ring_e",
		["shield room"] = "agp_hk_dn_shield",
		["glider slot left"] = "agp_hk_dn_slot_left",
		["glider slot right"] = "agp_hk_dn_slot_right",
	}
	local function hkDoorName(n)
		local k = HK_DOOR_KEYS[n]
		return k and AGP.L(k, (n:gsub("^%l", string.upper))) or (n:gsub("^%l", string.upper))
	end
	local function cmdSend(kind, arg) net.Start("AGP_HatakCommandOpen"); net.WriteEntity(CMD.ship); net.WriteString(kind); net.WriteString(arg or ""); net.SendToServer() end
	-- buttons in two columns when every label fits half the width, else one under the other; returns the y under them
	local function buttonGrid(parent, items, y, wd)
		local need = 0
		for _, it in ipairs(items) do need = math.max(need, textW(it[1], "AGPHatakText") + 24) end
		local cols = (math.floor(wd / 2) - 6 >= need) and 2 or 1
		local bw = (cols == 2) and (math.floor(wd / 2) - 6) or wd
		for i, it in ipairs(items) do
			compButton(parent, it[1], ((i - 1) % cols) * (wd - bw), y + math.floor((i - 1) / cols) * 40, bw, it[2], it[3])
		end
		return y + math.ceil(#items / cols) * 40 - 10
	end
	net.Receive("AGP_HatakCommand", function()
		local st = { ship = net.ReadEntity(), crew = net.ReadBool(), pilot = net.ReadString(), hull = net.ReadFloat(), core = net.ReadFloat(),
			shield = net.ReadBool(), cloak = net.ReadBool(), shieldUp = net.ReadBool(), alarm = net.ReadBool(), lockdown = net.ReadBool(), ls = net.ReadBool(), lsWhy = net.ReadString(), doors = {} }
		for i = 1, net.ReadUInt(6) do st.doors[i] = { name = net.ReadString(), open = net.ReadBool(), locked = net.ReadBool() } end
		local refresh = net.ReadBool()
		local key = util.TableToJSON(st.doors) .. tostring(st.crew) .. st.pilot .. tostring(st.shield) .. tostring(st.shieldUp) .. tostring(st.cloak) .. tostring(st.alarm) .. tostring(st.lockdown) .. math.Round(st.hull * 100) .. math.Round(st.core * 100) .. tostring(st.ls) .. st.lsWhy
		if (IsValid(CMD.frame)) then
			CMD.ship, CMD.st = st.ship, st
			if (key ~= CMD.key) then CMD.key = key; CMD.frame.AGPFill() end   -- rebuild only when something changed
			if (not refresh) then HKW.Opened(CMD.frame) end
			return
		end
		if (refresh) then return end   -- (the answer to a closed window's last refresh: closed stays closed)
		if (CurTime() - HKW.swapT < 1) then return end   -- (that key 1 swapped the mouse of another open Ha'tak window)
		CMD.ship, CMD.st = st.ship, st
		CMD.key = key
		local fr = vgui.Create("DFrame")
		CMD.frame = fr
		fr:SetTitle(""); fr:SetSize(math.min(ScrW() - 40, 760), math.min(ScrH() - 40, 560)); fr:ShowCloseButton(false)
		local page = CMD.page or "ship"
		fr.Paint = function(self2, w, h)
			plate(0, 0, w, h, 22, DARK, GOLD)
			plate(6, 6, w - 12, h - 12, 18, Color(0, 0, 0, 0), GOLD2)
			draw.SimpleText("HA'TAK", "AGPHatakTitle", 30, 14, GOLD)
			if (not CMD.st.crew) then draw.SimpleText(AGP.L("agp_hk_view_only", "not your ship: view only"), "AGPHatakText", 150, 20, Color(220, 120, 80)) end
			mouseHint(self2, w - 30, h - 19, w - 60)
		end
		local xb = compButton(fr, "X", fr:GetWide() - 50, 12, 30, function() fr:Close() end)
		local sc, cvs = hkScroll(fr)
		local tabs = { { "ship", AGP.L("agp_hk_tab_ship", "SHIP") }, { "doors", AGP.L("agp_hk_sys_doors", "DOORS") }, { "systems", AGP.L("agp_hk_tab_systems", "SYSTEMS") } }
		local tabB = {}
		for i, t in ipairs(tabs) do
			tabB[i] = compButton(fr, t[2], 0, 52, 170, function() page = t[1]; CMD.page = page; fr.AGPFill() end, function() return page == t[1] end)
		end
		local function line(y, txt, col, wd)   -- a wrapped text line; returns the y under it
			local l = wrapLabel(cvs, "AGPHatakText", col or GOLD)
			l.AGPText = txt
			return y + l:Place(10, y, wd - 10) + 5
		end
		local function on(b) return function() return b end end
		local function fill(_, wd)
			cvs:Clear()
			local s2 = CMD.st
			if (page == "ship") then
				local y = line(0, AGP.L("agp_hk_status1", "Hull %d %%     Power core %d %%", math.ceil(s2.hull * 100), math.Round(s2.core * 100)), s2.hull < 0.25 and Color(235, 70, 50) or GOLD, wd)
				y = line(y, AGP.L("agp_hk_status2", "Shields: %s     Alarm: %s     Lockdown: %s", s2.cloak and AGP.L("agp_hk_st_cloaked", "cloaked") or (s2.shieldUp and AGP.L("agp_hk_st_up", "up") or AGP.L("agp_hk_st_down", "down")), s2.alarm and AGP.L("agp_hk_st_on", "ON") or AGP.L("agp_hk_st_off", "off"), s2.lockdown and AGP.L("agp_hk_st_on", "ON") or AGP.L("agp_hk_st_off", "off")), nil, wd)
				y = line(y, AGP.L("agp_hk_life_support", "Life support: %s", (s2.lsWhy == "no power" and AGP.L("agp_hatak_ls_nopower", "no power")) or (s2.lsWhy == "hull breached" and AGP.L("agp_hatak_ls_breach", "hull breached")) or (s2.lsWhy == "running" and AGP.L("agp_hk_ls_ok", "working")) or (s2.lsWhy == "off" and AGP.L("agp_hk_st_off", "off")) or s2.lsWhy), s2.ls and Color(140, 230, 140) or Color(235, 90, 60), wd)
				y = line(y, AGP.L("agp_hk_helm", "Helm: %s   (throne or pilot chair: W/S/A/D, Space/Ctrl, Shift, V camera, 1 this menu)", s2.pilot ~= "" and s2.pilot or AGP.L("agp_hk_nobody", "nobody")), GOLD2, wd)
				return buttonGrid(cvs, { { AGP.L("agp_hk_jump", "HYPERSPACE JUMP"), function() cmdSend("jump") end }, { AGP.L("agp_hk_weapons", "WEAPONS"), function() cmdSend("weapons") end },
					{ AGP.L("agp_hk_eng_power", "ENGINEERING - POWER"), function() cmdSend("power") end }, { AGP.L("agp_hk_addr_dial", "ADDRESSES - DIAL THE GATE"), function() cmdSend("database") end } }, y + 14, wd)
			elseif (page == "doors") then
				local y = buttonGrid(cvs, { { AGP.L("agp_hk_doors_open", "ALL DOORS OPEN"), function() cmdSend("doors_open") end }, { AGP.L("agp_hk_doors_closed", "ALL DOORS CLOSED"), function() cmdSend("doors_close") end } }, 0, wd) + 10
				local bw = 110
				-- each door under its name in the player's language, in that language's order
				local shown = {}
				for _, d in ipairs(s2.doors) do shown[#shown + 1] = { d = d, n = hkDoorName(d.name) } end
				table.sort(shown, function(a, b) return a.n:lower() < b.n:lower() end)
				for _, sd in ipairs(shown) do
					local d, name = sd.d, sd.n
					local stT = d.locked and AGP.L("agp_hk_locked", "LOCKED") or (d.open and AGP.L("agp_hk_d_open", "open") or AGP.L("agp_hk_d_closed", "closed"))
					local stC = d.locked and Color(235, 90, 60) or (d.open and Color(140, 230, 140) or GOLD2)
					-- one line when the name, the state and both buttons fit; else the buttons go under the name
					local one = wd >= 12 + textW(name, "AGPHatakText") + 16 + textW(stT, "AGPHatakText") + 16 + 2 * bw + 10
					local row = vgui.Create("DPanel", cvs)
					row:SetPos(0, y); row:SetSize(wd, one and 36 or 72)
					row.Paint = function(_, w, h)
						plate(0, 0, w, h, 6, Color(24, 18, 8, 230), GOLD2)
						draw.SimpleText(name, "AGPHatakText", 12, one and h / 2 or 18, GOLD, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
						draw.SimpleText(stT, "AGPHatakText", one and (w - 2 * bw - 26) or (w - 12), one and h / 2 or 18, stC, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
					end
					local by = one and 3 or 39
					compButton(row, d.open and AGP.L("agp_hk_close", "CLOSE") or AGP.L("agp_hk_open", "OPEN"), wd - 2 * bw - 10, by, bw, function() cmdSend("door", d.name) end)
					compButton(row, d.locked and AGP.L("agp_hk_unlock", "UNLOCK") or AGP.L("agp_hk_lock", "LOCK"), wd - bw - 4, by, bw, function() cmdSend("doorlock", d.name) end, on(d.locked))
					y = y + row:GetTall() + 4
				end
				return y
			end
			return buttonGrid(cvs, {
				{ s2.shield and AGP.L("agp_hk_lower_shields", "LOWER SHIELDS") or AGP.L("agp_hk_raise_shields", "RAISE SHIELDS"), function() cmdSend("shield") end, on(s2.shield) },
				{ s2.cloak and AGP.L("agp_hk_drop_cloak", "DROP CLOAK") or AGP.L("agp_hk_cloak", "CLOAK"), function() cmdSend("cloak") end, on(s2.cloak) },
				{ s2.alarm and AGP.L("agp_hk_alarm_off", "ALARM OFF") or AGP.L("agp_hk_alarm", "ALARM"), function() cmdSend("alarm") end, on(s2.alarm) },
				{ s2.lockdown and AGP.L("agp_hk_lift_lockdown", "LIFT LOCKDOWN") or AGP.L("agp_hk_lockdown", "LOCKDOWN"), function() cmdSend("lockdown") end, on(s2.lockdown) },
				{ AGP.L("agp_hk_shields_details", "SHIELDS + CLOAK DETAILS"), function() cmdSend("shields") end },
				{ AGP.L("agp_hk_security_details", "SECURITY DETAILS"), function() cmdSend("security") end },
				{ AGP.L("agp_hk_ship_log", "SHIP LOG"), function() cmdSend("ship_log") end },
				{ AGP.L("agp_hk_self_destruct", "SELF-DESTRUCT"), function() cmdSend("self_destruct") end },
				{ s2.lsWhy == "off" and AGP.L("agp_hk_ls_on", "LIFE SUPPORT ON") or AGP.L("agp_hk_ls_off", "LIFE SUPPORT OFF"), function() cmdSend("lifesupport") end, on(s2.ls) } }, 0, wd)
		end
		-- (a refresh keeps the scroll position of the page)
		fr.AGPFill = function()
			local vb = sc:GetVBar()
			local keep = vb:GetScroll()
			hkFlow(sc, 20, 96, fr:GetWide() - 40, fr:GetTall() - 130, fill)
			if (keep > 0) then vb:SetScroll(keep) end
		end
		local function layout(self2)
			local w = self2:GetWide()
			xb:SetPos(w - 50, 12)
			local tw = math.min(170, math.floor((w - 60) / 3))
			for i, b in ipairs(tabB) do b:SetPos(20 + (i - 1) * (tw + 10), 52); b:SetSize(tw, 30) end
			self2.AGPFill()
		end
		fr.AGPThink = function() if ((fr.NextRefresh or 0) < CurTime()) then fr.NextRefresh = CurTime() + 2; cmdSend("refresh") end end
		hkWindow(fr, "agp_hk_command", 420, 320, 46, layout)
	end)

	-- aboard a ship with the alarm on: klaxon + red flash at the screen edge; self-destruct countdown on the HUD
	local function nearShip(ship)
		local it = ship:GetNWEntity("AGPInterior")
		local pos = LocalPlayer():GetPos()
		return pos:DistToSqr(ship:GetPos()) < 6000 * 6000 or (IsValid(it) and pos:DistToSqr(it:GetPos()) < 5000 * 5000)
	end
	local nextKlaxon = 0
	hook.Add("HUDPaint", "AGP.HatakAlarm", function()
		for _, ship in ipairs(ents.FindByClass("agp_hatak")) do
			if (nearShip(ship)) then
				if (ship:GetNWBool("AGPAlarm")) then
					local a = 60 * math.max(0, math.sin(CurTime() * 5))
					surface.SetDrawColor(255, 20, 10, a)
					local w, h = ScrW(), ScrH()
					surface.DrawRect(0, 0, w, 24); surface.DrawRect(0, h - 24, w, 24); surface.DrawRect(0, 24, 24, h - 48); surface.DrawRect(w - 24, 24, 24, h - 48)
					if (CurTime() > nextKlaxon) then nextKlaxon = CurTime() + 2.4; LocalPlayer():EmitSound("ambient/alarms/klaxon1.wav", 60, 100, 0.45) end
				end
				-- AGP: ship status for the crew: lockdown, life support failure (with the reason), hijacked
				local lines = {}
				if (ship:GetNWBool("AGPLockdown")) then lines[#lines + 1] = { AGP.L and AGP.L("agp_hatak_hud_lockdown", "LOCKDOWN - doors locked") or "LOCKDOWN - doors locked", Color(255, 90, 60) } end
				local why = ship:GetNWString("AGPLifeSupportWhy", "")
				if (not ship:GetNWBool("AGPLifeSupport", true) and why ~= "off") then
					local wt = (why == "no power" and AGP.L and AGP.L("agp_hatak_ls_nopower", "no power")) or (why == "hull breached" and AGP.L and AGP.L("agp_hatak_ls_breach", "hull breached")) or why
					lines[#lines + 1] = { string.format(AGP.L and AGP.L("agp_hatak_hud_ls", "LIFE SUPPORT FAILED (%s)") or "LIFE SUPPORT FAILED (%s)", wt), Color(255, 150, 60) }
				end
				local hj = ship:GetNWEntity("AGPHijacker")
				if (IsValid(hj) and hj:IsPlayer()) then lines[#lines + 1] = { string.format(AGP.L and AGP.L("agp_hatak_hud_hijack", "SHIP TAKEN OVER BY %s") or "SHIP TAKEN OVER BY %s", hj:Nick()), Color(255, 200, 80) } end
				-- AGP: at the helm the ship HUD (lua/autorun/client/agp_ship_hud_ships.lua) shows the same in its status plate
				local helm = AGP.HUD and AGP.HUD.Current and AGP.HUD.Current() == ship
				if (#lines > 0 and not helm) then
					local w, x = 380, ScrW() - 400
					plate(x, 90, w, 16 + #lines * 24, 10, Color(10, 8, 4, 210), Color(235, 190, 90))
					for i, l in ipairs(lines) do draw.SimpleText(l[1], "AGPHatakSmall", x + 14, 98 + (i - 1) * 24, l[2]) end
				end
				local at = ship:GetNWFloat("AGPDestructAt", 0)
				if (at > 0) then
					local left = math.max(0, at - CurTime())
					local x = ScrW() / 2
					plate(x - 150, 20, 300, 60, 12, Color(10, 8, 4, 220), Color(235, 70, 50))
					draw.SimpleText(AGP.L("agp_hk_self_destruct", "SELF-DESTRUCT"), "AGPHatakSmall", x, 26, Color(235, 120, 80), TEXT_ALIGN_CENTER)
					draw.SimpleText(string.format("%d:%02d", math.floor(left / 60), left % 60), "AGPHatakTitle", x, 42, Color(255, 60 + 60 * math.sin(CurTime() * 8), 40), TEXT_ALIGN_CENTER)
				end
			end
		end
	end)

	-- shields: a faint golden shell around the hull, flashing where it is hit
	local matShield = Material("effects/com_shield002a")
	local matGlow2 = Material("sprites/light_glow02_add")
	local shieldHits = {}
	net.Receive("AGP_HatakShieldHit", function()
		local ship, pos = net.ReadEntity(), net.ReadVector()
		if (not IsValid(ship)) then return end
		ship.AGPShieldFlash = CurTime()
		shieldHits[#shieldHits + 1] = { pos = pos, t = CurTime() }
		sound.Play("shields/shield_hit.mp3", pos, 110, math.random(90, 110))
	end)
	-- where a drawn beam from a to b enters a raised shield it started outside of, or nil (the server's rule for its damage
	-- is AGP.HatakShieldOnPath above; effects/energy_beam.lua drew the line on through the shield to the hull)
	function AGP.HatakShieldDrawnStop(a, b)
		local best
		for _, ship in ipairs(ents.FindByClass("agp_hatak")) do
			if (ship:GetNWBool("AGPShieldOn")) then
				local function unit(p) local l = ship:WorldToLocal(p) - Vector(0, 0, -75); return Vector(l.x / 3300, l.y / 3300, l.z / 2150) end
				local pa = unit(a)
				local d = unit(b) - pa
				local A, B, C = d:Dot(d), 2 * pa:Dot(d), pa:Dot(pa) - 1
				local D = B * B - 4 * A * C
				if (C > 0 and A > 0 and D >= 0) then
					local t = (-B - math.sqrt(D)) / (2 * A)
					if (t >= 0 and t <= 1 and (not best or t < best)) then best = t end
				end
			end
		end
		if (best) then return a + (b - a) * best end
	end
	hook.Add("PostDrawTranslucentRenderables", "AGP.HatakShield", function(depth, sky)
		if (sky) then return end
		for _, ship in ipairs(ents.FindByClass("agp_hatak")) do
			if (ship:GetNWBool("AGPShieldOn") and ship:GetPos():DistToSqr(EyePos()) < 40000 * 40000) then
				local flash = math.max(0, 1 - (CurTime() - (ship.AGPShieldFlash or 0)) / 0.6)
				local m = Matrix()
				m:Translate(ship:LocalToWorld(Vector(0, 0, -75)))
				m:Rotate(ship:GetAngles())
				m:Scale(Vector(3300, 3300, 2150))   -- taller: room above the pyramid tip and below the hull
				cam.PushModelMatrix(m)
				render.SetColorMaterial()
				render.DrawSphere(Vector(0, 0, 0), 1, 40, 20, Color(255, 190, 90, 22 + 90 * flash))   -- the golden bubble
				render.SetMaterial(matShield)
				render.DrawSphere(Vector(0, 0, 0), 1, 40, 20, Color(255, 210, 130, 90 + 160 * flash)) -- the energy pattern on it
				cam.PopModelMatrix()
			end
		end
		render.SetMaterial(matGlow2)
		for i = #shieldHits, 1, -1 do
			local h = shieldHits[i]
			local f = 1 - (CurTime() - h.t) / 0.8
			if (f <= 0) then table.remove(shieldHits, i)
			else render.DrawSprite(h.pos, 900 * (1.2 - f), 900 * (1.2 - f), Color(255, 200, 110, 255 * f)) end
		end
	end)

	-- kel'no'reem: meditating on a mat
	hook.Add("HUDPaint", "AGP.HatakKelnoreem", function()
		local ply = LocalPlayer()
		if (not ply:GetNWBool("AGPKelnoreem")) then return end
		local x, y = ScrW() / 2, ScrH() * 0.72
		plate(x - 170, y - 22, 340, 44, 10, Color(10, 8, 4, 200), GOLD)
		draw.SimpleText("KEL'NO'REEM - " .. (ply:Health() < ply:GetMaxHealth() and AGP.L("agp_hk_healing", "healing %d", ply:Health()) or AGP.L("agp_hk_at_peace", "at peace")), "AGPHatakText", x, y, GOLD, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end)

	-- carrying a power crystal
	hook.Add("HUDPaint", "AGP.HatakPowerCarry", function()
		local k = LocalPlayer():GetNWInt("AGPPowerCarry", 0)
		if (k == 0) then return end
		local x, y = ScrW() / 2, ScrH() * 0.78
		plate(x - 190, y - 20, 380, 40, 10, Color(10, 8, 4, 210), GOLD)
		draw.SimpleText(AGP.L("agp_hk_crystal_hint", "%s  -  E at a free slot puts it in", k == 3 and AGP.L("agp_hk_data_crystal", "DATA CRYSTAL") or (k == 2 and AGP.L("agp_hk_burnt_power_crystal", "BURNT POWER CRYSTAL") or AGP.L("agp_hk_power_crystal", "POWER CRYSTAL"))), "AGPHatakText", x, y, k == 2 and Color(170, 150, 130) or GOLD, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end)

	-- gunner: the view comes from the chosen cannon on the hull, the mouse aims, clicks go to the server
	local zoom, gunWas = false, {}
	hook.Add("CalcView", "AGP.HatakGunner", function(ply, pos, ang, fov)
		local s = gunShip()
		if (not s or ply ~= LocalPlayer()) then return end
		local g = math.Clamp(ply:GetNWInt("AGPGunGroup", 2), 1, #s.CannonGroups)
		local groups = s.CannonGroups
		local c = s.Cannons[groups[g][2][1]]
		W.gunAim = ang:Forward()   -- what the crosshair points at, sent with every shot
		return { origin = s:LocalToWorld(c.pos + c.out:GetNormalized() * 420), angles = ang, fov = zoom and 25 or fov, drawviewer = true }
	end)
	hook.Add("PreDrawViewModel", "AGP.HatakGunner", function() if (gunShip()) then return true end end)
	hook.Add("StartCommand", "AGP.HatakGunner", function(ply, ucmd)
		local s = gunShip()
		if (not s or ply ~= LocalPlayer()) then gunWas = {} return end
		local b = ucmd:GetButtons()
		local function edge(k) local d = bit.band(b, k) ~= 0; local e = d and not gunWas[k]; gunWas[k] = d; return e, d end
		local _, att = edge(IN_ATTACK)
		if (att and (W.nextShot or 0) < CurTime()) then W.nextShot = CurTime() + 0.25; W.state = W.state or { list = {} }; net.Start("AGP_HatakWeaponsCmd"); net.WriteEntity(s); net.WriteString("gunfire"); net.WriteNormal(W.gunAim or EyeAngles():Forward()); net.SendToServer() end
		local _, z = edge(IN_ATTACK2); zoom = z
		if (edge(IN_RELOAD)) then net.Start("AGP_HatakWeaponsCmd"); net.WriteEntity(s); net.WriteString("gunnext"); net.SendToServer() end
		if (edge(IN_USE)) then net.Start("AGP_HatakWeaponsCmd"); net.WriteEntity(s); net.WriteString("gunleave"); net.SendToServer() end
		ucmd:ClearMovement(); ucmd:SetButtons(0)
	end)
end
