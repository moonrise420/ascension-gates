ENT.Type = "anim"
ENT.Base = "base_anim"
ENT.PrintName = "MALP"
ENT.Author = "RononDex / AlexALX"
ENT.Category = "Ascension Gates"
if CLIENT then
	if (SGLanguage!=nil and SGLanguage.GetMessage!=nil) then
	ENT.Category = SGLanguage.GetMessage("entity_main_cat");
	end
end
ENT.Instructions = "Mobile Analysis Laboratory Probe"
list.Set("CAP.Entity", ENT.PrintName, ENT)

-- When you need to add LifeSupport and Wire capabilities, you NEED TO CALL this before anything else or it wont work!
if (StarGate ~= nil and StarGate.LifeSupportAndWire ~= nil) then
    StarGate.LifeSupportAndWire(ENT)
end

if SERVER then
    if (StarGate == nil or StarGate.CheckModule == nil or not StarGate.CheckModule("base")) then return end
    AddCSLuaFile()

    -- the body, its wheels and its camera; the second one is the probe of the film (agp_film_malp spawns it). Whoever gives the
    -- entity the film body's model before Spawn gets that one, so a copy or a saved game comes back right by itself.
    -- wheels: forward, to the side (one on each side), up
    local LOOKS = {
        series = { body = "models/madjawa/malp/malp.mdl", wheel = "models/madjawa/malp/malpwheel.mdl", cam = "models/madjawa/malp/malpcam.mdl",
            stand = "models/madjawa/malp/malpcamstand.mdl", wheels = { Vector(0, 25, 0), Vector(30, 25, 0), Vector(-30, 25, 0) },
            camAt = Vector(32.5, -15, 35.5), standAt = Vector(32.5, -15, 35.5) },
        -- the machine of the film runs on tracks: its wheels are never seen, they only carry it (the tracks: see the client's part)
        film = { body = "models/agp/props/agp_movie_malp_body.mdl", wheel = "models/agp/props/agp_movie_malp_wheel.mdl", ends = "models/agp/props/agp_movie_malp_wheel_end.mdl",
            cam = "models/agp/props/agp_movie_malp_head.mdl", stand = "models/agp/props/agp_movie_malp_arm.mdl", wheels = { Vector(20, 23.5, 0), Vector(44.75, 23.5, 10), Vector(-20, 23.5, 0) },
            camAt = Vector(15, 0, 84.5), standAt = Vector(15, 0, 33.5), eye = Vector(18.6, 0, 5.4), lamps = true, tracks = true },
        -- a six-wheeled one with the same tools (agp_film_malp_six)
        six = { body = "models/agp/props/agp_film_malp_body.mdl", wheel = "models/agp/props/agp_film_malp_wheel.mdl", cam = "models/agp/props/agp_film_malp_head.mdl",
            stand = "models/agp/props/agp_film_malp_arm.mdl", wheels = { Vector(0, 28, 0), Vector(36, 28, 0), Vector(-36, 28, 0) },
            camAt = Vector(17, 0, 62), standAt = Vector(17, 0, 26), eye = Vector(13, 0, 8.4), lamps = true },
    }

    ENT.Sounds = {
        Drive = Sound("vehicles/malp_drive.wav")
    }

    function ENT:SpawnFunction(pl, tr, _, film)
        if(pl:GetCount("malp") > 0) then 
            pl:SendLua("GAMEMODE:AddNotify(SGLanguage.GetMessage(\"entity_limit_malp\"), NOTIFY_ERROR, 5); surface.PlaySound( \"buttons/button2.wav\" )")
            return
        end

        local e = ents.Create("malp")
        e:SetPos(tr.HitPos + Vector(0, 0, 20))
        e:SetAngles(Angle(0, pl:GetAimVector():Angle().Yaw, 0))
        if (film) then e:SetModel((LOOKS[film] or LOOKS.film).body) end
        e:Spawn()
        e:Activate()
        e:SetVar("Owner", pl)
        e.Owner = pl
        e:SpawnWheels(pl) -- Spawn the wheels
        e:SpawnCamera(nil, pl) -- Spawn the camera prop
        e:SpawnCamStand(nil, pl) -- Spawn the camera stand
        e:SpawnRTCam(nil, pl)
        e:AGPNameParts()
        e:AGPWake() -- it hung in the air at the place it was made, asleep
        pl:Give("weapon_malp_remote")
        pl:AddCount("malp", e)

        return e
    end

    function ENT:Initialize()
        self.Look = LOOKS.series
        for _, l in pairs(LOOKS) do if (string.lower(self:GetModel() or "") == l.body) then self.Look = l end end
        self:SetNWBool("AGPFilm", self.Look ~= LOOKS.series)
        self:SetNWBool("AGPTracks", self.Look.tracks == true)
        self:SetModel(self.Look.body)
        self:SetSolid(SOLID_VPHYSICS)
        self:SetMoveType(MOVETYPE_VPHYSICS)
        self:PhysicsInit(SOLID_VPHYSICS)
        self.MalpWheels = {}
        self.EntHealth = 250
        self.MaxHealth = self.EntHealth
        self.damaged = false
        

        self.environment = {
            gravity = 1,
            habitat = 1,
            atmosphere = 1,
            temperature = 288,
            o2 = 20.94,
            co2 = 0.04,
            n2 = 78.08,
            h2 = 0,
            water = 0
        }

        -- LS Table
        self.NextUse = CurTime() -- For toggling
        self.Sounds.LoopSound = CreateSound(self.Entity, self.Sounds.Drive)
        -- added by AlexALX
        self:CreateWireInputs("Forward", "Left", "Right", "Back")
        self:CreateWireOutputs("Health", "Gravity", "Habitat", "Atmosphere", "Temperature", "O2 Percent", "CO2 Percent", "N2 Percent", "H2 Percent", "Water Level")
        self:SetWire("Health", self.EntHealth)
        
        if (CAF and CAF.GetAddon and CAF.GetAddon("Spacebuild") and table.Count(CAF.GetAddon("Spacebuild"):GetEnvironments()) ~= 0) then
            self.CAF = true
        end

        timer.Create("MALPWire_" .. self:EntIndex(), 0.25, 0, function()
            if IsValid(self) then
                if (not self.damaged) then
                    if (self.CAF) then
                        local Env = CAF.GetAddon("Spacebuild").FindEnvironmentOnPos(self:GetPos())

                        if (Env.sbenvironment) then
                            self.environment.gravity = Env.sbenvironment.gravity or 0
                            self.environment.temperature = Env.sbenvironment.temperature2 or 0
                            self.environment.atmosphere = Env.sbenvironment.atmosphere or 0
                            self.environment.o2 = Env.sbenvironment.air.o2per or 0
                            self.environment.co2 = Env.sbenvironment.air.co2per or 0
                            self.environment.h2 = Env.sbenvironment.air.hper or 0
                            self.environment.n2 = Env.sbenvironment.air.nper or 0
                            self.environment.habitat = Env.sbenvironment.habitat or 0
                        else
                            self.environment.gravity = Env:GetGravity() or 0
                            self.environment.temperature = Env:GetTemperature() or 0
                            self.environment.atmosphere = Env:GetAtmosphere() or 0
                            self.environment.o2 = Env:GetO2Percentage() or 0
                            self.environment.co2 = Env:GetCO2Percentage() or 0
                            self.environment.h2 = Env:GetHPercentage() or 0
                            self.environment.n2 = Env:GetNPercentage() or 0
                            self.environment.habitat = Env.habitat or 0
                        end
                    elseif (AGP and AGP.LS and AGP.LS.EnvAt) then
                        -- AGP: the real environment from PowerGrid's life support (planets, space, life support zones,
                        -- ship interiors) instead of fixed values
                        local env = AGP.LS.EnvAt(self:GetPos())
                        self.environment.gravity = env.gravity or 1
                        self.environment.temperature = math.Round(env.temp or 293)
                        self.environment.habitat = env.breathable and 1 or 0
                        self.environment.atmosphere = env.space and 0 or 1
                        self.environment.o2 = env.breathable and 20.94 or 0
                        self.environment.co2 = env.breathable and 0.04 or 0
                    else
                        local grav = self:GetPhysicsObject():IsGravityEnabled()

                        if (grav) then
                            local sv_grav = physenv.GetGravity().z
                            self.environment.gravity = math.Round(sv_grav * (-1) / 600, 3)
                        else
                            self.environment.gravity = 0
                        end
                    end

                    self.environment.water = self:WaterLevel()
                end

                self:SetWire("Gravity", self.environment.gravity)
                self:SetWire("Habitat", self.environment.habitat)
                self:SetWire("Atmosphere", self.environment.atmosphere)
                self:SetWire("Temperature", self.environment.temperature)
                self:SetWire("O2 Percent", self.environment.o2)
                self:SetWire("CO2 Percent", self.environment.co2)
                self:SetWire("N2 Percent", self.environment.n2)
                self:SetWire("H2 Percent", self.environment.h2)
                self:SetWire("Water Level", self.environment.water)
            end
        end)
    end

    -- AGP: a sleeping body takes no speed: standing still for a moment, the machine did not move off again
    function ENT:AGPWake()
        for _, e in ipairs({ self, unpack(self.MalpWheels or {}, 1, 6) }) do
            local ph = IsValid(e) and e:GetPhysicsObject()
            if (IsValid(ph) and ph:IsAsleep()) then ph:Wake() end
        end
    end

    -- AGP: the brake. Without it a parked machine crept away on flat ground, faster and faster. Let go of the keys it rolls out,
    -- slow or standing it holds.
    function ENT:AGPBrake(on)
        local d = on and (self:GetVelocity():LengthSqr() < 900 and 40 or 6) or 0
        for i = 1, 6 do
            local w = self.MalpWheels[i]
            local ph = IsValid(w) and w:GetPhysicsObject()
            if (IsValid(ph) and (w.AGPBrake or 0) ~= d) then
                w.AGPBrake = d
                ph:SetDamping(0, d)
            end
        end
    end

    -- does it stand on something: a wheel with ground right under it
    function ENT:AGPGrounded()
        local own = { self, self.Camera, self.CamStand, unpack(self.MalpWheels, 1, 6) }
        for i = 1, 6 do
            local w = self.MalpWheels[i]
            if (IsValid(w)) then
                local at = w:WorldSpaceCenter()
                if (util.TraceLine({ start = at, endpos = at - Vector(0, 0, w:BoundingRadius() + 8), filter = own, mask = MASK_SOLID }).Hit) then return true end
            end
        end
        return false
    end

    --########## Spawn our wheel props @RononDex
    function ENT:SpawnWheels(p)
        util.PrecacheModel(self.Look.wheel)
        local right = self:GetRight()
        local forward = self:GetForward()
        local poss = self:GetPos()
        local angg = self:GetAngles()
        local pos = {}
        for i, w in ipairs(self.Look.wheels) do
            pos[i] = poss + right * -w.y + forward * w.x + self:GetUp() * w.z
            pos[i + 3] = poss + right * w.y + forward * w.x + self:GetUp() * w.z
        end
        local norm = {}
        norm[1] = right * -1
        norm[2] = right * -1
        norm[3] = right * -1
        norm[4] = right
        norm[5] = right
        norm[6] = right
        local ang = {}
        ang[1] = angg + Angle(90, 0, 0)
        ang[2] = angg + Angle(90, 0, 0)
        ang[3] = angg + Angle(90, 0, 0)
        ang[4] = angg + Angle(-90, 180, 0)
        ang[5] = angg + Angle(-90, 180, 0)
        ang[6] = angg + Angle(-90, 180, 0)

        for i = 1, 6 do
            local e = ents.Create("prop_physics")
            e:SetModel(self.Look.ends and i % 3 == 2 and self.Look.ends or self.Look.wheel)
            e:SetPos(pos[i])
            e:SetAngles(ang[i])
            e:Spawn()
            e:Activate()
            e:GetPhysicsObject():Wake()
            e:GetPhysicsObject():SetMass(100)
            constraint.Ballsocket(self, e, 0, 0, Vector(0, 20, 0), 0, 0, 1)
            constraint.Ballsocket(self, e, 0, 0, Vector(0, -20, 0), 0, 0, 1)
            e:AddFlags(FL_DONTTOUCH)
            if (self.Look.tracks) then e:SetNoDraw(true) e:DrawShadow(false) end
            self.MalpWheels[i] = e

            if CPPI and IsValid(p) and e.CPPISetOwner then
                e:CPPISetOwner(p)
            end
        end
        self:AGPBrake(true)
    end

    --######### What happens when we remove it @RononDex
    function ENT:OnRemove()
        if self.Sounds.LoopSound then
            self.Sounds.LoopSound:Stop()
            self.Sounds.LoopSound = nil
        end

        for i = 1, 6 do
            if (IsValid(self.MalpWheels[i])) then
                self.MalpWheels[i]:Remove()
            end
        end

        self:AGPHoldGate()
        if (self.Control) then
            if (self.FirstPerson) then
                self:StopSpectate(self.Controler)
            end

            self:UnControl(self.Controler)
        end

        UpdateRenderTarget(NULL)
        timer.Remove("MALPWire_" .. self:EntIndex())
        timer.Remove("MALP_DMG" .. self:EntIndex())
    end

    --######### Take control @RononDex
    function ENT:StartControl(p)
        if (IsValid(self)) then
            self.Control = true
            self.Controler = p
            p:SetNWBool("ControllingMALP", true)
            p:SetNWEntity("ControllingMALPEnt", self) -- AGP: the controls plate (F1) finds the MALP
            -- AGP: say how it works (the remote gave no feedback, it looked like it did nothing)
            if (AGP and AGP.Hint) then AGP.Hint(p, "agp_malp_hint", "MALP control: W A S D drive, 1 camera view, arrow keys turn the camera, R resets it, E stops. Change the keys: Ascension Gates > Keybinders > MALP.") end
        end
    end

    --########Loose control @RononDex
    function ENT:UnControl(p)
        if (IsValid(self)) then
            if (self.FirstPerson) then
                self:StopSpectate(p)
            end

            self.Control = false
            if (IsValid(self.Controler)) then
                self.Controler:SetNWBool("ControllingMALP", false)
                self.Controler:SetNWEntity("ControllingMALPEnt", NULL)
            end
            self.Controler = NULL
            -- AGP: the wheels stop, so does their sound (it kept rolling on after E, anywhere on the map)
            if self.Sounds.LoopSound and not self.Sounds.LoopSoundFade then
                self.Sounds.LoopSound:FadeOut(1)
                self.Sounds.LoopSoundFade = true
            end
        end
    end

    function ENT:SendData()
        if not IsValid(self.Controler) or not self.environment then return end
        umsg.Start("MALPData", self.Controler)
        umsg.Entity(self)
        umsg.Bool(self.SignalLost)
        umsg.Float(self.environment.gravity or 0)
        umsg.Short(self.environment.habitat or 0)
        umsg.Short(self.environment.atmosphere or 0)
        umsg.Short(self.environment.temperature or 0)
        umsg.Float(self.environment.o2 or 0)
        umsg.Float(self.environment.co2 or 0)
        umsg.Float(self.environment.n2 or 0)
        umsg.Float(self.environment.h2 or 0)
        umsg.Short(self.environment.water or 0)
        umsg.End()
    end

    function ENT:Think()
        -- AGP: who steered it left the server: it stops and is free for the next one
        if (self.Control and not IsValid(self.Controler)) then self:UnControl() end
        if (self.Destroyed) then
            -- (wrecked while he looks through its camera: E still brings him back)
            if (self.Control and self.Controler:KeyDown("MALP", "CONTROL")) then self:UnControl(self.Controler) end
            return
        end
        self:SendData()
        if (not self.Control and not self.WireControl) then self:AGPBrake(true) end

        if (IsValid(self.Owner)) then
            local dist = (self.Owner:GetPos() - self:GetPos()):Length()

            if (dist > 5000) then
                self.pgate = self:FindPlayerGate(5000)
                local link = self:AGPLink()
                self:AGPHoldGate(link)

                if (IsValid(self.pgate)) then
                    if (self.pgate.IsOpen) then
                        if (link) then
                            self.SignalLost = false
                            UpdateRenderTarget(self.RTCamera)
                        end
                    else
                        if (self.SignalLost2 == 1) then
                            self.SignalLost = true
                        else
                            self.SignalLost = false
                        end

                        UpdateRenderTarget(NULL)
                    end
                end
            else
                self:AGPHoldGate()

                if (self.SignalLost2 == 1) then
                    self.SignalLost = true
                else
                    self.SignalLost = false
                end

                UpdateRenderTarget(self.RTCamera)
            end
        else
            self:AGPHoldGate() -- (its owner left the server: nobody needs the signal, the gate may shut)
        end

        -- the film's machine: its lamps burn while somebody drives it
        if (self.Look and self.Look.lamps) then
            local on = (self.Control or self.WireControl) and 1 or 0
            for _, e in ipairs({ self, self.Camera, self.CamStand }) do
                if (IsValid(e) and e:GetSkin() ~= on) then e:SetSkin(on) end
            end
        end

        if (IsValid(self.Controler)) then
            if (self.FirstPerson) then
                -- (turned in the machine's own frame: on a slope the head leaned off its stand, turned about the world's axis)
                local function turn(e, pitch, yaw)
                    if (not IsValid(e)) then return end
                    local a = self:WorldToLocalAngles(e:GetAngles())
                    e:SetAngles(self:LocalToWorldAngles(Angle(a.p + pitch, a.y + yaw, 0)))
                end

                if (self.Controler:KeyDown("MALP", "CAMUP")) then
                    turn(self.Camera, -1, 0)
                elseif (self.Controler:KeyDown("MALP", "CAMLEFT")) then
                    turn(self.Camera, 0, 1)
                    turn(self.CamStand, 0, 1)
                elseif (self.Controler:KeyDown("MALP", "CAMRIGHT")) then
                    turn(self.Camera, 0, -1)
                    turn(self.CamStand, 0, -1)
                elseif (self.Controler:KeyDown("MALP", "CAMDOWN")) then
                    turn(self.Camera, 1, 0)
                end

                if (self.Controler:KeyDown("MALP", "RESETCAM")) then
                    self.Camera:SetAngles(self:GetAngles())
                    if (IsValid(self.CamStand)) then self.CamStand:SetAngles(self:GetAngles()) end   -- (it stayed turned under the head)
                end
            end
        end

        if (self.Control) then
            if (IsValid(self.Controler)) then
                if (self.Controler:KeyDown("MALP", "CONTROL")) then
                    self:UnControl(self.Controler)
                end

                if (AGP.KeyPress(self, self.Controler, "MALP", "VIEW")) then
                    if (self.NextUse < CurTime()) then
                        if (not (self.FirstPerson)) then
                            self:FirstPersonSpectate(self.Controler)
                        else
                            self:StopSpectate(self.Controler)
                        end

                        self.NextUse = CurTime() + 1
                    end
                end

                self:PhysicOverdrive() -- Added by Mad
            end
        end

        if (self:GetWire("Left") > 0 or self:GetWire("Right") > 0 or self:GetWire("Forward") > 0 or self:GetWire("Back") > 0) then
            self:PhysicOverdrive(true) -- Added by Mad
            self.WireControl = true
        elseif (self.WireControl) then
            self.WireControl = false
        end

        -- this sohuld be enabled or we have too slow camera rotation @AlexALX
        if (self.Control or self.WireControl) then
            self:NextThink(CurTime())

            return true
        else
            self:NextThink(CurTime() + 1)

            return true
        end
    end

    --######### Added by Madman07 to avoid flying malp:p
    function ENT:PhysicOverdrive(wire)
        -- prevent malp flying @AlexALX
        if (self.nextphys and self.nextphys > CurTime()) then return end
        self.nextphys = CurTime() + 0.1
        local spd = 0
        local trn = 0
        local dovel = false

        if (not wire and self.Controler:KeyDown("MALP", "LEFT") or self:GetWire("Left") > 0) then
            trn = 70
            dovel = true
        elseif (not wire and self.Controler:KeyDown("MALP", "RIGHT") or self:GetWire("Right") > 0) then
            trn = -70
            dovel = true
        end

        if (not wire and self.Controler:KeyDown("MALP", "FWD") or self:GetWire("Forward") > 0) then
            spd = 160
            dovel = true
        elseif (not wire and self.Controler:KeyDown("MALP", "BACK") or self:GetWire("Back") > 0) then
            spd = -100
            dovel = true
        end

        local vel1 = self:GetForward() * (spd - trn)
        local vel2 = self:GetForward() * (spd + trn)
        self:AGPBrake(not dovel)

        -- in the air the wheels turn, but they push nothing: nose up it climbed into the sky
        if (dovel and not self:AGPGrounded()) then dovel = false end

        if dovel then
            self:AGPWake()

            if self.Sounds.LoopSound then
                self.Sounds.LoopSound:Play()
                self.Sounds.LoopSound:SetSoundLevel(75) -- AGP: was 130 (heard all over the map)
                self.Sounds.LoopSoundFade = false
            end

            if (IsValid(self.MalpWheels[1]) and IsValid(self.MalpWheels[1]:GetPhysicsObject())) then
                self.MalpWheels[1]:GetPhysicsObject():SetVelocity(vel1)
            end

            if (IsValid(self.MalpWheels[2]) and IsValid(self.MalpWheels[2]:GetPhysicsObject())) then
                self.MalpWheels[2]:GetPhysicsObject():SetVelocity(vel1)
            end

            if (IsValid(self.MalpWheels[3]) and IsValid(self.MalpWheels[3]:GetPhysicsObject())) then
                self.MalpWheels[3]:GetPhysicsObject():SetVelocity(vel1)
            end

            if (IsValid(self.MalpWheels[4]) and IsValid(self.MalpWheels[4]:GetPhysicsObject())) then
                self.MalpWheels[4]:GetPhysicsObject():SetVelocity(vel2)
            end

            if (IsValid(self.MalpWheels[5]) and IsValid(self.MalpWheels[5]:GetPhysicsObject())) then
                self.MalpWheels[5]:GetPhysicsObject():SetVelocity(vel2)
            end

            if (IsValid(self.MalpWheels[6]) and IsValid(self.MalpWheels[6]:GetPhysicsObject())) then
                self.MalpWheels[6]:GetPhysicsObject():SetVelocity(vel2)
            end
        else
            if self.Sounds.LoopSound and not self.Sounds.LoopSoundFade then
                self.Sounds.LoopSound:FadeOut(1)
                self.Sounds.LoopSoundFade = true
            end
        end
    end

    function ENT:SpawnCamera(ent, p)
        if (IsValid(self)) then
            local e = ent or ents.Create("prop_physics")
            local at = self.Look.camAt
            e:SetModel(self.Look.cam)
            e:SetPos(self:GetPos() + self:GetRight() * at.y + self:GetUp() * at.z + self:GetForward() * at.x)
            e:SetAngles(self:GetAngles())
            e:Spawn()
            e:Activate()
            e:SetParent(self)
            self.Camera = e

            if CPPI and IsValid(p) and e.CPPISetOwner then
                e:CPPISetOwner(p)
            end
        end
    end

    -- wheels and camera touch no gate themselves: each player's game cuts them off at a horizon where the body is cut (AGPCutParts)
    function ENT:AGPNameParts()
        for i = 1, 8 do
            local e = i == 7 and self.Camera or i == 8 and self.CamStand or self.MalpWheels[i]
            self:SetNWEntity("AGPPart" .. i, IsValid(e) and e or NULL)
        end
    end

    function ENT:SpawnCamStand(ent, p)
        if (IsValid(self)) then
            local e = ent or ents.Create("prop_physics")
            local at = self.Look.standAt
            e:SetModel(self.Look.stand)
            e:SetPos(self:GetPos() + self:GetRight() * at.y + self:GetUp() * at.z + self:GetForward() * at.x)
            e:SetAngles(self:GetAngles())
            e:Spawn()
            e:Activate()
            e:SetParent(self)
            self.CamStand = e

            if CPPI and IsValid(p) and e.CPPISetOwner then
                e:CPPISetOwner(p)
            end
        end
    end

    function ENT:FirstPersonSpectate(p)
        self.FOV = self.Controler:GetFOV()
        self.Controler:SetObserverMode(OBS_MODE_FIXED)
        self.Controler:SetMoveType(MOVETYPE_OBSERVER)
        self.Controler:SetNWEntity("MALP", self)
        self.Controler:SetNWBool("FirstPerson", true)
        self.Controler:SetEyeAngles(self.Camera:GetAngles() + Angle(0, 180, 0))
        self.Controler:SetViewEntity(self.Look.eye and IsValid(self.RTCamera) and self.RTCamera or self.Camera) -- (the film's head has its lens in front)
        self.FirstPerson = true
        self.OriginPos = self.Controler:GetPos()
    end

    function ENT:StopSpectate(p)
        self.FirstPerson = false
        if (not IsValid(self.Controler)) then return end
        self.Controler:SetMoveType(MOVETYPE_VPHYSICS)
        if (AGP and AGP.ShipRespawnPilot) then AGP.ShipRespawnPilot(self.Controler) else self.Controler:Spawn() end -- AGP: keeps armour and ammo, no Ha'tak bunk move (agp_ship_shield.lua)
        self.Controler:SetPos(self.OriginPos)
        self.Controler:SetFOV(self.FOV, 0.3)
        self.Controler:SetNWBool("FirstPerson", false)
        self.Controler:SetNWEntity("MALP", NULL)
        self.Controler:SetViewEntity(self.Controler)
        self.Controler:SelectWeapon("weapon_malp_remote")
        self.FirstPerson = false
    end

    -- AGP: the wormhole that carries the signal: from a gate at its owner to one at the machine, dialled from either side. Any gate
    -- there, not only the nearest: with a second, closed gate closer to its owner the wormhole was not found and shut on the signal
    function ENT:AGPLink()
        local pos, reach = self.Owner:GetPos(), 5000 * 5000
        local near, far = {}, {}
        for _, v in ipairs(ents.FindByClass("stargate_*")) do
            local eh = v.IsStargate and v.EventHorizon
            if (IsValid(eh)) then
                local d = v:GetPos():DistToSqr(pos)
                if (v.IsOpen and d <= reach) then near[#near + 1] = { v, eh, d } end
                if (v:GetPos():DistToSqr(self:GetPos()) <= reach) then far[#far + 1] = { v, eh } end
            end
        end
        table.sort(near, function(a, b) return a[3] < b[3] end)
        for _, n in ipairs(near) do
            for _, f in ipairs(far) do
                if (n[1] ~= f[1]) then
                    local eh = n[2].Target == f[2] and n[2] or f[2].Target == n[2] and f[2]
                    if (eh) then
                        self.pgate = n[1]
                        return eh
                    end
                end
            end
        end
    end

    -- AGP: it stays open as long as the signal needs it, and only this wormhole: once a machine stood on the other side, no gate near
    -- its owner ever closed by itself again
    function ENT:AGPHoldGate(eh)
        local old = self.AGPHeld
        if (old == eh and (not eh or eh.AutoClose == false)) then return end
        self.AGPHeld = eh
        if (IsValid(old) and old ~= eh and old.AGPMalp == self) then
            old.AGPMalp = nil
            old.AutoClose = StarGate.CFG:Get("stargate", "autoclose", true)
            if (old.AGPWent) then old:AGPAutoClose(self) end
        end
        if (eh and eh.AutoClose) then
            eh.AutoClose, eh.AGPMalp = false, self
            if (eh.DoAutoClose) then eh.DoAutoClose, eh.AGPWent = false, true end -- (its own way through had started the countdown: the signal was gone four seconds later)
        end
    end

    function ENT:SpawnRTCam(ent, p)
        if (IsValid(self)) then
            local e = ent or ents.Create("gmod_cameraprop")
            e:SetPos(self.Look.eye and self.Camera:LocalToWorld(self.Look.eye) or self.Camera:GetPos())
            e:Spawn()
            e:Activate()
            e:SetParent(self.Camera)
            e:SetAngles(self:GetAngles())
            e:SetRenderMode(RENDERMODE_TRANSALPHA)
            e:SetColor(Color(255, 255, 255, 0))
            UpdateRenderTarget(e)
            self.RTCamera = e

            if CPPI and IsValid(p) and e.CPPISetOwner then
                e:CPPISetOwner(p)
            end
        end
    end

    function ENT:FindPlayerGate(dist)
        if (not IsValid(self.Owner)) then return end
        local gate
        local pos = self.Owner:GetPos()

        -- Find the gates by their class name
        for _, v in pairs(ents.FindByClass("stargate_*")) do
            local sg_dist = v.IsStargate and (pos - v:GetPos()):Length() or math.huge -- Distance between the player and the gate (an iris has a stargate_ class too)

            -- is the defined distance bigger than the distance between the player and gate
            if (dist >= sg_dist) then
                dist = sg_dist
                gate = v
            end
        end
        -- Returns what we've found, a gate or no gate.

        return gate
    end

    function ENT:OnTakeDamage(dmg)
        if (self.Destroyed) then return end
        local damage = dmg:GetDamage()
        self.EntHealth = self.EntHealth - damage / 2
        self:SetWire("Health", self.EntHealth)

        if (self.EntHealth < 50 and not self.damaged) then
            timer.Create("MALP_DMG" .. self:EntIndex(), 0.05, 0, function()
                if IsValid(self) then
                    self:Sense()
                end
            end)

            self.damaged = true
        end

        if (self.EntHealth < 0) then
            self:Destroy()
        end
    end

    function ENT:HealthRepair(health)
        self.EntHealth = health
        self:SetWire("Health", health)
        -- AGP: a repaired probe measures right again (its readings stayed scrambled for good)
        if (health >= 50 and self.damaged) then
            self.damaged = false
            timer.Remove("MALP_DMG" .. self:EntIndex())
        end
    end

    function ENT:Destroy()
        local effectdata = EffectData()
        effectdata:SetStart(self.Entity:GetPos()) -- not sure if we need a start and origin (endpoint) for this effect, but whatever
        effectdata:SetOrigin(self.Entity:GetPos())
        effectdata:SetScale(2)
        util.Effect("HelicopterMegaBomb", effectdata)
        util.Effect("Explosion", effectdata, true, true)
        constraint.RemoveAll(self)
        -- on tracks its wheels are never seen: they stay fixed under the wreck (loose ones would roll away unseen)
        if (self.Look and self.Look.tracks) then
            for i = 1, 6 do
                if (IsValid(self.MalpWheels[i])) then constraint.Weld(self, self.MalpWheels[i], 0, 0, 0, true) end
            end
        end
        self.SignalLost = true
        self:AGPHoldGate()
        UpdateRenderTarget(NULL)
        self.Destroyed = true

        if self.Sounds.LoopSound then
            self.Sounds.LoopSound:Stop()
            self.Sounds.LoopSound = nil
        end

        if (self.Control and not self.FirstPerson) then
            self:UnControl(self.Controler)
        end

        timer.Remove("MALP_DMG" .. self:EntIndex())
        self:SendData()
    end

    --######### Get Environment info @RononDex
    function ENT:Sense()
        if (self.damaged) then
            local test = math.random(1, 14)

            if (test <= 2) then
                self.environment.habitat = math.random(0, 1)
            elseif (test <= 3) then
                self.environment.atmosphere = math.random(0, 1)
            elseif (test <= 4) then
                self.environment.temperature = math.random(0, 1200)
            elseif (test <= 5) then
                self.environment.gravity = math.Rand(0, 10)
            elseif (test <= 6) then
                local total = 100
                self.environment.o2 = math.Rand(0, 100)
                total = total - self.environment.o2
                self.environment.co2 = math.Rand(0, total)
                total = total - self.environment.co2
                self.environment.n2 = math.Rand(0, total)
                total = total - self.environment.n2
                self.environment.h2 = math.Rand(0, total)
            elseif (test <= 7) then
                self.environment.water = math.random(0, 3)
            end
        end
    end

    function ENT:PreEntityCopy()
    	if (StarGate.WireRD) then StarGate.WireRD.PreEntityCopy(self) end   -- AGP: keep the Wire links in dupes
        local dupeInfo = {}
        dupeInfo.MalpWheels = {}

        for i = 1, 6 do
            if (IsValid(self.MalpWheels[i])) then
                dupeInfo.MalpWheels[i] = self.MalpWheels[i]:EntIndex()
            end
        end

        if (IsValid(self.CamStand)) then
            dupeInfo.CamStand = self.CamStand:EntIndex()
        end

        if (IsValid(self.Camera)) then
            dupeInfo.Camera = self.Camera:EntIndex()
        end

        if (IsValid(self.RTCamera)) then
            dupeInfo.RTCamera = self.RTCamera:EntIndex()
        end

        duplicator.StoreEntityModifier(self, "MALPDupeInfo", dupeInfo)
    end

    function ENT:PostEntityPaste(ply, Ent, CreatedEntities)
    	if (StarGate.WireRD) then StarGate.WireRD.PostEntityPaste(self, ply, Ent, CreatedEntities) end   -- AGP: the Wire links back
        local dupeInfo = Ent.EntityMods.MALPDupeInfo

        if (dupeInfo.MalpWheels) then
            for i = 1, 6 do
                if (dupeInfo.MalpWheels[i]) then
                    self.MalpWheels[i] = CreatedEntities[dupeInfo.MalpWheels[i]]
                    if (self.Look.tracks and IsValid(self.MalpWheels[i])) then self.MalpWheels[i]:SetNoDraw(true) self.MalpWheels[i]:DrawShadow(false) end
                end
            end
        end

        if (dupeInfo.Camera) then
            self:SpawnCamera(CreatedEntities[dupeInfo.Camera], ply)
        end

        if (dupeInfo.CamStand) then
            self:SpawnCamStand(CreatedEntities[dupeInfo.CamStand], ply)
        end

        if (dupeInfo.RTCamera) then
            self:SpawnRTCam(CreatedEntities[dupeInfo.RTCamera], ply)
        end
        self:AGPNameParts()

        if (not IsValid(ply) and game.SinglePlayer()) then
            ply = Entity(1)
        end

        if (IsValid(ply) and ply:GetCount("malp") > 0 or StarGate.NotSpawnable(Ent:GetClass(), ply)) then
            self.Entity:Remove()

            return
        end

        if (IsValid(ply)) then
            self.Owner = ply
            ply:AddCount("malp", self)
        end
    end

    if (StarGate and StarGate.CAP_GmodDuplicator) then
        duplicator.RegisterEntityClass("malp", StarGate.CAP_GmodDuplicator, "Data")
    end
end

if CLIENT then
    if (StarGate == nil or StarGate.MaterialCopy == nil or StarGate.KeyBoard == nil) then return end
    local MAXDIST = 5000
    local KBD = StarGate.KeyBoard:New("MALP")
    --Navigation
    KBD:SetDefaultKey("FWD", StarGate.KeyBoard.BINDS["+forward"] or "W")
    KBD:SetDefaultKey("LEFT", StarGate.KeyBoard.BINDS["+moveleft"] or "A")
    KBD:SetDefaultKey("RIGHT", StarGate.KeyBoard.BINDS["+moveright"] or "D")
    KBD:SetDefaultKey("BACK", StarGate.KeyBoard.BINDS["+back"] or "S")
    KBD:SetDefaultKey("VIEW", "1")
    KBD:SetDefaultKey("CAMUP", "UPARROW")
    KBD:SetDefaultKey("CAMDOWN", "DOWNARROW")
    KBD:SetDefaultKey("CAMLEFT", "LEFTARROW")
    KBD:SetDefaultKey("CAMRIGHT", "RIGHTARROW")
    KBD:SetDefaultKey("RESETCAM", "R")
    KBD:SetDefaultKey("CONTROL", StarGate.KeyBoard.BINDS["+use"] or "E") -- fix: the server checks this key to stop controlling, it was never defined

    function ENT:Draw()
        self:DrawModel()
    end

    function ENT:Initialize()
        self.KBD = self.KBD or KBD:CreateInstance(self)
        self.gravity = 0
        self.habitat = 0
        self.atmosphere = 0
        self.temp = 0
        self.o2 = 0
    end

    local function SetData(um)
        local p = LocalPlayer()
        local ent = um:ReadEntity()
        if (not IsValid(ent)) then return end   -- (far away, not known here yet)
        ent.SignalLost = um:ReadBool()
        ent.gravity = um:ReadFloat()
        ent.habitat = um:ReadShort()
        ent.atmosphere = um:ReadShort()
        ent.temp = um:ReadShort()
        ent.o2 = um:ReadFloat()
    end

    usermessage.Hook("MALPData", SetData)

    -- AGP: the tracks of the film's machine: one model a side whose belt has a sequence "roll" (one lug further along its way); how
    -- far each side went over the ground turns belt, discs and rollers, so turning on the spot runs them against each other
    local TRACK, SIDE, LUG = "models/agp/props/agp_movie_malp_track_", 30, 4.5283
    local ROUND = { disc_front = 11.5, disc_rear = 11.5, end_front = 8.76, end_rear = 8.76, roller_1 = 3.7, roller_2 = 3.1, roller_3 = 3.7 }
    function ENT:AGPTracks()
        if (not self:GetNWBool("AGPTracks", false)) then return end
        self.AGPBelts = self.AGPBelts or {}
        local seen = self:GetForward()
        for i, side in ipairs({ "l", "r" }) do
            local b = self.AGPBelts[i]
            if (not IsValid(b)) then
                b = ClientsideModel(TRACK .. side .. ".mdl", RENDERGROUP_OPAQUE)
                if (not IsValid(b)) then return end
                b:SetPos(self:GetPos()) b:SetAngles(self:GetAngles()) b:SetParent(self)
                b:ResetSequence(b:LookupSequence("roll")) b:SetPlaybackRate(0)
                b:CreateShadow()
                b.way = 0
                self.AGPBelts[i] = b
            end
            local off = self:GetNoDraw() or self:IsDormant()
            if (b:GetNoDraw() ~= off) then b:SetNoDraw(off) end
            local c, m = self:GetColor(), self:GetMaterial()
            if (b:GetMaterial() ~= m) then b:SetMaterial(m) end
            b:SetColor(c) b:SetRenderMode(self:GetRenderMode())
            local cut = self.AGPCut -- (halfway in a gate: cut where the body is)
            if (cut ~= b.cut) then
                b.cut = cut
                b:SetRenderClipPlaneEnabled(cut ~= nil)
                if (cut) then b:SetRenderClipPlane(cut[1], cut[2]) end
            end
            local at = self:LocalToWorld(Vector(0, i == 1 and SIDE or -SIDE, 0))
            local d = b.last and (at - b.last):Dot(seen) or 0
            b.last = at
            if (math.abs(d) > 0.002 and math.abs(d) < 60) then -- (a gate takes it further than that: no turning)
                b.way = b.way + d
                b:SetCycle(b.way / LUG % 1)
                for bone, rad in pairs(ROUND) do
                    local n = b:LookupBone(bone)
                    if (n) then b:ManipulateBoneAngles(n, Angle(math.deg(b.way / rad) % 360, 0, 0)) end
                end
            end
        end
    end

    function ENT:OnRemove()
        for _, b in pairs(self.AGPBelts or {}) do if (IsValid(b)) then b:Remove() end end
        self.AGPBelts = nil
    end

    function ENT:NotifyShouldTransmit(on)
        for _, b in pairs(self.AGPBelts or {}) do if (IsValid(b)) then b:SetNoDraw(not on) b.last = nil end end
    end

    -- halfway in a gate wheels and camera are cut off where the body is (the front wheels came out behind the horizon)
    function ENT:AGPCutParts()
        local cut = self.AGPCut
        if (cut == self.AGPPartsCut) then return end
        self.AGPPartsCut = cut
        for i = 1, 8 do
            local e = self:GetNWEntity("AGPPart" .. i)
            if (IsValid(e)) then
                e:SetRenderClipPlaneEnabled(cut ~= nil)
                if (cut) then e:SetRenderClipPlane(cut[1], cut[2]) end
            end
        end
    end

    function ENT:Think()
        self:AGPTracks()
        self:AGPCutParts()
        local p = LocalPlayer()
        local control = p:GetNetworkedBool("ControllingMALP", false)

        if (control) then
            self.KBD:SetActive(true)
        else
            self.KBD:SetActive(false)
        end
    end

    --[[ The following is taken from MadJawa's malp code,
but edited to work with mine. It is not a complete copy and paste
but most credit should go to Madjawa
]]
    --
    --################# Renders the fullscreen MALP view @MadJawa, RononDex
    local mat = StarGate.MaterialCopy("MalpBlur", "pp/blurscreen")

    local TEXTURES = {
        Overlay = surface.GetTextureID("VGUI/malp/malpoverlay"),
        Input = surface.GetTextureID("VGUI/malp/malpoverlayinput"),
        Square = surface.GetTextureID("VGUI/malp/malpoverlaysquare"),
        Dots = surface.GetTextureID("VGUI/malp/malpoverlaydots"),
        Signal = {surface.GetTextureID("VGUI/malp/malpoverlaysignal0"), surface.GetTextureID("VGUI/malp/malpoverlaysignal1")}
    }

    local FONT = "MALP_Font"

    local fnt = {
        font = "Roboto", -- fix: was "Old Republic" (Star Wars font, never bundled, so it always fell back anyway); Roboto ships with GMod
        size = math.ceil(0.023 * ScrH() + 3.85),
        weight = 500,
        antialias = true,
        additive = true
    }

    fnt.extended = true surface.CreateFont(FONT, fnt)

    local function RenderMALPHud()
        if (not IsValid(LocalPlayer())) then return end
        local p = LocalPlayer()
        local malp = p:GetNWEntity("MALP")
        local pos = p:GetPos()
        local time = CurTime()
        local w, h = ScrW(), ScrH()
        local fpv = p:GetNWBool("FirstPerson")

        if (fpv) then
            if (IsValid(malp)) then
                local dist = (pos - malp:GetPos()):Length()
                -- this is the distance at which we start losing the signal
                local badDist = 5000 - 350

                if (dist > badDist) then
                    if (malp.SignalLost) then
                        -- FIXME: make a better effect (tv static or something)
                        local n = dist - badDist

                        if (malp.SignalLost) then
                            n = badDist
                        end

                        mat:SetFloat("$blur", (n / 20) * (math.sin(time) + 3))
                        render.UpdateScreenEffectTexture()
                        surface.SetMaterial(mat)
                        surface.SetDrawColor(255, 255, 255, 255)
                        surface.DrawTexturedRect(0, 0, w, h)
                        surface.SetDrawColor(0, 0, 0, math.Clamp(n * 3 / 4, 0, 255))
                        surface.DrawRect(-1, -1, w + 1, h + 1)
                    end
                end

                -- drawing various MALP HUD parts
                surface.SetDrawColor(255, 255, 255, 255)
                surface.SetTexture(TEXTURES.Overlay)
                surface.DrawTexturedRect(0, 0, w, h)
                -- multiplicator used to scale the MALP HUD to all resolutions
                local widthMul, heightMul = w / 1280, h / 1024
                local width, height = 512 * widthMul, 256 * heightMul
                surface.SetDrawColor(255, 255, 255, math.abs(math.sin(3 * time) * 255))
                surface.SetTexture(TEXTURES.Input)
                surface.DrawTexturedRect(0, h - height, width, height)
                surface.SetDrawColor(255, 255, 255, math.Clamp(4 * math.sin(2 * time) * 255, 0, 255))
                surface.SetTexture(TEXTURES.Square)
                surface.DrawTexturedRect(0, h - height, width, height)
                surface.SetDrawColor(255, 255, 255, 255)
                surface.SetTexture(TEXTURES.Dots)
                surface.DrawTexturedRect(0, h - height, width, height)
                local alpha, signal = 255, 2

                if (dist > MAXDIST or malp.SignalLost) then
                    if (malp.SignalLost) then
                        alpha = math.abs(math.sin(2 * time) * 255)
                        signal = 1
                    end
                end

                -- drawing Signal Lost or Uplinked depending on the distance
                surface.SetDrawColor(255, 255, 255, alpha)
                surface.SetTexture(TEXTURES.Signal[signal])
                surface.DrawTexturedRect(w / 2 - (512 * widthMul / 2), h - (128 * heightMul), 512 * widthMul, 128 * heightMul)
                -- If SB isn't installed, it'll show default values. I think it's better than having nothing in the corner
                local habitable = malp.habitat
                local mgravity = math.Round(malp.gravity, 2)
                local pressure = malp.atmosphere
                local temperature = malp.temp

                if (habitable == 1) then
                    habitable = AGP.L("agp_ship_yes", "Yes")
                else
                    habitable = AGP.L("agp_ship_no", "No")
                end

                if (pressure == 1) then
                    pressure = AGP.L("agp_ship_yes", "Yes")
                else
                    pressure = AGP.L("agp_ship_no", "No")
                end

                pressure = pressure .. " (" .. math.Round(malp.o2, 2) .. "% O2)"

                -- too far: don't show the information
                if (dist > MAXDIST or malp.SignalLost) then
                    -- Too far away and no active gate connecting the signals
                    if (malp.SignalLost) then
                        habitable = "-"
                        mgravity = "-"
                        pressure = "-"
                        temperature = "-"
                    end
                end

                draw.SimpleText(AGP.L("agp_ui_habitable", "Habitable:") .. " " .. habitable, FONT, 955 * widthMul, 862 * heightMul, color_white)
                draw.SimpleText(AGP.L("agp_ui_gravity", "Gravity:") .. " " .. mgravity .. " G", FONT, 955 * widthMul, 891 * heightMul, color_white)
                draw.SimpleText(AGP.L("agp_ui_atmosphere", "Atmosphere:") .. " " .. pressure, FONT, 955 * widthMul, 920 * heightMul, color_white)
                draw.SimpleText(AGP.L("agp_ui_temperature", "Temperature:") .. " " .. temperature .. " K", FONT, 955 * widthMul, 949 * heightMul, color_white)
            end
        end
    end

    hook.Add("HUDPaint", "RenderMALPHud", RenderMALPHud)
end