-- Ascension Gates: the walk-in Destiny. The same ship as the plain Destiny (class sg_vehicle_destiny, all flight /
-- shield / weapons / FTL code shared), made walk-in by the spawn entry "Destiny" in Bigger Motherships (agp_destiny_walkin) or a
-- dupe / save of one (entity modifier AGPDestinyWalkIn). Walk-in means:
--  * a walkable inside parked in free map space (agp_destiny_interior, TARDIS style like the Ha'tak) with the rooms of
--    AGP.DestinyLayout (the room models of): gate room (Destiny Stargate on the SGU ramp, dial console, kino
--    dispenser, countdown clocks) - corridor - crossing (kino room, interface chair room) - corridor - bridge
--    (command chair, forward window) - observation deck at the bow (big window); on one side of the gate room the
--    mess hall, infirmary (beds heal) and crew quarters, on the other the shield room (shield emitter, power node).
--    Doors open as you walk up.
--  * the way in is the gate (dial it like any gate; it keeps its address in dupes).
--  * it is flown ONLY from the bridge chair: sitting down hands you the ship's controls; E gets you up beside the chair.
--    E on the hull only tells you how to get in. (The plain Destiny keeps E on the hull.) The interface chair shows the
--    ship from outside.
--  * FTL is a short trip (agp_ship_hyperdrive.lua, AGPHyperTravel): the hull is away, the windows show the FTL streaks,
--    the countdown clocks count to the drop-out.
--  * the crew rides along for free (the interior never moves); destroyed ship = nobody aboard survives; removed ship =
--    everyone aboard steps out beside the hull. No interior when the map has no room for it: it flies with E then.
AddCSLuaFile()
AGP = AGP or {}
AGP.DestinyWalkIn = AGP.DestinyWalkIn or {}
local W = AGP.DestinyWalkIn
W.Scale = 1 / 17   -- the hull is about 1:17 to the series; interior point -> hull point (life support, the last blast)

-- admin settings for the ship's power (the ship menu's ADMIN page shows them too):
--  agp_destiny_ship_power 1: the shield room runs on the ship's own reserve (no power node needed); 0: the ship's shield
--    needs energy at the shield room's power node, fed by the players (ZPM, generator ...).
--  agp_destiny_recharge_nostar 1: on a map without a star (no star dives possible) the reserve slowly fills by itself.
-- A ZPM / generator linked to the shield room's power node always charges the reserve.
for _, c in ipairs({ { "agp_destiny_ship_power", "Walk-in Destiny: ship systems run on the ship's own power (0 = feed the power node)" },
    { "agp_destiny_recharge_nostar", "Walk-in Destiny: on maps without a star the power reserve slowly refills by itself" } }) do
    if not ConVarExists(c[1]) then CreateConVar(c[1], "1", FCVAR_ARCHIVE + FCVAR_NOTIFY + FCVAR_REPLICATED, c[2], 0, 1) end
end

