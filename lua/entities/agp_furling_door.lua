--[[
	Furling Doorway - Ascension Gates' own code and models, after the series ("Paradise Lost"): a stone doorway with a round lock of
	eight crystals beside it. Two or more of them: every doorway has a code of four signs, carved under its locks. Turn the pointer to
	the four signs of another one: both doorways fill with light and whatever walks or is pushed through one comes out of the other.
	The middle of the lock takes the signs back, or shuts the doorway.
	Wire: Dial Code [STRING], Set Code [STRING] (four different digits 1 to 8), Close / Active, Code [STRING].
]]
ENT.Type = "anim"
ENT.Base = "base_anim"
if (StarGate and StarGate.LifeSupportAndWire) then StarGate.LifeSupportAndWire(ENT) end
ENT.PrintName = "Furling Doorway"
ENT.Author = "Ascension Gates"
ENT.Category = "Ascension Gates"
if (SGLanguage ~= nil and SGLanguage.GetMessage ~= nil) then
	ENT.PrintName = SGLanguage.GetMessage("ent_furling_door")
	ENT.Category = SGLanguage.GetMessage("entity_main_cat")
end
ENT.Spawnable = false   -- in our own spawn tab
ENT.AdminSpawnable = false
list.Set("CAP.Entity", ENT.PrintName, ENT)
ENT.RenderGroup = RENDERGROUP_BOTH
ENT.Model = "models/agp/wishes/furling_door.mdl"
ENT.NotTeleportable = true

