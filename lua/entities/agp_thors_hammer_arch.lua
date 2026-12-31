--[[
	Thor's Hammer, the way out - Ascension Gates' own code and model, after the series: the opening in the shape of a hammer at the end
	of the labyrinth of Cimmeria. It fills with red light when somebody with a symbiote steps in: the symbiote dies, the host lives.
	Wire: Off / Freed (counts up).
]]
ENT.Type = "anim"
ENT.Base = "base_anim"
if (StarGate and StarGate.LifeSupportAndWire) then StarGate.LifeSupportAndWire(ENT) end
ENT.PrintName = "Thor's Hammer (Way Out)"
ENT.Author = "Ascension Gates"
ENT.Category = "Ascension Gates"
if (SGLanguage ~= nil and SGLanguage.GetMessage ~= nil) then
	ENT.PrintName = SGLanguage.GetMessage("ent_thors_hammer_arch")
	ENT.Category = SGLanguage.GetMessage("entity_main_cat")
end
ENT.Spawnable = false   -- in our own spawn tab
ENT.AdminSpawnable = false
list.Set("CAP.Entity", ENT.PrintName, ENT)
ENT.RenderGroup = RENDERGROUP_BOTH
ENT.Model = "models/agp/wishes/thors_hammer_arch.mdl"
ENT.NotTeleportable = true

local OPEN_MIN, OPEN_MAX = Vector(-20, -27, 0), Vector(20, 27, 112)
-- the opening as convex pieces (y, z), for the light in it
local PIECES, DEPTH = { { { -27, 0 }, { 27, 0 }, { 27, 88 }, { -27, 88 } }, { { -75, 88 }, { 75, 88 }, { 75, 122 }, { 0, 150 }, { -75, 122 } } }, 12
local RISE_SND, HUM_SND, FADE_SND = "tech/asgard_holo.wav", "tech/mcd_idle.wav", "tech/hover01_end2.wav"

