-- The strudel of the Movie gate: a water vortex that stands out of the back of the ring while the gate is open.
--
-- Space: the gate's own, already pushed as model matrix. Gate centre = origin, +x out of the front, the strudel runs
-- along -x, +z up. The matrix scales x by `long` (the growth), so everything is built at full length.
--
-- One closed hull of SIDES x RINGS faces, made anew in every picture. On it lie: dark, folded water (a tile that also
-- changes in itself), and the white glints of real ripples, added as light: long streaks round the axis, few and
-- far between in one tile, run together to burnt-out patches in the other. They go round at the ring and out to the
-- nose further back, as the drops do in the film. Where they crowd belongs to the place: the burnt-out
-- mass above at the ring, the underside, a string along the top, the crease before the nose and the nose. The middle
-- stays dark. Every swelling carries its own light along.
-- Only the side towards the eye is drawn (it hides the other one); all of it when the eye is in the water or in
-- front of the ring. While the nose is still blunt the water lies on it flat, so that nothing runs together in circles.
-- The swellings run with the water, round the axis and out to the nose; it grows as in the film: first a blunt,
-- round nose, then the point is drawn out. Sines with unrelated periods: it never repeats.
local mesh, render, math = mesh, render, math
local mPosition, mTexCoord, mColor, mAdvance = mesh.Position, mesh.TexCoord, mesh.Color, mesh.AdvanceVertex
local sin, cos, sqrt, floor, max, abs, pi = math.sin, math.cos, math.sqrt, math.floor, math.max, math.abs, math.pi

