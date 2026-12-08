-- Ascension Gates: suggests good gate spots on maps without a gate spawner file.
-- Scans the map in a grid (every floor of every column, water and open air), tests each spot with the real gate size
-- (no wall touches it, room in front for the kawoosh, room for a DHD), then picks spots spread over the whole map.
-- The gates are only a suggestion: the admin checks them, moves or removes some and presses "Save map" in the editor.
AGP = AGP or {}
AGP.AutoPlace = AGP.AutoPlace or {}
local AP = AGP.AutoPlace

local GATE_UP = 90           -- gate centre above the ground (as the spawn menu places it)
local GATE_HALF = Vector(32, 150, 150) -- half size of a gate standing at yaw 0 (x = depth, y = width, z = height)
local KAWOOSH = 420          -- free room in front of the gate
local DHD_FWD, DHD_SIDE = 200, 230 -- DHD out in front and to one side: the kawoosh (straight out, ~320) would destroy it
local MIN_SPACING = 1500     -- gates at least this far apart
local TYPES = {              -- mixed gate types, matching DHD, group
    { gate = "stargate_sg1", dhd = "dhd_sg1", group = "M@" },
    { gate = "stargate_atlantis", dhd = "dhd_atlantis", group = "P@" },
    { gate = "stargate_universe", dhd = "dhd_universe", group = "U@#" },
    { gate = "stargate_movie", dhd = "dhd_sg1", group = "M@" },
}
local MASK = MASK_SOLID_BRUSHONLY

-- the long scans can run a slice at a time (AP.SuggestAsync): inside a coroutine they let the game go on
local sliceEnd = 0
local function breathe()
    if coroutine.running() and SysTime() > sliceEnd then coroutine.yield() end
end

local function mapBounds()
    local ok, mins, maxs = pcall(function() return game.GetWorld():GetModelBounds() end)
    if ok and mins and maxs and (maxs - mins):Length() > 100 then return mins, maxs end
    return Vector(-16000, -16000, -16000), Vector(16000, 16000, 16000)
end

-- space maps get floating gates too (water and sky are fine everywhere, but ground is preferred on normal maps)
function AP.IsSpaceMap(map)
    map = (map or game.GetMap()):lower()
    return map:find("^sb_") or map:find("^sbd_") or map:find("space") or map:find("freespace") or map:find("galax")
        or map:find("solarsystem") or map:find("universe") or map:find("planet") or map:find("orbit")
end

-- every floor in one column (top to bottom)
local function floors(x, y, mins, maxs)
    local out, start = {}, Vector(x, y, maxs.z - 4)
    local stop = Vector(x, y, mins.z + 4)
    -- some maps' bounds reach far above the real sky (gm_construct): a trace from outside the world is solid all
    -- the way, so first step down until the start point is inside the world
    while not util.IsInWorld(start) and start.z - 256 > stop.z do start = start - Vector(0, 0, 256) end
    -- up to 8 floors; thick brushes (e.g. the 3D skybox far above gm_construct) are passed in bigger steps
    local tries, lastZ = 0, nil
    while #out < 8 and tries < 64 do
        tries = tries + 1
        local tr = util.TraceLine({ start = start, endpos = stop, mask = MASK })
        if tr.StartSolid then
            if tr.FractionLeftSolid >= 1 then break end
            start = start + (stop - start) * tr.FractionLeftSolid + Vector(0, 0, -2)
        elseif not tr.Hit then
            break
        else
            -- a "floor" just below the last one is the same thick brush, not a new floor
            local same = lastZ and lastZ - tr.HitPos.z < 32
            if not same and tr.HitNormal.z > 0.8 and not tr.HitSky and not tr.HitNoDraw then
                out[#out + 1] = { pos = tr.HitPos, ceiling = start.z }
            end
            lastZ = tr.HitPos.z
            start = tr.HitPos + Vector(0, 0, same and -32 or -4)
        end
        if start.z <= stop.z then break end
    end
    return out
end

-- gate box free of brushes and of props/entities. A ground gate sits 60 units deep in the floor (like the spawn menu
-- places it), so its box is tested from just above the floor to its top.
local function boxFree(center, yaw, floating, groundZ)
    local half = (yaw % 180 == 0) and GATE_HALF or Vector(GATE_HALF.y, GATE_HALF.x, GATE_HALF.z)
    local c = center
    if not floating then
        local bottom, top = (groundZ or (center.z - GATE_UP)) + 4, center.z + GATE_HALF.z
        half = Vector(half.x, half.y, (top - bottom) / 2)
        c = Vector(center.x, center.y, (top + bottom) / 2)
    end
    local tr = util.TraceHull({ start = c, endpos = c + Vector(0, 0, 1), mins = -half, maxs = half, mask = MASK_SOLID })
    return not tr.Hit and not tr.StartSolid
end

-- free room in front (kawoosh), returns how far it is free (0..KAWOOSH*2)
local function frontFree(center, fwd)
    local tr = util.TraceHull({ start = center + fwd * 40, endpos = center + fwd * (KAWOOSH * 2), mins = Vector(-60, -60, -60), maxs = Vector(60, 60, 60), mask = MASK_SOLID })
    if tr.StartSolid then return 0 end
    return tr.Fraction * (KAWOOSH * 2 - 40)
end

-- how open a spot is: mean free distance in 8 directions at gate height (capped)
local function openness(center)
    local sum = 0
    for i = 0, 7 do
        local a = math.rad(i * 45)
        local dir = Vector(math.cos(a), math.sin(a), 0)
        local tr = util.TraceLine({ start = center, endpos = center + dir * 3000, mask = MASK })
        sum = sum + tr.Fraction * 3000
    end
    return sum / 8
end

-- DHD spot in front of the gate to its left or right (never in the kawoosh): flat ground near the gate's ground height,
-- nothing solid between it and the gate. Returns the spot and the DHD's yaw (turned away from the gate, as it stood before
-- straight in front).
local function dhdSpot(ground, fwd)
    local side = Vector(fwd.y, -fwd.x, 0)
    -- (narrow places: a bridge, a ledge) closer to the gate's side as well, still well out of the kawoosh
    -- (tight rooms - a spawn hall: beside and a little behind the ring is just as safe, the kawoosh only goes forward)
    for _, o in ipairs({ { -1, DHD_SIDE }, { 1, DHD_SIDE }, { -1, 180 }, { 1, 180 }, { -1, DHD_SIDE, -120 }, { 1, DHD_SIDE, -120 }, { -1, 180, -120 }, { 1, 180, -120 } }) do
        local p = ground + fwd * (o[3] or DHD_FWD) + side * (o[1] * o[2])
        local tr = util.TraceLine({ start = p + Vector(0, 0, 100), endpos = p - Vector(0, 0, 160), mask = MASK_SOLID })
        -- on the gate's own floor (not on a low wall, a step or a kerb beside it), room for the DHD, a clear way to it at
        -- foot height
        if tr.Hit and not tr.StartSolid and tr.HitNormal.z > 0.85 and math.abs(tr.HitPos.z - ground.z) < 24 then
            local room = util.TraceHull({ start = tr.HitPos + Vector(0, 0, 36), endpos = tr.HitPos + Vector(0, 0, 37), mins = Vector(-36, -36, -30), maxs = Vector(36, 36, 30), mask = MASK_SOLID })
            local see = util.TraceLine({ start = ground + Vector(0, 0, 16), endpos = tr.HitPos + Vector(0, 0, 16), mask = MASK_SOLID })
            if not room.Hit and not room.StartSolid and not see.Hit then return tr.HitPos, (tr.HitPos - ground):Angle().y end
        end
    end
end

local SPAWNS = { "info_player_start", "info_player_deathmatch", "info_player_combine", "info_player_rebel", "info_player_terrorist",
    "info_player_counterterrorist", "gmod_player_start" }

