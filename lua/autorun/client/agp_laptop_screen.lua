--[[
	Ascension Gates: the screen of the field laptop (mobile_dhd with the laptop model), drawn after the gate dialling
	screen of the SGC's computers in the later seasons of Stargate SG-1 (as seen in "Window of Opportunity" and "48 Hours"):
	teal lines on black, the gate ring in the middle, every chevron joined by a line to its numbered symbol box on the right.

	What never changes is drawn once into a render target (the page, plus the ring with the iris and with the open wormhole
	as two small cut-outs below it); a frame only adds the ring's ticks, the lines, the chevrons, the boxes and the texts.
	The laptop's server part tells in the NWString "AGPDial" which chevron locked for which symbol (see ParseDial).
]]
AGP = AGP or {}
local S = {}
AGP.LaptopScreen = S

local sin, cos, rad, floor, min, max, abs = math.sin, math.cos, math.rad, math.floor, math.min, math.max, math.abs
local SetCol, Rect, Poly = surface.SetDrawColor, surface.DrawRect, surface.DrawPoly
local SetFont, SetTextPos, SetTextCol, DrawText, TextSize = surface.SetFont, surface.SetTextPos, surface.SetTextColor, surface.DrawText, surface.GetTextSize

local W, H, RTS = 896, 672, 1024
local CX, CY = 420, 292                         -- the ring's centre
local RO, RB1, RB2, RI, RD = 206, 191, 171, 161, 157   -- outer circle, the symbol band (outer, inner), inner circle, the disc inside
local CH = { top = 217, half = 21, notch = 10, mid = 191, tip = 175 }   -- a chevron: its outer edge, half its width, the notch, where the arms meet, its tip
local CUT = 162                                 -- half the side of the ring cut-outs (iris, wormhole) in the render target
local TURN = { 40, 80, 120, 240, 280, 320, 0, 160, 200 }   -- where chevron 1-9 sits, clockwise from the top
local USUAL = { [7] = { 1, 2, 3, 4, 5, 6, 7 }, [8] = { 1, 2, 3, 4, 5, 6, 8, 7 }, [9] = { 1, 2, 3, 4, 5, 6, 8, 9, 7 } }   -- the order most gates lock in
local STATE = { [0] = "agp_laptop_nogate", "agp_laptop_ready", "agp_laptop_dialling", "agp_laptop_open", "agp_laptop_incoming" }
local TICKS, TICK_SIGN = 39, -1                 -- symbol cells of the ring; DrawTexturedRectRotated turns counter-clockwise
local BOX = { x = 718, w = 100, top = 74, span = 530 }   -- the symbol boxes
local STBOX = { x = 204, y = 542, w = 444, h = 66 }      -- the state text's box

local COL = {
	teal = Color(60, 190, 185), dim = Color(30, 100, 100), cream = Color(232, 240, 205), creamdim = Color(120, 126, 108),
	red = Color(228, 62, 42), reddark = Color(84, 18, 12), green = Color(70, 225, 100), text = Color(180, 226, 216),
	white = Color(255, 255, 255), iris = Color(70, 92, 92), blade = Color(196, 206, 186), water = Color(16, 62, 86), ripple = Color(70, 160, 180),
}

surface.CreateFont("AGPLapLbl", { font = "Roboto", size = 13, weight = 700, antialias = true })
surface.CreateFont("AGPLapTiny", { font = "Roboto", size = 11, weight = 500, antialias = true })
surface.CreateFont("AGPLapCode", { font = "Roboto", size = 17, weight = 700, antialias = true })
surface.CreateFont("AGPLapLog", { font = "Roboto", size = 20, weight = 700, antialias = true })
surface.CreateFont("AGPLapNum", { font = "Roboto", size = 24, weight = 700, antialias = true })
surface.CreateFont("AGPLapName", { font = "Roboto", size = 14, weight = 700, antialias = true, extended = true })
local STFONT, STSIZE = {}, { 52, 42, 33, 26, 20, 16 }   -- the state text takes the biggest that fits its box
for i, size in ipairs(STSIZE) do
	STFONT[i] = "AGPLapState" .. i
	surface.CreateFont(STFONT[i], { font = "Roboto", size = size, weight = 700, antialias = true, extended = true })
end

-- the gate symbols: one set of sizes per symbol font, made when a gate of that kind is first shown
local GFACE = { sg1 = "AGP Glyphs SG1", concept = "AGP Glyphs Concept", atlantis = "AGP Glyphs Atlantis", universe = "AGP Glyphs Universe" }
local GSIZE = { big = 255, fly = 130, [7] = 70, [8] = 60, [9] = 52 }
local glyphSets, glyphW = {}, {}
local function Glyphs(kind)
	local g = glyphSets[kind]
	if (g) then return g end
	g = {}
	for id, size in pairs(GSIZE) do
		g[id] = "AGPLapG" .. kind .. tostring(id)
		surface.CreateFont(g[id], { font = GFACE[kind], size = size, weight = 400, antialias = true, extended = true })
	end
	glyphSets[kind] = g
	return g
end

