--[[
	The crystal skull on its pillar - Ascension Gates' own code and models, after "Crystal Skull": look into its eyes and it begins to glow;
	whoever does not look away is out of phase in the end (lua/autorun/agp_phased.lua). Looking into it again brings him back.
	Wire: Off / Gaze (0..1, how far it is), Out (how many are out of phase).
]]
ENT.Type = "anim"
ENT.Base = "base_anim"
if (StarGate and StarGate.LifeSupportAndWire) then StarGate.LifeSupportAndWire(ENT) end
ENT.PrintName = "Crystal Skull"
ENT.Author = "Ascension Gates"
ENT.Category = "Ascension Gates"
if (SGLanguage ~= nil and SGLanguage.GetMessage ~= nil) then
	ENT.PrintName = SGLanguage.GetMessage("ent_crystal_skull")
	ENT.Category = SGLanguage.GetMessage("entity_main_cat")
end
ENT.Spawnable = false   -- in our own spawn tab
ENT.AdminSpawnable = false
list.Set("CAP.Entity", ENT.PrintName, ENT)
ENT.RenderGroup = RENDERGROUP_BOTH
ENT.Model = "models/agp/wishes/skull_pillar.mdl"
ENT.SkullModel = "models/agp/wishes/crystal_skull.mdl"