-- reachable for players: open sky above (normal outdoor ground, also under water) or on the height level of a player
-- spawn (bunker maps like the SGC). A closed room below the map that nobody can enter fails both.
local function reachable(ground)
    local up = util.TraceLine({ start = ground + Vector(0, 0, 20), endpos = ground + Vector(0, 0, 32000), mask = MASK })
    if up.HitSky then return true end
    for _, cls in ipairs(SPAWNS) do
        for _, e in ipairs(ents.FindByClass(cls)) do
            if math.abs(e:GetPos().z - ground.z) < 700 then return true end
        end
    end
    return false
end

-- where teleporters (pads, buttons) send players: arrival points like the spawn points (gm_modern_island_04's spawn
-- room has only teleport pads to the island; its tower top and cinema are reached by buttons)
local ARRIVALS = { "info_teleport_destination", "point_teleport" }

local function nearSpawn(pos, r)
    r = r or 500
    for _, cls in ipairs(ARRIVALS) do
        for _, e in ipairs(ents.FindByClass(cls)) do
            if e:GetPos():Distance(pos) < r then return true end
        end
    end
    for _, cls in ipairs(SPAWNS) do
        for _, e in ipairs(ents.FindByClass(cls)) do
            if e:GetPos():Distance(pos) < r then return true end
        end
    end
    return false
end