-- a symbol with its middle at x, y (the symbols sit a little above the middle of their line)
local function Glyph(font, size, ch, x, y)
	local ws = glyphW[font]
	if (not ws) then ws = {}; glyphW[font] = ws end
	SetFont(font)
	local w = ws[ch]
	if (not w) then w = TextSize(ch); ws[ch] = w end
	SetTextPos(floor(x - w / 2), floor(y - size * 0.47))
	DrawText(ch)
end

--################# Shapes (only used while the page or a line's path is built, never per frame)

-- four corners as a polygon surface.DrawPoly accepts (clockwise on the screen)
local function Quad(x1, y1, x2, y2, x3, y3, x4, y4)
	local p = { { x = x1, y = y1 }, { x = x2, y = y2 }, { x = x3, y = y3 }, { x = x4, y = y4 } }
	local a = 0
	for i = 1, 4 do
		local q, r = p[i], p[i % 4 + 1]
		a = a + q.x * r.y - r.x * q.y
	end
	if (a < 0) then p[1], p[2], p[3], p[4] = p[4], p[3], p[2], p[1] end
	return p
end

local function LineQuad(x1, y1, x2, y2, w)
	local dx, dy = x2 - x1, y2 - y1
	local l = math.sqrt(dx * dx + dy * dy)
	if (l < 0.01) then return end
	local nx, ny = -dy / l * w / 2, dx / l * w / 2
	return Quad(x1 + nx, y1 + ny, x2 + nx, y2 + ny, x2 - nx, y2 - ny, x1 - nx, y1 - ny)
end

-- a line of width w: a rectangle when it is level or upright, else a polygon
local function Thick(x1, y1, x2, y2, w)
	if (abs(x1 - x2) < 0.01) then
		Rect(floor(x1 - w / 2 + 0.5), floor(min(y1, y2) + 0.5), w, floor(abs(y2 - y1) + 0.5))
	elseif (abs(y1 - y2) < 0.01) then
		Rect(floor(min(x1, x2) + 0.5), floor(y1 - w / 2 + 0.5), floor(abs(x2 - x1) + 0.5), w)
	else
		local q = LineQuad(x1, y1, x2, y2, w)
		if (q) then draw.NoTexture(); Poly(q) end
	end
end

-- an arc around cx, cy from angle a1 to a2 (clockwise from the top)
local function Arc(cx, cy, r, w, a1, a2, steps)
	draw.NoTexture()
	local r1, r2 = r - w / 2, r + w / 2
	local ps, pc = sin(rad(a1)), cos(rad(a1))
	for i = 1, steps do
		local a = rad(a1 + (a2 - a1) * i / steps)
		local s, c = sin(a), cos(a)
		Poly(Quad(cx + ps * r1, cy - pc * r1, cx + ps * r2, cy - pc * r2, cx + s * r2, cy - c * r2, cx + s * r1, cy - c * r1))
		ps, pc = s, c
	end
end

local function Disc(cx, cy, r, steps)
	local p = {}
	for i = 1, steps do
		local a = rad(i * 360 / steps)
		p[i] = { x = cx + sin(a) * r, y = cy - cos(a) * r }
	end
	draw.NoTexture()
	Poly(p)
end

local function Box(x, y, w, h, t)
	Rect(x, y, w, t); Rect(x, y + h - t, w, t); Rect(x, y + t, t, h - 2 * t); Rect(x + w - t, y + t, t, h - 2 * t)
end

-- fixed words of the screen, letter by letter with some room between them. align: 0 left, 1 middle, 2 right
local function Label(font, text, x, y, gap, align)
	SetFont(font)
	local w = -gap
	for i = 1, #text do w = w + TextSize(text:sub(i, i)) + gap end
	if (align == 1) then x = x - w / 2 elseif (align == 2) then x = x - w end
	for i = 1, #text do
		local ch = text:sub(i, i)
		SetTextPos(floor(x + 0.5), y)
		DrawText(ch)
		x = x + TextSize(ch) + gap
	end
end

-- a point of the ring: r out from the middle at angle a, side to the right of that direction
local function RingPoint(cx, cy, a, r, side)
	local s, c = sin(rad(a)), cos(rad(a))
	return cx + s * r + c * side, cy - c * r + s * side
end

-- the parts of chevron i around cx, cy: its two arms, the lamp between them, and its whole body
local function ChevronParts(cx, cy, i)
	local a = TURN[i]
	local function P(r, side) return RingPoint(cx, cy, a, r, side) end
	local ax, ay = P(CH.top, -CH.half); local bx, by = P(CH.top, -CH.notch); local mx, my = P(CH.mid, 0); local tx, ty = P(CH.tip, 0)
	local ex, ey = P(CH.top, CH.half); local fx, fy = P(CH.top, CH.notch)
	local lx, ly = P(CH.top - 1, 3 - CH.notch); local kx, ky = P(CH.top - 1, CH.notch - 3); local nx, ny = P(CH.mid + 6, 0)
	local lamp = { { x = lx, y = ly }, { x = kx, y = ky }, { x = nx, y = ny } }
	local body = { { x = ax, y = ay }, { x = ex, y = ey }, { x = tx, y = ty } }
	return Quad(ax, ay, bx, by, mx, my, tx, ty), Quad(ex, ey, fx, fy, mx, my, tx, ty), lamp, body
