--[[
	Thor's Hammer - Ascension Gates' own code and models, after the series (the obelisk of Cimmeria): the light from its hammer passes
	over whoever comes near. People go their way; a Goa'uld (a host, a Jaffa, somebody with a larva in his bag) is held in it and taken
	away into its labyrinth (agp_thor_labyrinth); with that switched off, to a way out placed by hand (agp_thors_hammer_arch). Nobody
	passes a way out with a symbiote: it dies, its host lives.
	Wire: Off, Range / Found (counts up), Target [ENTITY].
]]
ENT.Type = "anim"
ENT.Base = "base_anim"
if (StarGate and StarGate.LifeSupportAndWire) then StarGate.LifeSupportAndWire(ENT) end
ENT.PrintName = "Thor's Hammer"
ENT.Author = "Ascension Gates"
ENT.Category = "Ascension Gates"
if (SGLanguage ~= nil and SGLanguage.GetMessage ~= nil) then
	ENT.PrintName = SGLanguage.GetMessage("ent_thors_hammer")
	ENT.Category = SGLanguage.GetMessage("entity_main_cat")
end
ENT.Spawnable = false   -- in our own spawn tab
ENT.AdminSpawnable = false
list.Set("CAP.Entity", ENT.PrintName, ENT)
ENT.RenderGroup = RENDERGROUP_BOTH
ENT.Model = "models/agp/wishes/thors_hammer_obelisk.mdl"
ENT.NotTeleportable = true

