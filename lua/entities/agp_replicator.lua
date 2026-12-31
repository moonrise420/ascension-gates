--[[
	Replicator (Ascension Gates): the bug. Model: "Replicator SG1" by TaurWing (Sketchfab, CC BY 4.0), legs put on
	bones by us. It walks on its 4 legs (no navmesh needed: a physics body held upright on the ground by a shadow
	controller, the legs are bones moved on the client) and it thinks:
	- the swarm shares what it finds: metal one bug sees, all know (at most two eat the same prop);
	- it hunts in packs: bugs that attack the same target come from different sides and leap at it;
	- it adapts: every time a kind of damage takes one apart, the whole swarm takes less of it (like in the series);
	- it keeps away from a player holding the anti-replicator gun, unless it is already attacking;
	- it eats loose metal props (agp_rep_eat); 12 blocks' worth = a new Replicator, or it carries the metal to its Queen;
	- shot apart it falls into its blocks, which crawl together and rebuild it; the ARG / Dakara weapon: dead blocks.
	The Queen (agp_replicator_queen) is this entity with other numbers. The swarm logic is in lua/autorun/agp_replicators.lua.
]]
local function L(key, fallback, ...)
	if (AGP and AGP.L) then return AGP.L(key, fallback, ...) end
	return fallback
end

ENT.Type = "anim"
ENT.Base = "base_anim"
ENT.PrintName = L("agp_ent_rep_bug", "Replicator")
ENT.Author = "TaurWing (model), Ascension Gates"
ENT.Category = "Replicators"
ENT.Spawnable = false   -- in our own spawn tab (Ascension Gates), not the Entities tab
ENT.AdminSpawnable = false
ENT.AGPReplicator = true
list.Set("CAP.Entity", ENT.PrintName, ENT)
-- the kill feed names the attacker by its class: "Replicator" in the player's language, not "agp_replicator"
if (CLIENT) then language.Add("agp_replicator", ENT.PrintName) end

-- numbers (the Queen overrides them)
ENT.RepModel = "models/agp_replicator/agp_replicator.mdl"
ENT.RepKind = "bugs"
ENT.RepHealth = 60
ENT.RepSpeed = 170          -- units per second
ENT.RepTurn = 300           -- degrees per second
ENT.RepBite = 7
ENT.RepReach = 30           -- bite reach from its centre
ENT.RepSight = 800          -- sees players / NPCs this far
ENT.RepSmell = 1500         -- finds metal this far (was 1000)
ENT.RepBlocks = 12          -- blocks it falls into
ENT.RepMass = 40
ENT.RepLeap = true          -- jumps at its target
ENT.RepClimb = true         -- walks on walls and ceilings like a spider
ENT.RepRadius = 18          -- half its length (climbing: how far ahead it feels for a wall)
ENT.RepFallBreak = 750      -- landing faster than this (a long fall) bursts it into blocks
ENT.RepWalkSound = "agp_replicator/rep_walk_loop.wav"
-- played when it turns on the spot
ENT.RepTurnSound = "agp_replicator/rep_turn.wav"
ENT.RepStride = 11          -- client: leg cycle length
ENT.RepSwing = 22           -- client: leg swing / lift (degrees)
ENT.RepLift = 16
ENT.RepLegs = { "leg_l1", "leg_r1", "leg_l2", "leg_r2" }
ENT.RepGait = { leg_l1 = 0, leg_r2 = 0, leg_r1 = 1, leg_l2 = 1 }   -- diagonal pairs, like a trotting animal
-- client: where each leg's hip and foot are in the model (its source) - each foot finds its own ground (ENT:ClFeet)
--
ENT.RepFeet = {
	HIP = { leg_l1 = Vector(0.2282, 3.2138, 11.0095), leg_l2 = Vector(0.1014, 9.1825, 11.0095), leg_r1 = Vector(-0.2281, 3.2138, 11.0095), leg_r2 = Vector(-0.1014, 9.1824, 11.0095) },
	FOOT = { leg_l1 = Vector(6.9142, -14.5892, 0.0337), leg_l2 = Vector(18.4658, 14.1183, 0.0337), leg_r1 = Vector(-6.7184, -14.6605, 0.0337), leg_r2 = Vector(-18.5197, 13.917, 0.0337) },
}

-- Replicator bodies do not push each other - they keep their distance by their own rule (Think) - pushed bodies
-- knocked the waiting ones off a narrow roof at a bridge, and the physics paid for every shove. Bugs and Queens
-- only; players, props and the world as before.
--
hook.Add("ShouldCollide", "AGPRepBodies", function(a, b)
	if (a.AGPReplicator and b.AGPReplicator and a.RepKind and b.RepKind) then return false end
end)