-- The rooms. Interior units, 1:1 for players (39 units = 1 m), +X = the ship's bow, the main deck's floor at z 0.
-- A room with a model (origin on the floor in the room's middle, doorways 120 x 160 on the outer plane) is placed at
-- origin / yaw; its attachments (gate, chair, console, spawn, clock_<n>, door_<n>, kino, bar ...) are the points, as
-- "<room>.<name>" and (first room that has it) plain "<name>". min / max = the model's outer planes in interior space
-- (the box the room needs; inset = how far the inner wall face lies inside them) - used for the free-space search and,
-- when a model is missing, for a placeholder box with the points written here. Two rooms join where their door
-- attachments meet, the doorways below stand on those joints.
local MDL = "models/agp/destiny/int_"
AGP.DestinyLayout = {
    wall = 16,
    rooms = {
        { name = "gate", model = MDL .. "gateroom.mdl", origin = Vector(0, 0, 0), yaw = 180,
            min = Vector(-600, -368, 0), max = Vector(600, 368, 448), inset = 8,
            points = { gate = { Vector(-392, 0, 0), 0 }, console = { Vector(-20, 0, 0), 180 }, spawn = { Vector(250, 0, 4), 180 },
                clock_1 = { Vector(-148, 359, 150), -90 }, clock_2 = { Vector(-148, -359, 150), 90 },
                -- the series' clock: above the front door, between the two stairs (SGU "Air"); the wall face is found
                -- by a trace when the clock is placed (front = true)
                clock_3 = { Vector(560, 0, 166), 180, front = true } } },
        { name = "corridor", model = MDL .. "corridor_straight.mdl", origin = Vector(984, 0, 0), yaw = 0, min = Vector(600, -96, 0), max = Vector(1368, 96, 192), inset = 8 },
        { name = "junction", model = MDL .. "corridor_cross.mdl", origin = Vector(1480, 0, 0), yaw = 0, min = Vector(1368, -112, 0), max = Vector(1592, 112, 208), inset = 8 },
        { name = "corridor2", model = MDL .. "corridor_straight.mdl", origin = Vector(1976, 0, 0), yaw = 0, min = Vector(1592, -96, 0), max = Vector(2360, 96, 192), inset = 8 },
        { name = "bridge_t", model = MDL .. "corridor_t.mdl", origin = Vector(2472, 0, 0), yaw = 0, min = Vector(2360, -112, 0), max = Vector(2584, 112, 208), inset = 8 },
        { name = "bridge", model = MDL .. "bridge.mdl", origin = Vector(3064, 0, 0), yaw = 0, min = Vector(2584, -312, 0), max = Vector(3424, 312, 312), inset = 8,
            points = { chair = { Vector(3010, 0, 33), 0 }, spawn = { Vector(2814, 0, 4), 0 }, clock_1 = { Vector(3415, 0, 228), 180 } } },
        { name = "kino", model = MDL .. "kinoroom.mdl", origin = Vector(1480, 320, 0), yaw = 90, min = Vector(1296, 112, 0), max = Vector(1664, 528, 216), inset = 8 },
        { name = "chair", model = MDL .. "chairroom.mdl", origin = Vector(1480, -352, 0), yaw = 270, min = Vector(1240, -592, 0), max = Vector(1720, -112, 232), inset = 8 },
        -- (the observation deck goes off the T before the bridge: the bridge's own side door has a wall rib in it)
        { name = "obs_corridor", model = MDL .. "corridor_straight.mdl", origin = Vector(2472, 496, 0), yaw = 90, min = Vector(2376, 112, 0), max = Vector(2568, 880, 192), inset = 8 },
        { name = "obs_corner", model = MDL .. "corridor_corner.mdl", origin = Vector(2472, 992, 0), yaw = 180, min = Vector(2360, 880, 0), max = Vector(2584, 1104, 208), inset = 8 },
        { name = "observation", model = MDL .. "observation.mdl", origin = Vector(2892, 992, 0), yaw = 0, min = Vector(2584, 600, 0), max = Vector(3330, 1384, 352), inset = 8 },
        -- the crew side (mess hall, infirmary, quarters) off the gate room's left; the shield room off its right
        { name = "mess_corridor", model = MDL .. "corridor_straight.mdl", origin = Vector(148, 752, 0), yaw = 90, min = Vector(52, 368, 0), max = Vector(244, 1136, 192), inset = 8 },
        { name = "mess_cross", model = MDL .. "corridor_cross.mdl", origin = Vector(148, 1248, 0), yaw = 90, min = Vector(36, 1136, 0), max = Vector(260, 1360, 208), inset = 8 },
        { name = "mess", model = MDL .. "mess.mdl", origin = Vector(-324, 1248, 0), yaw = 180, min = Vector(-684, 984, 0), max = Vector(36, 1512, 232), inset = 8 },
        { name = "infirmary", model = MDL .. "infirmary.mdl", origin = Vector(548, 1248, 0), yaw = 0, min = Vector(260, 1024, 0), max = Vector(836, 1472, 216), inset = 8 },
        { name = "crew_corridor", model = MDL .. "corridor_straight.mdl", origin = Vector(148, 1744, 0), yaw = 90, min = Vector(52, 1360, 0), max = Vector(244, 2128, 192), inset = 8 },
        { name = "quarters", model = MDL .. "quarters.mdl", origin = Vector(148, 2288, 0), yaw = 90, min = Vector(4, 2128, 0), max = Vector(292, 2448, 200), inset = 8 },
        { name = "shield_corridor", model = MDL .. "corridor_straight.mdl", origin = Vector(148, -752, 0), yaw = 270, min = Vector(52, -1136, 0), max = Vector(244, -368, 192), inset = 8 },
        { name = "shield_junction", model = MDL .. "corridor_t.mdl", origin = Vector(148, -1248, 0), yaw = 270, min = Vector(36, -1360, 0), max = Vector(260, -1136, 208), inset = 8 },
        { name = "shield", model = MDL .. "shieldroom.mdl", origin = Vector(620, -1248, 0), yaw = 0, min = Vector(260, -1544, 0), max = Vector(980, -952, 320), inset = 8 },
    },
    -- doors (frame + leaf; the Destiny doors get the transom above them); need = only when that room has its model
    doorways = {
        { pos = Vector(600, 0, 0), yaw = 0, w = 120, h = 160, door = "destiny" },        -- gate room - corridor
        { pos = Vector(1368, 0, 0), yaw = 0, w = 120, h = 160, door = "destiny" },       -- corridor - crossing
        { pos = Vector(1592, 0, 0), yaw = 0, w = 120, h = 160, door = "destiny" },       -- crossing - corridor 2
        { pos = Vector(2360, 0, 0), yaw = 0, w = 120, h = 160, door = "destiny" },       -- corridor 2 - T
        { pos = Vector(2584, 0, 0), yaw = 0, w = 120, h = 160, door = "destiny" },       -- T - bridge lobby
        { pos = Vector(2704, 0, 0), yaw = 0, w = 220, h = 140, door = "cog", need = "bridge" },   -- lobby - bridge (cog door)
        { pos = Vector(1480, 112, 0), yaw = 90, w = 120, h = 160, door = "destiny" },    -- crossing - kino room
        { pos = Vector(1480, -112, 0), yaw = 270, w = 120, h = 160, door = "destiny" },  -- crossing - interface chair room
        { pos = Vector(2472, 112, 0), yaw = 90, w = 120, h = 160, door = "destiny" },    -- T - corridor to the observation deck
        { pos = Vector(2472, 880, 0), yaw = 90, w = 120, h = 160, door = "destiny" },    -- corridor - corner
        { pos = Vector(2584, 992, 0), yaw = 0, w = 120, h = 160, door = "destiny" },     -- corner - observation deck
        { pos = Vector(148, 368, 0), yaw = 90, w = 120, h = 160, door = "destiny" },   -- gate room - corridor (crew side)
        { pos = Vector(148, 1136, 0), yaw = 90, w = 120, h = 160, door = "destiny" },  -- corridor - crossing
        { pos = Vector(36, 1248, 0), yaw = 180, w = 120, h = 160, door = "destiny" },   -- crossing - mess hall
        { pos = Vector(260, 1248, 0), yaw = 0, w = 120, h = 160, door = "destiny" },    -- crossing - infirmary
        { pos = Vector(148, 1360, 0), yaw = 90, w = 120, h = 160, door = "destiny" },  -- crossing - corridor
        { pos = Vector(148, 2128, 0), yaw = 90, w = 120, h = 160, door = "destiny" },  -- corridor - quarters
        { pos = Vector(148, -368, 0), yaw = 270, w = 120, h = 160, door = "destiny" },     -- gate room - corridor (shield side)
        { pos = Vector(148, -1136, 0), yaw = 270, w = 120, h = 160, door = "destiny" },    -- corridor - T
        { pos = Vector(260, -1248, 0), yaw = 0, w = 120, h = 160, door = "destiny" },    -- T - shield room
    },
    -- view-only windows; hull = where the view comes from, on the hull ("bow": ahead of the bow; "high": ahead,
    -- above; "right": off the right side)
    windows = {
        { name = "bridge", pos = Vector(3424, 0, 96), yaw = 0, w = 464, h = 160, hull = "bow" },
        { name = "observation", pos = Vector(3330, 992, 96), yaw = 0, w = 688, h = 240, hull = "high" },
        { name = "quarters", pos = Vector(148, 2448, 105), yaw = 90, w = 44, h = 90, hull = "left" },
    },
    -- props at room points (stand on the point; turn = added to the point's yaw; back = that far behind the point; lift = the origin that high over the
    -- point instead: the shield emitter's collision box reaches 61.5 below the model's visible bottom)
    -- (the interface chair room's wall station is part of its model: no console prop there)
    props = {
        { at = "gate.kino", class = "kino_dispenser", back = 48 },   -- (against the wall: on its point it faced the stairs, too close to stand before it)
        { at = "kino.kino", class = "kino_dispenser" },
        { at = "shield.emitter", class = "shield_core", lift = 2 },
        { at = "shield.node", class = "destiny_node" },
        { at = "mess.bar", model = "models/agp/props/agp_destiny_bar.mdl" },
    },
    -- seats at room points (E on the room model there): the bridge chair = the helm, the interface chair = the ship
    -- seen from outside, the infirmary beds heal
    seats = {
        { at = "bridge.chair", kind = "helm" },
        { at = "chair.chair", kind = "iface" },
        { at = "infirmary.bed_1", kind = "bed" }, { at = "infirmary.bed_2", kind = "bed" }, { at = "infirmary.bed_3", kind = "bed" },
        { at = "infirmary.bed_4", kind = "bed" }, { at = "infirmary.bed_5", kind = "bed" },
    },
}

local RAMP = "models/boba_fett/ramps/sgu_ramp/sgu_ramp.mdl"
local CHAIR = "models/nova/airboat_seat.mdl"   -- the (hidden) seat in the room models' chairs and beds
local DOORS = { destiny = { "models/madman07/doors/dest_frame.mdl", "models/madman07/doors/dest_door.mdl", 1 },
    cog = { "models/cryptalchemy_models/destiny/bridge_door/bridge_door_frame.mdl", "models/cryptalchemy_models/destiny/bridge_door/bridge_door.mdl", 3 } }
local TRANSOM = "models/agp/destiny/int_door_transom.mdl"   -- fills a Destiny doorway above the CAP frame (116 .. 160)
local PLUG = "models/agp/destiny/int_door_plug.mdl"         -- closes a room model's doorway that leads nowhere

-- interior point (world) -> the matching point in the hull (world)
function W.ToHull(ship, pos)
    local it = IsValid(ship) and ship.AGPInterior
    if not IsValid(it) then return pos end
    return ship:LocalToWorld(it:WorldToLocal(pos) * W.Scale)
end

if SERVER then
    local function say(ply, key, fallback, ...)
        if AGP.Say and IsValid(ply) and ply:IsPlayer() then AGP.Say(ply, key, fallback, ...) end
    end
    local function freeze(e)
        local ph = e:GetPhysicsObject()
        if IsValid(ph) then ph:EnableMotion(false); ph:Sleep() end
    end

    -- a part of the interior: stands still in it, hidden with it, never duplicated (the ship builds it again)
    local function addPart(ship, e)
        if not IsValid(e) then return end
        local it = ship.AGPInterior
        e.AGPShip = ship
        e.NoDissolve = true   -- the kawoosh of the gate aboard never dissolves the ship's parts
        e.DoNotDuplicate = true
        local owner = ship.CPPIGetOwner and ship:CPPIGetOwner()
        if e.CPPISetOwner and IsValid(owner) then e:CPPISetOwner(owner) end
        e.Owner = e.Owner or ship.Owner
        freeze(e)
        if IsValid(it) then table.insert(it.Hidden, e) end
        ship.AGPWalkParts[#ship.AGPWalkParts + 1] = e
        return e
    end
    local function place(it, e, lp, yaw)
        e:SetPos(it:LocalToWorld(lp))
        e:SetAngles(it:LocalToWorldAngles(Angle(0, yaw or 0, 0)))
    end
    -- the bottom middle of its box on the point (a thing that stands on the floor)
    local function standOn(it, e, lp, yaw)
        place(it, e, lp, yaw)
        local mn, mx = e:OBBMins(), e:OBBMaxs()
        local c = Vector((mn.x + mx.x) / 2, (mn.y + mx.y) / 2, mn.z)
        e:SetPos(it:LocalToWorld(lp) - (e:LocalToWorld(c) - e:GetPos()))
    end
    -- a countdown clock (destiny_timer: a flat box, its face = +Z, the digits' top = +X) on the wall at the point,
    -- its face along yaw into the room, the digits upright
    local function clockOnWall(it, e, lp, yaw)
        e:SetPos(it:LocalToWorld(lp))
        e:SetAngles(it:LocalToWorldAngles(Angle(-90, yaw + 180, 0)))
        local mn, mx = e:OBBMins(), e:OBBMaxs()
        local c = Vector((mn.x + mx.x) / 2, (mn.y + mx.y) / 2, mn.z - 0.5)
        e:SetPos(it:LocalToWorld(lp) - (e:LocalToWorld(c) - e:GetPos()))
    end

    -- the points of the layout as "<room>.<name>" (every room's clocks, doors ...) and, for the first room that has it,
    -- also plain "<name>" (gate, chair, console, spawn); a room model's attachments in place of the data
    function W.Points(ship)
        local L, it = AGP.DestinyLayout, ship.AGPInterior
        local P = {}
        for _, r in ipairs(L.rooms) do
            local pts = {}
            for k, v in pairs(r.points or {}) do pts[k] = v end
            local piece = ship.AGPWalkRooms and ship.AGPWalkRooms[r.name]
            if IsValid(piece) and IsValid(it) then
                for _, a in ipairs(piece:GetAttachments() or {}) do
                    local at = piece:GetAttachment(a.id)
                    if at then pts[a.name] = { it:WorldToLocal(at.Pos), math.Round(it:WorldToLocalAngles(at.Ang).y) } end
                end
            end
            for k, v in pairs(pts) do
                P[r.name .. "." .. k] = v
                if P[k] == nil then P[k] = v end
            end
        end
        return P
    end

    -- where the hull end of a window is (hull space)
    local function hullPoint(ship, w)
        if isvector(w.hull) then return w.hull end
        local mn, mx = ship:OBBMins(), ship:OBBMaxs()
        local cx, cz = (mn.x + mx.x) / 2, (mn.z + mx.z) / 2
        if w.hull == "high" then return Vector(mx.x + 260, 0, mx.z + 40) end
        if w.hull == "right" then return Vector(w.hullX or cx, mn.y - 60, cz) end
        if w.hull == "left" then return Vector(w.hullX or cx, mx.y + 60, cz) end
        return Vector(mx.x + 260, 0, cz + 30)
    end

    local function buildWindow(ship, w)
        local it = ship.AGPInterior
        local hp = hullPoint(ship, w)
        local inn = ents.Create("agp_portal")
        inn:SetPos(it:LocalToWorld(w.pos)); inn:SetAngles(it:LocalToWorldAngles(Angle(0, (w.yaw or 0) + 180, 0)))
        inn:SetPortalWidth(w.w); inn:SetPortalHeight(w.h)
        inn:Spawn(); inn:SetParent(it)
        local out = ents.Create("agp_portal")   -- far side only (not linked itself: never drawn, never carries)
        out:SetPos(ship:LocalToWorld(hp)); out:SetAngles(ship:LocalToWorldAngles(Angle(0, w.yaw or 0, 0)))
        out:SetPortalWidth(w.w); out:SetPortalHeight(w.h)
        out:Spawn(); out:SetParent(ship)
        inn:SetExit(out); inn:SetFrameSelf(it); inn:SetFrameExit(ship)
        inn:SetMapPos(hp - w.pos); inn:SetMapAng(Angle(0, 0, 0))   -- the interior's +X is the ship's bow
        inn:SetViewOnly(true)
        inn.DoNotDuplicate, out.DoNotDuplicate = true, true
        inn.AGPWindow = w.name
        table.insert(ship.AGPWalkPortals, inn); table.insert(ship.AGPWalkPortals, out)
    end

    -- a new address for a Universe gate: 6 different symbols of A-Z 1-9 (a Universe gate has no 0: the random one of
    -- the gate tool can hold one and is then not dialable), none of its group's, no other gate's
    local SYMBOLS = "ABCDEFGHIJKLMNOPQRSTUVWXYZ123456789"
    local function newAddress(g)
        local group = (g.GetGateGroup and g:GetGateGroup() or ""):upper()
        for _ = 1, 50 do
            local s = ""
            while #s < 6 do
                local i = math.random(1, #SYMBOLS)
                local c = SYMBOLS:sub(i, i)
                if not s:find(c, 1, true) and not group:find(c, 1, true) then s = s .. c end
            end
            local used = false
            for _, o in ipairs(ents.FindByClass("stargate_*")) do
                if o ~= g and o.IsStargate and o.GetGateAddress and o:GetGateAddress() == s then used = true break end
            end
            if not used then return s end
        end
    end

    local function buildGate(ship, ply, P, data)
        local it, gp = ship.AGPInterior, P.gate
        if not gp then return end
        local off = StarGate and StarGate.RampOffset and StarGate.RampOffset.Gates and StarGate.RampOffset.Gates[RAMP]
        off = off and off[1] or Vector(-109, 0, 135)
        local ramp = ents.Create("sgu_ramp")
        local gpos
        if IsValid(ramp) then
            ramp:SetModel(RAMP)
            place(it, ramp, gp[1], gp[2])
            ramp:Spawn(); ramp:Activate()
            -- the ramp's gate spot over the gate point, the ramp's underside on the floor
            local target = it:LocalToWorld(gp[1])
            local p = target - (ramp:LocalToWorld(Vector(off.x, off.y, 0)) - ramp:GetPos())
            p.z = target.z - ramp:OBBMins().z
            ramp:SetPos(p)
            addPart(ship, ramp)
            gpos = ramp:LocalToWorld(off)
        end
        local g = ents.Create("stargate_universe")
        if not IsValid(g) then return end
        local ang = it:LocalToWorldAngles(Angle(0, gp[2], 0))
        gpos = gpos or (it:LocalToWorld(gp[1]) + Vector(0, 0, 150))
        g:SetPos(gpos); g:SetAngles(ang)
        g:DrawShadow(false)
        g:Spawn(); g:Activate()
        g:SetPos(gpos); g:SetAngles(ang)
        if g.SetGateGroup then g:SetGateGroup("U@#") end
        if g.SetWire then g:SetWire("Dialing Mode", -1) end
        g.AGPDestinyGate = true
        g.AGPDialFrom = ship   -- dialling energy by the distance from the ship, not from the parked interior (stargate_base CheckEnergy)
        -- (the ship flies: the dial menus get its place twice a second while it moves, not every 5 s)
        local tn = "AGPDialPos" .. g:EntIndex()
        timer.Create(tn, 0.5, 0, function() if IsValid(g) and g.AGPSendDialPos then g:AGPSendDialPos() else timer.Remove(tn) end end)
        g.AGPShipPowerFn = function(_, pay) return W.GatePower(ship, pay) end   -- it runs on the ship's reserve
        ship.AGPWalkGate = addPart(ship, g)
        -- its address: the one it had (dupe, save) if no other gate has it now, else a new random one like the gate
        -- tool's; set again a moment later (the paste's own gate list can still hold the old one at first)
        local want = data and data.addr ~= "" and data.addr or nil
        local function setAddr(try)
            if not IsValid(g) then return end
            local had = g:GetGateAddress() or ""
            if want and had ~= want then
                local taken = false
                for _, o in ipairs(ents.FindByClass("stargate_*")) do
                    if o ~= g and o.IsStargate and o.GetGateAddress and o:GetGateAddress() == want then taken = true end
                end
                if not taken then g:SetGateAddress(want) end
                ship.AGPWalkAddrLog = (ship.AGPWalkAddrLog or "") .. string.format("[%d %s->%s taken=%s] ", try, had, g:GetGateAddress() or "", tostring(taken))
            end
            local cur = g:GetGateAddress() or ""
            if cur == "" or cur:find("0", 1, true) then
                local s = newAddress(g)
                if s then g:SetGateAddress(s) end
            end
            if IsValid(ship) then W.StoreDupe(ship) end
        end
        timer.Simple(0.2, function() setAddr(1) end)
        timer.Simple(1.5, function() setAddr(2) end)
    end

    -- a static piece of the rooms (room model, transom, plug): drawn and solid like the map, never moves
    local function addPiece(ship, mdl, lp, yaw, name)
        local it = ship.AGPInterior
        local piece = ents.Create("agp_hatak_prop")
        if not IsValid(piece) then return end
        piece.PropModel = mdl
        place(it, piece, lp, yaw)
        piece:Spawn(); piece:Activate()
        place(it, piece, lp, yaw)
        piece.AGPPropName = name
        piece.AGPRoomPiece = true
        return addPart(ship, piece)
    end

    local function buildDoor(ship, d)
        local kind = DOORS[d.door or "destiny"]
        if not kind then return end
        local it = ship.AGPInterior
        if d.door == "destiny" and file.Exists(TRANSOM, "GAME") then addPiece(ship, TRANSOM, d.pos, d.yaw or 0, "transom") end
        local f = ents.Create("cap_doors_frame")
        if not IsValid(f) then return end
        f:SetModel(kind[1])
        f.DoorModel = kind[2]
        f.Owner = ship.Owner
        place(it, f, d.pos, d.yaw or 0)
        f:Spawn(); f:Activate()
        -- the frame's thin side along the way through (measured: its box), its bottom middle on the doorway
        local mn, mx = f:OBBMins(), f:OBBMaxs()
        local yaw = (d.yaw or 0) + (((mx.x - mn.x) > (mx.y - mn.y)) and 90 or 0)
        standOn(it, f, d.pos, yaw)
        if IsValid(f.Door) then
            f.Door:SetPos(f:GetPos()); f.Door:SetAngles(f:GetAngles())
            if f.SoundType then f:SoundType(kind[3]) end
            -- twice CAP's speed (its 2.3 s opening let a walking player reach the leaf long before it was open); busy only
            -- as long as the animation runs (CAP's fixed 2.5 s kept a door shut in your face when you turned back)
            local sq = f.Door:LookupSequence("open")
            local dur = sq and sq >= 0 and f.Door:SequenceDuration(sq) or 0
            f.Door.PlaybackRate = 2
            f.Door.Delay = math.Clamp((dur > 0 and dur or 2.4) / 2, 0.5, 2.5)
            f.AGPDoorAnim = f.Door.Delay
            addPart(ship, f.Door)
        end
        addPart(ship, f)
        f.AGPDoorway = it:LocalToWorld(d.pos + Vector(0, 0, 80))
        f.AGPDoorBase = it:LocalToWorld(d.pos)   -- the doorway's bottom middle, its way through and size (who opens it)
        f.AGPDoorFwd = it:LocalToWorldAngles(Angle(0, d.yaw or 0, 0)):Forward()
        f.AGPDoorHalfW, f.AGPDoorH = (d.w or 120) / 2, d.h or 160
        f.AGPDoorKind = d.door
        table.insert(ship.AGPWalkDoors, f)
    end

    -- the seats in the room models' chairs and beds: hidden prisoner pods; E on the room model near the point sits you
    -- down there (the room piece's OnUse picks the nearest seat to where you look)
    local function buildSeats(ship, P)
        local it = ship.AGPInterior
        for _, sd in ipairs(AGP.DestinyLayout.seats or {}) do
            local pt = P[sd.at]
            local room = ship.AGPWalkRooms[sd.at:match("^([%w_]+)%.") or ""]
            local seat = pt and ents.Create("prop_vehicle_prisoner_pod")
            if IsValid(seat) then
                seat:SetModel(CHAIR)
                seat:SetKeyValue("vehiclescript", "scripts/vehicles/prisoner_pod.txt")
                seat:SetKeyValue("limitview", "0")
                place(it, seat, pt[1] - Vector(0, 0, 14), pt[2] - 90)   -- a seat's front is its +Y; the point = top of the cushion
                seat:Spawn(); seat:Activate()
                seat:SetNoDraw(true); seat:DrawShadow(false)
                seat:SetNWEntity("AGPDestiny", ship)
                seat.AGPSeatPoint, seat.AGPSeatKind = pt, sd.kind
                if sd.kind == "helm" then seat.AGPDestinyChair = true; ship.AGPWalkChair = seat end
                if sd.kind == "iface" then seat:SetNWBool("AGPIface", true); ship.AGPWalkIface = seat end
                addPart(ship, seat)
                ship.AGPWalkSeats[#ship.AGPWalkSeats + 1] = seat
                if IsValid(room) then
                    room.AGPSeats = room.AGPSeats or {}
                    table.insert(room.AGPSeats, seat)
                    room.OnUse = function(r, user)
                        if user:InVehicle() then return end
                        local hit, best, bd = user:GetEyeTrace().HitPos, nil, 80 * 80
                        for _, st in ipairs(r.AGPSeats) do
                            local d = IsValid(st) and hit:DistToSqr(it:LocalToWorld(st.AGPSeatPoint[1])) or 1e12
                            if d < bd and not IsValid(st:GetDriver()) then best, bd = st, d end
                        end
                        if best then user:EnterVehicle(best)
                        elseif W.RoomUse and r:WorldToLocal(hit).z < 130 then W.RoomUse(ship, r, user) end   -- (the ship menu at the bridge consoles)
                    end
                elseif sd.kind == "helm" and not IsValid(room) then
                    seat:SetNoDraw(false)   -- placeholder bridge: the seat is the chair
                end
            end
        end
    end

    -- the props at the room points (kino dispensers, the interface room's console, shield emitter, power node, bar)
    local function buildProps(ship, P)
        local it = ship.AGPInterior
        for _, pr in ipairs(AGP.DestinyLayout.props or {}) do
            local pt = P[pr.at]
            if pt then
                local yaw = pt[2] + (pr.turn or 0)
                local at = pt[1] - Angle(0, yaw, 0):Forward() * (pr.back or 0)
                if pr.model then
                    if file.Exists(pr.model, "GAME") then
                        local e = addPiece(ship, pr.model, at, yaw, pr.at)
                        if IsValid(e) then standOn(it, e, at, yaw); e.AGPWalkProp = pr.at end
                    end
                elseif scripted_ents.GetStored(pr.class) then
                    local e = ents.Create(pr.class)
                    if IsValid(e) then
                        place(it, e, at + Vector(0, 0, pr.lift or 0), yaw)
                        e:Spawn(); e:Activate()
                        if not pr.lift then standOn(it, e, at, yaw) end
                        e.Owner = ship.Owner
                        e.AGPWalkProp = pr.at
                        addPart(ship, e)
                        if pr.class == "shield_core" then W.SetupEmitter(ship, e) end
                        if pr.class == "destiny_node" then ship.AGPWalkNode = e end
                    end
                end
            end
        end
    end

    --########## power: the shield room, the power node, recharging (admin settings at the top)
    local NODE_FULL, NODE_RATE = 100000, 2000   -- node energy for a full reserve; most it hands over a second (2 %)
    local SHIELD_ENGAGE, SHIELD_DRAIN = 500, 100   -- node energy for raising the shield / each second it is up (mode 0)
    local function cvOn(n) local c = GetConVar(n) return c and c:GetBool() end
    -- (W.TestShipPower: the tests switch the mode without touching the saved setting)
    local function shipPower() if W.TestShipPower ~= nil then return W.TestShipPower end return cvOn("agp_destiny_ship_power") end
    local function nodeEnergy(ship)
        local n = ship.AGPWalkNode
        if not (IsValid(n) and n.GetResource) then return 0 end
        return tonumber(n:GetResource("energy")) or 0
    end
    W.NodeEnergy = nodeEnergy
    local function state(ship) return AGP.DestinyMenu and AGP.DestinyMenu.State and AGP.DestinyMenu.State(ship) end

    -- the shield room's emitter (CAP shield_core) is the ship's shield generator: E on it raises / lowers the hull's
    -- shield (the same one as G at the helm and the ship menu), it opens while the shield is up. It makes no bubble of
    -- its own (a bubble in the parked inside protected nothing; it said "not enough energy 500" on E).
    function W.ShieldRoomSet(ship, on, ply)
        if on == nil then on = not ship.AGPShielded end
        if not AGP.ShipShieldToggle then return end
        if on and not ship.AGPShielded then
            local s = state(ship)
            if W.MayFly and IsValid(ply) and not W.MayFly(ship, ply) then say(ply, "agp_dstm_t_locked", "The bridge is locked (master code).") return end
            if s and not s.alloc.shield then say(ply, "agp_dst_shield_off", "The shields are switched off (ship menu, STATUS).") return end
            if shipPower() then
                if s and s.power <= 0.005 then say(ply, "agp_dst_shield_nopower", "The ship has no power left for the shield.") return end
            elseif nodeEnergy(ship) < SHIELD_ENGAGE then
                say(ply, "agp_dst_shield_node", "No energy at the shield room's power node: link a ZPM or generator to it.")
                return
            end
        end
        if (ship.AGPShielded == true) == on then return end
        AGP.ShipShieldToggle(ship, on)
        if (ship.AGPShielded == true) == on then
            say(ply, on and "agp_dst_shield_up" or "agp_dst_shield_down", on and "The ship's shield is up." or "The ship's shield is down.")
        end
    end
    function W.SetupEmitter(ship, e)
        ship.AGPWalkEmitter = e
        e.AGPShownOn = false
        e.Use = function(self, act)
            if not (IsValid(act) and act:IsPlayer()) or (self.AGPNextUse or 0) > CurTime() then return end
            self.AGPNextUse = CurTime() + 1
            W.ShieldRoomSet(ship, nil, act)
        end
        e.Status = function(self, on) W.ShieldRoomSet(ship, on and true or false, nil) end   -- (Wire Activate, numpad)
        e.Toggle = function() W.ShieldRoomSet(ship, nil, nil) end
        e.ShowOutput = function(self)   -- (its hover box and Wire: the ship's shield and reserve, not its own bubble)
            local s = AGP.DestinyMenu and IsValid(ship) and AGP.DestinyMenu.State(ship)
            local pct = math.floor((s and s.power or 0) * 100 + 0.5)
            self:SetNWInt("HUD_Enable", (IsValid(ship) and ship.AGPShielded) and 1 or 0)
            self:SetNWInt("HUD_Percent", pct)
            if self.SetWire then self:SetWire("Strength", pct) end
        end
    end

    -- the gate aboard, when "Stargates draw energy" is on and a power addon runs: opening it takes 2 % of the reserve,
    -- holding it open 0.05 % a second (agp_destiny_ship_power 0: the same share of a full power node's energy, from the
    -- node). Off with the Gate switch of the STATUS page. Its own power network, if it is linked to one, comes first.
    -- (it had no source at all: with a power addon the gate could not be dialled out)
    local GATE_OPEN, GATE_HOLD = 0.02, 0.0005
    function W.GatePower(ship, pay)
        if not IsValid(ship) then return false end
        local s = state(ship)
        if not s or not s.alloc.gate then return false end
        local need, now = GATE_OPEN, CurTime()
        local dt = now - (ship.AGPGatePaidT or -100)
        if dt < 5 then need = GATE_HOLD * dt end   -- open already
        if shipPower() then
            if s.power < need then return false end
            if pay then s.power = math.max(0, s.power - need) end
        else
            if nodeEnergy(ship) < math.max(1, need * NODE_FULL) then return false end
            if pay then ship.AGPWalkNode:ConsumeResource("energy", need * NODE_FULL) end
        end
        if pay then ship.AGPGatePaidT = now end
        return true
    end

    -- every second: the emitter follows the ship's shield; mode 0: the shield takes its energy from the node; the node's
    -- energy (ZPM, generator ...) fills the reserve; maps without a star: the reserve slowly fills by itself
    function W.PowerThink(ship)
        local s = state(ship)
        local e = ship.AGPWalkEmitter
        local up = ship.AGPShielded == true
        if not shipPower() then
            if up then
                local need = ship.AGPDstShieldWas and SHIELD_DRAIN or SHIELD_ENGAGE
                local n = ship.AGPWalkNode
                if nodeEnergy(ship) >= need and IsValid(n) then
                    n:ConsumeResource("energy", need)
                elseif AGP.ShipShieldToggle then
                    AGP.ShipShieldToggle(ship, false)
                    up = false
                    local M = AGP.DestinyMenu
                    for _, p in ipairs(M and M.Aboard and M.Aboard(ship) or {}) do
                        say(p, "agp_dst_shield_nonode", "Shield down: no energy at the shield room's power node.")
                    end
                end
            end
        end
        ship.AGPDstShieldWas = up
        if IsValid(e) and e.AGPShownOn ~= up and not e.Anim then
            e.AGPShownOn = up
            if e.EmmiterAnimation then e:EmmiterAnimation(up) end
            e:SetSkin(up and 1 or 0)
        end
        if IsValid(e) and e.ShowOutput then e:ShowOutput() end   -- (its hover box: the ship's shield and reserve)
        if not s then return end
        local gain = 0
        if cvOn("agp_destiny_recharge_nostar") and #(AGP.LS and AGP.LS.Stars or {}) == 0 then gain = 0.001 end
        local room = 1 - (s.power + gain)
        local have = nodeEnergy(ship) - ((up and not shipPower()) and SHIELD_DRAIN * 10 or 0)   -- (mode 0: keeps the shield going)
        if room > 0.0005 and have > 1 and IsValid(ship.AGPWalkNode) then
            local take = math.min(have, room * NODE_FULL, NODE_RATE)
            ship.AGPWalkNode:ConsumeResource("energy", take)
            gain = gain + take / NODE_FULL
            ship.AGPDstNodeGain = take   -- (tests read it)
        else
            ship.AGPDstNodeGain = 0
        end
        s.power = math.Clamp(s.power + gain, 0, 1)
    end
    timer.Create("AGP.DestinyWalkPower", 1, 0, function()
        for _, ship in ipairs(ents.FindByClass("sg_vehicle_destiny")) do
            if ship.AGPWalkIn and IsValid(ship.AGPInterior) then W.PowerThink(ship) end
        end
    end)

    --########## kinos: out of the gate room's kino dispenser (inside the ship, the gate is the way out) or straight
    -- through the ship's open gate; the remote flies it, the kino room's screen and the ship menu show it
    function W.KinoLaunch(ship, ply, through)
        if not (IsValid(ship) and IsValid(ply)) then return end
        local it, P, g = ship.AGPInterior, ship.AGPWalkPoints or {}, ship.AGPWalkGate
        local pos, vel
        if through then
            if not (IsValid(g) and g.IsOpen and g.Outbound) then say(ply, "agp_dstm_t_kino_gate", "Dial out first: the kino goes through an open gate.") return end
            pos, vel = g:GetPos() + g:GetForward() * 120, -g:GetForward() * 260   -- (the gate's front faces the room)
        elseif IsValid(it) and P["gate.kino"] then
            -- (it comes up in the room's middle, level with the dispenser, facing the gate: the dispenser stands beside
            -- the stairs, and a kino started there looks into the steps and cannot move)
            local pt = P["gate.kino"]
            local function free(x) return x:GetClass() ~= "kino_dispenser" and x:GetClass() ~= "kino_ball" and not x:IsPlayer() end
            pos = it:LocalToWorld(Vector(pt[1].x, 0, pt[1].z + 90))
            if util.TraceHull({ start = pos, endpos = pos, mins = Vector(-14, -14, -14), maxs = Vector(14, 14, 14), filter = free }).StartSolid and P["gate.spawn"] then
                pos = it:LocalToWorld(P["gate.spawn"][1] + Vector(0, 0, 80))
            end
            local toGate = IsValid(g) and (g:GetPos() - pos) or it:GetForward() * -1
            toGate.z = 0
            vel = toGate:GetNormalized() * 20
        else   -- (no inside on this map: before the bow)
            local mn, mx = ship:OBBMins(), ship:OBBMaxs()
            pos, vel = ship:LocalToWorld(Vector(mx.x + 150, 0, (mn.z + mx.z) / 2)), ship:GetForward() * 150
        end
        if IsValid(ship.AGPDstKino) then ship.AGPDstKino:Remove() end
        local k = ents.Create("kino_ball")
        if not IsValid(k) then return end
        k:SetModel("models/Boba_Fett/kino/kino.mdl")   -- (as the kino dispenser does: its physics needs the model)
        k:SetPos(pos); k:SetAngles(vel:Angle())
        k.Owner = ply
        k:Spawn(); k:Activate()
        if k.CPPISetOwner then k:CPPISetOwner(ply) end
        local ph = k:GetPhysicsObject()
        if IsValid(ph) then ph:EnableMotion(true); ph:Wake(); ph:SetVelocity(vel) end   -- (it came out frozen: the remote could not move it)
        if through then   -- on into the event horizon (its motion controller would stop it)
            local t0, id = CurTime(), "AGP.DestinyKino" .. k:EntIndex()
            hook.Add("Tick", id, function()
                if not IsValid(k) or CurTime() - t0 > 3 or k:GetPos():Distance(pos) > 600 or k.IsControlled then hook.Remove("Tick", id) return end
                local p2 = k:GetPhysicsObject()
                if IsValid(p2) and p2:IsMotionEnabled() then p2:SetVelocity(vel)
                else k:SetPos(k:GetPos() + vel * FrameTime()) end   -- (frozen by the engine up here: moved by hand)
            end)
        end
        ship.AGPDstKino = k
        ship:SetNWEntity("AGPDstKino", k)
        if not ply:HasWeapon("kinoremote") then ply:Give("kinoremote") end
        local w = ply:GetWeapon("kinoremote")
        if IsValid(w) then   -- the remote in the flying mode, in his hand
            w.AttackMode = 1; w:SetNWInt("Mode", 1); ply._KinoRemoteMode = 1
            ply:SelectWeapon("kinoremote")
        end
        say(ply, "agp_dst_kino_out", "Kino out. Remote: left click = fly it (WASD, Space / Ctrl, Shift fast), left click again = back.")
        return k
    end

    -- the rooms, gate, chair, windows, doors, clocks; false when the map has no room for it
    function W.Build(ship, ply, data)
        local I, L = AGP.Interior, AGP.DestinyLayout
        local mn, mx = I.LayoutBounds(L)
        local spot = I.FindSpot(mn, mx, ship:GetPos(), 9000, function(e) return e == ship or e.AGPShip == ship end)
        if not spot then return false end
        local it = ents.Create("agp_destiny_interior")
        if not IsValid(it) then return false end
        it:SetPos(spot); it:SetAngles(Angle(0, 0, 0))
        it.AGPShip = ship
        it:Spawn(); it:Activate()
        it:SetNWEntity("AGPShip", ship)
        it.NoDissolve = true
        local owner = ship.CPPIGetOwner and ship:CPPIGetOwner()
        if it.CPPISetOwner and IsValid(owner) then it:CPPISetOwner(owner) end
        ship.AGPInterior = it
        ship:SetNWEntity("AGPInterior", it)
        ship.AGPWalkParts, ship.AGPWalkPortals, ship.AGPWalkDoors, ship.AGPWalkClocks, ship.AGPWalkRooms, ship.AGPWalkSeats = {}, {}, {}, {}, {}, {}
        -- room models (when they are there): static pieces
        for _, r in ipairs(L.rooms) do
            local mdl = AGP.Interior.RoomModel(r)
            if mdl then ship.AGPWalkRooms[r.name] = addPiece(ship, mdl, r.origin or Vector(0, 0, 0), r.yaw or 0, "room " .. r.name) end
        end
        local P = W.Points(ship)
        ship.AGPWalkPoints = P
        for _, w in ipairs(L.windows or {}) do buildWindow(ship, w) end
        buildGate(ship, ply, P, data)
        if P.console then
            local c = ents.Create("destiny_console")
            if IsValid(c) then
                -- the point's forward is the way its user looks (at the gate): the console's front faces the user
                place(it, c, P.console[1], P.console[2] + 180)
                c:Spawn(); c:Activate()
                standOn(it, c, P.console[1], P.console[2] + 180)
                c.Owner = ship.Owner
                addPart(ship, c)
            end
        end
        buildSeats(ship, P)
        buildProps(ship, P)
        for k, v in SortedPairs(P) do
            if k:find("^[%w_]+%.clock_") then
                local c = ents.Create("destiny_timer")
                local lp = v[1]
                if v.front then   -- on the wall face in front of the point (traced: the room model's own surface)
                    local room = ship.AGPWalkRooms[k:match("^([%w_]+)%.")]
                    local dir = Angle(0, v[2], 0):Forward()
                    local tr = util.TraceLine({ start = it:LocalToWorld(lp + dir * 200), endpos = it:LocalToWorld(lp - dir * 120),
                        filter = function(x) return x == room end, ignoreworld = true })
                    if tr.Hit then lp = it:WorldToLocal(tr.HitPos) end
                end
                if IsValid(c) then
                    c.AGPFrontClock = v.front
                    place(it, c, lp, v[2])
                    c:Spawn(); c:Activate()
                    clockOnWall(it, c, lp, v[2])
                    c.Use = function() end   -- the ship sets it (FTL countdown), not the crew
                    table.insert(ship.AGPWalkClocks, addPart(ship, c))
                end
            end
        end
        -- the doors of the layout; a room model's doorway that has none leads nowhere: closed with a plug
        local ways = {}
        for _, d in ipairs(L.doorways or {}) do
            if not d.need or IsValid(ship.AGPWalkRooms[d.need]) then ways[#ways + 1] = d; buildDoor(ship, d) end
        end
        for k, v in SortedPairs(P) do
            local room = k:match("^([%w_]+)%.door_")
            if room and IsValid(ship.AGPWalkRooms[room]) then
                local used = false
                for _, d in ipairs(ways) do if d.pos:DistToSqr(v[1]) < 24 * 24 then used = true end end
                if not used and file.Exists(PLUG, "GAME") then addPiece(ship, PLUG, v[1], v[2], "plug " .. k) end
            end
        end
        I.CollectChildren(it)
        return true
    end

    -- the dupe / save data: walk-in, and the gate's address (it comes back with it)
    function W.StoreDupe(ship)
        local g = ship.AGPWalkGate
        local addr = IsValid(g) and g.GetGateAddress and g:GetGateAddress() or (ship.AGPWalkData and ship.AGPWalkData.addr) or ""
        ship.AGPWalkData = { v = 1, addr = addr }
        duplicator.StoreEntityModifier(ship, "AGPDestinyWalkIn", ship.AGPWalkData)
    end

    -- make a Destiny walk-in (spawn entry, dupe / save paste)
    function W.Make(ship, ply, data)
        if not IsValid(ship) or ship.AGPWalkIn then return end
        ship.AGPWalkIn = true
        ship:SetNWBool("AGPWalkIn", true)
        ship.AGPWalkData = { v = 1, addr = data and data.addr or "" }
        duplicator.StoreEntityModifier(ship, "AGPDestinyWalkIn", ship.AGPWalkData)
        if W.Build(ship, ply, data) then
            ship.AGPHyperTravel = true   -- FTL as a short trip (the plain Destiny keeps its instant jump)
            ship:SetNWBool("AGPWalkInside", true)
        else
            say(ply, "agp_dst_walk_noroom", "No free room on this map for the walk-in Destiny's inside: fly it with E.")
        end
    end

    -- E on the hull of a walk-in Destiny: how to get in
    function W.UseHull(ship, ply)
        if (ply.AGPDestinyHint or 0) > CurTime() then return end
        ply.AGPDestinyHint = CurTime() + 3
        local g = ship.AGPWalkGate
        local addr = IsValid(g) and g:GetGateAddress() or ""
        say(ply, "agp_dst_walk_use", "Walk in through its Stargate (%s), then fly it from the bridge chair.", addr ~= "" and addr or "?")
    end

    -- the pilot gets up: standing beside the bridge chair (not beside the hull); also out of the other seats (cp)
    function W.PutBack(ship, ply, cp)
        local it, P = ship.AGPInterior, ship.AGPWalkPoints
        cp = cp or (P and P.chair)
        if not (IsValid(it) and cp) then return end
        local f = Angle(0, cp[2], 0):Forward()
        local r = Angle(0, cp[2], 0):Right()
        local spot
        for _, o in ipairs({ f * 70, r * 60, -r * 60, f * 100, -f * 70 }) do
            -- from above, down onto whatever floor is there (the chair stands on a dais)
            local p = it:LocalToWorld(cp[1] + o + Vector(0, 0, 40))
            local tr = util.TraceHull({ start = p, endpos = p - Vector(0, 0, 120), mins = Vector(-16, -16, 0), maxs = Vector(16, 16, 72), mask = MASK_PLAYERSOLID, filter = ply })
            if not tr.StartSolid and tr.Hit then spot = tr.HitPos + Vector(0, 0, 1) break end
        end
        spot = spot or it:LocalToWorld(cp[1] + Vector(0, 0, 20))
        ply:SetPos(spot)
        ply:SetEyeAngles(Angle(0, it:LocalToWorldAngles(Angle(0, cp[2], 0)).y, 0))
        ply:SetVelocity(-ply:GetVelocity())
    end

    -- loose things aboard (props, a player's own build, a body) go to their place in the hull: left in the parked inside
    -- they fell the whole height of the map when the ship was removed or destroyed. A welded build moves as one.
    local function moveLoose(ship, it)
        local mn, mx = it:WorldSpaceAABB()
        local done = {}
        for _, e in ipairs(ents.FindInBox(mn, mx)) do
            if IsValid(e) and not done[e] and e.AGPShip == nil and e ~= it and not IsValid(e:GetParent())
                and not (e:IsPlayer() or e:IsNPC() or e:IsWeapon()) and e:GetMoveType() == MOVETYPE_VPHYSICS then
                local from, fromAng = e:GetPos(), e:GetAngles()
                local to = W.ToHull(ship, from)
                local toAng = ship:LocalToWorldAngles(it:WorldToLocalAngles(fromAng))
                for _, v in pairs(constraint.GetAllConstrainedEntities(e) or { e }) do
                    if IsValid(v) and not done[v] and v.AGPShip == nil and not IsValid(v:GetParent()) then
                        done[v] = true
                        local lp, la = WorldToLocal(v:GetPos(), v:GetAngles(), from, fromAng)
                        local np, na = LocalToWorld(lp, la, to, toAng)
                        v:SetPos(np); v:SetAngles(na)
                        local ph = v:GetPhysicsObject()
                        if IsValid(ph) then ph:SetVelocity(ship:GetVelocity()); ph:Wake() end
                    end
                end
            end
        end
    end

    -- the ship goes: destroyed (Bang) = nobody aboard survives; removed = everyone steps out beside the hull
    function W.Removed(ship)
        local it = ship.AGPInterior
        if IsValid(it) then
            moveLoose(ship, it)
            if ship.Done or ship.AGPDestroyed then
                AGP.Interior.KillAboard(it, ship, function(p) return W.ToHull(ship, p) end, ship:GetPos())
            else
                AGP.Interior.Evacuate(it, ship)
            end
        end
        for _, p in ipairs(ship.AGPWalkPortals or {}) do if IsValid(p) then p:Remove() end end
        for _, e in ipairs(ship.AGPWalkParts or {}) do if IsValid(e) then e:Remove() end end
        for _, e in ipairs(ents.GetAll()) do   -- anything else that belongs to it (a gate's own extras)
            if IsValid(e) and e.AGPShip == ship and not e:IsPlayer() and e ~= ship then e:Remove() end
        end
        if IsValid(it) then it:Remove() end
    end

    -- the countdown clocks: secs to go (0 = stopped at 00:00)
    local function setClock(c, secs)
        if not IsValid(c) or not c.TriggerInput then return end
        secs = math.max(0, math.ceil(secs))
        c:TriggerInput("Count Up", 0)
        c:TriggerInput("Minutes", math.floor(secs / 60))
        c:TriggerInput("Seconds", secs % 60)
        c:TriggerInput("Reset", 1)
        if secs > 0 then timer.Simple(0.3, function() if IsValid(c) then c:TriggerInput("Count", 1) end end) end
    end

    function W.SetClocks(ship, secs)
        for _, c in ipairs(ship.AGPWalkClocks or {}) do setClock(c, secs) end
    end

    -- does player p want through door frame f? A step in front of the doorway (within its width, either side), or
    -- heading into it fast enough to reach that step within the opening time T (+0.3 s). Held open a little further
    -- (open = true) so it does not flap as he stands at the edge.
    local STEP = 56
    function W.DoorWants(f, p, T, open)
        local base, fw = f.AGPDoorBase, f.AGPDoorFwd
        if not (base and fw) then return p:GetPos():DistToSqr(f.AGPDoorway) < 150 * 150 end
        local rt = Vector(-fw.y, fw.x, 0)
        local rel = p:GetPos() - base
        if rel.z < -60 or rel.z > (f.AGPDoorH or 160) then return false end   -- (another floor)
        local along, side = rel:Dot(fw), rel:Dot(rt)
        local hw = (f.AGPDoorHalfW or 60) + 16 + (open and 16 or 0)
        local step = STEP + (open and 30 or 0)
        if math.abs(side) <= hw and math.abs(along) <= step then return true end
        if p:InVehicle() or math.abs(along) > 700 then return false end
        local v = p:GetVelocity()
        local va, vs = v:Dot(fw), v:Dot(rt)
        if along * va >= 0 or math.abs(va) < 40 then return false end   -- not moving towards the doorway
        local t = math.max(0, (math.abs(along) - step) / math.abs(va))
        if t > T + 0.3 then return false end
        return math.abs(side + vs * t) <= hw
    end

    -- the door's lock: true = sealed room (ship menu), "bridge" = the bridge's cog door while the bridge is locked
    -- (master code: only who may command passes), false = free
    function W.DoorLocked(ship, f)
        if W.DoorSealed and W.DoorSealed(ship, f) then return true end
        if f.AGPDoorKind == "cog" and ship.AGPDst and ship.AGPDst.locked then return "bridge" end
        return false
    end

    -- lock / unlock sounds (series door sounds): the door itself makes them in the world; the player who locked it from
    -- far away (ship menu) hears one copy in his ears - only one of the two, never both
    W.SND_LOCK, W.SND_UNLOCK, W.SND_DENIED = "door/dest_door_lock.wav", "door/dest_door_button.wav", "gmod4phun/dest_door_lock_new.wav"
    W.HEAR = 900   -- (sound level 75: about how far the door's own sound carries)
    util.AddNetworkString("AGP_DstLockSnd")
    function W.LockedBy(ship, ply)   -- called by the ship menu right before it locks / unlocks
        if IsValid(ship) then ship.AGPDstLocker, ship.AGPDstLockerT = ply, CurTime() end
    end
    local function lockers(ship)
        local t, now = {}, CurTime()
        if IsValid(ship.AGPDstLocker) and now - (ship.AGPDstLockerT or 0) < 2 then return { ship.AGPDstLocker } end
        for _, p in ipairs(player.GetAll()) do   -- (no word from the menu: whoever just used it on this ship)
            if p.AGPDstMenuShip == ship and now - (p.AGPDstMenuT or 0) < 2 then t[#t + 1] = p end
        end
        return t
    end
    function W.LockSounds(ship, f, locked)
        if f.AGPWasLocked == nil then f.AGPWasLocked = locked return end   -- (built: no sound)
        if f.AGPWasLocked == locked then return end
        f.AGPWasLocked = locked
        local snd = locked and W.SND_LOCK or W.SND_UNLOCK
        local d = f.Door
        -- a door that is open shuts first (its close sound), the lock clunks once it is shut
        local delay = (locked and IsValid(d) and d.Open) and ((d.Delay or 1.2) + 0.2) or 0
        timer.Simple(delay, function()
            if not IsValid(f) then return end
            f:EmitSound(snd, 75, 100)
            f.AGPLockLog = string.format("%.1f %s", CurTime(), locked and "lock" or "unlock")   -- (tests read it)
        end)
        -- one copy for the player who locked it, when he is too far to hear any of the doors that changed (once per
        -- change, not per door: the doors of this pass are collected first)
        f.AGPLockChangedAt = CurTime()
        if (ship.AGPDstLockSndAt or 0) >= CurTime() then return end
        ship.AGPDstLockSndAt = CurTime() + 0.3
        local lk = lockers(ship)
        timer.Simple(0.1, function()
            if not IsValid(ship) then return end
            for _, p in ipairs(lk) do
                local heard = false
                for _, o in ipairs(ship.AGPWalkDoors or {}) do
                    if IsValid(o) and IsValid(p) and (o.AGPLockChangedAt or -1) >= CurTime() - 0.4 and o:GetPos():DistToSqr(p:GetPos()) < W.HEAR * W.HEAR then heard = true end
                end
                if IsValid(p) and not heard then
                    net.Start("AGP_DstLockSnd"); net.WriteString(snd); net.Send(p)
                    p.AGPDstLockSndLog = snd   -- (tests read it)
                end
            end
        end)
    end

    -- every 0.2 s from the interior's Think: doors open as someone walks up and close behind them; dupe data current
    function W.InteriorThink(it, ship)
        it.AGPThinks = (it.AGPThinks or 0) + 1
        for _, st in ipairs(ship.AGPWalkSeats or {}) do   -- the infirmary beds heal (5 HP a second)
            local d = IsValid(st) and st.AGPSeatKind == "bed" and st:GetDriver()
            if IsValid(d) and d:Alive() and d:Health() < d:GetMaxHealth() then d:SetHealth(math.min(d:GetMaxHealth(), d:Health() + 1)) end
        end
        local now = CurTime()
        for _, f in ipairs(ship.AGPWalkDoors or {}) do
            local d = IsValid(f) and f.Door
            if IsValid(d) and f.AGPDoorway then
                -- (doors opened from far too far, also for people only walking past) opens for someone a step in
                -- front of the doorway, or someone heading into it who gets there before it could open; walking
                -- past (along the wall, across a crossing) opens nothing
                local T = f.AGPDoorAnim or 1.2
                local locked = W.DoorLocked(ship, f)
                local near, denied = false, false
                for _, p in ipairs(player.GetAll()) do
                    if p:Alive() and W.DoorWants(f, p, T, d.Open == true) then
                        if locked == true or (locked == "bridge" and not (W.MayFly and W.MayFly(ship, p))) then denied = p
                        else near = true break end
                    end
                end
                W.LockSounds(ship, f, locked and true or false)
                if denied and not near and (f.AGPDeniedAt or 0) < now and not d.Open then   -- shut for him: the lock clunks
                    f.AGPDeniedAt = now + 2.5
                    f:EmitSound(W.SND_DENIED, 70, 100)
                    if (denied.AGPDstDoorHint or 0) < now then
                        denied.AGPDstDoorHint = now + 6
                        if locked == "bridge" then say(denied, "agp_dstm_t_locked", "The bridge is locked (master code).")
                        else say(denied, "agp_dst_walk_sealed", "This room is sealed (ship menu, STATUS).") end
                    end
                end
                if d.AGPSolidOpening and (not d.Open or d:GetCycle() >= 0.6) then
                    d.AGPSolidOpening = nil
                    if d.Open then d:SetNotSolid(true) end
                end
                if near ~= (d.Open == true) and d.CanDoAnim then
                    f:Toggle()
                    d:SetPlaybackRate(d.PlaybackRate or 1)   -- (CAP sets it before ResetSequence, which puts it back to 1)
                    -- (CAP makes the leaf passable the moment it starts to open: it blocks until it is mostly open)
                    if d.Open then d:SetNotSolid(false); d.AGPSolidOpening = true end
                    local nd = 1e9
                    for _, p in ipairs(player.GetAll()) do nd = math.min(nd, p:GetPos():Distance(f.AGPDoorway)) end
                    f.AGPDoorLog = string.format("%.1f %s %d", CurTime(), near and "open" or "close", nd)   -- (the last change: tests read it)
                end
            end
        end
        if (ship.AGPWalkDupeAt or 0) < CurTime() then
            ship.AGPWalkDupeAt = CurTime() + 5
            local g = ship.AGPWalkGate
            if IsValid(g) and ship.AGPWalkData and (g:GetGateAddress() or "") ~= ship.AGPWalkData.addr then W.StoreDupe(ship) end
        end
    end

    -- sitting down in the bridge chair = taking the helm (the ship's own controls, camera and HUD)
    hook.Add("PlayerEnteredVehicle", "AGP.DestinyChair", function(ply, veh)
        if not (IsValid(veh) and veh.AGPDestinyChair) then return end
        local ship = veh.AGPShip
        if not IsValid(ship) then return end
        if ship.Inflight then say(ply, "agp_dst_walk_busy", "Someone else is flying the ship.") return end
        if W.MayFly and not W.MayFly(ship, ply) then   -- the master code (ship menu)
            say(ply, "agp_dstm_t_locked", "The bridge is locked (master code).")
            timer.Simple(0, function() if IsValid(ply) and ply:GetVehicle() == veh then ply:ExitVehicle() end end)
            return
        end
        timer.Simple(0, function()
            if not (IsValid(ply) and IsValid(ship) and IsValid(veh)) or ply:GetVehicle() ~= veh or ship.Inflight then return end
            ply:ExitVehicle()
            ship:Enter(ply)
        end)
    end)

    -- the interface chair: the ship seen from outside; getting up from it or a bed: beside it
    hook.Add("PlayerEnteredVehicle", "AGP.DestinySeats", function(ply, veh)
        if IsValid(veh) and veh.AGPSeatKind == "iface" then say(ply, "agp_dst_walk_iface", "The chair shows you the ship from outside. E: get up.") end
    end)
    hook.Add("PlayerLeaveVehicle", "AGP.DestinySeats", function(ply, veh)
        if not (IsValid(veh) and (veh.AGPSeatKind == "iface" or veh.AGPSeatKind == "bed") and IsValid(veh.AGPShip)) then return end
        local ship, pt = veh.AGPShip, veh.AGPSeatPoint
        timer.Simple(0, function() if IsValid(ply) and IsValid(ship) and not ply:InVehicle() then W.PutBack(ship, ply, pt) end end)
    end)
    hook.Add("SetupPlayerVisibility", "AGP.DestinyIface", function(ply)
        local veh = ply:GetVehicle()
        if IsValid(veh) and veh.AGPSeatKind == "iface" and IsValid(veh.AGPShip) then AddOriginToPVS(veh.AGPShip:GetPos()) end
    end)

    -- FTL trip (agp_ship_hyperdrive.lua): the clocks count to the drop-out; the crew hears and feels the jump
    hook.Add("AGP_ShipHyperTravel", "AGP.DestinyFTL", function(ship, secs, on)
        local it = ship.AGPWalkIn and ship.AGPInterior
        if not IsValid(it) then return end
        for _, c in ipairs(ship.AGPWalkClocks or {}) do setClock(c, on and secs or 0) end
        local P = ship.AGPWalkPoints or {}
        for _, k in ipairs({ "chair", "gate" }) do
            if P[k] then sound.Play(on and "eap/hyperespace/destiny_ftl_jump_in.wav" or "eap/hyperespace/destiny_ftl_jump_out.wav", it:LocalToWorld(P[k][1] + Vector(0, 0, 100)), 90) end
        end
        util.ScreenShake(it:WorldSpaceCenter(), on and 3 or 5, 5, on and 1.5 or 1, it:BoundingRadius() + 300)
    end)

    duplicator.RegisterEntityModifier("AGPDestinyWalkIn", function(ply, ent, data)
        if not (IsValid(ent) and ent:GetClass() == "sg_vehicle_destiny") then return end
        timer.Simple(0, function() if IsValid(ent) and not ent.AGPWalkIn then W.Make(ent, ply, data) end end)   -- (where the paste puts it)
    end)
end

if CLIENT then
    -- the lock sound for the player who locked a door from too far away to hear the door itself
    net.Receive("AGP_DstLockSnd", function() surface.PlaySound(net.ReadString()) end)

    -- the kino room's screen: what the ship's kino sees (render target, 20 pictures a second, only while someone is
    -- in front of it). Interior units: on the kino room's far wall, facing into the room.
    W.KinoScreen = { pos = Vector(1630, 380, 150), yaw = 180, w = 112, h = 63 }   -- (hangs in front of the wall's pipes)
    local rt, rtMat
    local function kinoRT()
        if not rt then
            rt = GetRenderTarget("AGPDstKinoView", 512, 288)
            rtMat = CreateMaterial("AGPDstKinoViewMat", "UnlitGeneric", { ["$basetexture"] = rt:GetName(), ["$model"] = "1" })
        end
        return rt, rtMat
    end
    local function screenNear(eye)
        eye = eye or EyePos()
        for _, it in ipairs(ents.FindByClass("agp_destiny_interior")) do
            if IsValid(it) and not it:IsDormant() then
                local sp = it:LocalToWorld(W.KinoScreen.pos)
                if eye:DistToSqr(sp) < 650 * 650 then
                    local ship = it:GetNWEntity("AGPShip")
                    local k = IsValid(ship) and ship:GetNWEntity("AGPDstKino") or NULL
                    return it, (IsValid(k) and k:GetClass() == "kino_ball") and k or nil, sp
                end
            end
        end
    end
    W.KinoScreenNear = screenNear
    local nextPic, busy = 0, false
    hook.Add("RenderScene", "AGP.DestinyKinoScreen", function(origin)
        if busy or AGP_PORTAL_DRAWING or RealTime() < nextPic then return end
        local it, k = screenNear(origin)   -- (EyePos is not this frame's yet here)
        if not (it and k) then return end
        nextPic = RealTime() + 0.05
        local r = kinoRT()
        busy = true
        render.PushRenderTarget(r)
        render.Clear(0, 0, 0, 255, true, true)
        AGP.RenderView(AGP.KinoView(k, { x = 0, y = 0, w = 512, h = 288,
            fov = 75, aspect = 512 / 288, drawviewmodel = false, drawhud = false, dopostprocess = false, drawmonitors = false }))
        render.PopRenderTarget()
        busy = false
        W.KinoPics = (W.KinoPics or 0) + 1   -- (tests read it)
    end)
    hook.Add("PostDrawOpaqueRenderables", "AGP.DestinyKinoScreen", function(depth, sky)
        if depth or sky or busy then return end   -- (also in the doorway views; never in its own picture)
        local it, k, sp = screenNear()
        if not it then return end
        local S = W.KinoScreen
        W.KinoScreenDrawn = RealTime()   -- (tests read it)
        local n = it:LocalToWorldAngles(Angle(0, S.yaw, 0)):Forward()
        local c = sp + n * 1.5
        -- frame and picture as quads facing the room (render.DrawQuadEasy: no 3D2D orientation to get wrong)
        render.SetColorMaterial()
        render.DrawQuadEasy(c - n * 0.5, n, S.w + 8, S.h + 8, Color(18, 24, 30, 255), 0)
        if k then
            local _, m = kinoRT()
            render.SetMaterial(m)
            render.DrawQuadEasy(c, n, S.w, S.h, color_white, 180)
        else
            render.DrawQuadEasy(c, n, S.w, S.h, Color(0, 0, 0, 255), 0)
        end
        local ang = (-n):Cross(Vector(0, 0, 1)):AngleEx(n)   -- (text: x to the viewer's right, seen from the room side)
        local sc = 0.25
        local W2, H2 = S.w / sc, S.h / sc
        cam.Start3D2D(c + n * 0.3, ang, sc)
            if k then
                draw.SimpleText("KINO", "DermaLarge", -W2 / 2 + 14, -H2 / 2 + 8, Color(110, 190, 255, 200))
            else
                draw.SimpleText(AGP.L and AGP.L("agp_dst_kino_none", "no kino out") or "no kino out", "DermaLarge", 0, 0, Color(90, 130, 170), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            end
        cam.End3D2D()
    end)

    -- the interface chair: the view goes out to the ship (look around it with the mouse)
    hook.Add("CalcVehicleView", "AGP.DestinyIface", function(veh, ply, view)
        if not (IsValid(veh) and veh:GetNWBool("AGPIface")) then return end
        local ship = veh:GetNWEntity("AGPDestiny")
        if not IsValid(ship) or ship:IsDormant() then return end
        view.origin = ship:WorldSpaceCenter() - view.angles:Forward() * ship:BoundingRadius() * 1.25 + Vector(0, 0, ship:BoundingRadius() * 0.1)
        view.drawviewer = false
        return view
    end)

    -- the windows during an FTL trip: the blue-white streaks of the series instead of the view outside
    local matBeam = Material("effects/laser1")
    local function drawStreaks(it, w, t, a)
        local ang = it:LocalToWorldAngles(Angle(0, w.yaw or 0, 0))
        local fwd, right, up = ang:Forward(), ang:Right(), ang:Up()
        local c = it:LocalToWorld(w.pos) - fwd * 0.8
        render.SetColorMaterial()
        render.DrawQuadEasy(c, -fwd, w.w, w.h, Color(3, 7, 20, 255 * a), 0)
        render.SetMaterial(matBeam)
        local hw, hh = w.w / 2, w.h / 2
        local R = math.max(hw, hh) * 1.15
        local cc = c - fwd * 0.4
        for i = 1, 90 do
            local dir = (i * 2.39996) % (math.pi * 2)
            local sp = 0.35 + (i % 7) * 0.07
            local f = (t * sp + (i * 0.1379) % 1) % 1
            local r0 = f * f
            local r1 = math.min(1.2, r0 + 0.03 + f * 0.3)
            local dx, dy = math.cos(dir), math.sin(dir)
            local x0, y0, x1, y1 = dx * r0 * R, dy * r0 * R, dx * r1 * R, dy * r1 * R
            if math.abs(x0) < hw and math.abs(y0) < hh then
                local k = 1
                if math.abs(x1) > hw then k = math.min(k, hw / math.abs(x1)) end
                if math.abs(y1) > hh then k = math.min(k, hh / math.abs(y1)) end
                x1, y1 = x1 * k, y1 * k
                local col = Color(150 + 80 * f, 190 + 50 * f, 255, 255 * a * math.min(1, f * 1.6))
                render.DrawBeam(cc + right * x0 + up * y0, cc + right * x1 + up * y1, 1.5 + f * 4, 0, 1, col)
            end
        end
    end
    hook.Add("PostDrawTranslucentRenderables", "AGP.DestinyFTLWindows", function(depth, sky)
        if depth or sky or AGP_PORTAL_DRAWING then return end
        local L = AGP.DestinyLayout
        for _, it in ipairs(ents.FindByClass("agp_destiny_interior")) do
            if IsValid(it) and not it:IsDormant() and not it:GetNoDraw() then
                local ship = it:GetNWEntity("AGPShip")
                local left = IsValid(ship) and ship:GetNWFloat("AGPHyperTravelEnd", 0) - CurTime() or 0
                if left > 0 then
                    local total = math.max(ship:GetNWFloat("AGPHyperTravelLen", 1), 0.1)
                    local a = math.Clamp(math.min(total - left, left) / 0.4, 0, 1)
                    for _, w in ipairs(L.windows or {}) do drawStreaks(it, w, CurTime(), a) end
                end
            end
        end
    end)
end
