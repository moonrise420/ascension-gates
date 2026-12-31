--[[
	Ascension Gates: the Ha'tak breaking up (agp_hatak ENT:SelfDestruct - now big fireballs out of the hull from the
	bow to the stern, then one orange fireball the size of the ship with a shock ring and a flash of only 0.3 s; the
	naquadah bomb's gate_nuke stays as it is). Only the game's and the pack's own materials and models
	(fire clouds, flamelets, smoke, flecks, metal gibs).

	Flags 0 - a blast bursting from the hull: a fireball out of the hole (Origin, Normal = the hull's face there),
	          flames, sparks, debris and smoke; afterwards the crack keeps glowing orange and licks flames (it moves with
	          the ship, Entity) until the ship is gone. Scale = the fireball's radius.
	Flags 1 - the end: a white flash (0.3 s), one orange fireball the size of the ship that swells and fades (~3 s),
	          a shock ring, burning wreckage and smoke. Origin = the ship's centre, Angles = its angles, Start = half its
	          box, Scale = the fireball's radius, Magnitude = how far the ring runs (x the fireball radius, x100).
	(Magnitude and Radius reach the client only up to 1023: sizes go in Scale.)
]]
local FIRE = { "effects/fire_cloud1", "effects/fire_cloud2", "particle/explode1", "particle/explode2" }
local SMOKE = { "particles/smokey", "particle/particle_smokegrenade" }
local FLECK = { "effects/fleck_tile1", "effects/fleck_tile2", "effects/fleck_cement1", "effects/fleck_cement2" }
local CHUNKS = { "models/gibs/metal_gib1.mdl", "models/gibs/metal_gib2.mdl", "models/gibs/metal_gib3.mdl", "models/gibs/metal_gib4.mdl", "models/gibs/metal_gib5.mdl" }
local GLOW = Material("sprites/light_glow02_add")
local RING = Material("refract_ring")

-- how high the ground is under a spot (nil: none near), and a cloud that stays above it while it swells: a cloud reaching into the
-- ground is cut off there in a straight line
local function groundUnder(pos, reach) return AGP.GroundUnder(pos, reach) end
local function staysAbove(p, gz, s0, s1, life) AGP.StaysAbove(p, gz, s0, s1, life) end

local function flame() return "particles/flamelet" .. math.random(1, 5) end

-- a piece of the hull flying off, burning (a client model moved by hand: no physics, gone after a few seconds)
local function addChunk(list, pos, vel, size, life)
	local m = ClientsideModel(CHUNKS[math.random(#CHUNKS)], RENDERGROUP_OPAQUE)
	if (not IsValid(m)) then return end
	local sc = math.Clamp(size / 30, 1, 40)
	m:SetPos(pos); m:SetAngles(AngleRand())
	m:SetModelScale(sc, 0)
	m:SetColor(Color(70, 60, 45))   -- dark burnt metal
	list[#list + 1] = { m = m, vel = vel, spin = AngleRand() * 0.6, sc = sc, born = CurTime(), die = CurTime() + life, size = size, nextFire = 0 }
	timer.Simple(life + 1, function() if (IsValid(m)) then m:Remove() end end)   -- never left behind
end

local function moveChunks(list, em, dt)
	local now = CurTime()
	for i = #list, 1, -1 do
		local c = list[i]
		if (not IsValid(c.m) or now >= c.die) then
			if (IsValid(c.m)) then c.m:Remove() end
			table.remove(list, i)
		else
			c.vel.z = c.vel.z - 120 * dt
			c.vel = c.vel * (1 - 0.25 * dt)
			local p = c.m:GetPos() + c.vel * dt
			c.m:SetPos(p); c.m:SetAngles(c.m:GetAngles() + c.spin * dt)
			local left = c.die - now
			if (left < 0.6) then c.m:SetModelScale(c.sc * left / 0.6, 0) end
			if (em and now >= c.nextFire) then   -- its fire trail
				c.nextFire = now + 0.05
				local q = em:Add(flame(), p)
				if (q) then
					q:SetVelocity(VectorRand() * c.size * 0.3)
					q:SetDieTime(math.Rand(0.35, 0.6))
					q:SetStartAlpha(230); q:SetEndAlpha(0)
					q:SetStartSize(c.size * math.Rand(0.8, 1.2) * math.min(1, left)); q:SetEndSize(c.size * 0.2)
					q:SetRoll(math.Rand(0, 360)); q:SetRollDelta(math.Rand(-2, 2))
					q:SetColor(255, math.random(140, 200), 90)
				end
				q = em:Add(SMOKE[2], p)
				if (q) then
					q:SetVelocity(VectorRand() * c.size * 0.2)
					q:SetDieTime(math.Rand(1.2, 2))
					q:SetStartAlpha(90); q:SetEndAlpha(0)
					q:SetStartSize(c.size * 0.8); q:SetEndSize(c.size * 2.5)
					q:SetRoll(math.Rand(0, 360))
					q:SetColor(45, 42, 40)
				end
			end
		end
	end
	return #list > 0
end

function EFFECT:Init(data)
	self.T0 = CurTime()
	self.DieAt = self.T0 + 4
	self.Chunks = {}
	self.Seed = math.Rand(0, 100)
	if (data:GetFlags() == 1) then self:InitEnd(data) return end

	-- ---------- a blast bursting from the hull
	local pos = data:GetOrigin()
	local n = data:GetNormal()
	if (n:LengthSqr() < 0.5) then n = VectorRand():GetNormalized() end
	local r = math.Clamp(data:GetScale(), 40, 3000)
	local ship = data:GetEntity()
	local base = IsValid(ship) and ship:GetVelocity() or Vector()
	self.R, self.Pos, self.N = r, pos, n

	local light = DynamicLight(math.random(4096, 1048575))
	if (light) then
		light.pos = pos + n * r * 0.5
		light.r, light.g, light.b = 255, 140, 60
		light.brightness = 4
		local size = r * 7   -- (a dynamic light's fields can be set but not read back)
		light.size = size
		light.decay = size * 1.6
		light.dietime = CurTime() + 0.7
	end

	local em = ParticleEmitter(pos)
	AGP.KeepOutOfSky(em)
	self.Em = em
	if (not em) then return end

	-- the flash in the hole
	local p = em:Add("sprites/light_glow02_add", pos + n * r * 0.2)
	if (p) then
		p:SetDieTime(0.3)
		p:SetStartAlpha(255); p:SetEndAlpha(0)
		p:SetStartSize(r * 1.4); p:SetEndSize(r * 2.6)
		p:SetColor(255, 220, 170)
	end
	local gz = groundUnder(pos, r * 6)
	-- dark smoke first, behind the fire (additive fire straight over a blue sky turns pink)
	for i = 1, 5 do
		local d = (n * 1.2 + VectorRand() * 0.8):GetNormalized()
		p = em:Add(SMOKE[1], pos + d * r * math.Rand(0.2, 0.5))
		if (p) then
			p:SetVelocity(base + d * r * math.Rand(0.8, 1.6))
			p:SetAirResistance(90)
			p:SetDieTime(math.Rand(1.8, 2.6))
			p:SetStartAlpha(200); p:SetEndAlpha(0)
			p:SetStartSize(r * 0.5); p:SetEndSize(r * 1.2)
			p:SetRoll(math.Rand(0, 360)); p:SetRollDelta(math.Rand(-0.5, 0.5))
			p:SetColor(28, 24, 22)
		end
	end
	-- the fireball: rolling fire clouds thrown out of the hull
	for i = 1, 18 do
		local d = (n * 1.2 + VectorRand() * 0.9):GetNormalized()
		p = em:Add(FIRE[math.random(#FIRE)], pos + d * r * math.Rand(0, 0.3))
		if (p) then
			p:SetVelocity(base + d * r * math.Rand(1.2, 2.8))
			p:SetAirResistance(110)
			local life, s0, s1 = math.Rand(1.0, 1.9), r * math.Rand(0.4, 0.6), r * math.Rand(0.85, 1.2)
			p:SetDieTime(life)
			p:SetStartAlpha(255); p:SetEndAlpha(0)
			p:SetStartSize(s0); p:SetEndSize(s1)
			staysAbove(p, gz, s0, s1, life)
			p:SetRoll(math.Rand(0, 360)); p:SetRollDelta(math.Rand(-1.2, 1.2))
			p:SetColor(255, math.random(120, 190), math.random(50, 100))
		end
	end
	-- a jet of flame straight out of the crack
	for i = 1, 6 do
		p = em:Add(flame(), pos)
		if (p) then
			p:SetVelocity(base + (n + VectorRand() * 0.25):GetNormalized() * r * math.Rand(2.5, 4.5))
			p:SetAirResistance(150)
			p:SetDieTime(math.Rand(0.5, 0.9))
			p:SetStartAlpha(255); p:SetEndAlpha(0)
			p:SetStartSize(r * 0.35); p:SetEndSize(r * 0.6)
			p:SetRoll(math.Rand(0, 360)); p:SetRollDelta(math.Rand(-3, 3))
			p:SetColor(255, 210, 150)
		end
	end
	-- sparks
	for i = 1, 16 do
		local d = (n + VectorRand() * 0.8):GetNormalized()
		p = em:Add("effects/spark", pos)
		if (p) then
			p:SetVelocity(base + d * r * math.Rand(3, 7))
			p:SetGravity(Vector(0, 0, -250))
			p:SetDieTime(math.Rand(0.6, 1.3))
			p:SetStartAlpha(255); p:SetEndAlpha(0)
			p:SetStartSize(r * 0.03); p:SetEndSize(0)
			p:SetStartLength(r * 0.5); p:SetEndLength(0)
			p:SetColor(255, 220, 160)
		end
	end
	-- debris: hull flecks tumbling away
	for i = 1, 18 do
		local d = (n + VectorRand() * 0.9):GetNormalized()
		p = em:Add(FLECK[math.random(#FLECK)], pos + d * r * 0.2)
		if (p) then
			p:SetVelocity(base + d * r * math.Rand(1.5, 5))
			p:SetGravity(Vector(0, 0, -150))
			p:SetDieTime(math.Rand(2.5, 4))
			p:SetStartAlpha(255); p:SetEndAlpha(0)
			p:SetStartSize(r * math.Rand(0.03, 0.08)); p:SetEndSize(r * 0.03)
			p:SetRoll(math.Rand(0, 360)); p:SetRollDelta(math.Rand(-6, 6))
			local c = math.random(40, 75)
			p:SetColor(c, c * 0.9, c * 0.75)
		end
	end
	-- smoke: dark, out of the hole, spreading
	for i = 1, 6 do
		local d = (n + VectorRand() * 0.7):GetNormalized()
		p = em:Add(SMOKE[math.random(#SMOKE)], pos + d * r * 0.3)
		if (p) then
			p:SetVelocity(base + d * r * math.Rand(0.4, 0.9))
			p:SetAirResistance(40)
			p:SetDieTime(math.Rand(3.5, 5.5))
			p:SetStartAlpha(math.random(130, 180)); p:SetEndAlpha(0)
			p:SetStartSize(r * math.Rand(0.5, 0.7)); p:SetEndSize(r * math.Rand(1.3, 1.8))
			p:SetRoll(math.Rand(0, 360)); p:SetRollDelta(math.Rand(-0.3, 0.3))
			local c = math.random(30, 50)
			p:SetColor(c, c, c)
		end
	end
	-- two big burning pieces
	for i = 1, 2 do
		addChunk(self.Chunks, pos + n * r * 0.3, base + (n + VectorRand() * 0.7):GetNormalized() * r * math.Rand(1.5, 3), r * 0.4, math.Rand(2.5, 3.5))
	end

	-- the crack keeps glowing where the blast tore the hull, moving with the ship
	if (IsValid(ship)) then
		self.Ship = ship
		self.LPos = ship:WorldToLocal(pos)
		self.LN = ship:WorldToLocal(pos + n) - self.LPos
	end
	self.DieAt = CurTime() + 4
	self:SetRenderBoundsWS(pos - Vector(r, r, r) * 3, pos + Vector(r, r, r) * 3)
end

-- ---------- the end of the ship
function EFFECT:InitEnd(data)
	local c, ang, ext = data:GetOrigin(), data:GetAngles(), data:GetStart()
	local R = math.Clamp(data:GetScale(), 200, 20000)
	local ringMax = R * math.max(data:GetMagnitude(), 100) / 100
	self.End, self.C, self.Ang, self.R, self.RingMax = true, c, ang, R, ringMax
	self.DieAt = CurTime() + 4.5
	self:SetRenderBoundsWS(c - Vector(1, 1, 1) * ringMax * 1.1, c + Vector(1, 1, 1) * ringMax * 1.1)
	local up, fwd, right = ang:Up(), ang:Forward(), ang:Right()
	local function inShip(f)   -- a random point in the ship's box (the fireball starts in the shape of the ship)
		return c + fwd * ext.x * math.Rand(-f, f) + right * ext.y * math.Rand(-f, f) + up * ext.z * math.Rand(-f, f)
	end

	-- the ground under a spot, looked for from the height of the ship's middle (a hill beside it: from its top)
	local function floorAt(at) return groundUnder(Vector(at.x, at.y, c.z + R * 0.5), R * 4) or groundUnder(c, R * 3) end
	self.FloorAt = floorAt

	self.LightId = math.random(4096, 1048575)
	local em = ParticleEmitter(c)
	AGP.KeepOutOfSky(em)
	self.Em = em
	if (em) then
		-- dark smoke first, behind the fire: the fireball stays orange over a bright sky and ends in smoke
		for i = 1, 26 do
			local sp = inShip(0.8)
			local d = (sp - c):GetNormalized()
			local p = em:Add(SMOKE[1], sp)
			if (p) then
				local life, s0, s1 = math.Rand(3.2, 4.2), R * math.Rand(0.35, 0.5), R * math.Rand(0.8, 1.0)
				p:SetVelocity(d * R * math.Rand(0.2, 0.45))
				p:SetAirResistance(20)
				p:SetDieTime(life)
				p:SetStartAlpha(210); p:SetEndAlpha(0)
				p:SetStartSize(s0); p:SetEndSize(s1)
				staysAbove(p, floorAt(sp + d * R * 0.6), s0, s1, life)
				p:SetRoll(math.Rand(0, 360)); p:SetRollDelta(math.Rand(-0.3, 0.3))
				p:SetColor(30, 26, 24)
			end
		end
		-- the fireball: fire clouds filling the hull, swelling outwards and fading over ~3 s
		for i = 1, 44 do
			local sp = inShip(0.85)
			local d = (sp - c):GetNormalized()
			local p = em:Add(FIRE[math.random(#FIRE)], sp)
			if (p) then
				local life, s0, s1 = math.Rand(2.4, 3.3), R * math.Rand(0.35, 0.5), R * math.Rand(0.8, 1.05)
				p:SetVelocity(d * R * math.Rand(0.2, 0.5) + VectorRand() * R * 0.08)
				p:SetAirResistance(20)
				p:SetDieTime(life)
				p:SetStartAlpha(math.random(200, 240)); p:SetEndAlpha(0)
				p:SetStartSize(s0); p:SetEndSize(s1)
				staysAbove(p, floorAt(sp + d * R * 0.6), s0, s1, life)
				p:SetRoll(math.Rand(0, 360)); p:SetRollDelta(math.Rand(-0.5, 0.5))
				p:SetColor(255, math.random(105, 160), math.random(30, 70))
			end
		end
		-- the hot heart: brighter, smaller, gone first
		for i = 1, 10 do
			local p = em:Add(FIRE[math.random(#FIRE)], c + VectorRand() * R * 0.2)
			if (p) then
				local life = math.Rand(1.2, 1.8)
				staysAbove(p, floorAt(c), R * 0.45, R * 0.7, life)
				p:SetVelocity(VectorRand() * R * 0.15)
				p:SetDieTime(life)
				p:SetStartAlpha(255); p:SetEndAlpha(0)
				p:SetStartSize(R * 0.45); p:SetEndSize(R * 0.7)
				p:SetRoll(math.Rand(0, 360)); p:SetRollDelta(math.Rand(-1, 1))
				p:SetColor(255, 220, 150)
			end
		end
		-- the shock ring: a flat ring of fire in the ship's plane racing out to where the blast still hurts
		for i = 1, 90 do
			local a = i / 90 * math.pi * 2
			local d = fwd * math.cos(a) + right * math.sin(a) + up * math.Rand(-0.03, 0.03)
			local p = em:Add(i % 3 == 0 and "effects/fire_cloud2" or "effects/fire_cloud1", c + d * R * 0.4)
			if (p) then
				p:SetVelocity(d * ringMax / 2)
				p:SetDieTime(2)
				staysAbove(p, floorAt(c + d * ringMax * 0.5), R * 0.12, R * 0.35, 2)
				p:SetStartAlpha(210); p:SetEndAlpha(0)
				p:SetStartSize(R * 0.12); p:SetEndSize(R * 0.35)
				p:SetRoll(math.Rand(0, 360))
				p:SetColor(255, math.random(160, 200), math.random(100, 140))
			end
		end
		-- sparks flying far
		for i = 1, 70 do
			local p = em:Add("effects/spark", inShip(0.5))
			if (p) then
				p:SetVelocity(VectorRand():GetNormalized() * R * math.Rand(1.5, 3.5))
				p:SetDieTime(math.Rand(1, 2))
				p:SetStartAlpha(255); p:SetEndAlpha(0)
				p:SetStartSize(R * 0.015); p:SetEndSize(0)
				p:SetStartLength(R * 0.25); p:SetEndLength(0)
				p:SetColor(255, 220, 160)
			end
		end
		-- debris flecks
		for i = 1, 40 do
			local p = em:Add(FLECK[math.random(#FLECK)], inShip(0.8))
			if (p) then
				p:SetVelocity(VectorRand():GetNormalized() * R * math.Rand(0.8, 2.2))
				p:SetGravity(Vector(0, 0, -100))
				p:SetDieTime(math.Rand(3, 4.5))
				p:SetStartAlpha(255); p:SetEndAlpha(0)
				p:SetStartSize(R * math.Rand(0.01, 0.025)); p:SetEndSize(R * 0.01)
				p:SetRoll(math.Rand(0, 360)); p:SetRollDelta(math.Rand(-5, 5))
				p:SetColor(60, 52, 42)
			end
		end
	end
	-- big burning pieces of the hull
	for i = 1, 12 do
		local sp = inShip(0.7)
		addChunk(self.Chunks, sp, ((sp - c):GetNormalized() + VectorRand() * 0.4):GetNormalized() * R * math.Rand(0.6, 1.4), R * 0.08, math.Rand(3, 4.2))
	end

	-- the flash: only 0.3 s, for everyone who sees it (nearer = brighter)
	local eye = EyePos()
	local dist = eye:Distance(c)
	local seen = dist < R * 1.5 or ((c - eye):GetNormalized():Dot(EyeVector()) > 0.2 and dist < ringMax * 4)
	if (seen) then
		local hid = "AGPHatakFlash" .. self.LightId
		local strength = math.Clamp(1 - dist / (ringMax * 4), 0.25, 0.9)
		local t0 = CurTime()
		hook.Add("RenderScreenspaceEffects", hid, function()
			local f = (CurTime() - t0) / 0.3
			if (f >= 1 or f < 0) then hook.Remove("RenderScreenspaceEffects", hid) return end
			local a = strength * (1 - f) ^ 2
			DrawColorModify({ ["$pp_colour_addr"] = a, ["$pp_colour_addg"] = a * 0.95, ["$pp_colour_addb"] = a * 0.85, ["$pp_colour_brightness"] = 0,
				["$pp_colour_contrast"] = 1, ["$pp_colour_colour"] = 1, ["$pp_colour_mulr"] = 0, ["$pp_colour_mulg"] = 0, ["$pp_colour_mulb"] = 0 })
		end)
		timer.Simple(1, function() hook.Remove("RenderScreenspaceEffects", hid) end)
	end

	-- sounds (the game's own): the rumble at once, the blast when its sound arrives, the wave when the ring passes
	self.Dist = dist
	if (dist < ringMax * 4) then
		surface.PlaySound("ambient/explosions/exp1.wav")
		timer.Simple(dist / 18000, function()
			if (dist < ringMax * 1.5) then surface.PlaySound("ambient/explosions/explode_6.wav")
			elseif (IsValid(LocalPlayer())) then LocalPlayer():EmitSound("ambient/explosions/explode_6.wav", 75, 100, math.Clamp(ringMax * 1.5 / dist, 0.25, 1)) end
		end)
	end
	self.WaveDue = dist < ringMax
end

function EFFECT:Think()
	local now, dt = CurTime(), FrameTime()
	local em = self.Em
	local alive = moveChunks(self.Chunks, em, dt)
	if (self.End) then
		local t = now - self.T0
		-- the light of the fireball, fading with it
		local light = DynamicLight(self.LightId)
		if (light and t < 3) then
			light.pos = self.C
			light.r, light.g, light.b = 255, 140, 60
			light.brightness = 6 * (1 - t / 3)
			light.size = self.RingMax * 1.2
			light.decay = 0
			light.dietime = now + 0.1
		end
		if (self.WaveDue and self.RingMax / 2 * t >= self.Dist) then
			self.WaveDue = false
			surface.PlaySound("ambient/levels/streetwar/city_battle11.wav")
		end
		-- smoke left behind once the fire fades
		if (em and not self.Smoked and t > 1.4) then
			self.Smoked = true
			for i = 1, 22 do
				local d = VectorRand():GetNormalized()
				local p = em:Add(SMOKE[math.random(#SMOKE)], self.C + d * self.R * math.Rand(0.3, 0.8))
				if (p) then
					local life, s0, s1 = math.Rand(4, 6.5), self.R * math.Rand(0.5, 0.7), self.R * math.Rand(1.0, 1.4)
					p:SetVelocity(d * self.R * math.Rand(0.1, 0.3))
					p:SetAirResistance(10)
					p:SetDieTime(life)
					p:SetStartAlpha(math.random(70, 110)); p:SetEndAlpha(0)
					p:SetStartSize(s0); p:SetEndSize(s1)
					staysAbove(p, self.FloorAt(self.C + d * self.R * 0.6), s0, s1, life)
					p:SetRoll(math.Rand(0, 360)); p:SetRollDelta(math.Rand(-0.2, 0.2))
					local c = math.random(35, 55)
					p:SetColor(c, c * 0.95, c * 0.9)
				end
			end
		end
	else
		-- the crack: flames licking out while the ship is still there
		local ship = self.Ship
		if (IsValid(ship) and self.LPos) then
			self.WPos = ship:LocalToWorld(self.LPos)
			self.WN = (ship:LocalToWorld(self.LPos + self.LN) - self.WPos):GetNormalized()
			self.DieAt = math.max(self.DieAt, now + 0.6)
			if (em and now >= (self.NextLick or 0)) then
				self.NextLick = now + 0.12
				local p = em:Add(flame(), self.WPos + self.WN * self.R * 0.1)
				if (p) then
					p:SetVelocity(ship:GetVelocity() + (self.WN + VectorRand() * 0.3):GetNormalized() * self.R * math.Rand(0.4, 0.9))
					p:SetDieTime(math.Rand(0.4, 0.7))
					p:SetStartAlpha(220); p:SetEndAlpha(0)
					p:SetStartSize(self.R * 0.28); p:SetEndSize(self.R * 0.08)
					p:SetRoll(math.Rand(0, 360)); p:SetRollDelta(math.Rand(-2, 2))
					p:SetColor(255, math.random(130, 180), 70)
				end
			end
			local r = self.R
			self:SetRenderBoundsWS(self.WPos - Vector(r, r, r) * 3, self.WPos + Vector(r, r, r) * 3)
		elseif (self.LPos and not self.GoneAt) then
			self.GoneAt = now
		end
	end
	if (now < self.DieAt or alive) then return true end
	if (em) then AGP.FinishEmitter(em); self.Em = nil end
	for _, c in ipairs(self.Chunks) do if (IsValid(c.m)) then c.m:Remove() end end
	return false
end

function EFFECT:Render()
	if (AGP and AGP.SkyView) then return end   -- (not once more in the map's 3D sky)
	AGP.DrawBigSmoke(self.Em)
	local now = CurTime()
	if (self.End) then
		local t = now - self.T0
		-- the flash at the heart (0.3 s), then the orange glow of the fireball fading with it
		render.SetMaterial(GLOW)
		-- (drawn over the ground as far as the ship's middle can be seen: the ground cut them off in a straight line)
		self.Vis = self.Vis or util.GetPixelVisibleHandle()
		local seen = util.PixelVisible(self.C, self.R * 0.4, self.Vis)
		if (t < 1.5 and seen > 0) then
			cam.IgnoreZ(true)
			if (t < 0.3) then
				local s = self.R * (3 + t * 6)
				render.DrawSprite(self.C, s, s, Color(255, 250, 235, 255 * (1 - t / 0.3) * seen))
			end
			local f = t / 1.5
			local s = self.R * (2.2 + f * 1.2)
			render.DrawSprite(self.C, s, s, Color(255, 140, 50, 170 * (1 - f) ^ 2 * seen))
			cam.IgnoreZ(false)
		end
		-- the shock wave bending the light as it passes (the pack's refract ring)
		if (t < 2 and RING) then
			local rr = self.RingMax * t / 2 * 2
			render.UpdateRefractTexture()
			RING:SetFloat("$refractamount", 0.08 * (1 - t / 2))
			render.SetMaterial(RING)
			AGP.NoFog(function()
				render.DrawQuadEasy(self.C, self.Ang:Up(), rr, rr, Color(255, 255, 255, 255), 0)
				render.DrawQuadEasy(self.C, -self.Ang:Up(), rr, rr, Color(255, 255, 255, 255), 0)
			end)
		end
		return
	end
	-- the glowing crack
	local wp = self.WPos
	if (not wp) then return end
	local fade = 1
	if (self.GoneAt) then fade = 1 - (now - self.GoneAt) / 0.5 end
	if (fade <= 0) then return end
	local fl = 0.8 + 0.2 * math.sin(now * 23 + self.Seed) * math.sin(now * 7.3 + self.Seed * 2)
	local grow = math.min(1, (now - self.T0) / 0.4)
	local s = self.R * 2 * fl * grow
	render.SetMaterial(GLOW)
	render.DrawSprite(wp + self.WN * self.R * 0.05, s, s, Color(255, 110, 35, 255 * fade))
	render.DrawSprite(wp + self.WN * self.R * 0.05, s * 0.45, s * 0.45, Color(255, 200, 120, 255 * fade))
end