if SERVER then
	AddCSLuaFile()
	include("agp_replicators/sv_bug.lua")   -- (the server part; no file over 64 KB packed reaches the players)
end

if CLIENT then
	-- looping sounds (walking skitter by speed; the Queen's hum); only near the player
	-- the Replicators' walking sound is the series' sound of a GROUP walking (SG-1 5x01 37:22, centre channel).
	-- One loop per Replicator would stack a group on a group, so only the two walking ones nearest to the player play
	-- it: one alone quietly, the more walk near the player the louder. The ones the player does not see (behind him,
	-- behind a wall) are not drawn, so Draw cannot feed their sound: pickVoices measures how fast those move
	-- and feeds it (before this their loop simply held its last volume).
	--
	local GROUP_SND, VOICES = "agp_replicator/rep_walk_loop.wav", 2
	local walkers, voiceGain, nextPick, lastPick = {}, 0.55, 0, 0
	local nextTurnSnd = 0
	local loops
	local function pickVoices()
		local now = RealTime()
		if (now < nextPick) then return end
		local lp = LocalPlayer()
		if (not IsValid(lp)) then return end
		local dt = math.max(now - lastPick, 0.05)
		nextPick, lastPick = now + 0.15, now
		local eye, moving, unseen = lp:GetPos(), {}, {}
		for e, w in pairs(walkers) do
			if (not IsValid(e)) then
				walkers[e] = nil
			else
				local p = e:GetPos()
				if (now - (w.t or 0) > 0.3) then
					local spd = (e:IsDormant() or not w.p) and 0 or p:Distance(w.p) / dt
					w.w = Lerp(0.5, w.w or 0, math.Clamp(spd / 40, 0, 1))
					w.r = Lerp(0.5, w.r or 0, math.min(spd / e.RepSpeed, 1.3))
					unseen[#unseen + 1] = e
				end
				w.p, w.d = p, eye:DistToSqr(p)
				if (w.w > 0.1) then moving[#moving + 1] = e end
				e.ClVoice = nil
			end
		end
		table.sort(moving, function(x, y) return walkers[x].d < walkers[y].d end)
		for i = 1, math.min(VOICES, #moving) do moving[i].ClVoice = true end
		voiceGain = math.Clamp(0.55 + 0.09 * (#moving - 1), 0.55, 1)
		for _, e in ipairs(unseen) do loops(e, walkers[e].w, true, walkers[e].r) end
	end
	hook.Add("Think", "AGP.Rep.WalkVoices", pickVoices)

	function loops(ent, walk, unseen, rate)
		local near = LocalPlayer():GetPos():DistToSqr(ent:GetPos()) < 4000 * 4000   -- (was 1500: cut off while still loud, AGP.Rep.SndLvl)
		ent.ClSnd = ent.ClSnd or {}
		local vol = walk > 0.1 and 0.45 * walk or 0
		if (ent.RepWalkSound == GROUP_SND) then
			local w = walkers[ent]
			if (not w) then w = {}; walkers[ent] = w end
			w.w = walk
			if (not unseen) then w.t = RealTime() end
			pickVoices()
			vol = ent.ClVoice and vol * voiceGain or 0
		end
		-- the loop runs as fast as the legs: its own tempo (100) at the full speed RepSpeed - the legs' cycle is speed /
		-- RepStride, so both follow the same number. Within what still sounds like the same creature (60 .. 125).
		--
		--
		local list = { { ent.RepWalkSound, vol, math.Clamp(100 * (rate or walk), 60, 125) } }
		if (ent.RepHumSound) then list[2] = { ent.RepHumSound, 0.5, 100 } end
		for i, d in ipairs(list) do
			local s = ent.ClSnd[i]
			if (near and d[2] > 0) then
				if (not s) then s = CreateSound(ent, d[1]); s:SetSoundLevel(AGP.Rep.SndLvl(i == 1 and (ent.RepWalkLevel or 62) or 70)); ent.ClSnd[i] = s end
				if (not s:IsPlaying()) then s:PlayEx(0, d[3]) end
				s:ChangeVolume(d[2], 0.3); s:ChangePitch(d[3], 0.15)
			elseif (s and s:IsPlaying()) then
				s:ChangeVolume(0, 0.3)
				if (not near) then s:Stop() end
			end
		end
	end

	function ENT:OnRemove()
		for _, s in pairs(self.ClSnd or {}) do s:Stop() end
	end

	-- each foot on its own ground: the legs were one walking pose, the same on any ground - at a step down the front
	-- feet hung in the air, at a step up they went into it. Now each foot looks along the body's down for the ground
	-- under it and its leg turns (the same "lift" as walking) until the foot is on it: lower until contact, higher until
	-- free. Only near the player (1200), 10 times a second, smoothed.
	--
	local feetCv = CreateClientConVar("agp_rep_feet", "1", true, false, "Replicators: each foot finds its own ground (1) or the plain walking pose (0)")
	local FEET_MAX = 52   -- degrees a leg turns at most for its ground (40 lifted too little at a step)
	local function footAt(F, root, name, ang)
		local v = F.FOOT[name] - F.HIP[name]
		v:Rotate(ang)
		return root * (F.HIP[name] + v)   -- (the bone matrix carries the model's scale)
	end
	-- the lift that puts this foot "drop" units lower along up (negative: higher), within FEET_MAX: searched - how the
	-- leg's turn moves the foot depends on the leg and on the body's tilt
	local function liftFor(F, root, name, side, up, drop)
		local base = footAt(F, root, name, Angle(0, 0, 0)):Dot(up)
		local function lower(l) return base - footAt(F, root, name, Angle(l * side, 0, 0)):Dot(up) end
		local s = lower(FEET_MAX) > lower(-FEET_MAX) and 1 or -1   -- (the turn that lowers it: +lift or -lift)
		if drop < 0 then
			s, drop = -s, -drop
			lower = function(l) return footAt(F, root, name, Angle(l * side, 0, 0)):Dot(up) - base end
		end
		if lower(s * FEET_MAX) <= drop then return s * FEET_MAX end
		local lo, hi = 0, FEET_MAX
		for _ = 1, 8 do
			local m = (lo + hi) * 0.5
			if lower(s * m) < drop then lo = m else hi = m end
		end
		return s * (lo + hi) * 0.5
	end
	function ENT:ClFeet()
		local f = self.ClFeetT
		if (not f) then f = { t = 0, want = {}, cur = {} }; self.ClFeetT = f end
		local F = self.RepFeet
		local now = RealTime()
		local lp = LocalPlayer()
		local d2 = IsValid(lp) and lp:GetPos():DistToSqr(self:GetPos()) or 1e12
		local near = F and feetCv:GetBool() and d2 < 1200 * 1200 and not IsValid(self:GetParent())
		if (near and now > f.t) then
			-- (10 times a second within 500, 4 times further out - 60 bugs round the player cost 7 ms a frame)
			local close = d2 < 500 * 500
			f.t = now + (close and 0.1 or 0.25)
			local root = self:GetBoneMatrix(0)
			if (root) then
				local up = self:GetUp()
				local sc = self:GetModelScale() or 1
				-- each foot feels from higher up (30, a stair step), and while it walks also a little ahead of itself -
				-- the step before it reaches it lifts it, the higher ground of the two wins
				--
				local fwd = close and (self.ClSpd or 0) > 20 and self:GetForward() or nil   -- (ahead: only close by)
				local function filt(e) return e ~= self and not e.AGPReplicator end
				local function dropAt(foot, p)
					local tr = util.TraceLine({ start = p + up * 30 * sc, endpos = p - up * 22 * sc, mask = MASK_PLAYERSOLID, filter = filt })
					-- (started in something: a low overhang above - feel from just above the foot instead; solid there too:
					-- a tall step right at it)
					if (tr.StartSolid) then tr = util.TraceLine({ start = p + up * 12 * sc, endpos = p - up * 22 * sc, mask = MASK_PLAYERSOLID, filter = filt }) end
					if (tr.StartSolid) then return -30 * sc end
					if (tr.Hit) then return (foot - tr.HitPos):Dot(up) end
					return 22 * sc   -- (nothing: it reaches down as far as it goes, over an edge)
				end
				for _, name in ipairs(self.RepLegs) do
					if (F.HIP[name]) then
						local foot = footAt(F, root, name, Angle(0, 0, 0))
						local drop = dropAt(foot, foot)
						if (fwd) then drop = math.min(drop, dropAt(foot, foot + fwd * 12 * sc)) end
						-- (a foot within 1.5 of its ground stays as it was: no twitching on even ground)
						f.want[name] = math.abs(drop) < 1.5 and 0 or liftFor(F, root, name, name:find("_l") and 1 or -1, up, drop)
					end
				end
			end
		elseif (not near) then
			f.want = {}
		end
		local dt = math.max(FrameTime(), 0.001)
		for _, name in ipairs(self.RepLegs) do
			f.cur[name] = Lerp(math.min(1, dt * 10), f.cur[name] or 0, f.want[name] or 0)
		end
		return f.cur
	end

	-- legs: in pairs / threes while it walks (speed from how far it moved), a slow twitch while it stands, a fast
	-- flailing while it falls or lies on its back
	function ENT:Draw()
		if (not self.ClCC) then self.ClCC = true self:SetCustomCollisionCheck(true) end   -- (the same rule on the client)
		local dt = math.max(FrameTime(), 0.001)
		local pos = self:GetPos()
		-- speed over the last 0.3 s, not from one frame to the next: a body that jitters in place (pressed against
		-- something) moved a little every frame, and its legs ran on the spot
		local now = RealTime()
		self.ClHist = self.ClHist or {}
		local h = self.ClHist
		if (not h[#h] or now - h[#h].t > 0.05) then h[#h + 1] = { t = now, p = pos } end
		while (#h > 2 and now - h[2].t > 0.3) do table.remove(h, 1) end
		local v = (#h > 1 and now - h[1].t > 0.02) and pos:Distance(h[1].p) / (now - h[1].t) or 0
		-- (turning on the spot moves the legs too - the Queen turned like a tank on still legs): how fast it turns,
		-- times half its length, counts as walking
		local yaw = self:GetAngles().y
		local turn = math.abs(math.AngleDifference(yaw, self.ClYaw or yaw)) / dt
		self.ClYaw = yaw
		self.ClTurn = Lerp(math.min(1, dt * 8), self.ClTurn or 0, math.min(turn, 360))
		-- turning on the spot has its own sound (not while it is carried, clings to someone, falls or lies on its back; one
		-- Replicator at most every 5 - 8 s, the swarm at most one in 2 s)
		if (self.RepTurnSound and self.ClTurn > 140 and v < 20 and now > (self.ClTurnSnd or 0) and now > nextTurnSnd and not IsValid(self:GetParent())
			and not self:GetNWBool("RepFall") and not self:GetNWBool("RepFlail")) then
			self.ClTurnSnd = now + math.Rand(5, 8); nextTurnSnd = now + 2
			self:EmitSound(self.RepTurnSound, AGP.Rep.SndLvl(62), math.random(97, 103), 0.55)
		end
		v = math.max(v, math.rad(self.ClTurn) * (self:OBBMaxs().x - self:OBBMins().x) * 0.5)
		self.ClSpd = Lerp(math.min(1, dt * 6), self.ClSpd or 0, math.min(v, self.RepSpeed * 1.3))
		self.ClPhase = (self.ClPhase or 0) + dt * self.ClSpd / self.RepStride * math.pi
		local flail = self:GetNWBool("RepFall") or self:GetNWBool("RepFlail")
		local walk = flail and 0 or math.Clamp(self.ClSpd / 40, 0, 1)
		self.ClBones = self.ClBones or {}
		local t = CurTime()
		local dbg = AGP and AGP.Rep and AGP.Rep.DebugPose   -- test pictures: { lift, swing }
		local feet = (not flail) and self:ClFeet() or nil   -- (each foot on its own ground: ENT:ClFeet)
		for i, name in ipairs(self.RepLegs) do
			local b = self.ClBones[name]
			if (b == nil) then b = self:LookupBone(name) or false; self.ClBones[name] = b end
			if (b) then
				local ph = self.ClPhase + self.RepGait[name] * math.pi
				local side = name:find("_l") and 1 or -1
				local twitch = (1 - walk) * math.sin(t * 2.3 + i * 1.7) * 3
				local swing = math.sin(ph) * self.RepSwing * walk + twitch
				local lift = math.max(0, math.cos(ph)) * self.RepLift * walk
				if (feet and feet[name]) then lift = lift + feet[name] end
				if (flail) then swing = math.sin(t * 23 + i * 1.9) * 28; lift = 10 + math.sin(t * 29 + i * 2.7) * 22 end
				if (dbg) then swing, lift = dbg[2], dbg[1] end
				self:ManipulateBoneAngles(b, Angle(lift * side, swing, 0), false)
			end
		end
		loops(self, flail and 0.6 or walk, false, flail and 1 or self.ClSpd / self.RepSpeed)
		self:DrawModel()
	end
end
