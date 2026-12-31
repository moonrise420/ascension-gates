--[[
	DHD Code
	Copyright (C) 2011 Madman07
]]
--
--################# Include
if (StarGate == nil or StarGate.CheckModule == nil or not StarGate.CheckModule("base")) then return end

if (StarGate ~= nil and StarGate.LifeSupportAndWire ~= nil) then
    StarGate.LifeSupportAndWire(ENT)
end

ENT.Type = "anim"
ENT.Base = "dhd_base"
ENT.PrintName = "DHD (City)"
ENT.Author = "aVoN, Madman07, ZsDaniel, Rafael De Jongh, AlexALX"
ENT.Category = "StarGates and Rings"
if (SGLanguage!=nil and SGLanguage.GetMessage!=nil) then
ENT.Category = SGLanguage.GetMessage("stargate_category");
end

ENT.WireDebugName = "DHD (City)"
list.Set("CAP.Entity", ENT.PrintName, ENT)
ENT.IsDHD = true
ENT.IsGroupDHD = true
ENT.IsDHDAtl = true
ENT.IsCityDHD = true


ENT.Color = {
    chevron = "200 1 1"
}

-- The directionvectors, relativly from the EntPos to to the chevrons pos - The numbers and chars behind it will aquire a human readable adress like 1B3D5F-Chevron7 - Chevron7 will always be "�", because the gmod10 servers are on earth :D
ENT.ChevronPositionsGroup2 = {
    ["*"] = Vector(-9.13, 20.55, 37.84), -- Both changed for galaxy and universe, using crystal for it
    ["@"] = Vector(-4.07, 20.52, 37.85), -- # is included with DIAL
    [0] = Vector(14.292, 2.177, 37.8), -- Random dialing
    IRIS = Vector(9.45, -22.05, 35.56), -- Toggle iris, crystal
    [1] = Vector(8.403, -11.959, 37.8),
    [2] = Vector(8.403, -8.425, 37.8),
    [3] = Vector(8.403, -4.893, 37.8),
    [4] = Vector(8.403, -1.358, 37.8),
    [5] = Vector(8.403, 2.177, 37.8),
    [6] = Vector(8.403, 5.711, 37.8),
    [7] = Vector(8.403, 9.246, 37.8),
    [8] = Vector(8.403, 12.784, 37.8),
    [9] = Vector(8.403, 16.314, 37.8),
    A = Vector(-7.7, -4.893, 37.8),
    B = Vector(-7.7, -1.358, 37.8),
    C = Vector(-7.7, 2.177, 37.8),
    D = Vector(-7.7, 5.711, 37.8),
    E = Vector(-7.7, 9.246, 37.8),
    F = Vector(-2.488, -8.425, 37.8),
    G = Vector(-2.488, -4.893, 37.8),
    H = Vector(-2.488, -1.358, 37.8),
    I = Vector(-2.488, 2.177, 37.8),
    J = Vector(-2.488, 5.711, 37.8),
    K = Vector(-2.488, 9.246, 37.8),
    L = Vector(-2.488, 12.784, 37.8),
    M = Vector(3.467, -11.959, 37.8),
    N = Vector(3.467, -8.425, 37.8),
    O = Vector(3.467, -4.893, 37.8),
    P = Vector(3.467, -1.358, 37.8),
    Q = Vector(3.467, 5.711, 37.8),
    R = Vector(3.467, 9.246, 37.8),
    S = Vector(3.467, 12.784, 37.8),
    T = Vector(3.467, 16.314, 37.8),
    U = Vector(14.292, -8.425, 37.8),
    V = Vector(14.292, -4.893, 37.8),
    W = Vector(14.292, -1.358, 37.8),
    X = Vector(14.292, 5.711, 37.8),
    Y = Vector(14.292, 9.246, 37.8),
    Z = Vector(14.292, 12.784, 37.8),
    DIAL = Vector(3.467, 2.177, 37.8) -- The middle button + #
}

