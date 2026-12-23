-- Ascension Gates: the vortex of a gate connected to a black hole is seen only inside the ring, as a tunnel going away
-- from the viewer (from the front and from behind), on a dark background. Nothing of it shows beside or behind the gate.
-- The server spawns the vortex prop (stargate_base/init.lua); this file only draws it.

local MODEL = "models/agp/agp_whirlpool.mdl"
local RADIUS = 118 -- the ring's opening; the ring itself covers the edge
local SEGMENTS = 48

local circle, circleBack = {}, {}
for i = 0, SEGMENTS - 1 do
    local a = math.rad(i / SEGMENTS * 360)
    circle[#circle + 1] = { x = math.cos(a) * RADIUS, y = math.sin(a) * RADIUS }
end
for i = #circle, 1, -1 do circleBack[#circleBack + 1] = circle[i] end

-- HD textures (2048) with the HD horizons setting (event_horizon/cl_init.lua), the normal ones (1024) without it;
-- swapped while drawing (render.MaterialOverrideByIndex), so nothing is left on the entity
local hdMats = {}
local function hdList(self)
    local cv = GetConVar("cl_stargate_eh_hd")
    self.AGPVortexHD = cv ~= nil and cv:GetBool()
    if (not self.AGPVortexHD) then return nil end
    local list = {}
    for i, m in ipairs(self:GetMaterials()) do
        local name = string.Replace(m, "\\", "/") .. "_hd"
        hdMats[name] = hdMats[name] or Material(name)
        list[i] = hdMats[name]
    end
    self.AGPVortexHDMat = list[1] and list[1]:GetName() or ""
    self.AGPVortexHDErr = list[1] == nil or list[1]:IsError()
    return list
end

local function drawVortex(self)
    local gate = self:GetParent()
    if (not IsValid(gate)) then self:DrawModel() return end
    local centre = self:GetPos()
    local fwd = gate:GetForward()
    local front = (EyePos() - centre):Dot(fwd) >= 0
    local toViewer = front and fwd or -fwd

    render.SetStencilWriteMask(0xFF)
    render.SetStencilTestMask(0xFF)
    render.SetStencilReferenceValue(0)
    render.SetStencilPassOperation(STENCIL_KEEP)
    render.SetStencilFailOperation(STENCIL_KEEP)
    render.SetStencilZFailOperation(STENCIL_KEEP)
    render.ClearStencil()
    render.SetStencilEnable(true)

    -- 1. mark the ring's opening (where nothing stands in front of it)
    render.SetStencilReferenceValue(1)
    render.SetStencilCompareFunction(STENCIL_ALWAYS)
    render.SetStencilPassOperation(STENCIL_REPLACE)
    render.OverrideColorWriteEnable(true, false)
    local ang = toViewer:Angle()
    ang:RotateAroundAxis(ang:Right(), -90)
    cam.Start3D2D(centre, ang, 1)
        draw.NoTexture()
        surface.SetDrawColor(255, 255, 255, 255)
        surface.DrawPoly(circle)
        surface.DrawPoly(circleBack)
    cam.End3D2D()
    render.OverrideColorWriteEnable(false, false)

    -- 2. inside it: a dark background, then the tunnel pointing away from the viewer
    render.SetStencilCompareFunction(STENCIL_EQUAL)
    render.SetStencilPassOperation(STENCIL_KEEP)
    render.ClearBuffersObeyStencil(2, 6, 18, 255, true)
    self:SetRenderOrigin(centre)
    self:SetRenderAngles((-toViewer):Angle())
    self:SetupBones()
    local hd = hdList(self)
    if (hd) then for i, m in ipairs(hd) do render.MaterialOverrideByIndex(i - 1, m) end end
    self:DrawModel()
    if (hd) then render.MaterialOverrideByIndex() end
    self:SetRenderOrigin(nil)
    self:SetRenderAngles(nil)

    render.SetStencilEnable(false)
end

local function claim(e)
    if (IsValid(e) and e:GetModel() == MODEL and e.RenderOverride ~= drawVortex) then
        e.RenderOverride = drawVortex
    end
end

hook.Add("OnEntityCreated", "AGP.Whirlpool", function(e)
    timer.Simple(0, function() claim(e) end)
    timer.Simple(0.5, function() claim(e) end)
end)
hook.Add("NetworkEntityCreated", "AGP.Whirlpool", function(e) claim(e) end)