end

-- a locked chevron is drawn filled: its whole body, then the lamp
local CHEV = {}
for i = 1, 9 do
	local _, _, lamp, body = ChevronParts(CX, CY, i)
	CHEV[i] = { body, lamp }
end

--################# The page that never changes

-- rows of numbers for the two data boxes
local ROWS = {}
do
	local seed = 20731
	local function Rnd(n) seed = (seed * 16807) % 2147483647; return seed % n end
	for i = 1, 40 do
		local kind = Rnd(4)
		if (kind == 0) then
			ROWS[i] = string.format("%02d %02d %04d : %d%d", Rnd(100), Rnd(100), Rnd(10000), Rnd(2), Rnd(2))
		elseif (kind == 1) then
			ROWS[i] = string.format("%d%d%d%d%d%d%d%d  %03d", Rnd(2), Rnd(2), Rnd(2), Rnd(2), Rnd(2), Rnd(2), Rnd(2), Rnd(2), Rnd(1000))
		elseif (kind == 2) then
			ROWS[i] = string.format("%04d-%02d : %d %03d", Rnd(10000), Rnd(100), Rnd(10), Rnd(1000))
		else
			ROWS[i] = string.format("%03d:%03d:%03d  %02d", Rnd(1000), Rnd(1000), Rnd(1000), Rnd(100))
		end
	end
end