--##################################
--#### Static props from the map file (trees without collision are invisible to traces)
--##################################
-- reads the "sprp" game lump of the BSP: position + model of every static prop. Cached per map.
local TREE = { "tree", "pine", "fir", "spruce", "birch", "oak", "palm", "bush", "shrub", "foliage", "hedge", "fern", "leaf", "leaves", "plant" }
function AP.StaticProps()
    if AP._sp and AP._spMap == game.GetMap() then return AP._sp end
    AP._spMap, AP._sp = game.GetMap(), {}
    local f = file.Open("maps/" .. game.GetMap() .. ".bsp", "rb", "GAME")
    if not f then return AP._sp end
    local ok, err = pcall(function()
        if f:Read(4) ~= "VBSP" then return end
        f:Seek(8 + 35 * 16) -- lump 35 = game lump
        local glOfs, glLen = f:ReadLong(), f:ReadLong()
        f:Seek(glOfs)
        local n = f:ReadLong()
        local spOfs, spLen, spVer
        for _ = 1, n do
            local id = f:Read(4)
            f:ReadShort() -- flags
            local ver = f:ReadShort()
            local ofs, len = f:ReadLong(), f:ReadLong()
            if id == "prps" then spOfs, spLen, spVer = ofs, len, ver end -- "sprp" stored little endian
        end
        if not spOfs then return end
        f:Seek(spOfs)
        local dict = {}
        for i = 1, f:ReadLong() do dict[i - 1] = f:Read(128):gsub("%z.*", ""):lower() end
        local leaves = f:ReadLong()
        f:Skip(leaves * 2)
        local count = f:ReadLong()
        if count <= 0 then return end
        local used = f:Tell() - spOfs
        local size = math.floor((spLen - used) / count)
        if size < 28 then return end
        for _ = 1, count do
            local start = f:Tell()
            local pos = Vector(f:ReadFloat(), f:ReadFloat(), f:ReadFloat())
            f:Skip(12) -- angles
            local model = dict[f:ReadUShort()] or ""
            local tree = false
            for _, w in ipairs(TREE) do if model:find(w, 1, true) then tree = true break end end
            AP._sp[#AP._sp + 1] = { pos = pos, tree = tree, model = model }
            f:Seek(start + size)
        end
    end)
    f:Close()
    if not ok then MsgN("[Ascension Gates] could not read static props: " .. tostring(err)) end
    return AP._sp
end

-- size of a model on the ground (a "tree cluster" prop can be hundreds of units wide): measured once per model
local modelRadius = {}
local function radiusOf(model)
    if modelRadius[model] then return modelRadius[model] end
    local r = 60
    util.PrecacheModel(model)
    local e = ents.Create("prop_dynamic")
    if IsValid(e) then
        e:SetModel(model)
        local mn, mx = e:OBBMins(), e:OBBMaxs()
        r = math.max(math.abs(mn.x), math.abs(mn.y), math.abs(mx.x), math.abs(mx.y), 30)
        e:Remove()
    end
    modelRadius[model] = r
    return r
end

-- trees (static props, also without collision) around a spot; looked up in a 512-unit grid (maps have thousands)
local TB = 512
local function treeBuckets()
    if AP._tb and AP._tbMap == game.GetMap() then return AP._tb, AP._tbMaxR end
    AP._tbMap, AP._tb, AP._tbMaxR = game.GetMap(), {}, 0
    for _, sp in ipairs(AP.StaticProps()) do
        if sp.tree then
            local r = radiusOf(sp.model)
            AP._tbMaxR = math.max(AP._tbMaxR, r)
            local k = math.floor(sp.pos.x / TB) .. ":" .. math.floor(sp.pos.y / TB)
            local b = AP._tb[k]
            if not b then b = {}; AP._tb[k] = b end
            b[#b + 1] = { pos = sp.pos, r = r }
        end
    end
    return AP._tb, AP._tbMaxR
end

-- how many trees reach into the circle around pos (tree footprint counts, not only its centre)
local function treesNear(pos, radius)
    local buckets, maxR = treeBuckets()
    local n = 0
    local reach = math.ceil((radius + maxR) / TB)
    local cx, cy = math.floor(pos.x / TB), math.floor(pos.y / TB)
    for bx = cx - reach, cx + reach do
        for by = cy - reach, cy + reach do
            for _, t in ipairs(buckets[bx .. ":" .. by] or {}) do
                local dx, dy, d = t.pos.x - pos.x, t.pos.y - pos.y, radius + t.r
                if dx * dx + dy * dy < d * d and math.abs(t.pos.z - pos.z) < 800 then n = n + 1 end
            end
        end
    end
    return n
end


-- how far a gate's ring reaches below its centre (to stand it on a jetty): measured once per type on a real gate,
-- with a trace from below that only hits that gate
local gateBottoms = {}
local function gateBottom(cls)
    if gateBottoms[cls] then return gateBottoms[cls] end
    local b = 130
    local e = ents.Create(cls)
    if IsValid(e) then
        local mins, maxs = mapBounds()
        local c = Vector((mins.x + maxs.x) / 2, (mins.y + maxs.y) / 2, maxs.z - 600)
        e:SetPos(c)
        e:Spawn()
        e:Activate()
        local tr = util.TraceLine({ start = c - Vector(0, 0, 400), endpos = c, ignoreworld = true, filter = function(x) return x == e end })
        if tr.Hit and tr.HitPos.z < c.z then b = c.z - tr.HitPos.z end
        e:Remove()
    end
    gateBottoms[cls] = math.Clamp(b, 60, 200)
    return gateBottoms[cls]
end
local function maxGateBottom()
    local m = 0
    for _, t in ipairs(TYPES) do m = math.max(m, gateBottom(t.gate)) end
    return m
end

-- a jetty / pier: water right below the floor. There a gate stands on the planks instead of sinking into them.
local function thinFloor(ground)
    for _, d in ipairs({ 12, 40, 90, 150 }) do
        if bit.band(util.PointContents(ground - Vector(0, 0, d)), CONTENTS_WATER) ~= 0 then return true end
    end
    return false
end

-- the 3D skybox: the small copy of the scenery the game draws far away, a closed room with the sky_camera in it. Nobody
-- can go there, but it has floors, water and open sky like the real map (gm_modern_island_04's gates stood in it,
-- 12000 units below the island): never a gate in it. Its room: rays from the camera in 8 directions at 4 heights, and
-- down from where they end. Cached per map.
local skyMap, skyRoomBox
function AP.SkyRoom()
    if skyMap == game.GetMap() then return skyRoomBox end
    skyMap, skyRoomBox = game.GetMap(), false
    local cam = ents.FindByClass("sky_camera")[1]
    if not IsValid(cam) then return false end
    local p = cam:GetPos()
    local function ray(a, d)
        local tr = util.TraceLine({ start = a, endpos = a + d * 32768, mask = MASK })
        if tr.StartSolid or not tr.Hit then return nil end
        return tr.HitPos
    end
    local up = ray(p, Vector(0, 0, 1))
    if not up then return false end
    local lo, hi = Vector(p.x, p.y, p.z), Vector(p.x, p.y, up.z)
    local function grow(v)
        lo = Vector(math.min(lo.x, v.x), math.min(lo.y, v.y), math.min(lo.z, v.z))
        hi = Vector(math.max(hi.x, v.x), math.max(hi.y, v.y), math.max(hi.z, v.z))
    end
    for _, h in ipairs({ 0, 0.25, 0.5, 0.75 }) do
        local a = Vector(p.x, p.y, p.z + (up.z - p.z) * h)
        for i = 0, 7 do
            local d = Vector(math.cos(math.rad(i * 45)), math.sin(math.rad(i * 45)), 0)
            local e = ray(a, d)
            if e then
                grow(e)
                local down = ray(e - d * 64, Vector(0, 0, -1))
                if down then grow(down) end
            end
        end
    end
    local down = ray(p, Vector(0, 0, -1))
    if down then grow(down) end
    skyRoomBox = { lo - Vector(64, 64, 64), hi + Vector(64, 64, 64) }
    return skyRoomBox
end
local function inSkyRoom(pos)
    local box = AP.SkyRoom()
    return box and pos:WithinAABox(box[1], box[2]) or false
end

-- Spacebuild planets: logic_case entities "planet" / "planet2" / "cube" (Case02 = radius; a cube is a box of that half size),
-- read while the map spawns its entities. A ground gate on such a map belongs ON a planet: a floor outside every planet
-- is the underside of a planet, the map's bottom or loose rock in space
--
local planetKV = {}
hook.Add("EntityKeyValue", "AGP.AutoPlace.Planets", function(ent, key, value)
    if ent:GetClass() ~= "logic_case" then return end
    local k = key:lower()
    if k ~= "case01" and k ~= "case02" then return end
    planetKV[ent] = planetKV[ent] or {}
    planetKV[ent][k] = value
end)

function AP.Planets()
    local out, seen = {}, {}
    for ent, kv in pairs(planetKV) do
        if not IsValid(ent) then
            planetKV[ent] = nil   -- (a map cleanup spawns the map's logic_case entities anew)
        else
            local kind, r = (kv.case01 or ""):lower(), tonumber(kv.case02)
            if (kind == "planet" or kind == "planet2" or kind == "cube") and r and r > 0 then
                local pos = ent:GetPos()
                local key = kind .. tostring(pos) .. r
                if not seen[key] then
                    seen[key] = true
                    out[#out + 1] = { pos = pos, radius = r, cube = kind == "cube" }
                end
            end
        end
    end
    return out
end

-- the smallest planet around pos (nil: in space)
local planetList
local function planetAt(pos)
    local best
    for _, p in ipairs(planetList or {}) do
        local d = pos - p.pos
        local inside
        if p.cube then inside = math.abs(d.x) <= p.radius and math.abs(d.y) <= p.radius and math.abs(d.z) <= p.radius
        else inside = d:LengthSqr() <= p.radius * p.radius end
        if inside and (not best or p.radius < best.radius) then best = p end
    end
    return best
end

-- no gate on rails or on a road: the floor under the middle and both sides of the ring (its texture name) and rail track
-- props under it. Beside a road is fine.
local ROAD_WORDS = { "road", "asphalt", "street", "tarmac", "highway", "rail", "track" }
local function roadTex(t)
    t = (t or ""):lower()
    if t:find("railing", 1, true) then return false end
    for _, w in ipairs(ROAD_WORDS) do if t:find(w, 1, true) then return true end end
    return false
end
local function railProps()
    if AP._rp and AP._rpMap == game.GetMap() then return AP._rp end
    AP._rpMap, AP._rp = game.GetMap(), {}
    for _, sp in ipairs(AP.StaticProps()) do
        local m = (sp.model or ""):lower()
        if (m:find("track", 1, true) or m:find("/rail", 1, true) or m:find("rails", 1, true)) and not m:find("railing", 1, true) then
            AP._rp[#AP._rp + 1] = sp.pos
        end
    end
    return AP._rp
end
local function onRoad(ground, yaw)
    local fwd = Angle(0, yaw, 0):Forward()
    local side = Vector(fwd.y, -fwd.x, 0)
    for _, o in ipairs({ 0, 130, -130 }) do
        local q = ground + side * o
        local tr = util.TraceLine({ start = q + Vector(0, 0, 20), endpos = q - Vector(0, 0, 40), mask = MASK })
        if tr.Hit and roadTex(tr.HitTexture) then return true end
    end
    for _, r in ipairs(railProps()) do
        if math.abs(r.z - ground.z) < 120 and (r.x - ground.x) ^ 2 + (r.y - ground.y) ^ 2 < 200 * 200 then return true end
    end
    return false
end

-- the floor carries the whole gate: under both sides of the ring and under its middle, front and back (no ring hanging
-- out over the edge of a small roof, a tank top or a ledge)
local function supported(ground, yaw)
    local fwd = Angle(0, yaw, 0):Forward()
    local side = Vector(fwd.y, -fwd.x, 0)
    for _, o in ipairs({ side * 130, side * -130, fwd * 28, fwd * -28, side * 65 + fwd * 20, side * -65 - fwd * 20 }) do
        local q = ground + o
        local tr = util.TraceLine({ start = q + Vector(0, 0, 30), endpos = q - Vector(0, 0, 40), mask = MASK })
        if tr.StartSolid or not tr.Hit then return false end
    end
    return true
end

-- test one candidate at all 4 directions; the best direction wins
-- AP.Why = {} counts why spots are turned down (tests and the console command agp_autoplace_why); nil = not counted
local function why(r) if AP.Why then AP.Why[r] = (AP.Why[r] or 0) + 1 end end

local function evaluate(ground, floating, walked, keepClear, onlyYaw)
    local best
    local thin = not floating and thinFloor(ground)
    local center = ground + Vector(0, 0, floating and 0 or (thin and (maxGateBottom() + 2) or GATE_UP))
    -- (the gate by the spawn may stand among the spawn points - the middle of a spawn hall - but never on one)
    if not util.IsInWorld(center) then why("outside the world") return end
    if nearSpawn(center, keepClear and 100 or 500) then why("on a spawn point") return end
    if inSkyRoom(ground) then why("3D skybox") return end
    if not floating and not walked and not reachable(ground) then why("not reachable") return end -- walked floors are known to be reachable
    for _, yaw in ipairs(onlyYaw and { onlyYaw } or { 0, 90, 180, 270 }) do
        local fwd = Angle(0, yaw, 0):Forward()
        -- (the gate by the spawn) its kawoosh must not point at where players appear
        -- (only where the kawoosh reaches: a gate further away may face the players - it greets them) - the middle of the
        -- spawn points and every spawn point near the gate
        -- the gate by the spawn stands in the spawn room even when its kawoosh crosses spawn points - a direction with the
        -- kawoosh clear of them only counts more. Never a spawn point in the ring.
        --
        local lane, over = false, false
        if keepClear then
            local side = Vector(fwd.y, -fwd.x, 0)
            local function at(q)
                local to = q - center
                to.z = 0
                local along, across = fwd:Dot(to), math.abs(side:Dot(to))
                if math.abs(along) < 90 and across < 190 then return "ring" end
                if along > 0 and along < KAWOOSH + 100 and across < 220 then return "kawoosh" end
            end
            for _, list in ipairs({ SPAWNS, ARRIVALS }) do
                for _, cls in ipairs(list) do
                    for _, e in ipairs(ents.FindByClass(cls)) do
                        if e:GetPos():DistToSqr(center) < 1000000 and math.abs(e:GetPos().z - ground.z) < 200 then
                            local w = at(e:GetPos())
                            if w == "ring" then lane = true elseif w == "kawoosh" then over = true end
                        end
                    end
                end
            end
        end
        if lane then why("a spawn point in the ring")
        elseif not boxFree(center, yaw, floating, ground.z) then why("no room for the ring")
        elseif not (floating or thin or supported(ground, yaw)) then why("no floor under the ring")
        elseif not floating and onRoad(ground, yaw) then why("on a road or rails")
        else
            local front = frontFree(center, fwd)
            if front < KAWOOSH then why("no room for the kawoosh") else
                local dhd, dhdYaw
                if not floating then dhd, dhdYaw = dhdSpot(ground, fwd) end
                if dhd and keepClear and nearSpawn(dhd, 80) then dhd, dhdYaw = nil, nil end   -- (not on a spawn point)
                local score = front / (KAWOOSH * 2) + (dhd and 1 or (floating and 0.6 or 0)) - (over and 0.5 or 0)
                if not best or score > best.score then
                    best = { pos = center, ground = ground, yaw = yaw, dhd = dhd, dhdYaw = dhdYaw, score = score, floating = floating or false, thin = thin, kawooshOver = over }
                end
            end
        end
    end
    if not best then return end
    do
        -- no gate in a forest: trees right at the gate or in front of it (static props, often without collision)
        -- forest is fine, but no tree may stick into the gate or stand in the kawoosh / DHD area
        local near = treesNear(center, 170)
        local front = treesNear(center + Angle(0, best.yaw, 0):Forward() * 260, 140)
        if near > 0 or front > 0 then why("trees") return end
        if best.dhd and treesNear(best.dhd, 80) > 0 then best.dhd, best.dhdYaw = nil, nil end
        best.trees = treesNear(center, 900)
        best.open = openness(center)
        best.water = bit.band(util.PointContents(center), CONTENTS_WATER) ~= 0
        best.score = best.score + math.min(best.open, 2000) / 1000
        -- what kind of place this is: the picks are spread over the kinds, not only over the map
        --
        if floating then
            best.kind = "air"
        else
            local up = util.TraceLine({ start = ground + Vector(0, 0, 20), endpos = ground + Vector(0, 0, 6000), mask = MASK })
            -- inside = a ceiling not far above AND walls around (under a bridge or an overhang is not inside)
            local indoor = up.Hit and not up.HitSky and (up.HitPos.z - ground.z) < 1700 and best.open < 1700
            best.ceil = up.Hit and (up.HitPos.z - ground.z) or 99999
            local lower, higher, wet = 0, 0, 0
            for i = 0, 7 do
                local a = math.rad(i * 45)
                for _, r in ipairs({ 420, 760 }) do
                    local q = ground + Vector(math.cos(a), math.sin(a), 0) * r
                    local tr = util.TraceLine({ start = q + Vector(0, 0, 70), endpos = q - Vector(0, 0, 900), mask = MASK })
                    if tr.StartSolid or (tr.Hit and tr.HitPos.z > ground.z + 60) then higher = higher + 1
                    elseif not tr.Hit or tr.HitPos.z < ground.z - 70 then lower = lower + 1 end
                    local wq = Vector(q.x, q.y, (tr.Hit and not tr.StartSolid) and (tr.HitPos.z + 12) or (ground.z - 30))
                    if bit.band(util.PointContents(wq), CONTENTS_WATER) ~= 0 then wet = wet + 1 end
                end
            end
            -- high up: most of what lies around (water surfaces count as ground) is far below or a mountain: its slopes fall
            -- more gently, so further out (1500) the ground must lie twice as far below
            --
            local drops = {}
            for i = 0, 7 do
                local a = math.rad(i * 45)
                local d = 0
                for _, r in ipairs({ 760, 1500 }) do
                    local q = ground + Vector(math.cos(a), math.sin(a), 0) * r
                    local tr = util.TraceLine({ start = q + Vector(0, 0, 40), endpos = q - Vector(0, 0, 8000), mask = bit.bor(MASK, MASK_WATER) })
                    local dr = tr.StartSolid and 0 or (tr.Hit and (ground.z - tr.HitPos.z) or 8000)
                    d = math.max(d, r == 760 and dr or dr / 2)
                end
                drops[#drops + 1] = d
            end
            table.sort(drops)
            best.drop = drops[3]   -- at least 6 of the 8 sides fall this far
            -- a cave: inside, with a rough natural floor or ceiling (displacement), not a built hall
            local fl = util.TraceLine({ start = ground + Vector(0, 0, 8), endpos = ground - Vector(0, 0, 16), mask = MASK })
            local cave = indoor and (up.HitTexture == "**displacement**" or fl.HitTexture == "**displacement**")
            -- a map with planets: ground gates stand on a planet; outside every planet only inside a station players walk to
            -- (or the gate by the spawn)
            -- and under the open sky: a floor inside a planet's radius but under something (the map's boxes below the planets,
            -- the underside of a planet) is not ON the planet
            if planetList and #planetList > 0 then
                best.planet = planetAt(ground) ~= nil and (not up.Hit or up.HitSky)
                if not best.planet and not (walked and indoor) and not keepClear then why("not on a planet") return end
            end
            if not indoor and best.drop >= 400 then best.kind = "high"   -- a roof, a tower top, a high bridge, a mountain top
                best.score = best.score + math.min(best.drop, 4000) / 1000
            elseif best.water or wet >= 3 then best.kind = "water"            -- in or beside water (a pool, a lake shore)
            elseif lower >= 9 then best.kind = "platform"                 -- raised above what lies around it (a pedestal, a low roof, a hill top)
            else best.kind = "open" end
            -- a hall, a cave, an underground room: kinds of their own ("indoor water" = a pool hall, "indoor platform"
            -- = a pedestal in a hall), so each of them gets a gate before a second open field
            if cave then best.kind = "cave"
            elseif indoor then best.kind = (best.kind == "open") and "indoor" or ("indoor " .. best.kind) end
            best.indoor = indoor
        end
    end
    return best
end


-- walk the map like a player from every spawn point (on foot or swimming): which floors can players reach?
-- Grid of CELL units; a step to the next cell is allowed when the height difference is climbable and a player-sized
-- box fits through (walls, trees, invisible map borders and player clips stop it). Falling down is fine.
local CELL = 128
local CLIMB = 100          -- higher than this per cell = too steep
local PHULL_MIN, PHULL_MAX = Vector(-16, -16, 0), Vector(16, 16, 60)

-- doors, breakables and players do not stop a walking player for long; walls, static props (trees) and clips do
local function passable(e)
    if not IsValid(e) then return true end
    local c = e:GetClass()
    if e:IsPlayer() or c:find("door", 1, true) or c:find("breakable", 1, true) or c == "func_brush" or c:find("^prop_physics") then return false end
    return true
end

AP._floors = function(...) return floors(...) end   -- for the self-test
AP._evaluate = function(...) return evaluate(...) end   -- for the self-test
AP._supported = function(...) return supported(...) end
local function walkable(mins, maxs)
    local nx, ny = math.floor((maxs.x - mins.x) / CELL), math.floor((maxs.y - mins.y) / CELL)
    local cache = {}
    local function cellFloors(ix, iy)
        local key = ix * 100000 + iy
        local f = cache[key]
        if not f then
            f = floors(mins.x + (ix + 0.5) * CELL, mins.y + (iy + 0.5) * CELL, mins, maxs)
            cache[key] = f
        end
        return f
    end
    -- the top of the water over a floor (nil: dry), once per floor
    local function waterTop(f)
        if f.surf == nil then
            f.surf = false
            if bit.band(util.PointContents(f.pos + Vector(0, 0, 20)), CONTENTS_WATER) ~= 0 then
                local tr = util.TraceLine({ start = Vector(f.pos.x, f.pos.y, f.ceiling - 4), endpos = f.pos, mask = MASK_WATER })
                if tr.Hit and not tr.StartSolid then f.surf = tr.HitPos.z end
            end
        end
        return f.surf or nil
    end
    local seen, queue, reached = {}, {}, {}
    local function add(ix, iy, fi)
        local key = (ix * 100000 + iy) * 16 + fi
        if seen[key] then return end
        seen[key] = true
        queue[#queue + 1] = { ix, iy, fi }
    end
    -- start: the floor right below every player spawn, and below every place a teleporter sends players to
    local function startAt(p)
        local ix, iy = math.floor((p.x - mins.x) / CELL), math.floor((p.y - mins.y) / CELL)
        local best, bd
        for fi, f in ipairs(cellFloors(ix, iy)) do
            local d = p.z - f.pos.z
            -- (the floor below, or one a bit above: a destination sunk into uneven ground)
            if d > -80 and (not bd or math.abs(d) < bd) then best, bd = fi, math.abs(d) end
        end
        if best then add(ix, iy, best) end
    end
    for _, cls in ipairs(SPAWNS) do
        for _, e in ipairs(ents.FindByClass(cls)) do startAt(e:GetPos()) end
    end
    for _, cls in ipairs(ARRIVALS) do
        for _, e in ipairs(ents.FindByClass(cls)) do startAt(e:GetPos()) end
    end
    AP.LastWalk = { starts = #queue, spawns = 0, blocked = 0, steep = 0 }
    local W = AP.LastWalk
    for _, cls in ipairs(SPAWNS) do AP.LastWalk.spawns = AP.LastWalk.spawns + #ents.FindByClass(cls) end
    local head, limit = 1, 200000
    while head <= #queue and head < limit do
        local q = queue[head]; head = head + 1
        if head % 64 == 0 then breathe() end
        local ix, iy, fi = q[1], q[2], q[3]
        local here = cellFloors(ix, iy)[fi]
        reached[#reached + 1] = { pos = here.pos, ceiling = here.ceiling, ix = ix, iy = iy }
        -- under water a player swims up: the way on starts at the water's top, not on the sea floor
        -- (gm_modern_island_04: the walk stayed on the sea floor, the island's shore was "too steep" from down there)
        local base = here.pos.z
        local surf = waterTop(here)
        if surf then base = math.max(base, surf - 40) end
        for _, d in ipairs({ { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }) do
            local jx, jy = ix + d[1], iy + d[2]
            if jx >= 0 and jy >= 0 and jx <= nx and jy <= ny then
                for fj, f in ipairs(cellFloors(jx, jy)) do
                    local dz = f.pos.z - base
                    if dz <= CLIMB then
                        local a = Vector(here.pos.x, here.pos.y, base + math.max(18, dz + 18))
                        local b = Vector(f.pos.x, f.pos.y, a.z)
                        local tr = util.TraceHull({ start = a, endpos = b, mins = PHULL_MIN, maxs = PHULL_MAX, mask = MASK_PLAYERSOLID, filter = passable })
                        if not tr.Hit and not tr.StartSolid then add(jx, jy, fj) else W.blocked = W.blocked + 1 end
                    else
                        W.steep = W.steep + 1
                    end
                end
            end
        end
    end
    AP.LastWalk.reached = #reached
    return reached
end

-- scan the map and pick the spots; returns the list of picks (nothing is spawned)
-- (on sb_origins_v2 "the middle" of the spawn place or "by the credits wall") how well the gate by the spawn sits, as a
-- player sees it: in sight from where players appear, its front towards them, in the middle of its open space or with
-- its back flat against a wall, at an easy distance
--
local function harmony(c, at)
    local fwd = Angle(0, c.yaw, 0):Forward()
    local side = Vector(fwd.y, -fwd.x, 0)
    local h = 0
    local vis = util.TraceLine({ start = at + Vector(0, 0, 64), endpos = c.pos, mask = MASK })
    if vis.Fraction > 0.98 then h = h + 2 end
    local to = at - c.pos
    to.z = 0
    to:Normalize()
    h = h + math.max(0, fwd:Dot(to)) * 1.2
    -- the middle: as far to one side as to the other, on 4 axes, at gate height (1 = the exact middle)
    local function dist(dir)
        local tr = util.TraceLine({ start = c.pos, endpos = c.pos + dir * 2500, mask = MASK })
        return tr.Fraction * 2500
    end
    local bal = 0
    for i = 0, 3 do
        local a = math.rad(i * 45)
        local dir = Vector(math.cos(a), math.sin(a), 0)
        local p, q = dist(dir), dist(-dir)
        bal = bal + math.min(p, q) / math.max(p, q, 1)
    end
    -- its back to a wall: a flat wall close behind the middle and both sides of the ring
    local back, b0 = true, nil
    for _, o in ipairs({ 0, 180, -180 }) do
        local s = c.pos + side * o
        local tr = util.TraceLine({ start = s, endpos = s - fwd * 400, mask = MASK })
        local d = tr.Hit and tr.Fraction * 400 or nil
        if not d or d < 40 or (b0 and math.abs(d - b0) > 40) then back = false break end
        b0 = b0 or d
    end
    -- the middle only counts in a big room or outside; a flat wall behind it counts more. The kawoosh over spawn points
    -- only where nothing else fits.
    local roomy = math.Clamp(((c.open or 3000) - 700) / 1300, 0, 1)
    h = h + math.max(bal / 4 * 2 * roomy, back and 2.6 or 0) - (c.kawooshOver and 3 or 0)
    -- (near is fine in a room; outside not right beside where players appear - that is in the way; far is not fine)
    local d = c.pos:Distance(at)
    local near = d   -- (the nearest spawn point: flatgrass has them spread over the whole spawn area)
    for _, list in ipairs({ SPAWNS, ARRIVALS }) do
        for _, cls in ipairs(list) do
            for _, e in ipairs(ents.FindByClass(cls)) do near = math.min(near, e:GetPos():Distance(c.pos)) end
        end
    end
    h = h - math.max(0, d - 1500) / 1500 - math.max(0, 450 - near) / 150 * roomy
    c.harmony = h
    return h
end

function AP.Find(opts)
    opts = opts or {}
    local mins, maxs = mapBounds()
    local size = maxs - mins
    local steps = opts.steps or (opts.manual and 56 or 28)   -- (a finer grid when an admin asks for gates: rooms are small)
    local space = AP.IsSpaceMap()
    planetList = AP.Planets()
    local cands, scanned = {}, 0
    local homeFloors
    -- the outer edge of a map is decoration (tree walls, cliffs without collision): stay away from it
    local function edgeDist(pos)
        return math.min(pos.x - mins.x, maxs.x - pos.x, pos.y - mins.y, maxs.y - pos.y)
    end
    local EDGE_NO, EDGE_SOFT = 1200, 3000
    local function consider(f, walked)
        scanned = scanned + 1
        breathe()
        if edgeDist(f.pos) < EDGE_NO then return end
        -- "Place gates" pressed by an admin (opts.manual): a room with a ceiling counts even when no way into it was
        -- found on foot (ladders, lifts, doors) - the admin looks at every gate before saving
        if opts.manual and not walked and f.ceiling and f.ceiling - f.pos.z < 1700 and f.ceiling - f.pos.z > 200 then walked = true end
        local c = evaluate(f.pos, false, walked)
        if c then
            local ed = edgeDist(c.pos)
            if ed < EDGE_SOFT then c.score = c.score - (EDGE_SOFT - ed) / EDGE_SOFT * 1.5 end
            cands[#cands + 1] = c
        end
        -- open air above a floor: a floating gate (space maps)
        if space and f.ceiling - f.pos.z > 1600 then
            local air = evaluate(f.pos + Vector(0, 0, math.min(900, (f.ceiling - f.pos.z) / 2)), true)
            if air then air.score = air.score - 0.3; cands[#cands + 1] = air end
        end
    end
    local reachedArea
    if space then
        -- space maps: everything can be reached by flying, scan the whole map
        for ix = 0, steps do
            for iy = 0, steps do
                local x = mins.x + size.x * (ix + 0.5) / (steps + 1)
                local y = mins.y + size.y * (iy + 0.5) / (steps + 1)
                for _, f in ipairs(floors(x, y, mins, maxs)) do consider(f) end
            end
        end
        -- ... and every floor players can walk to from a spawn point: halls and underground rooms without sky above
        -- them (the grid above only takes floors under the open sky or on a spawn point's level)
        local reached = walkable(mins, maxs)
        homeFloors = reached
        for _, f in ipairs(reached) do
            if f.ix % 3 == 0 and f.iy % 3 == 0 then
                local up = util.TraceLine({ start = f.pos + Vector(0, 0, 20), endpos = f.pos + Vector(0, 0, 6000), mask = MASK })
                if up.Hit and not up.HitSky then consider(f, true) end
            end
        end
    else
        -- only floors players can walk or swim to from a spawn point (no map borders, no closed rooms)
        local reached = walkable(mins, maxs)
        homeFloors = reached
        reachedArea = #reached * CELL * CELL
        for _, f in ipairs(reached) do
            if f.ix % 4 == 0 and f.iy % 4 == 0 then consider(f, true) end
        end
        local walkCands = #cands   -- (before the roofs: they must not stop the whole-map scan below)
        -- roofs and tower tops: often reached by lifts, ladders or teleport buttons the walk cannot follow. The top floor
        -- of every column (open sky above) that stands high over what lies around it is a candidate too.
        local rs, box, roofs = opts.roofSteps or 64, AP.SkyRoom(), 0
        local wmask = bit.bor(MASK, MASK_WATER)
        for ix = 0, rs do
            for iy = 0, rs do
                breathe()
                local x = mins.x + size.x * (ix + 0.5) / (rs + 1)
                local y = mins.y + size.y * (iy + 0.5) / (rs + 1)
                local start = Vector(x, y, maxs.z - 4)
                while not util.IsInWorld(start) and start.z - 256 > mins.z do start = start - Vector(0, 0, 256) end
                local tr
                for _ = 1, 3 do
                    tr = util.TraceLine({ start = start, endpos = Vector(x, y, mins.z + 4), mask = MASK })
                    -- a 3D skybox above the map (gm_construct): look on below it
                    if box and tr.Hit and tr.HitPos:WithinAABox(box[1], box[2]) and box[1].z - 8 > mins.z then
                        start = Vector(x, y, box[1].z - 8)
                    else break end
                end
                if tr.Hit and not tr.StartSolid and not tr.HitSky and not tr.HitNoDraw and tr.HitNormal.z > 0.8 and util.IsInWorld(start) then
                    local g, deep = tr.HitPos, 0
                    for i = 0, 7 do
                        local a = math.rad(i * 45)
                        for _, r in ipairs({ 760, 1500 }) do
                            local q = g + Vector(math.cos(a), math.sin(a), 0) * r
                            local t2 = util.TraceLine({ start = q + Vector(0, 0, 40), endpos = q - Vector(0, 0, 8000), mask = wmask })
                            if not t2.StartSolid and (not t2.Hit or t2.HitPos.z < g.z - (r == 760 and 400 or 800)) then deep = deep + 1 break end
                        end
                    end
                    if deep >= 6 then roofs = roofs + 1 consider({ pos = g, ceiling = start.z }) end
                end
            end
        end
        AP.LastRoofs = roofs
        -- the walk got almost nowhere (a closed spawn room, lifts, ways the walk cannot follow): the whole map is
        -- scanned as well, floors under the open sky or on a spawn point's level (reachable) only
        if #reached < 400 or walkCands < 2 then
            for ix = 0, steps do
                for iy = 0, steps do
                    local x = mins.x + size.x * (ix + 0.5) / (steps + 1)
                    local y = mins.y + size.y * (iy + 0.5) / (steps + 1)
                    for _, f in ipairs(floors(x, y, mins, maxs)) do consider(f) end
                end
            end
            reachedArea = nil
        end
    end
    -- how many gates: by usable map size. (spread over the map, "not toooo much", like a gate spawner file) at
    -- least 3 where 3 fit 1500 apart, up to 6 on big maps; gm_construct had only 2
    local area = reachedArea or (math.max(size.x, 1) * math.max(size.y, 1))
    -- (opts.have: gates the map has already - they count, see EnsureAuto)
    local count = opts.count or math.max(0, math.Clamp(math.Round(math.sqrt(area) / 4500) + 1, 3, 6) - (opts.have or 0))
    -- farthest point picking, weighted by score - and by the kind of place: a kind not picked yet counts more, one
    -- picked often counts less (so the pool, the pedestal and the hall each get a gate before a second open field)
    table.sort(cands, function(a, b) return a.score > b.score end)
    local picks, kinds = {}, {}
    local avoid = opts.avoid or {}   -- positions that already have a gate
    -- gates already there count as their kind of place (under the sky or not): a map whose gates all stand in the open
    -- gets its next ones in halls, caves and underground first
    for _, q in ipairs(avoid) do
        local up = util.TraceLine({ start = q, endpos = q + Vector(0, 0, 6000), mask = MASK })
        local k = (up.Hit and not up.HitSky and up.HitPos.z - q.z < 1700) and "indoor" or "open"
        kinds[k] = (kinds[k] or 0) + 1
    end
    -- the first gate near where players appear: the spawn point, else where its teleporters send them
    -- (gm_modern_island_04: a closed spawn room). 500-3000 away, at most 700 above or below it (gm_flatgrass: the
    -- spawn is on a building), its kawoosh not pointing at that spot; none when the map has a gate near it already. (a
    -- spawn hall has many spawn points: its middle is where they are on average)
    --
    local spawnAt = {}
    for _, cls in ipairs(SPAWNS) do
        local first = ents.FindByClass(cls)[1]
        if IsValid(first) then
            local sum, n = Vector(0, 0, 0), 0
            for _, e in ipairs(ents.FindByClass(cls)) do
                if e:GetPos():Distance(first:GetPos()) < 1500 and math.abs(e:GetPos().z - first:GetPos().z) < 100 then sum = sum + e:GetPos() n = n + 1 end
            end
            spawnAt[#spawnAt + 1] = sum / n
            break
        end
    end
    -- arrivals: first those the teleporters next to the spawn lead to, then the rest
    local fromSpawn = {}
    if spawnAt[1] then
        for _, t in ipairs(ents.FindByClass("trigger_teleport")) do
            if t:GetPos():Distance(spawnAt[1]) < 2000 then
                local kv = t:GetKeyValues() or {}
                if kv.target and kv.target ~= "" then fromSpawn[kv.target] = true end
            end
        end
    end
    local later = {}
    for _, cls in ipairs(ARRIVALS) do
        for _, e in ipairs(ents.FindByClass(cls)) do
            if fromSpawn[e:GetName()] then spawnAt[#spawnAt + 1] = e:GetPos() else later[#later + 1] = e:GetPos() end
        end
    end
    for _, q in ipairs(later) do spawnAt[#spawnAt + 1] = q end
    local hasNear = false
    for _, q in ipairs(avoid) do if spawnAt[1] and q:Distance(spawnAt[1]) < 3000 then hasNear = true end end
    local whyBefore = AP.Why
    AP.Why = AP.WhyHome   -- (tests: why spots by the spawn were turned down)
    AP.HomeInfo = { at = spawnAt[1], hasNear = hasNear, floors = 0, grid = 0 }
    local fallback
    if homeFloors and not hasNear and (count > 0 or (opts.have or 0) > 0) then
        for ai, at in ipairs(spawnAt) do
            local best, bv
            -- (a place with a gate near it already needs none; the spawn gate never stands next to another gate)
            local gated = false
            for _, q in ipairs(avoid) do if q:Distance(at) < 3000 then gated = true end end
            local function take(c)
                if not c then return end
                for _, q in ipairs(avoid) do if c.pos:Distance(q) < MIN_SPACING then return end end
                local v = harmony(c, at) + c.score * 0.3 - ((c.water or c.kind == "water") and 2 or 0) - (c.dhd and 0 or 3)   -- (dry: no wading to it; with a DHD: dial out from the start)
                if not bv or v > bv then best, bv = c, v end
            end
            -- (in a small spawn room the gate belongs at a wall) the spots with the gate's back against the nearest wall behind
            -- a floor - the grid alone never lands flush with a wall
            local function atWalls(f, walked)
                for _, yaw in ipairs({ 0, 90, 180, 270 }) do
                    local fwd = Angle(0, yaw, 0):Forward()
                    local s = f.pos + Vector(0, 0, 60)
                    local tr = util.TraceLine({ start = s, endpos = s - fwd * 360, mask = MASK })
                    local w = tr.Fraction * 360
                    if tr.Hit and not tr.StartSolid and math.abs(tr.HitNormal.z) < 0.3 and w > 60 then
                        local g = f.pos - fwd * (w - 44)
                        local fl = util.TraceLine({ start = g + Vector(0, 0, 40), endpos = g - Vector(0, 0, 60), mask = MASK })
                        if fl.Hit and not fl.StartSolid and fl.HitNormal.z > 0.85 then take(evaluate(fl.HitPos, false, walked, at, yaw)) end
                    end
                end
            end
            if gated then break end
            for _, f in ipairs(homeFloors) do
                local d = f.pos:Distance(at)
                -- (every walked floor: a spawn hall is small; its middle counts too - the ring only keeps off the spawn points)
                if d < 3000 and math.abs(f.pos.z - at.z) < 700 then
                    breathe()
                    if ai == 1 then AP.HomeInfo.floors = AP.HomeInfo.floors + 1 end
                    take(evaluate(f.pos, false, true, at))
                    if d < 1500 then atWalls(f, true) end
                end
            end
            -- not found on the walked floors (arrival points in a lobby, under a roof): every floor around it
            if not best and ai <= 4 then   -- (the first 4 places only: this is the slow way)
                for gx = -2000, 2000, 125 do
                    for gy = -2000, 2000, 125 do
                        breathe()
                        if gx * gx + gy * gy <= 4000000 then
                            for _, f in ipairs(floors(at.x + gx, at.y + gy, mins, maxs)) do
                                local d = f.pos:Distance(at)
                                if d < 2000 and math.abs(f.pos.z - at.z) < 700 then
                                    if ai == 1 then AP.HomeInfo.grid = AP.HomeInfo.grid + 1 end
                                    take(evaluate(f.pos, false, false, at))
                                    if d < 1500 then atWalls(f, false) end
                                end
                            end
                        end
                    end
                end
            end
            -- (a spawn room without room for a DHD beside the gate - a closed room players leave by teleport: the next place
            -- where the teleporters send them may have one; the gate without a DHD stays the fallback)
            if best and not best.dhd and spawnAt[ai + 1] then
                fallback = fallback or best
                best = nil
            end
            if best then
                best.home = true
                AP.HomeInfo.from = ai
                picks[1] = best
                kinds[best.kind or "open"] = 1
                break
            end
        end
    end
    if not picks[1] and fallback then   -- (no place with a DHD: the first spot found, without one)
        fallback.home = true
        picks[1] = fallback
        kinds[fallback.kind or "open"] = 1
    end
    AP.Why = whyBefore
    local function far(c)
        local md = math.huge
        for _, p in ipairs(picks) do md = math.min(md, c.pos:Distance(p.pos)) end
        for _, q in ipairs(avoid) do md = math.min(md, c.pos:Distance(q)) end
        return md
    end
    -- water is fine: gates may stand fully underwater on the ground (also on water maps)
    while #picks < count do
        breathe()
        local bestC, bestV
        for _, c in ipairs(cands) do
            local md = far(c)
            -- (beside a gate spawner file's gates: interesting places only, as for the extra ones below)
            if md >= MIN_SPACING and not ((opts.have or 0) > 0 and (c.kind or "open") == "open") then
                local n = kinds[c.kind or "open"] or 0
                -- (6000: far enough apart; beyond that the place counts, not more distance - the tower top beat a far bridge)
                local v = math.min(md, 6000) * math.max(0.1, 0.5 + c.score) * (n == 0 and 2.2 or 1 / (1 + 0.6 * n))
                if not bestV or v > bestV then bestC, bestV = c, v end
            end
        end
        if not bestC then break end
        picks[#picks + 1] = bestC
        kinds[bestC.kind or "open"] = (kinds[bestC.kind or "open"] or 0) + 1
    end
    -- the map has gates already (a gate spawner file): up to 3 more, only where they bring something new - a hall, cave or
    -- underground room when no gate stands under a roof yet, a high place, or an interesting place (water, platform) far
    -- from every gate. Never a plain open field. Where the file has enough gates nothing is added. (No floating gates here:
    -- on space maps the file's gates are the planets' gates.)
    if (opts.have or 0) > 0 and not opts.count then
        local function under(k) return k:find("^indoor") or k == "cave" end
        while #picks < 3 do
            breathe()
            local haveUnder = false
            for k, n in pairs(kinds) do if n > 0 and under(k) then haveUnder = true end end
            local bestC, bestV
            for _, c in ipairs(cands) do
                local k = c.kind or "open"
                -- (added gates on plain grass are no gain) only interesting places
                if not c.floating and k ~= "open" then
                    local md = far(c)
                    local new = (under(k) and not haveUnder) or (k == "high" and not kinds.high) or md >= 6000
                    if md >= MIN_SPACING and new then
                        local v = math.min(md, 6000) * math.max(0.1, 0.5 + c.score)
                        if not bestV or v > bestV then bestC, bestV = c, v end
                    end
                end
            end
            if not bestC then break end
            picks[#picks + 1] = bestC
            kinds[bestC.kind or "open"] = (kinds[bestC.kind or "open"] or 0) + 1
        end
    end
    return picks, { scanned = scanned, candidates = #cands, count = count, space = space and true or false, mins = mins, maxs = maxs, reachedArea = reachedArea, kinds = kinds }
end

local LETTERS = "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789"
local function randomAddress(used, group)
    local base = LETTERS:gsub("[" .. (group or ""):gsub("[%^%]%-%%]", "%%%0") .. "]", "")
    for _ = 1, 100 do
        local s, pool = "", base
        for _ = 1, 6 do
            local i = math.random(1, #pool)
            s = s .. pool:sub(i, i)
            pool = pool:sub(1, i - 1) .. pool:sub(i + 1)
        end
        if not used[s] then used[s] = true return s end
    end
end

-- remove earlier suggestions that were not saved
function AP.Clear()
    for _, e in ipairs(ents.GetAll()) do
        if e.AGPSuggested and not e.GateSpawnerSpawned then e:Remove() end
    end
end

-- spawn the picks as normal (not yet saved) gates + DHDs
-- count: how many gates (nil = by the map's size); never next to a gate the map already has
function AP.Suggest(ply, count)
    AP.Clear()
    local used, made, avoid = {}, {}, {}
    for _, g in ipairs(ents.FindByClass("stargate_*")) do
        if g.GetGateAddress then used[g:GetGateAddress()] = true end
        if g.IsStargate and not g.AGPSuggested then avoid[#avoid + 1] = g:GetPos() end
    end
    local picks, info = AP.Find({ count = count, avoid = avoid, manual = true })
    for i, p in ipairs(picks) do
        local t = TYPES[(i - 1) % #TYPES + 1]
        local gate = ents.Create(t.gate)
        if IsValid(gate) then
            gate:SetPos(p.thin and Vector(p.pos.x, p.pos.y, p.ground.z + gateBottom(t.gate) + 2) or p.pos)
            gate:SetAngles(Angle(0, p.yaw, 0))
            gate:Spawn()
            gate:Activate()
            if IsValid(gate:GetPhysicsObject()) then gate:GetPhysicsObject():EnableMotion(false) end
            if gate.SetGateGroup then gate:SetGateGroup(t.group) end
            if gate.SetLocale then gate:SetLocale(false) end
            local addr = randomAddress(used, t.group)
            if addr and gate.SetGateAddress then gate:SetGateAddress(addr) end
            if gate.SetGateName then gate:SetGateName("Gate " .. i) end
            gate.AGPSuggested = true
            made[#made + 1] = gate
            if p.dhd then
                local d = ents.Create(t.dhd)
                if IsValid(d) then
                    d:SetPos(p.dhd - Vector(0, 0, 14.8))
                    d:SetAngles(Angle(15, p.dhdYaw or p.yaw, 0))
                    d:Spawn()
                    d:Activate()
                    if IsValid(d:GetPhysicsObject()) then d:GetPhysicsObject():EnableMotion(false) end
                    d.AGPSuggested = true
                    made[#made + 1] = d
                end
            end
        end
    end
    local kl = {}
    for k, n in pairs(info.kinds or {}) do kl[#kl + 1] = n .. " " .. k end
    MsgN(("[Ascension Gates] Gate suggestions for %s: %d gate(s) from %d good spots (%d floors scanned%s; %s)."):format(
        game.GetMap(), #picks, info.candidates, info.scanned, info.space and ", space map" or "", table.concat(kl, ", ")))
    return picks, info, made
end

-- the same without stopping the game: the scan runs a few milliseconds a tick, done(picks) is called at the end
-- (a big space map took 40 s in one go). One scan at a time.
function AP.SuggestAsync(ply, count, done)
    if AP.Scanning then return false end
    AP.Scanning = true
    local co = coroutine.create(function() return AP.Suggest(ply, count) end)
    hook.Add("Think", "AGP.AutoPlace.Scan", function()
        sliceEnd = SysTime() + 0.006
        local ok, picks = coroutine.resume(co)
        if coroutine.status(co) == "dead" then
            hook.Remove("Think", "AGP.AutoPlace.Scan")
            AP.Scanning = nil
            if not ok then ErrorNoHalt("[Ascension Gates] gate placing failed: " .. tostring(picks) .. "\n") end
            if done then done(ok and picks or {}) end
        end
    end)
    return true
end

concommand.Add("agp_gatespawner_suggest", function(p)
    if IsValid(p) and not (p:IsAdmin() or game.SinglePlayer()) then return end
    AP.Suggest(p)
end)

--##################################
--#### Automatic: a map without any spawner file gets its gates on its own
--##################################
local cvAuto = CreateConVar("stargate_gatespawner_auto", "1", { FCVAR_ARCHIVE }, "Ascension Gates: place gates by itself on maps without a gate spawner file (1 = on)")

local function system() return GetConVar("stargate_group_system"):GetBool() and "group" or "galaxy" end

-- written into every automatic file; a file from an older placer (other number or none) is placed anew
local AUTO_VERSION = 11
local AUTO_MARK = "autoplace = " .. AUTO_VERSION

function AP.AutoFile()
    return "agp_gatespawner/auto/" .. system() .. "/" .. game.GetMap():lower() .. ".txt"
end

-- the picks as a normal spawner file (same format as "Save map"). mark: what the file was made for (see EnsureAuto);
-- used: addresses taken already; first: number of the first gate's name
function AP.BuildFile(picks, mark, used, first)
    local group = system() == "group"
    used = used or {}
    first = first or 1
    local f = "[gatespawner]\nversion = " .. (group and "3 Group" or "3") .. "\n" .. (mark or AUTO_MARK) .. "\n\n\n"
    for i, p in ipairs(picks) do
        local t = TYPES[(i - 1) % #TYPES + 1]
        local ang = Angle(0, p.yaw, 0)
        local pos = p.thin and Vector(p.pos.x, p.pos.y, p.ground.z + gateBottom(t.gate) + 2) or p.pos -- stands on a jetty
        f = f .. "[stargate]\nclassname=" .. t.gate .. "\nposition=" .. tostring(pos) .. "\nangles=" .. tostring(ang)
            .. "\naddress=" .. (randomAddress(used, t.group) or "") .. "\nname=Gate " .. (first + i - 1) .. "\nprivate=false\n"
        if group then
            f = f .. "group=" .. string.Replace(t.group, "#", "!") .. "\nlocale=false\n"
        else
            f = f .. "galaxy=false\n"
        end
        f = f .. "; kind " .. tostring(p.kind) .. (p.home and " (by the spawn)" or "") .. "\n"   -- (a comment: what kind of place it is)
        if p.dhd then
            f = f .. "[dhd]\nclassname=" .. t.dhd .. "\nposition=" .. tostring(p.dhd - Vector(0, 0, 14.8)) .. "\nangles=" .. tostring(Angle(15, p.dhdYaw or p.yaw, 0)) .. "\ndestroyed=false\n"
        end
    end
    return f
end

-- called by the gate spawner while it loads the map's gates. Returns the automatic file when it holds gates.
-- base = { positions = {...}, addresses = {...} }: the gates of the map's gate spawner file (a pack's file), nil when the map
-- has none. (gm_freespace_13's file has "not a lot of gates and also not underground so there our gatespawner could
-- add some gates were the file missed. but if enough gates are were a gatespawner file is than not spawning them")
-- The map's own gates and the file's gates count. A map without any gate gets the full set (3-6 by its size;
-- gm_modern_island_04). A map with gates gets the missing ones up to that number, and up to 3 in all where they bring
-- something new: underground / caves when no gate is under a roof, a high place, a place far from every gate
-- (AP.Find). An admin's own saved file is used as it is (the gate spawner does not ask then).
function AP.EnsureAuto(base)
    if not cvAuto:GetBool() then return end
    base = base or {}
    local avoid, used = {}, {}
    for _, q in ipairs(base.positions or {}) do avoid[#avoid + 1] = q end
    for _, a in ipairs(base.addresses or {}) do used[a:upper()] = true end
    for _, g in ipairs(ents.FindByClass("stargate_*")) do
        if IsValid(g) and g.IsStargate and g:CreatedByMap() then
            avoid[#avoid + 1] = g:GetPos()
            if g.GetGateAddress then used[(g:GetGateAddress() or ""):upper()] = true end
        end
    end
    -- the file says what it was made for: the placer's version and the gates that were there already
    local sig = {}
    for _, q in ipairs(avoid) do sig[#sig + 1] = math.Round(q.x) .. " " .. math.Round(q.y) .. " " .. math.Round(q.z) end
    table.sort(sig)
    local mark = AUTO_MARK .. "\nautobase = " .. #avoid .. "/" .. util.CRC(table.concat(sig, ";"))
    local path = AP.AutoFile()
    if file.Exists(path, "DATA") then
        local old = file.Read(path, "DATA") or ""
        if old:find(mark, 1, true) then return old:find("[stargate]", 1, true) and path or nil end
    end
    local picks, info = AP.Find({ avoid = avoid, have = #avoid })
    local w = AP.LastWalk or {}
    if #avoid == 0 and #picks < 2 then
        MsgN("[Ascension Gates] No automatic gates for " .. game.GetMap() .. ": only " .. #picks .. " good spot(s) found (spawn points "
            .. tostring(w.spawns) .. ", walk starts " .. tostring(w.starts) .. ", reachable floors " .. tostring(w.reached) .. ", blocked steps " .. tostring(w.blocked) .. ", too steep " .. tostring(w.steep) .. ", tested " .. info.scanned .. ", good " .. info.candidates .. ").")
        return
    end
    -- (also with no gate to add: the file remembers that, so the map is not scanned again on every start)
    file.CreateDir("agp_gatespawner/auto/" .. system())
    file.Write(path, AP.BuildFile(picks, mark, used, #avoid + 1))
    if #avoid == 0 then
        MsgN(("[Ascension Gates] %s has no gates: placed %d gates by itself (%d good spots, %s reachable floors). Saved as data/%s"):format(
            game.GetMap(), #picks, info.candidates, tostring(w.reached), path))
    else
        MsgN(("[Ascension Gates] %s has %d gates: added %d where it has none (%d good spots). Saved as data/%s"):format(
            game.GetMap(), #avoid, #picks, info.candidates, path))
    end
    return #picks > 0 and path or nil
end
