--[[
	Ascension Gates: a person going into or coming out of a horizon (our own code).. It did: the
	gate takes a player or NPC as soon as their box touches it, half a body before the horizon, and on other screens they
	are seen about 0.1 s late on top of that. So everybody who looks on sees a picture of the traveller finish the step:
	it goes on into the horizon and is cut off at its surface. At the far gate a picture of them walks out of the
	surface to where they stand, instead of them standing before it at once; the figure itself is not drawn meanwhile
	(screens slide it over from the other gate, and a player's old speed pushes them back towards the gate for a moment).
	Only a picture: when and where the gate takes somebody stays as it was.

]]
if (SERVER) then
	util.AddNetworkString("AGP.Traveller")

	local function person(e)
		return IsValid(e) and (e:IsPlayer() or e:IsNPC() or e:IsNextBot()) and not e.AGPReplicator
			and not e:GetNoDraw() and e:GetColor().a > 0 and util.IsValidModel(e:GetModel() or "")
	end

	local function weaponModel(e)
		local w = e.GetActiveWeapon and e:GetActiveWeapon()
		return IsValid(w) and not w:GetNoDraw() and (w:IsScripted() and w.WorldModel or w:GetModel()) or ""
	end

	-- e is taken by this horizon now (before it is hidden, moved or killed)
	function ENT:AGPTravellerIn(e)
		if (not person(e) or not self:IsOpen() or self.ShuttingDownKill) then return end
		net.Start("AGP.Traveller")
		net.WriteBool(false)
		net.WriteEntity(self)
		net.WriteEntity(e)
		net.WriteVector(e:GetPos())
		net.WriteVector(e:GetVelocity() - self:GetVelocity())
		net.WriteFloat(e:IsPlayer() and e:EyeAngles().y or e:GetAngles().y)
		net.WriteColor(e:GetColor())
		net.WriteString(weaponModel(e))
		net.SendPVS(self:GetPos())
	end

	-- e stands before the far horizon eh now
	function ENT:AGPTravellerOut(e, eh)
		if (not IsValid(eh) or not person(e)) then return end
		net.Start("AGP.Traveller")
		net.WriteBool(true)
		net.WriteEntity(eh)
		net.WriteEntity(e)
		net.WriteVector(e:GetPos())
		net.WriteColor(e:GetColor())
		net.WriteString(weaponModel(e))
		net.SendPVS(eh:GetPos())
		-- an NPC's shadow would lie where it stands before its picture gets there (each screen brings it back by itself)
		if (e:IsNPC() and not e:IsEffectActive(EF_NOSHADOW)) then
			e:AddEffects(EF_NOSHADOW)
			timer.Simple(0.5, function() if (IsValid(e)) then e:RemoveEffects(EF_NOSHADOW) end end)
		end
	end
	return
end

local BODY = 24       -- half a body: this far past the surface nothing of it is left to see
local ghosts = {}     -- the pictures walking in and out
local riding = {}     -- who went in and is not out yet: not drawn, also not for the moment the game slides them over
local hidden = {}

-- the figure itself (and what it holds) is not drawn
local function nothing() end
local function cover(x)
	local old = x.RenderOverride
	x.RenderOverride = nothing
	return { Ent = x, Old = old }
end
local function uncover(c)
	if (c and IsValid(c.Ent) and c.Ent.RenderOverride == nothing) then c.Ent.RenderOverride = c.Old end
end
local function hide(e)
	local h = hidden[e]
	if (not h) then
		h = {}
		hidden[e] = h
		if (not e:IsPlayer()) then h.Self = cover(e) end
		h.Shadow = not e:IsEffectActive(EF_NOSHADOW)
	end
	if (h.Shadow) then e:DrawShadow(false) end -- every frame: the server's next word on an NPC brings its shadow back
	local w = e.GetActiveWeapon and e:GetActiveWeapon()
	if (h.Weapon and h.Weapon.Ent ~= w) then uncover(h.Weapon) h.Weapon = nil end
	if (IsValid(w) and not h.Weapon) then h.Weapon = cover(w) end
end
local function show(e)
	local h = hidden[e]
	if (not h) then return end
	hidden[e] = nil
	uncover(h.Self)
	uncover(h.Weapon)
	if (h.Shadow and IsValid(e)) then e:DrawShadow(true) end
end
hook.Add("PrePlayerDraw", "AGP.Traveller", function(ply)
	if (hidden[ply]) then return true end
end)

local function pose(m, e)
	if (m:GetSequence() ~= e:GetSequence()) then m:SetSequence(e:GetSequence()) end
	m:SetCycle(e:GetCycle())
	m:SetPlaybackRate(e:GetPlaybackRate())
	for i = 0, e:GetNumPoseParameters() - 1 do
		local lo, hi = e:GetPoseParameterRange(i)
		local name = e:GetPoseParameterName(i)
		if (lo and name) then m:SetPoseParameter(name, math.Remap(e:GetPoseParameter(name), 0, 1, lo, hi)) end
	end
end

local function ghost(e, col, gun)
	local m = ClientsideModel(e:GetModel(), RENDERGROUP_OPAQUE)
	if (not IsValid(m)) then return end
	m:SetSkin(e:GetSkin() or 0)
	for _, b in ipairs(e:GetBodyGroups() or {}) do m:SetBodygroup(b.id, e:GetBodygroup(b.id)) end
	m:SetMaterial(e:GetMaterial() or "")
	for i = 0, #(e:GetMaterials() or {}) - 1 do
		local s = e:GetSubMaterial(i)
		if (s and s ~= "") then m:SetSubMaterial(i, s) end
	end
	m:SetModelScale(e:GetModelScale() or 1, 0)
	m:SetColor(col)
	if (e.GetPlayerColor) then
		local c = e:GetPlayerColor()
		m.GetPlayerColor = function() return c end
	end
	pose(m, e)
	-- one's own body is not drawn before one's own eyes
	local g = { Model = m, Who = e, T0 = CurTime() }
	local function draw(x, flags)
		if (g.Gone) then return end -- (a removed model is still drawn once)
		if (e == LocalPlayer() and EyePos():DistToSqr(m:WorldSpaceCenter()) < 3600) then return end
		x:DrawModel(flags)
	end
	m.RenderOverride = draw
	m:CreateShadow()
	if (gun ~= "" and util.IsValidModel(gun)) then
		local w = ClientsideModel(gun, RENDERGROUP_OPAQUE)
		if (IsValid(w)) then
			w:SetParent(m)
			w:AddEffects(EF_BONEMERGE)
			w:SetColor(col)
			w.RenderOverride = draw
			g.Weapon = w
		end
	end
	ghosts[#ghosts + 1] = g
	return g
end

local function remove(g)
	g.Gone = true
	if (IsValid(g.Weapon)) then g.Weapon:Remove() end
	if (IsValid(g.Model)) then g.Model:Remove() end
end

-- cut off at the horizon's surface, on the side it is seen on
local function cut(e, eh, side)
	local n = eh:GetForward() * side
	e:SetRenderClipPlaneEnabled(true)
	e:SetRenderClipPlane(n, n:Dot(eh:GetPos()))
end

local function goIn(eh, e, pos, vel, yaw, col, gun)
	if (not IsValid(eh) or not IsValid(e) or e:IsDormant()) then return end
	-- from where this screen showed it last (others are drawn a little in the past)
	local at = e:GetPos()
	if (at:DistToSqr(pos) > 40000) then at = pos end
	local ang = e:IsPlayer() and e:GetRenderAngles() or e:GetAngles()
	local g = ghost(e, col, gun)
	riding[e] = {}
	hide(e)
	if (not g) then return end
	local lp = eh:WorldToLocal(at)
	local lv = eh:WorldToLocal(eh:GetPos() + vel)
	g.Side = eh:WorldToLocal(pos).x < 0 and -1 or 1
	local speed = math.max(-lv.x * g.Side, 150)
	lv.x = -speed * g.Side
	g.Eh, g.Pos, g.Vel = eh, lp, lv
	g.Ang = eh:WorldToLocalAngles(Angle(0, ang and ang.y or yaw, 0))
	g.Till = g.T0 + math.Clamp((lp.x * g.Side + BODY) / speed, 0, 0.7)
end

local function comeOut(eh, e, to, col, gun)
	riding[e] = nil
	local g = not e:IsDormant() and ghost(e, col, gun)
	if (not g) then show(e) return end
	hide(e)
	local lp = eh:WorldToLocal(to)
	g.Side = lp.x < 0 and -1 or 1
	g.Eh, g.Out = eh, true
	g.Pos = Vector(-6 * g.Side, lp.y, lp.z)
	g.Till = g.T0 + math.Clamp(math.abs(lp.x - g.Pos.x) / 180, 0.15, 0.4)
end

net.Receive("AGP.Traveller", function()
	local out, eh, e = net.ReadBool(), net.ReadEntity(), net.ReadEntity()
	if (out) then
		local to, col, gun = net.ReadVector(), net.ReadColor(), net.ReadString()
		if (IsValid(eh) and IsValid(e)) then comeOut(eh, e, to, col, gun) end
		return
	end
	local pos, vel, yaw, col, gun = net.ReadVector(), net.ReadVector(), net.ReadFloat(), net.ReadColor(), net.ReadString()
	goIn(eh, e, pos, vel, yaw, col, gun)
end)

hook.Add("PreRender", "AGP.Traveller", function()
	if (not next(hidden) and #ghosts == 0) then return end
	local now = CurTime()
	local out = {}
	for i = #ghosts, 1, -1 do
		local g = ghosts[i]
		local e, eh, m = g.Who, g.Eh, g.Model
		if (now >= (g.Till or 0) or not IsValid(eh) or not IsValid(m) or (g.Out and not IsValid(e))) then
			remove(g)
			table.remove(ghosts, i)
		else
			if (g.Out) then
				out[e] = true
				pose(m, e)
				-- from the surface to where the figure stands by then
				local k = (now - g.T0) / (g.Till - g.T0)
				local from, to = eh:LocalToWorld(g.Pos), e:GetPos()
				if (to:DistToSqr(from) > 40000) then to = from + eh:GetForward() * (g.Side * 40) end
				m:SetPos(LerpVector(k, from, to))
				m:SetAngles(Angle(0, e:IsPlayer() and e:EyeAngles().y or e:GetAngles().y, 0))
			else
				m:SetPos(eh:LocalToWorld(g.Pos + g.Vel * (now - g.T0)))
				m:SetAngles(eh:LocalToWorldAngles(g.Ang))
				m:FrameAdvance()
			end
			cut(m, eh, g.Side)
			if (IsValid(g.Weapon)) then cut(g.Weapon, eh, g.Side) end
		end
	end
	for e in pairs(hidden) do
		local r = riding[e]
		if (not IsValid(e)) then
			hidden[e], riding[e] = nil, nil
		else
			-- drawn by the game again without having come out (killed in the gate, the ride ended): shown again
			if (r) then
				if (e:GetColor().a == 0) then r.Seen = nil else r.Seen = r.Seen or now end
				if (r.Seen and now - r.Seen > 0.25) then riding[e] = nil r = nil end
			end
			if (r or out[e]) then hide(e) else show(e) end
		end
	end
end)
