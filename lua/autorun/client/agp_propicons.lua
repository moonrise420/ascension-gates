--[[




]]
local function iconPath(m)
    local n = string.lower(m):gsub("\\", "/"):gsub("^models/", ""):gsub("%.mdl$", ""):gsub("/", "_")
    return "materials/agp/propicons/" .. n .. ".png"
end

-- our picture over one icon, if there is one for its model
local function cover(icon, model)
    if (not IsValid(icon) or not isstring(model) or icon.AGPPicture) then return false end
    if (icon.GetSkinID and (tonumber(icon:GetSkinID()) or 0) ~= 0) then return false end   -- (our pictures show the first skin)
    local p = iconPath(model)
    if (not file.Exists(p, "GAME")) then return false end
    local img = vgui.Create("DImage", icon)
    img:SetImage((p:gsub("^materials/", "")))
    img:Dock(FILL)
    img:DockMargin(3, 3, 3, 3)
    img:SetMouseInputEnabled(false)
    if (IsValid(icon.Icon)) then icon.Icon:SetVisible(false) end   -- GMod's own (cached) render
    icon.AGPPicture = img
    return true
end

-- the model pickers on our tool pages (the Kino remote was an empty square there, big ramps were cut off)
AGP = AGP or {}
function AGP.CoverIcons(panel)
    if (not IsValid(panel)) then return end
    for _, c in ipairs(panel:GetChildren()) do
        if (isstring(c.Model) and IsValid(c.Icon)) then cover(c, c.Model) else AGP.CoverIcons(c) end
    end
end

local wrapped
local function wrap()
    local orig = spawnmenu.GetContentType("model")
    if (not orig or orig == wrapped) then return end
    wrapped = function(container, obj)
        local icon = orig(container, obj)
        if (obj) then cover(icon, obj.model) end
        return icon
    end
    spawnmenu.AddContentType("model", wrapped)
end
hook.Add("InitPostEntity", "AGP_PropIcons", wrap)
hook.Add("PopulatePropMenu", "AGP_PropIcons", wrap)
