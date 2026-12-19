-- Ascension Gates: shared code for walk-in ship interiors, TARDIS style - the walkable inside is a
-- still-standing copy parked in free space of the map, linked to the flying hull by agp_portal windows/doorways and by
-- a Stargate on board. It never moves, so the crew is never shaken and its many collision pieces cannot crash the
-- physics engine (memory fs13-landing-crash). First user: the walk-in Destiny (agp_destiny_interior,
-- agp_destiny_walkin.lua). The Ha'tak (agp_hatak) still has its own copies of the spot search and the crew rules.
--
-- Layout (data, interior-local units, +X = the ship's bow, 1:1 for players):
--   rooms     = { { name, min, max, model = optional room model, origin, yaw, inset, blocks = { { min, max } }, points = {
--                   name = { pos, yaw } } } }   -- a room without a (present) model is built from placeholder boxes
--                   (min / max = inner faces; a model room's min / max are its outer planes, inset = wall to the face)
--   doorways  = { { pos (floor centre on the wall line), yaw (way through: 0 = along +X), w, h, door = "destiny" } }
--   windows   = { { pos (centre on the wall's inner face), yaw (the way it looks out), w, h, hull = point on the hull } }
--   wall      = placeholder wall thickness
AddCSLuaFile()
AGP = AGP or {}
AGP.Interior = AGP.Interior or {}
local I = AGP.Interior

-- a room's model is used when it is there (the graphics helper's room models); else placeholder boxes
function I.RoomModel(r)
    return r.model and file.Exists(r.model, "GAME") and r.model or nil
end

-- box a minus box b ({ mn, mx }, axis-aligned): the pieces of a outside b (a itself when they do not overlap)
function I.Subtract(a, b)
    local amn, amx, bmn, bmx = a[1], a[2], b[1], b[2]
    if amx.x <= bmn.x or amn.x >= bmx.x or amx.y <= bmn.y or amn.y >= bmx.y or amx.z <= bmn.z or amn.z >= bmx.z then return { a } end
    local out = {}
    local cmn, cmx = Vector(amn), Vector(amx)
    for _, k in ipairs({ "x", "y", "z" }) do
        if cmn[k] < bmn[k] then
            local mx2 = Vector(cmx); mx2[k] = bmn[k]
            out[#out + 1] = { Vector(cmn), mx2 }
            cmn[k] = bmn[k]
        end
        if cmx[k] > bmx[k] then
            local mn2 = Vector(cmn); mn2[k] = bmx[k]
            out[#out + 1] = { mn2, Vector(cmx) }
            cmx[k] = bmx[k]
        end
    end
    return out
end

local function cutAll(list, holes)
    for _, h in ipairs(holes) do
        local nxt = {}
        for _, b in ipairs(list) do for _, p in ipairs(I.Subtract(b, h)) do nxt[#nxt + 1] = p end end
        list = nxt
    end
    return list
end

-- an opening across a wall: centre (pos), the way through (yaw), width, height, from the floor (pos.z) up; deep enough
-- for two walls side by side
local function opening(pos, yaw, w, h, depth, bottom)
    local along = math.abs(math.cos(math.rad(yaw))) > 0.7   -- the way through runs along X
    local hw, hd = w / 2, depth / 2
    local z0 = pos.z + (bottom or 0)
    if along then return { Vector(pos.x - hd, pos.y - hw, z0), Vector(pos.x + hd, pos.y + hw, z0 + h) } end
    return { Vector(pos.x - hw, pos.y - hd, z0), Vector(pos.x + hw, pos.y + hd, z0 + h) }
end

-- the placeholder shells of a layout: solid (collision) boxes, look boxes (walls with the windows cut out as well) and
-- light strips; all { mn, mx } in interior space. Built the same on the server (collision) and the client (the look).
function I.LayoutBoxes(L)
    local T = L.wall or 16
    local doorHoles, winHoles = {}, {}
    for _, d in ipairs(L.doorways or {}) do doorHoles[#doorHoles + 1] = opening(d.pos, d.yaw or 0, d.w or 120, d.h or 160, T * 2 + 8) end
    for _, w in ipairs(L.windows or {}) do
        winHoles[#winHoles + 1] = opening(w.pos, w.yaw or 0, w.w, w.h, T * 2 + 4, -w.h / 2)
    end
    local solid, look, strips = {}, {}, {}
    for _, r in ipairs(L.rooms or {}) do
        if not I.RoomModel(r) then
            local ins = Vector(r.inset or 0, r.inset or 0, 0)   -- a model room's box is its outer planes
            local mn, mx = r.min + ins, r.max - ins
            local slabs = {
                { Vector(mn.x - T, mn.y - T, mn.z - T), Vector(mx.x + T, mx.y + T, mn.z), "floor" },
                { Vector(mn.x - T, mn.y - T, mx.z), Vector(mx.x + T, mx.y + T, mx.z + T), "ceil" },
                { Vector(mn.x - T, mn.y - T, mn.z), Vector(mn.x, mx.y + T, mx.z), "wall" },
                { Vector(mx.x, mn.y - T, mn.z), Vector(mx.x + T, mx.y + T, mx.z), "wall" },
                { Vector(mn.x, mn.y - T, mn.z), Vector(mx.x, mn.y, mx.z), "wall" },
                { Vector(mn.x, mx.y, mn.z), Vector(mx.x, mx.y + T, mx.z), "wall" },
            }
            for _, s in ipairs(slabs) do
                for _, b in ipairs(cutAll({ { s[1], s[2] } }, doorHoles)) do
                    b.kind = s[3]; solid[#solid + 1] = b
                    for _, v in ipairs(cutAll({ b }, winHoles)) do v.kind = s[3]; look[#look + 1] = v end
                end
            end
            for _, bl in ipairs(r.blocks or {}) do
                local b = { bl[1], bl[2], kind = "block" }
                solid[#solid + 1] = b; look[#look + 1] = b
            end
            -- light strips along the foot of each wall (a hair off it), gaps at the doorways
            local z0, z1, o = mn.z + 6, mn.z + 10, 3
            for _, s in ipairs({ { Vector(mn.x, mn.y, z0), Vector(mn.x + o, mx.y, z1) }, { Vector(mx.x - o, mn.y, z0), Vector(mx.x, mx.y, z1) },
                { Vector(mn.x, mn.y, z0), Vector(mx.x, mn.y + o, z1) }, { Vector(mn.x, mx.y - o, z0), Vector(mx.x, mx.y, z1) } }) do
                for _, b in ipairs(cutAll({ s }, doorHoles)) do strips[#strips + 1] = b end
            end
            -- and one along the middle of the ceiling
            local c = (mn + mx) / 2
            local long = (mx.x - mn.x) >= (mx.y - mn.y)
            strips[#strips + 1] = long and { Vector(mn.x + 40, c.y - 6, mx.z - 3), Vector(mx.x - 40, c.y + 6, mx.z) }
                or { Vector(c.x - 6, mn.y + 40, mx.z - 3), Vector(c.x + 6, mx.y - 40, mx.z) }
        end
    end
    return solid, look, strips
end

-- the whole layout's box (rooms + walls)
function I.LayoutBounds(L)
    local T = (L.wall or 16) + 2
    local mn, mx = Vector(1e9, 1e9, 1e9), Vector(-1e9, -1e9, -1e9)
    for _, r in ipairs(L.rooms or {}) do
        mn = Vector(math.min(mn.x, r.min.x - T), math.min(mn.y, r.min.y - T), math.min(mn.z, r.min.z - T))
        mx = Vector(math.max(mx.x, r.max.x + T), math.max(mx.y, r.max.y + T), math.max(mx.z, r.max.z + T))
    end
    return mn, mx
end

-- the 8 corners of a box (a convex for PhysicsInitMultiConvex)
function I.Corners(b)
    local mn, mx = b[1], b[2]
    return { Vector(mn.x, mn.y, mn.z), Vector(mx.x, mn.y, mn.z), Vector(mn.x, mx.y, mn.z), Vector(mx.x, mx.y, mn.z),
        Vector(mn.x, mn.y, mx.z), Vector(mx.x, mn.y, mx.z), Vector(mn.x, mx.y, mx.z), Vector(mx.x, mx.y, mx.z) }
end

if SERVER then
    -- a box (mn, mx around pos, not turned) is free: inside the map at every corner, no world and nothing solid in it
    function I.SpotFree(pos, mn, mx, ignore)
        for _, x in ipairs({ mn.x, mx.x }) do for _, y in ipairs({ mn.y, mx.y }) do for _, z in ipairs({ mn.z, mx.z }) do
            if not util.IsInWorld(pos + Vector(x, y, z)) then return false end
        end end end
        local tr = util.TraceHull({ start = pos, endpos = pos, mins = mn, maxs = mx, mask = MASK_SOLID,
            filter = function(e) return not (e:IsPlayer() or (ignore and ignore(e))) end })
        return not (tr.Hit or tr.StartSolid)
    end

    -- free room for an interior: high up in the map, at least minDist from away (the Ha'tak's search, any box)
    function I.FindSpot(mn, mx, away, minDist, ignore)
        local wmn, wmx = game.GetWorld():GetModelBounds()
        local pad = Vector(300, 300, 300)
        local bmn, bmx = mn - pad, mx + pad
        for z = wmx.z - bmx.z - 200, wmn.z - bmn.z + 200, -2000 do
            for x = wmn.x - bmn.x + 500, wmx.x - bmx.x - 500, 3500 do
                for y = wmn.y - bmn.y + 500, wmx.y - bmx.y - 500, 3500 do
                    local p = Vector(x, y, z)
                    if (not away or p:Distance(away) > (minDist or 9000)) and I.SpotFree(p, bmn, bmx, ignore) then return p end
                end
            end
        end
    end

    -- players and NPCs inside an interior's box
    function I.Aboard(it)
        local out = {}
        if not IsValid(it) then return out end
        local mn, mx = it:WorldSpaceAABB()
        mn, mx = mn - Vector(64, 64, 64), mx + Vector(64, 64, 64)
        for _, e in ipairs(ents.FindInBox(mn, mx)) do
            if (e:IsPlayer() and e:Alive()) or e:IsNPC() or e:IsNextBot() then out[#out + 1] = e end
        end
        return out
    end

    -- the ship is destroyed: nobody aboard survives. Taken to the matching place in the real hull (map: interior point ->
    -- hull point) and killed by the blast there - a body left in the parked interior fell through the floor when it was
    -- removed (the Ha'tak)
    function I.KillAboard(it, ship, map, at)
        for _, c in ipairs(I.Aboard(it)) do
            if c:IsPlayer() and c:InVehicle() then c:ExitVehicle() end
            if c:IsPlayer() then c:ScreenFade(SCREENFADE.IN, Color(255, 240, 200, 255), 1.2, 0.3) end
            if IsValid(ship) and map then c:SetPos(map(c:GetPos())) end
            if c:IsPlayer() and c:HasGodMode() then c:GodDisable() end
            local d = DamageInfo()
            d:SetDamage(100000); d:SetDamageType(DMG_BLAST)
            d:SetAttacker(game.GetWorld()); d:SetInflictor(game.GetWorld()); d:SetDamagePosition(at or c:GetPos())
            d:SetDamageForce(Vector(0, 0, 12000))
            c:TakeDamageInfo(d)
            if c:IsPlayer() and c:Alive() then c:Kill() end
        end
    end

    -- the ship is removed (undo, remover, clean-up): everyone aboard steps out beside the hull instead of falling
    function I.Evacuate(it, ship)
        for _, c in ipairs(I.Aboard(it)) do
            if c:IsPlayer() and c:InVehicle() then c:ExitVehicle() end
            local spot = IsValid(ship) and AGP.ShipExitSpot and AGP.ShipExitSpot(ship, c, ship:GetPos() + Vector(0, 0, 200))
            if c:IsPlayer() then
                if spot then c:SetPos(spot) else c:Spawn() end
                c:SetVelocity(-c:GetVelocity())
            elseif spot then
                c:SetPos(spot)
            else
                c:Remove()
            end
        end
    end

    -- send an interior (and its parts) only to players near it or near its ship; the client never draws it directly from
    -- outside (agp_portal hidden volume), so nobody sees a second ship in the sky. Call from the interior's Think.
    function I.CollectChildren(it)
        local seen = {}
        for _, e in ipairs(it.Hidden) do seen[e] = true end
        local function add(e)
            for _, c in ipairs(e:GetChildren()) do
                if IsValid(c) and not seen[c] then seen[c] = true; table.insert(it.Hidden, c); add(c) end
            end
        end
        for i = 1, #it.Hidden do if IsValid(it.Hidden[i]) then add(it.Hidden[i]) end end
        it.HiddenFor = nil   -- send the transmit rules again (new entries)
    end
    function I.TransmitThink(it, ship)
        if not it.ChildrenAt then it.ChildrenAt = CurTime() + 3 end
        if it.ChildrenAt and CurTime() > it.ChildrenAt then it.ChildrenAt = CurTime() + 20; I.CollectChildren(it) end
        local r = it:BoundingRadius() + 3000
        for _, p in ipairs(player.GetAll()) do
            local hide = p:GetPos():DistToSqr(it:GetPos()) > r * r
                and not (IsValid(ship) and p:GetPos():DistToSqr(ship:GetPos()) < 14000 * 14000)
            if it.HiddenFor == nil or it.HiddenFor[p] ~= hide then
                it.HiddenFor = it.HiddenFor or {}
                it.HiddenFor[p] = hide
                it:SetPreventTransmit(p, hide)
                for _, e in ipairs(it.Hidden) do if IsValid(e) then e:SetPreventTransmit(p, hide) end end
            end
        end
    end
end
