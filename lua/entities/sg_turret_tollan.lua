--[[
	Tollan Ion Cannon
	Copyright (C) 2010 Madman07
]]
--
if (StarGate ~= nil and StarGate.LifeSupportAndWire ~= nil) then
    StarGate.LifeSupportAndWire(ENT)
end

ENT.Type = "anim"
ENT.Base = "sg_turret_base"
ENT.PrintName = "Ion Cannon"
ENT.Author = "Madman07, Rafael De Jongh"
ENT.Instructions = "Kill the Goa'uld!"
ENT.Contact = "madman097@gmail.com"
ENT.Category = "Ascension Gates: Weapons"
if (SGLanguage!=nil and SGLanguage.GetMessage!=nil) then
ENT.Category = SGLanguage.GetMessage("entity_weapon_cat");
end
ENT.WireDebugName = ENT.PrintName
list.Set("CAP.Entity", ENT.PrintName, ENT)

if SERVER then
    if (StarGate == nil or StarGate.CheckModule == nil or not StarGate.CheckModule("entweapon")) then return end
    AddCSLuaFile()

    ENT.Sounds = {
        Shoot = Sound("weapons/tollana_fire.wav"),
        Move = Sound("vehicles/tank_turret_loop1.wav")
    }

    ENT.SoundDur = 0.2
    ENT.BaseModel = "models/Iziraider/ioncannon/ioncannon_stand.mdl"
    ENT.TurnModel = "models/Iziraider/ioncannon/ioncannon_turn.mdl"
    ENT.BarrelModel = "models/Iziraider/ioncannon/ioncannon_cann.mdl"
    ENT.BarrelPos = Vector(0, 0, 125)
    ENT.TurnPos = Vector(0, 0, 22.5)
    ENT.DownClamp = -60
    ENT.UpClamp = 0
    ENT.Speed = 0.25
    ENT.energy_drain = 4000
    ENT.energy_setup = 8000
    ENT.Pitch = 0

    -----------------------------------SPAWN----------------------------------
    function ENT:Initialize()
        self.Entity:SetName(self.PrintName)
        self.Entity:SetModel(self.BaseModel)
        self.Entity:PhysicsInit(SOLID_VPHYSICS)
        self.Entity:SetMoveType(MOVETYPE_VPHYSICS)
        self.Entity:SetSolid(SOLID_VPHYSICS)
        self.Entity:StartMotionController()

        if (WireAddon) then
            self.Inputs = WireLib.CreateInputs(self.Entity, {"Fire [NORMAL]", "Active [NORMAL]", "Vector [VECTOR]", "Entity [ENTITY]"})
        end

        self.Yaw = 0
        self.Pitch = -25
        self.APC = NULL
        self.APCply = NULL
        self.WireActive = nil
        self.WireShoot = nil
        self.WireEnt = nil
        self.Target = Vector(1, 1, 1)
        self:AddResource("energy", self.energy_setup)
        self.ShootingCann = 1
        self.CanFire = true
        self.SoundTime = CurTime() + self.SoundDur
        self.Stand = self.Entity
        self.EntHealth = 3500
        self.MaxHealth = self.EntHealth
        -- AGP: "Health" output (HealthRepair already wrote it, but the port did not exist); the parts update it on damage
        self:CreateWireOutputs("Health")
        self:SetWire("Health", self.EntHealth)
        local phys = self.Stand:GetPhysicsObject()

        if IsValid(phys) then
            phys:EnableMotion(false)
            phys:SetMass(5000)
        end
    end

    function ENT:SpawnFunction(ply, tr)
        if (not tr.Hit) then return end
        local PropLimit = GetConVar("CAP_ioncannon_max"):GetInt()

        if (ply:GetCount("CAP_ioncannon") + 1 > PropLimit) then
            ply:SendLua("GAMEMODE:AddNotify(SGLanguage.GetMessage(\"entity_limit_toll_ion\"), NOTIFY_ERROR, 5); surface.PlaySound( \"buttons/button2.wav\" )")

            return
        end

        local ang = ply:GetAimVector():Angle()
        ang.p = 0
        ang.r = 0
        ang.y = ang.y % 360
        local ent = ents.Create("sg_turret_tollan")
        ent:SetPos(tr.HitPos)
        ent:SetAngles(ang)
        ent:Spawn()
        ent:Activate()
        ply:AddCount("CAP_ioncannon", ent)
        ent:SpawnRest(ply)
        ent.Duped = true

        return ent
    end

    function ENT:PreEntityCopy()
        local dupeInfo = {}

        if IsValid(self.Entity) then
            dupeInfo.EntID = self.Entity:EntIndex()
        end

        if IsValid(self.Turn) then
            dupeInfo.Turn = self.Turn:EntIndex()
        end

        if IsValid(self.Cann) then
            dupeInfo.Cann = self.Cann:EntIndex()
        end

        duplicator.StoreEntityModifier(self, "SGTurrBaseDupe", dupeInfo)
        StarGate.WireRD.PreEntityCopy(self)
    end

    function ENT:PostEntityPaste(ply, Ent, CreatedEntities)
        local dupeInfo = Ent.EntityMods["SGTurrBaseDupe"] or {}

        if dupeInfo.Turn then
            self.Turn = CreatedEntities[dupeInfo.Turn]
            self.Turn.Parent = self.Entity
        end

        if dupeInfo.Cann then
            self.Cann = CreatedEntities[dupeInfo.Cann]
            self.Cann.Parent = self.Entity
        end

        if dupeInfo.EntID then
            self.Entity = CreatedEntities[dupeInfo.EntID]
        end

        self.Stand = self.Entity

        if (StarGate.NotSpawnable(Ent:GetClass(), ply)) then
            self.Entity:Remove()

            return
        end

        if (IsValid(ply)) then
            local PropLimit = GetConVar("CAP_ioncannon_max"):GetInt()

            if (ply:GetCount("CAP_ioncannon") + 1 > PropLimit) then
                ply:SendLua("GAMEMODE:AddNotify(SGLanguage.GetMessage(\"entity_limit_toll_ion\"), NOTIFY_ERROR, 5); surface.PlaySound( \"buttons/button2.wav\" )")
                self.Entity:Remove()

                return
            end

            ply:AddCount("CAP_ioncannon", self.Entity)
        end

        self.Duped = true
        StarGate.WireRD.PostEntityPaste(self, ply, Ent, CreatedEntities)
    end

    if (StarGate and StarGate.CAP_GmodDuplicator) then
        duplicator.RegisterEntityClass("sg_turret_tollan", StarGate.CAP_GmodDuplicator, "Data")
    end

    function ENT:OnRemove()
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

    -----------------------------------SHOOT----------------------------------
    function ENT:Shoot()
        -- AGP: energy by agp_weapon_energy (StarGate.WeaponEnergy)
        if (StarGate.WeaponEnergy(self, self.energy_drain)) then
            self.CanFire = false
            self.Cann:DoAnim(1, "Fire")
            self.Cann:EmitSound(self.Sounds.Shoot, 100, math.random(90, 110))

            local attach = {"Fire1", "Fire2", "Fire3", "Fire4"}

            for i = 1, 4 do
                local data = self.Cann:GetAttachment(self.Cann:LookupAttachment(attach[i]))
                if (not (data and data.Pos)) then continue end   -- skip a missing muzzle, the cooldown below still unlocks
                local fx = EffectData()
                fx:SetAngles(Angle(math.random(40, 60), math.random(80, 100), math.random(250, 255)))
                fx:SetStart(data.Pos - self.Cann:GetForward() * 10)
                fx:SetOrigin(data.Pos - self.Cann:GetForward() * 10)
                fx:SetScale(1)
                util.Effect("Energy_glow", fx)
            end

            timer.Simple(0.3, function()
                if (not IsValid(self) or not IsValid(self.Cann)) then return end   -- (removed or shot down right after the trigger)
                for i = 1, 4 do
                    local data = self.Cann:GetAttachment(self.Cann:LookupAttachment(attach[i]))
                    if (not (data and data.Pos)) then return end
                    local e = ents.Create("energy_pulse")
                    StarGate.MarkShot(e, self)

                    e:PrepareBullet(self:AimDirFrom(data.Pos), 10, 12000, 30, {self.Cann, self.Turn, self.Stand})   -- AGP: muzzle -> aim point, not barrel forward

                    e:SetPos(data.Pos)
                    e:SetOwner(self)
                    e.Owner = self
                    e:Spawn()
                    e:Activate()
                    e:SetColor(Color(math.random(40, 60), math.random(80, 100), math.random(250, 255), 255))
                end
            end)

            timer.Simple(math.Rand(1.2, 1.8), function()   -- AGP: was 2-4 s between volleys, too slow
                self.CanFire = true
            end)
        end
    end
end
