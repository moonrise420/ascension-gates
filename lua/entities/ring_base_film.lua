-- AGP: the transport rings of the 1994 film: nine heavy bronze rings in a stack (a player's wish). The same transporter as
-- the others: they reach each other, take the same panels and remotes
ENT.Type = "anim"
ENT.Base = "ring_base"
ENT.PrintName = "Rings (Movie)"
ENT.Author = "MGM (AGP)"
ENT.Instructions = "Place where desired, USE to set its address."
ENT.Category = "Ascension Gates: Gates and Rings"
if (SGLanguage!=nil and SGLanguage.GetMessage!=nil) then
ENT.Category = SGLanguage.GetMessage("stargate_category");
end
list.Set("CAP.Entity", ENT.PrintName, ENT)
ENT.IsRings = true

if SERVER then
    if (StarGate == nil or StarGate.CheckModule == nil or not StarGate.CheckModule("extra")) then return end
    AddCSLuaFile()
    ENT.RingModel = "models/agp/props/agp_film_ring.mdl"
    ENT.BaseModel = "models/agp/props/agp_film_ring.mdl"
    ENT.OriFix = 0
    ENT.RingCount = 9

    function ENT:SpawnFunction(p, tr)
        if (not tr.Hit) then return end
        local e = ents.Create("ring_base_film")
        e:SetModel(e.BaseModel)
        e:SetPos(tr.HitPos)
        e:Spawn()
        e:Activate()
        local ang = p:GetAimVector():Angle()
        ang.p = 0
        ang.r = 0
        ang.y = (ang.y + 180) % 360
        e:SetAngles(ang)
        local phys = e:GetPhysicsObject()

        if IsValid(phys) then
            phys:EnableMotion(false)
        end

        e:CartersRampsRing(tr)

        return e
    end

    if (StarGate and StarGate.CAP_GmodDuplicator) then
        duplicator.RegisterEntityClass("ring_base_film", StarGate.CAP_GmodDuplicator, "Data")
    end
end