local SIDES, RINGS = 32, 18     -- faces round the axis, rings along it
local OPENING = 104             -- radius at the ring
local BODY = 250                -- from the ring to the nose
local FRAMES, FPS = 32, 16      -- the texture's loop
local TILE = 218                -- units a repeat of the water
local WISP = 85                 -- the thread of spray beyond the nose
local WSEG = 8                  -- pieces of the thread
-- one row for every ring: place along the axis (0 = ring, 1 = tip), radius of the grown strudel, height of its
-- centre line (1 = the opening's radius). After the film: an even, lopsided funnel from the full ring to the
-- point. The top line never stands above the ring and falls gently, the underside is a straight slope up to the
-- tip, which sits high. No bulge, no neck, no knob
local PROFILE = {
	{ 0, 1, 0 }, { 0.035, 0.99, 0.006 }, { 0.08, 0.972, 0.018 }, { 0.14, 0.94, 0.038 }, { 0.21, 0.895, 0.068 },
	{ 0.29, 0.835, 0.105 }, { 0.38, 0.758, 0.152 }, { 0.47, 0.675, 0.2 }, { 0.56, 0.588, 0.247 }, { 0.64, 0.505, 0.287 },
	{ 0.7, 0.44, 0.314 }, { 0.76, 0.37, 0.341 }, { 0.83, 0.282, 0.37 }, { 0.91, 0.168, 0.402 }, { 1, 0, 0.44 },
}
-- the swellings: waves round the axis, strength, twist along the axis, speed (radians a second), own pace of
-- getting stronger and weaker. Speed / waves = how fast they go round, speed / twist = how fast they go out: both
-- about as fast as the drops do. Shallow: the cone must stay a cone
local LUMPS = {
	{ 2, 0.050, 5.0, 1.31, 0.531 },
	{ 3, 0.060, 9.0, 2.17, 0.673 },
	{ 5, 0.042, 13.0, 3.41, 0.797 },
	{ 7, 0.026, 19.0, 4.73, 0.911 },
	{ 4, 0.036, 21.0, 4.09, 0.457 },
}
local COLS = SIDES + 1
local ringS, ringFilm, ringDome, ringRise, ringLump = {}, {}, {}, {}, {}
local cosT, sinT = {}, {}
local px, py, pz, nx, ny, nz = {}, {}, {}, {}, {}, {}
local dens, mass, face, flat = {}, {}, {}, {}
local red, green, blue, near, out, nearFull, outFull = {}, {}, {}, {}, {}, {}, {}
local outer = {}
local wispX, wispY, wispZ, wispEdge = {}, {}, {}, {}
local veil = {}
local cy, cz = {}, {}
local lumpC, lumpS = {}, {}
local corner
local matWater, matGlints, matFew, matWisp
local scroll

local function smooth(a, b, x)
	local t = (x - a) / (b - a)
	if (t <= 0) then return 0 end
	if (t >= 1) then return 1 end
	return t * t * (3 - 2 * t)
end

local function setup()
	for i = 0, RINGS do
		local at = i / RINGS * (#PROFILE - 1)
		local low = floor(at)
		local a, b = PROFILE[low + 1], PROFILE[low + 2] or PROFILE[low + 1]
		at = at - low
		local s = a[1] + (b[1] - a[1]) * at
		ringS[i] = s
		ringFilm[i] = a[2] + (b[2] - a[2]) * at
		ringRise[i] = a[3] + (b[3] - a[3]) * at
		ringDome[i] = sqrt(max(1 - s ^ 2.2, 0))
		ringLump[i] = smooth(0, 0.30, s)
		outer[i] = smooth(0.22, 0.5, s)
		cy[i], cz[i] = 0, 0
	end
	for m = 0, #LUMPS do
		local waves = m == 0 and 1 or LUMPS[m][1]
		cosT[m], sinT[m], lumpC[m], lumpS[m] = {}, {}, {}, {}
		for k = 0, SIDES do
			cosT[m][k] = cos(waves * k / SIDES * 2 * pi)
			sinT[m][k] = sin(waves * k / SIDES * 2 * pi)
		end
		for i = 0, RINGS do lumpC[m][i], lumpS[m][i] = 0, 0 end
	end
	corner = {}
	for i = 0, RINGS do
		for k = 0, SIDES do
			local n = i * COLS + k
			corner[n] = Vector(0, 0, 0)
			px[n], py[n], pz[n], nx[n], ny[n], nz[n], veil[n] = 0, 0, 0, 0, 0, 0, 0
			dens[n], mass[n], face[n], flat[n] = 0, 0, 1, 0
		end
	end
	scroll = Matrix()
	for j = 0, WSEG do wispX[j], wispY[j], wispZ[j] = 0, 0, 0 end
	for j = 0, WSEG * 2 + 1 do wispEdge[j] = Vector(0, 0, 0) end
	matWater = Material("agp/horizon/film_water")
	matGlints = Material("agp/horizon/film_glints")
	matFew = Material("agp/horizon/film_glints_few")
	matWisp = Material("agp/horizon/strudel_wisp")
end

-- the hull at this moment: places, and the way each bit of skin faces (in true lengths, the growth counted in)
local function shape(now, long)
	-- (how far the blunt nose has been drawn out to the point; the swellings are there from the start)
	local grown, lifted, alive = smooth(0.3, 1, long), smooth(0.05, 0.75, long), smooth(0.05, 0.4, long)
	for m = 1, #LUMPS do
		local l = LUMPS[m]
		local size = l[2] * (0.7 + 0.3 * sin(now * l[5] + m * 1.9)) * alive
		local turn = 0.6 * sin(now * l[5] * 0.618 + m) - l[4] * now
		local c, s = lumpC[m], lumpS[m]
		for i = 0, RINGS do
			local at = l[3] * ringS[i] + turn
			c[i] = size * ringLump[i] * cos(at)
			s[i] = size * ringLump[i] * sin(at)
		end
	end
	local c0, s0 = cosT[0], sinT[0]
	local c1, s1, c2, s2, c3, s3, c4, s4, c5, s5 = cosT[1], sinT[1], cosT[2], sinT[2], cosT[3], sinT[3], cosT[4], sinT[4], cosT[5], sinT[5]
	local a1, b1, a2, b2, a3, b3 = lumpC[1], lumpS[1], lumpC[2], lumpS[2], lumpC[3], lumpS[3]
	local a4, b4, a5, b5 = lumpC[4], lumpS[4], lumpC[5], lumpS[5]
	for i = 0, RINGS do
		local s = ringS[i]
		local soft = ringLump[i] * alive
		local r = OPENING * (ringDome[i] + (ringFilm[i] - ringDome[i]) * grown)
			* (1 + soft * (0.03 * sin(5.0 * s - now * 0.31) + 0.02 * sin(8.3 * s + now * 0.233 + 1.3)))
		local rise = ringRise[i]
		local my = OPENING * s * (0.03 * sin(now * 0.227 + 2.2) + 0.02 * sin(4.1 * s + now * 0.271))
		local mz = OPENING * (rise * lifted + s * (0.03 * sin(now * 0.313 + 1.0) + 0.02 * sin(5.3 * s - now * 0.193)))
		cy[i], cz[i] = my, mz
		local x = -BODY * s
		local row = i * COLS
		local e1, f1, e2, f2, e3, f3, e4, f4, e5, f5 = a1[i], b1[i], a2[i], b2[i], a3[i], b3[i], a4[i], b4[i], a5[i], b5[i]
		local under, string = 1 - 0.35 * smooth(0.45, 0.7, s), 0.85 * smooth(0.2, 0.34, s)
		local always = max(0.9 * smooth(0.88, 0.97, s), 0.4 * (1 - smooth(0, 0.16, s)))
		local tail = 0.7 * smooth(0.76, 0.82, s)
		for k = 0, SIDES - 1 do
			local swell = e1 * c1[k] + f1 * s1[k] + e2 * c2[k] + f2 * s2[k] + e3 * c3[k] + f3 * s3[k]
				+ e4 * c4[k] + f4 * s4[k] + e5 * c5[k] + f5 * s5[k]
			local f = r * (1 + swell)
			local n = row + k
			local up = s0[k]
			local top = smooth(-0.05, 0.4, up) * (1 - smooth(0.24 + 0.12 * up, 0.42 + 0.14 * up, s))
			local crease = (s - 0.75 + 0.13 * up) / 0.032
			crease = crease * crease < 6 and 0.85 * 2.718 ^ (-0.5 * crease * crease) * smooth(-0.9, -0.3, up) or 0
			dens[n] = max(top, 0.9 * smooth(0.15, 0.75, -up) * under, string * smooth(0.72, 0.97, up), crease, always, tail * smooth(0, 0.4, -up)) + 2.4 * swell
			mass[n] = top + 1.2 * swell
			px[n], py[n], pz[n] = x, my + f * c0[k], mz + f * s0[k]
		end
		px[row + SIDES], py[row + SIDES], pz[row + SIDES] = x, py[row], pz[row]
		dens[row + SIDES], mass[row + SIDES] = dens[row], mass[row]
	end
	for i = 0, RINGS do
		local row = i * COLS
		local up, down = (i < RINGS and i + 1 or i) * COLS, (i > 0 and i - 1 or i) * COLS
		local sx = (px[up] - px[down]) * long
		for k = 0, SIDES - 1 do
			local n = row + k
			local a, b = row + k + 1, row + (k > 0 and k - 1 or SIDES - 1)
			local ty, tz = py[a] - py[b], pz[a] - pz[b]
			local sy, sz = py[up + k] - py[down + k], pz[up + k] - pz[down + k]
			-- (along the axis) x (round the axis) points out of the water
			local ax, ay, az = sy * tz - sz * ty, -sx * tz, sx * ty
			local len = sqrt(ax * ax + ay * ay + az * az)
			if (len < 0.0001) then ax, ay, az, len = -1, 0, 0, 1 end
			nx[n], ny[n], nz[n] = ax / len, ay / len, az / len
			corner[n]:SetUnpacked(px[n], py[n], pz[n])
		end
		local n = row + SIDES
		nx[n], ny[n], nz[n] = nx[row], ny[row], nz[row]
		corner[n]:SetUnpacked(px[n], py[n], pz[n])
	end
end

-- how much the water hides at every corner, from this eye
local function look(ex, ey, ez, long, strength)
	-- is the eye in the water, or in front of the ring? Then the skin is seen from within
	local inside = ex > 0
	local es = -ex / (BODY * long)
	if (es > 0 and es < 1) then
		local i = 0
		while (i < RINGS and ringS[i + 1] < es) do i = i + 1 end
		local n = i * COLS
		local dy, dz, ry, rz = ey - cy[i], ez - cz[i], py[n] - cy[i], pz[n] - cz[i]
		inside = dy * dy + dz * dz < (ry * ry + rz * rz) * 0.8
	end
	local full = floor(strength * 255)
	for i = 0, RINGS do
		local row = i * COLS
		-- (thin at the outline, but not where the water stands in the ring)
		local soft = ringS[i] > 0.1 and 9 or 60
		for k = 0, SIDES - 1 do
			local n = row + k
			local dx, dy, dz = ex - px[n] * long, ey - py[n], ez - pz[n]
			local facing = (dx * nx[n] + dy * ny[n] + dz * nz[n]) / (sqrt(dx * dx + dy * dy + dz * dz) + 0.001)
			face[n] = facing < 0 and -facing or facing
			if (inside) then
				veil[n] = full
			else
				local thick = facing * soft
				veil[n] = thick <= 0 and 0 or (thick >= 1 and full or floor(full * thick))
			end
		end
		veil[row + SIDES], face[row + SIDES] = veil[row], face[row]
	end
end

local rowV = {}
local function clamp(x) return x < 0 and 0 or (x > 1 and 1 or x) end
-- the colours of every corner: the water (red, green, blue), the strength of the few glints and of the full patches,
-- near the ring and further out
local function paint(blunt)
	for i = 0, RINGS do
		local far = outer[i]
		for n = i * COLS, i * COLS + SIDES do
			local m, d, edge = clamp(mass[n]), clamp(dens[n]), 1 - smooth(0.1, 0.5, face[n])
			red[n] = floor(255 * clamp(0.40 + 0.45 * m + 0.08 * edge))
			green[n] = floor(255 * clamp(0.47 + 0.42 * m + 0.10 * edge))
			blue[n] = floor(255 * clamp(0.54 + 0.38 * m + 0.12 * edge))
			local flatten = blunt > 0 and blunt * smooth(0.45, 0.8, abs(nx[n])) or 0
			local light = veil[n] * (1 - flatten)
			flat[n] = veil[n] * flatten
			local few, full = light * smooth(0.10, 0.42, d), light * smooth(0.42, 0.95, d)
			near[n], out[n] = floor(few * (1 - far)), floor(few * far)
			nearFull[n], outFull[n] = floor(full * (1 - far)), floor(full * far)
		end
	end
end
local function waterCorner(n, k, i)
	mPosition(corner[n])
	mTexCoord(0, k / SIDES, rowV[i])
	mColor(red[n], green[n], blue[n], veil[n])
	mAdvance()
end
local function lightCorner(n, k, i, light)
	local c = light[n]
	mPosition(corner[n])
	mTexCoord(0, k / SIDES, rowV[i])
	mColor(c, c, c, 255)
	mAdvance()
end
-- (light is added: the order does not matter)
local function glints(light)
	local count = 0
	for n = 0, RINGS * COLS - 1 do
		if (n % COLS < SIDES and light[n] + light[n + 1] + light[n + COLS] + light[n + COLS + 1] > 0) then count = count + 1 end
	end
	if (count == 0) then return end
	mesh.Begin(MATERIAL_QUADS, count)
	for i = 0, RINGS - 1 do
		for k = 0, SIDES - 1 do
			local a = i * COLS + k
			if (light[a] + light[a + 1] + light[a + COLS] + light[a + COLS + 1] > 0) then
				lightCorner(a, k, i, light) lightCorner(a + 1, k + 1, i, light)
				lightCorner(a + COLS + 1, k + 1, i + 1, light) lightCorner(a + COLS, k, i + 1, light)
			end
		end
	end
	mesh.End()
end
-- the blunt nose while it grows: laid on flat from behind
local function nose(water)
	mesh.Begin(MATERIAL_QUADS, SIDES * RINGS)
	for i = 0, RINGS - 1 do
		for k = 0, SIDES - 1 do
			for c = 1, 4 do
				local n = (c > 2 and i + 1 or i) * COLS + ((c == 2 or c == 3) and k + 1 or k)
				local f = flat[n]
				mPosition(corner[n])
				mTexCoord(0, py[n], pz[n])
				if (water) then
					mColor(red[n], green[n], blue[n], floor(f))
				else
					f = floor(f * smooth(0.1, 0.8, dens[n]))
					mColor(f, f, f, 255)
				end
				mAdvance()
			end
		end
	end
	mesh.End()
end
local function lay(mat, a, b, c, d, e, f)
	scroll:SetUnpacked(a, b, 0, c % 1, d, e, 0, f % 1, 0, 0, 1, 0, 0, 0, 0, 1)
	mat:SetMatrix("$basetexturetransform", scroll)
end

-- the hull: the columns on the far side of the axis first, the nearest last
local function hull(ex, ey, ez, long, now)
	local count = 0
	for i = 0, RINGS - 1 do
		local row = i * COLS
		for k = 0, SIDES - 1 do
			local a = row + k
			if (veil[a] + veil[a + 1] + veil[a + COLS] + veil[a + COLS + 1] > 0) then count = count + 1 end
		end
	end
	if (count == 0) then return end

	-- the column that lies farthest from the eye, seen from the middle of the strudel
	local mid = floor(RINGS / 2)
	local ay, az = cy[mid] - ey, cz[mid] - ez
	local best, farthest = -1e30, 0
	local c0, s0 = cosT[0], sinT[0]
	for k = 0, SIDES - 1 do
		local d = ay * c0[k] + az * s0[k]
		if (d > best) then best, farthest = d, k end
	end
	-- (the nose hides the body from behind, the body hides the nose from the front)
	local first, last, step = 0, RINGS - 1, 1
	if (ex > -BODY * 0.5 * long) then first, last, step = last, first, -1 end

	for i = 0, RINGS do rowV[i] = ringS[i] * BODY * long end
	local blunt = 1 - smooth(0.5, 1, long)
	paint(blunt)
	local frame = floor(now * FPS) % FRAMES
	matWater:SetInt("$frame", frame)
	matGlints:SetInt("$frame", frame)
	matFew:SetInt("$frame", frame)
	lay(matWater, 3, 0.0022, now * 0.40, 0, 1 / TILE, -now * 0.2)
	render.SetMaterial(matWater)
	mesh.Begin(MATERIAL_QUADS, count)
	for j = 0, SIDES - 1 do
		local half = floor((j + 1) / 2)
		local k = (farthest + (j % 2 == 0 and half or -half)) % SIDES
		for i = first, last, step do
			local a = i * COLS + k
			local b, c, d = a + 1, a + COLS + 1, a + COLS
			if (veil[a] + veil[b] + veil[c] + veil[d] > 0) then
				waterCorner(a, k, i) waterCorner(b, k + 1, i) waterCorner(c, k + 1, i + 1) waterCorner(d, k, i + 1)
			end
		end
	end
	mesh.End()
	if (blunt > 0) then
		lay(matWater, 1 / TILE, 0, now * 0.05, 0, 1 / TILE, now * 0.03)
		nose(true)
	end
	-- (0.135 turns a second at the ring; 50 units a second out to the nose)
	for i = 1, 2 do
		local mat = i == 1 and matFew or matGlints
		render.SetMaterial(mat)
		lay(mat, 7, 0.0031, now * 0.945, 0, 1 / 95, -now * 0.174)
		glints(i == 1 and near or nearFull)
		lay(mat, 5, 0.0055, now * 0.17, 0, 1 / 88, -now * 0.57)
		glints(i == 1 and out or outFull)
	end
	if (blunt > 0) then
		lay(matGlints, 1 / 95, 0, now * 0.10, 0, 1 / 95, now * 0.07)
		nose(false)
	end
	scroll:Identity()
	matGlints:SetMatrix("$basetexturetransform", scroll)
	matFew:SetMatrix("$basetexturetransform", scroll)
	matWater:SetMatrix("$basetexturetransform", scroll)
end

-- the thread of spray: leaves the nose the way the strudel points, wanders, widens and thins out.
-- A ribbon that turns its flat side to the eye
local function drawWisp(ex, ey, ez, long, now, strength)
	local top, back = RINGS, RINGS - 6
	local run = BODY * (1 - ringS[back])
	local fy, fz = (cy[top] - cy[back]) / run, (cz[top] - cz[back]) / run
	for j = 0, WSEG do
		local t = j / WSEG
		local far = (t - 0.1) * WISP
		local sway = t * t * 16
		wispX[j] = -BODY - far
		wispY[j] = cy[top] + fy * far * (1 - 0.5 * t) + sway * (sin(now * 0.53 + 5 * t) + 0.6 * sin(now * 0.337 - 3.1 * t + 1))
		wispZ[j] = cz[top] + fz * far * (1 - 0.5 * t) + sway * (sin(now * 0.431 + 4.3 * t + 2) + 0.6 * sin(now * 0.289 - 2.6 * t)) + 10 * t * t
	end
	for j = 0, WSEG do
		local a, b = j > 0 and j - 1 or j, j < WSEG and j + 1 or j
		local x, y, z = wispX[j], wispY[j], wispZ[j]
		local tx, ty, tz = (wispX[b] - wispX[a]) * long, wispY[b] - wispY[a], wispZ[b] - wispZ[a]
		local dx, dy, dz = ex - x * long, ey - y, ez - z
		local sx, sy, sz = ty * dz - tz * dy, tz * dx - tx * dz, tx * dy - ty * dx
		local len = sqrt(sx * sx + sy * sy + sz * sz)
		if (len < 0.0001) then sx, sy, sz, len = 0, 0, 1, 1 end
		local half = (4 + 9 * j / WSEG) / len
		wispEdge[j * 2]:SetUnpacked(x - sx * half / long, y - sy * half, z - sz * half)
		wispEdge[j * 2 + 1]:SetUnpacked(x + sx * half / long, y + sy * half, z + sz * half)
	end
	lay(matWisp, 1, 0, 0, 0, 1, -now * 0.9)
	render.SetMaterial(matWisp)
	mesh.Begin(MATERIAL_QUADS, WSEG)
	for j = 0, WSEG - 1 do
		local t1, t2 = j / WSEG, (j + 1) / WSEG
		local a1 = floor(215 * strength * smooth(0, 0.2, t1) * (1 - smooth(0.3, 1, t1)))
		local a2 = floor(215 * strength * smooth(0, 0.2, t2) * (1 - smooth(0.3, 1, t2)))
		mPosition(wispEdge[j * 2]) mTexCoord(0, 0, t1 * 0.6) mColor(226, 236, 255, a1) mAdvance()
		mPosition(wispEdge[j * 2 + 1]) mTexCoord(0, 1, t1 * 0.6) mColor(226, 236, 255, a1) mAdvance()
		mPosition(wispEdge[j * 2 + 3]) mTexCoord(0, 1, t2 * 0.6) mColor(226, 236, 255, a2) mAdvance()
		mPosition(wispEdge[j * 2 + 2]) mTexCoord(0, 0, t2 * 0.6) mColor(226, 236, 255, a2) mAdvance()
	end
	mesh.End()
end

-- eye: in the gate's space, not scaled by the growth. long: 0 .. 1, the growth the matrix holds. strength: 0 .. 1
local function Draw(eye, long, now, strength)
	if (not corner) then setup() end
	strength = strength or 1
	if (strength <= 0.004) then return end
	if (strength > 1) then strength = 1 end
	long = max(long or 1, 0.02)
	local ex, ey, ez = eye.x, eye.y, eye.z

	shape(now, long)
	look(ex, ey, ez, long, strength)
	hull(ex, ey, ez, long, now)
	local spray = strength * smooth(0.5, 1, long)
	if (spray > 0.004) then drawWisp(ex, ey, ez, long, now, spray) end
end

return {
	length = 340,
	radius = 150,
	Draw = Draw,
}
