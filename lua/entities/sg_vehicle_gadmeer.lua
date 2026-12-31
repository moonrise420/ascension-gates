--[[
	The Gadmeer ship - Ascension Gates' own code and model, after the series ("Scorched Earth"): the ship that turns a whole world into
	another one. Everything the big ships share: agp_mothership_base.
	Mouse1: one heavy shot at the crosshair. Mouse2 (hold): a wall of fire falls from its underside and burns whatever is below.
]]
ENT.Type = "vehicle"
ENT.Base = "agp_mothership_base"
ENT.Spawnable = false -- in our spawn tab
ENT.PrintName = "Gadmeer Ship"
if (SGLanguage ~= nil and SGLanguage.GetMessage ~= nil) then ENT.PrintName = SGLanguage.GetMessage("ent_ship_gadmeer") end
ENT.WireDebugName = ENT.PrintName
ENT.Author = "Ascension Gates"
ENT.Category = "Ships"
if (SGLanguage ~= nil and SGLanguage.GetMessage ~= nil) then ENT.Category = SGLanguage.GetMessage("cat_capital_ship") end
list.Set("CAP.Entity", ENT.PrintName, ENT)
ENT.AGPModelPath = "models/agp/ships/gadmeer.mdl"
ENT.AGPLayout = "GadmeerShip"
ENT.AGPHull = 30000
ENT.AGPShieldHP, ENT.AGPShieldBeamTime = 34000, 34
--@NUMBERS (from the model's notes)
ENT.AGPShield = { model = "models/iziraider/shields/8x8x7.mdl", yaw = 0, offset = Vector(0, 0, -75), scale = Vector(0.455, 0.91, 0.225), bounds = Vector(910, 1820, 394), color = { 0.6, 0.8, 1 } }
ENT.AGPSpawnUp, ENT.AGPClear = 360, 1450
ENT.AGPBowAt = Vector(720, 0, -40)   -- the view on key 1: under the front rim, over the two lamps
ENT.AGPGuns = { Vector(394, 0, -179) }   -- on the keel, between and under the two blue lamps
-- the edge the fire falls from: along the lower front edge, from the ship's right to its left
local EDGE = {
	Vector(110, -1190, -30),
	Vector(131, -1105, -69),
	Vector(150, -1020, -98),
	Vector(167, -935, -122),
	Vector(183.4, -850, -143.1),
	Vector(200.2, -765, -164.5),
	Vector(214.5, -680, -183),
	Vector(226.4, -595, -198.7),
	Vector(236.3, -510, -211.9),
	Vector(244.2, -425, -222.7),
	Vector(250.4, -340, -231.3),
	Vector(254.9, -255, -237.9),
	Vector(257.9, -170, -242.4),
	Vector(259.5, -85, -245.1),
	Vector(260, 0, -246),
	Vector(259.5, 85, -245.1),
	Vector(257.9, 170, -242.4),
	Vector(254.9, 255, -237.9),
	Vector(250.4, 340, -231.3),
	Vector(244.2, 425, -222.7),
	Vector(236.3, 510, -211.9),
	Vector(226.4, 595, -198.7),
	Vector(214.5, 680, -183),
	Vector(200.2, 765, -164.5),
	Vector(183.4, 850, -143.1),
	Vector(167, 935, -122),
	Vector(150, 1020, -98),
	Vector(131, 1105, -69),
	Vector(110, 1190, -30),
}
--@END
ENT.AGPCamBack, ENT.AGPCamUp = 1.6, 0.35
ENT.AGPSpeeds = { 700, 400, 1100, 350, 350 }   -- (slow and heavy, as in the series)
ENT.AGPGunEvery, ENT.AGPGunDamage = 1.4, 900
ENT.AGPGunSound = "glider/hatak_blast.wav"
local REACH = 5000                -- the fire falls this far at most
local EVERY, HURT = 0.25, 45     -- s, damage each time
ENT.AGPFireEdge = EDGE
local WIDER = 420      -- the curtain gets this much wider on its way down, on each side

-- where the fire ends under a point of the edge; nil: nothing below in reach
local function floor(ship, p, filter)
	local from = ship:LocalToWorld(p)
	local tr = util.TraceLine({ start = from, endpos = from - Vector(0, 0, REACH), filter = filter, mask = MASK_SOLID })
	return from, tr.HitPos, tr
end

if SERVER then
	AddCSLuaFile()
	DEFINE_BASECLASS("agp_mothership_base")

	-- the wall of fire: its start, then the burning (repeats by itself), then its end
	local START_SND, BURN_SND, END_SND = "agp/wishes/gadmeer_fire_start_series.wav", "agp/wishes/gadmeer_fire_low_loop_series.wav", "agp/wishes/gadmeer_fire_end_series.wav"
	function ENT:AGPFireSound(on, removed)
		if (on) then
			self:StopSound(END_SND)
			self:EmitSound(START_SND, 105, 100, 1, CHAN_AUTO)
			if (self.AGPBurnSound) then self.AGPBurnSound:Stop() end
			self.AGPBurnSound = CreateSound(self, BURN_SND)
			self.AGPBurnSound:SetSoundLevel(105)
			self.AGPBurnSound:PlayEx(0, 100)
			self.AGPBurnSound:ChangeVolume(1, 2.5)
		else
			self:StopSound(START_SND)
			if (self.AGPBurnSound) then if (removed) then self.AGPBurnSound:Stop() else self.AGPBurnSound:FadeOut(0.8) end end
			if (not removed) then self:EmitSound(END_SND, 105, 100, 1, CHAN_AUTO) end
		end
	end

	function ENT:OnRemove()
		self:AGPFireSound(false, true)
		BaseClass.OnRemove(self)
	end

	function ENT:AGPSecond(pilot)
		local now = CurTime()
		local down = pilot and pilot:KeyDown(self.Vehicle, "TRACK") or self.WireSecond
		local on = down and true or false
		if (on ~= self:GetNWBool("AGPFire", false)) then
			self:SetNWBool("AGPFire", on)
			self.AGPFireAt = on and now or nil
			self:SetNWFloat("AGPFireAt", now)
			self:AGPFireSound(on)
		end
		if (not on or now < (self.AGPNextBurn or 0)) then return end
		self.AGPNextBurn = now + EVERY
		-- (it needs a moment to come down: 2200 units a second)
		local fallen = (now - self.AGPFireAt) * 2200
		local mine = function(e) return not (e == self or AGP.ShipPart and AGP.ShipPart(self, e)) end
		local ground = function(e) return mine(e) and not e:IsPlayer() and not e:IsNPC() end   -- (nobody holds the fire up)
		local hurt = {}
		local left = -self:GetRight()
		for i = 1, #EDGE - 1 do
			local from, at = floor(self, (EDGE[i] + EDGE[i + 1]) / 2, ground)
			local len = math.min(from.z - at.z, fallen)
			-- (as wide as it looks: the curtain spreads on its way down)
			local side = (i - 0.5) / (#EDGE - 1) * 2 - 1
			local spread = left * (side * WIDER)
			local a, c = from + Vector(0, 0, -20), from + spread - Vector(0, 0, len + 20)
			OrderVectors(a, c)
			for _, e in ipairs(ents.FindInBox(a - Vector(110, 110, 0), c + Vector(110, 110, 0))) do
				if (not hurt[e] and mine(e) and e ~= pilot and (e:IsPlayer() or e:IsNPC() or e:GetMoveType() == MOVETYPE_VPHYSICS)) then
					local at2 = e:WorldSpaceCenter()
					local low = math.Clamp((from.z - at2.z) / math.max(from.z - at.z, 1), 0, 1)
					local off = (at2 - from):Dot(left) - side * WIDER * low ^ 1.3
					if (math.abs(off) < 110 + math.min(e:BoundingRadius(), 300)) then hurt[e] = true end
				end
			end
		end
		local n, owner = 0, IsValid(pilot) and pilot or self:GetVar("Owner")
		for e in pairs(hurt) do
			local d = DamageInfo()
			d:SetDamage(HURT * self:AGPForce())
			d:SetDamageType(DMG_BURN)
			d:SetAttacker(IsValid(owner) and owner or self)
			d:SetInflictor(self)
			d:SetDamagePosition(e:WorldSpaceCenter())
			e:TakeDamageInfo(d)
			n = n + 1
			-- (a few of them go on burning; not a whole build at once)
			if (n <= 6 and not e:IsOnFire() and not e.NoDissolve and not e.IsStargate and self:AGPForce() > 0) then e:Ignite(4, 0) end
		end
	end

	if (StarGate and StarGate.CAP_GmodDuplicator) then
		duplicator.RegisterEntityClass("sg_vehicle_gadmeer", StarGate.CAP_GmodDuplicator, "Data")
	end
end

if CLIENT then
	ENT.Sounds = { Engine = Sound("agp/wishes/gadmeer_hum_loop_series.wav") }
	if (AGP and AGP.MothershipKeys) then AGP.MothershipKeys("GadmeerShip") end
	local FIRE, STREAK, GLOW = Material("agp/ships/gadmeer_fire"), Material("agp/ships/gadmeer_fire_streak"), Material("sprites/light_glow02_add")
	--[[
		The wall of fire. Thin streaks start at points along the edge (their own picture, 16 of them in turn), fan out and merge into
		the curtain: three sheets of rolling flame behind each other, each with its own tiling and speed, so that no pattern shows.
		The curtain gets wider and deeper on its way down, its sides and its falling front are ragged, its foot rolls outwards.
		All places are worked out once a frame into vectors that are kept (nothing is made per frame).
	]]
	local N = #EDGE
	local ROWS = { 0, 0.07, 0.26, 0.55, 0.86, 1 }      -- how far down, as a share of the fall
	local ROWA = { 0, 0.12, 0.85, 1, 0.9, 0.55 }          -- how dense there
	local NR = #ROWS
	local DEEP, ROLL = 100, 120                        -- units: sheets apart, the foot rolls outwards
	local STREAKS, FRAMES = 0.36, 16                   -- the streaks' share of the fall; their pictures
	local LAYERS = {
		{ off = -1, along = 0.137, down = 1 / 640, speed = 1.63, u0 = 0, a = 1 },
		{ off = 0, along = 0.093, down = 1 / 860, speed = 1.47, u0 = 0.37, a = 1 },
		{ off = 1, along = 0.171, down = 1 / 540, speed = 2.05, u0 = 0.71, a = 0.92 },
	}
	local SIDE, EDGEA, ROWW, ROWD = {}, {}, {}, {}
	for i = 1, N do
		local k = math.min(i - 1, N - i)
		SIDE[i] = (i - 1) / (N - 1) * 2 - 1
		EDGEA[i] = k == 0 and 0 or k == 1 and 0.3 or k == 2 and 0.7 or 1
	end
	for r = 1, NR do
		ROWW[r] = ROWS[r] ^ 1.3 * WIDER
		ROWD[r] = 0.4 + 0.8 * ROWS[r]
	end
	local PTS, ALPHA, LEN, LANDED = {}, {}, {}, {}
	for l = 1, 3 do
		PTS[l] = {}
		for i = 1, N do
			PTS[l][i] = {}
			for r = 1, NR do PTS[l][i][r] = Vector() end
		end
	end
	for i = 1, N do ALPHA[i] = {} end
	local sin, floor0 = math.sin, math.floor

	local function vert(p, u, v, a)
		mesh.Position(p)
		mesh.TexCoord(0, u, v)
		mesh.Color(255, 255, 255, a)
		mesh.AdvanceVertex()
	end

	-- the places and the density of every corner, for this frame
	local function shape(ship, tops, feet, a, now, falling)
		local f, l = ship:GetForward(), -ship:GetRight()
		local fx, fy, lx, ly = f.x, f.y, l.x, l.y
		for i = 1, N do
			local top, foot = tops[i], feet[i]
			local len, landed, side, ea = top.z - foot.z, LANDED[i], SIDE[i], EDGEA[i]
			LEN[i] = len
			for r = 1, NR do
				local t = ROWS[r]
				local wob = sin(now * 1.7 + i * 1.3 + r * 2.1) * 16 * t
				local wide = side * ROWW[r]
				local al = a * ea * ROWA[r]
				if (ea < 1) then al = al * (0.72 + 0.28 * sin(now * 4.3 + i * 2.7 + r * 1.9)) end          -- (ragged sides)
				if (not landed) then al = r == NR and 0 or r == NR - 1 and al * 0.45 or al end               -- (the falling front fades out)
				ALPHA[i][r] = al
				local z = top.z - t * len
				for k = 1, 3 do
					local off = LAYERS[k].off
					local deep = off * DEEP * ROWD[r] + wob
					if (r == NR and landed and falling) then deep = deep + off * ROLL end
					PTS[k][i][r]:SetUnpacked(top.x + lx * wide + fx * deep, top.y + ly * wide + fy * deep, (r == NR and landed and off ~= 0) and z + 28 or z)
				end
			end
		end
	end

	local function curtain(now, first, last, step, cap)
		mesh.Begin(MATERIAL_QUADS, (N - 1) * (NR - 1) * 3 + (NR - 1) * 2)
		for k = first, last, step do
			local L, P = LAYERS[k], PTS[k]
			local roll, la = now * L.speed, L.a
			for i = 1, N - 1 do
				local u0, u1 = i * L.along + L.u0, (i + 1) * L.along + L.u0
				local p0, p1, a0, a1 = P[i], P[i + 1], ALPHA[i], ALPHA[i + 1]
				local d0, d1 = LEN[i] * L.down, LEN[i + 1] * L.down
				for r = 1, NR - 1 do
					local t0, t1 = ROWS[r], ROWS[r + 1]
					vert(p0[r], u0, t0 * d0 - roll, a0[r] * la)
					vert(p1[r], u1, t0 * d1 - roll, a1[r] * la)
					vert(p1[r + 1], u1, t1 * d1 - roll, a1[r + 1] * la)
					vert(p0[r + 1], u0, t1 * d0 - roll, a0[r + 1] * la)
				end
			end
		end
		-- (the two ends are closed between the outer sheets: it has body from the side)
		for e = 1, 2 do
			local i = e == 1 and 2 or N - 1
			local d, roll = LEN[i] / 640, now * 1.63
			for r = 1, NR - 1 do
				local t0, t1 = ROWS[r], ROWS[r + 1]
				vert(PTS[1][i][r], 0.05, t0 * d - roll, ALPHA[i][r] * cap)
				vert(PTS[3][i][r], 0.05 + ROWD[r] * 0.2, t0 * d - roll, ALPHA[i][r] * cap)
				vert(PTS[3][i][r + 1], 0.05 + ROWD[r + 1] * 0.2, t1 * d - roll, ALPHA[i][r + 1] * cap)
				vert(PTS[1][i][r + 1], 0.05, t1 * d - roll, ALPHA[i][r + 1] * cap)
			end
		end
		mesh.End()
	end

	-- the streaks under the edge: the upper part of the middle sheet, cut again into three rows
	local SROW = { 0, 0.4, 1 }
	local SP = {}
	for i = 1, N do SP[i] = { Vector(), Vector(), Vector() } end
	local function streaks(tops, a, now)
		local P = PTS[2]
		for i = 1, N do
			local top, low = P[i][1], P[i][3]      -- (row 3 of the sheet lies at 0.26; the streaks reach to STREAKS)
			local k = STREAKS / ROWS[3]
			for r = 1, 3 do
				local t = SROW[r] * k
				SP[i][r]:SetUnpacked(top.x + (low.x - top.x) * t, top.y + (low.y - top.y) * t, top.z + (low.z - top.z) * t)
			end
		end
		mesh.Begin(MATERIAL_QUADS, (N - 1) * 2)
		for i = 1, N - 1 do
			local u0, u1 = (i - 1) * 0.15, i * 0.15
			local a0, a1 = a * EDGEA[i] * (0.85 + 0.15 * sin(now * 7 + i * 2.2)), a * EDGEA[i + 1] * (0.85 + 0.15 * sin(now * 7 + (i + 1) * 2.2))
			vert(SP[i][1], u0, 0.004, a0)
			vert(SP[i + 1][1], u1, 0.004, a1)
			vert(SP[i + 1][2], u1, 0.4, a1)
			vert(SP[i][2], u0, 0.4, a0)
			vert(SP[i][2], u0, 0.4, a0)
			vert(SP[i + 1][2], u1, 0.4, a1)
			vert(SP[i + 1][3], u1, 0.996, 0)
			vert(SP[i][3], u0, 0.996, 0)
		end
		mesh.End()
	end

	--@NUMBERS (from the model's notes): the lamps' glass, 10 in front of it; halo size and colour, core size and colour
	local LAMPS = {
		{ Vector(467.9, 222.4, -99.1), 360, Color(60, 100, 255), 150, Color(215, 230, 255) },
		{ Vector(467.9, -222.4, -99.1), 360, Color(60, 100, 255), 150, Color(215, 230, 255) },
		{ Vector(0, 0, -234.6), 420, Color(255, 130, 30), 170, Color(255, 220, 150) },
	}
	--@END
	local tint, spot = Color(0, 0, 0), Vector()
	local function lamps(ship)
		ship.AGPLampVis = ship.AGPLampVis or { util.GetPixelVisibleHandle(), util.GetPixelVisibleHandle(), util.GetPixelVisibleHandle() }
		for k, lamp in ipairs(LAMPS) do
			local pos = ship:LocalToWorld(lamp[1])
			local vis = util.PixelVisible(pos, 20, ship.AGPLampVis[k])
			if (vis > 0.01) then
				-- (this sprite ignores alpha: it is dimmed by its colour)
				local c = lamp[3]
				tint.r, tint.g, tint.b = c.r * vis, c.g * vis, c.b * vis
				render.DrawSprite(pos, lamp[2], lamp[2], tint)
				c = lamp[5]
				tint.r, tint.g, tint.b = c.r * vis, c.g * vis, c.b * vis
				render.DrawSprite(pos, lamp[4], lamp[4], tint)
			end
		end
	end

	local TOPS, FEET = {}, {}
	for i = 1, N do TOPS[i], FEET[i] = Vector(), Vector() end
	hook.Add("PostDrawTranslucentRenderables", "AGP.GadmeerFire", function(_, sky)
		if (sky) then return end
		for _, ship in ipairs(ents.FindByClass("sg_vehicle_gadmeer")) do
			if (ship:IsDormant() or ship:GetNoDraw()) then continue end   -- (out of this player's sight: its hull is not drawn either)
			local now = CurTime()
			if (ship:GetSkin() == 0) then
				render.SetMaterial(GLOW)
				lamps(ship)
			end
			local on = ship:GetNWBool("AGPFire", false)
			if (on) then ship.AGPFireSeen = now end
			local gone = now - (ship.AGPFireSeen or -10)
			if (gone < 2.6 and ship.AGPFeet) then
				local fallen = (now - ship:GetNWFloat("AGPFireAt", now)) * 2200
				for i, p in ipairs(EDGE) do
					local from, at = ship:LocalToWorld(p), ship.AGPFeet[i] or ship:LocalToWorld(p)
					if (on) then
						-- (the front comes down ragged: every strip a little ahead or behind, billowing)
						local reach = fallen * (0.88 + 0.12 * sin(now * 2.3 + i * 0.9) * sin(i * 0.37 + 1))
						LANDED[i] = from.z - reach <= at.z
						TOPS[i]:Set(from)
						FEET[i]:SetUnpacked(from.x, from.y, math.max(at.z, from.z - reach))
					else
						LANDED[i] = true
						TOPS[i]:SetUnpacked(from.x, from.y, math.max(at.z + 1, from.z - gone * 2200 * (0.9 + 0.05 * sin(i * 0.83 + 2) + 0.04 * sin(i * 0.37))))   -- (let go: the rest falls, its upper end ragged)
						FEET[i]:Set(at)
					end
				end
				local a = math.Clamp(1 - (gone - 1.6), 0, 1) * 255
				if (not on) then
					local high = 0
					for i = 1, N do high = math.max(high, TOPS[i].z - FEET[i].z) end
					a = a * math.Clamp((high - 30) / 420, 0, 1)      -- (let go: the rest goes out as it gets low)
				end
				shape(ship, TOPS, FEET, a, now, on)
				-- the sheet that is furthest from the eye first
				local near = (EyePos() - ship:GetPos()):Dot(ship:GetForward()) > 260
				-- (the closed ends are for who looks from the side; from the front they would be a bright line)
				local to = EyePos() - ship:GetPos()
				to.z = 0
				to:Normalize()
				local cap = math.Clamp((math.abs(to:Dot(ship:GetRight())) - 0.6) / 0.3, 0, 1)
				render.SetMaterial(FIRE)
				if (near) then curtain(now, 1, 3, 1, cap) else curtain(now, 3, 1, -1, cap) end
				if (on) then
					STREAK:SetInt("$frame", floor0(now * 18) % FRAMES)
					render.SetMaterial(STREAK)
					streaks(TOPS, a, now)
				end
				-- glow in the curtain and heat at its foot
				render.SetMaterial(GLOW)
				local k = a / 255
				for i = 3, N - 2, 4 do
					local s = LEN[i] * 0.55
					tint.r, tint.g, tint.b = 34 * k, 25 * k, 12 * k
					render.DrawSprite(PTS[2][i][4], s, s, tint)
				end
				for i = 2, N - 1, 2 do
					if (LANDED[i]) then
						local s = 560 + sin(now * 9 + i) * 60
						tint.r, tint.g, tint.b = 150 * k, 104 * k, 50 * k
						local p = PTS[2][i][NR]
						spot:SetUnpacked(p.x, p.y, p.z + 60)
						render.DrawSprite(spot, s * 1.5, s, tint)
					end
				end
			end
		end
	end)

	-- (called by the shared Think)
	function ENT:AGPClientThink()
		local now = CurTime()
		local on = self:GetNWBool("AGPFire", false)
		if (on and now > (self.AGPFeetAt or 0)) then
			self.AGPFeetAt = now + 0.06
			self.AGPFeet = {}
			for i, p in ipairs(EDGE) do
				local _, at = floor(self, p, function(e) return not (e == self or e:IsPlayer() or e:IsNPC() or AGP.ShipPart and AGP.ShipPart(self, e)) end)
				self.AGPFeet[i] = at
			end
			local mid = self.AGPFeet[math.random(2, #EDGE - 1)]
			local fallen = (now - self:GetNWFloat("AGPFireAt", now)) * 2200
			if (self:GetPos().z - mid.z < fallen and EyePos():DistToSqr(mid) < 36e6) then
				local fx = EffectData()
				fx:SetOrigin(mid)
				fx:SetNormal(self:GetForward())      -- (the flames roll away from the curtain, to both sides)
				fx:SetScale(1)
				util.Effect("agp_gadmeer_smoke", fx)
			end
		end
		if (on) then
			for k = 1, 3 do
				local at = self.AGPFeet and self.AGPFeet[k * 5]
				local d = at and DynamicLight(self:EntIndex() + k * 8192)
				if (d) then d.pos, d.r, d.g, d.b, d.brightness, d.size, d.decay, d.dietime = at + Vector(0, 0, 120), 255, 170, 80, 4, 1000, 1000, now + 0.15 end
			end
		end
	end
end
