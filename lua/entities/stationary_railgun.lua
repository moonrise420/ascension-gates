--[[
	Stargate Railgun
	Copyright (C) 2010 Madman07
]]
--
if (StarGate ~= nil and StarGate.LifeSupportAndWire ~= nil) then
    StarGate.LifeSupportAndWire(ENT)
end

ENT.Type = "anim"
ENT.Base = "base_anim"
ENT.PrintName = "Stationary Railgun"
ENT.WireDebugName = "Stationary Railgun"
ENT.Author = "Madman07, Rafael De Jongh"
ENT.Instructions = "Kill the Wraith!"
ENT.Contact = "madman097@gmail.com"
ENT.Category = "Ascension Gates: Weapons"
if (SGLanguage!=nil and SGLanguage.GetMessage!=nil) then
ENT.Category = SGLanguage.GetMessage("entity_weapon_cat");
end
list.Set("CAP.Entity", ENT.PrintName, ENT)
ENT.RenderGroup = RENDERGROUP_BOTH
ENT.AutomaticFrameAdvance = true

if SERVER then
    if (StarGate == nil or StarGate.CheckModule == nil or not StarGate.CheckModule("entweapon")) then return end
    AddCSLuaFile()

    ENT.Sounds = {
        Shoot = Sound("weapons/railgun_shoot.wav")
    }

    -----------------------------------INITIALISE----------------------------------
    function ENT:Initialize()
        self.Entity:SetModel("models/Madman07/railgun/stand.mdl")
        self.Entity:SetName("Stationary Railgun")
        self.Entity:PhysicsInit(SOLID_VPHYSICS)
        self.Entity:SetMoveType(MOVETYPE_VPHYSICS)
        self.Entity:SetSolid(SOLID_VPHYSICS)
        self.Entity:SetUseType(SIMPLE_USE)
        self.Entity:StartMotionController()
        self:CreateWireInputs("Fire [NORMAL]", "Active [NORMAL]", "Reload [NORMAL]", "Vector [VECTOR]", "Entity [ENTITY]")
        self:CreateWireOutputs("Ammo")
        self.Driver = NULL
        self.Pitch = 15
        self.Yaw = 0
        self.Control = 0
        self.Active = false
        self.Pressed = false
        self.CanFire = true
        self.CannPhys = {}
        self.Bullets = 1000
        self.Reloadb = false
        self.weps = {}
        self.WireActive = nil
        self.WireShoot = nil
        self.WireReload = nil
        self.WireEnt = nil
        self:SetNetworkedEntity("Cann", self.Cann)
        self:SetNWEntity("Turn", self.Turn)

        -- the base is frozen when spawned; it must stay awake or PhysicsUpdate (aiming, Wire control) never runs
        local phys = self:GetPhysicsObject()
        if IsValid(phys) then phys:Wake() end
        self:SetNWEntity("Stand", self.Stand)
    end

    -----------------------------------SPAWN----------------------------------
    function ENT:SpawnFunction(ply, tr)
        if (not tr.Hit) then return end
        local PropLimit = GetConVar("CAP_statrail_max"):GetInt()

        if (ply:GetCount("CAP_statrail") + 1 > PropLimit) then
            ply:SendLua("GAMEMODE:AddNotify(SGLanguage.GetMessage(\"entity_limit_stat_rail\"), NOTIFY_ERROR, 5); surface.PlaySound( \"buttons/button2.wav\" )")

            return
        end

        local ang = ply:GetAimVector():Angle()
        ang.p = 0
        ang.r = 0
        ang.y = ang.y % 360
        local ent = ents.Create("stationary_railgun")
        ent:SetPos(tr.HitPos)
        ent:SetAngles(ang)
        ent:Spawn()
        ent:Activate()
        ent.Stand = ent
        local phys = ent.Stand:GetPhysicsObject()

        if IsValid(phys) then
            phys:EnableMotion(false)
        end

        ent.Turn, ent.Cann = ent:SpawnRest(ply)
        ent.Owner = ply
        ply:AddCount("CAP_statrail", ent)

        return ent
    end

    function ENT:SpawnRest(p)
        local pos = self.Entity:GetPos()
        local ang = self.Entity:GetAngles()
        local ent1 = ents.Create("prop_physics")
        util.PrecacheModel("models/Madman07/railgun/turn.mdl")
        ent1:SetModel("models/Madman07/railgun/turn.mdl")
        ent1:SetPos(pos)
        ent1:SetAngles(ang)
        ent1:Spawn()
        ent1:Activate()

        if CPPI and IsValid(p) and ent1.CPPISetOwner then
            ent1:CPPISetOwner(p)
        end

        local data = ent1:GetAttachment(ent1:LookupAttachment("Ball"))

        if (not (data and data.Pos)) then
            self:OnRemove()

            return
        end

        local ent2 = ents.Create("prop_physics")
        util.PrecacheModel("models/Madman07/railgun/cann.mdl")
        ent2:SetModel("models/Madman07/railgun/cann.mdl")
        ent2:SetPos(data.Pos + ent1:GetRight() * 10.25)
        ent2:SetAngles(ang + Angle(25, 0, 0))
        ent2:Spawn()
        ent2:Activate()

        if CPPI and IsValid(p) and ent2.CPPISetOwner then
            ent2:CPPISetOwner(p)
        end

        local ballpos = ent1:WorldToLocal(data.Pos)
        -- AGP: the hinge in the turntable's frame and the muzzle in the barrel's frame, measured once here: on the server
        -- the attachments of a part that is moved by SetPos (a SpaceGrid ship's rider) stay where they were (60+ units
        -- behind in flight). PlaceParts and the shooting take them from here.
        self.BallLocal = ballpos
        local fire = ent2:GetAttachment(ent2:LookupAttachment("FIRE"))
        if (fire and fire.Pos) then self.FireLocal = ent2:WorldToLocal(fire.Pos) end
        constraint.NoCollide(self.Entity, ent1, 0, 0)
        constraint.NoCollide(ent1, ent2, 0, 0)
        constraint.NoCollide(self.Entity, ent2, 0, 0)
        constraint.Ballsocket(ent1, self.Entity, 0, 0, Vector(0, 0, 20), 0, 0, 1)
        constraint.Ballsocket(ent1, self.Entity, 0, 0, Vector(0, 0, 0), 0, 0, 1)
        constraint.Ballsocket(ent2, ent1, 0, 0, ballpos + Vector(0, 20, 0), 0, 0, 1)
        constraint.Ballsocket(ent2, ent1, 0, 0, ballpos + Vector(0, -20, 0), 0, 0, 1)

        return ent1, ent2
    end

    -----------------------------------DIFFERENT CRAP----------------------------------
    function ENT:UpdateTransmitState()
        return TRANSMIT_ALWAYS
    end

    function ENT:OnRemove()
        if (self.Active and IsValid(self.Driver)) then
            self.Entity:Exit()
        end

        if IsValid(self.Stand) then
            self.Stand:Remove()
        end

        if IsValid(self.Turn) then
            self.Turn:Remove()
        end

        if IsValid(self.Cann) then
            self.Cann:Remove()
        end
    end

    function ENT:TriggerInput(variable, value)
        if (variable == "Vector") then
            self.WireVec = value
        elseif (variable == "Entity") then
            self.WireEnt = value
        elseif (variable == "Fire") then
            self.WireShoot = value
        elseif (variable == "Reload") then
            self.WireReload = value
        elseif (variable == "Active") then
            self.WireActive = value
        end
    end

    -----------------------------------THINK----------------------------------
    -- AGP: its parts ride together on a SpaceGrid ship, whichever of them is welded on (sg_turret_base the same)
    local function rideAlong(e)
        local s = e.AGPRideOf or e
        local list = {}
        for _, x in ipairs({ s, s.Stand or NULL, s.Turn or NULL, s.Cann or NULL }) do if IsValid(x) then list[#list + 1] = x end end
        return list
    end

    function ENT:Think(ply)
        for _, x in ipairs({ self, self.Stand or NULL, self.Turn or NULL, self.Cann or NULL }) do
            if IsValid(x) and not x.SGRideAlong then x.AGPRideOf = self x.SGRideAlong = rideAlong end
        end
        if (not IsValid(self.Turn) or not IsValid(self.Cann)) then
            self.Entity:OnRemove()

            return
        end

        self:SetNWEntity("Turn", self.Turn)

        if (self.Active and IsValid(self.Driver)) then
            if (self.Driver:KeyDown(IN_USE) and not self.Pressed) then
                self.Entity:Exit()

                return
            end

            if (self.Driver:KeyDown(IN_RELOAD) and (self.Bullets == 0)) then
                self.Reloadb = true
                self.CanFire = false
            end
        else
            if (self.WireActive == 1) then
                if ((self.WireReload == 1) and (self.Bullets == 0)) then
                    self.Reloadb = true
                end

                self.WireReload = nil
            end
        end

        if self.Reloadb then
            self.Bullets = self.Bullets + 25

            if (self.Bullets > 1000) then
                self.Bullets = 1000
                self.Reloadb = false
                self.CanFire = true
            end
        end

        if (self.Pressed) then
            timer.Simple(1, function()
                self.Pressed = false
            end)
        end
    end

    -----------------------------------PHYSIC----------------------------------
    -- AGP: turntable and barrel put on their places about their own axes - the turntable turns about the stand's up
    -- axis, the barrel about its hinge on the turntable. Used while the barrel is frozen (a SpaceGrid ship's rider, or
    -- frozen by hand): the axes (ballsockets) cannot hold frozen parts, and the shadow control turned the barrel about its
    -- mass centre, 53 units from its hinge - it slid off the turntable (4.6 units in ptrail's flight).
    function ENT:PlaceParts(cannAng)
        local st, tn, cn = self.Stand, self.Turn, self.Cann
        if not (IsValid(st) and IsValid(tn) and IsValid(cn)) then return end
        -- (a pasted gun: the hinge from the barrel, which sits 10.25 beside it on its pitch axis - SpawnRest)
        self.BallLocal = self.BallLocal or tn:WorldToLocal(cn:LocalToWorld(Vector(0, 10.25, 0)))
        local turnPos, turnAng = st:GetPos(), st:LocalToWorldAngles(Angle(0, self.Yaw, 0))
        local hinge = LocalToWorld(self.BallLocal, angle_zero, turnPos, turnAng)
        tn:SetPos(turnPos)
        tn:SetAngles(turnAng)
        cn:SetAngles(cannAng)
        cn:SetPos(hinge + cannAng:Right() * 10.25)
    end

    function ENT:PhysicsUpdate(phys, deltatime)
        if (not IsValid(self.Cann)) then return end
        if (not self.FireLocal) then
            local data = self.Cann:GetAttachment(self.Cann:LookupAttachment("FIRE"))
            if (not (data and data.Pos)) then return end
            self.FireLocal = self.Cann:WorldToLocal(data.Pos)
        end
        self.ShootPos = self.Cann:LocalToWorld(self.FireLocal) - self.Cann:GetForward() * 5

        if (self.Active and IsValid(self.Driver)) then
            if (self.Control == 1) then
                -- (AGP: the aim in the stand's own frame - a world angle minus the stand's was only right on a level stand)
                local ang = self.Stand:WorldToLocalAngles(self.Driver:GetAimVector():Angle())
                local c = -1 * math.NormalizeAngle(ang.Pitch)
                local d = math.NormalizeAngle(ang.Yaw)
                local e = math.ApproachAngle(self.Pitch, c, 0.5)
                local f = math.ApproachAngle(self.Yaw, d, 0.5)
                self.Pitch = math.Clamp(e, 15, 85)
                self.Yaw = math.Clamp(f, -160, 160)

                if (self.Driver:KeyDown(IN_ATTACK) and self.CanFire) then
                    self.Entity:Shoot()
                end
            else
                if self.Driver:KeyDown(IN_MOVELEFT) then
                    self.Yaw = math.Approach(self.Yaw, 90, 0.5)
                end

                if self.Driver:KeyDown(IN_MOVERIGHT) then
                    self.Yaw = math.Approach(self.Yaw, -90, 0.5)
                end

                if self.Driver:KeyDown(IN_FORWARD) then
                    self.Pitch = math.Approach(self.Pitch, 85, 0.5)
                end

                if self.Driver:KeyDown(IN_BACK) then
                    self.Pitch = math.Approach(self.Pitch, 15, 0.5)
                end

                if (self.Driver:KeyDown(IN_JUMP) and self.CanFire) then
                    self.Entity:Shoot()
                end
            end
        else
            if (self.WireActive == 1) then
                local TargetPos = nil

                if ((self.WireShoot == 1) and self.CanFire) then
                    self.Entity:Shoot()
                end

                if (self.WireEnt and self.WireEnt:IsValid()) then
                    TargetPos = self.WireEnt:LocalToWorld(self.WireEnt:OBBCenter())
                elseif (self.WireVec) then
                    TargetPos = self.WireVec
                end

                if (TargetPos) then
                    local ShootAngle = self.Stand:WorldToLocalAngles((TargetPos - self.ShootPos):Angle())
                    local a = -1 * math.NormalizeAngle(ShootAngle.Pitch)
                    local b = math.NormalizeAngle(ShootAngle.Yaw + 180)
                    local c = math.ApproachAngle(self.Pitch, a, 0.5)
                    local d = math.ApproachAngle(self.Yaw, b, 0.5)
                    self.Pitch = math.Clamp(c, 15, 85)
                    self.Yaw = math.Clamp(d, -160, 160)
                end
            end
        end

        if (IsValid(self.Cann) and IsValid(self.Cann:GetPhysicsObject())) then
            local Cannon = self.Cann:GetPhysicsObject()
            -- AGP: the barrel's angles in the stand's own frame. Stand angles + Angle(pitch, yaw, 0) was only right on a level
            -- stand: on a ship that pitched and rolled the barrel turned away from its aim by itself (ptrail).
            local cannAng = self.Stand:LocalToWorldAngles(Angle(self.Pitch, self.Yaw, 0))
            -- (the wake also keeps this gun's PhysicsUpdate running while all its parts are frozen)
            Cannon:Wake()
            if (not Cannon:IsMotionEnabled()) then
                self:PlaceParts(cannAng)
                return
            end

            self.CannPhys = {
                secondstoarrive = 0.2,
                angle = cannAng,
                maxangular = 1000000,
                maxangulardamp = 100000000,
                dampfactor = 0.8,
                deltatime = deltatime
            }

            Cannon:ComputeShadowControl(self.CannPhys)
        end
    end

    -----------------------------------USE, ENTER, EXIT----------------------------------
    function ENT:Use(ply, caller)
        if (not self.Active and not IsValid(self.Driver) and not self.Pressed) then
            self.Entity:Enter(ply)
        end
    end

    function ENT:Enter(ply)
        self:SetNWEntity("Cann", self.Cann)
        self:SetNWEntity("Turn", self.Turn)
        self:SetNWEntity("Stand", self.Stand)
        self.Active = true
        ply:SetNetworkedEntity("ScriptedVehicle", self)
        ply:SetViewEntity(self)
        -- Garry broke this function
        ply:SetMoveType(MOVETYPE_OBSERVER)
        ply:DrawViewModel(false)
        ply:DrawWorldModel(false)
        ply:Spectate(OBS_MODE_CHASE)

        for k, v in pairs(ply:GetWeapons()) do
            table.insert(self.weps, v:GetClass())
        end

        ply:StripWeapons()
        self.Control = 0
        self.Driver = ply
        ply:SetNWBool("InRailgun", true)
        self.Pressed = true
    end

    function ENT:Exit()
        self.Active = false
        self.Driver:UnSpectate()
        self.Driver:DrawViewModel(true)
        self.Driver:DrawWorldModel(true)
        self.Driver:SetMoveType(MOVETYPE_VPHYSICS)
        -- AGP: the same life goes on (Mimetisor disguise, armour and ammo stay), not a new one: AGP.ShipRespawnPilot
        if (AGP and AGP.ShipRespawnPilot) then AGP.ShipRespawnPilot(self.Driver) else self.Driver:Spawn() end

        for k, v in pairs(self.weps) do
            self.Driver:Give(tostring(v))
        end

        self.Driver:SetPos(self.Stand:GetPos() - self.Stand:GetForward() * 100 - self.Stand:GetRight() * 100)
        self.Driver:SetParent()
        self.Driver:SetNetworkedEntity("ScriptedVehicle", NULL)
        self.Driver:SetViewEntity(NULL)
        -- Garry broke this function
        self.Driver:SetNWBool("InRailgun", false)
        self.Driver = NULL
        self.Pressed = true
    end

    --####### Spawn the ragdoll @RononDex
    function ENT:SpawnRagdoll()
        if (IsValid(self)) then
            local b = self.Turn:GetAttachment(self.Turn:LookupAttachment("pelvis"))
            if (not (b and b.Pos)) then return end
            local e = ents.Create("prop_ragdoll")
            e:SetModel(self.Driver:GetModel())
            e:SetPos(b.Pos)
            e:SetAngles(self.Turn:GetAngles() + Angle(0, 180, 0))
            e:Spawn()
            e:Activate()
            e:SetParent(self)
            e:GetPhysicsObject():EnableMotion(false)
            constraint.NoCollide(self.Turn, e, 0, 0)
            constraint.NoCollide(self.Cann, e, 0, 0)
            constraint.NoCollide(self.Stand, e, 0, 0)
            constraint.Weld(e, self.Turn, 0, 0, 0, true)
            self.Ragdoll = e
            self:RagdollPose()
        end
    end

    --############## This is what puts the ragdoll into the right pose @RononDex
    function ENT:RagdollPose()
        local a = self.Turn:GetAttachment(self.Turn:LookupAttachment("head"))
        if (not (a and a.Pos)) then return end
        local head = self.Ragdoll:GetPhysicsObjectNum(10)
        head:SetPos(a.Pos)
        local b = self.Turn:GetAttachment(self.Turn:LookupAttachment("pelvis"))
        if (not (b and b.Pos)) then return end
        local pelvis = self.Ragdoll:GetPhysicsObjectNum(0)
        pelvis:SetPos(b.Pos)
        local c = self.Turn:GetAttachment(self.Turn:LookupAttachment("chest"))
        if (not (c and c.Pos)) then return end
        local chest = self.Ragdoll:GetPhysicsObjectNum(1)
        chest:SetPos(c.Pos)
        local d = self.Turn:GetAttachment(self.Turn:LookupAttachment("lefthand"))
        if (not (d and d.Pos)) then return end
        local lefthand = self.Ragdoll:GetPhysicsObjectNum(5)
        lefthand:SetPos(d.Pos)
        local e = self.Turn:GetAttachment(self.Turn:LookupAttachment("righthand"))
        if (not (e and e.Pos)) then return end
        local righthand = self.Ragdoll:GetPhysicsObjectNum(7)
        righthand:SetPos(e.Pos)
        local f = self.Turn:GetAttachment(self.Turn:LookupAttachment("leftfoot"))
        if (not (f and f.Pos)) then return end
        local leftfoot = self.Ragdoll:GetPhysicsObjectNum(13)
        leftfoot:SetPos(f.Pos)
        local g = self.Turn:GetAttachment(self.Turn:LookupAttachment("rightfoot"))
        if (not (g and g.Pos)) then return end
        local rightfoot = self.Ragdoll:GetPhysicsObjectNum(14)
        rightfoot:SetPos(g.Pos)
    end

    -----------------------------------SHOOT----------------------------------
    function ENT:Shoot()
        self.CanFire = false
        self.StargateTrace = StarGate.Trace:New(self.ShootPos, self.ShootPos - self.Cann:GetForward() * 10 ^ 14)
        local mat = self.StargateTrace.MatType
        local smoke = 1

        if (self.StargateTrace.HitSky or (mat == MAT_FLESH) or (mat == MAT_METAL) or (mat == MAT_GLASS)) then
            smoke = 0
        end

        local fx = EffectData()
        fx:SetStart(self.ShootPos)
        fx:SetOrigin(self.StargateTrace.HitPos)
        fx:SetMagnitude(smoke)
        fx:SetRadius(2)
        util.Effect("Bullet_tracer", fx)
        local effectdata = EffectData()
        effectdata:SetOrigin(self.ShootPos)
        effectdata:SetAngles(self.Cann:GetAngles())
        effectdata:SetScale(2)
        util.Effect("MuzzleEffect", effectdata)
        local damage = StarGate.CFG:Get("stationary_railgun", "damage", 10)
        local bullet = {}
        bullet.Src = self.ShootPos
        bullet.Attacker = self.Entity
        bullet.Dir = -1 * self.Cann:GetForward()
        bullet.Spread = Vector(0.01, 0.01, 0)
        bullet.Num = 1
        bullet.Damage = damage
        bullet.Force = damage
        bullet.Tracer = 0
        self.Cann:FireBullets(bullet)
        self.Bullets = self.Bullets - 1
        self:EmitSound(self.Sounds.Shoot, 100, math.random(98, 102))
        util.ScreenShake(self.ShootPos, 2, 2.5, 0.5, 800)
        local rand = math.random(4, 10) / 100

        timer.Simple(rand, function()
            self.CanFire = true
        end)

        Wire_TriggerOutput(self.Entity, "Ammo", self.Bullets)
        self.Entity:SetNWInt("ammo", self.Bullets)
    end

    -----------------------------------DUPE INFO----------------------------------
    function ENT:PreEntityCopy()
        local dupeInfo = {}

        if IsValid(self.Stand) then
            dupeInfo.StandID = self.Stand:EntIndex()
        end

        if IsValid(self.Turn) then
            dupeInfo.TurnID = self.Turn:EntIndex()
        end

        if IsValid(self.Cann) then
            dupeInfo.CannID = self.Cann:EntIndex()
        end

        duplicator.StoreEntityModifier(self, "StatRailDupeInfo", dupeInfo)
        StarGate.WireRD.PreEntityCopy(self)
    end

    duplicator.RegisterEntityModifier("StatRailDupeInfo", function() end)

    function ENT:PostEntityPaste(ply, Ent, CreatedEntities)
        if (StarGate.NotSpawnable(Ent:GetClass(), ply)) then
            self.Entity:Remove()

            return
        end

        local dupeInfo = Ent.EntityMods.StatRailDupeInfo

        if (IsValid(ply)) then
            local PropLimit = GetConVar("CAP_statrail_max"):GetInt()

            if (ply:GetCount("CAP_statrail") + 1 > PropLimit) then
                ply:SendLua("GAMEMODE:AddNotify(SGLanguage.GetMessage(\"entity_limit_stat_rail\"), NOTIFY_ERROR, 5); surface.PlaySound( \"buttons/button2.wav\" )")
                self.Entity:Remove()

                return
            end
        end

        if dupeInfo.StandID then
            self.Stand = CreatedEntities[dupeInfo.StandID]
        end

        if dupeInfo.TurnID then
            self.Turn = CreatedEntities[dupeInfo.TurnID]
        end

        if dupeInfo.CannID then
            self.Cann = CreatedEntities[dupeInfo.CannID]
        end

        self.BallLocal, self.FireLocal = nil, nil   -- (measured anew from the pasted parts: PlaceParts, PhysicsUpdate)

        self.Driver = NULL
        self.Pitch = 15
        self.Yaw = 0
        self.Control = 0
        self.Active = false
        self.Pressed = false
        self.CanFire = true
        self.CannPhys = {}
        self.Bullets = 1000
        self.Reloadb = false
        self.weps = {}

        if (IsValid(ply)) then
            ply:AddCount("CAP_statrail", self.Entity)
        end

        StarGate.WireRD.PostEntityPaste(self, ply, Ent, CreatedEntities)
    end

    if (StarGate and StarGate.CAP_GmodDuplicator) then
        duplicator.RegisterEntityClass("stationary_railgun", StarGate.CAP_GmodDuplicator, "Data")
    end
end

if CLIENT then
    ENT.RenderGroup = RENDERGROUP_BOTH

    local font = {
        font = "AGP Segment",
        size = ScreenScale(20),
        weight = 400,
        antialias = true,
        additive = false
    }

    font.extended = true surface.CreateFont("Digital", font)

    function ENT:Initialize()
        LocalPlayer().GUp = 150
        LocalPlayer().GForw = 150
        LocalPlayer().View = 0
        self.Ammo = 1000
    end

    function ENT:Draw()
        self.Entity:DrawModel()

        if IsValid(self.Turn) then
            local data = self.Turn:GetAttachment(self.Turn:LookupAttachment("ScreenCenter"))
            if not (data and data.Pos and data.Ang) then return end
            local _, scr = LocalToWorld(vector_origin, Angle(0, 90, 90), data.Pos, data.Ang)   -- (flat on its screen also on a tilted stand)
            cam.Start3D2D(data.Pos, scr, 0.05)
            surface.SetDrawColor(0, 0, 0, 255)
            draw.SimpleText(tostring(self.Ammo), "Digital", 0, 0, col, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            cam.End3D2D()
        end
    end

    function ENT:Think()
        if not IsValid(self.Stand) then
            self.Stand = self:GetNetworkedEntity("Stand")
        end

        if not IsValid(self.Turn) then
            self.Turn = self:GetNWEntity("Turn")
        end

        if not IsValid(self.Cann) then
            self.Cann = self:GetNWEntity("Cann")
        end

        self.Ammo = self.Entity:GetNWInt("ammo", 1000)
    end

    local function crosshair()
        if LocalPlayer():GetNWBool("InRailgun") then
            local x = ScrW() / 2
            local y = ScrH() / 2
            local gap = 5
            local length = gap + 5
            surface.SetDrawColor(255, 255, 255, 255)
            surface.DrawLine(x - length, y, x - gap, y)
            surface.DrawLine(x + length, y, x + gap, y)
            surface.DrawLine(x, y - length, x, y - gap)
            surface.DrawLine(x, y + length, x, y + gap)
        end
    end

    hook.Add("HUDPaint", "AGP.StatRailCrosshair", crosshair)

    function StatRailGCalcView(Player, Origin, Angles, FieldOfView)
        local view = {}
        local p = LocalPlayer()
        local self = p:GetNetworkedEntity("ScriptedVehicle", NULL)

        if (self and self:IsValid() and self:GetClass() == "stationary_railgun") then
            if not IsValid(self.Cann) then return end
            if not IsValid(self.Turn) then return end
            if not IsValid(self.Stand) then return end
            local ang = self.Cann:GetAngles()
            local data = self.Turn:GetAttachment(self.Turn:LookupAttachment("head"))

            if (not (data and data.Pos)) then
                data = { Pos = self.Stand:GetPos() + self.Stand:GetUp() * 500 }
            end

            view.origin = data.Pos + Vector(0, 0, 10)
            view.angles = (-ang:Forward()):AngleEx(ang:Up())   -- (the barrel points along its back; leaning with a tilted ship, not against it)

            return view
        end
    end

    hook.Add("CalcView", "StatRailGCalcView", StatRailGCalcView)
end