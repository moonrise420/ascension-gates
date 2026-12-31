include("shared.lua")
local LOOK = include("look.lua")
local FILM = include("film.lua")

local GROW = 2.5        -- seconds until it has its full length
local COVER = 0.8       -- seconds until it has opened from the middle to the ring
local CLOSE = 0.6       -- seconds until it is drawn back in when the gate closes
local OPENING = 104     -- radius of the ring's opening (its edge lies inside the ring)
local NA = 48           -- faces round the axis
local SIDES = 48

local body, skin, layersIn, circle, fogMat   -- the outside's opaque water, what lies on it, the inside, the mist
local scroll = Matrix()

-- the colour of a layer at a ring and an angle: a grid of rings by 24 angles
local function gridColour(rows, x, ang)
	local a, b = rows[1], rows[#rows]
	for i = 1, #rows - 1 do
		if (x >= rows[i][1] and x <= rows[i + 1][1]) then a, b = rows[i], rows[i + 1] break end
	end
	local t = b[1] > a[1] and math.Clamp((x - a[1]) / (b[1] - a[1]), 0, 1) or 0
	local n = #a - 1   -- (a row: its place, then the colours round the axis)
	local at = (ang / (math.pi * 2) * n) % n
	local k = math.floor(at)
	local f = at - k
	local c1, c2, d1, d2 = a[k % n + 2], a[(k + 1) % n + 2], b[k % n + 2], b[(k + 1) % n + 2]
	local out = {}
	for i = 1, 4 do out[i] = Lerp(t, Lerp(f, c1[i], c2[i]), Lerp(f, d1[i], d2[i])) end
	return out
end

-- one layer as a mesh. The funnel's axis is the gate's -x (out of its back). down: from the ring to the end (for an eye
-- behind the gate) or the other way round, so that what is nearer is always drawn later
local function build(layer, inside, down)
	local prof = LOOK.profile
	local pts = {}
	local along = 0
	for i, p in ipairs(prof) do
		if (i > 1) then along = along + math.sqrt((p[1] - prof[i - 1][1]) ^ 2 + (p[2] - prof[i - 1][2]) ^ 2) end
		local row = {}
		for k = 0, NA do
			local ang = k / NA * math.pi * 2
			local r = math.max(p[2] + (layer.grow or 0), 0.05)
			local c = gridColour(layer.rows, p[1], ang)
			-- (the angle runs from the right to the top as seen from the front of the gate)
			row[k] = {
				pos = Vector(-p[1], math.cos(ang) * r, math.sin(ang) * r),
				u = k / NA * layer.urep + (layer.twist or 0) * p[1],
				v = along / layer.vlen,
				c = c,
			}
		end
		pts[i] = row
	end
	local m = Mesh()
	mesh.Begin(m, MATERIAL_TRIANGLES, (#pts - 1) * NA * 2)
	local function v(q)
		mesh.Position(q.pos)
		mesh.TexCoord(0, q.u, q.v)
		mesh.Color(q.c[1], q.c[2], q.c[3], q.c[4])
		mesh.AdvanceVertex()
	end
	for n = 1, #pts - 1 do
		local i = down and n or #pts - n
		for k = 0, NA - 1 do
			local a, b, c, d = pts[i][k], pts[i][k + 1], pts[i + 1][k + 1], pts[i + 1][k]
			-- (the engine shows a face from the side its corners run clockwise)
			local mid = (a.pos + c.pos) / 2
			local out = (b.pos - a.pos):Cross(c.pos - a.pos):Dot(Vector(0, mid.y, mid.z)) > 0
			if (out == inside) then
				v(a) v(b) v(c) v(a) v(c) v(d)
			else
				v(a) v(c) v(b) v(a) v(d) v(c)
			end
		end
	end
	mesh.End()
	return m
end

local function buildAll()
	body, skin, layersIn = {}, {}, {}
	for i, l in ipairs(LOOK.out) do
		local list = i == 1 and body or skin
		list[#list + 1] = { look = l, mat = Material(l.mat), down = build(l, false, true), up = build(l, false, false) }
	end
	for _, l in ipairs(LOOK.ins) do
		-- (from the front the end of the funnel is the farthest)
		layersIn[#layersIn + 1] = { look = l, mat = Material(l.mat), up = build(l, true, false) }
	end
	fogMat = LOOK.fog and Material(LOOK.fog.mat)
	circle = {}
	for i = 0, SIDES - 1 do
		local a = i / SIDES * math.pi * 2
		circle[i + 1] = Vector(0, math.cos(a) * OPENING, math.sin(a) * OPENING)
	end
end

local function drawLayers(list, which)
	local now = CurTime()
	for _, l in ipairs(list) do
		local k = l.look
		scroll:SetUnpacked(1, 0, 0, (k.su or 0) * now % 1, 0, 1, 0, (k.sv or 0) * now % 1, 0, 0, 1, 0, 0, 0, 0, 1)
		l.mat:SetMatrix("$basetexturetransform", scroll)
		if (k.fps) then l.mat:SetInt("$frame", math.floor(now * k.fps) % k.frames) end
		render.SetMaterial(l.mat)
		l[which]:Draw()
	end
end

-- a value of a list of { t, value ... } at t
local function curve(list, t, n)
	for i = 1, #list - 1 do
		local a, b = list[i], list[i + 1]
		if (t <= b[1]) then return Lerp(math.Clamp((t - a[1]) / math.max(b[1] - a[1], 0.0001), 0, 1), a[n], b[n]) end
	end
	return list[#list][n]
end

-- the stream the water goes over into behind the neck: a tube whose skin gets see-through towards its outline, from
-- wherever one looks, so it has no hard edge. Built anew for every picture (only the faces turned to the eye)
-- x, radius, red, green, blue, strength of the water, strength of the mist
local STREAM = {
	{ 58, 46.5, 96, 80, 190, 0, 0 }, { 66, 38.8, 108, 94, 200, 120, 20 }, { 74, 33.5, 134, 120, 214, 215, 70 }, { 84, 31.5, 164, 152, 230, 235, 130 },
	{ 98, 31.5, 194, 184, 242, 215, 185 }, { 118, 33, 212, 204, 248, 165, 215 }, { 142, 35.5, 222, 215, 251, 100, 215 }, { 170, 39, 228, 222, 253, 42, 185 },
	{ 200, 43.5, 232, 227, 254, 8, 140 }, { 232, 49, 234, 230, 255, 0, 88 }, { 264, 55, 236, 232, 255, 0, 40 }, { 298, 61, 238, 234, 255, 0, 0 },
}
-- material, added radius, repeats round the axis, units per repeat along it, scroll round and along, which strength
local STREAMS = {
	{ mat = "agp/horizon/funnel_stream", grow = 0, round = 2, per = 150, su = 0.16, sv = -0.55, a = 6 },
	{ mat = "agp/horizon/funnel_mist", grow = 2.5, round = 2, per = 170, su = 0.10, sv = -0.50, a = 7 },
	{ mat = "agp/horizon/funnel_mist", grow = 7, round = 1, per = 230, su = -0.06, sv = -0.32, a = 7 },
}
local STREAM_SIDES = 24
local ringCos, ringSin = {}, {}
for k = 0, STREAM_SIDES do
	local a = k / STREAM_SIDES * math.pi * 2
	ringCos[k], ringSin[k] = math.cos(a), math.sin(a)
end
local alphas = {}
local function streamCorner(l, i, k, strength)
	local q = STREAM[i]
	mesh.Position(l.at[i][k])
	mesh.TexCoord(0, k / STREAM_SIDES * l.round, q[1] / l.per)
	mesh.Color(q[3], q[4], q[5], q[l.a] * alphas[i][k] * strength)
	mesh.AdvanceVertex()
end
-- eye: in the gate's own space (its back is -x), divided by the size
local function drawStream(eye, long)
	-- how much each corner of the tube is turned to the eye
	for i, q in ipairs(STREAM) do
		local row = alphas[i] or {}
		alphas[i] = row
		local a, b = STREAM[math.max(i - 1, 1)], STREAM[math.min(i + 1, #STREAM)]
		local slope = (b[2] - a[2]) / ((b[1] - a[1]) * long)
		local ex = eye.x + q[1] * long
		for k = 0, STREAM_SIDES do
			local c, d = ringCos[k], ringSin[k]
			local ey, ez = eye.y - c * q[2], eye.z - d * q[2]
			local facing = (ex * slope + ey * c + ez * d) / (math.sqrt(ex * ex + ey * ey + ez * ez) * math.sqrt(1 + slope * slope) + 0.001)
			local t = math.Clamp((facing - 0.03) / 0.82, 0, 1)
			row[k] = t * t * (3 - 2 * t)
		end
	end
	local quads = 0
	for i = 1, #STREAM - 1 do
		local a, b = alphas[i], alphas[i + 1]
		for k = 0, STREAM_SIDES - 1 do if (a[k] + a[k + 1] + b[k] + b[k + 1] > 0) then quads = quads + 1 end end
	end
	if (quads == 0) then return end
	local now = CurTime()
	local strength = math.min(long * 1.5, 1)
	for _, l in ipairs(STREAMS) do
		if (not l.at) then
			l.m = Material(l.mat)
			l.at = {}
			for i, q in ipairs(STREAM) do
				l.at[i] = {}
				for k = 0, STREAM_SIDES do l.at[i][k] = Vector(-q[1], ringCos[k] * (q[2] + l.grow), ringSin[k] * (q[2] + l.grow)) end
			end
		end
		scroll:SetUnpacked(1, 0, 0, l.su * now % 1, 0, 1, 0, l.sv * now % 1, 0, 0, 1, 0, 0, 0, 0, 1)
		l.m:SetMatrix("$basetexturetransform", scroll)
		render.SetMaterial(l.m)
		mesh.Begin(MATERIAL_TRIANGLES, quads * 2)
		for i = 1, #STREAM - 1 do
			local a, b = alphas[i], alphas[i + 1]
			for k = 0, STREAM_SIDES - 1 do
				if (a[k] + a[k + 1] + b[k] + b[k + 1] > 0) then
					streamCorner(l, i, k, strength) streamCorner(l, i, k + 1, strength) streamCorner(l, i + 1, k + 1, strength)
					streamCorner(l, i, k, strength) streamCorner(l, i + 1, k + 1, strength) streamCorner(l, i + 1, k, strength)
				end
			end
		end
		mesh.End()
	end
end

-- a little mist round it: soft pictures that face the eye and drift away along the axis, the far ones first
local puffs, order = {}, {}
local function drawFog(gate, size, long, strength)
	local f = LOOK.fog
	if (not f or strength <= 0) then return end
	local pos, ang, eye = gate:GetPos(), gate:GetAngles(), EyePos()
	local back, right, up = -ang:Forward(), ang:Right(), ang:Up()
	local now = CurTime()
	for i = 1, f.count do
		local p = puffs[i] or {}
		puffs[i] = p
		if (not p.own) then
			local a, d = util.SharedRandom("agpfog", 0, 360, i), math.sqrt(util.SharedRandom("agpfogd", 0, 1, i)) * f.off
			p.own = { y = math.cos(math.rad(a)) * d, z = math.sin(math.rad(a)) * d, turn = util.SharedRandom("agpfogt", 0, 360, i),
				spin = (i % 2 == 0 and 1 or -1) * f.spin, cell = math.floor(util.SharedRandom("agpfogc", 0, f.cells - 0.01, i)) }
		end
		local o = p.own
		local t = (now / f.time + i / f.count) % 1
		p.t = t
		p.pos = pos + (back * Lerp(t, f.x0, f.x1) * long + right * o.y + up * o.z) * size
		p.dist = p.pos:DistToSqr(eye)
		-- (drawn a little nearer to the eye: it lies on the water, not in it)
		local d = math.sqrt(p.dist)
		if (d > 1) then p.pos = p.pos + (eye - p.pos) * (math.min(32 * size, d * 0.3) / d) end
		p.turnNow = math.rad(o.turn + o.spin * f.time * t)
	end
	for i = 1, f.count do order[i] = puffs[i] end
	table.sort(order, function(a, b) return a.dist > b.dist end)
	render.SetMaterial(fogMat)
	mesh.Begin(MATERIAL_QUADS, f.count)
	for _, p in ipairs(order) do
		local n = (eye - p.pos):GetNormalized()
		local r = n:Cross(vector_up)
		if (r:LengthSqr() < 0.0001) then r = Vector(1, 0, 0) end
		r:Normalize()
		local u = r:Cross(n)
		local s = curve(f.size, p.t, 2) * size
		local c, d = math.cos(p.turnNow) * s, math.sin(p.turnNow) * s
		local x, y = r * c + u * d, u * c - r * d
		local cr, cg, cb, ca = curve(f.col, p.t, 2), curve(f.col, p.t, 3), curve(f.col, p.t, 4), curve(f.col, p.t, 5) * strength
		local u0, u1 = p.own.cell / f.cells, (p.own.cell + 1) / f.cells
		local function v(at, tu, tv)
			mesh.Position(at)
			mesh.TexCoord(0, tu, tv)
			mesh.Color(cr, cg, cb, ca)
			mesh.AdvanceVertex()
		end
		v(p.pos - x + y, u0, 0) v(p.pos + x + y, u1, 0) v(p.pos + x - y, u1, 1) v(p.pos - x - y, u0, 1)
	end
	mesh.End()
end

-- the ring's opening as a flat disc, without colour: marks the picture there or sets its depth
local plain = CreateMaterial("agp_funnel_mark", "UnlitGeneric", { ["$basetexture"] = "color/white", ["$nocull"] = "1" })
local function opening()
	render.SetMaterial(plain)
	mesh.Begin(MATERIAL_TRIANGLES, SIDES)
	for i = 1, SIDES do
		mesh.Position(vector_origin) mesh.AdvanceVertex()
		mesh.Position(circle[i]) mesh.AdvanceVertex()
		mesh.Position(circle[i % SIDES + 1]) mesh.AdvanceVertex()
	end
	mesh.End()
end

function ENT:Initialize()
	local far = math.max(LOOK.length, STREAM[#STREAM][1], LOOK.fog and LOOK.fog.x1 + 60 or 0, FILM.length)
	local wide = math.max(110, FILM.radius)
	self:SetRenderBounds(Vector(-far - 10, -wide, -wide), Vector(10, wide, wide))
end

function ENT:AGPAge() return CurTime() - self:GetBorn() end

-- how far it is open (0 = nothing, 1 = from the middle to the ring) and how long it is (0 .. 1)
function ENT:AGPShape()
	local age = self:AGPAge()
	local open, long = math.Clamp(age / COVER, 0, 1), math.Clamp(age / GROW, 0, 1)
	-- slow at first, then faster, and it settles softly
	long = long * long * (3 - 2 * long)
	local gone = self:GetGone()
	if (gone > 0) then
		local t = math.Clamp((CurTime() - gone) / CLOSE, 0, 1)
		open = open * math.Clamp((1 - t) / 0.6, 0, 1)
		long = long * (1 - math.Clamp(t / 0.8, 0, 1)) ^ 2
	end
	open = 1 - (1 - open) ^ 2
	return open, math.max(long, 0.02)
end

-- the Movie gate's vortex: how long it is and how strong. It shoots out over the whole ring at once, half its length in the
-- first 0.7 seconds, then slower and slower (measured in the film), and falls back at closing
local FILM_GROW, FILM_IN = 3.2, 0.3
function ENT:AGPFilmShape()
	local age = self:AGPAge()
	local long = math.Clamp(age / FILM_GROW, 0, 1)
	long = 1 - (1 - long) ^ 3
	local strength = math.Clamp(age / FILM_IN, 0, 1)
	local gone = self:GetGone()
	if (gone > 0) then
		local t = math.Clamp((CurTime() - gone) / CLOSE, 0, 1)
		long = long * (1 - t) ^ 2
		strength = strength * math.Clamp((1 - t) / 0.3, 0, 1)
	end
	return math.max(long, 0.02), strength
end

local function behind(gate) return (EyePos() - gate:GetPos()):Dot(gate:GetForward()) < 0 end

-- 1 = the funnel has taken the place of the flat horizon (event_horizon/cl_init.lua asks). The Movie gate's vortex only
-- from behind, from the front the horizon stays
function ENT:AGPCover()
	if (self:GetFilm()) then
		local gate = self:GetParent()
		local _, strength = self:AGPFilmShape()
		return (strength >= 1 and IsValid(gate) and behind(gate)) and 1 or 0
	end
	return self:AGPShape() >= 1 and 1 or 0
end

-- the eye is behind the gate and sees only the outside of the water, nothing of the ring's opening
function ENT:AGPHides()
	local gate = self:GetParent()
	return IsValid(gate) and behind(gate) and self:AGPCover() >= 1
end

-- while it opens in the flat horizon: a soft bright edge between the two
local edgeMat = CreateMaterial("agp_funnel_edge", "UnlitGeneric", { ["$basetexture"] = "color/white", ["$nocull"] = "1", ["$vertexcolor"] = "1", ["$vertexalpha"] = "1", ["$additive"] = "1" })
local EDGE = { { -26, 0 }, { -8, 70 }, { 0, 170 }, { 5, 60 }, { 14, 0 } }
local function drawEdge(open)
	local r = OPENING * open
	local strength = math.min((1 - open) * 4, 1)
	if (strength <= 0) then return end
	render.SetMaterial(edgeMat)
	mesh.Begin(MATERIAL_TRIANGLES, SIDES * 2 * (#EDGE - 1))
	local function v(e, k)
		local at = math.Clamp(r + e[1], 0, OPENING) / OPENING
		mesh.Position(circle[k] * at)
		local a = e[2] * strength / 255
		mesh.Color(150 * a, 160 * a, 255 * a, 255)
		mesh.AdvanceVertex()
	end
	for n = 1, #EDGE - 1 do
		local a, b = EDGE[n], EDGE[n + 1]
		for k = 1, SIDES do
			local k2 = k % SIDES + 1
			v(a, k) v(b, k) v(b, k2) v(a, k) v(b, k2) v(a, k2)
		end
	end
	mesh.End()
end

function ENT:Think()
	local gate = self:GetParent()
	if (IsValid(gate)) then gate.AGPFunnel = self end
end

local sky3d = false
hook.Add("PreDrawTranslucentRenderables", "AGP.FunnelSky", function(_, _, sky) sky3d = sky and true or false end)
hook.Add("PostDrawTranslucentRenderables", "AGP.FunnelSky", function() sky3d = false end)

function ENT:AGPDrawFilm(gate)
	local long, strength = self:AGPFilmShape()
	if (strength <= 0) then return end
	local size = self:GetSize()
	if (size <= 0) then size = 1 end
	self.AGPDrawn = FrameNumber()
	if (not circle) then buildAll() end
	local m = Matrix()
	m:SetAngles(gate:GetAngles())
	-- the horizon hides what stands behind it, whichever of the two is drawn first
	if (not behind(gate)) then
		m:SetTranslation(gate:GetPos() - gate:GetForward() * 1.5)
		m:SetScale(Vector(size, size, size))
		cam.PushModelMatrix(m)
		render.OverrideColorWriteEnable(true, false)
		render.OverrideDepthEnable(true, true)
		opening()
		render.OverrideDepthEnable(false, false)
		render.OverrideColorWriteEnable(false, false)
		cam.PopModelMatrix()
	end
	m:SetTranslation(gate:GetPos())
	m:SetScale(Vector(size * long, size, size))
	local eye = WorldToLocal(EyePos(), angle_zero, gate:GetPos(), gate:GetAngles()) / size
	cam.PushModelMatrix(m)
	FILM.Draw(eye, long, CurTime(), strength)
	cam.PopModelMatrix()
end

function ENT:Draw() end
function ENT:DrawTranslucent()
	if (sky3d) then return end
	local gate = self:GetParent()
	if (not IsValid(gate) or self.AGPOff) then return end   -- (AGPOff: the horizon flickers, event_horizon/cl_init.lua)
	if (self:GetFilm()) then self:AGPDrawFilm(gate) else self:AGPDrawWater(gate) end
	-- the ripples of what goes through lie on top (effects/gate_enter.lua leaves them here)
	local ripples = self.AGPRipples
	if (ripples) then
		self.AGPRipples = nil
		for fx in pairs(ripples) do
			if (IsValid(fx)) then
				fx.AGPTurn = true
				fx:Render()
				fx.AGPTurn = nil
			end
		end
	end
end

function ENT:AGPDrawWater(gate)
	if (not body) then buildAll() end
	self.AGPDrawn = FrameNumber()
	local size = self:GetSize()
	if (size <= 0) then size = 1 end
	local open, long = self:AGPShape()
	if (open <= 0.01) then return end
	-- until it is open it lies a little nearer to the eye than the flat horizon, on either side of it
	local front = (EyePos() - gate:GetPos()):Dot(gate:GetForward()) >= 0
	local at = gate:GetPos()
	if (open < 1) then at = at + gate:GetForward() * (front and 1.5 or -1.5) end
	local m = Matrix()
	m:SetTranslation(at)
	m:SetAngles(gate:GetAngles())
	m:Scale(Vector(size * long, size * open, size * open))
	local eye = WorldToLocal(EyePos(), angle_zero, gate:GetPos(), gate:GetAngles()) / size

	local edge
	cam.PushModelMatrix(m)
	-- the outside: seen from everywhere, the water hides what is behind it
	render.OverrideDepthEnable(true, true)
	drawLayers(body, eye.x < 0 and "down" or "up")
	render.OverrideDepthEnable(false, false)
	drawLayers(skin, eye.x < 0 and "down" or "up")
	drawStream(eye, long)
	cam.PopModelMatrix()
	drawFog(gate, size, long, long)
	if (open < 1) then
		local e = Matrix()
		e:SetTranslation(at + gate:GetForward() * (front and 0.5 or -0.5))
		e:SetAngles(gate:GetAngles())
		e:Scale(Vector(size, size, size))
		-- (from the front it comes last, on the finished picture)
		if (not front) then cam.PushModelMatrix(e) drawEdge(open) cam.PopModelMatrix() else edge = e end
	end
	cam.PushModelMatrix(m)

	if (eye.x < 0) then
		-- behind the gate; inside the funnel one sees its inner side
		if (-eye.x < LOOK.length * long and eye.y * eye.y + eye.z * eye.z < OPENING * OPENING) then drawLayers(layersIn, "up") end
		cam.PopModelMatrix()
		return
	end

	-- from the front: through the ring's opening into the funnel. A wall close behind the gate must not cut it off, so
	-- the picture inside the opening is wiped (colour and depth), the funnel drawn, and the opening's own depth put back
	render.SetStencilWriteMask(0xFF)
	render.SetStencilTestMask(0xFF)
	render.ClearStencil()
	render.SetStencilEnable(true)
	render.SetStencilReferenceValue(1)
	render.SetStencilCompareFunction(STENCIL_ALWAYS)
	render.SetStencilPassOperation(STENCIL_REPLACE)
	render.SetStencilFailOperation(STENCIL_KEEP)
	render.SetStencilZFailOperation(STENCIL_KEEP)
	render.OverrideColorWriteEnable(true, false)
	opening()
	render.OverrideColorWriteEnable(false, false)
	render.SetStencilCompareFunction(STENCIL_EQUAL)
	render.SetStencilPassOperation(STENCIL_KEEP)
	render.ClearBuffersObeyStencil(10, 6, 40, 255, true)
	drawLayers(layersIn, "up")
	render.OverrideColorWriteEnable(true, false)
	render.OverrideDepthEnable(true, true)
	opening()
	render.OverrideDepthEnable(false, false)
	render.OverrideColorWriteEnable(false, false)
	render.SetStencilEnable(false)
	cam.PopModelMatrix()
	if (edge) then cam.PushModelMatrix(edge) drawEdge(open) cam.PopModelMatrix() end
end
