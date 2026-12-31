--[[
	Stargate Auto-Spawner for GarrysMod10
	Copyright (C) 2007  aVoN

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
if not SERVER then return end -- Just to be sure
--##################################
--#### Spawning
--##################################
StarGate.GateSpawner = {}
StarGate.GateSpawner.Props = {} -- Any props, attached to a stargate/ring
StarGate.GateSpawner.Gates = {} -- Gates
StarGate.GateSpawner.Iris = {} -- Iris
StarGate.GateSpawner.DHDs = {} -- DHDs
StarGate.GateSpawner.MDHDs = {} -- Mobile DHDs
StarGate.GateSpawner.Ents = {}
StarGate.GateSpawner.RingBase = {} -- Carter Stuff
StarGate.GateSpawner.RingPanel = {}
StarGate.GateSpawner.DestinyTimer = {}
StarGate.GateSpawner.SGULightUp = {}
StarGate.GateSpawner.FloorChev = {}
StarGate.GateSpawner.KinoDispenser = {}
StarGate.GateSpawner.DestinyConsole = {}
StarGate.GateSpawner.Ramp = {}
StarGate.GateSpawner.Brazier = {}
StarGate.GateSpawner.GravityController = {}
StarGate.GateSpawner.AtlantisLight = {}
StarGate.GateSpawner.AtlantisTransporter = {}
StarGate.GateSpawner.Spawned = false
StarGate.GateSpawner.Block = false
StarGate.GateSpawner.Doors = {}
StarGate.GateSpawner.DoorButtons = {}
StarGate.GateSpawner.Console = {}

local file_Exists = file.Exists -- LoadConfig has a local named 'file'

-- ############### Load config @aVoN
function StarGate.GateSpawner.LoadConfig()
    local map = game.GetMap()
    local groupsystem = GetConVar("stargate_group_system"):GetBool()

    -- AGP: a spawner saved in game (data/agp_gatespawner/<group|galaxy>/<map>.txt) wins over the pack's file.
    -- When the map only has a file for the other system (many maps have only one of the two), that file is used:
    -- the gate positions are the same in both, so the map gets its spawner gates instead of automatic ones.
    StarGate.GateSpawner.Source = nil
    StarGate.GateSpawner.AutoSource = nil
    local ini, other
    for _, grp in ipairs({groupsystem, not groupsystem}) do
        local own = "agp_gatespawner/" .. (grp and "group" or "galaxy") .. "/" .. map:lower() .. ".txt"
        local pack = "lua/data/" .. (grp and "gatespawner_group_maps" or "gatespawner_maps") .. "/" .. map .. ".lua"
        if (file_Exists(own, "DATA")) then
            ini = INIParser:new(own, false, false)
            StarGate.GateSpawner.Source = "data/" .. own
        elseif (file_Exists(pack, "GAME")) then
            ini = INIParser:new(pack, false, true)
            StarGate.GateSpawner.Source = pack
        end
        if (ini) then
            other = grp ~= groupsystem
            break
        end
    end

    if (ini) then
        if (other) then
            MsgN("[Ascension Gates] " .. map .. " has only a " .. (groupsystem and "galaxy" or "group") .. " system gate spawner file: using its gates (" .. StarGate.GateSpawner.Source .. ")")
        end
    else
        -- AGP: no file for this map: Ascension Gates places gates by itself (once, then the same file is reused)
        local auto = AGP and AGP.AutoPlace and AGP.AutoPlace.EnsureAuto()
        StarGate.GateSpawner.AutoSource = auto and ("data/" .. auto) or nil
        if (auto) then
            ini = INIParser:new(auto, false, false)
            StarGate.GateSpawner.Source = "data/" .. auto
        end
    end

    -- FIXME: Add config for Enabled/Disabled again
    if (ini) then
        StarGate.GateSpawner.Version = ((ini.gatespawner or {})[1] or {}).version -- To determine the spawnheight
        -- AGP: the other system's file has the same version number apart from the system word
        if (other and (StarGate.GateSpawner.Version == "3" or StarGate.GateSpawner.Version == "3 Group")) then
            StarGate.GateSpawner.Version = groupsystem and "3 Group" or "3"
        end
        StarGate.GateSpawner.Props = ini.prop_physics or {}
        StarGate.GateSpawner.Gates = ini.stargate or {}
        StarGate.GateSpawner.Iris = ini.iris or {}
        StarGate.GateSpawner.DHDs = ini.dhd or {}
        StarGate.GateSpawner.MDHDs = ini.mobile_dhd or {}
        StarGate.GateSpawner.DestinyTimer = ini.destiny_timer or {} -- Carter Stuff
        StarGate.GateSpawner.DestinyConsole = ini.destiny_console or {}
        StarGate.GateSpawner.KinoDispenser = ini.kino_dispenser or {}
        StarGate.GateSpawner.RingBase = ini.ring_base or {}
        StarGate.GateSpawner.RingPanel = ini.ring_panel or {}
        StarGate.GateSpawner.SGULightUp = ini.sgu_stuff or {}
        StarGate.GateSpawner.FloorChev = ini.floorchevron or {}
        StarGate.GateSpawner.Ramp = ini.ramp or {}
        StarGate.GateSpawner.Brazier = ini.brazier or {}
        StarGate.GateSpawner.GravityController = ini.gravitycontroller or {}
        StarGate.GateSpawner.AtlantisLight = ini.atlantis_light or {}
        StarGate.GateSpawner.AtlantisTransporter = ini.atlantis_transporter or {}
        StarGate.GateSpawner.Doors = ini.cap_doors or {}
        StarGate.GateSpawner.DoorButtons = ini.cap_doors_contr or {}
        StarGate.GateSpawner.Console = ini.cap_console or {}

        -- AGP: a pack's file with few gates gets automatic ones where it has none (an admin's own saved file is used as it is)
        if (StarGate.GateSpawner.Source:find("^lua/data/") and AGP and AGP.AutoPlace and AGP.AutoPlace.EnsureAuto) then
            local base = { positions = {}, addresses = {} }
            for _, g in pairs(StarGate.GateSpawner.Gates) do
                if (g.position) then base.positions[#base.positions + 1] = Vector(g.position) end
                if (g.address and g.address ~= "") then base.addresses[#base.addresses + 1] = g.address end
            end
            local auto = AGP.AutoPlace.EnsureAuto(base)
            local add = auto and INIParser:new(auto, false, false)
            if (add) then
                StarGate.GateSpawner.AutoSource = "data/" .. auto
                for _, g in ipairs(add.stargate or {}) do table.insert(StarGate.GateSpawner.Gates, g) end
                for _, d in ipairs(add.dhd or {}) do table.insert(StarGate.GateSpawner.DHDs, d) end
            end
        end

        return true
    end

    return false
end

-- ############### Spawning function @aVoN
function StarGate.GateSpawner.Spawn(v, protect, k, k2)
    if (StarGate.GateSpawner.Block) then return nil end
    if (v.agp_name) then v.name = v.agp_name:gsub("%%(%x%x)", function(h) return string.char(tonumber(h, 16)) end) end -- (see NameLine)

    if (v.position and v.classname) then

        if (StarGate_Group and StarGate_Group.Error == true or StarGate_Group == nil or StarGate_Group.Error == nil) then return end
        if (StarGate.CFG and StarGate.CFG:Get("cap_disabled_ent", v.classname, false)) then return end
        if (v.classname == "prop_physics" and StarGate.CFG and not StarGate.CFG:Get("gatespawner", "sv_spawn_props", true)) then return end
        local IsIris = v.classname:find("iris")
        if (IsIris and StarGate.CFG and not StarGate.CFG:Get("gatespawner", "sv_spawn_iris", true)) then return end
        if (hook.Call("StarGate.GateSpawner.Spawn", GAMEMODE, v.classname, v, protect) == false) then return end
        local e = ents.Create(v.classname)
        if (not IsValid(e)) then return nil end
        e.GateSpawnerSpawned = true
        e:SetNWBool("GateSpawnerSpawned", true)
        e.GateSpawnerProtected = protect
        e:SetNWBool("GateSpawnerProtected", protect)
        local pos = Vector(unpack(v.position:TrimExplode(" ")))
        local IsGate = v.classname:find("stargate_") and not v.classname:find("iris")
        local IsGroupGate = (v.classname:find("stargate_") and v.classname ~= "stargate_supergate")
        local IsDHD = v.classname:find("dhd_")
        local IsRing = v.classname:find("ring_base_")
        local IsRingP = v.classname:find("ring_panel_")
        local IsRingAncient = v.classname:find("ring_base_ancient")
        local IsRingOri = v.classname:find("ring_base_ori")
        local IsRingGoauld = v.classname:find("ring_base_goauld")
        local IsRingFilm = v.classname:find("ring_base_film")
        local IsGravityController = string.lower(v.classname):find("gravitycontroller")
        local IsAtlantisLight = string.lower(v.classname):find("atlantis_light")
        local IsAtlantisTransporter = string.lower(v.classname):find("atlantis_transporter")
        local IsDoors = string.lower(v.classname):find("cap_doors_frame")
        local IsDoorsButton = string.lower(v.classname):find("cap_doors_contr")
        local IsConsole = string.lower(v.classname):find("cap_console")
        local IsSGULightUp = v.classname:find("bearing") or v.classname:find("floorchevron")
        e.CDSIgnore = true -- Fixes Combat Damage System destroying Ramps - http://mantis.39051.vs.webtropia.com/view.php?id=45
        e:SetPos(pos)

        -- Set model (if not a gate and valid key exists)
        if (not IsGate and v.model) then
            e:SetModel(v.model)
        end

        -- Enable gravity controllers
        if (IsGravityController) then
            local convtable = {
                ["iActivateKey"] = {0, 0},
                ["fAirbrakeX"] = {0, 15},
                ["fAirbrakeY"] = {0, 15},
                ["fAirbrakeZ"] = {0, 15},
                ["fBrakePercent"] = {0, 10},
                ["sModel"] = {1, v.model},
                ["sSound"] = {1, v.sound},
                ["bAngularBrake"] = {2, 0},
                ["bGlobalBrake"] = {2, 1},
                ["bDrawSprite"] = {0, 1},
                ["bAlwaysBrake"] = {0, 0},
                ["bBrakeOnly"] = {0, 0},
                ["iKeyUp"] = {0, 7},
                ["iKeyDown"] = {0, 4},
                ["iKeyHover"] = {0, 1},
                ["fHoverSpeed"] = {0, 1},
                ["bSHHoverDesc"] = {2, 1},
                ["bSHLocalDesc"] = {2, 1},
                ["fAngBrakePerc"] = {0, 20},
                ["fWeight"] = {0, 0},
                ["bRelativeToGrnd"] = {2, 0},
                ["fHeightAboveGrnd"] = {0, 30},
                ["bSGAPowerNode"] = {2, 1},
                ["bLiveGravity"] = {0, 0}
            }

            e.ConTable = table.Copy(convtable)
        end

        -- Need to set some stuff for rings, just like with stargates
        if (IsRingAncient) then
            e:SetModel("models/Madman07/ancient_rings/cover.mdl")
            e.RingModel = "models/Madman07/ancient_rings/ring.mdl"
            e.BaseModel = "models/Madman07/ancient_rings/cover.mdl"
            e.OriFix = 0
        end

        if (IsRingOri) then
            e:SetModel("models/Boba_Fett/rings/ori_base.mdl")
            e.RingModel = "models/Boba_Fett/rings/ori_ring.mdl"
            e.BaseModel = "models/Boba_Fett/rings/ori_base.mdl"
            e.OriFix = 1
        end

        if (IsRingGoauld) then
            e:SetModel("models/Madman07/ancient_rings/ring.mdl")
            e.RingModel = "models/Madman07/ancient_rings/ring.mdl"
            e.BaseModel = "models/Madman07/ancient_rings/ring.mdl"
            e.OriFix = 0
        end

        if (IsRingFilm) then e:SetModel(e.BaseModel) end

        if (IsDoors) then
            if (v.doormodel) then
                e.DoorModel = v.doormodel
            end

            if (v.diffmat ~= nil and v.diffmat ~= "" and util.tobool(v.diffmat)) then
                e:SetMaterial("madman07/doors/atlwall_red")
            end
        end

        if (k2) then
            e.GateSpawnerID = k2
        else
            e.GateSpawnerID = k + 1
        end

        -- Spawn the gate a bit later. And we need to spawn it before anyone sets the angles, or it will look weird
        timer.Simple(0.1 * k, function()
            if (not IsValid(e)) then return end -- WHY DID THIS HAPPEN? SHOULD NEVER!
            e:Spawn()

            -- Set angles only AFTER we spawned the prop to avoid chevrons being added incorrectly
            if (v.angles) then
                local p, y, r = unpack(v.angles:TrimExplode(" "))
                e:SetAngles(Angle(tonumber(p), tonumber(y), tonumber(r)))
            end

            if (v.ecolor) then
                local col = Color(unpack(v.ecolor:TrimExplode(" ")))
                e:SetColor(col)

                if (col.a ~= 255) then
                    e:SetRenderMode(RENDERMODE_TRANSALPHA)
                end
            end

            if (v.ematerial and v.ematerial ~= "") then
                e:SetMaterial(v.ematerial)
            end

            if (v.renderfx and v.renderfx ~= "") then
                e:SetRenderFX(tonumber(v.renderfx))
            end

            -- freeze stuff now
            local phys = e:GetPhysicsObject()

            if (IsValid(phys)) then
                phys:EnableMotion(false)
            end

            -- Set the address of a gate
            if (IsGate) then
                if (v.agp_orlin == "earth" and e.AGPSetEarth) then
                    e:AGPSetEarth() -- (first: the Orlin gate takes no address)
                end

                if (v.address and v.address ~= "") then
                    e:SetGateAddress(v.address:upper())
                end

                if (IsGroupGate and GetConVar("stargate_group_system"):GetBool()) then
                    if (v.group and v.group ~= "") then
                        e:SetGateGroup(string.Replace(v.group:upper(), "!", "#"))
                    end

                    if (v.locale ~= nil and v.locale ~= "") then
                        e:SetLocale(util.tobool(v.locale))
                    end
                elseif (IsGroupGate) then
                    if (v.galaxy ~= nil and v.galaxy ~= "") then
                        e:SetGalaxy(util.tobool(v.galaxy))
                    end
                end

                if (v.name and v.name ~= "") then
                    e:SetGateName(v.name)
                end

                if (v.private ~= nil and v.private ~= "") then
                    e:SetPrivate(util.tobool(v.private))
                end

                if (v.blocked ~= nil and v.blocked ~= "") then
                    e:SetBlocked(util.tobool(v.blocked))
                end

                e:CheckRamp()

                if (v.chevdestroyed ~= nil and v.chevdestroyed ~= "" and v.chevdestroyed) then
                    e.ChevDestroyed = util.tobool(v.chevdestroyed)
                end

                -- damn, i should make it manualy...
                for c = 1, 9 do
                    if (v["chevdestroyed" .. c] ~= nil and v["chevdestroyed" .. c] ~= "" and v["chevdestroyed" .. c]) then
                        e.chev_destroyed[c] = util.tobool(v["chevdestroyed" .. c])
                        e.Chevron[c]:Remove()
                    end
                end

                if (v.sgctype ~= nil and v.sgctype ~= "" and util.tobool(v.sgctype) == true) then
                    e.RingInbound = true
                    e:SetNWBool("ActSGCT", true)
                end

                if (v.chevlight ~= nil and v.chevlight ~= "" and util.tobool(v.chevlight) == true) then
                    e.ChevLight = true
                    e:SetNWBool("ActMChevL", true)
                end

                if (v.classic ~= nil and v.classic ~= "" and util.tobool(v.classic) == true) then
                    e.Classic = true
                    e:SetNWBool("ActMCl", true)
                end

                if (v.atltype ~= nil and v.atltype ~= "" and util.tobool(v.atltype) == true) then
                    e.AtlType = true
                    e:SetNWBool("AtlType", true)
                end

                -- AGP (a player's report): these three came back on their defaults
                if (util.tobool(v.agp_slowdial)) then
                    e.FasterDial = true
                    e:TriggerInput("Alternative Slow Dial", 1)
                end

                if (util.tobool(v.agp_filmglyphs)) then
                    e.FilmGlyphs = true
                    e:TriggerInput("Film Symbols", 1)
                end

                if (tonumber(v.agp_poo)) then -- (after the film symbols: the film ring has only Earth and Abydos)
                    e:TriggerInput("Set Point of Origin", tonumber(v.agp_poo))
                end

                if (tonumber(v.agp_ringsym) and e.AGPSetRingSymbols) then
                    e:AGPSetRingSymbols(tonumber(v.agp_ringsym))
                end

                if (tonumber(v.agp_vortex) and e.AGPSetRearVortex) then
                    e:AGPSetRearVortex(tonumber(v.agp_vortex))
                end

                if (util.tobool(v.agp_drawn) and e.AGPSetConcept) then -- the Universe, Movie or Tollan gate as first drawn
                    e:AGPSetConcept()
                    if (util.tobool(v.agp_noface) and e.AGPSetFace) then e:AGPSetFace(false) end
                    if (util.tobool(v.agp_dark)) then e:TriggerInput("Chevron Light", 0) end -- (the Movie one lights up from the start)
                end

                if (v.agp_orlin == "full" and e.AGPSetFull) then
                    e:AGPSetFull()
                elseif (v.agp_orlin == "concept" and e.AGPSetConcept) then
                    e:AGPSetConcept()
                end

                if (v.chev9spec ~= nil and v.chev9spec ~= "" and util.tobool(v.chev9spec) == true) then
                    e.Chev9Special = true
                    e:SetNWBool("Chev9Special", true)
                end

                if (v.ehtype ~= nil and v.ehtype ~= "") then
                    e:TriggerInput("Event Horizon Type", v.ehtype)
                end

                if (v.ehcolor ~= nil and v.ehcolor ~= "") then
                    local col = Vector(unpack(v.ehcolor:TrimExplode(" ")))
                    e:TriggerInput("Event Horizon Color", col)
                end
            elseif (IsIris) then
                for _, v in pairs(ents.FindInSphere(e:GetPos(), 10)) do
                    if (v.IsStargate) then
                        local const = constraint.Weld(e, v, 0, 0, 0, false)
                        e.GateLink = v
                    elseif (v.IsIris and not v.GateSpawnerSpawned) then
                        v:Remove()
                    end
                end

                e.NextAction = CurTime()
                e:SetTrigger(false)
                e:SetNoDraw(true)
                e.LastMoveable = false
                e:SetCollisionGroup(COLLISION_GROUP_WORLD)
                e:SetSolid(SOLID_NONE)
                e:IrisProtection()
            elseif (IsDHD) then
                -- AGP: the City DHD's own looks (see the save below)
                if (v.agp_concept ~= nil and util.tobool(v.agp_concept) and e.SetAGPConceptLook) then
                    e:SetAGPConceptLook(true)
                elseif (v.agp_mwglyphs ~= nil and util.tobool(v.agp_mwglyphs) and e.SetAGPMilkyWayGlyphs) then
                    e:SetAGPMilkyWayGlyphs(true)
                end

                if (v.destroyed ~= nil and v.destroyed ~= "" and util.tobool(v.destroyed) == true and e:GetClass() ~= "dhd_concept" and e:GetClass() ~= "dhd_city") then
                    e.Healthh = 0
                    e:DestroyEffect(true)
                end

                if (v.slowmode ~= nil and v.slowmode ~= "" and util.tobool(v.slowmode) == true and (e:GetClass() == "dhd_city" or e:GetClass() == "dhd_atlantis")) then
                    e.DisRingRotate = true
                    e:SetNWBool("DisRingRotate", true)
                end

                if (v.disablering ~= nil and v.disablering ~= "" and util.tobool(v.disablering) == true and e:GetClass() ~= "dhd_city" and e:GetClass() ~= "dhd_atlantis" and e:GetClass() ~= "dhd_universe") then
                    e.DisRingRotate = true
                    e:SetNWBool("DisRingRotate", true)
                end
            elseif (IsRingAncient or IsRingOri or IsRingGoauld or IsRingFilm) then
                e:CheckRamp()

                -- And rings Rings
                if (v.address and v.address ~= "") then
                    e.Address = v.address
                    e:SetNWString("address", v.address)
                end
            elseif (IsSGULightUp) then
                -- Weld sgu stuff to nearest gates
                for _, v in pairs(ents.FindInSphere(pos, 200)) do
                    if (IsValid(v) and v.IsStargate and v.IsUniverseGate) then
                        local const = constraint.Weld(e, v, 0, 0, 0)
                    end
                end
            elseif (IsGravityController) then
                local phys = e:GetPhysicsObject() -- hey, unfreeze me!

                if IsValid(phys) then
                    phys:SetMass(200)
                    phys:EnableMotion(true)
                end

                -- weld to the gates
                for _, sg in pairs(ents.FindInSphere(pos, 200)) do
                    if (IsValid(sg) and sg.IsStargate) then
                        local const = constraint.Weld(e, sg, 0, 0, 0, false)
                        local nocollide = constraint.NoCollide(e, sg, 0, 0)
                        -- fix by AlexALX
                        e:SetParent(sg)
                        sg.GateSpawnerGrav = sg.GateSpawnerGrav or {}
                        table.insert(sg.GateSpawnerGrav, e)

                        if (table.Count(sg.GateSpawnerGrav) == 3) then
                            local phys = sg:GetPhysicsObject()

                            if IsValid(phys) then
                                phys:EnableMotion(true)
                            end

                            for _, grav in pairs(sg.GateSpawnerGrav) do
                                if (IsValid(grav)) then
                                    grav:ActivateIt(true)
                                end
                            end

                            sg.GateSpawnerGrav = nil
                        end
                    end
                end
            elseif (IsAtlantisTransporter) then
                e:CreateDoors(nil, true, protect)

                if (v.name ~= nil and v.name ~= "") then
                    e:SetAtlName(v.name, true)
                end

                if (v.group ~= nil and v.group ~= "") then
                    e:SetAtlGrp(v.group, true)
                end

                if (v.private ~= nil and v.private ~= "" and util.tobool(v.private) == true) then
                    e:SetAtlPrivate(v.private)
                end

                if (v.locale ~= nil and v.locale ~= "" and util.tobool(v.locale) == true) then
                    e:SetAtlLocal(v.locale)
                end

                if (v.onlyclosed ~= nil and v.onlyclosed ~= "" and util.tobool(v.onlyclosed) == true) then
                    e.OnlyClosed = true
                end

                if (v.autoopen ~= nil and v.autoopen ~= "" and util.tobool(v.autoopen) == false) then
                    e.NoAutoOpen = true
                end

                if (v.autoclose ~= nil and v.autoclose ~= "" and util.tobool(v.autoclose) == false) then
                    e.NoAutoClose = true
                end
            elseif (IsAtlantisLight) then
                if (v.brightness ~= nil and v.brightness ~= "") then
                    e:SetBrightness(tonumber(v.brightness))
                end

                if (v.size ~= nil and v.size ~= "") then
                    e:SetLightSize(tonumber(v.size))
                end

                if (v.size ~= nil and v.size ~= "") then
                    e:SetLightSize(tonumber(v.size))
                end

                if (v.color) then
                    local r, g, b = unpack(v.color:TrimExplode(" "))
                    e:SetLightColour(tonumber(r), tonumber(g), tonumber(b))
                end
            end

            if (IsDoors and IsValid(e.Door)) then
                e:SoundType(e:SoundTypeOf(v.doormodel or v.model))

                if (v.angles) then
                    local p, y, r = unpack(v.angles:TrimExplode(" "))
                    e.Door:SetAngles(Angle(tonumber(p), tonumber(y), tonumber(r)))
                end

                e.Door.GateSpawnerSpawned = true
                e.Door:SetNWBool("GateSpawnerSpawned", true)
                e.Door.GateSpawnerProtected = protect
                e.Door:SetNWBool("GateSpawnerProtected", protect)
            end

            if (v.__id and e:GetClass() == "prop_physics") then
                duplicator.StoreEntityModifier(e, "GateSpawnerProp", {
                    GateSpawner = true,
                    ID = e.GateSpawnerID
                })

                for _, vv in pairs(ents.FindByClass("stargate_*")) do
                    if (vv.__id == v.__id) then
                        constraint.Weld(e, vv, 0, 0, 0, true)
                        break
                    end
                end

                for _, vv in pairs(ents.FindByClass("ring_base_*")) do
                    if (vv.__id == v.__id) then
                        constraint.Weld(e, vv, 0, 0, 0, true)
                        break
                    end
                end

                for _, vv in pairs(ents.FindByClass("ring_panel_*")) do
                    if (vv.__id == v.__id) then
                        constraint.Weld(e, vv, 0, 0, 0, true)
                        break
                    end
                end
            elseif (v.__id and (IsGate or IsRing or IsRingP)) then
                e.__id = v.__id
            end

            hook.Call("StarGate.GateSpawner.SpawnPost", GAMEMODE, e, v)
            e:Activate()
        end)

        return e
    end

    return nil
end

-- ############### Reset gatespawner by AlexALX
function StarGate.GateSpawner.Reset()
    StarGate.GateSpawner.Props = {}
    StarGate.GateSpawner.Gates = {} -- Gates
    StarGate.GateSpawner.Iris = {} -- Iris
    StarGate.GateSpawner.DHDs = {} -- DHDs
    StarGate.GateSpawner.MDHDs = {} -- Mobile DHDs
    StarGate.GateSpawner.Ents = {}
    StarGate.GateSpawner.RingBase = {} -- Carter Stuff
    StarGate.GateSpawner.RingPanel = {}
    StarGate.GateSpawner.DestinyTimer = {}
    StarGate.GateSpawner.SGULightUp = {}
    StarGate.GateSpawner.FloorChev = {}
    StarGate.GateSpawner.KinoDispenser = {}
    StarGate.GateSpawner.DestinyConsole = {}
    StarGate.GateSpawner.Ramp = {}
    StarGate.GateSpawner.Brazier = {}
    StarGate.GateSpawner.GravityController = {}
    StarGate.GateSpawner.AtlantisLight = {}
    StarGate.GateSpawner.AtlantisTransporter = {}
    StarGate.GateSpawner.Spawned = false
    StarGate.GateSpawner.Doors = {}
    StarGate.GateSpawner.DoorButtons = {}
    StarGate.GateSpawner.Console = {}
end

-- ############### Initial spawn handling @aVoN
function StarGate.GateSpawner.InitialSpawn(reload)
    if (not StarGate.GateSpawner.Block) then
        -- First, remove all previous gate_spawner gates.
        local remove = {ents.FindByClass("stargate_*"), ents.FindByClass("goauld_iris"), ents.FindByClass("dhd_*"), ents.FindByClass("mobile_dhd"), ents.FindByClass("ring_*"), ents.FindByClass("bearing"), ents.FindByClass("brazier"), ents.FindByClass("floorchevron"), ents.FindByClass("destiny_timer"), ents.FindByClass("destiny_console"), ents.FindByClass("kino_dispenser"), ents.FindByClass("ramp"), ents.FindByClass("ramp_2"), ents.FindByClass("future_ramp"), ents.FindByClass("sgc_ramp"), ents.FindByClass("icarus_ramp"), ents.FindByClass("sgu_ramp"), ents.FindByClass("goauld_ramp"), ents.FindByClass("agp_lit_ramp"), ents.FindByClass("gravitycontroller"), ents.FindByClass("atlantis_light"), ents.FindByClass("atlantis_transporter"), ents.FindByClass("prop_physics"), ents.FindByClass("cap_doors*"), ents.FindByClass("cap_console")}

        for _, v in pairs(remove) do
            for _, e in pairs(v) do
                if (e.GateSpawnerSpawned) then
                    e:Remove()
                end
            end
        end
    end

    if (not StarGate.GateSpawner.Spawned or reload) then
        if (reload) then
            StarGate.GateSpawner.Reset()
        end

        if (GetConVar("stargate_gatespawner_enabled"):GetBool() and StarGate.GateSpawner.LoadConfig()) then
            StarGate.GateSpawner.Spawned = true
            -- sorry old or wrong gatespawner
            local groupsystem = GetConVar("stargate_group_system"):GetBool()

            if (StarGate.GateSpawner.Version == "3" and groupsystem) then
                ErrorNoHalt("StarGate GateSpawner Error:\nYour gatespawner file is for Galaxy System, it is not compatible with Group System.\nPlease create new gatespawner or switch to Galaxy System.\n")

                return
            elseif (StarGate.GateSpawner.Version == "3 Group" and not groupsystem) then
                ErrorNoHalt("StarGate GateSpawner Error:\nYour gatespawner file is for Group System, it is not compatible with Galaxy System.\nPlease create new gatespawner or switch to Group System.\n")

                return
            elseif (StarGate.GateSpawner.Version == "2" or StarGate.GateSpawner.Version == "1") then
                ErrorNoHalt("StarGate GateSpawner Error:\nYour gatespawner file is for old aVoN stargate addon, it is not compatible with CAP.\nPlease create new gatespawner.\n")

                return
            elseif (StarGate.GateSpawner.Version ~= "3" and StarGate.GateSpawner.Version ~= "3 Group") then
                ErrorNoHalt("StarGate GateSpawner Error:\nYour gatespawner file is invalid.\nPlease create new gatespawner.\n")

                return
            end

            local protect = GetConVar("stargate_gatespawner_protect"):GetBool()
            local i = 0 -- For delayed spawning
            local tbl = {StarGate.GateSpawner.Ramp, StarGate.GateSpawner.Gates, StarGate.GateSpawner.Iris, StarGate.GateSpawner.DHDs, StarGate.GateSpawner.MDHDs, StarGate.GateSpawner.DestinyTimer, StarGate.GateSpawner.DestinyConsole, StarGate.GateSpawner.KinoDispenser, StarGate.GateSpawner.RingBase, StarGate.GateSpawner.RingPanel, StarGate.GateSpawner.Brazier, StarGate.GateSpawner.SGULightUp, StarGate.GateSpawner.GravityController, StarGate.GateSpawner.AtlantisLight, StarGate.GateSpawner.AtlantisTransporter, StarGate.GateSpawner.Props, StarGate.GateSpawner.Doors, StarGate.GateSpawner.DoorButtons, StarGate.GateSpawner.Console}

            for k, t in pairs(tbl) do
                for _, v in pairs(t) do
                    table.insert(StarGate.GateSpawner.Ents, {
                        Entity = StarGate.GateSpawner.Spawn(v, protect, i),
                        SpawnData = v
                    })

                    i = i + 1
                end
            end
        end
    end
end

-- ############### Auto Respawner @aVoN
function StarGate.GateSpawner.AutoRespawn()
    -- FIXME: Add config for enabled/disabled again
    -- Ok, fixed after 10 years :D @ AlexALX
    if (DEBUG or StarGate.CFG and not StarGate.CFG:Get("gatespawner", "auto_respawn", true)) then return end

    if (StarGate.GateSpawner.Spawned) then
        local i = 0 -- For delayed spawning

        for k, v in pairs(StarGate.GateSpawner.Ents) do
            local protect = GetConVar("stargate_gatespawner_protect"):GetBool()

            if (not v.Entity or not v.Entity:IsValid()) then
                StarGate.GateSpawner.Ents[k] = {
                    Entity = StarGate.GateSpawner.Spawn(v.SpawnData, protect, i, k),
                    SpawnData = v.SpawnData
                }

                i = i + 1
            end
        end
    end
end

-- ############### Init @aVoN
-- Spawn them, 2 seconds after the map start
timer.Simple(2, function()
    StarGate.GateSpawner.InitialSpawn()
end)

-- Check for existance every 3 seconds
timer.Create("StarGate.GateSpawner.AutoRespawn", 3, 0, function()
    StarGate.GateSpawner.AutoRespawn()
end)

--##################################
--#### Creating of spawnfils
--##################################
-- This script works the following way: Spawn your gates and DHDs, set the addrese and run this script by console with the following command: stargate_creategatespawner_file
-- Now, a new file called <the name of the map>.txt has been created in garrysmod/data/
-- Copy this file to garrysmod/addons/stargate/data/gatespawner_group_maps and remove the .txt extension so it only looks up like <the name of the map>.ini
-- Now your gates will autospawn on that specific map
-- YOU NEED TO BE ADMIN TO PERFORM THIS COMMAND!
-- ############### Gatespawner creation command @aVoN
-- AGP: admin setting gatespawner "sv_save_props" (config): save props welded to gates and rings, or not (it was read by no code)
local function SaveProps() return not (StarGate.CFG and StarGate.CFG.Get) or StarGate.CFG:Get("gatespawner", "sv_save_props", true) end

-- AGP: the file's reader takes # and ; for the start of a comment and strips quotes and spaces at the ends, so "Base #2" came back as
-- "Base". Such a name is also written in a form it cannot misread; every other name looks as before.
local function NameLine(name)
    name = tostring(name or "")
    local line = "name=" .. name:gsub("[\r\n]", " ")
    if (name:find("[;#\"'%%]") or name ~= name:Trim()) then line = line .. "\nagp_name=" .. name:gsub("[^%w_%-%.]", function(c) return string.format("%%%02X", c:byte()) end) end
    return line
end

--
--
local function Carried(e)
    if (IsValid(e.AGPShip)) then return true end
    local p, n = e:GetParent(), 0
    while (IsValid(p) and n < 8) do
        if (p.IsSGVehicle or IsValid(p.AGPShip) or p:GetClass() == "stargate_asuran") then return true end
        p, n = p:GetParent(), n + 1
    end
    return false
end

local function OnMap(class)
    local l = {}
    for _, e in ipairs(ents.FindByClass(class)) do if (not Carried(e)) then l[#l + 1] = e end end
    return l
end

function StarGate.GateSpawner.CreateFile(p)
    if (not IsValid(p) or p:IsAdmin()) then
        local f = "[gatespawner]\nversion = 3\n\n\n"
        local gatefolder = "gatespawner_maps"
        local groupsystem = false

        if (GetConVar("stargate_group_system"):GetBool()) then
            f = "[gatespawner]\nversion = 3 Group\n\n\n"
            gatefolder = "gatespawner_group_maps"
            groupsystem = true
        end

        -- Gates and Attachments
        local already_added = {}
        local props = ""

        local GlobalProps = function(v, f, mat_ignore, col_ignore)
            local col = v:GetColor()

            if (not col_ignore and (col.r ~= 255 or col.g ~= 255 or col.b ~= 255 or col.a ~= 255)) then
                f = f .. "ecolor=" .. col.r .. " " .. col.g .. " " .. col.b .. " " .. col.a .. "\n"
            end

            if (not mat_ignore and v:GetMaterial() ~= "") then
                f = f .. "ematerial=" .. v:GetMaterial() .. "\n"
            end

            if (v:GetRenderFX() ~= 0) then
                f = f .. "renderfx=" .. tostring(v:GetRenderFX()) .. "\n"
            end

            return f
        end

        -- Gates
        for _, v in pairs(OnMap("stargate_*")) do
            if (v.IsStargate) then
                local blocked = ""

                if (v:GetBlocked()) then
                    blocked = "blocked=true\n"
                end

                if (v.IsGroupStargate and groupsystem) then
                    f = f .. "[stargate]\nclassname=" .. v:GetClass() .. "\nposition=" .. tostring(v:GetPos()) .. "\nangles=" .. tostring(v:GetAngles()) .. "\naddress=" .. v:GetGateAddress() .. "\ngroup=" .. string.Replace(v:GetGateGroup(), "#", "!") .. "\n" .. NameLine(v:GetGateName()) .. "\nprivate=" .. tostring(v:GetPrivate()) .. "\nlocale=" .. tostring(v:GetLocale()) .. "\n" .. blocked

                    if (v.ChevDestroyed) then
                        f = f .. "chevdestroyed=" .. tostring(v.ChevDestroyed) .. "\n"
                    end

                    for i = 1, 9 do
                        if (v.chev_destroyed and v.chev_destroyed[i]) then
                            f = f .. "chevdestroyed" .. i .. "=" .. tostring(v.chev_destroyed[i]) .. "\n"
                        end
                    end
                elseif (v.IsGroupStargate) then
                    f = f .. "[stargate]\nclassname=" .. v:GetClass() .. "\nposition=" .. tostring(v:GetPos()) .. "\nangles=" .. tostring(v:GetAngles()) .. "\naddress=" .. v:GetGateAddress() .. "\n" .. NameLine(v:GetGateName()) .. "\nprivate=" .. tostring(v:GetPrivate()) .. "\ngalaxy=" .. tostring(v:GetGalaxy()) .. "\n" .. blocked

                    if (v.ChevDestroyed) then
                        f = f .. "chevdestroyed=" .. tostring(v.ChevDestroyed) .. "\n"
                    end

                    for i = 1, 9 do
                        if (v.chev_destroyed and v.chev_destroyed[i]) then
                            f = f .. "chevdestroyed" .. i .. "=" .. tostring(v.chev_destroyed[i]) .. "\n"
                        end
                    end
                else
                    f = f .. "[stargate]\nclassname=" .. v:GetClass() .. "\nposition=" .. tostring(v:GetPos()) .. "\nangles=" .. tostring(v:GetAngles()) .. "\naddress=" .. v:GetGateAddress() .. "\n" .. NameLine(v:GetGateName()) .. "\nprivate=" .. tostring(v:GetPrivate()) .. "\n"
                end

                if (v.IsStargate) then
                    local gate = v
                    local first = true

                    for _, v in pairs(StarGate.GetConstrainedEnts(v, 2) or {}) do
                        if (v ~= gate and v:GetClass() == "prop_physics" and IsValid(v) and SaveProps()) then
                            if (first) then
                                f = f .. "__id=" .. gate:EntIndex() .. "\n"
                                first = false
                            end

                            already_added[v] = true
                            props = props .. "[prop_physics]\nclassname=prop_physics\nposition=" .. tostring(v:GetPos()) .. "\nangles=" .. tostring(v:GetAngles()) .. "\nmodel=" .. v:GetModel() .. "\n__id=" .. gate:EntIndex() .. "\n"
                            props = GlobalProps(v, props)
                        end
                    end
                end

                if (v.RingInbound) then
                    f = f .. "sgctype=true\n"
                end

                if (v.ChevLight) then
                    f = f .. "chevlight=true\n"
                end

                if (v.Classic) then
                    f = f .. "classic=true\n"
                end

                if (v.AtlType) then
                    f = f .. "atltype=true\n"
                end

                if (v.FasterDial) then
                    f = f .. "agp_slowdial=true\n"
                end

                if (v.FilmGlyphs) then
                    f = f .. "agp_filmglyphs=true\n"
                end

                local poo = v:GetNWInt("AGP_PoO", v:GetNWInt("Point_of_Origin", 0)) -- AGP: the point of origin chosen for this gate

                if (poo > 0) then
                    f = f .. "agp_poo=" .. poo .. "\n"
                end

                if (v.AGPRingSymbols) then -- AGP: the Pegasus gate's ring symbols
                    f = f .. "agp_ringsym=" .. v.AGPRingSymbols .. "\n"
                end

                if (v.AGPRearVortex) then -- AGP: the funnel behind the gate: always or never
                    f = f .. "agp_vortex=" .. v.AGPRearVortex .. "\n"
                end

                if (v.AGPConcept and (v:GetClass() == "stargate_universe" or v:GetClass() == "stargate_movie" or v:GetClass() == "stargate_tollan")) then
                    f = f .. "agp_drawn=true\n" .. (v.AGPNoFace and "agp_noface=true\n" or "") .. (v.AGPRim and not v.ChevLight and "agp_dark=true\n" or "")
                elseif (v.AGPFull or v.AGPEarth or v.AGPConcept) then -- AGP: the full size Orlin gate, the one built on Earth, the drawn one
                    f = f .. "agp_orlin=" .. (v.AGPFull and "full" or v.AGPConcept and "concept" or "earth") .. "\n"
                end

                if (v.Chev9Special) then
                    f = f .. "chev9spec=true\n"
                end

                if (v.CustomEHColor) then
                    f = f .. "ehcolor=" .. v.EHColor.r .. " " .. v.EHColor.g .. " " .. v.EHColor.b .. "\n"
                end

                if (v.CustomEHType) then
                    f = f .. "ehtype=" .. v.EventHorizonType .. "\n"
                end

                if (v.IsUniverseGate) then
                    f = GlobalProps(v.Gate, f)
                else
                    f = GlobalProps(v, f)
                end
            end
        end

        for _, v in pairs(OnMap("*_iris")) do
            if (v.IsIris) then
                f = f .. "[iris]\nclassname=" .. v:GetClass() .. "\nposition=" .. tostring(v:GetPos()) .. "\nangles=" .. tostring(v:GetAngles()) .. "\nmodel=" .. tostring(v:GetModel()) .. "\n"
                f = GlobalProps(v, f)
            end
        end

        for _, v in pairs(OnMap("dhd_*")) do
            if (v:GetClass() ~= "dhd_city" and v:GetClass() ~= "dhd_concept") then
                f = f .. "[dhd]\nclassname=" .. v:GetClass() .. "\nposition=" .. tostring(v:GetPos()) .. "\nangles=" .. tostring(v:GetAngles()) .. "\ndestroyed=" .. tostring(v.Destroyed) .. "\n"
            else
                f = f .. "[dhd]\nclassname=" .. v:GetClass() .. "\nposition=" .. tostring(v:GetPos()) .. "\nangles=" .. tostring(v:GetAngles()) .. "\n"
            end

            -- AGP: the City DHD's two looks (spawn entries "DHD (City, Milky Way)" and "DHD (Pegasus concept)") are the
            -- same class with a look of their own, so the file keeps the look; without it they came back as the plain City DHD.
            if (v.AGPConceptLook) then
                f = f .. "agp_concept=true\n"
            elseif (v.AGPMilkyWayGlyphs) then
                f = f .. "agp_mwglyphs=true\n"
            end

            if (v.DisRingRotate) then
                if (v:GetClass() == "dhd_city" or v:GetClass() == "dhd_atlantis") then
                    f = f .. "slowmode=true\n"
                else
                    f = f .. "disablering=true\n"
                end
            end

            f = GlobalProps(v, f)
        end

        -- Mobile DHDs
        for _, v in pairs(OnMap("mobile_dhd")) do
            f = f .. "[mobile_dhd]\nclassname=mobile_dhd\nposition=" .. tostring(v:GetPos()) .. "\nangles=" .. tostring(v:GetAngles()) .. "\nmodel=" .. tostring(v:GetModel()) .. "\n"
            f = GlobalProps(v, f)
        end

        -- Carter Stuff
        for _, v in pairs(OnMap("bearing")) do
            f = f .. "[sgu_stuff]\nclassname=bearing\nposition=" .. tostring(v:GetPos()) .. "\nangles=" .. tostring(v:GetAngles()) .. "\nmodel=" .. tostring(v:GetModel()) .. "\n"
            f = GlobalProps(v, f)
        end

        for _, v in pairs(OnMap("floorchevron")) do
            f = f .. "[sgu_stuff]\nclassname=floorchevron\nposition=" .. tostring(v:GetPos()) .. "\nangles=" .. tostring(v:GetAngles()) .. "\nmodel=" .. tostring(v:GetModel()) .. "\n"
            f = GlobalProps(v, f)
        end

        for _, v in pairs(OnMap("destiny_timer")) do
            f = f .. "[destiny_timer]\nclassname=destiny_timer\nposition=" .. tostring(v:GetPos()) .. "\nangles=" .. tostring(v:GetAngles()) .. "\n"
            f = GlobalProps(v, f)
        end

        for _, v in pairs(OnMap("destiny_console")) do
            f = f .. "[destiny_console]\nclassname=destiny_console\nposition=" .. tostring(v:GetPos()) .. "\nangles=" .. tostring(v:GetAngles()) .. "\n"
            f = GlobalProps(v, f)
        end

        for _, v in pairs(OnMap("kino_dispenser")) do
            f = f .. "[kino_dispenser]\nclassname=kino_dispenser\nposition=" .. tostring(v:GetPos()) .. "\nangles=" .. tostring(v:GetAngles()) .. "\n"
            f = GlobalProps(v, f)
        end

        -- Rings
        for _, v in pairs(OnMap("ring_panel_*")) do
            f = f .. "[ring_panel]\nclassname=" .. v:GetClass() .. "\nposition=" .. tostring(v:GetPos()) .. "\nangles=" .. tostring(v:GetAngles()) .. "\n"
            f = GlobalProps(v, f)
            local ringp = v
            local first = true

            for _, v in pairs(StarGate.GetConstrainedEnts(v, 2) or {}) do
                if (v ~= ringp and v:GetClass() == "prop_physics" and IsValid(v) and SaveProps()) then
                    if (first) then
                        f = f .. "__id=" .. ringp:EntIndex() .. "\n"
                        first = false
                    end

                    already_added[v] = true
                    props = props .. "[prop_physics]\nclassname=prop_physics\nposition=" .. tostring(v:GetPos()) .. "\nangles=" .. tostring(v:GetAngles()) .. "\nmodel=" .. v:GetModel() .. "\n__id=" .. ringp:EntIndex() .. "\n"
                    props = GlobalProps(v, props)
                end
            end
        end

        for _, v in pairs(OnMap("ring_base_*")) do
            f = f .. "[ring_base]\nclassname=" .. v:GetClass() .. "\nposition=" .. tostring(v:GetPos()) .. "\nangles=" .. tostring(v:GetAngles()) .. "\naddress=" .. (v.Address or "") .. "\n"
            local ring = v
            local first = true

            for _, v in pairs(StarGate.GetConstrainedEnts(v, 2) or {}) do
                if (v ~= ring and v:GetClass() == "prop_physics" and IsValid(v) and SaveProps()) then
                    if (first) then
                        f = f .. "__id=" .. ring:EntIndex() .. "\n"
                        first = false
                    end

                    already_added[v] = true
                    props = props .. "[prop_physics]\nclassname=prop_physics\nposition=" .. tostring(v:GetPos()) .. "\nangles=" .. tostring(v:GetAngles()) .. "\nmodel=" .. v:GetModel() .. "\n__id=" .. ring:EntIndex() .. "\n"
                    props = GlobalProps(v, props)
                end
            end
        end

        for _, v in pairs(OnMap("brazier")) do
            f = f .. "[brazier]\nclassname=brazier\nposition=" .. tostring(v:GetPos()) .. "\nangles=" .. tostring(v:GetAngles()) .. "\nmodel=" .. tostring(v:GetModel()) .. "\n"
            f = GlobalProps(v, f)
        end

        -- Ramps
        for _, v in pairs(OnMap("ramp")) do
            f = f .. "[ramp]\nclassname=ramp\nposition=" .. tostring(v:GetPos()) .. "\nangles=" .. tostring(v:GetAngles()) .. "\nmodel=" .. tostring(v:GetModel()) .. "\n"
            f = GlobalProps(v, f)
        end

        for _, v in pairs(OnMap("ramp_2")) do
            f = f .. "[ramp]\nclassname=ramp_2\nposition=" .. tostring(v:GetPos()) .. "\nangles=" .. tostring(v:GetAngles()) .. "\nmodel=" .. tostring(v:GetModel()) .. "\n"
            f = GlobalProps(v, f)
        end

        for _, v in pairs(OnMap("sgu_ramp")) do
            f = f .. "[ramp]\nclassname=sgu_ramp\nposition=" .. tostring(v:GetPos()) .. "\nangles=" .. tostring(v:GetAngles()) .. "\nmodel=" .. tostring(v:GetModel()) .. "\n"
            f = GlobalProps(v, f)
        end

        for _, v in pairs(OnMap("sgc_ramp")) do
            f = f .. "[ramp]\nclassname=sgc_ramp\nposition=" .. tostring(v:GetPos()) .. "\nangles=" .. tostring(v:GetAngles()) .. "\nmodel=" .. tostring(v:GetModel()) .. "\n"
            f = GlobalProps(v, f)
        end

        for _, v in pairs(OnMap("icarus_ramp")) do
            f = f .. "[ramp]\nclassname=icarus_ramp\nposition=" .. tostring(v:GetPos()) .. "\nangles=" .. tostring(v:GetAngles()) .. "\n"
            f = GlobalProps(v, f)
        end

        for _, v in pairs(OnMap("future_ramp")) do
            f = f .. "[ramp]\nclassname=future_ramp\nposition=" .. tostring(v:GetPos()) .. "\nangles=" .. tostring(v:GetAngles()) .. "\n"
            f = GlobalProps(v, f)
        end

        -- AGP: the ramps with lights or arms (Alpha Site, gate cradle, future SGC ramp, Goa'uld clamps) were not saved
        for _, v in pairs(OnMap("agp_lit_ramp")) do
            f = f .. "[ramp]\nclassname=agp_lit_ramp\nposition=" .. tostring(v:GetPos()) .. "\nangles=" .. tostring(v:GetAngles()) .. "\nmodel=" .. tostring(v:GetModel()) .. "\n"
            f = GlobalProps(v, f)
        end

        for _, v in pairs(OnMap("goauld_ramp")) do
            f = f .. "[ramp]\nclassname=goauld_ramp\nposition=" .. tostring(v:GetPos()) .. "\nangles=" .. tostring(v:GetAngles()) .. "\n"
            f = GlobalProps(v, f)
        end

        for _, v in pairs(OnMap("gravitycontroller")) do
            --only nodes with SGAPowerNode Type
            if v.ConTable["bSGAPowerNode"][2] == 1 then
                f = f .. "[gravitycontroller]\nclassname=gravitycontroller\nposition=" .. tostring(v:GetPos()) .. "\nangles=" .. tostring(v:GetAngles()) .. "\nmodel=" .. tostring(v:GetModel()) .. "\nsound=" .. tostring(v.ConTable["sSound"][2]) .. "\n"
                f = GlobalProps(v, f)
            end
        end

        for _, v in pairs(OnMap("atlantis_light")) do
            f = f .. "[atlantis_light]\nclassname=atlantis_light\nposition=" .. tostring(v:GetPos()) .. "\nangles=" .. tostring(v:GetAngles()) .. "\nmodel=" .. tostring(v:GetModel()) .. "\nbrightness=" .. v.Brightness .. "\n" .. "size=" .. v.LightSize .. "\n" .. "color=" .. v.LightColour.r .. " " .. v.LightColour.g .. " " .. v.LightColour.b .. "\n"
            f = GlobalProps(v, f)
        end

        for _, v in pairs(OnMap("atlantis_transporter")) do
            f = f .. "[atlantis_transporter]\nclassname=atlantis_transporter\nposition=" .. tostring(v:GetPos()) .. "\nangles=" .. tostring(v:GetAngles()) .. "\n" .. NameLine(v.TName) .. "\n" .. "group=" .. v.TGroup .. "\n" .. "private=" .. tostring(v.TPrivate) .. "\n" .. "locale=" .. tostring(v.TLocal) .. "\n"

            if (v.OnlyClosed) then
                f = f .. "onlyclosed=true\n"
            end

            if (v.NoAutoOpen) then
                f = f .. "autoopen=false\n"
            end

            if (v.NoAutoClose) then
                f = f .. "autoclose=false\n"
            end

            f = GlobalProps(v, f)
        end

        for _, v in pairs(OnMap("cap_doors_*")) do
            local class = v:GetClass()

            if (class == "cap_doors_frame") then
                f = f .. "[cap_doors]\nclassname=cap_doors_frame\nposition=" .. tostring(v:GetPos()) .. "\nangles=" .. tostring(v:GetAngles()) .. "\nmodel=" .. tostring(v:GetModel()) .. "\ndoormodel=" .. tostring(v.DoorModel) .. "\n"

                if (v:GetMaterial() == "madman07/doors/atlwall_red") then
                    f = f .. "diffmat=true\n"
                    f = GlobalProps(v, f, true)
                else
                    f = GlobalProps(v, f)
                end
            elseif (class == "cap_doors_contr" and not v.Atlantis) then
                f = f .. "[cap_doors_contr]\nclassname=cap_doors_contr\nposition=" .. tostring(v:GetPos()) .. "\nangles=" .. tostring(v:GetAngles()) .. "\nmodel=" .. tostring(v:GetModel()) .. "\n"
                f = GlobalProps(v, f)
            end
        end

        for _, v in pairs(OnMap("cap_console")) do
            f = f .. "[cap_console]\nclassname=cap_console\nposition=" .. tostring(v:GetPos()) .. "\nangles=" .. tostring(v:GetAngles()) .. "\nmodel=" .. tostring(v:GetModel()) .. "\n"
            f = GlobalProps(v, f)
        end

        f = f .. props
        -- AGP: saved where the spawner loads it by itself (no copying into the addon needed)
        local sys = groupsystem and "group" or "galaxy"
        file.CreateDir("agp_gatespawner/" .. sys)
        local own = "agp_gatespawner/" .. sys .. "/" .. game.GetMap():lower() .. ".txt"
        file.Write(own, f)
        MsgN("=======================")
        MsgN("Gatespawner saved: garrysmod/data/" .. own)
        MsgN("It is used automatically on this map from now on (it replaces the pack's file for this map).")
        MsgN("To share it: rename it to " .. game.GetMap():lower() .. ".lua and put it into lua/data/" .. gatefolder .. " of an addon.")
        MsgN("=======================")

        if (IsValid(p)) then
            net.Start("CAP_GATESPAWNER")
            net.WriteString(game.GetMap():lower())
            net.WriteString(gatefolder)
            net.Send(p)
        end
    end
end

concommand.Add("stargate_gatespawner_createfile", StarGate.GateSpawner.CreateFile)
util.AddNetworkString("CAP_GATESPAWNER")

concommand.Add("stargate_gatespawner_reload", function(p)
    if (not IsValid(p) or game.SinglePlayer() or p:IsAdmin()) then
        timer.Remove("stargate_gatespawner_reload")

        timer.Create("stargate_gatespawner_reload", 0.5, 1, function()
            StarGate.GateSpawner.InitialSpawn(true)
        end)
    end
end)

util.AddNetworkString("RemoveGateList")
util.AddNetworkString("RemoveAtlTPList")

-- so much time spend for fix gatespawner with gmod saving system...
function StarGate.GateSpawner.Restored()
    -- fix for addresses
    net.Start("RemoveGateList")
    net.WriteBit(true)
    net.Broadcast()
    net.Start("RemoveAtlTPList")
    net.WriteBit(true)
    net.Broadcast()
    local dly = 0.15

    if (not StarGate.GateSpawner.Spawned) then
        dly = 3.5
        StarGate.GateSpawner.Block = true
    end

    StarGate.GateSpawner.Spawned = false

    timer.Simple(dly, function()
        local check = {ents.FindByClass("stargate_*"), ents.FindByClass("goauld_iris"), ents.FindByClass("dhd_*"), ents.FindByClass("mobile_dhd"), ents.FindByClass("ring_*"), ents.FindByClass("bearing"), ents.FindByClass("brazier"), ents.FindByClass("floorchevron"), ents.FindByClass("destiny_timer"), ents.FindByClass("destiny_console"), ents.FindByClass("kino_dispenser"), ents.FindByClass("ramp"), ents.FindByClass("ramp_2"), ents.FindByClass("future_ramp"), ents.FindByClass("sgc_ramp"), ents.FindByClass("icarus_ramp"), ents.FindByClass("sgu_ramp"), ents.FindByClass("goauld_ramp"), ents.FindByClass("agp_lit_ramp"), ents.FindByClass("gravitycontroller"), ents.FindByClass("atlantis_light"), ents.FindByClass("atlantis_transporter"), ents.FindByClass("prop_physics"), ents.FindByClass("cap_doors*"), ents.FindByClass("cap_console")}
        local protect = GetConVar("stargate_gatespawner_protect"):GetBool()

        for _, v in pairs(check) do
            for _, e in pairs(v) do
                if (e:GetClass() == "prop_physics") then
                    local tbl = e.EntityMods

                    if (tbl and tbl.GateSpawnerProp) then
                        tbl = tbl.GateSpawnerProp

                        if (tbl.GateSpawner and tbl.ID) then
                            if (StarGate.GateSpawner.Ents[tbl.ID]) then
                                StarGate.GateSpawner.Ents[tbl.ID].Entity = e
                                e.GateSpawnerSpawned = true
                                e:SetNWBool("GateSpawnerSpawned", true)
                                e.GateSpawnerID = tbl.ID
                                e.GateSpawnerProtected = protect
                                e:SetNWBool("GateSpawnerProtected", protect)
                            end
                        end
                    end
                else
                    if (e.GateSpawnerSpawned and e.GateSpawnerID) then
                        if (StarGate.GateSpawner.Ents[e.GateSpawnerID]) then
                            StarGate.GateSpawner.Ents[e.GateSpawnerID].Entity = e
                            e.GateSpawnerProtected = protect
                            e:SetNWBool("GateSpawnerProtected", protect)
                        end
                    end

                    if (e.IsIris and IsValid(e.GateLink) and (e.GateSpawnerSpawned or e.GateLink.GateSpawnerSpawned)) then
                        e:IrisProtection()
                    end
                end
            end
        end

        StarGate.GateSpawner.Spawned = true
        StarGate.GateSpawner.Block = false
    end)
end