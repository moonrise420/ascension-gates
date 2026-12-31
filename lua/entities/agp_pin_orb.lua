--[[
	The orb - Ascension Gates' own code and models, after "Message in a Bottle": press E and it wakes up; a few seconds later its rods shoot
	out, into the floor, the walls and through whoever stands in its sight, and nail them to the next wall - or to the edge of the map when
	nothing is in the way. The blue veins of what lives in it spread over the wall and over the pinned: they weaken the pinned and hurt
	whoever stands in them; a loose thing a rod has hit is held fast. Shooting at it only feeds it. Its rods are solid.
	It lets go when somebody who is free holds E on it for a moment, when a Stargate near it opens a way out (it flies round to the front
	of it, through it and lies still on the other side), after a while, or by Wire. A pinned player can struggle loose, and nothing on the screen says how (agp_orb_free).
	Wire: Wake, Release / Pinned (how many), Awake. Server settings: agp_orb_time, agp_orb_kill, agp_orb_players, agp_orb_free.
]]
ENT.Type = "anim"
ENT.Base = "base_anim"
if (StarGate and StarGate.LifeSupportAndWire) then StarGate.LifeSupportAndWire(ENT) end
ENT.PrintName = "Orb"
ENT.Author = "Ascension Gates"
ENT.Category = "Ascension Gates"
if (SGLanguage ~= nil and SGLanguage.GetMessage ~= nil) then
	ENT.PrintName = SGLanguage.GetMessage("ent_pin_orb")
	ENT.Category = SGLanguage.GetMessage("entity_main_cat")
end
ENT.Spawnable = false   -- in our own spawn tab
ENT.AdminSpawnable = false
list.Set("CAP.Entity", ENT.PrintName, ENT)
ENT.RenderGroup = RENDERGROUP_BOTH
ENT.Model = "models/agp/wishes/pin_orb.mdl"

local QUIET, WAKING, OUT, HOME = 0, 1, 2, 3
local WAKE_TIME, SIGHT, MOST, FLY, HOLD_TIME, GATE_NEAR = 4, 900, 5, 2600, 2.5, 700
local HEIGHT = 58            -- it hangs this high over the floor on its rods
local TRIES = 10             -- so many presses of E tear a pinned player loose
local GROW = 100             -- seconds until the veins have spread all over
local WAKE_SND, OUT_SND, PIN_SND = "weapons/naquada_charge.wav", "agp/wishes/orb_rods_out_short.wav", "weapons/crossbow/hit1.wav"
local HUM_SND, IN_SND, HOME_SND = "tech/telchak_loop.wav", "npc/roller/mine/rmine_blades_in1.wav", "glebqip/energy_big.wav"
local FLY_ROD = 2600   -- (as fast as its rods fly)
local HOME_SPEED = 260
local RISE = 1.1             -- the last seconds of its waking, in which it rises
-- where its rods come out: the eight stubs of the ball (in its own axes), and as many between them
local STUBS = { Vector(0.099, 0.05, 0.994), Vector(0.823, 0.201, 0.532), Vector(-0.3, 0.8, 0.52), Vector(-0.72, -0.5, 0.48),
	Vector(0.349, -0.848, 0.399), Vector(0.551, 0.651, -0.521), Vector(-0.798, 0.249, -0.549), Vector(0.05, -0.599, -0.799) }
local MORE = 8