-- places on the model (notes of the model): the opening, the two locks with their crystals (1 = top, then clockwise) and code fields
local OPEN_MIN, OPEN_MAX = Vector(-18, -50, 14), Vector(18, 50, 126)
local LOCKS = {}
for _, s in ipairs({ 1, -1 }) do   -- (one on the front, one on the back, each on the right-hand post)
	local k = { hub = Vector(21.9 * s, 71 * s, 70), normal = Vector(s, 0, 0), up = Vector(0, 0, 1), size = 15, long = 2.5, wide = 1.3, field = 4.6, crystals = {}, fields = {} }
	for i = 0, 7 do local a = math.rad(i * 45) k.crystals[i + 1] = Vector(22.8 * s, (71 + math.sin(a) * 10.4) * s, 70 + math.cos(a) * 10.4) end
	for i = 0, 3 do k.fields[i + 1] = Vector(19.2 * s, (62.15 + i * 5.9) * s, 49.5) end
	LOCKS[#LOCKS + 1] = k
end
ENT.AGPLocks = LOCKS

local OPEN_TIME, SHUT_X = 15, 3.6   -- (how long it stays open; half the depth of the panel that shuts it)
local OPEN_SND, CLOSE_SND, GO_SND = "agp/wishes/furling_open.wav", "agp/wishes/furling_open.wav", "agp/wishes/furling_through.wav"
local TURN_SND, CLICK_SND = "buttons/lever7.wav", "tech/comstone_placestone.wav"

if SERVER then
	AddCSLuaFile()

	local function code(s)
		s = tostring(s or ""):match("^[1-8][1-8][1-8][1-8]$")
		if (not s) then return end
		for i = 1, 4 do if (s:find(s[i], i + 1, true)) then return end end
		return s
	end

	local function byCode(c, but)
		for _, e in ipairs(ents.FindByClass("agp_furling_door")) do if (e ~= but and e.AGPCode == c) then return e end end
	end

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
		self:SetUseType(SIMPLE_USE)
		if (self.CreateWireInputs) then
			self:CreateWireInputs("Dial Code [STRING]", "Set Code [STRING]", "Close")
			self:CreateWireOutputs("Active", "Code [STRING]")
		end
		self.AGPSeen = {}
		if (not self:AGPSetCode(self.AGPCode)) then
			repeat self.AGPCode = nil until self:AGPSetCode(string.format("%d%d%d%d", math.random(8), math.random(8), math.random(8), math.random(8)))
		end
		self:AGPPanelMake()
	end

	-- the panel that shuts it, a part of its own: solid while shut
	function ENT:AGPPanelMake()
		local e = ents.Create("agp_furling_panel")
		if (not IsValid(e)) then return end
		e:SetPos(self:GetPos())
		e:SetAngles(self:GetAngles())
		e.AGPDoor = self
		e:SetParent(self)
		e:Spawn()
		self:DeleteOnRemove(e)
		self.AGPPanel = e
	end

	-- somebody or something stands where the panel goes?
	function ENT:AGPBlocked()
		local lo, hi = Vector(-5, OPEN_MIN.y + 2, OPEN_MIN.z + 1), Vector(5, OPEN_MAX.y - 2, OPEN_MAX.z - 2)
		for _, e in ipairs(ents.FindInSphere(self:LocalToWorld((lo + hi) / 2), 110)) do
			if (e ~= self and e ~= self.AGPPanel and e:GetSolid() ~= SOLID_NONE and not IsValid(e:GetParent()) and (e:IsPlayer() or e:IsNPC() or e:GetMoveType() == MOVETYPE_VPHYSICS)) then
				if (util.IsOBBIntersectingOBB(self:GetPos(), self:GetAngles(), lo, hi, e:GetPos(), e:IsPlayer() and angle_zero or e:GetAngles(), e:OBBMins(), e:OBBMaxs(), 0)) then return true end
			end
		end
		return false
	end

	-- every doorway has a code of its own
	function ENT:AGPSetCode(c)
		c = code(c)
		if (not c or byCode(c, self)) then return false end
		self.AGPCode = c
		self:SetNWString("AGPCode", c)
		if (self.SetWire) then self:SetWire("Code", c) end
		return true
	end

	function ENT:AGPType(s)
		self.AGPTyped = s
		self.AGPTypedAt = CurTime()
		self:SetNWString("AGPTyped", s)
	end

	function ENT:AGPOpen(to, untl)
		self.AGPTo, self.AGPUntil = to, untl
		self.AGPShut = nil   -- (shut before while somebody stood in it: the panel must not come back now)
		self:AGPType("")   -- (a code half dialled here is over: its fourth sign must not shut it again)
		self.AGPSeen = {}
		self:SetNWBool("AGPActive", true)
		self:EmitSound(OPEN_SND, 75, 100)
		self.AGPPanelAt = CurTime() + 0.45   -- (the light has filled it by then)
		if (self.SetWire) then self:SetWire("Active", 1) end
	end

	function ENT:AGPClose()
		if (not self.AGPUntil) then return end
		local to = self.AGPTo
		self.AGPTo, self.AGPUntil = nil, nil
		self:SetNWBool("AGPActive", false)
		self:AGPType("")
		self.AGPPanelAt = nil
		self.AGPShut = true
		self:EmitSound(CLOSE_SND, 72, 85)
		if (self.SetWire) then self:SetWire("Active", 0) end
		if (IsValid(to) and to.AGPTo == self) then to:AGPClose() end
	end

	function ENT:AGPDial(c, ply)
		if (self.AGPUntil) then return self:AGPClose() end
		c = code(c)
		local to = c and byCode(c, self)
		self:AGPType("")
		if (not IsValid(to) or to.AGPUntil) then
			self:EmitSound("buttons/combine_button_locked.wav", 65, 80)
			if (IsValid(ply) and AGP and AGP.SayAs) then
				if (IsValid(to)) then AGP.SayAs(ply, "hint", "agp_furling_busy", "That doorway is in use.")
				else AGP.SayAs(ply, "hint", "agp_furling_nocode", "No other doorway has this code. A doorway's own code is carved under its locks.") end
			end
			return
		end
		local untl = CurTime() + OPEN_TIME
		self:AGPOpen(to, untl)
		to:AGPOpen(self, untl)
	end

	-- which crystal is somebody looking at (1 to 8), or the middle (0)?
	function ENT:AGPAimed(ply)
		local tr = ply:GetEyeTrace()
		local eye, dir = self:WorldToLocal(tr.StartPos), self:WorldToLocal(self:GetPos() + tr.Normal)
		for _, k in ipairs(LOCKS) do
			local down = -dir:Dot(k.normal)
			local t = down > 0.1 and (eye - k.hub):Dot(k.normal) / down or -1
			if (t > 0 and t < 130) then
				local p = eye + dir * t - k.hub
				if (p:Length() < k.size) then
					local best, dist = 0, p:Length() * 1.3
					for i, c in ipairs(k.crystals) do
						local d = (p + k.hub):Distance(c)
						if (d < dist) then best, dist = i, d end
					end
					return best
				end
			end
		end
	end

	function ENT:Use(ply)
		if (not (IsValid(ply) and ply:IsPlayer())) then return end
		local n, now = self:AGPAimed(ply), CurTime()
		if (not n or now < (self.AGPTurnUntil or 0)) then return end
		if (n == 0) then   -- the middle: shut it, or take the signs back
			if (self.AGPUntil) then return self:AGPClose() end
			if (self.AGPTyped and self.AGPTyped ~= "") then self:AGPType("") self:EmitSound(CLICK_SND, 62, 80) end
			return
		end
		if (self.AGPUntil) then return end
		local typed = self.AGPTyped or ""
		if (typed:find(n, 1, true)) then return end
		self:SetNWInt("AGPPointer", n)
		self.AGPTurnUntil = now + 0.65
		self:EmitSound(TURN_SND, 65, 100)
		timer.Simple(0.55, function()
			if (not IsValid(self) or self.AGPUntil) then return end
			self:StopSound(TURN_SND)
			self:EmitSound(CLICK_SND, 65, 100)
			typed = typed .. n
			self:AGPType(typed)
			-- (the fourth one: it opens, if there is such a doorway)
			if (#typed == 4) then
				self.AGPTurnUntil = CurTime() + 0.8
				timer.Simple(0.7, function() if (IsValid(self) and self.AGPTyped == typed) then self:AGPDial(typed, ply) end end)
			end
		end)
	end

	function ENT:TriggerInput(k, v)
		if (k == "Dial Code" and code(v) and not self.AGPUntil) then self:AGPDial(v)
		elseif (k == "Set Code") then self:AGPSetCode(v)
		elseif (k == "Close" and v > 0) then self:AGPClose() end
	end

	local function goes(e)   -- what may go through
		if (e:IsPlayer()) then return e:Alive() and e:GetMoveType() ~= MOVETYPE_NOCLIP and not e:InVehicle() end
		if (e:IsNPC() or e:IsNextBot()) then return true end
		local ph = e:GetPhysicsObject()
		if (not IsValid(ph) or not ph:IsMotionEnabled() or IsValid(e:GetParent()) or e:IsVehicle() or e.NotTeleportable or e.IsStargate) then return false end
		return e:GetMoveType() == MOVETYPE_VPHYSICS and e:BoundingRadius() < 75 and not constraint.HasConstraints(e)
	end

	-- is there room to step out on this side (1 = front, -1 = back)? Not with a wall right behind the doorway
	function ENT:AGPRoom(side, e)
		local out = { self, self.AGPPanel, e }
		for _, p in ipairs(player.GetAll()) do out[#out + 1] = p end
		return not util.TraceHull({ start = self:LocalToWorld(Vector(0, 0, 60)), endpos = self:LocalToWorld(Vector(side * 42, 0, 60)), mins = Vector(-10, -10, -10), maxs = Vector(10, 10, 10), filter = out, mask = MASK_PLAYERSOLID }).Hit
	end

	local TURN = Angle(0, 180, 0)
	function ENT:AGPCarry(e, l)
		local to = self.AGPTo
		local side = l.x >= 0 and 1 or -1
		-- (in at the front and out at the front; if a wall stands there, out on the other side)
		local m = (not to:AGPRoom(-side, e) and to:AGPRoom(side, e)) and 1 or -1
		local function across(v) return to:LocalToWorld(Vector(v.x * m, v.y * m, v.z)) end
		local function turned(a) local _, t = LocalToWorld(vector_origin, select(2, WorldToLocal(vector_origin, a, vector_origin, self:GetAngles())), vector_origin, to:LocalToWorldAngles(m < 0 and TURN or angle_zero)) return t end
		local function dir(v) return across(self:WorldToLocal(self:GetPos() + v)) - to:GetPos() end
		local out = Vector(l.x, l.y, l.z)
		out.x = side * math.max(math.abs(l.x), e:IsPlayer() and 6 or 4)
		-- (a door plane is crossed when x changes its sign: it comes out beyond the other one's plane, not on it again)
		to.AGPSeen[e] = { side * m, CurTime() }
		if (e:IsPlayer()) then
			local v, a = dir(e:GetVelocity()), turned(e:EyeAngles())
			e:SetPos(across(out))
			e:SetEyeAngles(Angle(a.p, a.y, 0))
			e:SetLocalVelocity(v)
			e:ScreenFade(SCREENFADE.IN, Color(255, 255, 255, 235), 0.6, 0.05)
		else
			local ph = e:GetPhysicsObject()
			local v = dir(IsValid(ph) and not e:IsNPC() and ph:GetVelocity() or e:GetVelocity())
			local a = turned(e:GetAngles())
			e:SetPos(across(out))
			e:SetAngles(a)
			if (IsValid(ph) and not e:IsNPC()) then ph:SetVelocity(v) else e:SetLocalVelocity(v) end
		end
		to:EmitSound(GO_SND, 68, 100)
	end

	function ENT:Think()
		local now = CurTime()
		if (self.AGPTyped and self.AGPTyped ~= "" and now - (self.AGPTypedAt or 0) > 12) then self:AGPType("") end
		local panel = self.AGPPanel
		if (self.AGPPanelAt and now >= self.AGPPanelAt) then
			self.AGPPanelAt = nil
			if (IsValid(panel)) then panel:SetNotSolid(true) panel:SetNWBool("AGPGone", true) end
		elseif (self.AGPShut and IsValid(panel) and not self:AGPBlocked()) then
			self.AGPShut = nil
			panel:SetNotSolid(false)
			panel:SetNWBool("AGPGone", false)
		end
		if (not self.AGPUntil) then self:NextThink(now + 0.1) return true end
		if (not IsValid(self.AGPTo) or now > self.AGPUntil) then
			self:AGPClose()
		else
			local c = (OPEN_MIN + OPEN_MAX) / 2
			for _, e in ipairs(ents.FindInSphere(self:LocalToWorld(c), 110)) do
				if (e ~= self and e ~= self.AGPTo and not self.AGPPanelAt and goes(e)) then
					local feet = e:IsPlayer() or e:IsNPC() or e:IsNextBot()
					local l = self:WorldToLocal(feet and e:GetPos() or e:WorldSpaceCenter())
					local lp = self:WorldToLocal(e:GetPos())
					local s = l.x >= 0 and 1 or -1
					local was = self.AGPSeen[e]
					local inside = l.y > OPEN_MIN.y and l.y < OPEN_MAX.y and l.z > OPEN_MIN.z - 12 and l.z < OPEN_MAX.z and math.abs(l.x) < 60
					if (was and was[1] ~= s and now - was[2] < 0.5 and inside) then
						self.AGPSeen[e] = nil
						self:AGPCarry(e, lp)
					else
						self.AGPSeen[e] = { s, now }
					end
				end
			end
		end
		self:NextThink(now)
		return true
	end

	function ENT:OnRemove()
		self:AGPClose()
		if (StarGate and StarGate.WireRD) then StarGate.WireRD.OnRemove(self) end
	end
	function ENT:PreEntityCopy() if (StarGate and StarGate.WireRD) then StarGate.WireRD.PreEntityCopy(self) end end
	function ENT:PostEntityPaste(ply, ent, created) if (StarGate and StarGate.WireRD) then StarGate.WireRD.PostEntityPaste(self, ply, ent, created) end end

	-- its own paste: any player may copy it; it keeps its code unless a doorway with that code still stands
	duplicator.RegisterEntityClass("agp_furling_door", function(ply, data)
		if (StarGate == nil or StarGate.CAP_GmodDuplicator == nil) then return end
		if (StarGate.NotSpawnable and StarGate.NotSpawnable("agp_furling_door", ply)) then return end
		local e = StarGate.CAP_GmodDuplicator(ply, data)
		if (not IsValid(e)) then return end
		e:AGPSetCode(data.AGPCode)
		return e
	end, "Data")
end

if CLIENT then
	local SIGNS, GLOW, WHITE = Material("agp/wishes/furling_signs"), Material("sprites/light_glow02_add"), Material("vgui/white")

	-- one of the eight signs, `up` = where its top points
	local function sign(self, pos, normal, up, n, size, col)
		local right = up:Cross(normal)
		cam.Start3D2D(self:LocalToWorld(pos + normal * 0.25), self:LocalToWorldAngles(right:AngleEx(normal)), size / 64)
		surface.SetMaterial(SIGNS)
		surface.SetDrawColor(col)
		local u, v = ((n - 1) % 4) / 4, math.floor((n - 1) / 4) / 4
		surface.DrawTexturedRectUV(-32, -32, 64, 64, u, v, u + 0.25, v + 0.25)
		cam.End3D2D()
	end

	-- the shape of a crystal: an eye with its points up and down (64 = its length)
	local EYE = {}
	local function eye(w)
		w = math.Round(w, 2)
		if (EYE[w]) then return EYE[w] end
		local t = {}
		for i = 0, 8 do t[#t + 1] = { x = math.sin(i / 8 * math.pi) * 32 * w, y = -32 + i * 8 } end
		for i = 7, 1, -1 do t[#t + 1] = { x = -math.sin(i / 8 * math.pi) * 32 * w, y = -32 + i * 8 } end
		EYE[w] = t
		return t
	end

	local FAINT, CUT, DARK = Color(170, 175, 165, 120), Color(205, 190, 160, 215), Color(48, 0, 84, 245)
	local function crystal(self, k, c, n, lit)
		local up = (c - k.hub) up = (up - k.normal * up:Dot(k.normal)):GetNormalized()
		if (lit > 0) then
			local right = up:Cross(k.normal)
			cam.Start3D2D(self:LocalToWorld(c + k.normal * 0.12), self:LocalToWorldAngles(right:AngleEx(k.normal)), k.long * 2 / 64)
			surface.SetMaterial(WHITE)
			surface.SetDrawColor(196, 62, 255, 235 * lit)
			surface.DrawPoly(eye(k.wide / k.long))
			cam.End3D2D()
			render.SetMaterial(GLOW)
			render.DrawSprite(self:LocalToWorld(c + k.normal * 1.2), k.long * 5, k.long * 5, Color(190, 60, 255, 150 * lit))
		end
		sign(self, c, k.normal, up, n, k.wide * 1.7, lit > 0.4 and DARK or FAINT)
	end

	-- Inside the light there is only light: its sheet cannot be seen from within, and what lies behind the doorway must not show until
	-- the server has moved the player to the other one (their own step runs ahead of it by the ping).
	hook.Add("RenderScreenspaceEffects", "AGP.FurlingDoor", function()
		local ply = LocalPlayer()
		if (not IsValid(ply)) then return end
		local eye, now, white = EyePos(), CurTime(), 0
		for _, e in ipairs(ents.FindByClass("agp_furling_door")) do
			local l = e:GetNWBool("AGPActive", false) and e:WorldToLocal(eye)
			if (l and math.abs(l.x) < 160 and l.y > OPEN_MIN.y and l.y < OPEN_MAX.y and l.z > OPEN_MIN.z - 12 and l.z < OPEN_MAX.z) then
				local s = l.x >= 0 and 1 or -1
				if (e.AGPEyeSide and e.AGPEyeSide ~= s and ply:Alive() and ply:GetMoveType() == MOVETYPE_WALK and ply:GetViewEntity() == ply) then
					e.AGPWhiteTill = now + 0.25 + ply:Ping() / 500
				end
				e.AGPEyeSide = s
				white = math.max(white, now < (e.AGPWhiteTill or 0) and 1 or math.Clamp((18 - math.abs(l.x)) / 6, 0, 1))
			else
				e.AGPEyeSide, e.AGPWhiteTill = nil, nil
			end
		end
		if (white <= 0) then return end
		cam.Start2D()
		surface.SetDrawColor(246, 250, 255, 255 * white)
		surface.DrawRect(0, 0, ScrW(), ScrH())
		cam.End2D()
	end)

	function ENT:Draw() self:DrawModel() end

	function ENT:AGPPointers()
		self.AGPHands = self.AGPHands or {}
		local n = self:GetNWInt("AGPPointer", 1)
		local want = (n - 1) * 45
		local d = math.AngleDifference(want, self.AGPTurn or want)
		self.AGPTurn = (self.AGPTurn or want) + math.Clamp(d, -RealFrameTime() * 340, RealFrameTime() * 340)
		for i, k in ipairs(LOCKS) do
			local e = self.AGPHands[i]
			if (not IsValid(e)) then
				e = ClientsideModel("models/agp/wishes/furling_pointer.mdl", RENDERGROUP_OPAQUE)
				if (not IsValid(e)) then return end
				e:SetNoDraw(true)
				self.AGPHands[i] = e
			end
			local a = k.normal:AngleEx(k.up)
			a:RotateAroundAxis(k.normal, -self.AGPTurn)
			e:SetSkin((self.AGPVeil or 0) > 0.05 and 1 or 0)   -- (its slits shine while the way is open)
			e:SetPos(self:LocalToWorld(k.hub))
			e:SetAngles(self:LocalToWorldAngles(a))
			e:SetupBones()
			e:DrawModel()
		end
	end

	function ENT:DrawTranslucent()
		local cam_, on = self:WorldToLocal(EyePos()), self:GetNWBool("AGPActive", false)
		local far = cam_:LengthSqr()
		if (far < 1400 * 1400) then
			self:AGPPointers()
			local typed, own = self:GetNWString("AGPTyped", ""), self:GetNWString("AGPCode", "")
			self.AGPLit = self.AGPLit or {}
			for i = 1, 8 do self.AGPLit[i] = math.Approach(self.AGPLit[i] or 0, typed:find(i, 1, true) and 1 or 0, RealFrameTime() * 5) end
			for _, k in ipairs(LOCKS) do
				if ((cam_ - k.hub):Dot(k.normal) > 0) then
					for i, c in ipairs(k.crystals) do crystal(self, k, c, i, self.AGPLit[i]) end
					for i, c in ipairs(k.fields) do sign(self, c, k.normal, k.up, tonumber(own[i]) or 1, k.field * 0.92, CUT) end
				end
			end
		end
		-- the doorway full of white light
		self.AGPVeil = math.Approach(self.AGPVeil or 0, on and 1 or 0, RealFrameTime() * (on and 2.6 or 1.5))
		local a = self.AGPVeil
		if (a <= 0) then return end
		local c = (OPEN_MIN + OPEN_MAX) / 2
		local w, h = OPEN_MAX.y - OPEN_MIN.y, OPEN_MAX.z - OPEN_MIN.z
		local s = cam_.x >= 0 and 1 or -1
		local at, f = self:LocalToWorld(Vector(s * (SHUT_X + 0.4), c.y, c.z)), self:GetForward() * s
		local shine = 0.94 + math.sin(CurTime() * 5) * 0.03 + math.sin(CurTime() * 13) * 0.03
		render.SetMaterial(WHITE)
		render.DrawQuadEasy(at, f, w, h, Color(246 * shine, 250 * shine, 255, 255 * math.min(a * 1.15, 1)), self:GetAngles().r)
		-- the glare round it: over the stone too, never cut by the light's own plane; only as much as is seen of the light
		self.AGPSeen = self.AGPSeen or util.GetPixelVisibleHandle()
		local to = EyePos() - at
		local dist = to:Length()
		to:Normalize()
		local seen = util.PixelVisible(at + f * 6, 30, self.AGPSeen) * math.Clamp(to:Dot(f) * 2.5, 0, 1) * math.Clamp(dist / 160, 0.35, 1)
		if (seen > 0) then
			render.SetMaterial(GLOW)
			cam.IgnoreZ(true)
			render.DrawSprite(at + f * 4, w * 3.2 * shine, h * 2.7 * shine, Color(225, 235, 255, 170 * a * seen))
			cam.IgnoreZ(false)
		end
	end

	function ENT:Think()
		if ((self.AGPVeil or 0) <= 0) then return end
		local d = DynamicLight(self:EntIndex())
		if (d) then
			local s = self:WorldToLocal(EyePos()).x >= 0 and 1 or -1
			d.pos = self:LocalToWorld(Vector(s * 50, 0, 80))
			d.r, d.g, d.b, d.brightness, d.size, d.decay, d.dietime = 225, 235, 255, 3 * self.AGPVeil, 420, 1000, CurTime() + 0.15
		end
	end

	function ENT:OnRemove()
		for _, e in pairs(self.AGPHands or {}) do if (IsValid(e)) then e:Remove() end end
	end
end
