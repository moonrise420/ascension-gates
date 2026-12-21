--[[
	Destiny interior (Ascension Gates) The walkable
	inside of the walk-in Destiny (sg_vehicle_destiny made walk-in by agp_destiny_walkin.lua), TARDIS style like the
	Ha'tak's: a still-standing copy parked in free space of the map. It never moves, so the crew is never shaken and its
	collision cannot crash the physics engine; the flying hull keeps its simple collision. Its
	rooms come from AGP.DestinyLayout (data): rooms without a model yet are built here from placeholder boxes -
	collision on both sides (the client needs it for walking), the look as a mesh on the client. Rooms with a model are
	separate static pieces placed by the ship. Not in the spawn menu; the ship creates and removes it. Only players near
	it or near the ship receive it, and it is only drawn through a window or for someone inside (agp_portal).
]]
ENT.Type = "anim"
ENT.Base = "base_anim"
ENT.PrintName = "Destiny Interior"
ENT.Author = "Ascension Gates"
ENT.Spawnable = false
ENT.DoNotDuplicate = true   -- the ship builds it again (dupes, saves)

local BASE_MODEL = "models/hunter/blocks/cube025x025x025.mdl"   -- never seen (no-draw material); the rooms are the mesh

-- placeholder collision, the same on the server and the client
function ENT:AGPBuildPhysics()
	local I, L = AGP and AGP.Interior, AGP and AGP.DestinyLayout
	if (not (I and L)) then return end
	local solid = I.LayoutBoxes(L)
	local convexes = {}
	for _, b in ipairs(solid) do convexes[#convexes + 1] = I.Corners(b) end
	local mn, mx = I.LayoutBounds(L)
	if (#convexes > 0) then
		self:PhysicsInitMultiConvex(convexes)
		self:SetSolid(SOLID_VPHYSICS)
	else
		self:SetSolid(SOLID_NONE)   -- every room has its model: this is only the box of the hidden volume
	end
	self:EnableCustomCollisions(true)
	self:SetMoveType(MOVETYPE_NONE)
	self:SetCollisionBounds(mn, mx)
	local ph = self:GetPhysicsObject()
	if (IsValid(ph)) then ph:EnableMotion(false); ph:Sleep() end
	self.AGPBoxCount = #convexes
	return mn, mx
end

if SERVER then
	AddCSLuaFile()

	function ENT:Initialize()
		self:SetModel(BASE_MODEL)
		self:SetMaterial("tools/toolsnodraw")
		self:DrawShadow(false)
		self:AGPBuildPhysics()
		self.Hidden = {}   -- parts placed in here (hidden together with the interior)
		-- life support: inside it is the air of the real ship's place (Destiny's life support runs)
		if (AGP and AGP.LS and AGP.LS.Interiors) then
			local me = self
			table.insert(AGP.LS.Interiors, { ent = self,
				contains = function(pos) local a, b = me:WorldSpaceAABB() return pos:WithinAABox(a, b) end,
				outside = function(pos) local ship = me.AGPShip; if (IsValid(ship) and AGP.DestinyWalkIn) then return AGP.DestinyWalkIn.ToHull(ship, pos) end end,
				inside = function(pos)
					if (IsValid(me.AGPShip)) then return { name = "Destiny", breathable = true, gravity = 1, temp = 293, space = false, interior = me } end
				end })
		end
		self:NextThink(CurTime() + 0.2)
	end

	function ENT:PhysgunPickup() return false end
	function ENT:CanTool(_, _, mode, tool) return AGP.ShipToolAllowed ~= nil and AGP.ShipToolAllowed(self, mode, tool) end
	function ENT:CanProperty() return false end

	function ENT:Think()
		local ship = self.AGPShip
		if ((self.NextTransmit or 0) < CurTime()) then
			self.NextTransmit = CurTime() + 0.5
			if (AGP and AGP.Interior) then AGP.Interior.TransmitThink(self, ship) end
			if (AGP and AGP.LS and AGP.LS.SBInterior) then AGP.LS.SBInterior(self, ship) end   -- Spacebuild players: same air rule
		end
		if (AGP and AGP.DestinyWalkIn and IsValid(ship)) then AGP.DestinyWalkIn.InteriorThink(self, ship) end
		self:NextThink(CurTime() + 0.2)
		return true
	end
end

if CLIENT then
	ENT.AGPHiddenVolume = true   -- agp_portal: only drawn through a window or for someone standing inside
	ENT.RenderGroup = RENDERGROUP_OPAQUE

	-- placeholder looks: Destiny's dark ribbed metal, a darker floor, pale blue light strips
	local matWall = CreateMaterial("AGPDstRoomWall", "VertexLitGeneric", { ["$basetexture"] = "Boba_Fett/textures/destiny", ["$halflambert"] = "1", ["$model"] = "1", ["$nocull"] = "1" })
	local matFloor = CreateMaterial("AGPDstRoomFloor", "VertexLitGeneric", { ["$basetexture"] = "Boba_Fett/textures/destiny", ["$halflambert"] = "1", ["$model"] = "1", ["$nocull"] = "1", ["$color2"] = "[0.45 0.45 0.5]" })
	local matStrip = CreateMaterial("AGPDstRoomStrip", "UnlitGeneric", { ["$basetexture"] = "color/white", ["$nocull"] = "1", ["$color"] = "[0.55 0.75 1]" })

	-- the faces of boxes as triangles (normal out, texture by world size)
	local FACES = {
		{ Vector(1, 0, 0), { 2, 4, 8, 6 } }, { Vector(-1, 0, 0), { 1, 5, 7, 3 } },
		{ Vector(0, 1, 0), { 3, 7, 8, 4 } }, { Vector(0, -1, 0), { 1, 2, 6, 5 } },
		{ Vector(0, 0, 1), { 5, 6, 8, 7 } }, { Vector(0, 0, -1), { 1, 3, 4, 2 } },
	}
	local function uv(p, n)
		if (math.abs(n.x) > 0.5) then return p.y / 128, -p.z / 128 end
		if (math.abs(n.y) > 0.5) then return p.x / 128, -p.z / 128 end
		return p.x / 128, p.y / 128
	end
	local function buildMesh(boxes, mat)
		if (#boxes == 0) then return end
		local verts = {}
		for _, b in ipairs(boxes) do
			local c = AGP.Interior.Corners(b)
			for _, f in ipairs(FACES) do
				local n, q = f[1], f[2]
				for _, k in ipairs({ q[1], q[2], q[3], q[1], q[3], q[4] }) do
					local p = c[k]
					local u, v = uv(p, n)
					verts[#verts + 1] = { pos = p, normal = n, u = u, v = v }
				end
			end
		end
		local m = Mesh(mat)
		m:BuildFromTriangles(verts)
		return m
	end

	function ENT:Initialize()
		local mn, mx = self:AGPBuildPhysics()
		if (mn) then self:SetRenderBounds(mn, mx) end
		local I, L = AGP and AGP.Interior, AGP and AGP.DestinyLayout
		if (not (I and L)) then return end
		local _, look, strips = I.LayoutBoxes(L)
		local walls, floors = {}, {}
		for _, b in ipairs(look) do if (b.kind == "floor") then floors[#floors + 1] = b else walls[#walls + 1] = b end end
		self.Meshes = { { buildMesh(walls, matWall), matWall }, { buildMesh(floors, matFloor), matFloor }, { buildMesh(strips, matStrip), matStrip, true } }
	end

	function ENT:OnRemove()
		for _, m in ipairs(self.Meshes or {}) do if (m[1]) then m[1]:Destroy() end end
		self.Meshes = nil
	end

	function ENT:Draw() end   -- drawn by the hook below, in every view it shows in

	function ENT:AGPDrawRooms()
		if (not self.Meshes) then return end
		local mtx = Matrix()
		mtx:SetTranslation(self:GetPos())
		mtx:SetAngles(self:GetAngles())
		cam.PushModelMatrix(mtx)
		render.SuppressEngineLighting(true)
		-- light from above, a little less from the sides and below (about as bright as the room models)
		render.ResetModelLighting(0.42, 0.44, 0.50)
		render.SetModelLighting(BOX_TOP, 0.95, 0.98, 1.05)
		render.SetModelLighting(BOX_FRONT, 0.62, 0.64, 0.70)
		render.SetModelLighting(BOX_BACK, 0.58, 0.60, 0.66)
		render.SetModelLighting(BOX_LEFT, 0.66, 0.68, 0.74)
		render.SetModelLighting(BOX_RIGHT, 0.60, 0.62, 0.68)
		for _, m in ipairs(self.Meshes) do
			if (m[1]) then render.SetMaterial(m[2]); m[1]:Draw() end
		end
		render.SuppressEngineLighting(false)
		cam.PopModelMatrix()
	end

	-- the rooms in every view where the interior shows (agp_portal sets NoDraw per view: shown through a window or from
	-- inside). Drawn by hand, not by the engine: after arriving from far away (a gate trip) the engine left the Ha'tak's
	-- walls out of what it draws
	hook.Add("PreDrawOpaqueRenderables", "AGP.DestinyInteriorRooms", function(depth, sky)
		if (sky) then return end
		for _, it in ipairs(ents.FindByClass("agp_destiny_interior")) do
			if (IsValid(it) and not it:IsDormant() and not it:GetNoDraw()) then it:AGPDrawRooms() end
		end
	end)
end