--@NUMBERS (from the models' notes)
local TOP = Vector(0, 0, 50)      -- the pillar's top, where the skull stands
local CORE = Vector(-0.378, 0, 6.132)      -- the middle of the skull above that
--@END
local GAZE_TIME, REACH, AIM = 4, 120, math.cos(math.rad(9))
local RISE_SND, FLASH_SND = "tech/telchak_loop.wav", "agp/wishes/skull_flash_series.wav"   -- (his way back: agp_phased.lua)

function ENT:AGPCore() return self:LocalToWorld(TOP + CORE) end

if SERVER then
	AddCSLuaFile()

	function ENT:SpawnFunction(ply, tr, class)
		if (not tr.Hit) then return end
		local e = ents.Create(class)
		if (not IsValid(e)) then return end
		e:SetPos(tr.HitPos)
		e:SetAngles(Angle(0, (ply:GetPos() - tr.HitPos):Angle().y, 0))   -- (its face to whoever puts it there)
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
			self:CreateWireOutputs("Gaze", "Out")
		end
		self.AGPLook, self.AGPRest = {}, {}
	end

	function ENT:TriggerInput(k, v) if (k == "Off") then self.AGPOff = v > 0 end end

	-- does he look into its eyes? (from the front, near, nothing between)
	function ENT:AGPLooks(ply)
		if (not ply:Alive() or ply.Stunned or ply:InVehicle() or ply:GetObserverMode() ~= OBS_MODE_NONE) then return false end
		local core, eye = self:AGPCore(), ply:EyePos()
		local to = core - eye
		if (to:LengthSqr() > REACH * REACH or self:WorldToLocal(eye).x < 0) then return false end
		if (ply:GetAimVector():Dot(to:GetNormalized()) < AIM) then return false end
		return not util.TraceLine({ start = eye, endpos = core, filter = { ply, self }, mask = MASK_OPAQUE }).Hit
	end

	function ENT:Think()
		local now = CurTime()
		local dt = math.min(now - (self.AGPLast or now), 0.3)
		self.AGPLast = now
		local most, gone = 0, 0
		for _, ply in ipairs(player.GetAll()) do
			local t = self.AGPLook[ply] or 0
			if (AGP.IsPhased and AGP.IsPhased(ply)) then gone = gone + 1 end
			if (not self.AGPOff and now > (self.AGPRest[ply] or 0) and self:AGPLooks(ply)) then
				t = t + dt
				if (t >= GAZE_TIME) then
					t = 0
					self.AGPRest[ply] = now + 5   -- (time to look away before it begins again)
					if (AGP.IsPhased(ply)) then AGP.PhaseBack(ply)
					elseif (AGP.PhaseOut(ply, self) ~= false) then sound.Play(FLASH_SND, self:AGPCore(), 80, 100) end
				end
			else
				t = math.max(0, t - dt * 1.6)
			end
			self.AGPLook[ply] = t > 0 and t or nil
			most = math.max(most, t)
		end
		for ply in pairs(self.AGPLook) do if (not IsValid(ply)) then self.AGPLook[ply] = nil end end
		most = math.Round(most / GAZE_TIME, 2)
		if (most ~= self.AGPMost) then
			if (RISE_SND ~= "") then
				if (most > (self.AGPMost or 0) and not self.AGPRising) then self.AGPRising = true self:EmitSound(RISE_SND, 75, 100)
				elseif (most < (self.AGPMost or 0) and self.AGPRising) then self.AGPRising = nil self:StopSound(RISE_SND) end
			end
			self.AGPMost = most
			self:SetNWFloat("AGPGaze", most)
			if (self.SetWire) then self:SetWire("Gaze", most) end
		end
		if (gone ~= self.AGPGone) then self.AGPGone = gone if (self.SetWire) then self:SetWire("Out", gone) end end
		self:NextThink(now + 0.1)
		return true
	end

	function ENT:OnRemove() if (RISE_SND ~= "") then self:StopSound(RISE_SND) end if (StarGate and StarGate.WireRD) then StarGate.WireRD.OnRemove(self) end end
	function ENT:PreEntityCopy() if (StarGate and StarGate.WireRD) then StarGate.WireRD.PreEntityCopy(self) end end
	function ENT:PostEntityPaste(ply, ent, created) if (StarGate and StarGate.WireRD) then StarGate.WireRD.PostEntityPaste(self, ply, ent, created) end end
	duplicator.RegisterEntityClass("agp_crystal_skull", function(ply, data)
		if (StarGate == nil or StarGate.CAP_GmodDuplicator == nil) then return end
		if (StarGate.NotSpawnable and StarGate.NotSpawnable("agp_crystal_skull", ply)) then return end
		return StarGate.CAP_GmodDuplicator(ply, data)
	end, "Data")
end

if CLIENT then
	local GLOW, STREAK = Material("sprites/light_glow02_add"), Material("effects/spark")

	function ENT:Draw() self:DrawModel() end

	function ENT:AGPSkull()
		local s = self.AGPSkullEnt
		if (not IsValid(s)) then
			s = ClientsideModel(self.SkullModel, RENDERGROUP_BOTH)
			if (not IsValid(s)) then return end
			s:SetNoDraw(true)
			self.AGPSkullEnt = s
		end
		s:SetPos(self:LocalToWorld(TOP))
		s:SetAngles(self:GetAngles())
		return s
	end

	function ENT:DrawTranslucent()
		local s = self:AGPSkull()
		local g = self.AGPShown or 0
		if (s) then
			s:SetSkin(0)
			s:DrawModel()
			if (g > 0.02) then   -- (the lit skull laid over the quiet one: it brightens evenly)
				s:SetSkin(1)
				render.SetBlend(math.min(1, g * 1.3))
				s:DrawModel()
				render.SetBlend(1)
			end
		end
		local core = self:AGPCore()
		render.SetMaterial(GLOW)
		local q = 0.1 + 0.03 * math.sin(CurTime() * 1.3)   -- (additive: dimmed by its colour, alpha does nothing)
		render.DrawSprite(core, 14, 14, Color(90 * q, 42 * q, 66 * q))
		if (g > 0) then
			local f = 0.9 + 0.1 * math.sin(CurTime() * 31)
			render.DrawSprite(core, 40 + 90 * g, 40 + 90 * g, Color(78 * g * f, 48 * g * f, 58 * g * f))
			render.DrawSprite(core, 12 + 8 * g, 12 + 8 * g, Color(58 * g, 46 * g, 52 * g))
		end
	end

	function ENT:Think()
		self.AGPShown = math.Approach(self.AGPShown or 0, self:GetNWFloat("AGPGaze", 0), RealFrameTime() * 0.9)
		local g = self.AGPShown
		if (g <= 0.02 or self:IsDormant()) then return end
		local core = self:AGPCore()
		local d = DynamicLight(self:EntIndex())
		if (d) then d.pos = core - self:GetForward() * 6 + Vector(0, 0, 8) d.r, d.g, d.b = 255, 200, 190 d.brightness = 0.5 + 1.6 * g d.size = 120 + 240 * g d.decay = 800 d.dietime = CurTime() + 0.15 end
		-- the golden streaks that fly out of it in all directions
		if (g > 0.45 and CurTime() > (self.AGPStreakAt or 0)) then
			self.AGPStreakAt = CurTime() + 0.03
			local em = self.AGPEmitter
			if (not em or not em:IsValid()) then em = ParticleEmitter(core) self.AGPEmitter = em end
			if (not em) then return end
			em:SetPos(core)
			for _ = 1, math.ceil((g - 0.45) * 12) do
				local dir = VectorRand()
				dir:Normalize()
				local p = em:Add(STREAK, core + dir * 9)
				if (p) then
					p:SetVelocity(dir * math.Rand(260, 520)) p:SetDieTime(math.Rand(0.35, 0.8)) p:SetStartAlpha(240) p:SetEndAlpha(0)
					p:SetStartSize(math.Rand(0.8, 2)) p:SetEndSize(0.4) p:SetStartLength(math.Rand(10, 26)) p:SetEndLength(30) p:SetColor(255, 214, 120)
				end
			end
		end
	end

	function ENT:OnRemove()
		if (IsValid(self.AGPSkullEnt)) then self.AGPSkullEnt:Remove() end
		if (self.AGPEmitter and self.AGPEmitter:IsValid()) then self.AGPEmitter:Finish() end
	end
end
