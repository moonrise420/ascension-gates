--[[
	Ashen Defence System
	Copyright (C) 2010 Madman07
]]
--
if (StarGate ~= nil and StarGate.LifeSupportAndWire ~= nil) then
    StarGate.LifeSupportAndWire(ENT)
end

ENT.Type = "anim"
ENT.Base = "base_anim"
ENT.PrintName = "Ashen Defence System"
ENT.Author = "Madman07, Rafael De Jongh"
ENT.Instructions = ""
ENT.Contact = "madman097@gmail.com"
ENT.Category = "Ascension Gates: Weapons"
ENT.Spawnable = false
ENT.AdminSpawnable = false
ENT.RenderGroup = RENDERGROUP_BOTH
ENT.AutomaticFrameAdvance = true

if CLIENT then

if (SGLanguage!=nil and SGLanguage.GetMessage!=nil) then
ENT.Category = SGLanguage.GetMessage("entity_weapon_cat");
ENT.PrintName = SGLanguage.GetMessage("entity_asgard_ashen_def");
end

end

if SERVER then
    if (StarGate == nil or StarGate.CheckModule == nil or not StarGate.CheckModule("entweapon")) then return end
    AddCSLuaFile()

    ENT.Sounds = {
        Shoot = Sound("weapons/aschen_fire.wav")
    }

    -----------------------------------INIT----------------------------------
    function ENT:Initialize()
        self.Entity:SetModel("models/Madman07/ashen_defence/ashen_defence.mdl")
        self.Entity:SetName("Ashen Defence System")
        self.Entity:PhysicsInit(SOLID_VPHYSICS)
        self.Entity:SetMoveType(MOVETYPE_VPHYSICS)
        self.Entity:SetSolid(SOLID_VPHYSICS)
        local phys = self.Entity:GetPhysicsObject()

        if IsValid(phys) then
            phys:Wake()
        end

        if (WireAddon) then
            self.Inputs = WireLib.CreateInputs(self.Entity, {"Fire [NORMAL]", "Active [NORMAL]", "Entity [ENTITY]"})
        end

        self.WireShoot = nil
        self.WireEnt = nil
        self.WireActive = nil

        self.Bullets = {
            Attacker = self.Entity,
            Spread = Vector(0.01, 0.01, 0),
            Num = 1,
            Damage = 8,
            Force = 2,
            Tracer = 1
        }

        self.EntHealth = 100
        self.MaxHealth = self.EntHealth
        self.Destroyed = false
        -- AGP: "Health" output (HealthRepair already wrote it, but the port did not exist); follows damage too
        self:CreateWireOutputs("Health")
        self:SetWire("Health", self.EntHealth)
        self:AddResource("energy", 2000)
        self.energy_drain = 500
    end

    -----------------------------------SPAWN----------------------------------
    function ENT:SpawnFunction(ply, tr)
        if (not tr.Hit) then return end
        ent = ents.Create("ashen_defence")
        ent:SetPos(tr.HitPos)
        ent:Spawn()
        ent:Activate()
        ent.Owner = ply
        local phys = ent:GetPhysicsObject()

        if IsValid(phys) then
            phys:EnableMotion(false)
        end

        ply:AddCount("CAP_ashen", ent)

        return ent
    end

    -----------------------------------DIFFERENT CRAP----------------------------------
    function ENT:TriggerInput(variable, value)
        if (variable == "Entity") then
            self.WireEnt = value
        elseif (variable == "Fire") then
            self.WireShoot = value
        elseif (variable == "Active") then
            self.WireActive = value
        end
    end

    function ENT:OnTakeDamage(dmginfo)
        local health = self.EntHealth

        if not self.Destroyed then
            health = health - dmginfo:GetDamage()
            self.EntHealth = health
            self:SetWire("Health", math.max(0, health)) -- AGP: Health output follows damage

            if (health < 1) then
                self.Destroyed = true
                local Effect = EffectData()
                Effect:SetRadius(20)
                Effect:SetOrigin(self.Entity:GetPos())
                Effect:SetStart(self.Entity:GetPos())
                Effect:SetMagnitude(100)
                util.Effect("Explosion", Effect)
                self.Entity:SetModel("models/Madman07/ashen_defence/ashen_defence_gib.mdl")
            end
        end
    end

    function ENT:HealthRepair(health)
        self.EntHealth = health
        self:SetWire("Health", health)

        if(self.Destroyed == true) then
            self.Destroyed = false
            self.Entity:SetModel("models/Madman07/ashen_defence/ashen_defence.mdl")
        end
    end

    -----------------------------------THINK----------------------------------
    function ENT:Think(ply)
        local energy = self:GetResource("energy")
        local en = StarGate.CFG:Get("ashen_defence", "req_energy", true)

        if (energy > self.energy_drain or not self.HasRD or not en) then
            if (self.WireActive == 1 and not self.Destroyed) then
                local Target = self.WireEnt

                if IsValid(Target) then
                    local ShootPos = self.Entity:GetPos() + self.Entity:GetUp() * 6
                    local ShootDir = (Target:LocalToWorld(Target:OBBCenter()) - ShootPos):GetNormal()
                    self.Bullets.Src = ShootPos
                    self.Bullets.Dir = ShootDir

                    local tracedata = {
                        start = ShootPos,
                        endpos = Target:GetPos(),
                        filter = self.Entity
                    }

                    local trace = util.TraceLine(tracedata)

                    if IsValid(trace.Entity) and (trace.Entity == Target) then
                        if (self.WireShoot == 1) then
                            if (en) then
                                self:ConsumeResource("energy", self.energy_drain)
                            end

                            self.Entity:FireBullets(self.Bullets)
                            self.Entity:EmitSound(self.Sounds.Shoot, 90, math.random(108, 112))
                            local fx = EffectData()
                            fx:SetStart(ShootPos)
                            fx:SetOrigin(Target:LocalToWorld(Target:OBBCenter()))
                            util.Effect("red_tracer", fx)
                            util.ScreenShake(self:GetPos(), 1, 1.5, 1, 300)
                        end
                    end
                end
            end
        end

        self.Entity:NextThink(CurTime() + 0.4)

        return true
    end

    function ENT:PreEntityCopy()
        local dupeInfo = {}

        if IsValid(self.Entity) then
            dupeInfo.EntityID = self.Entity:EntIndex()
        end

        dupeInfo.Destroyed = self.Destroyed
        duplicator.StoreEntityModifier(self, "AshenDupeInfo", dupeInfo)
        StarGate.WireRD.PreEntityCopy(self)
    end

    duplicator.RegisterEntityModifier("AshenDupeInfo", function() end)

    function ENT:PostEntityPaste(ply, Ent, CreatedEntities)
        if (StarGate.NotSpawnable(Ent:GetClass(), ply)) then self.Entity:Remove() return end
        local dupeInfo = Ent.EntityMods and Ent.EntityMods.AshenDupeInfo or {}

        if dupeInfo.EntityID then
            self.Entity = CreatedEntities[dupeInfo.EntityID]
        end

        self.Destroyed = dupeInfo.Destroyed

        if self.Destroyed then
            self.Entity:SetModel("models/Madman07/ashen_defence/ashen_defence_gib.mdl")
            -- AGP: a pasted wreck has 0 health (was full: Health output read 100 and the repair tool skipped it)
            self.EntHealth = 0
            self:SetWire("Health", 0)
        end

        self.Owner = ply
        StarGate.WireRD.PostEntityPaste(self, ply, Ent, CreatedEntities)
    end
end