-- the rows of both data boxes, moved on by step lines
local function DataRows(ox, oy, step)
	SetCol(0, 0, 0, 255)
	Rect(ox + 20, oy + 128, 136, 132); Rect(ox + 20, oy + 276, 136, 124)
	SetFont("AGPLapTiny")
	SetTextCol(COL.creamdim)
	for i = 0, 10 do
		SetTextPos(ox + 23, oy + 128 + i * 12)
		DrawText(ROWS[(step + i) % #ROWS + 1])
	end
	for i = 0, 9 do
		SetTextPos(ox + 23, oy + 277 + i * 12)
		DrawText(ROWS[(step * 2 + 17 + i) % #ROWS + 1])
	end
end

-- the ring without what moves: circles, the unlit chevrons, clamps and marks
local function RingStatic(cx, cy)
	SetCol(COL.teal)
	Arc(cx, cy, RO, 4, 0, 360, 96)
	Arc(cx, cy, RI, 2, 0, 360, 96)
	SetCol(COL.dim)
	Arc(cx, cy, RO - 7, 1.4, 0, 360, 96)
	SetCol(COL.cream)
	Arc(cx, cy, RB1, 1.6, 0, 360, 96)
	Arc(cx, cy, RB2, 1.6, 0, 360, 96)
	for i = 1, 9 do   -- the chevrons' outlines
		local a = TURN[i]
		local function L(r1, s1, r2, s2)
			local x1, y1 = RingPoint(cx, cy, a, r1, s1)
			local x2, y2 = RingPoint(cx, cy, a, r2, s2)
			Thick(x1, y1, x2, y2, 1.4)
		end
		SetCol(0, 0, 0, 255)
		local l, r = ChevronParts(cx, cy, i)
		draw.NoTexture(); Poly(l); Poly(r)
		SetCol(COL.cream)
		L(CH.top, -CH.half, CH.top, -CH.notch); L(CH.top, -CH.notch, CH.mid, 0); L(CH.tip, 0, CH.top, -CH.half)
		L(CH.top, CH.half, CH.top, CH.notch); L(CH.top, CH.notch, CH.mid, 0); L(CH.tip, 0, CH.top, CH.half)
	end
	for _, a in ipairs({ 20, 340, 140, 220, 180 }) do   -- the clamps on the outer circle
		local function L(r1, s1, r2, s2)
			local x1, y1 = RingPoint(cx, cy, a, r1, s1)
			local x2, y2 = RingPoint(cx, cy, a, r2, s2)
			Thick(x1, y1, x2, y2, 1.4)
		end
		SetCol(0, 0, 0, 255)
		local x1, y1 = RingPoint(cx, cy, a, RO + 6, -10); local x2, y2 = RingPoint(cx, cy, a, RO + 6, 10)
		local x3, y3 = RingPoint(cx, cy, a, RO - 5, 10); local x4, y4 = RingPoint(cx, cy, a, RO - 5, -10)
		draw.NoTexture(); Poly(Quad(x1, y1, x2, y2, x3, y3, x4, y4))
		SetCol(COL.cream)
		L(RO + 6, -10, RO + 6, 10); L(RO - 5, -10, RO - 5, 10); L(RO + 6, -10, RO - 5, -10); L(RO + 6, 10, RO - 5, 10)
		L(RO + 6, -3, RO - 5, -3); L(RO + 6, 3, RO - 5, 3)
	end
	SetCol(COL.cream)
	for _, a in ipairs({ 25, 57, 135, 225, 303, 335 }) do   -- the marks around the ring
		local x1, y1 = RingPoint(cx, cy, a, RO + 30, -13)
		local x2, y2 = RingPoint(cx, cy, a, RO + 30, 13)
		Thick(x1, y1, x2, y2, 5)
	end
end

-- what fills the ring: 1 the closed iris, 2 the open wormhole
local function RingFill(cx, cy, kind)
	if (kind == 1) then
		SetCol(COL.iris)
		Disc(cx, cy, RD, 64)
		SetCol(COL.blade)
		for b = 0, 19 do   -- the blades, bent like the iris's
			local px, py
			for j = 0, 8 do
				local r = 16 + (RD - 18) * j / 8
				local x, y = RingPoint(cx, cy, b * 18 + 64 * (j / 8) ^ 1.3, r, 0)
				if (px) then Thick(px, py, x, y, 1.4) end
				px, py = x, y
			end
		end
		Arc(cx, cy, RD - 1, 2, 0, 360, 72)
		SetCol(COL.cream)
		Disc(cx, cy, 11, 20)
		for b = 0, 15 do
			local x1, y1 = RingPoint(cx, cy, b * 22.5, 11, 0)
			local x2, y2 = RingPoint(cx, cy, b * 22.5, 22, 0)
			Thick(x1, y1, x2, y2, 1.4)
		end
	else
		SetCol(COL.water)
		Disc(cx, cy, RD, 64)
		SetCol(26, 92, 120, 255)
		Disc(cx, cy, 74, 40)
		SetCol(40, 124, 152, 255)
		Disc(cx, cy, 30, 24)
		SetCol(COL.ripple)
		for _, r in ipairs({ 30, 52, 74, 98, 122, 142 }) do Arc(cx, cy, r, 1.4, 0, 360, 64) end
		SetCol(150, 232, 240, 255)
		Arc(cx, cy, RD - 2, 3, 0, 360, 72)
	end
end

local function Page(ox, oy, step)
	local teal, dim, cream = COL.teal, COL.dim, COL.cream
	-- the frame with its round corners
	SetCol(teal)
	local x1, y1, x2, y2, r = ox + 6, oy + 6, ox + W - 6, oy + H - 6, 24
	Thick(x1 + r, y1, x2 - r, y1, 2); Thick(x1 + r, y2, x2 - r, y2, 2)
	Thick(x1, y1 + r, x1, y2 - r, 2); Thick(x2, y1 + r, x2, y2 - r, 2)
	Arc(x1 + r, y1 + r, r, 2, 270, 360, 8); Arc(x2 - r, y1 + r, r, 2, 0, 90, 8)
	Arc(x2 - r, y2 - r, r, 2, 90, 180, 8); Arc(x1 + r, y2 - r, r, 2, 180, 270, 8)
	-- the emblem: a ring with the sign of Earth's gate
	Arc(ox + 50, oy + 56, 32, 2, 0, 360, 48)
	SetCol(dim)
	Arc(ox + 50, oy + 56, 27, 1.4, 0, 360, 48)
	Disc(ox + 50, oy + 56, 22, 32)
	SetCol(teal)
	Thick(ox + 50, oy + 40, ox + 38, oy + 72, 3); Thick(ox + 50, oy + 40, ox + 62, oy + 72, 3)
	Arc(ox + 50, oy + 34, 4, 2, 0, 360, 12)
	-- small marks beside it and along the top
	local seed = 977
	local function Rnd(n) seed = (seed * 16807) % 2147483647; return seed % n end
	for i = 0, 5 do
		SetCol((Rnd(3) == 0) and cream or dim)
		Rect(ox + 104 + Rnd(3) * 14, oy + 18 + i * 14, 3 + Rnd(2) * 3, 4 + Rnd(6))
	end
	SetCol(dim)
	Rect(ox + 98, oy + 14, 1, 86); Rect(ox + 146, oy + 14, 1, 86)
	local x = 196
	while (x < 700) do
		local w = 2 + Rnd(3) * 2
		SetCol((Rnd(4) == 0) and cream or dim)
		Rect(ox + x, oy + 14 + Rnd(2) * 3, w, 3 + Rnd(2) * 3)
		x = x + w + 6 + Rnd(30)
	end
	-- DESTINATION above the boxes
	SetCol(dim)
	Box(ox + 728, oy + 11, 144, 7, 1)
	for i = 1, 8 do Rect(ox + 728 + i * 16, oy + 11, 1, 4) end
	SetTextCol(COL.text)
	Label("AGPLapLbl", "DESTINATION", ox + 870, oy + 20, 2, 2)
	-- the two data boxes
	SetCol(teal)
	Box(ox + 16, oy + 106, 144, 156, 2); Box(ox + 16, oy + 272, 144, 132, 2)
	SetCol(dim)
	Rect(ox + 20, oy + 125, 136, 1)
	DataRows(ox, oy, step)
	-- the seven log rows
	SetCol(teal)
	Box(ox + 16, oy + 414, 170, 196, 2)
	SetTextCol(cream)
	SetFont("AGPLapLog")
	for k = 1, 7 do
		local y = oy + 436 + (k - 1) * 26
		SetCol(COL.creamdim)
		Box(ox + 28, y - 4, 38, 8, 1); Box(ox + 74, y - 4, 38, 8, 1)
		SetTextPos(ox + 122, y - 10)
		DrawText(tostring(k))
	end
	SetTextCol(COL.creamdim)
	for k = 1, 7 do Label("AGPLapTiny", "LOG", ox + 144, oy + 431 + (k - 1) * 26, 1, 0) end
	for i = 0, 3 do
		SetCol((i == 1) and cream or dim)
		Rect(ox + 192, oy + 426 + i * 26, 6, 4 + (i % 2) * 5)
	end
	-- the ring
	RingStatic(ox + CX, oy + CY)
	-- below the ring: the two code labels, the state box, the code row and the status lines
	SetTextCol(COL.text)
	Label("AGPLapLbl", "LST CODE #1", ox + 214, oy + 522, 2, 0)
	Label("AGPLapLbl", "LST CODE #2", ox + 640, oy + 522, 2, 2)
	SetCol(teal)
	Box(ox + STBOX.x, oy + STBOX.y, STBOX.w, STBOX.h, 2)
	SetCol(dim)
	for i = 1, 39 do Rect(ox + STBOX.x + i * 11, oy + STBOX.y + 2, 1, (i % 5 == 0) and 5 or 3) end
	for i = 0, 2 do
		SetCol((i == 0) and cream or dim)
		Rect(ox + 655, oy + 546 + i * 24, 6, 6)
	end
	Label("AGPLapLbl", "AUTH CODE", ox + 18, oy + 616, 2, 0)
	SetTextCol(teal)
	Label("AGPLapCode", "1,0,1,8,3,5,2,3,6,5,2 - 4,3,5,4,3,9,3", ox + 18, oy + 632, 3, 0)
	SetCol(dim)
	Rect(ox + 16, oy + 652, 440, 1)
	for i = 0, 40 do Rect(ox + 16 + i * 11, oy + 649, 1, 3) end
	SetTextCol(COL.text)
	Label("AGPLapLbl", "USER: SGC", ox + 474, oy + 615, 2, 0)
	Label("AGPLapLbl", "STATUS: ACTIVE", ox + 474, oy + 629, 2, 0)
	Label("AGPLapLbl", "SYS: NOMINAL", ox + 474, oy + 643, 2, 0)
	SetCol(dim)
	Rect(ox + 852, oy + 614, 6, 10); Rect(ox + 852, oy + 630, 6, 4)
	SetCol(cream)
	Rect(ox + 852, oy + 640, 6, 6)
end

--################# The render target

local RT = { ok = false, failed = false, step = 0, nextRows = 0, nextAll = 0, sw = 0, sh = 0, seen = 0 }

local function BakeAll()
	render.Clear(0, 0, 0, 255, true, true)
	Page(0, 0, RT.step)
	for kind = 1, 2 do   -- the ring's middle with the iris and with the wormhole, cut out square
		local x, y = 2 + (kind - 1) * (CUT * 2 + 4), H + 4
		render.SetScissorRect(x, y, x + CUT * 2, y + CUT * 2, true)
		RingStatic(x + CUT, y + CUT)
		RingFill(x + CUT, y + CUT, kind)
		render.SetScissorRect(0, 0, 0, 0, false)
	end
end

local function BakeRows()
	DataRows(0, 0, RT.step)
end

local function Bake(what)
	if (not RT.tex) then
		RT.tex = GetRenderTargetEx("agp_laptop_screen", RTS, RTS, RT_SIZE_LITERAL, MATERIAL_RT_DEPTH_NONE, bit.bor(4, 8), 0, IMAGE_FORMAT_RGBA8888)
		RT.mat = CreateMaterial("agp_laptop_screen_mat", "UnlitGeneric", { ["$basetexture"] = RT.tex:GetName(), ["$vertexcolor"] = 1, ["$nolod"] = 1 })
	end
	render.PushRenderTarget(RT.tex)
	cam.Start2D()
	local ok, err = pcall(what)
	render.SetScissorRect(0, 0, 0, 0, false)
	cam.End2D()
	render.PopRenderTarget()
	if (not ok) then error(err, 0) end
end

-- called before the screen is drawn (outside cam.Start3D2D): keeps the render target filled
function S.Prepare()
	if (RT.failed) then return end
	local now = RealTime()
	RT.seen = now
	local all = not RT.ok or now >= RT.nextAll or RT.sw ~= ScrW() or RT.sh ~= ScrH()   -- (a changed display mode empties render targets)
	if (not all and now < RT.nextRows) then return end
	RT.step = RT.step + 1
	RT.nextRows = now + 1.2
	local ok, err = pcall(Bake, all and BakeAll or BakeRows)
	if (not ok) then
		RT.failed, RT.ok = true, false
		ErrorNoHalt("[AGP] laptop screen: no render target, drawing it directly (" .. tostring(err) .. ")\n")
		return
	end
	if (all) then RT.ok, RT.nextAll, RT.sw, RT.sh = true, now + 20, ScrW(), ScrH() end
end

--################# The lines from the boxes to the chevrons

local function BoxTop(n, k) return floor(BOX.top + (k - 1) * BOX.span / n) end
local function BoxHeight(n) return floor(BOX.span / n) - 9 end

-- the corners of the line from box k (of n) to chevron c
local function RoutePoints(n, k, c)
	local a = TURN[c]
	local px, py = RingPoint(CX, CY, a, CH.top + 4, 0)
	px, py = floor(px + 0.5), floor(py + 0.5)
	local y = BoxTop(n, k) + floor(BoxHeight(n) / 2)
	local p
	if (a > 0 and a <= 200) then   -- right and lower chevrons: from the box's left side
		-- (the three on the right go up to their boxes: each line stays outside the one above it, so they never cross)
		local xl = (c <= 3) and 675 + 5 * min(k, 3) or 690 - 3 * (k - 1)
		local bx, by = px, py
		if (c == 9) then bx, by = px + 12, py + 12 end   -- (the lower left one: below the ring, then up to it)
		local dy = by - y
		local dd = max(0, min(xl - bx - 6, abs(dy), xl - 654))   -- (the slanted part stays beside the ring)
		local sy = (dy < 0) and -1 or 1
		p = { BOX.x, y, xl, y, xl, y + sy * (abs(dy) - dd), xl - dd, by, bx, by }
		if (c == 9) then p[#p + 1] = px; p[#p + 1] = py end
	else                            -- left and top chevrons: from its right side, up and over the ring
		local xr, yt, m = 826 + (k - 1) * 5, 60 - (k - 1) * 3, 6
		p = { BOX.x + BOX.w, y, xr, y, xr, yt + m, xr - m, yt }
		if (c == 7) then
			p[#p + 1] = px + m; p[#p + 1] = yt; p[#p + 1] = px; p[#p + 1] = yt + m; p[#p + 1] = px; p[#p + 1] = py
		else
			local xd = (c == 6 and 262) or (c == 5 and 184) or 176
			local d = (c == 4) and 8 or (px - xd)
			p[#p + 1] = xd + m; p[#p + 1] = yt; p[#p + 1] = xd; p[#p + 1] = yt + m
			p[#p + 1] = xd; p[#p + 1] = py - d; p[#p + 1] = xd + d; p[#p + 1] = py
			p[#p + 1] = px; p[#p + 1] = py
		end
	end
	return p
end

-- the same as rectangles (x, y, w, h in a row) and polygons for the slanted parts
local routes = {}
local function Route(n, k, c, w)
	local key = ((n * 10 + k) * 10 + c) * 10 + w
	local r = routes[key]
	if (r) then return r end
	r = { rects = {}, polys = {}, nr = 0 }
	local p = RoutePoints(n, k, c)
	local q, h = r.rects, w / 2
	for i = 1, #p - 3, 2 do
		local x1, y1, x2, y2 = p[i], p[i + 1], p[i + 2], p[i + 3]
		if (x1 == x2 and y1 ~= y2) then
			q[#q + 1] = floor(x1 - h + 0.5); q[#q + 1] = min(y1, y2); q[#q + 1] = w; q[#q + 1] = abs(y2 - y1)
		elseif (y1 == y2 and x1 ~= x2) then
			q[#q + 1] = min(x1, x2); q[#q + 1] = floor(y1 - h + 0.5); q[#q + 1] = abs(x2 - x1); q[#q + 1] = w
		elseif (x1 ~= x2) then
			local dx, dy = x2 - x1, y2 - y1
			local l = math.sqrt(dx * dx + dy * dy)
			local ex, ey = dx / l * h * 0.6, dy / l * h * 0.6   -- a little longer, so the corners close
			r.polys[#r.polys + 1] = LineQuad(x1 - ex, y1 - ey, x2 + ex, y2 + ey, w)
		end
	end
	r.nr = #q
	routes[key] = r
	return r
end

local function DrawRoute(r)
	local q = r.rects
	for i = 1, r.nr, 4 do Rect(q[i], q[i + 1], q[i + 2], q[i + 3]) end
	local p = r.polys
	for i = 1, #p do Poly(p[i]) end
end

--################# What the server tells

local used = {}

--[[ "AGPDial" = boxes (7-9), flags (1 iris closed, 2 wormhole open), the symbol being dialled or ".", the chevron that
	only lights while a symbol is encoded or 0, the chevrons in the order they locked, ":", their symbols ("." unknown) ]]
local function ParseDial(st, raw, gate, now)
	local old, same = st.cnt, (gate == st.gate and st.raw ~= nil)
	st.raw, st.gate = raw, gate
	local n, flags, dsym, pend, cnt = 7, 0, ".", 0, 0
	if (#raw >= 5) then
		n = math.Clamp(raw:byte(1) - 48, 7, 9)
		flags = raw:byte(2) - 48
		dsym = raw:sub(3, 3)
		pend = raw:byte(4) - 48
		local i = 5
		while (true) do
			local b = raw:byte(i)
			if (not b or b == 58) then break end
			if (cnt < 9) then cnt = cnt + 1; st.ord[cnt] = math.Clamp(b - 48, 1, 9) end
			i = i + 1
		end
		for k = 1, cnt do
			local ch = raw:sub(i + k, i + k)
			st.sym[k] = (ch ~= "") and ch or "."
		end
	end
	if (cnt > n) then n = cnt end
	st.n, st.cnt, st.dsym = n, cnt, dsym
	st.pend = (pend >= 1 and pend <= 9) and pend or 0
	st.iris, st.open = (flags % 2 == 1), (flags >= 2)
	if (same and cnt == old + 1) then st.lockT[cnt] = now end   -- a symbol just locked: it flies to its box
	-- which chevron each box is joined to: the locked ones, then the usual order for the rest
	for i = 1, 9 do used[i] = false end
	for k = 1, cnt do st.map[k] = st.ord[k]; used[st.ord[k]] = true end
	local d, j = USUAL[n], 1
	for k = cnt + 1, n do
		while (d[j] and used[d[j]]) do j = j + 1 end
		st.map[k] = d[j] or 0
		j = j + 1
	end
end

-- texts and the symbol font: looked up once a second, not per frame
local function Slow(st, gate, state, now)
	st.nextSlow, st.state = now + 1, state
	local key = STATE[state] or STATE[0]
	local text = (SGLanguage and SGLanguage.GetMessage) and SGLanguage.GetMessage(key) or key
	if (text ~= st.stRaw) then
		st.stRaw = text
		if (not text:find("[\128-\255]")) then text = text:upper() end
		st.stText, st.stFont = text, #STFONT
		for i = 1, #STFONT do
			SetFont(STFONT[i])
			local w = TextSize(text)
			st.stW = w
			if (w <= STBOX.w - 28) then st.stFont = i; break end
		end
	end
	local name, kind = "", "sg1"
	if (gate) then
		if (gate.GetGateName) then
			name = gate:GetGateName() or ""
			if (name == "" and gate.GetGateAddress) then name = gate:GetGateAddress() or "" end
		end
		if (gate.IsUniverseGate) then kind = "universe"
		elseif (gate:GetClass() == "stargate_atlantis") then kind = "atlantis"
		elseif (gate:GetNWInt("Point_of_Origin", 0) == 1) then kind = "concept" end
	end
	st.glyphs = Glyphs(kind)
	if (name ~= st.nameRaw) then
		st.nameRaw = name
		if (not name:find("[\128-\255]")) then   -- (only cut names of plain letters: a cut inside a letter of more bytes would break it)
			name = name:upper()
			SetFont("AGPLapName")
			while (#name > 1 and TextSize(name) > 132) do name = name:sub(1, #name - 1) end
		end
		st.name = name
	end
end

local function NewState()
	return { ord = {}, sym = {}, map = {}, lockT = {}, n = 7, cnt = 0, dsym = ".", pend = 0, iris = false, open = false,
		ringA = 0, lastT = 0, nextSlow = 0, state = -1, stText = "", stFont = 1, stW = 0, name = "", glyphs = Glyphs("sg1") }
end

--################# One frame

local DIGIT = { "1", "2", "3", "4", "5", "6", "7", "8", "9" }
local digitW
local DrawRot = surface.DrawTexturedRectRotated

function S.Draw(ent)
	local gate, state = ent:GetNWEntity("AGPGate"), ent:GetNWInt("AGPGateState", 0)
	if (state < 0 or state > 4) then state = 0 end
	if (state == 0 or not IsValid(gate)) then gate = nil end   -- (a far gate may be unknown here: the server's values still show)
	local st = ent.AGPScr
	if (not st) then st = NewState(); ent.AGPScr = st end
	local now = CurTime()
	local raw = (state > 0) and ent:GetNWString("AGPDial", "") or ""
	if (raw ~= st.raw or gate ~= st.gate) then ParseDial(st, raw, gate, now) end
	if (state ~= st.state or now >= st.nextSlow or now < st.nextSlow - 2) then Slow(st, gate, state, now) end
	local n, cnt = st.n, st.cnt
	local teal, dim, cream, red = COL.teal, COL.dim, COL.cream, COL.red
	local fill = (state > 0 and st.iris) and 1 or ((state >= 3 and st.open) and 2 or 0)

	-- the page, and the ring's middle when the iris is closed or the wormhole is open
	if (RT.ok and not RT.failed) then
		surface.SetMaterial(RT.mat)
		if (state == 0) then SetCol(120, 120, 120, 255) else SetCol(255, 255, 255, 255) end
		surface.DrawTexturedRectUV(0, 0, W, H, 0, 0, W / RTS, H / RTS)
		if (fill > 0) then
			local u, v = (2 + (fill - 1) * (CUT * 2 + 4)) / RTS, (H + 4) / RTS
			if (fill == 2) then local b = 225 + 30 * sin(now * 2.2); SetCol(b, b, b, 255) end
			surface.DrawTexturedRectUV(CX - CUT, CY - CUT, CUT * 2, CUT * 2, u, v, u + CUT * 2 / RTS, v + CUT * 2 / RTS)
		end
	else
		SetCol(0, 0, 0, 255); Rect(0, 0, W, H)
		Page(0, 0, 0)
		if (fill > 0) then RingFill(CX, CY, fill) end
	end

	-- the ring's symbol cells: they turn with the gate's ring, or by themselves on gates whose ring stands still
	if (state == 2 or state == 4) then
		local ra = gate and gate.GetRingAng and gate:GetRingAng()
		if (ra) then st.ringA = ra
		elseif (st.dsym ~= ".") then st.ringA = (st.ringA + min(now - st.lastT, 0.2) * 45) % 360 end
	end
	st.lastT = now
	draw.NoTexture()
	if (state == 0) then SetCol(COL.creamdim) else SetCol(cream) end
	local a0, rm, tl = st.ringA, (RB1 + RB2) / 2, RB1 - RB2
	for i = 0, TICKS - 1 do
		local a = a0 + i * (360 / TICKS)
		local r = rad(a)
		DrawRot(CX + sin(r) * rm, CY - cos(r) * rm, 2, tl, TICK_SIGN * a)
	end

	-- the lines: first the ones still waiting, then the locked ones over them
	local hb = BoxHeight(n)
	if (state > 0) then
		SetCol(dim)
		for k = cnt + 1, n do
			local c = st.map[k]
			if (c and c > 0) then DrawRoute(Route(n, k, c, 2)) end
		end
		SetCol(red)
		for k = 1, cnt do DrawRoute(Route(n, k, st.map[k], 3)) end
		-- the chevrons: locked red; the one that only lights while a symbol is encoded shows its lamp
		for k = 1, cnt do
			local p = CHEV[st.map[k]]
			SetCol(red)
			Poly(p[1])
			SetCol(255, 150, 110, 255)
			Poly(p[2])
		end
		if (st.pend > 0) then SetCol(cream); Poly(CHEV[st.pend][2]) end
	end

	-- the boxes with their numbers and symbols
	if (not digitW) then
		digitW = {}
		SetFont("AGPLapNum")
		for i = 1, 9 do digitW[i] = TextSize(DIGIT[i]) end
	end
	local g = st.glyphs
	local fly = 0   -- the box whose symbol is still on its way
	if (cnt > 0 and st.lockT[cnt] and now - st.lockT[cnt] < 0.3 and now >= st.lockT[cnt] and st.sym[cnt] ~= ".") then fly = cnt end
	for k = 1, n do
		local y = BoxTop(n, k)
		if (k <= cnt) then
			local known = (st.sym[k] ~= "." and state ~= 4)
			if (known) then
				local t = st.lockT[k] and (now - st.lockT[k]) or 9
				if (t >= 0.3 and t < 0.7) then SetCol(228 - 360 * (t - 0.3), 62 - 110 * (t - 0.3), 42 - 75 * (t - 0.3), 255) else SetCol(COL.reddark) end
				Rect(BOX.x, y, BOX.w, hb)
				SetCol(red)
				surface.DrawOutlinedRect(BOX.x, y, BOX.w, hb, 2)
				if (k ~= fly) then
					SetTextCol(cream)
					Glyph(g[n], GSIZE[n], st.sym[k], BOX.x + BOX.w / 2, y + hb / 2)
				end
			else
				SetCol(red)
				Rect(BOX.x, y, BOX.w, hb)
			end
		else
			SetCol((state == 0) and dim or teal)
			surface.DrawOutlinedRect(BOX.x, y, BOX.w, hb, 2)
		end
		SetFont("AGPLapNum")
		SetTextCol((state == 0) and COL.creamdim or cream)
		SetTextPos(BOX.x - 8 - digitW[k], y - 2)
		DrawText(DIGIT[k])
	end

	-- the log rows: red while a symbol is waiting, green when it locked
	if (state >= 2) then
		for k = 1, min(n, 7) do
			local y = 432 + (k - 1) * 26
			if (k <= cnt) then SetCol(COL.green); Rect(74, y, 38, 8) else SetCol(red); Rect(28, y, 38, 8) end
		end
		if (now % 0.8 < 0.4) then SetCol(cream); Rect(655, 570, 6, 6); Rect(192, 478, 6, 4) end
	end

	-- the gate's name and the state
	if (st.name ~= "") then
		SetFont("AGPLapName")
		SetTextCol(cream)
		SetTextPos(22, 109)
		DrawText(st.name)
	end
	local size = STSIZE[st.stFont]
	SetFont(STFONT[st.stFont])
	if (state == 4) then
		if (now % 1 < 0.6) then SetTextCol(255, 84, 60, 255) else SetTextCol(120, 34, 24, 255) end
	elseif (state == 3) then SetTextCol(COL.green)
	elseif (state == 2) then SetTextCol(cream)
	elseif (state == 1) then SetTextCol(COL.text)
	else SetTextCol(teal) end
	SetTextPos(floor(STBOX.x + (STBOX.w - st.stW) / 2), floor(STBOX.y + (STBOX.h + 4 - size) / 2))
	DrawText(st.stText)

	-- the symbol being dialled, big in the ring; once locked it flies to its box
	if (fly > 0) then
		local t = (now - st.lockT[fly]) / 0.3
		SetTextCol(COL.white)
		Glyph(g.fly, GSIZE.fly, st.sym[fly], CX + (BOX.x + BOX.w / 2 - CX) * t, CY + (BoxTop(n, fly) + hb / 2 - CY) * t)
	elseif (state == 2 and fill ~= 1 and st.dsym ~= "." and st.dsym ~= st.sym[cnt]) then
		SetTextCol(COL.white)
		Glyph(g.big, GSIZE.big, st.dsym, CX, CY)
	end
end

-- for checks: the lines' corners and the page drawn directly
S.RoutePoints, S.Page, S.RingFill, S.RT = RoutePoints, Page, RingFill, RT