ENT.ChevronPositionsGalaxy2 = {
    ["!"] = Vector(-9.13, 20.55, 37.84), -- Both changed for galaxy and universe, using lights for it
    ["@"] = Vector(-4.07, 20.52, 37.85), -- # is included with DIAL
    ["*"] = Vector(14.292, 2.177, 37.8), -- Random dialing
    IRIS = Vector(9.45, -22.05, 35.56), -- Toggle iris, crystal
    [1] = Vector(8.403, -11.959, 37.8),
    [2] = Vector(8.403, -8.425, 37.8),
    [3] = Vector(8.403, -4.893, 37.8),
    [4] = Vector(8.403, -1.358, 37.8),
    [5] = Vector(8.403, 2.177, 37.8),
    [6] = Vector(8.403, 5.711, 37.8),
    [7] = Vector(8.403, 9.246, 37.8),
    [8] = Vector(8.403, 12.784, 37.8),
    [9] = Vector(8.403, 16.314, 37.8),
    A = Vector(-7.7, -4.893, 37.8),
    B = Vector(-7.7, -1.358, 37.8),
    C = Vector(-7.7, 2.177, 37.8),
    D = Vector(-7.7, 5.711, 37.8),
    E = Vector(-7.7, 9.246, 37.8),
    F = Vector(-2.488, -8.425, 37.8),
    G = Vector(-2.488, -4.893, 37.8),
    H = Vector(-2.488, -1.358, 37.8),
    I = Vector(-2.488, 2.177, 37.8),
    J = Vector(-2.488, 5.711, 37.8),
    K = Vector(-2.488, 9.246, 37.8),
    L = Vector(-2.488, 12.784, 37.8),
    M = Vector(3.467, -11.959, 37.8),
    N = Vector(3.467, -8.425, 37.8),
    O = Vector(3.467, -4.893, 37.8),
    P = Vector(3.467, -1.358, 37.8),
    Q = Vector(3.467, 5.711, 37.8),
    R = Vector(3.467, 9.246, 37.8),
    S = Vector(3.467, 12.784, 37.8),
    T = Vector(3.467, 16.314, 37.8),
    U = Vector(14.292, -8.425, 37.8),
    V = Vector(14.292, -4.893, 37.8),
    W = Vector(14.292, -1.358, 37.8),
    X = Vector(14.292, 5.711, 37.8),
    Y = Vector(14.292, 9.246, 37.8),
    Z = Vector(14.292, 12.784, 37.8),
    DIAL = Vector(3.467, 2.177, 37.8) -- The middle button + #
}

--################# Gets the button, a player is aiming at @aVoN
function ENT:GetCurrentButton(p, multi)
    local e = self.Entity
    if self.AGPConceptCheck then self:AGPConceptCheck() end

    if (self.Entity:GetNetworkedBool("SG_GROUP_SYSTEM")) then
        self.ChevronPositions2 = self.ChevronPositionsGroup2
    else
        self.ChevronPositions2 = self.ChevronPositionsGalaxy2
    end

    local c = self.ChevronPositions2
    local t = p:GetEyeTrace()

    -- damn you garry... GetEyeTrace in gmod13 return always same value when some menu is open
    if (CLIENT and gui.MousePos() ~= 0) then
        t = util.TraceLine(util.GetPlayerTrace(p, gui.ScreenToVector(gui.MousePos())))
    end

    -- AGP: the concept stand's buttons lie on steps, so from a normal distance the trace often ends on the edge of the step
    -- in front of the button one looks at; there the button is the one whose own height the line of sight meets nearest
    if (not multi and self:GetNWBool("AGPConceptLook", false)) then
        if (not (IsValid(t.Entity) and (t.Entity == self or t.Entity:GetParent() == self))) then return end
        local s = self:WorldToLocal(t.StartPos)
        local d = self:WorldToLocal(t.StartPos + t.Normal) - s
        if (d.z > -0.01) then return end
        local best, bestd
        for k, v in pairs(c) do
            local h = s + d * ((v.z - s.z) / d.z)
            local dist = math.sqrt((h.x - v.x) ^ 2 + (h.y - v.y) ^ 2)
            if (dist < ((k == "@" or k == "*" or k == "IRIS" or k == "DIAL") and 5.5 or 4.4) and (not bestd or dist < bestd)) then
                best, bestd = k, dist
            end
        end
        return best
    end

    if (not multi) then return self:AGPAimedKey(t, c, 5, 5) end

    local cv = self.Entity:WorldToLocal(t.HitPos)
    cv:Normalize()
    local btn -- Possible chevron;

    if (multi) then
        btn = {}
    end

    local lastd = 1337 -- Last distance

    for k, v in pairs(c) do
        local da = math.deg(math.acos(v:DotProduct(cv) / v:Length())) -- The differangle

        if (k == "DIAL" and not multi) then
            if (da < 5) then
                btn = k
                break
            end
        else
            if (multi) then
                if (da < multi) then
                    table.insert(btn, {
                        button = k,
                        angle = da
                    })
                end
            else
                if (da < 5) then
                    if (da < lastd) then
                        lastd = da
                        btn = k
                    end
                end
            end
        end
    end

    return btn