if SERVER then
	AddCSLuaFile()

	function ENT:SpawnFunction(ply, tr, class)
		if (not tr.Hit) then return end
		local e = ents.Create(class)
		if (not IsValid(e)) then return end
		e:SetPos(tr.HitPos)
		e:SetAngles(Angle(0, (ply:GetPos() - tr.HitPos):Angle().y, 0))
		e:Spawn()
		e:Activate()
		local ph = e:GetPhysicsObject()
		if (IsValid(ph)) then ph:EnableMotion(false) end
		return e
	end

	function ENT:Initialize()
		self:SetModel(self.Model)
		self:PhysicsInit(SOLID_VPHYSICS)
		self:SetMoveType(MOVETYPE_VPHYSICS)
		self:SetSolid(SOLID_VPHYSICS)
		if (self.CreateWireInputs) then
			self:CreateWireInputs("Off")
			self:CreateWireOutputs("Freed")
		end
		self.AGPFreed = 0
	end

	function ENT:TriggerInput(k, v) if (k == "Off") then self.AGPOff = v > 0 end end

	-- a free place behind it, where the obelisk sets down the ones it takes
	function ENT:AGPInnerSide(e)
		local lo, hi = Vector(-16, -16, 0), Vector(16, 16, 72)
		for _, x in ipairs({ -110, -150, -80, -200 }) do for _, y in ipairs({ 0, 40, -40 }) do
			local top = self:LocalToWorld(Vector(x, y, 60))
			local tr = util.TraceHull({ start = top, endpos = top - Vector(0, 0, 260), mins = lo, maxs = hi, filter = { self, e }, mask = MASK_PLAYERSOLID })
			if (tr.Hit and not tr.StartSolid) then return tr.HitPos + Vector(0, 0, 1) end
		end end
	end

	function ENT:AGPWorks(untl)
		local now = CurTime()
		self.AGPLit = math.max(self.AGPLit or 0, untl)
		if (self:GetSkin() ~= 1) then
			self:SetSkin(1)
			self:SetNWBool("AGPActive", true)
			self:StopSound(FADE_SND)
			self:EmitSound(RISE_SND, 80, 100)
			self.AGPHumAt = now + 1.2
		elseif (now >= (self.AGPHumAt or 0)) then
			self.AGPHumAt = math.huge   -- (it repeats by itself until it is stopped)
			self:StopSound(RISE_SND)   -- (it repeats by itself)
			self:EmitSound(HUM_SND, 78, 100)
		end
	end

	function ENT:AGPFree(e)
		self:AGPWorks(CurTime() + 2.5)
		self.AGPFreed = self.AGPFreed + 1
		if (self.SetWire) then self:SetWire("Freed", self.AGPFreed) end
		e:EmitSound("eap/weapons/larve.wav", 80, 90)   -- (the symbiote's last shriek)
		if (e:IsPlayer() and e:HasWeapon("goauld_larva")) then e:StripWeapon("goauld_larva") end
		if (AGP and AGP.GoauldFree) then AGP.GoauldFree(e) end
		if (e:IsPlayer()) then
			e:SetHealth(math.Clamp(e:Health(), 1, 40))
			e:ViewPunch(Angle(12, 0, 4))
			e:ScreenFade(SCREENFADE.IN, Color(255, 90, 50, 200), 1.2, 0.1)
			if (AGP and AGP.SayAs) then AGP.SayAs(e, "center", "agp_hammer_free", "The symbiote is dead. You are free.") end
		end
	end

	function ENT:Think()
		local now = CurTime()
		if (self.AGPLit and now > self.AGPLit) then
			self.AGPLit = nil
			self:SetSkin(0)
			self:SetNWBool("AGPActive", false)
			self:StopSound(RISE_SND)
			self:StopSound(HUM_SND)
			self:EmitSound(FADE_SND, 78, 100)
		end
		if (not self.AGPOff) then
			for _, e in ipairs(ents.FindInSphere(self:LocalToWorld((OPEN_MIN + OPEN_MAX) / 2), 110)) do
				if (e:IsPlayer() and e:Alive() and not (AGP.IsPhased and AGP.IsPhased(e)) and e:GetMoveType() ~= MOVETYPE_NOCLIP or e:IsNPC() and e:Health() > 0) then
					local l = self:WorldToLocal(e:GetPos() + Vector(0, 0, 20))
					local what = AGP and AGP.HasSymbiote and AGP.HasSymbiote(e) or (e.AGPGoauldHost or e:IsPlayer() and e:HasWeapon("goauld_larva")) and "host"
					local has = what == "host" or what == "npc" and AGP.GoauldNPCFree ~= nil
					if (what) then
						self:AGPWorks(now + 0.6)   -- (it wakes up when one comes near)
						if (l:WithinAABox(OPEN_MIN, OPEN_MAX)) then
							if (has) then
								self:AGPFree(e)
								if (what == "npc") then AGP.GoauldNPCFree(e) end   -- (the symbiote dies: one of the SG teams stands there)
							elseif ((e.AGPHammerAt or 0) < now) then   -- a Jaffa lives by his symbiote
								e.AGPHammerAt = now + 0.5
								local d = DamageInfo() d:SetDamage(20) d:SetDamageType(DMG_SHOCK) d:SetAttacker(self) d:SetInflictor(self) d:SetDamagePosition(e:WorldSpaceCenter())
								e:TakeDamageInfo(d)
							end
						end
					end
				end
			end
		end
		self:NextThink(now + 0.05)
		return true
	end

	function ENT:OnRemove() self:StopSound(RISE_SND) self:StopSound(HUM_SND) if (StarGate and StarGate.WireRD) then StarGate.WireRD.OnRemove(self) end end
	function ENT:PreEntityCopy() if (StarGate and StarGate.WireRD) then StarGate.WireRD.PreEntityCopy(self) end end
	function ENT:PostEntityPaste(ply, ent, created) if (StarGate and StarGate.WireRD) then StarGate.WireRD.PostEntityPaste(self, ply, ent, created) end end
	duplicator.RegisterEntityClass("agp_thors_hammer_arch", function(ply, data)
		if (StarGate == nil or StarGate.CAP_GmodDuplicator == nil) then return end
		if (StarGate.NotSpawnable and StarGate.NotSpawnable("agp_thors_hammer_arch", ply)) then return end
		data.Skin = 0
		return StarGate.CAP_GmodDuplicator(ply, data)
	end, "Data")
end

if CLIENT then
	local RED, SPECKS, GLOW = Material("agp/wishes/hammer_red"), Material("agp/wishes/hammer_red_specks"), Material("sprites/light_glow02_add")

	function ENT:Draw() self:DrawModel() end

	-- the light in the opening: one piece of it (y, z) at the depth x, the picture moved by du, dv
	local function field(self, x, size, du, dv, col, a)
		for _, p in ipairs(PIECES) do
			mesh.Begin(MATERIAL_TRIANGLES, #p - 2)
			for i = 2, #p - 1 do
				for k = 1, 3 do
					local v = p[k == 1 and 1 or i + k - 2]
					mesh.Position(self:LocalToWorld(Vector(x, v[1], v[2])))
					mesh.TexCoord(0, v[1] / size + du, -v[2] / size + dv)
					mesh.Color(col.r, col.g, col.b, a)
					mesh.AdvanceVertex()
				end
			end
			mesh.End()
		end
	end

	local WHITE = Color(255, 255, 255)
	function ENT:DrawTranslucent()
		self.AGPOn = math.Approach(self.AGPOn or 0, self:GetNWBool("AGPActive", false) and 1 or 0, RealFrameTime() * 2)
		local a = self.AGPOn
		if (a <= 0) then return end
		local now = CurTime()
		local flick = 0.86 + math.sin(now * 23) * 0.07 + math.sin(now * 37) * 0.07
		local s = self:WorldToLocal(EyePos()).x >= 0 and 1 or -1   -- (the far layer first)
		render.SetMaterial(SPECKS)
		field(self, -s * DEPTH, 70, now * 0.05, now * 0.21, WHITE, 255 * a * flick)
		render.SetMaterial(RED)
		field(self, 0, 110, now * 0.03, now * 0.09, WHITE, 235 * a)
		render.SetMaterial(SPECKS)
		field(self, s * DEPTH * 0.5, 90, -now * 0.04, now * 0.3, WHITE, 255 * a * flick)
		field(self, s * DEPTH, 60, now * 0.07, -now * 0.13, WHITE, 170 * a * flick)
		render.SetMaterial(GLOW)
		render.DrawSprite(self:LocalToWorld((OPEN_MIN + OPEN_MAX) / 2), 260, 300, Color(255, 60, 20, 90 * a * flick))
	end

	function ENT:Think()
		if ((self.AGPOn or 0) <= 0) then return end
		for i = -1, 1, 2 do
			local d = DynamicLight(self:EntIndex() + (i > 0 and 8192 or 0))
			if (d) then
				d.pos = self:LocalToWorld(Vector(i * 45, 0, 50))
				d.r, d.g, d.b, d.brightness, d.size, d.decay, d.dietime = 255, 70, 25, 3 * self.AGPOn, 260, 1000, CurTime() + 0.15
			end
		end
	end
end
