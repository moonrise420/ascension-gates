-- Ascension Gates: the walk-in Destiny's ship menu, in Destiny's look (dark Ancient screens, blue glyphs). Opened ONLY
-- with key 1 in a seat of the ship: the bridge chair (helm), the two weapons stations at the front of the bridge, the
-- interface chair, an infirmary bed. (E on the rooms never opens it - not at the window.) The window is movable (drag
-- its top), resizable (edges and corners), remembers its place and size, and the player keeps flying / walking while it
-- is open: the keyboard stays with the game, key 1 swaps the mouse between the window and the ship (steering), X or Esc
-- closes it. Pages:
--  * STATUS: power reserve and what each system draws (shields, FTL, life support, weapons, gate; switch each on / off),
--    shield, hull per section (bow / middle / stern, from where the hits land), air: CO2 and the scrubbers, seal rooms
--    (a sealed room's doors stay shut).
--  * FTL: the trip's countdown (the clocks count it too), the drop-out window: the gates in range on each drop-out with
--    the time left (the clocks count the window when there is a gate), dial one with the ship's gate.
--  * POWER: star dives (Spacebuild map stars, AGP.LS.Stars - only with the shield up, without it the hull burns); slow
--    recharge (admin settings: on maps without a star, and on star maps).
--  * SENSORS: the radar - ships, people, NPCs, gates, stars and planets around the ship, crew in green.
--  * WEAPONS: the turrets on their own (off / defend: what fired at the ship / auto: also NPCs and strangers), a target,
--    a volley; the two front stations of the bridge aim the turrets by hand.
--  * MASTER CODE: lock the bridge like Rush did - only the crew (and admins), and whoever sits in the interface chair
--    may fly the ship or use the menu.
--  * CREW: the owner adds people aboard to the crew (prop-protection friends count too); who is aboard, where, health.
--  * CHAIR: the interface chair - who sits in it, what it does.
--  * KINO: send a kino out (outside the hull, or through the ship's open gate), watch its picture on the screen here; fly
--    it with the kino remote (given if missing).
--  * ADMIN (server admins only): the settings below.
-- Server: state in ship.AGPDst; AGP.DestinyMenu (M). Uses AGP.DestinyWalkIn (W.MayFly, W.DoorSealed, W.SetClocks) and
-- ship.AGPHyperBlocked (agp_ship_hyperdrive.lua: no FTL jump without power / with FTL switched off).
-- Power for other code: M.AddPower(ship, f) / M.UsePower(ship, f) (fractions of the reserve, 0..1).
AddCSLuaFile()
AGP = AGP or {}
AGP.DestinyMenu = AGP.DestinyMenu or {}
local M = AGP.DestinyMenu
M.SYSTEMS = { "shield", "ftl", "life", "weapons", "gate" }
M.SECTIONS = { "bow", "mid", "aft" }
-- the admin settings (also the client's ADMIN page; its rows in this order)
M.SETTINGS = {
    { "agp_destiny_window", 120, 20, 900, "Walk-in Destiny: seconds of the drop-out window after an FTL trip" },
    { "agp_destiny_gate_range", 40000, 5000, 200000, "Walk-in Destiny: how far a gate may be to be in range on a drop-out" },
    { "agp_destiny_trickle", 1, 0, 1, "Walk-in Destiny: power comes back slowly without a star (0 = only star dives)" },
    { "agp_destiny_ftl_cost", 6, 0, 50, "Walk-in Destiny: power (%) one FTL trip uses" },
    { "agp_destiny_co2", 1, 0, 1, "Walk-in Destiny: too much CO2 aboard hurts (scrubbers off / no power)" },
    { "agp_destiny_stardive", 1, 0, 1, "Walk-in Destiny: star dives recharge the ship" },
    { "agp_destiny_admin_code", 1, 0, 1, "Walk-in Destiny: admins pass a locked bridge (master code)" },
    { "agp_destiny_sensor_range", 30000, 5000, 100000, "Walk-in Destiny: how far the sensors (radar) and the turrets reach" },
}
-- settings made by the ship's power code (on / off; shown on the ADMIN page when they exist), with their defaults
M.EXTRA_SETTINGS = { { "agp_destiny_ship_power", 1 }, { "agp_destiny_recharge_nostar", 1 } }
for _, s in ipairs(M.SETTINGS) do
    if not ConVarExists(s[1]) then CreateConVar(s[1], tostring(s[2]), FCVAR_ARCHIVE + FCVAR_NOTIFY + FCVAR_REPLICATED, s[5], s[3], s[4]) end
end
-- the two weapons stations: the stools at the front consoles of the bridge (int_bridge: stool tops at (231, +-96, -30),
-- the room at interior (3064, 0, 0), not turned); the sitter faces the window
M.STATIONS = { { "gunner_l", Vector(3295, 96, -30) }, { "gunner_r", Vector(3295, -96, -30) } }
-- the helm's eye for the cockpit view (interior space): over the command chair's cushion (3010, 0, 33)
M.COCKPIT_EYE = Vector(3016, 0, 66)

-- a seat of a walk-in Destiny: the ship (both sides; the seats carry NW "AGPDestiny")
function M.SeatShip(veh)
    if not IsValid(veh) then return end
    local ship = veh:GetNWEntity("AGPDestiny", NULL)
    if IsValid(ship) and ship:GetNWBool("AGPWalkIn") then return ship end
end

if SERVER then
    util.AddNetworkString("AGP_DestinyMenu")
    util.AddNetworkString("AGP_DestinyMenuCmd")
    util.AddNetworkString("AGP_DestinyMenuKey")
    util.AddNetworkString("AGP_DestinyGunFire")
    local function W() return AGP.DestinyWalkIn end
    local function cv(n, d) local c = GetConVar(n) return c and c:GetFloat() or (d or 0) end
    local function say(ply, key, fallback, ...)
        if AGP.Say and IsValid(ply) and ply:IsPlayer() then AGP.Say(ply, key, fallback, ...) end
    end

    function M.State(ship)
        local s = ship.AGPDst
        if not s then
            s = { power = 1, alloc = {}, sections = {}, co2 = 0.4, scrub = true, sealed = {}, locked = false, crew = {}, crewNames = {},
                attackers = {}, wmode = 0 }
            for _, k in ipairs(M.SYSTEMS) do s.alloc[k] = true end
            for _, k in ipairs(M.SECTIONS) do s.sections[k] = 1 end
            ship.AGPDst = s
        end
        s.crew = s.crew or s.allowed or {}
        s.allowed = s.crew   -- (the old name: the crew may pass a locked bridge)
        s.crewNames, s.attackers, s.wmode = s.crewNames or {}, s.attackers or {}, s.wmode or 0
        return s
    end
    -- power for other code (the power node, a ZPM or generator on it, the shield room): fractions of the reserve
    function M.AddPower(ship, f)
        if not IsValid(ship) then return end
        local s = M.State(ship)
        s.power = math.Clamp(s.power + (f or 0), 0, 1)
        return s.power
    end
    function M.UsePower(ship, f)
        if not IsValid(ship) then return false end
        local s = M.State(ship)
        if s.power < (f or 0) then return false end
        s.power = math.Clamp(s.power - (f or 0), 0, 1)
        return true
    end
    -- who flies / drives e: seats and vehicles have a driver, our ships keep their pilot in .Pilot - on the Ha'tak that is
    -- a function (taken for a player it broke the sensors of every Destiny with a Ha'tak in range)
    local function pilotOf(e)
        local d
        if e.GetDriver then d = e:GetDriver() else d = e.Pilot end
        if isfunction(d) then d = d(e) end
        return isentity(d) and IsValid(d) and d or nil
    end
    M.PilotOf = pilotOf
    local function owner(ship) return (ship.CPPIGetOwner and ship:CPPIGetOwner()) or ship.Owner end
    M.Owner = owner
    function M.IsOwner(ship, ply)
        return IsValid(ply) and (ply == owner(ship) or game.SinglePlayer() or (ply:IsAdmin() and cv("agp_destiny_admin_code") > 0))
    end
    -- crew: the owner, the people he added (CREW page) and his prop-protection friends
    function M.IsCrew(ship, ply)
        if not (IsValid(ply) and ply:IsPlayer()) then return false end
        local own = owner(ship)
        if ply == own or game.SinglePlayer() or not IsValid(own) then return true end
        if M.State(ship).crew[ply:SteamID()] then return true end
        if own.CPPIGetFriends then
            for _, f in ipairs(own:CPPIGetFriends() or {}) do if f == ply then return true end end
        end
        return false
    end
    function M.InChair(ship, ply)
        local v = IsValid(ply) and ply:GetVehicle()
        return IsValid(v) and v == ship.AGPWalkIface
    end
    -- the master code: a locked bridge answers only the crew (admins), and the interface chair
    function M.MayCommand(ship, ply)
        local s = M.State(ship)
        if not s.locked then return true end
        return M.IsOwner(ship, ply) or M.IsCrew(ship, ply) or M.InChair(ship, ply)
    end
    -- the interior's box (world)
    local function box(ship)
        local it = ship.AGPInterior
        if IsValid(it) then return it:WorldSpaceAABB() end
    end
    -- who is aboard: in the inside's box (walking or in a seat), or flying the ship
    function M.Aboard(ship)
        local a, b = box(ship)
        local t = {}
        if a then
            for _, p in ipairs(player.GetAll()) do
                if p:Alive() and p:GetPos():WithinAABox(a, b) then t[#t + 1] = p end
            end
        end
        if IsValid(ship.Pilot) and not table.HasValue(t, ship.Pilot) then t[#t + 1] = ship.Pilot end
        return t
    end
    function M.RoomAt(ship, pos)
        local it = ship.AGPInterior
        if not IsValid(it) then return "" end
        local lp = it:WorldToLocal(pos)
        for _, r in ipairs(AGP.DestinyLayout.rooms) do
            if r.min and lp:WithinAABox(r.min - Vector(1, 1, 60), r.max + Vector(1, 1, 1)) then return r.name end
        end
        return ""
    end
    -- the section of the hull a point is in (thirds along the ship: stern, middle, bow)
    local function sectionAt(ship, pos)
        local mn, mx = ship:OBBMins(), ship:OBBMaxs()
        local f = (ship:WorldToLocal(pos).x - mn.x) / math.max(1, mx.x - mn.x)
        return f > 0.66 and "bow" or (f > 0.33 and "mid" or "aft")
    end
    M.SectionAt = sectionAt

    --########## Standing up from a seat (also the helm while the ship flies, moves or turns): beside the seat, on the
    -- floor, inside a room - never in a wall, the floor, the air or on the outer hull. Every spot is checked with hull
    -- traces (a player's box is free there, a floor under the feet, a ceiling over the head = inside a room); if no spot
    -- beside the seat is free: the room's free spot, then any room's. Checked again a moment later (getting up from
    -- the flying ship put him on the outer hull).
    local PMIN, PMAX = Vector(-16, -16, 0), Vector(16, 16, 72)
    local function seatFilter(ply)
        return function(e) return not (e == ply or e:IsPlayer() or e:IsVehicle() or e:GetClass() == "agp_portal") end
    end
    function M.GoodSpot(ship, ply, pos)
        local a, b = box(ship)
        if not (a and pos:WithinAABox(a, b)) then return false end
        local f = seatFilter(ply)
        local tr = util.TraceHull({ start = pos + Vector(0, 0, 2), endpos = pos + Vector(0, 0, 2), mins = PMIN, maxs = PMAX, mask = MASK_PLAYERSOLID, filter = f })
        if tr.Hit or tr.StartSolid then return false end
        local fl = util.TraceHull({ start = pos + Vector(0, 0, 2), endpos = pos - Vector(0, 0, 20), mins = Vector(-12, -12, 0), maxs = Vector(12, 12, 4), mask = MASK_PLAYERSOLID, filter = f })
        if not fl.Hit or fl.StartSolid then return false end
        local up = util.TraceLine({ start = pos + Vector(0, 0, 60), endpos = pos + Vector(0, 0, 600), mask = MASK_PLAYERSOLID, filter = f })
        return up.Hit
    end
    -- a free spot at a point: from 40 over it down onto whatever floor is there
    local function landAt(ship, ply, p)
        local f = seatFilter(ply)
        local tr = util.TraceHull({ start = p + Vector(0, 0, 40), endpos = p - Vector(0, 0, 90), mins = PMIN, maxs = PMAX, mask = MASK_PLAYERSOLID, filter = f })
        if tr.StartSolid or not tr.Hit then return nil end
        local s = tr.HitPos + Vector(0, 0, 1)
        if M.GoodSpot(ship, ply, s) then return s end
    end
    function M.StandSpot(ship, ply, pt)
        local it = ship.AGPInterior
        if not IsValid(it) then return nil end
        if pt then
            local base, yaw = pt[1], pt[2] or 0
            local f, r = Angle(0, yaw, 0):Forward(), Angle(0, yaw, 0):Right()
            for _, o in ipairs({ r * 52, -r * 52, -f * 62, f * 62, r * 76 - f * 40, -r * 76 - f * 40, r * 90, -r * 90, -f * 100, f * 100,
                r * 60 + f * 60, -r * 60 + f * 60, r * 120, -r * 120, -f * 140 }) do
                local s = landAt(ship, ply, it:LocalToWorld(base + o))
                if s then return s end
            end
        end
        -- the room's free spot, then the gate room's, then the middle of any room
        local P = ship.AGPWalkPoints or {}
        local room = pt and M.RoomAt(ship, it:LocalToWorld(pt[1])) or ""
        for _, k in ipairs({ room .. ".spawn", "spawn", "bridge.spawn" }) do
            local q = P[k]
            if q then local s = landAt(ship, ply, it:LocalToWorld(q[1])) if s then return s end end
        end
        for _, rm in ipairs(AGP.DestinyLayout.rooms) do
            if rm.min then
                local s = landAt(ship, ply, it:LocalToWorld(Vector((rm.min.x + rm.max.x) / 2, (rm.min.y + rm.max.y) / 2, rm.min.z + 4)))
                if s then return s end
            end
        end
    end
    -- ply got up from the seat at pt (interior point { pos, yaw }); nil pt = the helm
    function M.StandUp(ship, ply, pt)
        if not (IsValid(ship) and IsValid(ply) and IsValid(ship.AGPInterior)) then return end
        local it = ship.AGPInterior
        pt = pt or (ship.AGPWalkPoints and ship.AGPWalkPoints.chair)
        local spot = M.StandSpot(ship, ply, pt)
        if not spot then ply.AGPDstExitLog = "no free spot" return end
        ply:SetPos(spot)
        if pt then ply:SetEyeAngles(Angle(0, it:LocalToWorldAngles(Angle(0, pt[2] or 0, 0)).y, 0)) end
        ply:SetLocalVelocity(Vector(0, 0, 0))
        ply.AGPDstStand, ply.AGPDstStandT = spot, CurTime()
        ply.AGPDstExitLog = string.format("stood %s", tostring(it:WorldToLocal(spot)))
        -- checked again: anything that moves him away in the next moments (a respawn hook, the observer's last position)
        for _, t in ipairs({ 0, 0.1, 0.3, 0.6 }) do
            timer.Simple(t, function()
                if not (IsValid(ply) and IsValid(ship) and ply:Alive() and not ply:InVehicle()) or ply.AGPDstStand ~= spot then return end
                if IsValid(ply:GetNWEntity("ScriptedVehicle", NULL)) then return end
                if ply:GetPos():DistToSqr(spot) > 64 * 64 and not M.GoodSpot(ship, ply, ply:GetPos()) then
                    ply.AGPDstExitLog = (ply.AGPDstExitLog or "") .. string.format(" | moved back at %.1f from %s", t, tostring(it:WorldToLocal(ply:GetPos())))
                    ply:SetPos(spot)
                    ply:SetLocalVelocity(Vector(0, 0, 0))
                end
            end)
        end
        return spot
    end

    -- the weapons stations at the bridge's front consoles: seats in the layout (made with the ship's other seats)
    function M.AddStations()
        local L = AGP.DestinyLayout
        if not L then return end
        local bridge
        for _, r in ipairs(L.rooms) do if r.name == "bridge" then bridge = r end end
        if not bridge then return end
        bridge.points = bridge.points or {}
        L.seats = L.seats or {}
        for _, st in ipairs(M.STATIONS) do
            if not bridge.points[st[1]] then bridge.points[st[1]] = { st[2], 0 } end
            local have = false
            for _, sd in ipairs(L.seats) do if sd.at == "bridge." .. st[1] then have = true end end
            if not have then table.insert(L.seats, { at = "bridge." .. st[1], kind = "gunner" }) end
        end
    end

    -- what the walk-in code asks
    local function hookUp()
        M.AddStations()
        local w = W()
        if not w or w.AGPMenuHooked then return end
        w.AGPMenuHooked = true
        w.MayFly = function(ship, ply) return M.MayCommand(ship, ply) end
        w.DoorSealed = function(ship, f)
            local s, it = ship.AGPDst, ship.AGPInterior
            if not (s and next(s.sealed) and IsValid(it)) then return false end
            local lp = it:WorldToLocal(f.AGPDoorway)
            for _, r in ipairs(AGP.DestinyLayout.rooms) do
                if s.sealed[r.name] and r.min and lp:WithinAABox(r.min - Vector(4, 4, 4), r.max + Vector(4, 4, 4)) then return true end
            end
            return false
        end
        w.RoomUse = nil   -- (E on the bridge opened the menu: from the seats with key 1 only)
    end
    hook.Add("InitPostEntity", "AGP.DestinyMenu", hookUp)
    timer.Simple(0, hookUp)

    -- no FTL jump without the power for it, or with FTL switched off
    local function hyperBlocked(ship, pilot, pressed)
        local s = M.State(ship)
        local cost = cv("agp_destiny_ftl_cost") / 100
        if s.alloc.ftl and s.power >= cost then return false end
        if pressed then
            if not s.alloc.ftl then say(pilot, "agp_dstm_t_ftl_off", "FTL is switched off (ship menu, STATUS).")
            else say(pilot, "agp_dstm_t_ftl_power", "Not enough power for FTL: dive into a star.") end
        end
        return true
    end

    hook.Add("AGP_ShipHyperTravel", "AGP.DestinyMenu", function(ship, secs, on)
        if not (IsValid(ship) and ship.AGPWalkIn) then return end
        local s = M.State(ship)
        if on then
            s.power = math.max(0, s.power - cv("agp_destiny_ftl_cost") / 100)
            s.win = nil
            return
        end
        -- dropped out: the gates in range, the window
        local range, gates = cv("agp_destiny_gate_range"), {}
        for _, g in ipairs(ents.FindByClass("stargate_*")) do
            if g.IsStargate and g ~= ship.AGPWalkGate and (g:GetGateAddress() or "") ~= "" then
                local d = (AGPDialPos and AGPDialPos(g) or g:GetPos()):Distance(ship:GetPos())
                if d <= range then gates[#gates + 1] = { e = g, d = d } end
            end
        end
        table.SortByMember(gates, "d", true)
        local win = cv("agp_destiny_window")
        s.win = { endT = CurTime() + win, gates = gates }
        if #gates > 0 then
            timer.Simple(0.2, function()   -- (after the walk-in's own drop-out sets the clocks to 00:00)
                if IsValid(ship) and W() and W().SetClocks then W().SetClocks(ship, win) end
            end)
        end
    end)

    -- the star's own heat: maps that put a trigger_hurt in their stars (sb_origins_v2: one in each, 1750 burn damage
    -- every half second) burned through a raised shield in about 8 s and destroyed the hull of a Destiny flown into the
    -- star a few seconds later. The shield is what a star dive needs: while it is up and not depleted, the star's heat
    -- reaches neither the hull, nor the shield, nor its generator. Without the shield the hull burns (this heat and the
    -- dive's own, shipThink).
    local function starHeat(x)
        if not (IsValid(x) and x:GetClass() == "trigger_hurt") then return false end
        local c = x:WorldSpaceCenter()
        for _, st in ipairs(AGP.LS and AGP.LS.Stars or {}) do
            if c:Distance(st.pos) < (st.radius or 0) + 500 then return true end
        end
        return false
    end
    hook.Add("EntityTakeDamage", "AGP.DestinyStarHeat", function(e, dmg)
        if not (starHeat(dmg:GetInflictor()) or starHeat(dmg:GetAttacker())) then return end
        local ship = e
        for _ = 1, 3 do   -- (the hull, its shield generator or the bubble on the generator)
            if not IsValid(ship) or (ship.AGPWalkIn and ship.AGPDst) then break end
            ship = ship:GetParent()
        end
        if not (IsValid(ship) and ship.AGPWalkIn and ship.AGPDst and ship.AGPShielded) then return end
        local gen = AGP.ShipShieldGen and AGP.ShipShieldGen(ship)
        if IsValid(gen) and not gen.Depleted then return true end
    end)

    -- the hull's sections take the hits where they land; who fired at the ship (the turrets' defend mode)
    hook.Add("EntityTakeDamage", "AGP.DestinyMenuSections", function(ship, dmg)
        if not (IsValid(ship) and ship.AGPWalkIn and ship.AGPDst) then return end
        local s, mh = ship.AGPDst, ship.MaxHealth or 1
        local pos = dmg:GetDamagePosition()
        if pos == vector_origin then pos = ship:WorldSpaceCenter() end
        local k = sectionAt(ship, pos)
        s.sections[k] = math.max(0, s.sections[k] - dmg:GetDamage() * 3 / mh)
        local a = dmg:GetAttacker()
        if IsValid(a) and a ~= ship and not AGP.ShipPart(ship, a) then
            -- a shot's ship / a ship's pilot is the one who fired
            local p = pilotOf(a)
            if p then s.attackers[p] = CurTime() end
            if not (a:IsPlayer() and M.IsCrew(ship, a)) then s.attackers[a] = CurTime() end
        end
    end)

    --########## Sensors and turrets
    local function contactName(e)
        if e:IsPlayer() then return e:Nick() end
        local d = pilotOf(e)
        if IsValid(d) and d:IsPlayer() then return (e.PrintName and e.PrintName ~= "" and (e.PrintName .. ": ") or "") .. d:Nick() end
        if e.IsStargate and e.GetGateAddress then
            local n = e.GetGateName and e:GetGateName() or ""
            local ad = e:GetGateAddress() or ""
            return (ad ~= "" and ad or (e.PrintName or "")) .. (n ~= "" and ("  " .. n) or "")
        end
        local npc = list.GetForEdit("NPC")[e:GetClass()]
        return (npc and npc.Name) or (e.PrintName ~= "" and e.PrintName) or e:GetClass()
    end
    -- everything the sensors see around the ship (not the ship, its parts, its inside or the people in it), nearest first
    function M.Contacts(ship)
        local s = M.State(ship)
        local range = cv("agp_destiny_sensor_range", 30000)
        local rooms = AGP.ShipRooms()
        local sp = ship:GetPos()
        local out, seen = {}, {}
        local function add(e, kind)
            if seen[e] then return end
            seen[e] = true
            local hostile = (s.attackers[e] and CurTime() - s.attackers[e] < 30) or false
            local crew = e:IsPlayer() and M.IsCrew(ship, e) or false
            if not crew and kind == "ship" then
                local d = pilotOf(e)
                crew = IsValid(d) and d:IsPlayer() and M.IsCrew(ship, d) or false
                if IsValid(d) and s.attackers[d] and CurTime() - s.attackers[d] < 30 then hostile = true end
            end
            out[#out + 1] = { ent = e, kind = kind, dist = e:GetPos():Distance(sp), hostile = hostile, crew = crew }
        end
        for _, e in ipairs(ents.FindInSphere(sp, range)) do
            if IsValid(e) and e ~= ship and e.AGPShip ~= ship and not AGP.ShipPart(ship, e) and not AGP.InShipRooms(rooms, e:GetPos()) then
                local c = e:GetClass()
                if e:IsPlayer() then
                    if e:Alive() and e ~= ship.Pilot and not e:InVehicle() and not IsValid(e:GetNWEntity("ScriptedVehicle", NULL)) then add(e, "player") end
                elseif e:IsNPC() or e:IsNextBot() then add(e, "npc")
                elseif e.IsStargate then add(e, "gate")
                elseif c:find("^sg_vehicle_") or c == "agp_hatak" or c == "puddle_jumper" then add(e, "ship")
                elseif e:IsVehicle() and IsValid(e:GetDriver()) and not IsValid(e:GetNWEntity("AGPDestiny", NULL)) then add(e, "ship")
                end
            end
        end
        table.SortByMember(out, "dist", true)
        -- stars and planets of the map (Spacebuild maps; PowerGrid reads them)
        local ls = AGP.LS or {}
        for _, st in ipairs(ls.Stars or {}) do
            out[#out + 1] = { pos = st.pos, kind = "star", name = st.name or "Star", dist = math.max(0, st.pos:Distance(sp) - (st.radius or 0)) }
        end
        for _, pl in ipairs(ls.Planets or {}) do
            if pl.pos and not pl.cube then out[#out + 1] = { pos = pl.pos, kind = "planet", name = pl.name or "Planet", dist = math.max(0, pl.pos:Distance(sp) - (pl.radius or 0)) } end
        end
        return out
    end
    -- may the turrets fire at this contact in this mode? (never the crew, never anyone aboard, never a gate / star)
    local function fair(ship, c, mode)
        if c.crew or not IsValid(c.ent) then return false end
        if c.kind ~= "player" and c.kind ~= "npc" and c.kind ~= "ship" then return false end
        if mode >= 2 then return true end
        return c.hostile
    end
    function M.FireAt(ship, e)
        if not (IsValid(ship) and IsValid(e) and ship.FireTurrets) then return false end
        local s = M.State(ship)
        if not s.alloc.weapons or s.power <= 0 then return false end
        local before = ship.AGPShotsFired or 0
        ship:FireTurrets(e:WorldSpaceCenter() + e:GetVelocity() * 0.1)
        if (ship.AGPShotsFired or 0) > before then s.power = math.max(0, s.power - 0.0008) return true end
        return false
    end
    -- the turrets on their own: the chosen target when it is fair, else the nearest fair one
    local function weaponsThink(ship, s)
        if (s.wmode or 0) <= 0 or ship.AGPHyperTravelling then return end
        local list = M.Contacts(ship)
        local t
        for _, c in ipairs(list) do
            if c.ent == s.target and fair(ship, c, s.wmode) then t = c.ent end
        end
        if not t then
            for _, c in ipairs(list) do if fair(ship, c, s.wmode) then t = c.ent break end end
        end
        if not t then return end
        M.FireAt(ship, t)
        timer.Simple(0.5, function() if IsValid(ship) and IsValid(t) and (s.wmode or 0) > 0 then M.FireAt(ship, t) end end)
    end

    -- every second: power, shield / weapons by the power switches, air, star dives, hull sections mend with the hull
    local function shipThink(ship)
        local s = M.State(ship)
        ship.AGPHyperBlocked = hyperBlocked
        local now = CurTime()
        local use = 0.0002
        if s.alloc.life then use = use + 0.0002 end
        if ship.AGPShielded then use = use + 0.0015 end
        -- star dive
        s.dive = nil
        local stars = AGP.LS and AGP.LS.Stars or {}
        -- the slow recharge: maps with stars go by agp_destiny_trickle, maps without one by agp_destiny_recharge_nostar
        -- (the walk-in code adds the rest there); switched off = the reserve does not fill (it still did)
        if #stars > 0 and cv("agp_destiny_trickle") > 0 or #stars == 0 and cv("agp_destiny_recharge_nostar", 1) > 0 then use = use - 0.0006 end
        local best, bd
        for _, st in ipairs(stars) do
            local d = st.pos:Distance(ship:GetPos()) - (st.radius or 0)
            if not bd or d < bd then best, bd = st, d end
        end
        if best then
            local inside = bd < ship:BoundingRadius() * 0.5
            s.dive = { name = best.name or "Star", dist = math.max(0, math.Round(bd)), inside = inside }
            if inside and cv("agp_destiny_stardive") > 0 then
                if ship.AGPShielded then
                    use = use - 0.04   -- the shield holds: the collectors fill the reserve
                    s.dive.charging = true
                else
                    ship:TakeDamage(600, game.GetWorld(), game.GetWorld())
                    s.sections.bow = math.max(0, s.sections.bow - 0.02)
                    for _, p in ipairs(M.Aboard(ship)) do
                        if (p.AGPDstStarHint or 0) < now then p.AGPDstStarHint = now + 5; say(p, "agp_dstm_t_star_burn", "In the star without the shield: the hull burns!") end
                    end
                end
            end
        end
        s.power = math.Clamp(s.power - use, 0, 1)
        -- the switches: shield / weapons need their power
        if ship.AGPShielded and (not s.alloc.shield or s.power <= 0) and AGP.ShipShieldToggle then AGP.ShipShieldToggle(ship, false) end
        ship.AGPWeaponsOff = not s.alloc.weapons or s.power <= 0
        local g = ship.AGPWalkGate
        if IsValid(g) and not s.alloc.gate and g.IsOpen and g.Outbound and g.EmergencyShutdown then g:EmergencyShutdown() end
        -- air: the scrubbers hold CO2 at 0.4 %; off or without power it rises with the people aboard
        local aboard = M.Aboard(ship)
        if s.scrub and s.alloc.life and s.power > 0 then
            s.co2 = math.Approach(s.co2, 0.4, 0.25)
        else
            s.co2 = math.min(20, s.co2 + 0.04 * math.max(1, #aboard))
        end
        if s.co2 >= 5 and cv("agp_destiny_co2") > 0 then
            for _, p in ipairs(aboard) do
                if p ~= ship.Pilot then
                    p:TakeDamage(math.floor(s.co2 / 3), game.GetWorld(), game.GetWorld())
                    if (p.AGPDstCO2Hint or 0) < now then p.AGPDstCO2Hint = now + 10; say(p, "agp_dstm_t_co2", "CO2 is rising: switch the scrubbers on (ship menu, STATUS).") end
                end
            end
        end
        -- the sections mend as the hull does
        local h = math.Clamp((ship.EntHealth or 1) / math.max(1, ship.MaxHealth or 1), 0, 1)
        local sum = 0
        for _, k in ipairs(M.SECTIONS) do sum = sum + s.sections[k] end
        if sum / 3 < h then
            for _, k in ipairs(M.SECTIONS) do s.sections[k] = math.min(1, s.sections[k] + (h - sum / 3)) end
        end
        if s.win and s.win.endT < now then s.win = nil end
        for e, t in pairs(s.attackers) do if not IsValid(e) or now - t > 60 then s.attackers[e] = nil end end
        weaponsThink(ship, s)
    end
    timer.Create("AGP.DestinyMenuThink", 1, 0, function()
        for _, ship in ipairs(ents.FindByClass("sg_vehicle_destiny")) do
            if ship.AGPWalkIn and IsValid(ship.AGPInterior) then shipThink(ship) end
        end
    end)
    M.Think = shipThink

    -- the menu's data for one player (page: the page he looks at - the sensors only when they are shown)
    function M.Data(ship, ply, page)
        local s = M.State(ship)
        local now = CurTime()
        local d = { ship = ship:EntIndex(), may = M.MayCommand(ship, ply), owner = M.IsOwner(ship, ply), admin = ply:IsAdmin() or game.SinglePlayer(),
            power = s.power, alloc = s.alloc, sections = s.sections, co2 = s.co2, scrub = s.scrub, locked = s.locked,
            hull = math.Clamp((ship.EntHealth or 1) / math.max(1, ship.MaxHealth or 1), 0, 1), shield = ship.AGPShielded == true,
            crewMe = M.IsCrew(ship, ply), sp = game.SinglePlayer() }
        d.rooms = {}
        for _, r in ipairs(AGP.DestinyLayout.rooms) do
            if not r.name:find("corridor") and not r.name:find("_t$") and not r.name:find("cross") and not r.name:find("junction") and not r.name:find("corner") then
                d.rooms[#d.rooms + 1] = { r.name, s.sealed[r.name] == true }
            end
        end
        local tEnd = ship:GetNWFloat("AGPHyperTravelEnd", 0)
        d.ftl = { left = math.max(0, tEnd - now), len = ship:GetNWFloat("AGPHyperTravelLen", 0), ready = math.max(0, ship:GetNWFloat("AGPHyperReady", 0) - now),
            cost = cv("agp_destiny_ftl_cost") }
        -- the gate list: the drop-out window's gates; from the interface chair every gate on the map
        local list = {}
        if M.InChair(ship, ply) then
            for _, g in ipairs(ents.FindByClass("stargate_*")) do
                if g.IsStargate and g ~= ship.AGPWalkGate and (g:GetGateAddress() or "") ~= "" then
                    list[#list + 1] = { e = g, d = (AGPDialPos and AGPDialPos(g) or g:GetPos()):Distance(ship:GetPos()) }
                end
            end
            table.SortByMember(list, "d", true)
            d.chairList = true
        elseif s.win then
            list = s.win.gates
        end
        ply.AGPDstGates = {}
        d.gates = {}
        for i, it in ipairs(list) do
            if IsValid(it.e) and i <= 30 then
                ply.AGPDstGates[#ply.AGPDstGates + 1] = it.e
                d.gates[#d.gates + 1] = { it.e:GetGateAddress(), it.e.GetGateName and it.e:GetGateName() or "", math.Round(it.d) }
            end
        end
        d.win = s.win and math.max(0, s.win.endT - now) or 0
        local g = ship.AGPWalkGate
        d.gateBusy = IsValid(g) and (g.IsOpen or g.Dialling or g.Active) and true or false
        d.dive = s.dive
        d.stars = #(AGP.LS and AGP.LS.Stars or {})
        d.nostar = cv("agp_destiny_recharge_nostar", 1) > 0
        d.trickle = cv("agp_destiny_trickle") > 0
        -- people: everyone aboard and every crew member (aboard or not); { name, steamid, crew, room, health, aboard }
        d.people = {}
        local seen = {}
        local ow = owner(ship)
        local function person(p, aboard)
            seen[p] = true
            d.people[#d.people + 1] = { p:Nick(), p:SteamID(), M.IsCrew(ship, p), p == ow, aboard and M.RoomAt(ship, p:GetPos()) or "", p:Health(), aboard,
                p == ship.Pilot and "helm" or "" }
        end
        if IsValid(ow) then person(ow, false) end
        local aboard = M.Aboard(ship)
        for _, p in ipairs(aboard) do
            if seen[p] then for _, q in ipairs(d.people) do if q[2] == p:SteamID() then q[5], q[7], q[8] = M.RoomAt(ship, p:GetPos()), true, p == ship.Pilot and "helm" or "" end end
            else person(p, true) end
        end
        for _, p in ipairs(player.GetAll()) do
            if not seen[p] and M.IsCrew(ship, p) and s.crew[p:SteamID()] then person(p, false) end
        end
        for sid, name in pairs(s.crewNames) do   -- (crew members who are not on the server)
            if s.crew[sid] and not player.GetBySteamID(sid) then d.people[#d.people + 1] = { name, sid, true, false, "", 0, false, "", true } end
        end
        d.aboard = #aboard
        d.ownerName = IsValid(ow) and ow:Nick() or ""
        local ch = IsValid(ship.AGPWalkIface) and ship.AGPWalkIface:GetDriver()
        d.chair = IsValid(ch) and ch:Nick() or ""
        d.pilot = IsValid(ship.Pilot) and ship.Pilot:Nick() or ""
        local k = ship.AGPDstKino
        d.kino = IsValid(k) and k:EntIndex() or 0
        -- sensors / weapons
        d.wmode, d.weaponsOn = s.wmode or 0, s.alloc.weapons and s.power > 0
        d.range = cv("agp_destiny_sensor_range", 30000)
        d.target = IsValid(s.target) and s.target:EntIndex() or 0
        if page == "sensors" or page == "weapons" then
            local fa = ship:GetAngles()
            local sp = ship:GetPos()
            d.contacts = {}
            ply.AGPDstContacts = {}
            for i, c in ipairs(M.Contacts(ship)) do
                if i > 60 then break end
                local pos = c.pos or c.ent:GetPos()
                local lp = WorldToLocal(pos, Angle(0, 0, 0), sp, Angle(0, fa.y, 0))
                ply.AGPDstContacts[i] = c.ent
                d.contacts[i] = { c.name or contactName(c.ent), c.kind, math.Round(c.dist), math.Round(lp.x), math.Round(lp.y), math.Round(pos.z - sp.z),
                    c.hostile and true or false, c.crew and true or false, IsValid(c.ent) and c.ent:EntIndex() or 0 }
            end
        end
        d.gunners = {}
        for _, st in ipairs(ship.AGPWalkSeats or {}) do
            if IsValid(st) and st.AGPSeatKind == "gunner" and IsValid(st:GetDriver()) then d.gunners[#d.gunners + 1] = st:GetDriver():Nick() end
        end
        d.settings = {}
        for _, st in ipairs(M.SETTINGS) do d.settings[#d.settings + 1] = { st[1], cv(st[1]), st[3], st[4] } end
        for _, st in ipairs(M.EXTRA_SETTINGS) do
            if ConVarExists(st[1]) then d.settings[#d.settings + 1] = { st[1], cv(st[1], st[2]), 0, 1 } end
        end
        return d
    end
    -- send the menu: open = true opens the window (key 1), else only an open window is updated
    function M.Open(ship, ply, open, page)
        if not (IsValid(ship) and IsValid(ply)) then return end
        ply.AGPDstMenuShip, ply.AGPDstMenuT = ship, CurTime()
        local js = util.Compress(util.TableToJSON(M.Data(ship, ply, page or ply.AGPDstMenuPage)))
        net.Start("AGP_DestinyMenu")
        net.WriteEntity(ship)
        net.WriteBool(open and true or false)
        net.WriteString(open and page or "")
        net.WriteUInt(#js, 16); net.WriteData(js, #js)
        net.Send(ply)
    end

    -- the ship of the seat ply sits in (helm: flying it), and the seat's kind
    function M.PlayerSeat(ply)
        local ship = ply:GetNWEntity("ScriptedVehicle", NULL)
        if IsValid(ship) and ship.AGPWalkIn and ship.Pilot == ply then return ship, "helm" end
        local v = ply:GetVehicle()
        if IsValid(v) and IsValid(v.AGPShip) and v.AGPShip.AGPWalkIn then return v.AGPShip, v.AGPSeatKind or "seat", v end
    end
    -- key 1 in any seat of the ship (sent by the client: it opens the window only when none is open)
    function M.MenuKey(ply)
        if not IsValid(ply) or (ply.AGPDstKeyT or 0) > CurTime() then return end
        local ship, kind = M.PlayerSeat(ply)
        if IsValid(ship) then
            ply.AGPDstKeyT = CurTime() + 0.3
            M.Open(ship, ply, true, kind == "gunner" and "weapons" or (kind == "iface" and "chair" or nil))
        end
    end
    net.Receive("AGP_DestinyMenuKey", function(_, ply) M.MenuKey(ply) end)

    -- the weapons stations: sitting = aiming the turrets by hand (the view from the hull; Mouse1 fires)
    hook.Add("PlayerEnteredVehicle", "AGP.DestinyStations", function(ply, veh)
        local ship = IsValid(veh) and veh.AGPShip
        if not (IsValid(ship) and ship.AGPWalkIn) then return end
        veh:SetNWString("AGPDstSeat", veh.AGPSeatKind or "")
        if veh.AGPSeatKind == "gunner" then
            if not M.MayCommand(ship, ply) then
                say(ply, "agp_dstm_t_locked", "The bridge is locked (master code).")
                timer.Simple(0, function() if IsValid(ply) and ply:GetVehicle() == veh then ply:ExitVehicle() end end)
                return
            end
            say(ply, "agp_dstm_t_gunner", "Weapons station: aim with the mouse, Mouse1 fires the turrets. 1: ship menu. E: get up.")
        elseif veh.AGPSeatKind == "bed" then
            say(ply, "agp_dstm_t_bed", "The bed heals you. 1: ship menu. E: get up.")
        end
    end)
    -- getting up from any seat but the helm: beside it (the walk-in code puts people out of the chair and the beds; this
    -- checks the spot and puts them right when it is not free)
    hook.Add("PlayerLeaveVehicle", "AGP.DestinyStations", function(ply, veh)
        local ship = IsValid(veh) and veh.AGPShip
        if not (IsValid(ship) and ship.AGPWalkIn and veh.AGPSeatPoint) then return end
        local pt, kind = veh.AGPSeatPoint, veh.AGPSeatKind
        timer.Simple(kind == "gunner" and 0 or 0.05, function()
            if not (IsValid(ply) and IsValid(ship) and ply:Alive()) or ply:InVehicle() or IsValid(ply:GetNWEntity("ScriptedVehicle", NULL)) then return end
            if kind == "gunner" or not M.GoodSpot(ship, ply, ply:GetPos()) then M.StandUp(ship, ply, pt) end
        end)
    end)
    -- the gunner's shots: the client's view direction from the gunner's eye on the hull
    function M.GunnerEye(ship)
        local mx = ship:OBBMaxs()
        return ship:LocalToWorld(Vector(mx.x * 0.62, 0, mx.z + 70))
    end
    net.Receive("AGP_DestinyGunFire", function(_, ply)
        local dir = net.ReadNormal()
        local v = ply:GetVehicle()
        local ship = IsValid(v) and v.AGPSeatKind == "gunner" and v.AGPShip
        if not (IsValid(ship) and ship.AGPWalkIn and M.MayCommand(ship, ply)) or ship.AGPHyperTravelling then return end
        if (ply.AGPDstGunT or 0) > CurTime() then return end
        ply.AGPDstGunT = CurTime() + 0.2
        local s = M.State(ship)
        if not s.alloc.weapons or s.power <= 0 then
            if (ply.AGPDstGunHint or 0) < CurTime() then ply.AGPDstGunHint = CurTime() + 3; say(ply, "agp_dstm_t_weap_off", "The weapons have no power (ship menu, STATUS).") end
            return
        end
        local from = M.GunnerEye(ship)
        local tr = util.TraceLine({ start = from, endpos = from + dir * cv("agp_destiny_sensor_range", 30000), mask = MASK_SHOT,
            filter = function(e) return e ~= ship and not AGP.ShipPart(ship, e) end })
        local before = ship.AGPShotsFired or 0
        ship:FireTurrets(tr.HitPos)
        if (ship.AGPShotsFired or 0) > before then s.power = math.max(0, s.power - 0.0008) end
    end)
    hook.Add("SetupPlayerVisibility", "AGP.DestinyMenuPVS", function(ply)
        local v = ply:GetVehicle()
        if IsValid(v) and v.AGPSeatKind == "gunner" and IsValid(v.AGPShip) then AddOriginToPVS(v.AGPShip:GetPos()) end
        -- the helm's cockpit view looks out from the bridge of the inside
        local ship = ply:GetNWEntity("ScriptedVehicle", NULL)
        if IsValid(ship) and ship.AGPWalkIn and IsValid(ship.AGPInterior) then AddOriginToPVS(ship.AGPInterior:LocalToWorld(M.COCKPIT_EYE)) end
    end)

    local function dialTo(ship, g)
        local gate = ship.AGPWalkGate
        if not (IsValid(gate) and IsValid(g)) then return false end
        gate:DialGate(AGPDialAddress(gate, g), true)
        return true
    end
    local function kinoOut(ship, ply, through)
        local w = W()
        if w and w.KinoLaunch then   -- (the walk-in code spawns the kino, gives the remote and says the line)
            local k2 = w.KinoLaunch(ship, ply, through)
            if IsValid(k2) then ship.AGPDstKino = k2 end
            return
        end
        if IsValid(ship.AGPDstKino) then ship.AGPDstKino:Remove() end
        local k = ents.Create("kino_ball")
        if not IsValid(k) then return end
        local g = ship.AGPWalkGate
        local pos, vel
        if through then
            if not (IsValid(g) and g.IsOpen and g.Outbound) then say(ply, "agp_dstm_t_kino_gate", "Dial out first: the kino goes through an open gate.") k:Remove() return end
            pos, vel = g:GetPos() + g:GetForward() * 90, -g:GetForward() * 260   -- (the gate's front faces the room)
        else
            local mn, mx = ship:OBBMins(), ship:OBBMaxs()
            pos, vel = ship:LocalToWorld(Vector(mx.x + 150, 0, (mn.z + mx.z) / 2)), ship:GetForward() * 150
        end
        k:SetPos(pos); k:SetAngles(vel:Angle())
        k.Owner = ply
        k:Spawn(); k:Activate()
        if k.CPPISetOwner then k:CPPISetOwner(ply) end
        local ph = k:GetPhysicsObject()
        if IsValid(ph) then ph:SetVelocity(vel) end
        if through then   -- on into the event horizon (its motion controller would stop it)
            local t0 = CurTime()
            hook.Add("Tick", "AGP.DestinyKino" .. k:EntIndex(), function()
                if not IsValid(k) or CurTime() - t0 > 3 or k:GetPos():Distance(pos) > 600 then hook.Remove("Tick", "AGP.DestinyKino" .. (IsValid(k) and k:EntIndex() or "")) return end
                local p2 = k:GetPhysicsObject()
                if IsValid(p2) then p2:SetVelocity(vel) end
            end)
        end
        ship.AGPDstKino = k
        if not ply:HasWeapon("kinoremote") then ply:Give("kinoremote") end
        say(ply, "agp_dstm_t_kino", "Kino out: watch it here, fly it with the kino remote.")
    end

    net.Receive("AGP_DestinyMenuCmd", function(_, ply)
        local ship, cmd, arg = net.ReadEntity(), net.ReadString(), net.ReadString()
        if not (IsValid(ship) and ship.AGPWalkIn and ply.AGPDstMenuShip == ship and CurTime() - (ply.AGPDstMenuT or 0) < 600) then return end
        local s = M.State(ship)
        if cmd == "refresh" then
            ply.AGPDstMenuPage = arg
        elseif cmd == "set" then
            if not (ply:IsAdmin() or game.SinglePlayer()) then return end
            local name, v = arg:match("^([%w_]+)=(.+)$")
            for _, st in ipairs(M.SETTINGS) do
                if st[1] == name and tonumber(v) then RunConsoleCommand(name, tostring(math.Clamp(tonumber(v), st[3], st[4]))) end
            end
            for _, st in ipairs(M.EXTRA_SETTINGS) do
                if st[1] == name and tonumber(v) and ConVarExists(name) then RunConsoleCommand(name, tonumber(v) > 0 and "1" or "0") end
            end
        elseif cmd == "lock" then
            if not M.IsOwner(ship, ply) then say(ply, "agp_dstm_t_owner", "Only the ship's owner sets the master code.") return end
            if W() and W().LockedBy then W().LockedBy(ship, ply) end   -- (the one who locks hears it once)
            s.locked = not s.locked
        elseif cmd == "allow" or cmd == "crew" then   -- the owner adds / removes a crew member
            if not M.IsOwner(ship, ply) then say(ply, "agp_dstm_t_owner_crew", "Only the ship's owner chooses the crew.") return end
            if s.crew[arg] then s.crew[arg], s.crewNames[arg] = nil, nil
            else
                local p = player.GetBySteamID(arg)
                s.crew[arg] = true
                s.crewNames[arg] = IsValid(p) and p:Nick() or arg
                if IsValid(p) then say(p, "agp_dstm_t_crew_added", "You are crew of the Destiny now.") end
            end
        elseif not M.MayCommand(ship, ply) then
            say(ply, "agp_dstm_t_locked", "The bridge is locked (master code).")
        elseif cmd == "alloc" and s.alloc[arg] ~= nil then s.alloc[arg] = not s.alloc[arg]
        elseif cmd == "scrub" then s.scrub = not s.scrub
        elseif cmd == "seal" then
            if W() and W().LockedBy then W().LockedBy(ship, ply) end
            s.sealed[arg] = not s.sealed[arg] or nil
        elseif cmd == "dial" then
            local g = ply.AGPDstGates and ply.AGPDstGates[tonumber(arg) or 0]
            local gate = ship.AGPWalkGate
            if IsValid(gate) and (gate.IsOpen or gate.Dialling or gate.Active) then say(ply, "agp_dstm_t_gate_busy", "The gate is busy.")
            elseif not s.alloc.gate then say(ply, "agp_dstm_t_gate_off", "The gate has no power (STATUS).")
            elseif IsValid(g) and IsValid(gate) and AGPDialLocal(gate, g) then say(ply, "agp_gate_local", "That gate is set to Local: from here it can't be reached. Press E on it and untick Local.")
            elseif IsValid(g) then dialTo(ship, g) end
        elseif cmd == "kino" or cmd == "kino_gate" then kinoOut(ship, ply, cmd == "kino_gate")
        elseif cmd == "kino_home" then if IsValid(ship.AGPDstKino) then ship.AGPDstKino:Remove() end
        elseif cmd == "wmode" then s.wmode = math.Clamp(tonumber(arg) or 0, 0, 2)
        elseif cmd == "target" then
            local e = ply.AGPDstContacts and ply.AGPDstContacts[tonumber(arg) or 0]
            s.target = (IsValid(e) and e ~= s.target) and e or nil
        elseif cmd == "fire" then
            if not (s.alloc.weapons and s.power > 0) then say(ply, "agp_dstm_t_weap_off", "The weapons have no power (ship menu, STATUS).")
            elseif not IsValid(s.target) then say(ply, "agp_dstm_t_no_target", "Choose a target first.")
            elseif s.target:IsPlayer() and M.IsCrew(ship, s.target) then say(ply, "agp_dstm_t_crew_target", "That is crew: the turrets do not fire at the crew.")
            else
                local t = s.target
                M.FireAt(ship, t)
                timer.Simple(0.45, function() if IsValid(ship) and IsValid(t) then M.FireAt(ship, t) end end)
                timer.Simple(0.9, function() if IsValid(ship) and IsValid(t) then M.FireAt(ship, t) end end)
            end
        end
        if cmd == "refresh" then M.Open(ship, ply, false, arg) return end
        timer.Simple(0.15, function() if IsValid(ship) and IsValid(ply) then M.Open(ship, ply, false) end end)
    end)
end

if CLIENT then
    -- the look (shared helpers other ships' menus can use: AGP.ShipMenuUI)
    AGP.ShipMenuUI = AGP.ShipMenuUI or {}
    local UI = AGP.ShipMenuUI
    function UI.Plate(x, y, w, h, cut, fill, line)
        local p = { { x = x + cut, y = y }, { x = x + w - cut, y = y }, { x = x + w, y = y + cut }, { x = x + w, y = y + h - cut },
            { x = x + w - cut, y = y + h }, { x = x + cut, y = y + h }, { x = x, y = y + h - cut }, { x = x, y = y + cut } }
        draw.NoTexture(); surface.SetDrawColor(fill); surface.DrawPoly(p)
        surface.SetDrawColor(line)
        for i = 1, #p do local a, b = p[i], p[i % #p + 1]; surface.DrawLine(a.x, a.y, b.x, b.y) end
    end
    -- a button in a theme { fill, hover, on, line, text, textOn, font }
    -- a button's text: in the button's own font, a long one smaller, a very long one smaller and in two lines
    surface.CreateFont("AGPUIBtnSmall", { extended = true, font = "Roboto", size = 12, weight = 600 })
    local function buttonText(txt, font, bw, bh, col)
        surface.SetFont(font)
        if surface.GetTextSize(txt) > bw - 8 then
            font = "AGPUIBtnSmall"
            surface.SetFont(font)
            if surface.GetTextSize(txt) > bw - 8 then
                local best, cut
                for at in string.gmatch(txt, "() ") do
                    local a, c = surface.GetTextSize(txt:sub(1, at - 1)), surface.GetTextSize(txt:sub(at + 1))
                    local m = math.max(a, c)
                    if not best or m < best then best, cut = m, at end
                end
                if cut then
                    draw.SimpleText(txt:sub(1, cut - 1), font, bw / 2, bh / 2 - 6, col, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
                    draw.SimpleText(txt:sub(cut + 1), font, bw / 2, bh / 2 + 6, col, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
                    return
                end
            end
        end
        draw.SimpleText(txt, font, bw / 2, bh / 2, col, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    function UI.Button(parent, theme, txt, x, y, w, fn, on, h)
        local b = vgui.Create("DButton", parent)
        b:SetPos(x, y); b:SetSize(w, h or 30); b:SetText(""); b.AGPText = txt
        b.DoClick = function() surface.PlaySound("buttons/lightswitch2.wav"); fn() end
        b.Paint = function(self2, bw, bh)
            local lit = on and on()
            UI.Plate(0, 0, bw, bh, 6, lit and theme.on or (self2:IsHovered() and theme.hover or theme.fill), theme.line)
            buttonText(self2.AGPText, theme.font, bw, bh, lit and theme.textOn or theme.text)
        end
        return b
    end

    -- A ship menu window you can play with: dragged at its top band (head px), resized at its left, right and bottom edges
    -- and corners, place and size kept (cookies under key), the keyboard stays with the game (ship keys, walking) except
    -- while typing in a text box; UI.SwapMouse(fr) gives the mouse to the ship (steering) and back. onResize(fr)
    -- after the size changed (lay the content out again).
    --
    local EDGE = 8
    UI.Windows = UI.Windows or {}
    function UI.MakeWindow(fr, key, minW, minH, head, onResize)
        local base = vgui.GetControlTable("DFrame")
        local w = math.Clamp(cookie.GetNumber(key .. "_w", fr:GetWide()), minW, ScrW() - 10)
        local h = math.Clamp(cookie.GetNumber(key .. "_h", fr:GetTall()), minH, ScrH() - 10)
        fr:SetSize(w, h)
        local x, y = cookie.GetNumber(key .. "_x", -1), cookie.GetNumber(key .. "_y", -1)
        if x < 0 or y < 0 then fr:Center() else fr:SetPos(math.Clamp(x, 0, ScrW() - w), math.Clamp(y, 0, ScrH() - h)) end
        fr:SetSizable(true); fr:SetDraggable(true); fr:SetScreenLock(true); fr:SetMinWidth(minW); fr:SetMinHeight(minH)
        fr:MakePopup()
        fr:SetKeyboardInputEnabled(false)
        fr.AGPPlayable = true
        UI.Windows[fr] = true
        local function save(self)
            local px, py = self:GetPos()
            cookie.Set(key .. "_x", px); cookie.Set(key .. "_y", py)
            cookie.Set(key .. "_w", self:GetWide()); cookie.Set(key .. "_h", self:GetTall())
        end
        local function edgesAt(self)
            local mx, my = self:ScreenToLocal(gui.MouseX(), gui.MouseY())
            local ww, hh = self:GetSize()
            if mx < 0 or my < 0 or mx > ww or my > hh then return nil end
            local l, r, b, t = mx < EDGE, mx > ww - EDGE, my > hh - EDGE, my < EDGE
            if l or r or b or t then return { l = l, r = r, b = b, t = t } end
        end
        fr.OnMousePressed = function(self, code)
            if code ~= MOUSE_LEFT then return end
            local e = edgesAt(self)
            if e then
                e.mx, e.my, e.x, e.y, e.w, e.h = gui.MouseX(), gui.MouseY(), self.x, self.y, self:GetWide(), self:GetTall()
                self.AGPEdge = e
                self:MouseCapture(true)
                return
            end
            local _, my = self:ScreenToLocal(gui.MouseX(), gui.MouseY())
            if my < (head or 24) then   -- the whole top band drags the window
                self.Dragging = { gui.MouseX() - self.x, gui.MouseY() - self.y }
                self:MouseCapture(true)
                return
            end
            return base.OnMousePressed(self, code)
        end
        fr.OnMouseReleased = function(self, code)
            if self.AGPEdge or self.Dragging then save(self) end
            self.AGPEdge = nil
            return base.OnMouseReleased(self, code)
        end
        local think = fr.Think
        fr.Think = function(self)
            base.Think(self)   -- (dragging, the corner, the pointer)
            local e = self.AGPEdge
            if e then
                if not input.IsMouseDown(MOUSE_LEFT) then self.AGPEdge = nil; self:MouseCapture(false); save(self)
                else
                    local dx, dy = gui.MouseX() - e.mx, gui.MouseY() - e.my
                    local nw, nh, nx, ny = e.w, e.h, e.x, e.y
                    if e.r then nw = math.Clamp(e.w + dx, minW, ScrW() - e.x) end
                    if e.l then nw = math.Clamp(e.w - dx, minW, e.x + e.w); nx = e.x + e.w - nw end
                    if e.b then nh = math.Clamp(e.h + dy, minH, ScrH() - e.y) end
                    if e.t then nh = math.Clamp(e.h - dy, minH, e.y + e.h); ny = e.y + e.h - nh end
                    self:SetPos(nx, ny)
                    self:SetSize(nw, nh)
                end
            end
            local hov = self.AGPEdge or (self:IsHovered() and edgesAt(self))
            if hov then
                local diag1 = (hov.t and hov.l) or (hov.b and hov.r)
                local diag2 = (hov.t and hov.r) or (hov.b and hov.l)
                self:SetCursor(diag1 and "sizenwse" or (diag2 and "sizenesw" or ((hov.t or hov.b) and "sizens" or "sizewe")))
            end
            -- the content follows the size (once it has settled)
            local cw, ch = self:GetSize()
            if cw ~= self.AGPLaidW or ch ~= self.AGPLaidH then
                if not self.AGPSizeT then self.AGPSizeT = CurTime() end
                if CurTime() - self.AGPSizeT > 0.12 or not (self.AGPEdge or self.Sizing) then
                    self.AGPLaidW, self.AGPLaidH, self.AGPSizeT = cw, ch, nil
                    if onResize then onResize(self) end
                    if not (self.AGPEdge or self.Sizing) then save(self) end
                end
            end
            if think then think(self) end
        end
        local close = fr.OnClose
        fr.OnClose = function(self)
            save(self)
            UI.Windows[self] = nil
            if close then close(self) end
        end
        fr.AGPLaidW, fr.AGPLaidH = fr:GetSize()
        if onResize then onResize(fr) end
        return fr
    end
    -- the mouse: to the window / to the ship (the window stays)
    function UI.SwapMouse(fr)
        if not IsValid(fr) then return end
        local on = not fr:IsMouseInputEnabled()
        fr:SetMouseInputEnabled(on)
        if not on then fr:SetKeyboardInputEnabled(false) end
        surface.PlaySound("buttons/lightswitch2.wav")
    end
    -- keyboard.lua asks this: may the ship keys work while the pointer shows? (yes: only our playable windows are open
    -- and nobody types in a text box)
    function UI.KeysPass()
        local any = false
        for f in pairs(UI.Windows) do
            if not IsValid(f) then UI.Windows[f] = nil
            elseif f:IsVisible() then
                any = true
                if f:IsKeyboardInputEnabled() then return false end
            end
        end
        if not any then return false end
        local tf = vgui.GetKeyboardFocus()
        if IsValid(tf) then return false end
        return not gui.IsGameUIVisible() and not gui.IsConsoleVisible()
    end
    hook.Add("OnTextEntryGetFocus", "AGP.ShipMenuKeys", function(p)
        for f in pairs(UI.Windows) do if IsValid(f) and IsValid(p) and p:HasParent(f) then f:SetKeyboardInputEnabled(true) end end
    end)
    hook.Add("OnTextEntryLoseFocus", "AGP.ShipMenuKeys", function(p)
        for f in pairs(UI.Windows) do if IsValid(f) and IsValid(p) and p:HasParent(f) then f:SetKeyboardInputEnabled(false) end end
    end)

    surface.CreateFont("AGPDstTitle", { extended = true, font = "Roboto", size = 26, weight = 800 })
    surface.CreateFont("AGPDstText", { extended = true, font = "Roboto", size = 15, weight = 600 })
    surface.CreateFont("AGPDstSmall", { extended = true, font = "Roboto", size = 13, weight = 500 })
    surface.CreateFont("AGPDstGlyph", { extended = true, font = "AGP Ancient", size = 18, weight = 400, antialias = true })
    surface.CreateFont("AGPDstAddr", { extended = true, font = "AGP Glyphs Universe", size = 20, weight = 400, antialias = true })
    local BG, PANEL, LINE, LINE2 = Color(6, 10, 16, 248), Color(12, 19, 30, 240), Color(80, 160, 240), Color(40, 80, 130)
    local GLY, TXT, DIM, WARN, GOOD = Color(110, 190, 255), Color(205, 228, 248), Color(120, 150, 180), Color(255, 140, 70), Color(120, 230, 170)
    local THEME = { fill = Color(14, 24, 38), hover = Color(26, 48, 74), on = Color(40, 100, 160), line = LINE, text = GLY, textOn = Color(235, 248, 255), font = "AGPDstText" }
    local L = function(k, d, ...) return AGP.L and AGP.L(k, d, ...) or string.format(d, ...) end
    local function mmss(s) s = math.max(0, math.floor(s)) return string.format("%02d:%02d", math.floor(s / 60), s % 60) end
    local function metres(u) return (AGP.Units and AGP.Units.Distance) and AGP.Units.Distance(u) or L("agp_dstm_dist", "%d m", math.Round(u * 0.0254)) end
    local SYS = { shield = { "agp_dstm_sys_shield", "Shields" }, ftl = { "agp_dstm_sys_ftl", "FTL drive" }, life = { "agp_dstm_sys_life", "Life support" },
        weapons = { "agp_dstm_sys_weapons", "Weapons" }, gate = { "agp_dstm_sys_gate", "Stargate" } }
    local SEC = { bow = { "agp_dstm_sec_bow", "Bow" }, mid = { "agp_dstm_sec_mid", "Middle" }, aft = { "agp_dstm_sec_aft", "Stern" } }
    local ROOMS = { gate = { "agp_dstm_r_gate", "Gate room" }, bridge = { "agp_dstm_r_bridge", "Bridge" }, kino = { "agp_dstm_r_kino", "Kino room" },
        chair = { "agp_dstm_r_chair", "Chair room" }, observation = { "agp_dstm_r_obs", "Observation deck" }, mess = { "agp_dstm_r_mess", "Mess hall" },
        infirmary = { "agp_dstm_r_infirmary", "Infirmary" }, quarters = { "agp_dstm_r_quarters", "Quarters" }, shield = { "agp_dstm_r_shield", "Shield room" } }
    local function roomName(n) local r = ROOMS[n] return r and L(r[1], r[2]) or (n ~= "" and n or L("agp_dstm_r_corridor", "corridor")) end
    local PAGES = { { "status", "agp_dstm_p_status", "STATUS" }, { "ftl", "agp_dstm_p_ftl", "FTL" }, { "dive", "agp_dstm_p_power", "POWER" },
        { "sensors", "agp_dstm_p_sensors", "SENSORS" }, { "weapons", "agp_dstm_p_weapons", "WEAPONS" },
        { "code", "agp_dstm_p_code", "MASTER CODE" }, { "crew", "agp_dstm_p_crew", "CREW" }, { "chair", "agp_dstm_p_chair", "CHAIR" },
        { "kino", "agp_dstm_p_kino", "KINO" }, { "admin", "agp_dstm_p_admin", "ADMIN" } }
    M.PAGES = PAGES
    local MENU = {}
    M.Client = MENU
    local function send(cmd, arg)
        if cmd ~= "refresh" then MENU.force = true end
        net.Start("AGP_DestinyMenuCmd"); net.WriteEntity(MENU.ship); net.WriteString(cmd); net.WriteString(arg or ""); net.SendToServer()
    end
    -- a bar: label, fraction, colour
    local function bar(p, x, y, w, label, f, col, txt)
        local pnl = vgui.Create("DPanel", p)
        pnl:SetPos(x, y); pnl:SetSize(w, 24)
        pnl.Paint = function(_, bw, bh)
            draw.SimpleText(label, "AGPDstText", 0, bh / 2, TXT, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            local bx = 150
            UI.Plate(bx, 3, bw - bx - 70, bh - 6, 3, Color(8, 14, 22), LINE2)
            local fw = math.floor((bw - bx - 74) * math.Clamp(f, 0, 1))
            if fw > 0 then draw.RoundedBox(0, bx + 2, 5, fw, bh - 10, col) end
            draw.SimpleText(txt or (math.Round(f * 100) .. " %"), "AGPDstText", bw - 4, bh / 2, TXT, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
        end
        return pnl
    end
    -- a text line (wrapped to the width w when given)
    -- the height of a text wrapped to width w (to place what comes under it)
    local function wrapH(txt, font, w)
        surface.SetFont(font)
        local lines, cur = 1, ""
        for word in string.gmatch(txt, "%S+") do
            local try = cur == "" and word or (cur .. " " .. word)
            if cur ~= "" and surface.GetTextSize(try) > w then lines = lines + 1; cur = word else cur = try end
        end
        local _, lh = surface.GetTextSize("Ag")
        return lines * lh
    end
    local function label(p, x, y, txt, col, font, w)
        local l = vgui.Create("DLabel", p)
        l:SetPos(x, y); l:SetFont(font or "AGPDstText"); l:SetText(txt); l:SetTextColor(col or TXT)
        if w then l:SetWide(w); l:SetWrap(true); l:SetTall(wrapH(txt, font or "AGPDstText", w - 4) + 2) else l:SizeToContents() end
        return l
    end
    -- where the next line starts under a (wrapped) text: at y, or lower when the text above it took more lines
    local function under(l, y) return math.max(y, l:GetY() + l:GetTall() + 5) end
    local function heading(p, y, txt)
        local l = label(p, 0, y, txt, GLY, "AGPDstText")
        local g = label(p, l:GetWide() + 12, y - 1, "DESTINY", LINE2, "AGPDstGlyph")
        return l, g
    end
    local function scroll(p, y)
        local sc = vgui.Create("DScrollPanel", p); sc:SetPos(0, y); sc:SetSize(p:GetWide(), math.max(40, p:GetTall() - y))
        return sc
    end
    local FILL = {}
    FILL.status = function(p, d, W)
        heading(p, 0, L("agp_dstm_power", "POWER"))
        bar(p, 0, 24, W, L("agp_dstm_reserve", "Reserve"), d.power, d.power < 0.15 and WARN or GLY)
        for i, k in ipairs(M.SYSTEMS) do
            local x, y = (i - 1) % 3 * (W / 3), 54 + math.floor((i - 1) / 3) * 34
            UI.Button(p, THEME, L(SYS[k][1], SYS[k][2]) .. ": " .. (d.alloc[k] and L("agp_dstm_on", "on") or L("agp_dstm_off", "off")), x, y, W / 3 - 8, function() send("alloc", k) end, function() return d.alloc[k] end)
        end
        heading(p, 130, L("agp_dstm_hull", "HULL"))
        bar(p, 0, 152, W, L("agp_dstm_shield", "Shield"), d.shield and 1 or 0, GLY, d.shield and L("agp_dstm_up", "up") or L("agp_dstm_down", "down"))
        for i, k in ipairs(M.SECTIONS) do
            local f = d.sections[k] or 1
            bar(p, 0, 152 + i * 26, W, L(SEC[k][1], SEC[k][2]), f, f < 0.3 and WARN or (f < 0.7 and Color(240, 200, 90) or GOOD))
        end
        heading(p, 264, L("agp_dstm_air", "AIR"))
        bar(p, 0, 286, W, "CO2", d.co2 / 10, d.co2 >= 5 and WARN or GOOD, string.format("%.1f %%", d.co2))
        UI.Button(p, THEME, L("agp_dstm_scrubbers", "CO2 scrubbers") .. ": " .. (d.scrub and L("agp_dstm_on", "on") or L("agp_dstm_off", "off")), 0, 316, math.max(220, W / 3 - 8), function() send("scrub") end, function() return d.scrub end)
        label(p, 0, 356, L("agp_dstm_seal", "Seal a room (its doors stay shut):"), DIM)
        local cols = W >= 640 and 4 or 3
        for i, r in ipairs(d.rooms) do
            local x, y = (i - 1) % cols * (W / cols), 378 + math.floor((i - 1) / cols) * 32
            UI.Button(p, THEME, roomName(r[1]) .. (r[2] and " [" .. L("agp_dstm_sealed", "sealed") .. "]" or ""), x, y, W / cols - 6, function() send("seal", r[1]) end, function() return r[2] end, 26)
        end
    end
    FILL.ftl = function(p, d, W)
        heading(p, 0, L("agp_dstm_p_ftl", "FTL"))
        if d.ftl.left > 0 then
            label(p, 0, 26, L("agp_dstm_ftl_left", "In FTL - next stop in %s", mmss(d.ftl.left)), GLY, "AGPDstTitle")
            bar(p, 0, 66, W, L("agp_dstm_trip", "Trip"), 1 - d.ftl.left / math.max(1, d.ftl.len), GLY, mmss(d.ftl.left))
        else
            label(p, 0, 26, d.ftl.ready > 0 and L("agp_dstm_ftl_cool", "Drive cooling down: %d s", math.ceil(d.ftl.ready)) or L("agp_dstm_ftl_ready", "FTL drive ready (bridge chair: hold the jump key)"), TXT)
            label(p, 0, 48, L("agp_dstm_ftl_cost", "One trip uses %d %% power. Reserve: %d %%", d.ftl.cost, math.Round(d.power * 100)), DIM)
        end
        local y = 100
        if d.chairList then
            heading(p, y, L("agp_dstm_all_gates", "ALL GATES (interface chair)"))
        else
            heading(p, y, L("agp_dstm_window", "DROP-OUT WINDOW"))
            label(p, 220, y, d.win > 0 and L("agp_dstm_win_left", "%s left", mmss(d.win)) or L("agp_dstm_win_none", "no window - after the next trip"), d.win > 0 and GOOD or DIM, nil, W - 220)
        end
        local sc = scroll(p, y + 26)
        if #d.gates == 0 then label(sc, 4, 4, L("agp_dstm_no_gates", "No gate in range."), DIM, nil, W - 12) end
        for i, g in ipairs(d.gates) do
            local row = sc:Add("DPanel"); row:Dock(TOP); row:SetTall(34); row:DockMargin(0, 0, 0, 4)
            row.Paint = function(_, w, h)
                UI.Plate(0, 0, w, h, 5, PANEL, LINE2)
                draw.SimpleText(g[1], "AGPDstAddr", 12, h / 2, GLY, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
                draw.SimpleText(g[1] .. (g[2] ~= "" and ("  " .. g[2]) or ""), "AGPDstText", 170, h / 2, TXT, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
                draw.SimpleText(metres(g[3]), "AGPDstSmall", w - 150, h / 2, DIM, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
            end
            UI.Button(row, THEME, d.gateBusy and L("agp_dstm_busy", "BUSY") or L("agp_dstm_dial", "DIAL"), W - 140, 3, 120, function() send("dial", tostring(i)) end, nil, 28)
        end
    end
    FILL.dive = function(p, d, W)
        heading(p, 0, L("agp_dstm_p_power", "POWER"))
        bar(p, 0, 26, W, L("agp_dstm_reserve", "Reserve"), d.power, d.power < 0.15 and WARN or GLY)
        local y = 64
        heading(p, y, L("agp_dstm_p_dive", "STAR DIVE"))
        y = y + 24
        if d.stars == 0 then
            label(p, 0, y, L("agp_dstm_no_star", "No star on this map (Spacebuild maps have them)."), DIM)
        elseif d.dive then
            label(p, 0, y, L("agp_dstm_star2", "Nearest star: %s, %s to its edge", d.dive.name, metres(d.dive.dist)), TXT)
            if d.dive.inside then
                label(p, 0, y + 26, d.dive.charging and L("agp_dstm_charging", "IN THE STAR - the shield holds, the reserve fills") or L("agp_dstm_burning", "IN THE STAR WITHOUT SHIELD - the hull burns!"), d.dive.charging and GOOD or WARN, "AGPDstTitle")
            end
        end
        y = y + 64
        local how = label(p, 0, y, L("agp_dstm_dive_how", "How: shield up, fly into the star, stay until the reserve is full, fly out."), DIM, nil, W)
        how = label(p, 0, under(how, y + 22), L("agp_dstm_dive_warn", "The shield must hold: without it the hull burns."), DIM, nil, W)
        y = under(how, y + 48) + 12
        heading(p, y, L("agp_dstm_recharge", "RECHARGE"))
        local slow = d.stars > 0 and d.trickle or d.stars == 0 and d.nostar
        label(p, 0, y + 24, slow and L("agp_dstm_slow_on", "The reserve fills slowly by itself (server setting).") or L("agp_dstm_slow_off", "No slow recharge here (server setting): star dives only."), slow and GOOD or DIM, nil, W)
    end
    -- the radar: the ship in the middle, its bow up; rings at a quarter, half, three quarters of the range
    local KIND = { player = { Color(255, 220, 110), "agp_dstm_k_player", "person" }, npc = { Color(255, 150, 70), "agp_dstm_k_npc", "NPC" },
        ship = { Color(255, 110, 110), "agp_dstm_k_ship", "ship" }, gate = { Color(110, 190, 255), "agp_dstm_k_gate", "Stargate" },
        star = { Color(255, 250, 220), "agp_dstm_k_star", "star" }, planet = { Color(140, 220, 150), "agp_dstm_k_planet", "planet" } }
    local function radar(p, x, y, size, d)
        local r = vgui.Create("DPanel", p)
        r:SetPos(x, y); r:SetSize(size, size)
        r.Paint = function(_, w, h)
            local cx, cy, R = w / 2, h / 2, w / 2 - 4
            draw.NoTexture()
            surface.SetDrawColor(4, 10, 18, 255); surface.DrawRect(0, 0, w, h)
            for k = 1, 4 do surface.DrawCircle(cx, cy, R * k / 4, LINE2.r, LINE2.g, LINE2.b, k == 4 and 255 or 120) end
            surface.SetDrawColor(LINE2); surface.DrawLine(cx - R, cy, cx + R, cy); surface.DrawLine(cx, cy - R, cx, cy + R)
            local a = (CurTime() * 1.6) % (math.pi * 2)
            surface.SetDrawColor(80, 160, 240, 120); surface.DrawLine(cx, cy, cx + math.sin(a) * R, cy - math.cos(a) * R)
            -- the ship: a small arrow, bow up
            surface.SetDrawColor(GLY); surface.DrawPoly({ { x = cx, y = cy - 8 }, { x = cx + 5, y = cy + 6 }, { x = cx - 5, y = cy + 6 } })
            local k = R / math.max(1, d.range or 30000)
            for _, c in ipairs(d.contacts or {}) do
                local sx, sy = cx - c[5] * k, cy - c[4] * k
                local col = c[8] and GOOD or (c[7] and WARN or (KIND[c[2]] or KIND.ship)[1])
                local off = (sx - cx) ^ 2 + (sy - cy) ^ 2 > R * R
                if off then   -- beyond the range (a star or planet): on the rim
                    local dd = math.sqrt((sx - cx) ^ 2 + (sy - cy) ^ 2)
                    sx, sy = cx + (sx - cx) / dd * R, cy + (sy - cy) / dd * R
                end
                local s = (c[2] == "star" or c[2] == "planet") and 5 or 3
                draw.RoundedBox(s, sx - s, sy - s, s * 2, s * 2, col)
                if c[9] ~= 0 and c[9] == d.target then surface.DrawCircle(sx, sy, 8, 255, 80, 80, 255) end
            end
            draw.SimpleText(metres(d.range or 30000), "AGPDstSmall", w - 6, h - 4, DIM, TEXT_ALIGN_RIGHT, TEXT_ALIGN_BOTTOM)
        end
        return r
    end
    local function contactRow(sc, c, W, d, withTarget, i)
        local row = sc:Add("DPanel"); row:Dock(TOP); row:SetTall(38); row:DockMargin(0, 0, 0, 3)
        local kind = KIND[c[2]] or KIND.ship
        row.Paint = function(_, w, h)
            UI.Plate(0, 0, w, h, 4, PANEL, (c[9] ~= 0 and c[9] == d.target) and WARN or LINE2)
            draw.RoundedBox(4, 8, h / 2 - 4, 8, 8, c[8] and GOOD or (c[7] and WARN or kind[1]))
            -- name above, kind (crew / fired at us) and distance below: no overlap however long the words are
            draw.SimpleText(c[1] ~= "" and c[1] or L(kind[2], kind[3]), "AGPDstText", 24, 11, TXT, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            local tag = L(kind[2], kind[3]) .. (c[8] and (" - " .. L("agp_dstm_crew_tag", "crew")) or (c[7] and (" - " .. L("agp_dstm_hostile", "fired at us")) or ""))
            draw.SimpleText(metres(c[3]) .. "   " .. tag, "AGPDstSmall", 24, 27, c[8] and GOOD or (c[7] and WARN or DIM), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        end
        if withTarget and not c[8] and (c[2] == "player" or c[2] == "npc" or c[2] == "ship") then
            UI.Button(row, THEME, (c[9] == d.target) and L("agp_dstm_untarget", "CLEAR") or L("agp_dstm_target", "TARGET"), W - 100, 7, 86, function() send("target", tostring(i)) end, function() return c[9] == d.target end, 24)
        end
    end
    FILL.sensors = function(p, d, W)
        heading(p, 0, L("agp_dstm_p_sensors", "SENSORS"))
        local n = 0
        for _, c in ipairs(d.contacts or {}) do if c[2] ~= "star" and c[2] ~= "planet" then n = n + 1 end end
        label(p, 220, 0, L("agp_dstm_contacts", "%d contacts", n), TXT)
        local size = math.Clamp(math.min(W * 0.48, p:GetTall() - 30), 160, 420)
        radar(p, 0, 26, size, d)
        local lx = size + 12
        local list = vgui.Create("DScrollPanel", p); list:SetPos(lx, 26); list:SetSize(W - lx, p:GetTall() - 26)
        if #(d.contacts or {}) == 0 then label(list, 4, 4, L("agp_dstm_no_contacts", "Nothing in range."), DIM, nil, W - lx - 12) end
        for i, c in ipairs(d.contacts or {}) do contactRow(list, c, W - lx, d, false, i) end
    end
    FILL.weapons = function(p, d, W)
        heading(p, 0, L("agp_dstm_p_weapons", "WEAPONS"))
        if not d.weaponsOn then label(p, 220, 0, L("agp_dstm_weap_nopower", "no power (STATUS: Weapons)"), WARN) end
        local MODES = { { 0, "agp_dstm_w_off", "OFF" }, { 1, "agp_dstm_w_defend", "DEFEND" }, { 2, "agp_dstm_w_auto", "AUTO" } }
        for i, m in ipairs(MODES) do
            UI.Button(p, THEME, L(m[2], m[3]), (i - 1) * (W / 3), 26, W / 3 - 8, function() send("wmode", tostring(m[1])) end, function() return d.wmode == m[1] end)
        end
        label(p, 0, 64, ({ [0] = L("agp_dstm_w_off_t", "The turrets fire only when someone aims them (helm: hold Mouse2; the weapons stations)."),
            L("agp_dstm_w_defend_t", "The turrets fire on their own at whoever fired at the ship (last 30 s)."),
            L("agp_dstm_w_auto_t", "The turrets fire on their own at NPCs, strangers and their ships. Never at the crew.") })[d.wmode] or "", DIM, nil, W)
        UI.Button(p, THEME, L("agp_dstm_fire", "FIRE AT THE TARGET"), 0, 100, W / 2 - 6, function() send("fire") end, nil, 30)
        label(p, W / 2 + 6, 100, #d.gunners > 0 and L("agp_dstm_gunners", "At the stations: %s", table.concat(d.gunners, ", ")) or L("agp_dstm_stations", "Front stations of the bridge: aim the turrets yourself."), #d.gunners > 0 and GLY or DIM, "AGPDstSmall", W / 2 - 6)
        local size = math.Clamp(math.min(W * 0.34, p:GetTall() - 150), 120, 300)
        radar(p, 0, 140, size, d)
        local lx = size + 12
        local list = vgui.Create("DScrollPanel", p); list:SetPos(lx, 140); list:SetSize(W - lx, p:GetTall() - 140)
        local any = false
        for i, c in ipairs(d.contacts or {}) do
            if c[2] == "player" or c[2] == "npc" or c[2] == "ship" then any = true; contactRow(list, c, W - lx, d, true, i) end
        end
        if not any then label(list, 4, 4, L("agp_dstm_no_targets", "No ship, person or NPC in range."), DIM, nil, W - lx - 12) end
    end
    FILL.code = function(p, d, W)
        heading(p, 0, L("agp_dstm_p_code", "MASTER CODE"))
        local st = label(p, 0, 26, d.locked and L("agp_dstm_locked2", "The bridge is LOCKED: only the crew (CREW page) and the interface chair may fly and use this menu.") or L("agp_dstm_unlocked", "The bridge is open: anyone aboard may fly and use this menu."), d.locked and WARN or TXT, nil, W)
        label(p, 0, under(st, 70), L("agp_dstm_owner", "Owner: %s", d.ownerName), DIM)
        if d.owner then
            UI.Button(p, THEME, d.locked and L("agp_dstm_unlock", "UNLOCK THE BRIDGE") or L("agp_dstm_lock", "LOCK THE BRIDGE"), 0, 96, W / 2 - 6, function() send("lock") end, function() return d.locked end)
        else
            label(p, 0, 100, L("agp_dstm_code_owner", "Only the owner sets the master code."), DIM)
        end
        label(p, 0, 140, L("agp_dstm_code_crew", "Who is crew: see the CREW page."), DIM)
    end
    FILL.crew = function(p, d, W)
        heading(p, 0, L("agp_dstm_p_crew", "CREW"))
        local nCrew = 0
        for _, q in ipairs(d.people) do if q[3] then nCrew = nCrew + 1 end end
        label(p, 220, 0, L("agp_dstm_crew_count", "Crew: %d   Aboard: %d", nCrew, d.aboard or 0), TXT)
        local how = label(p, 0, 24, d.owner and L("agp_dstm_crew_how_owner", "You are the owner: ADD a person aboard to make them crew. Crew may fly and use this menu when the bridge is locked; the turrets never fire at the crew. Your prop-protection friends are crew too.")
            or L("agp_dstm_crew_how", "The ship's owner chooses the crew here. Crew may fly and use this menu when the bridge is locked; the turrets never fire at the crew."), DIM, nil, W)
        local y = 24 + how:GetTall() + 6
        if d.pilot ~= "" then label(p, 0, y, L("agp_dstm_pilot", "At the helm: %s", d.pilot), GLY); y = y + 24 end
        local sc = scroll(p, y)
        local function rows(list, head)
            if #list == 0 then return end
            local h = sc:Add("DLabel"); h:Dock(TOP); h:SetTall(22); h:SetFont("AGPDstText"); h:SetTextColor(GLY); h:SetText(head)
            for _, q in ipairs(list) do
                local row = sc:Add("DPanel"); row:Dock(TOP); row:SetTall(30); row:DockMargin(0, 0, 0, 4)
                row.Paint = function(_, w, hh)
                    UI.Plate(0, 0, w, hh, 5, PANEL, q[3] and LINE2 or Color(70, 60, 40))
                    draw.SimpleText(q[1] .. (q[4] and ("  (" .. L("agp_dstm_is_owner", "owner") .. ")") or ""), "AGPDstText", 12, hh / 2, q[3] and GOOD or TXT, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
                    local where = q[7] and (q[8] == "helm" and L("agp_dstm_at_helm", "at the helm") or roomName(q[5])) or L("agp_dstm_not_aboard", "not aboard")
                    draw.SimpleText(where, "AGPDstText", w * 0.42, hh / 2, q[7] and GLY or DIM, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
                    if q[7] then draw.SimpleText(q[6] .. " HP", "AGPDstText", w - 150, hh / 2, q[6] < 40 and WARN or TXT, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER) end
                end
                if d.owner and not q[4] then
                    UI.Button(row, THEME, q[3] and L("agp_dstm_crew_remove", "REMOVE") or L("agp_dstm_crew_add", "ADD"), W - 140, 2, 120, function() send("crew", q[2]) end, function() return q[3] end, 26)
                end
            end
        end
        local crew, guests = {}, {}
        for _, q in ipairs(d.people) do if q[3] then crew[#crew + 1] = q elseif q[7] then guests[#guests + 1] = q end end
        rows(crew, L("agp_dstm_crew_list", "Crew"))
        rows(guests, L("agp_dstm_guests", "Aboard, not crew"))
    end
    FILL.chair = function(p, d, W)
        heading(p, 0, L("agp_dstm_p_chair", "CHAIR"))
        label(p, 0, 26, d.chair ~= "" and L("agp_dstm_chair_in", "In the interface chair: %s", d.chair) or L("agp_dstm_chair_free", "The interface chair is free."), d.chair ~= "" and GLY or TXT)
        local l = label(p, 0, 56, L("agp_dstm_chair_where", "Where: the chair room off the crossing, between the gate room and the bridge."), DIM, nil, W)
        l = label(p, 0, under(l, 80), L("agp_dstm_chair_sit", "Sit down: walk to the chair and press E. You then see the whole ship from outside; look round with the mouse."), DIM, nil, W)
        l = label(p, 0, under(l, 118), L("agp_dstm_chair_gates", "From the chair the FTL page lists every gate on the map, and a locked bridge lets you in."), DIM, nil, W)
        label(p, 0, under(l, 156), L("agp_dstm_chair_keys", "Key 1 in the chair opens this menu. E gets you up again."), DIM, nil, W)
    end
    FILL.kino = function(p, d, W)
        heading(p, 0, L("agp_dstm_p_kino", "KINO"))
        UI.Button(p, THEME, L("agp_dstm_kino_out", "SEND OUT"), 0, 26, W / 3 - 8, function() send("kino") end)
        UI.Button(p, THEME, L("agp_dstm_kino_gate", "THROUGH THE GATE"), W / 3, 26, W / 3 - 8, function() send("kino_gate") end)
        UI.Button(p, THEME, L("agp_dstm_kino_home", "RECALL"), W / 3 * 2, 26, W / 3 - 8, function() send("kino_home") end)
        local scr = vgui.Create("DPanel", p)
        scr:SetPos(0, 66); scr:SetSize(W, p:GetTall() - 90)
        scr.Paint = function(self2, w, h)
            UI.Plate(0, 0, w, h, 8, Color(0, 0, 0), LINE)
            local k = Entity(MENU.data and MENU.data.kino or 0)
            if not (IsValid(k) and k:GetClass() == "kino_ball") then
                draw.SimpleText(L("agp_dstm_kino_none", "no kino out"), "AGPDstText", w / 2, h / 2, DIM, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
                return
            end
            local x, y = self2:LocalToScreen(4, 4)
            AGP.RenderView(AGP.KinoView(k, { x = x, y = y, w = w - 8, h = h - 8, fov = 75, drawviewmodel = false, drawhud = false }))
            draw.SimpleText("KINO " .. k:EntIndex(), "AGPDstSmall", 12, 10, GLY)
        end
        label(p, 0, p:GetTall() - 20, L("agp_dstm_kino_help", "Fly it with the kino remote (given to you if you have none)."), DIM, "AGPDstSmall")
    end
    FILL.admin = function(p, d, W)
        heading(p, 0, L("agp_dstm_p_admin", "ADMIN"))
        local NAMES = { agp_destiny_window = { "agp_dstm_s_window", "Drop-out window (s)" }, agp_destiny_gate_range = { "agp_dstm_s_range", "Gate range" },
            agp_destiny_trickle = { "agp_dstm_s_trickle", "Power trickle without stars" }, agp_destiny_ftl_cost = { "agp_dstm_s_ftl_cost", "FTL trip cost (%)" },
            agp_destiny_co2 = { "agp_dstm_s_co2", "CO2 hurts" }, agp_destiny_stardive = { "agp_dstm_s_dive", "Star dives" },
            agp_destiny_admin_code = { "agp_dstm_s_admin_code", "Admins pass the master code" }, agp_destiny_sensor_range = { "agp_dstm_s_sensor", "Sensor and turret range" },
            agp_destiny_ship_power = { "agp_dstm_s_ship_power", "Shield runs on ship power (0: on the power node)" },
            agp_destiny_recharge_nostar = { "agp_dstm_s_nostar", "Slow recharge on maps without a star" } }
        local sc = scroll(p, 30)
        for _, st in ipairs(d.settings) do
            local row = sc:Add("DPanel"); row:Dock(TOP); row:SetTall(32); row:DockMargin(0, 0, 0, 4); row.Paint = nil
            local n = NAMES[st[1]] or { st[1], st[1] }
            local bw = 150
            local x = sc:GetWide() - bw - 20
            local txt = L(n[1], n[2])   -- (a long name: smaller, two lines if need be, never under the switch)
            surface.SetFont("AGPDstText")
            if surface.GetTextSize(txt) <= x - 10 then label(row, 0, 7, txt, TXT)
            else
                local h = wrapH(txt, "AGPDstSmall", x - 14)
                label(row, 0, math.max(0, (32 - h) / 2), txt, TXT, "AGPDstSmall", x - 10)
            end
            if st[3] == 0 and st[4] == 1 then
                UI.Button(row, THEME, st[2] > 0 and L("agp_dstm_on", "on") or L("agp_dstm_off", "off"), x, 2, bw, function() send("set", st[1] .. "=" .. (st[2] > 0 and 0 or 1)) end, function() return st[2] > 0 end, 28)
            else
                local e = vgui.Create("DNumberWang", row)
                e:SetPos(x, 3); e:SetSize(bw, 26); e:SetMinMax(st[3], st[4]); e:SetValue(st[2])
                e:SetFont("AGPDstText")
                e.Paint = function(self2, w, h)   -- (the default skin's dark text vanished on the dark screen)
                    surface.SetDrawColor(THEME.fill); surface.DrawRect(0, 0, w, h)
                    surface.SetDrawColor(self2:HasFocus() and GLY or THEME.line); surface.DrawOutlinedRect(0, 0, w, h)
                    self2:DrawTextEntryText(TXT, THEME.on, TXT)
                end
                e.OnEnter = function(self2) send("set", st[1] .. "=" .. self2:GetValue()) end
                e.OnLoseFocus = function(self2) if tonumber(self2:GetValue()) ~= st[2] then send("set", st[1] .. "=" .. self2:GetValue()) end end
            end
        end
    end
    M.FILL = FILL

    -- the window
    local function build(ship)
        local fr = vgui.Create("DFrame")
        MENU.frame = fr
        fr:SetTitle(""); fr:SetSize(math.min(ScrW() - 40, 900), math.min(ScrH() - 40, 620)); fr:ShowCloseButton(false)
        MENU.page = MENU.page or cookie.GetString("agp_dstmenu_page", "status")
        local glyphs = "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789"
        local row = ""
        for _ = 1, 48 do local i = math.random(1, #glyphs); row = row .. glyphs:sub(i, i) end
        fr.Paint = function(self2, w, h)
            UI.Plate(0, 0, w, h, 20, BG, LINE)
            UI.Plate(6, 6, w - 12, h - 12, 16, Color(0, 0, 0, 0), LINE2)
            draw.SimpleText("DESTINY", "AGPDstTitle", 30, 16, GLY)
            render.SetScissorRect(self2:LocalToScreen(170, 0), 0, select(1, self2:LocalToScreen(w - 330, 0)), ScrH(), true)
            draw.SimpleText(row, "AGPDstGlyph", 170, 22, LINE2)
            render.SetScissorRect(0, 0, 0, 0, false)
            local dd = MENU.data
            if dd and not dd.may then draw.SimpleText(L("agp_dstm_view_only", "bridge locked: view only"), "AGPDstText", w - 70, 48, WARN, TEXT_ALIGN_RIGHT) end
            -- the mouse: which way key 1 swaps it now
            local mouseIn = self2:IsMouseInputEnabled()
            draw.SimpleText(mouseIn and L("agp_dstm_mouse_ship", "[1] mouse to the ship") or L("agp_dstm_mouse_menu", "[1] mouse to the menu"), "AGPDstSmall", w - 64, 22, mouseIn and DIM or GOOD, TEXT_ALIGN_RIGHT)
            surface.SetDrawColor(LINE2); surface.DrawLine(176, 60, 176, h - 20)
        end
        fr.AGPClose = UI.Button(fr, THEME, "X", fr:GetWide() - 52, 14, 32, function() fr:Close() end)
        local body = vgui.Create("DPanel", fr); body.Paint = nil
        fr.AGPBody = body
        local tabs = {}
        -- a page taller than the window (a small window) scrolls; its scroll stays put when the numbers refresh
        fr.AGPFill = function()
            local keep = IsValid(MENU.wrap) and MENU.wrapPage == MENU.page and MENU.wrap:GetVBar():GetScroll() or 0
            body:Clear()
            MENU.wrap = nil
            local dd = MENU.data
            local function fill(target)
                local ok, err = pcall(FILL[MENU.page] or FILL.status, target, dd, target:GetWide())
                if not ok then label(target, 0, 0, "error: " .. tostring(err), WARN) end
            end
            fill(body)
            local bottom = 0
            for _, c in ipairs(body:GetChildren()) do
                if not c:IsMarkedForDeletion() then local _, cy = c:GetPos(); bottom = math.max(bottom, cy + c:GetTall()) end
            end
            if bottom <= body:GetTall() + 2 then return end
            for _, c in ipairs(body:GetChildren()) do c:Remove() end
            local sc = vgui.Create("DScrollPanel", body); sc:SetPos(0, 0); sc:SetSize(body:GetWide(), body:GetTall())
            local cvs = sc:Add("DPanel"); cvs:SetPos(0, 0); cvs:SetSize(body:GetWide() - 18, bottom + 8); cvs.Paint = nil
            fill(cvs)
            MENU.wrap, MENU.wrapPage = sc, MENU.page
            sc:InvalidateLayout(true)
            if keep > 0 then sc:GetVBar():SetScroll(keep) end
        end
        fr.AGPTabs = function()
            for _, t in ipairs(tabs) do if IsValid(t) then t:Remove() end end
            tabs = {}
            local y = 64
            local step = math.Clamp(math.floor((fr:GetTall() - 84) / #PAGES), 30, 40)
            for _, pg in ipairs(PAGES) do
                if pg[1] ~= "admin" or (MENU.data and MENU.data.admin) then
                    tabs[#tabs + 1] = UI.Button(fr, THEME, L(pg[2], pg[3]), 20, y, 146, function()
                        MENU.page = pg[1]; cookie.Set("agp_dstmenu_page", pg[1]); send("refresh", pg[1]); fr.AGPFill()
                    end, function() return MENU.page == pg[1] end, step - 6)
                    y = y + step
                end
            end
        end
        UI.MakeWindow(fr, "agp_dstmenu", 700, 520, 60, function(self2)
            body:SetPos(196, 64); body:SetSize(self2:GetWide() - 220, self2:GetTall() - 84)
            if IsValid(self2.AGPClose) then self2.AGPClose:SetPos(self2:GetWide() - 52, 14) end
            self2.AGPTabs()
            self2.AGPFill()
        end)
        -- live while open (power, timers, the radar, the kino screen)
        local baseThink = fr.Think
        fr.Think = function(self2)
            baseThink(self2)
            if (fr.AGPNext or 0) < CurTime() then fr.AGPNext = CurTime() + 1; if IsValid(MENU.ship) then send("refresh", MENU.page) end end
            if input.IsKeyDown(KEY_ESCAPE) then fr:Close() end
            if not IsValid(MENU.ship) then fr:Close() end
        end
        local close = fr.OnClose
        fr.OnClose = function(self2) if close then close(self2) end; MENU.frame = nil end
        return fr
    end
    function M.CloseMenu() if IsValid(MENU.frame) then MENU.frame:Close() end end

    net.Receive("AGP_DestinyMenu", function()
        local ship = net.ReadEntity()
        local open = net.ReadBool()
        local page = net.ReadString()
        local n = net.ReadUInt(16)
        local raw = util.Decompress(net.ReadData(n)) or ""
        local d = util.JSONToTable(raw)
        if not d then return end
        local fr = MENU.frame
        -- an update for a window that is no longer open is dropped (closing it once closes it: the last refresh's answer
        -- opened it again)
        if not open and not IsValid(fr) then return end
        if MENU.ship ~= ship and IsValid(fr) then fr:Close(); fr = nil end
        MENU.ship, MENU.data = ship, d
        if page ~= "" then MENU.page = page end
        if IsValid(fr) then
            if open then fr:SetMouseInputEnabled(true); if page ~= "" then fr.AGPTabs() end end
            -- rebuilt only when something changed (the admin page only when asked: its number fields keep their typing)
            if raw ~= MENU.raw and (MENU.page ~= "admin" or MENU.force) or (open and page ~= "") then fr.AGPFill() end
            MENU.raw, MENU.force = raw, nil
            return
        end
        MENU.raw = raw
        build(ship)
        send("refresh", MENU.page)
    end)
    -- key 1 in a seat of the ship (or flying it): the window opens; while it is open 1 swaps the mouse between the window
    -- and the ship (the window stays: it closes with X or Esc)
    local last1 = false
    local function inShip(ply)
        local veh = ply:GetVehicle()
        if M.SeatShip(veh) then return true end
        local s = ply:GetNWEntity("ScriptedVehicle", NULL)
        return IsValid(s) and s:GetClass() == "sg_vehicle_destiny" and s:GetNWBool("AGPWalkIn")
    end
    hook.Add("Think", "AGP.DestinyMenuKey", function()
        local ply = LocalPlayer()
        if not IsValid(ply) then return end
        local seated = inShip(ply)
        if not seated and not IsValid(MENU.frame) then last1 = false return end
        local down = input.IsKeyDown(KEY_1) and not IsValid(vgui.GetKeyboardFocus()) and not gui.IsGameUIVisible() and not ply:IsTyping()
        if down and not last1 then
            if IsValid(MENU.frame) then UI.SwapMouse(MENU.frame)
            elseif seated then net.Start("AGP_DestinyMenuKey"); net.SendToServer() end
        end
        last1 = down
    end)
    -- (another addon's 1 bind, e.g. weapon slot 1, does nothing in the seats while the menu key is ours)
    hook.Add("PlayerBindPress", "AGP.DestinyMenuKey", function(ply, bind, pressed)
        if bind == "slot1" and (inShip(ply) or IsValid(MENU.frame)) then return true end
    end)

    -- the weapons stations: the view from the hull, turned with the mouse; Mouse1 fires the turrets at the crosshair
    local function gunnerShip()
        local ply = LocalPlayer()
        local veh = IsValid(ply) and ply:GetVehicle()
        if not (IsValid(veh) and veh:GetNWString("AGPDstSeat") == "gunner") then return end
        local ship = M.SeatShip(veh)
        if IsValid(ship) and not ship:IsDormant() then return ship, veh end
    end
    local function gunnerEye(ship)
        local mx = ship:OBBMaxs()
        return ship:LocalToWorld(Vector(mx.x * 0.62, 0, mx.z + 70))
    end
    hook.Add("CalcVehicleView", "AGP.DestinyGunner", function(veh, ply, view)
        if not (IsValid(veh) and veh:GetNWString("AGPDstSeat") == "gunner") then return end
        local ship = M.SeatShip(veh)
        local it = IsValid(ship) and ship:GetNWEntity("AGPInterior", NULL)
        if not (IsValid(ship) and IsValid(it)) or ship:IsDormant() then return end
        -- the seat's view is in the interior's frame (+X = the bow): turned into the hull's
        view.origin = gunnerEye(ship)
        view.angles = ship:LocalToWorldAngles(it:WorldToLocalAngles(view.angles))
        view.angles.r = 0   -- (the horizon stays level when the hull is banked)
        view.drawviewer = false
        view.fov = 80
        return view
    end)
    local nextGun = 0
    hook.Add("Think", "AGP.DestinyGunner", function()
        local ship = gunnerShip()
        if not ship or CurTime() < nextGun then return end
        if input.IsMouseDown(MOUSE_LEFT) and not vgui.CursorVisible() then
            nextGun = CurTime() + 0.25
            net.Start("AGP_DestinyGunFire"); net.WriteNormal(EyeAngles():Forward()); net.SendToServer()
        end
    end)
    -- (Mouse1 in the seat would also be the seat's own attack: nothing else)
    hook.Add("PlayerBindPress", "AGP.DestinyGunner", function(ply, bind)
        if gunnerShip() and (bind == "+attack" or bind == "+attack2") then return true end
    end)

    -- the seats' key hint (the helm has the ship HUD with its F1 controls plate)
    surface.CreateFont("AGPDstHint", { extended = true, font = "Roboto", size = 16, weight = 700 })
    hook.Add("HUDPaint", "AGP.DestinySeatHint", function()
        local ply = LocalPlayer()
        local veh = IsValid(ply) and ply:GetVehicle()
        if not M.SeatShip(veh) then return end
        local kind = veh:GetNWString("AGPDstSeat")
        if kind == "" and veh:GetNWBool("AGPIface") then kind = "iface" end
        local parts = { { "1", IsValid(MENU.frame) and L("agp_dstm_h_mouse", "mouse: menu / ship") or L("agp_dstm_h_menu", "ship menu") } }
        if kind == "gunner" then table.insert(parts, 1, { "LMB", L("agp_dstm_h_fire", "fire the turrets") }) end
        parts[#parts + 1] = { "E", L("agp_dstm_h_up", "get up") }
        surface.SetFont("AGPDstHint")
        local w = 20
        for _, pt in ipairs(parts) do w = w + surface.GetTextSize(pt[1]) + surface.GetTextSize(pt[2]) + 46 end
        local x, y = ScrW() / 2 - w / 2, ScrH() - 64
        UI.Plate(x, y, w, 34, 8, Color(6, 10, 16, 220), LINE2)
        local cx = x + 14
        for _, pt in ipairs(parts) do
            local kw = surface.GetTextSize(pt[1]) + 12
            surface.SetDrawColor(LINE); surface.DrawOutlinedRect(cx, y + 7, kw, 20)
            draw.SimpleText(pt[1], "AGPDstHint", cx + kw / 2, y + 17, GLY, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            draw.SimpleText(pt[2], "AGPDstHint", cx + kw + 8, y + 17, TXT, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            cx = cx + kw + 8 + surface.GetTextSize(pt[2]) + 26
        end
        if kind == "gunner" and not vgui.CursorVisible() then   -- the gunner's crosshair
            local cx2, cy2 = ScrW() / 2, ScrH() / 2
            surface.DrawCircle(cx2, cy2, 12, 255, 210, 90, 230)
            surface.SetDrawColor(255, 210, 90, 230)
            surface.DrawRect(cx2 - 22, cy2, 8, 1); surface.DrawRect(cx2 + 15, cy2, 8, 1); surface.DrawRect(cx2, cy2 - 22, 1, 8); surface.DrawRect(cx2, cy2 + 15, 1, 8)
        end
    end)
end