end

-- AGP: the planetside Atlantean DHD stand (SetAGPConceptLook, server part below) has buttons of its own in a stepped
-- hexagon: where each key's button lies (middle of its top face), for aiming and the letters on both sides
local AGP_CONCEPT_POS = {
    [1] = Vector(5.422, -9.073, 38.150),
    [2] = Vector(14.083, -9.073, 36.450),
    [3] = Vector(11.917, -5.323, 38.150),
    [4] = Vector(7.587, -5.323, 38.150),
    [5] = Vector(11.917, 2.177, 38.150),
    [6] = Vector(7.587, 9.677, 38.150),
    [7] = Vector(11.917, 9.677, 38.150),
    [8] = Vector(7.587, 17.177, 36.450),
    [9] = Vector(11.917, 17.177, 36.450),
    [0] = Vector(20.578, 2.177, 36.450),
    A = Vector(-7.568, -9.073, 36.450),
    B = Vector(-11.898, -1.573, 36.450),
    C = Vector(-11.898, 5.927, 36.450),
    D = Vector(-14.063, 2.177, 36.450),
    E = Vector(-7.568, 13.427, 36.450),
    F = Vector(-5.403, -12.823, 36.450),
    G = Vector(-5.403, -5.323, 38.150),
    H = Vector(-5.403, 2.177, 38.150),
    I = Vector(-7.568, -1.573, 38.150),
    J = Vector(-7.568, 5.927, 38.150),
    K = Vector(-5.403, 9.677, 38.150),
    L = Vector(-5.403, 17.177, 36.450),
    M = Vector(7.587, -12.823, 36.450),
    N = Vector(-1.073, -12.823, 36.450),
    O = Vector(1.092, -9.073, 38.150),
    P = Vector(-1.073, -5.323, 38.150),
    Q = Vector(-1.073, 9.677, 38.150),
    R = Vector(5.422, 13.427, 38.150),
    S = Vector(1.092, 13.427, 38.150),
    T = Vector(-1.073, 17.177, 36.450),
    U = Vector(11.917, -12.823, 36.450),
    V = Vector(14.083, -1.573, 38.150),
    W = Vector(18.413, -1.573, 36.450),
    X = Vector(18.413, 5.927, 36.450),
    Y = Vector(14.083, 5.927, 38.150),
    Z = Vector(14.083, 13.427, 36.450),
    DIAL = Vector(3.257, 2.177, 39.850),
    -- the keys that are crystals on the City DHD's console: here each takes a plain corner of the hexagon (two stones)
    ["@"] = Vector(19.495, 11.552, 36.450),   -- near right corner
    ["*"] = Vector(19.495, -7.198, 36.450),   -- near left corner: random dialing
    IRIS = Vector(3.257, -16.573, 36.450),   -- left corner: toggle iris
}
-- without the group system the address has ! in place of 0
local AGP_CONCEPT_POS_GALAXY = {}
for k, v in pairs(AGP_CONCEPT_POS) do AGP_CONCEPT_POS_GALAXY[k == 0 and "!" or k] = v end
ENT.AGPConceptPositions = AGP_CONCEPT_POS
-- where each letter stands on its button, off the button's middle (nothing listed: on the middle). With all of them on the
-- middle B stood right behind I and C behind J, the front one covering the back one from where a player stands; these places
-- were worked out for eyes all round the front (40 to 75 units away): every letter still on its own button, none before another
ENT.AGPConceptLetters = {
    [1] = Vector(1.5, 0.9, 0), [3] = Vector(0.8, -0.1, 0), [4] = Vector(-0.8, 0.3, 0), [6] = Vector(-0.8, -0.3, 0),
    [7] = Vector(0.8, 0.1, 0), [9] = Vector(-0.2, 0.4, 0), A = Vector(0.4, -1.3, 0), B = Vector(-2.1, 0.1, 0),
    C = Vector(-2.1, -0.1, 0), E = Vector(0.4, 1.3, 0), F = Vector(-0.9, -0.3, 0), G = Vector(-0.2, -0, 0),
    I = Vector(2, 0.4, 0), J = Vector(2, -0.4, 0), K = Vector(-0.2, 0, 0), L = Vector(-0.9, 0.3, 0),
    N = Vector(-1.7, -2.7, 0), O = Vector(1.9, 2.6, 0), P = Vector(0.5, 1.4, 0), Q = Vector(0.5, -1.4, 0),
    R = Vector(1.5, -0.9, 0), S = Vector(1.9, -2.6, 0), T = Vector(-1.7, 2.7, 0), U = Vector(-0.2, -0.4, 0),
    V = Vector(0.5, 0.5, 0), Y = Vector(0.5, -0.5, 0),
}
-- the stand's look is a networked flag: the client takes the stand's button places as soon as it sees it
function ENT:AGPConceptCheck()
    if self:GetNWBool("AGPConceptLook", false) then
        if self.ChevronPositionsGroup2 ~= AGP_CONCEPT_POS then
            self.ChevronPositionsGroup2 = AGP_CONCEPT_POS
            self.ChevronPositionsGalaxy2 = AGP_CONCEPT_POS_GALAXY
        end
    elseif self.ChevronPositionsGroup2 == AGP_CONCEPT_POS then
        self.ChevronPositionsGroup2 = nil   -- (back to the class's own tables)
        self.ChevronPositionsGalaxy2 = nil
    end
end
if CLIENT then
    function ENT:Draw()
        self:AGPConceptCheck()
        baseclass.Get("dhd_base").Draw(self)
    end
end

if SERVER then
    AddCSLuaFile()
    ENT.MainPlorkSound = "stargate/dhd_atlantis.mp3"
    ENT.AltPlorkSound = "stargate/dhd_atlantis_alt.mp3"
    ENT.PlorkSound = ENT.MainPlorkSound

    ENT.MainLockSound = "stargate/chevron_lock_atlantis_incoming.mp3"
    ENT.AltLockSound = "stargate/dhd_atlantis_lock_alt.mp3"
    ENT.LockSound = ENT.MainLockSound

    ENT.Model = "models/ZsDaniel/atlantis_console/dhd.mdl"
    ENT.ChevronModel = {}

    -- make code shorter
    for i = 1, 37 do
        table.insert(ENT.ChevronModel, "models/ZsDaniel/atlantis_console/buttons/b" .. i .. ".mdl")
    end

    table.insert(ENT.ChevronModel, "") -- empty ones...
    table.insert(ENT.ChevronModel, "")

    ENT.ChevronNumber = {
        A = 1,
        B = 2,
        C = 3,
        D = 4,
        E = 5,
        F = 6,
        G = 7,
        H = 8,
        I = 9,
        J = 10,
        K = 11,
        L = 12,
        M = 13,
        N = 14,
        O = 15,
        P = 16,
        ["DIAL"] = 37,
        Q = 17,
        R = 18,
        S = 19,
        T = 20,
        [1] = 21,
        ["1"] = 21,
        [2] = 22,
        ["2"] = 22,
        [3] = 23,
        ["3"] = 23,
        [4] = 24,
        ["4"] = 24,
        [5] = 25,
        ["5"] = 25,
        [6] = 26,
        ["6"] = 26,
        [7] = 27,
        ["7"] = 27,
        [8] = 28,
        ["8"] = 28,
        [9] = 29,
        ["9"] = 29,
        U = 30,
        V = 31,
        W = 32,
        [0] = 33,
        ["0"] = 33,
        ["!"] = 33,
        X = 34,
        Y = 35,
        Z = 36,
        ["@"] = 0,
        ["#"] = 0,
        ["*"] = 0
    }

    --################# SpawnFunction
    function ENT:SpawnFunction(p, tr)
        if (not tr.Hit) then return end
        local pos = tr.HitPos
        local e = ents.Create("dhd_city")
        e:SetPos(pos)
        e:Spawn()
        e:Activate()
        local ang = p:GetAimVector():Angle()
        ang.p = 0
        ang.r = 0
        ang.y = (ang.y + 180) % 360
        e:SetAngles(ang)

        return e
    end

    function ENT:FindATA(pos)
        local near = false

        for _, v in pairs(player.GetAll()) do
            local dist = (pos - v:GetPos()):Length()

            if(dist <= 300) then
                if(self:GetWire("ATA Mode") > 0) then
                    if(StarGate.HasATA(v,false)) then
                        near = true
                    end
                else
                    near = true
                end
            end
        end

        return near
    end

    function ENT:LightThink()
        if (not IsValid(self.Entity)) then return end
        
        local ply = self:FindATA(self.Entity:GetPos())

        if (ply and self:GetNWBool("HasEnergy",false) and not self.AGPConceptLook)then
            self:ConsumeResource("energy",10)
        end

        if (ply and not self.Light and self:GetNWBool("HasEnergy", false)) then
            self.Light = true
            self.Entity:SetSkin(1)

        elseif (not ply and self.Light or self.Light and not self:GetNWBool("HasEnergy", false)) then
            self.Light = false
            self.Entity:SetSkin(0)
        end
    end

    function ENT:EnergyThink()
        if (not IsValid(self.Entity)) then return end
        local e = self:FindGate()

        -- (every City DHD powers its gate, see StarGate.DHDPowersGate)
        if (self.AGPConceptLook or IsValid(e) and e:CheckEnergy(true, true) or self.ButtonsMode or self:GetNetworkCapacity("energy") > 10) then
            self:SetNWBool("HasEnergy", true)
        else
            self:SetNWBool("HasEnergy", false)
        end
    end

    -- AGP (a player's wish): the City DHD with Milky Way glyphs instead of Pegasus ones - the same DHD, only its glyph
    -- textures swapped (the console's button field, material 6 "buttons", and each lit button's buttons /
    -- buttons_on, materials 0 and 1). Spawn entry "DHD (City, Milky Way)" (dhd_city_mw); kept in dupes and saves.
    local MW_BUTTONS = "models/agp/dhd/agp_city_mw_buttons"

    -- The centre (point of origin) button follows the gate's point of origin (StarGate.AGPDHDShowPoO): Earth Alpha by
    -- default, else the atlas copy with that symbol in the centre (agp_city_mw_buttons_<origin>).
    local function applyMW(self)
        local on = self.AGPMilkyWayGlyphs
        local base = MW_BUTTONS
        if on and self.AGPPoOCentre then base = MW_BUTTONS .. "_" .. self.AGPPoOCentre end
        self:SetSubMaterial(6, on and base or "")
        for _, c in pairs(self.Chevron or {}) do
            if IsValid(c) then
                c:SetSubMaterial(0, on and base or "")
                c:SetSubMaterial(1, on and (base .. "_on") or "")
            end
        end
    end

    function ENT:SetAGPPoOCentre(name)
        if name and not file.Exists("materials/" .. MW_BUTTONS .. "_" .. name .. ".vmt", "GAME") then name = nil end
        if self.AGPPoOCentre == name then return end
        self.AGPPoOCentre = name
        if self.AGPMilkyWayGlyphs then applyMW(self) end
    end

    function ENT:SetAGPMilkyWayGlyphs(on)
        if on and self.AGPConceptLook then return end   -- (the concept stand keeps its own glyphs)
        self.AGPMilkyWayGlyphs = on and true or false
        self:SetNWBool("AGPMilkyWayGlyphs", self.AGPMilkyWayGlyphs)
        if self.AGPMilkyWayGlyphs then
            duplicator.StoreEntityModifier(self, "AGP_DHDMilkyWayGlyphs", { on = true })
        else
            duplicator.ClearEntityModifier(self, "AGP_DHDMilkyWayGlyphs")
        end
        applyMW(self)
    end

    function ENT:SpawnChevron(...)
        local r = baseclass.Get("dhd_base").SpawnChevron(self, ...)
        if self.AGPMilkyWayGlyphs then applyMW(self) end
        return r
    end

    duplicator.RegisterEntityModifier("AGP_DHDMilkyWayGlyphs", function(_, ent, data)
        if IsValid(ent) and ent.SetAGPMilkyWayGlyphs then ent:SetAGPMilkyWayGlyphs(data and data.on) end
    end)

    -- AGP (a player's wish): the planetside Atlantean DHD after James Robbins' concept art for the Atlantis pilot -
    -- the same City DHD (so it dials exactly like it), on a stand of its own: three curved legs with the Pegasus gate's
    -- pattern, a gold-rimmed hexagon, a blue crystal as the centre (DIAL) button and the glyphs in the art's grey
    -- and blue. The stand is built in the buttons' own frame, so the buttons sit in its tray; the whole DHD leans back
    -- AGPConceptPitch degrees so the panel faces the player, as in the art. Spawn entry "DHD (Pegasus concept)"
    -- (dhd_city_concept); kept in dupes and saves.
    local CONCEPT_BODY = "models/agp/dhd/agp_dhd_sga_concept.mdl"
    local CONCEPT_DIAL = "models/agp/dhd/agp_sga_concept_dial.mdl"
    local CONCEPT_BUTTON = "models/agp/dhd/agp_sga_concept_b"   -- b1..b36: each shows the glyph of CAP's button of that number
    ENT.AGPConceptPitch = 12
    -- (as tall as the other DHDs or a little taller: 9, was 19 - its buttons reached 58.6 above the ground, level with
    -- a standing player's eye; now 48.6, the SG-1 style DHD's 44.9 GROUND)
    ENT.AGPConceptGround = 9   -- the entity's origin stands this far above the ground (its slab sunk 1 unit)

    local function applyConcept(self)
        local on = self.AGPConceptLook
        local body = on and CONCEPT_BODY or self.Model
        if self:GetModel() ~= body then
            self:SetModel(body)
            self:PhysicsInit(SOLID_VPHYSICS)
            self:SetMoveType(MOVETYPE_VPHYSICS)
            self:SetSolid(SOLID_VPHYSICS)
            local ph = self:GetPhysicsObject()
            if IsValid(ph) then ph:EnableMotion(false) end
            if IsValid(self.AGPLight) then self.AGPLight:SetLocalPos(self:WorldToLocal(self:AGPLightPos())) end   -- (the new body's middle)
        end
        for i, c in pairs(self.Chevron or {}) do
            if IsValid(c) then
                local m = self.ChevronModel[i]
                if on then m = (i == self.ChevronNumber["DIAL"]) and CONCEPT_DIAL or (CONCEPT_BUTTON .. i .. ".mdl") end
                if c:GetModel() ~= m then c:SetModel(m) end
            end
        end
        self:AGPConceptCheck()
    end

    function ENT:SetAGPConceptLook(on)
        self.AGPConceptLook = on and true or false
        self:SetNWBool("AGPConceptLook", self.AGPConceptLook)
        if self.AGPConceptLook then
            if self.AGPMilkyWayGlyphs then self:SetAGPMilkyWayGlyphs(false) end
            duplicator.StoreEntityModifier(self, "AGP_DHDConceptLook", { on = true })
        else
            duplicator.ClearEntityModifier(self, "AGP_DHDConceptLook")
        end
        applyConcept(self)
        self:EnergyThink()   -- (at once, not at its next 3-second turn)
    end

    local spawnChevronMW = ENT.SpawnChevron
    function ENT:SpawnChevron(...)
        local r = spawnChevronMW(self, ...)
        if self.AGPConceptLook then applyConcept(self) end
        return r
    end

    duplicator.RegisterEntityModifier("AGP_DHDConceptLook", function(_, ent, data)
        if IsValid(ent) and ent.SetAGPConceptLook then ent:SetAGPConceptLook(data and data.on) end
    end)

    if (StarGate and StarGate.CAP_GmodDuplicator) then
        duplicator.RegisterEntityClass("dhd_city", StarGate.CAP_GmodDuplicator, "Data")
    end
end