-- A second view of the world (kino picture, monitor picture, doorway): drawn without the game's outlines.
-- The outlines of the context menu and of other addons are made once more in every view, always over the whole screen:
-- inside a small picture they turned the whole screen white.
AGP = AGP or {}

local function nothing() end

function AGP.RenderView(view)
	local add = halo.Add
	halo.Add = nothing
	AGP.KinoEye = view.kino
	local ok, err = pcall(render.RenderView, view)
	AGP.KinoEye = nil
	halo.Add = add
	if (not ok) then ErrorNoHalt(err .. "\n") end
end

-- A map's 3D sky is a small model of the far land, drawn 16 times larger. Effects as big as a ship reach into it with their
-- bounds (on gm_flatgrass it lies right under the ground), and the engine drew them there once more: a second, giant
-- explosion in the sky. AGP.SkyView tells an effect's Render that the sky is being drawn. Smoke and fire of the emitters
-- given here are drawn by the hook below, only in the real view: the engine makes the list of what it draws in the sky
-- before any hook runs, so hiding them for that time came too late.
-- Such an emitter is ended with AGP.FinishEmitter (its own Finish at once would take the living smoke off the screen).
AGP.SkyView = false
local emitters = {}   -- emitter -> false: in use, true: ends when its last particle is gone
local drawn = {}      -- emitters an effect has already drawn in this view
local behind = setmetatable({}, { __mode = "k" })   -- emitters drawn before the others: dark smoke behind its fire

function AGP.KeepOutOfSky(em, first)
	if (not em) then return end
	em:SetNoDraw(true)
	emitters[em] = false
	behind[em] = first or nil
end

function AGP.FinishEmitter(em)
	if (emitters[em] == nil) then em:Finish() else emitters[em] = true end
end

-- for an effect with a shock wave: bent light hides what is drawn behind it later on, so the effect draws its fire first
function AGP.DrawBigSmoke(em)
	if (not em or drawn[em] or not em:IsValid() or em:GetNumActiveParticles() == 0) then return end
	drawn[em] = true
	em:Draw()
end

hook.Add("PostDrawTranslucentRenderables", "AGP.BigSmoke", function(depth, sky2d, sky3d)
	if (depth or sky3d or AGP.SkyView) then return end
	for em in pairs(behind) do
		if (emitters[em] ~= nil) then AGP.DrawBigSmoke(em) end
	end
	for em, ends in pairs(emitters) do
		if (not em:IsValid()) then emitters[em] = nil
		elseif (em:GetNumActiveParticles() > 0) then AGP.DrawBigSmoke(em)
		elseif (ends) then em:Finish(); emitters[em] = nil end
	end
	drawn = {}
end)

hook.Add("PreDrawSkyBox", "AGP.SkyView", function() AGP.SkyView = true end)
hook.Add("PostDrawSkyBox", "AGP.SkyView", function() AGP.SkyView = false end)
-- (also here: another addon can stop the sky after the first hook ran, then the second one never comes)
hook.Add("PreDrawOpaqueRenderables", "AGP.SkyView", function(depth, sky2d, sky3d)
	if (not sky2d and not sky3d) then AGP.SkyView = false end
	if (next(drawn)) then drawn = {} end
end)

-- Ships and other things as big as a house reach into the 3D sky with their bounds too (low over the ground, or landing): a giant,
-- see-through copy stood in the sky. They are not drawn there.
local BIG = { "agp_hatak", "agp_hatak_prop", "agp_ra_pyramid", "agp_ra_secret_part", "stargate_supergate", "ship_hangar", "ship_hangar_door", "dakara_building",
	"ori_satellite", "agp_lit_ramp", "agp_thors_hammer_arch" }
hook.Add("Initialize", "AGP.SkyView", function()
	local list = {}
	for _, c in ipairs(BIG) do list[c] = true end
	for c in pairs(scripted_ents.GetList()) do if (c:sub(1, 11) == "sg_vehicle_") then list[c] = true end end
	for c in pairs(list) do
		local t = scripted_ents.GetStored(c)
		t = t and t.t
		if (t) then
			for _, f in ipairs({ "Draw", "DrawTranslucent" }) do
				-- its own drawing or the one it has from its base (a base of this list looks after itself)
				local from, own, base = t, rawget(t, f), t.Base
				while (not own and from and base and not list[base]) do
					from = scripted_ents.GetStored(base)
					from = from and from.t
					own, base = from and rawget(from, f), from and from.Base ~= base and from.Base or nil
				end
				if (own) then
					t[f] = function(self, flags)
						if (AGP.SkyView) then return end
						return own(self, flags)
					end
				end
			end
		end
	end
end)

-- A cloud that reaches into the ground is cut off there in a straight line. GroundUnder: how high the ground is (nil = none
-- near); StaysAbove: keeps a particle over it while it grows from size s0 to s1 in life seconds.
function AGP.GroundUnder(pos, reach)
	local tr = util.TraceLine({ start = pos, endpos = pos - Vector(0, 0, reach), mask = MASK_SOLID_BRUSHONLY })
	return tr.Hit and not tr.StartSolid and not tr.HitSky and tr.HitPos.z or nil
end

function AGP.StaysAbove(p, gz, s0, s1, life)
	if (not gz) then return end
	local born = CurTime()
	local function lift(q)
		local f = math.Clamp((CurTime() - born) / life, 0, 1)
		local low = gz + (s0 + (s1 - s0) * f) * 1.1
		local at = q:GetPos()
		if (at.z < low) then q:SetPos(Vector(at.x, at.y, low)) end
		q:SetNextThink(CurTime())
	end
	lift(p)
	p:SetThinkFunction(lift)
end

-- light bent by a ring or a wave: the fog of the map made a solid grey disc of it far away
function AGP.NoFog(draw)
	local mode = render.GetFogMode()
	render.FogMode(MATERIAL_FOG_NONE)
	draw()
	render.FogMode(mode)
end

-- The kino's eye: 12 units in front of the ball, but never inside a wall or door it touches; things are drawn from 1 unit on
-- (normally from 7 on: a door the kino touched was cut open and showed its inside).
function AGP.KinoView(k, view)
	local from, fwd = k:GetPos(), k:GetForward()
	local tr = util.TraceLine({ start = from, endpos = from + fwd * 14, filter = k, mask = MASK_SOLID })
	view.origin = from + fwd * math.max(14 * tr.Fraction - 2, 0)
	view.angles = k:GetAngles()
	view.znear = 1
	view.kino = k   -- (kino_ball.lua: the ball is not drawn in its own picture)
	return view
end

hook.Add("CalcView", "AGP.KinoEye", function(ply, origin, angles, fov)
	local k = ply:GetViewEntity()
	if (IsValid(k) and k:GetClass() == "kino_ball") then return { origin = origin, angles = angles, fov = fov, znear = 1 } end
end)