local LENS = Vector(11, 0, 229)   -- (where the light leaves the hammer: the middle of its long side)
local SCAN_TIME, JUDGE_TIME, AGAIN = 1.6, 2.6, 45
local START_SND, HOLD_SND, TAKE_SND = "tech/asgard_holo.wav", "agp/wishes/hammer_beam_start_clean.wav", "tech/asgard_teleport.mp3"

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
			self:CreateWireInputs("Off", "Range")
			self:CreateWireOutputs("Found", "Target [ENTITY]")
		end
		self.AGPDone, self.AGPFound = {}, 0
		self.AGPRange = self.AGPRange or 600
	end

	function ENT:TriggerInput(k, v)
		if (k == "Off") then self.AGPOff = v > 0
		elseif (k == "Range") then self.AGPRange = v > 0 and math.Clamp(v, 100, 3000) or 600 end
	end

	-- does this one carry a symbiote?
	function ENT:AGPIsGoauld(e)
		if (AGP and AGP.HasSymbiote) then return AGP.HasSymbiote(e) ~= nil end
		return e.AGPGoauldHost == true or e:IsPlayer() and e:HasWeapon("goauld_larva")   -- (the NPC module is off)
	end

	local function person(e)
		if (e:IsPlayer()) then return e:Alive() and not e.Stunned and not (AGP.IsPhased and AGP.IsPhased(e)) and e:GetMoveType() ~= MOVETYPE_NOCLIP and not e:InVehicle() and e:GetObserverMode() == OBS_MODE_NONE end
		return e:IsNPC() and e:Health() > 0 and e:LookupBone("ValveBiped.Bip01_Head1") ~= nil
	end

	function ENT:AGPSees(e)
		local from = self:LocalToWorld(LENS)
		-- (somebody who stands in between hides nobody)
		local tr = util.TraceLine({ start = from, endpos = e:WorldSpaceCenter(), filter = function(x) return x ~= self and x ~= e and not x:IsPlayer() and not x:IsNPC() end, mask = MASK_SOLID })
		return not tr.Hit
	end

	-- the way out it sends them to: its owner's nearest one, else the nearest
	function ENT:AGPWayOut()
		local mine, any, dm, da = nil, nil, 1e18, 1e18
		local owner = CPPI and self.CPPIGetOwner and self:CPPIGetOwner()
		for _, a in ipairs(ents.FindByClass("agp_thors_hammer_arch")) do
			local d = a.AGPLab and 1e18 or a:GetPos():DistToSqr(self:GetPos())   -- (the labyrinth's own is no way out placed by hand)
			if (d < da) then any, da = a, d end
			if (IsValid(owner) and a.CPPIGetOwner and a:CPPIGetOwner() == owner and d < dm) then mine, dm = a, d end
		end
		return mine or any
	end

	function ENT:AGPTake(e)
		self.AGPFound = self.AGPFound + 1
		if (self.SetWire) then self:SetWire("Found", self.AGPFound) self:SetWire("Target", e) end
		local lab = AGP and AGP.ThorLabyrinth and AGP.ThorLabyrinth(true)
		if (IsValid(lab)) then
			sound.Play(TAKE_SND, e:WorldSpaceCenter(), 78, 100)
			e = lab:AGPArrive(e, self)
			if (not IsValid(e)) then return end
			if (e:IsPlayer()) then
				e:ScreenFade(SCREENFADE.IN, Color(190, 220, 255, 230), 0.8, 0.3)
				if (AGP.SayAs) then AGP.SayAs(e, "center", "agp_hammer_taken", "Thor's Hammer has judged you. The only way out is under the hammer.") end
			end
			e:EmitSound(TAKE_SND, 75, 100)
			return
		end
		local out = self:AGPWayOut()
		if (not IsValid(out)) then
			if (e:IsPlayer() and AGP and AGP.SayAs) then AGP.SayAs(e, "hint", "agp_hammer_noexit", "Thor's Hammer has found a Goa'uld, but its way out is missing: spawn that too.") end
			return
		end
		local at = out:AGPInnerSide(e)
		if (not at) then return end
		sound.Play(TAKE_SND, e:WorldSpaceCenter(), 78, 100)
		if (e:IsPlayer()) then
			e:SetPos(at)
			e:SetEyeAngles(Angle(0, out:GetAngles().y, 0))
			e:SetLocalVelocity(vector_origin)
			e:ScreenFade(SCREENFADE.IN, Color(190, 220, 255, 230), 0.8, 0.1)
			if (AGP and AGP.SayAs) then AGP.SayAs(e, "center", "agp_hammer_taken", "Thor's Hammer has judged you. The only way out is under the hammer.") end
		else
			e:SetPos(at)
			e:SetAngles(Angle(0, out:GetAngles().y, 0))
			StarGate.AGPJumped(e)
		end
		e:EmitSound(TAKE_SND, 75, 100)
	end

	function ENT:Think()
		local now = CurTime()
		local t = self.AGPTarget
		if (t) then
			if (not IsValid(t) or not person(t) or self.AGPOff) then
				self.AGPTarget = nil
			elseif (now >= self.AGPScanEnd) then
				local bad = self:AGPSees(t) and self:AGPIsGoauld(t)
				if (bad and not self.AGPJudge) then
					-- (found one: the light holds on to him before it takes him away)
					self.AGPJudge, self.AGPScanEnd = true, now + JUDGE_TIME
					self:SetNWBool("AGPJudge", true)
					self:StopSound(START_SND)
					self:EmitSound(HOLD_SND, 80, 100)
				else
					self.AGPTarget = nil
					if (bad) then self:AGPTake(t) end
				end
			end
			if (not self.AGPTarget) then
				self.AGPJudge = nil
				self:StopSound(START_SND)   -- (it repeats by itself)
				self:StopSound(HOLD_SND)
				self:SetNWBool("AGPJudge", false)
				self:SetNWEntity("AGPScan", NULL)
			end
		elseif (not self.AGPOff) then
			for e, at in pairs(self.AGPDone) do if (not IsValid(e) or now - at > AGAIN) then self.AGPDone[e] = nil end end
			local best, dist = nil, self.AGPRange * self.AGPRange
			for _, e in ipairs(ents.FindInSphere(self:GetPos(), self.AGPRange)) do
				if ((e:IsPlayer() or e:IsNPC()) and person(e)) then
					-- (seen lately: only somebody who has become a Goa'uld since is looked at again)
					local d = e:GetPos():DistToSqr(self:GetPos())
					if ((not self.AGPDone[e] or self:AGPIsGoauld(e) and now - self.AGPDone[e] > 4) and d < dist and self:AGPSees(e)) then best, dist = e, d end
				end
			end
			if (best) then
				self.AGPTarget, self.AGPScanEnd = best, now + SCAN_TIME
				self.AGPDone[best] = now
				self:SetNWFloat("AGPScanAt", now)
				self:SetNWEntity("AGPScan", best)
				self:EmitSound(START_SND, 78, 100)
			end
		end
		self:NextThink(now + 0.15)
		return true
	end

	function ENT:OnRemove() self:StopSound(START_SND) self:StopSound(HOLD_SND) if (StarGate and StarGate.WireRD) then StarGate.WireRD.OnRemove(self) end end
	function ENT:PreEntityCopy() if (StarGate and StarGate.WireRD) then StarGate.WireRD.PreEntityCopy(self) end end
	function ENT:PostEntityPaste(ply, ent, created) if (StarGate and StarGate.WireRD) then StarGate.WireRD.PostEntityPaste(self, ply, ent, created) end end
	duplicator.RegisterEntityClass("agp_thors_hammer", function(ply, data)
		if (StarGate == nil or StarGate.CAP_GmodDuplicator == nil) then return end
		if (StarGate.NotSpawnable and StarGate.NotSpawnable("agp_thors_hammer", ply)) then return end
		return StarGate.CAP_GmodDuplicator(ply, data)
	end, "Data")
end

if CLIENT then
	local BEAM, GLOW, ARC = Material("agp/wishes/hammer_beam"), Material("sprites/light_glow02_add"), Material("effects/laser1")
	local SEG = 14

	function ENT:Draw() self:DrawModel() end

	-- a cone of streaming light from `from` to a ring of the size rx (wide) and rz (high) round `to`
	local function cone(from, to, r0, rx, rz, col, a0, a1, flow, turn, len)
		local f = (to - from):GetNormalized()
		local r = f:Cross(vector_up) r:Normalize()
		local u = r:Cross(f)
		mesh.Begin(MATERIAL_QUADS, SEG)
		for i = 0, SEG - 1 do
			for k = 1, 4 do
				local j = (k == 1 or k == 4) and i or i + 1
				local t = j / SEG * math.pi * 2
				local c, s = math.cos(t), math.sin(t)
				local far = k > 2
				mesh.Position(far and to + r * (c * rx) + u * (s * rz) or from + r * (c * r0) + u * (s * r0))
				mesh.TexCoord(0, j / SEG * 3 + turn, (far and len or 0) - flow)
				mesh.Color(col.r, col.g, col.b, far and a1 or a0)
				mesh.AdvanceVertex()
			end
		end
		mesh.End()
	end

	local BLUE, PALE = Color(70, 110, 255), Color(190, 215, 255)
	-- the light from the hammer: it comes down on somebody, passes over him from head to foot; it stays on one it has found
	function ENT:DrawTranslucent()
		local e = self:GetNWEntity("AGPScan")
		local now = CurTime()
		-- (just taken away: the light does not follow him there)
		if (IsValid(e) and self.AGPOn == e and self.AGPLast and self.AGPLast[1]:DistToSqr(e:WorldSpaceCenter()) > 40000) then e = NULL end
		if (IsValid(e)) then
			if (self.AGPOn ~= e) then self.AGPOn, self.AGPOnAt = e, now end
			local lo, hi = e:WorldSpaceAABB()
			self.AGPLast = { e:WorldSpaceCenter(), math.max(hi.x - lo.x, hi.y - lo.y) / 2, (hi.z - lo.z) / 2 }
			self.AGPLight = math.min((self.AGPLight or 0) + RealFrameTime() * 5, 1)
		else
			self.AGPLight = math.max((self.AGPLight or 0) - RealFrameTime() * 3, 0)
			if (self.AGPLight <= 0) then self.AGPOn = nil return end
		end
		local a, last, judge = self.AGPLight, self.AGPLast, self:GetNWBool("AGPJudge", false)
		if (not last) then return end
		local from, to, w, h = self:LocalToWorld(LENS), Vector(last[1]), last[2], last[3]
		local k = math.Clamp((now - (self.AGPOnAt or now)) / SCAN_TIME, 0, 1)
		if (not judge) then to.z = to.z + math.cos(k * math.pi) * h * 0.6 h = h * 0.45 end
		local reach = from:Distance(to)
		-- it shoots down from the hammer first
		local tip = LerpVector(math.min((now - (self.AGPOnAt or now)) * 6, 1), from, to)
		local len = reach / 110
		if (reach < 8) then return end
		local flick = 0.85 + math.sin(now * 31) * 0.08 + math.sin(now * 47) * 0.07
		render.SetMaterial(BEAM)
		cone(from, tip, 5, w * 1.5 + 8, h + 9, BLUE, 255 * a * flick, 200 * a, now * 2.6, now * 0.05, len)
		cone(from, tip, 3, w * 0.9 + 4, h * 0.65 + 4, PALE, 230 * a * flick, 110 * a, now * 3.7, -now * 0.08, len * 0.8)
		if (judge) then cone(from, tip, 6, w * 1.9 + 10, h + 16, BLUE, 255 * a * flick, 230 * a, now * 3.1, now * 0.11, len * 1.2) end
		render.SetMaterial(GLOW)
		render.DrawSprite(from, 90 * flick, 70 * flick, Color(150, 190, 255, 255 * a))
		-- (in front of him as seen from here: through his middle his body cut it, and half of him was one flat blue)
		local near = EyePos() - tip
		local dist = near:Length()
		near:Normalize()
		local glow = (judge and 0.38 or 0.3) * a * flick   -- (this material knows no alpha: the colour itself is weaker)
		render.DrawSprite(tip + near * math.min(w * 1.5 + 14, dist * 0.7), (w * 5 + 30) * (judge and 1.5 or 1), h * 3 + 40, Color(60 * glow, 100 * glow, 255 * glow))
		if (not judge) then return end
		-- small lightning runs over the one it has found
		render.SetMaterial(ARC)
		local seed, n = math.floor(now * 18), 0
		local function rnd(a0, a1) n = n + 1 return util.SharedRandom("agp_hammer", a0, a1, seed + n * 997) end
		for _ = 1, 5 do
			local t = rnd(0, math.pi * 2)
			local z = rnd(-h, h * 0.8)
			local p = to + Vector(math.cos(t) * w * 1.3, math.sin(t) * w * 1.3, z)
			for _ = 1, 4 do
				t = t + rnd(0.1, 0.5)
				z = math.Clamp(z + rnd(-14, 14), -h, h)
				local q = to + Vector(math.cos(t), math.sin(t), 0) * (w * rnd(1.0, 1.7)) + Vector(0, 0, z)
				render.DrawBeam(p, q, 3, 0, 1, Color(190, 220, 255, 230 * a))
				p = q
			end
		end
	end

	function ENT:Think()
		local e = self:GetNWEntity("AGPScan")
		if (not IsValid(e)) then return end
		local d = DynamicLight(self:EntIndex())
		if (d) then
			-- (on its way to him, not inside him)
			local to = self:LocalToWorld(LENS) - e:WorldSpaceCenter()
			d.pos = e:WorldSpaceCenter() + to:GetNormalized() * math.min(75, to:Length() / 2)
			d.r, d.g, d.b, d.brightness, d.size, d.decay, d.dietime = 130, 165, 255, self:GetNWBool("AGPJudge", false) and 1.5 or 1, 260, 1000, CurTime() + 0.15
		end
		-- (the light reaches further than the stone: drawn as long as either can be seen)
		local far = self:WorldToLocal(e:WorldSpaceCenter())
		self:SetRenderBounds(Vector(math.min(far.x, 0) - 80, math.min(far.y, 0) - 80, math.min(far.z, 0) - 80), Vector(math.max(far.x, 0) + 80, math.max(far.y, 0) + 80, math.max(far.z, 260) + 40))
	end
end