if SERVER then
	AddCSLuaFile()
	local cvTime = CreateConVar("agp_orb_time", "120", FCVAR_ARCHIVE, "Orb: lets go of everybody by itself after so many seconds (0 = never)", 0, 3600)
	local cvKill = CreateConVar("agp_orb_kill", "0", FCVAR_ARCHIVE, "Orb: 1 = its veins can kill the pinned, 0 = they stop at 10 health", 0, 1)
	local cvPly = CreateConVar("agp_orb_players", "1", FCVAR_ARCHIVE, "Orb: 1 = pins players and NPCs, 0 = only NPCs", 0, 1)
	local cvFree = CreateConVar("agp_orb_free", "1", FCVAR_ARCHIVE, "Orb: 1 = a pinned player can struggle loose, 0 = somebody else has to help", 0, 1)

	local function snd(e, s, l, p) if (s ~= "") then e:EmitSound(s, l or 80, p or 100) end end
	local function hush(e, s) if (s ~= "") then e:StopSound(s) end end
	local function say(ply, mode, key, text, ...) if (AGP and AGP.SayAs and IsValid(ply) and ply:IsPlayer()) then AGP.SayAs(ply, mode, key, text, ...) end end

	function ENT:SpawnFunction(ply, tr, class)
		if (not tr.Hit) then return end
		local e = ents.Create(class)
		if (not IsValid(e)) then return end
		e:SetPos(tr.HitPos + tr.HitNormal * 14)
		e:Spawn()
		e:Activate()
		return e
	end

	function ENT:Initialize()
		self:SetModel(self.Model)
		self:PhysicsInit(SOLID_VPHYSICS)
		self:SetMoveType(MOVETYPE_VPHYSICS)
		self:SetSolid(SOLID_VPHYSICS)
		self:SetUseType(CONTINUOUS_USE)
		if (self.CreateWireInputs) then
			self:CreateWireInputs("Wake", "Release")
			self:CreateWireOutputs("Pinned", "Awake")
		end
		self.AGPRods, self.AGPPinned, self.AGPFast, self.AGPSpread = {}, {}, {}, 0
		self:AGPState(QUIET)
		local ph = self:GetPhysicsObject()
		if (IsValid(ph)) then ph:Wake() end
	end

	function ENT:AGPState(s)
		self.AGPIs, self.AGPSince = s, CurTime()
		self:SetNWInt("AGPState", s)
		self:SetSkin(s == HOME and 2 or s == QUIET and 0 or 1)
		if (self.SetWire) then self:SetWire("Awake", s ~= QUIET and 1 or 0) end
	end

	function ENT:TriggerInput(k, v)
		if (v <= 0) then return end
		if (k == "Wake") then self:AGPWake() elseif (k == "Release") then self:AGPRelease() end
	end

	function ENT:AGPWake()
		if (self.AGPIs ~= QUIET or CurTime() < (self.AGPRest or 0)) then return end
		self.AGPLift = nil
		self:AGPState(WAKING)
		snd(self, WAKE_SND)
	end

	-- E: wakes it up; held on it while it holds others: it listens, and lets go
	function ENT:Use(ply)
		if (not IsValid(ply) or not ply:IsPlayer() or ply.AGPOrb) then return end
		local now = CurTime()
		if (self.AGPIs == QUIET) then
			if (now - (self.AGPUsed or 0) > 0.3) then self:AGPWake() end   -- (a new press, not the one that made it let go)
		elseif (self.AGPIs == OUT) then
			-- (E still held from waking it: counted from the moment its rods came out)
			if (not self.AGPHeld or self.AGPHeld < self.AGPSince or now - (self.AGPUsed or 0) > 0.3) then self.AGPHeld = now end
			self:SetNWFloat("AGPListen", math.Clamp((now - self.AGPHeld) / HOLD_TIME, 0, 1))
			if (now - self.AGPHeld >= HOLD_TIME and now - self.AGPSince > HOLD_TIME) then self:AGPRelease() end
		end
		self.AGPUsed = now
	end

	-- whom can it reach?
	function ENT:AGPCan(e)
		if (e.AGPOrb or AGP.IsPhased and AGP.IsPhased(e)) then return false end
		if (e:IsPlayer()) then
			if (not cvPly:GetBool() or not e:Alive() or e.Stunned or e:InVehicle() or e:GetMoveType() == MOVETYPE_NOCLIP or e:GetObserverMode() ~= OBS_MODE_NONE) then return false end
			local owner = self.CPPIGetOwner and self:CPPIGetOwner()
			if (IsValid(owner) and owner ~= e and hook.Run("PlayerShouldTakeDamage", e, owner) == false) then return false end
		elseif (not e:IsNPC() or e:Health() <= 0 or e:GetMoveType() ~= MOVETYPE_STEP) then return false end
		if (hook.Run("AGP.OrbPin", self, e) == false) then return false end
		return not util.TraceLine({ start = self:GetPos(), endpos = e:WorldSpaceCenter(), filter = function(o) return o ~= self and o ~= e and o:GetClass() ~= "agp_pin_orb_rod" end, mask = MASK_SOLID }).Hit
	end

	function ENT:AGPRod(to, normal, victim)
		local r = ents.Create("agp_pin_orb_rod")
		if (not IsValid(r)) then return end
		r:SetPos(self:GetPos())
		r:SetAngles((to - self:GetPos()):Angle())
		r:Spawn()
		r:SetTo(to) r:SetOn(normal or vector_origin) r:SetBorn(CurTime()) r:SetOrb(self)
		if (IsValid(victim)) then r:SetVictim(victim) end
		self:DeleteOnRemove(r)
		self.AGPRods[#self.AGPRods + 1] = r
		return r
	end

	function ENT:AGPPin(e)
		local at = self:GetPos()
		local dir = e:WorldSpaceCenter() - at
		dir:Normalize()
		dir.z = math.Clamp(dir.z, 0.03, 0.3)
		dir:Normalize()
		local mn, mx = e:OBBMins(), e:OBBMaxs()
		mn, mx = Vector(math.max(mn.x, -16), math.max(mn.y, -16), 0), Vector(math.min(mx.x, 16), math.min(mx.y, 16), math.min(mx.z, 72))
		local function skip(o) return not (o == e or o == self or o:IsPlayer() or o:IsNPC() or o:GetClass() == "agp_pin_orb_rod") end
		local from = e:GetPos()
		local up = util.TraceHull({ start = from, endpos = from + Vector(0, 0, 20), mins = mn, maxs = mx, filter = skip, mask = MASK_PLAYERSOLID })   -- (off his feet)
		from = up.HitPos
		local tr = util.TraceHull({ start = from, endpos = from + dir * 32000, mins = mn, maxs = mx, filter = skip, mask = MASK_PLAYERSOLID })
		local place = tr.HitPos - dir * 1.5
		local chest = place + Vector(6 * dir.y, -6 * dir.x, (mx.z - mn.z) * 0.74)
		-- the rod goes on through him into what is behind him
		local d2 = chest - at
		d2:Normalize()
		local wall = util.TraceLine({ start = chest, endpos = chest + d2 * 90, filter = skip, mask = MASK_SOLID })
		local rod = self:AGPRod(wall.Hit and wall.HitPos or chest + d2 * 10, wall.Hit and not wall.HitSky and wall.HitNormal or nil, e)
		self.AGPPinned[e] = { from = from, to = place, t0 = CurTime(), time = math.max(0.05, from:Distance(place) / FLY), move = e:GetMoveType(), rod = rod, hurt = 0 }
		e.AGPOrb = self
		e:SetNWEntity("AGPOrb", self)
		if (e:IsPlayer()) then
			e:DropObject()
			e:ViewPunch(Angle(-14, 6, 0))
			if (cvFree:GetBool()) then say(e, "center", "agp_orb_pinned_free", "The orb has pinned you!")
			else say(e, "center", "agp_orb_pinned", "The orb has pinned you! Somebody has to hold %s on it - or open a Stargate near it.", "E") end
		else
			e:SetSchedule(SCHED_NPC_FREEZE)
		end
		e:SetMoveType(MOVETYPE_NONE)
		self:AGPHurt(e, 12)
		return true
	end

	function ENT:AGPHurt(e, n)
		if (not cvKill:GetBool()) then n = math.min(n, e:Health() - 10) end
		if (n <= 0) then return end
		local d = DamageInfo()
		local owner = self.CPPIGetOwner and self:CPPIGetOwner()
		d:SetDamage(n) d:SetDamageType(DMG_SHOCK) d:SetAttacker(IsValid(owner) and owner or self) d:SetInflictor(self) d:SetDamagePosition(e:WorldSpaceCenter())
		e:TakeDamageInfo(d)
	end

	function ENT:AGPFreeOne(e)
		local p = self.AGPPinned[e]
		self.AGPPinned[e] = nil
		if (not IsValid(e) or e.AGPOrb ~= self) then return end
		e.AGPOrb = nil
		e:SetNWEntity("AGPOrb", NULL)
		if (e:IsPlayer()) then
			if (e:Alive() and e:GetMoveType() == MOVETYPE_NONE) then e:SetMoveType(MOVETYPE_WALK) end
			e:SetLocalVelocity(vector_origin)
			e.AGPOrbFall = CurTime() + 12   -- (it had nailed him somewhere high up: this one fall does not hurt)
		else
			e:SetMoveType(p and p.move or MOVETYPE_STEP)
			e:SetCondition(68)   -- COND.NPC_UNFREEZE
		end
	end

	-- one more press of E by somebody it has pinned: the last one frees him alone, the others stay where they are
	function ENT:AGPTry(ply)
		local p = self.AGPPinned[ply]
		if (not p or not p.hit or not cvFree:GetBool()) then return end
		p.tries = (p.tries or 0) + 1
		ply:ViewPunch(Angle(-2.5, p.tries % 2 == 0 and 2 or -2, 0))
		if (p.tries < TRIES) then return end
		self:AGPFreeOne(ply)
		if (IsValid(p.rod)) then p.rod:AGPIn() end
		snd(ply, IN_SND, 75)
		self:AGPCount()
	end

	-- off the floor, as high as a man holds it, if there is room over it
	function ENT:AGPHigh()
		local at = self:GetPos()
		local down = util.TraceLine({ start = at, endpos = at - Vector(0, 0, HEIGHT), filter = self, mask = MASK_SOLID })
		if (not down.Hit) then return at end
		local up = util.TraceLine({ start = at, endpos = down.HitPos + Vector(0, 0, HEIGHT + 14), filter = self, mask = MASK_SOLID })
		return Vector(at.x, at.y, math.max(at.z, up.HitPos.z - 14))
	end

	function ENT:AGPShoot()
		self:AGPState(OUT)
		self.AGPSpread, self.AGPFedAt = 0, 0
		local ph = self:GetPhysicsObject()
		if (IsValid(ph)) then ph:EnableMotion(false) end
		self.AGPLift = nil
		local at = self:GetPos()
		snd(self, OUT_SND, 90)
		-- the nearest ones in its sight
		local who = {}
		for _, e in ipairs(ents.FindInSphere(at, SIGHT)) do if ((e:IsPlayer() or e:IsNPC()) and self:AGPCan(e)) then who[#who + 1] = e end end
		table.sort(who, function(a, b) return a:GetPos():DistToSqr(at) < b:GetPos():DistToSqr(at) end)
		for i = 1, math.min(MOST, #who) do self:AGPPin(who[i]) end
		-- and all its others, to every side: each stub of the ball, and as many between them
		local dirs = {}
		for i, v in ipairs(STUBS) do dirs[i] = self:LocalToWorld(v) - at dirs[i]:Normalize() end
		for _ = 1, MORE do   -- (each where the widest gap is)
			local best, wide
			for _ = 1, 24 do
				local d, near = VectorRand(), -1
				d:Normalize()
				for _, o in ipairs(dirs) do near = math.max(near, d:Dot(o)) end
				if (not wide or near < wide) then best, wide = d, near end
			end
			dirs[#dirs + 1] = best
		end
		for i, d in ipairs(dirs) do
			local tr = util.TraceLine({ start = at, endpos = at + d * 2500, filter = function(o) return o ~= self and not o:IsPlayer() and not o:IsNPC() end, mask = MASK_SOLID })
			if (tr.Hit and not tr.HitSky) then
				self:AGPRod(tr.HitPos, i % 2 == 1 and tr.HitNormal or nil)   -- (veins round every second one)
				self:AGPHoldFast(tr.Entity)
				local p = tr.HitPos
				if (i % 2 == 1) then timer.Simple(at:Distance(p) / FLY_ROD, function() sound.Play(PIN_SND, p, 75, math.random(94, 106)) end) end
			else
				local r = self:AGPRod(at + d * math.min(tr.Fraction * 2500, math.random(170, 420)))
				if (r) then r:SetOpen(true) end   -- (nothing there: it stands out into the air)
			end
		end
		if (HUM_SND ~= "") then self:EmitSound(HUM_SND, 70, 100) end
		self:AGPCount()
	end

	-- a loose thing one of its rods has hit stays where it is until it lets go
	function ENT:AGPHoldFast(e)
		if (not IsValid(e) or self.AGPFast[e] or e:IsVehicle()) then return end
		local ph = e:GetPhysicsObject()
		if (not IsValid(ph) or not ph:IsMotionEnabled()) then return end
		e:ForcePlayerDrop()
		ph:EnableMotion(false)
		self.AGPFast[e], e.AGPOrbFast = ph, true
	end

	-- the veins hurt whoever stands in them
	function ENT:AGPVeinsHurt()
		if (self.AGPSpread < 0.12) then return end
		local hurt = {}
		for _, r in ipairs(self.AGPRods) do
			if (IsValid(r) and not r:GetOn():IsZero()) then
				for _, e in ipairs(ents.FindInSphere(r:GetTo(), 20 + 90 * self.AGPSpread)) do
					if (not hurt[e] and not e.AGPOrb and (e:IsPlayer() and cvPly:GetBool() and e:Alive() and e:GetMoveType() ~= MOVETYPE_NOCLIP or e:IsNPC() and e:Health() > 0)
						and not (AGP.IsPhased and AGP.IsPhased(e))) then
						hurt[e] = true
						self:AGPHurt(e, 2 + 4 * self.AGPSpread)
					end
				end
			end
		end
	end

	function ENT:AGPCount() if (self.SetWire) then self:SetWire("Pinned", table.Count(self.AGPPinned)) end end

	function ENT:AGPRelease(home)
		if (self.AGPIs ~= OUT and self.AGPIs ~= WAKING) then return end
		local all = {}
		for e in pairs(self.AGPPinned) do all[#all + 1] = e end
		for _, e in ipairs(all) do self:AGPFreeOne(e) end
		for _, r in ipairs(ents.FindByClass("agp_pin_orb_rod")) do if (r:GetOrb() == self) then r:AGPIn() end end
		for e, ph in pairs(self.AGPFast) do if (IsValid(e)) then e.AGPOrbFast = nil if (IsValid(ph)) then ph:EnableMotion(true) ph:Wake() end end end
		self.AGPRods, self.AGPPinned, self.AGPFast = {}, {}, {}
		self.AGPRest = CurTime() + 3
		self:SetNWFloat("AGPListen", 0)
		self:SetNWFloat("AGPSpread", 0)
		hush(self, HUM_SND) hush(self, WAKE_SND)
		self:AGPCount()
		if (home) then
			self:AGPState(HOME)
			self.AGPHome, self.AGPWay, self.AGPGone = home, self:AGPWayRound(home), 0
			snd(self, HOME_SND, 85)
		else
			self:AGPState(QUIET)
			snd(self, IN_SND, 80)
			local ph = self:GetPhysicsObject()
			if (IsValid(ph)) then ph:EnableMotion(true) ph:Wake() end
		end
	end

	-- shots and blasts feed it; whoever shot is next
	function ENT:OnTakeDamage(d)
		if (self.AGPIs == QUIET) then self:TakePhysicsDamage(d) return end
		if (self.AGPIs ~= OUT) then return end
		self.AGPSpread = math.min(1, self.AGPSpread + math.min(d:GetDamage(), 60) / 600)
		self.AGPFedAt = CurTime()
		self:SetNWFloat("AGPFed", CurTime())
		local a = d:GetAttacker()
		if (IsValid(a) and a ~= self and (a:IsPlayer() or a:IsNPC()) and table.Count(self.AGPPinned) < MOST + 3 and a:GetPos():DistToSqr(self:GetPos()) < 2500 * 2500 and self:AGPCan(a)) then
			snd(self, OUT_SND, 90)
			self:AGPPin(a)
			self:AGPCount()
		end
	end

	-- the way to an open horizon: round the gate, if it is not in front of it, and then straight in from the front. A list of points.
	function ENT:AGPWayRound(h)
		local at, c, f, r, u = self:GetPos(), h:GetPos(), h:GetForward(), h:GetRight(), h:GetUp()
		local g = h:GetParent()
		local wide = (IsValid(g) and g:BoundingRadius() or 130) + 45
		local before = c + f * math.max(130, wide * 0.7)
		local x = (at - c):Dot(f)
		if (x > 40) then return { at, before, c } end
		local own = { [self] = true }
		local function mine(o) return not own[o] and not o:IsPlayer() and not o:IsNPC() and o ~= g and o:GetParent() ~= g end
		local side = at - c - f * x
		side:Normalize()
		local best, most
		for _, s in ipairs({ (side + u * 0.6):GetNormalized(), u, (u + r):GetNormalized(), (u - r):GetNormalized(), r, -r }) do
			local way = { at, c + f * math.min(x, -30) + s * wide, before + s * wide, before, c }
			local free = 0
			for i = 1, 3 do
				local tr = util.TraceHull({ start = way[i], endpos = way[i + 1], mins = Vector(-8, -8, -8), maxs = Vector(8, 8, 8), filter = mine, mask = MASK_SOLID })
				free = free + (tr.StartSolid and 0 or tr.Fraction)
			end
			if (free > 2.99) then return way end
			if (not most or free > most) then best, most = way, free end
		end
		return best
	end
	-- the place on that way after so many units, with round corners; true: it is at the end of the last bend
	function ENT:AGPOnWay(gone)
		local way = self.AGPWay
		local function at(s)
			for i = 1, #way - 1 do
				local l = way[i]:Distance(way[i + 1])
				if (s <= l) then return LerpVector(math.max(s, 0) / math.max(l, 1), way[i], way[i + 1]) end
				s = s - l
			end
			return way[#way]
		end
		local sum, long = Vector(), 0
		for i = -2, 2 do sum = sum + at(math.max(0, gone + i * math.min(20, gone / 2))) end
		for i = 1, #way - 2 do long = long + way[i]:Distance(way[i + 1]) end
		return sum / 5, gone > long + 45
	end

	-- an open way out near it?
	local function wayHome(self)
		for _, h in ipairs(ents.FindInSphere(self:GetPos(), GATE_NEAR)) do
			if (h:GetClass() == "event_horizon" and h.IsOpen and h:IsOpen() and IsValid(h.Target)) then
				local g = h:GetParent()
				if (IsValid(g) and g.IsStargate and g.Outbound) then return h end
			end
		end
	end

	function ENT:Think()
		local now = CurTime()
		if (self.AGPIs == WAKING) then
			-- in its last second it rises off the floor, so that none of its rods gets stuck there
			if (now - self.AGPSince >= WAKE_TIME - RISE) then
				if (not self.AGPLift) then self.AGPLift = { self:GetPos(), self:AGPHigh() } end
				local ph, k = self:GetPhysicsObject(), math.min(1, (now - self.AGPSince - WAKE_TIME + RISE) / RISE)
				if (IsValid(ph)) then ph:EnableMotion(false) end
				self:SetPos(LerpVector(k * k * (3 - 2 * k), self.AGPLift[1], self.AGPLift[2]))
			end
			if (now - self.AGPSince >= WAKE_TIME) then self:AGPShoot() end
			self:NextThink(now)
			return true
		elseif (self.AGPIs == OUT) then
			local dt = math.min(now - (self.AGPLast or now), 0.2)
			self.AGPSpread = math.min(1, self.AGPSpread + dt / GROW)
			for e, p in pairs(self.AGPPinned) do
				if (not IsValid(e) or e.AGPOrb ~= self or e:IsPlayer() and not e:Alive() or e:IsNPC() and e:Health() <= 0) then
					self:AGPFreeOne(e)
					if (IsValid(p.rod)) then p.rod:AGPIn() end
					self:AGPCount()
				else
					local k = math.min(1, (now - p.t0) / p.time)
					if (e:GetMoveType() ~= MOVETYPE_NONE) then e:SetMoveType(MOVETYPE_NONE) end
					e:SetPos(LerpVector(k, p.from, p.to))
					e:SetLocalVelocity(vector_origin)
					if (k >= 1 and not p.hit) then
						p.hit = true
						snd(e, PIN_SND, 85)
						if (e:IsPlayer()) then e:ViewPunch(Angle(10, -5, 4)) end
					end
					if (p.hit and now > p.hurt) then
						p.hurt = now + 4
						self:AGPHurt(e, 1 + 2 * self.AGPSpread)
					end
				end
			end
			self.AGPLast = now
			if (now > (self.AGPSlow or 0)) then
				self.AGPSlow = now + 0.5
				self:SetNWFloat("AGPSpread", math.Round(self.AGPSpread, 3))
				if (now - (self.AGPUsed or 0) > 0.4) then self:SetNWFloat("AGPListen", 0) end
				local t = cvTime:GetFloat()
				local h = now - self.AGPSince > 1.5 and wayHome(self)
				if (now > (self.AGPVeinsAt or 0)) then self.AGPVeinsAt = now + 1.5 self:AGPVeinsHurt() end
				if (h) then self:AGPRelease(h) elseif (t > 0 and now - self.AGPSince > t) then self:AGPRelease() end
			end
			self:NextThink(now)
			return true
		elseif (self.AGPIs == HOME) then
			-- round to the front of the gate; from there it is an ordinary thing that flies in, and the wormhole does the rest
			local h, ph = self.AGPHome, self:GetPhysicsObject()
			if (self.AGPIn) then
				local there = IsValid(h) and h.Target
				local out = self.AGPOut or IsValid(there) and self:GetPos():DistToSqr(there:GetPos()) < self:GetPos():DistToSqr(h:GetPos()) and now
				self.AGPOut = out or nil
				if (out and IsValid(ph)) then   -- (it comes out in front of the gate and slows down there)
					local v = ph:GetVelocity()
					ph:SetVelocity(v:GetNormalized() * math.min(v:Length(), HOME_SPEED * math.max(0, 1 - (now - out) / 1.2)))
				end
				if (out and now - out > 1.2 or now - self.AGPIn > 20 or not out and not IsValid(h)) then self:AGPRestNow()
				elseif (not out and IsValid(ph) and (self:GetPos() - h:GetPos()):Dot(h:GetForward()) > 0) then
					ph:SetVelocity((h:GetPos() - self:GetPos()):GetNormalized() * HOME_SPEED * 1.2)
				end
			elseif (not IsValid(h) or not h:IsOpen()) then self:AGPRestNow()
			else
				local dt = math.min(now - (self.AGPStep or now), 0.1)
				self.AGPGone = self.AGPGone + math.min(1, (now - self.AGPSince) / 1.5) * HOME_SPEED * dt
				local p, straight = self:AGPOnWay(self.AGPGone)
				self:SetPos(p)
				if (straight) then
					self.AGPIn = now
					if (IsValid(ph)) then ph:EnableMotion(true) ph:EnableGravity(false) ph:Wake() ph:SetVelocity((h:GetPos() - p):GetNormalized() * HOME_SPEED * 1.2) end
				end
			end
			self.AGPStep = now
			self:NextThink(now)
			return true
		end
		self:NextThink(now + 0.25)
		return true
	end

	-- home, or no way there any more: it lies down and sleeps
	function ENT:AGPRestNow()
		self.AGPIn, self.AGPOut, self.AGPStep, self.AGPHome, self.AGPWay = nil, nil, nil, nil, nil
		self.AGPRest = CurTime() + 3
		self:AGPState(QUIET)
		local ph = self:GetPhysicsObject()
		if (IsValid(ph)) then ph:EnableMotion(true) ph:EnableGravity(true) ph:AddAngleVelocity(-ph:GetAngleVelocity()) ph:Wake() end
	end

	function ENT:OnRemove()
		for e, ph in pairs(self.AGPFast or {}) do if (IsValid(e)) then e.AGPOrbFast = nil if (IsValid(ph)) then ph:EnableMotion(true) ph:Wake() end end end
		local all = {}
		for e in pairs(self.AGPPinned or {}) do all[#all + 1] = e end
		for _, e in ipairs(all) do self:AGPFreeOne(e) end
		hush(self, HUM_SND)
		if (StarGate and StarGate.WireRD) then StarGate.WireRD.OnRemove(self) end
	end
	function ENT:PreEntityCopy() if (StarGate and StarGate.WireRD) then StarGate.WireRD.PreEntityCopy(self) end end
	function ENT:PostEntityPaste(ply, ent, created) if (StarGate and StarGate.WireRD) then StarGate.WireRD.PostEntityPaste(self, ply, ent, created) end end
	duplicator.RegisterEntityClass("agp_pin_orb", function(ply, data)
		if (StarGate == nil or StarGate.CAP_GmodDuplicator == nil) then return end
		if (StarGate.NotSpawnable and StarGate.NotSpawnable("agp_pin_orb", ply)) then return end
		data.Skin = 0
		-- (copied while it held somebody it hung frozen in the air: the copy sleeps and falls)
		if ((data.AGPIs or 0) ~= 0) then for _, ph in pairs(data.PhysicsObjects or {}) do ph.Frozen = false end end
		return StarGate.CAP_GmodDuplicator(ply, data)
	end, "Data")

	-- the pinned: no noclip, and a dead or new-born one is free
	hook.Add("PlayerNoClip", "AGP.PinOrb", function(ply, on) if (on and IsValid(ply.AGPOrb)) then return false end end)
	-- (nobody moves it while its rods are out, nor what they hold)
	local function fast(_, e) if (e:GetClass() == "agp_pin_orb" and e.AGPIs == OUT or e.AGPOrbFast) then return false end end
	hook.Add("PhysgunPickup", "AGP.PinOrb", fast)
	hook.Add("GravGunPickupAllowed", "AGP.PinOrb", fast)
	hook.Add("GravGunPunt", "AGP.PinOrb", fast)
	hook.Add("CanPlayerUnfreeze", "AGP.PinOrb", fast)
	hook.Add("CanPlayerEnterVehicle", "AGP.PinOrb", function(ply) if (IsValid(ply.AGPOrb)) then return false end end)
	local function off(ply) if (IsValid(ply.AGPOrb) and ply.AGPOrb.AGPFreeOne) then ply.AGPOrb:AGPFreeOne(ply) end end
	hook.Add("PlayerSpawn", "AGP.PinOrb", off)
	hook.Add("KeyPress", "AGP.PinOrb", function(ply, key) if (key == IN_USE and IsValid(ply.AGPOrb) and ply.AGPOrb.AGPTry) then ply.AGPOrb:AGPTry(ply) end end)
	hook.Add("EntityTakeDamage", "AGP.PinOrb", function(e, d)
		if (e:IsPlayer() and d:IsFallDamage() and CurTime() < (e.AGPOrbFall or 0)) then e.AGPOrbFall = nil return true end
	end)
end

if CLIENT then
	local GLOW = Material("sprites/light_glow02_add")

	function ENT:Draw() self:DrawModel() end

	function ENT:DrawTranslucent()
		local s = self:GetNWInt("AGPState", QUIET)
		if (s == QUIET) then return end
		local at, now = self:GetPos(), CurTime()
		render.SetMaterial(GLOW)
		if (s == HOME) then
			render.DrawSprite(at, 150, 150, Color(235, 208, 157))
			render.DrawSprite(at, 60, 60, Color(255, 255, 245, 255))
			return
		end
		local k = s == WAKING and 0.5 + 0.5 * math.sin(now * 14) or 0.25 + self:GetNWFloat("AGPSpread", 0) * 0.6 + 0.08 * math.sin(now * 3)
		local fed = math.max(0, 1 - (now - self:GetNWFloat("AGPFed", 0)) / 0.5)
		local b = math.min(1, 0.25 + 0.75 * k + fed)   -- (additive: dimmed by its colour, alpha does nothing)
		render.DrawSprite(at, 60 + 60 * fed, 60 + 60 * fed, Color(90 * b, 130 * b, 255 * b))
	end

	function ENT:Think()
		local s = self:GetNWInt("AGPState", QUIET)
		if (s == QUIET or self:IsDormant()) then return end
		local d = DynamicLight(self:EntIndex())
		if (not d) then return end
		d.pos, d.decay, d.dietime = self:GetPos(), 900, CurTime() + 0.15
		if (s == HOME) then d.r, d.g, d.b, d.brightness, d.size = 255, 220, 160, 4, 420
		else d.r, d.g, d.b, d.brightness, d.size = 60, 100, 255, s == WAKING and 1.5 + math.sin(CurTime() * 14) or 1 + 2 * self:GetNWFloat("AGPSpread", 0), 260 end
	end

	-- the pinned himself: blue veins grow into his sight, his strength leaves him
	local VEINS
	local function veins()
		VEINS = {}
		math.randomseed(4242)
		for i = 1, 26 do
			local side, u = i % 4, math.Rand(0.02, 0.98)
			local x, y, a = u, 0, 90
			if (side == 1) then x, y, a = u, 1, -90 elseif (side == 2) then x, y, a = 0, u, 0 elseif (side == 3) then x, y, a = 1, u, 180 end
			local line = { { x, y } }
			for _ = 1, math.random(5, 11) do
				a = a + math.Rand(-38, 38)
				local l = math.Rand(0.015, 0.05)
				x, y = x + math.cos(math.rad(a)) * l * 0.6, y + math.sin(math.rad(a)) * l
				line[#line + 1] = { x, y }
			end
			VEINS[i] = line
		end
		math.randomseed(os.time())
	end
	hook.Add("HUDPaintBackground", "AGP.PinOrb", function()
		local orb = LocalPlayer():GetNWEntity("AGPOrb")
		if (not IsValid(orb) or not LocalPlayer():Alive()) then return end
		local k = orb:GetNWFloat("AGPSpread", 0)
		if (not VEINS) then veins() end
		local w, h, now = ScrW(), ScrH(), CurTime()
		surface.SetDrawColor(0, 0, 10, 130 * k)
		surface.DrawRect(0, 0, w, h)
		for i, line in ipairs(VEINS) do
			local grown = math.Clamp((0.15 + k) * 1.5 - (i % 7) / 9, 0, 1) * (#line - 1)
			local a = 150 + 70 * math.sin(now * 2.2 + i)
			for n = 1, #line - 1 do
				if (n > grown) then break end
				local p, q = line[n], line[n + 1]
				for o = -1, 1 do
					surface.SetDrawColor(o == 0 and 150 or 40, o == 0 and 190 or 90, 255, o == 0 and a or a * 0.45)
					surface.DrawLine(p[1] * w + o, p[2] * h + o, q[1] * w + o, q[2] * h + o)
				end
			end
		end
	end)

	-- who holds E on it sees how far it is
	local function bar(k, text)
		local w = 260
		local x, y = ScrW() / 2 - w / 2, ScrH() * 0.6
		draw.RoundedBox(4, x, y, w, 26, Color(10, 14, 30, 190))
		if (k > 0) then draw.RoundedBox(4, x + 2, y + 2, (w - 4) * k, 22, Color(70, 120, 255, 220)) end
		draw.SimpleText(text, "DermaDefaultBold", ScrW() / 2, y + 13, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end
	hook.Add("HUDPaint", "AGP.PinOrb", function()
		local key = string.upper(input.LookupBinding("+use") or "E")
		if (IsValid(LocalPlayer():GetNWEntity("AGPOrb"))) then return end   -- (the pinned is told nothing)
		local e = LocalPlayer():GetEyeTrace().Entity
		if (IsValid(e) and e:GetClass() == "agp_pin_orb_rod") then e = e:GetOrb() end
		if (not IsValid(e) or e:GetClass() ~= "agp_pin_orb" or e:GetNWInt("AGPState", QUIET) ~= OUT or EyePos():DistToSqr(e:GetPos()) > 130 * 130) then return end
		bar(e:GetNWFloat("AGPListen", 0), AGP.L("agp_orb_hold", "Hold %s: let go", key))
	end)
end
