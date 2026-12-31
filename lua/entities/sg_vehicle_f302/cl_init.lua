include("shared.lua")

ENT.RenderGroup = RENDERGROUP_BOTH
ENT.ViewOverride = true
if (StarGate == nil or StarGate.KeyBoard == nil or StarGate.KeyBoard.New == nil) then return end
--########## Keybinder stuff
local KBD = StarGate.KeyBoard:New("F302")
--Navigation
KBD:SetDefaultKey("FWD", StarGate.KeyBoard.BINDS["+forward"] or "W") -- Forward
KBD:SetDefaultKey("SPD", StarGate.KeyBoard.BINDS["+speed"] or "SHIFT") --  Boost
KBD:SetDefaultKey("BACK", StarGate.KeyBoard.BINDS["+back"] or "S") -- AGP: slow down / stop
KBD:SetDefaultKey("UP", StarGate.KeyBoard.BINDS["+jump"] or "SPACE") -- AGP: up
KBD:SetDefaultKey("DOWN", StarGate.KeyBoard.BINDS["+duck"] or "CTRL") -- AGP: down
--Roll
KBD:SetDefaultKey("RL", "MWHEELDOWN") -- Roll left
KBD:SetDefaultKey("RR", "MWHEELUP") -- Roll right
KBD:SetDefaultKey("RROLL", "MOUSE3") -- Reset Roll
--Attack
KBD:SetDefaultKey("FIRE", StarGate.KeyBoard.BINDS["+attack"] or "MOUSE1") -- Fire missiles
KBD:SetDefaultKey("TRACK", StarGate.KeyBoard.BINDS["+attack2"] or "MOUSE2") -- Track missiles
--Special Actions
KBD:SetDefaultKey("CHGATK", "R") --  Toggle Bullets and Missiles
KBD:SetDefaultKey("WHEELS", "G") -- AGP: landing gear (Ctrl is down now)
KBD:SetDefaultKey("FLARES", "F") -- AGP: was ALT, ALT is free look now
KBD:SetDefaultKey("EJECT", "2")
KBD:SetDefaultKey("BRAKE", "Q") -- AGP: air-brake turn (180 degrees); Space is up now
KBD:SetDefaultKey("BOOST", "B")
KBD:SetDefaultKey("COCKPIT", "3")
--View
KBD:SetDefaultKey("Z+", "UPARROW")
KBD:SetDefaultKey("Z-", "DOWNARROW")
KBD:SetDefaultKey("A+", "LEFTARROW")
KBD:SetDefaultKey("A-", "RIGHTARROW")
KBD:SetDefaultKey("FPV", "1")
KBD:SetDefaultKey("HIDE", "H")
KBD:SetDefaultKey("BOOM", "BACKSPACE")
KBD:SetDefaultKey("EXIT", StarGate.KeyBoard.BINDS["+use"] or "E")

ENT.Sounds = {
    Engine = Sound("f302/f302_Engine.wav")
}

local w = ScrW() * 0.99

local font = {
    font = "Default",
    size = (w / 1024) * 60,
    weight = 400,
    antialias = true,
    additive = false
}

font.extended = true surface.CreateFont("F302Font", font)

local font = { extended = true,
    font = "Default",
    size = (w / 1024) * 50,
    weight = 150,
    antialias = true,
    additive = false
}

surface.CreateFont("MainF302Font", font)

function ENT:Initialize()
    self.BaseClass.Initialize(self)
    LocalPlayer().Missiles = 0
    self.Dist = -850
    self.UDist = 250
    self.NextPress = CurTime()
    self.KBD = self.KBD or KBD:CreateInstance(self)
    self.Vehicle = "F302"
    local mn, mx = self:GetRenderBounds()
    self:SetRenderBounds(mn - Vector(450, 0, 0), mx)   -- (the flame behind it still shows when the hull is out of the picture)
end

function SGF302CalcView(Player, Origin, Angles, FieldOfView)
    local view = {}
    local p = LocalPlayer()
    local self = p:GetNetworkedEntity("ScriptedVehicle", NULL)
    local pass302 = p:GetNetworkedEntity("302Seat", NULL)
    local Passenger = p:GetNetworkedBool("302Passenger", false)

    if (IsValid(self) and self:GetClass() == "sg_vehicle_f302") then
        if (not self.FPV) then
            local pos = self:GetPos() + self:GetUp() * self.UDist + LocalPlayer():GetAimVector():GetNormal() * self.Dist
            local face = ((self:GetPos() + Vector(0, 0, 100)) - pos):Angle()
            view.origin = pos
            view.angles = face
        else
            local pos = self.Entity:GetPos() + self.Entity:GetForward() * 130 + self.Entity:GetUp() * 40
            local angle = self.Entity:GetAngles()
            view.origin = pos
            view.angles = angle
        end

        return view
    elseif (Passenger) then
        if (IsValid(pass302)) then
            if (pass302:GetThirdPersonMode()) then
                local pos = pass302:GetPos() + pass302:GetUp() * 250 + LocalPlayer():GetAimVector():GetNormal() * -850
                local face = ((pass302:GetPos() + Vector(0, 0, 100)) - pos):Angle()
                view.origin = pos
                view.angles = face
                view.fov = nil

                return view
            end
        end
    end
end

hook.Add("CalcView", "SGF302CalcView", SGF302CalcView)

-- AGP: the engines' exhaust. It was round puffs standing in the nozzles, bigger than the nozzles: the whole engine seemed to
-- burn. Now it leaves the nozzle's mouth and streams away behind the ship, seen by everyone. { place
-- on the model, radius of the mouth }, measured on models/Madman07/F302/body.mdl
local SIDE_R, SIDE_L = { Vector(-223, 121.4, -5), 13 }, { Vector(-223, -121.4, -5), 13 }
local ROCKET, ROCKET_R, ROCKET_LEN = Vector(-252, 0, 15), 25, 430

function ENT:DrawTranslucent()
    local p = LocalPlayer()
    local mine = p:GetNetworkedEntity("ScriptedVehicle", NULL) == self
    local on = self:WaterLevel() < 1 and not (p.EngineDamaged and mine)
    local boost = self:GetNWBool("Boost")
    self.AGPBoostK = math.Approach(self.AGPBoostK or 0, (on and boost) and 1 or 0, FrameTime() * 5)
    if (not on) then return end
    if (StarGate.VisualsShips("cl_F302_sprites")) then
        local k = self:AGPEngineLevel()
        if (k > 0.02) then
            if (not (p.MissilesDisabled and mine)) then self:AGPExhaust(SIDE_R[1], SIDE_R[2], 150, k) end
            self:AGPExhaust(SIDE_L[1], SIDE_L[2], 150, k)
        end
        if (self.AGPBoostK > 0.02) then self:AGPExhaust(ROCKET, ROCKET_R, ROCKET_LEN, self.AGPBoostK) end
    end
    if (boost and (self.AGPHazeAt or 0) < CurTime() and StarGate.VisualsShips("cl_F302_heatwave")) then
        self.AGPHazeAt = CurTime() + 0.03
        self:AGPExhaustHaze(ROCKET, ROCKET_R, ROCKET_LEN)
    end
end

-- a badly hit ship: black smoke out of one side engine (AGP: it leaves the nozzle and trails behind the ship)
function ENT:Smoke(b)
    if (not b or LocalPlayer():GetNetworkedEntity("ScriptedVehicle", NULL) ~= self) then return end
    if ((self.AGPSmokeAt or 0) > CurTime() or not IsValid(self.FXEmitter)) then return end
    self.AGPSmokeAt = CurTime() + 0.04
    local particle = self.FXEmitter:Add("particles/smokey", self:LocalToWorld(SIDE_R[1]))
    if (not particle) then return end
    particle:SetVelocity(self:GetVelocity() * 0.4 - self:GetForward() * 100 + self:GetUp() * 25)
    particle:SetDieTime(1)
    particle:SetStartAlpha(150)
    particle:SetEndAlpha(0)
    particle:SetStartSize(14)
    particle:SetEndSize(45)
    particle:SetColor(40, 40, 40)
    particle:SetRoll(math.Rand(-90, 90))
end

function ENT:Draw()
    local p = LocalPlayer()
    self.BaseClass.Draw(self)

    if (p.MissilesDisabled) then
        self:Smoke(true)
    else
        self:Smoke(false)
    end
end

usermessage.Hook("302Data", function(um)
    local p = LocalPlayer()
    p.Missiles = um:ReadShort()
    p.MissilesDisabled = um:ReadBool()
    p.TurretsDisabled = um:ReadBool()
    p.EngineDamaged = um:ReadBool()
    p.Weapons = um:ReadString()
end)

--############# HUD Stuff @RononDex
local GREEN = Color(0, 255, 0)
local RED = Color(255, 0, 0)
local BLUE = Color(0, 0, 255)
local WHITE = Color(255, 255, 255, 255)
local HUD = surface.GetTextureID("VGUI/HUD/F302_HUD/F302_HUD")
local MISSILE_COLOUR = GREEN
local TURRET_COLOUR = GREEN
local ENGINE_COLOUR = BLUE
local w, h = ScrW(), ScrH()
local num = 0
local mnum = h / 4 * 3.5
local enum = h / 4 * 3.2
local hnum = h / 4 * 3

local function F302Hud()
    local p = LocalPlayer()
    local f302 = p:GetNWEntity("F302")
    local self = p:GetNetworkedEntity("ScriptedVehicle", NULL)
    if (not IsValid(self)) then return end
    local health = math.Round(self:GetNWInt("clhealth") / self:GetNWInt("clmaxhealth") * 100)
    if (self.HideHUD) then return end

    if (p.MissilesDisabled) then
        MISSILE_COLOUR = RED
    end

    if (not (p.MissilesDisabled)) then
        if (p.Weapons == "Missiles") then
            MISSILE_COLOUR = GREEN
        else
            MISSILE_COLOUR = WHITE
        end
    end

    if (not (p.TurretsDisabled)) then
        if (p.Weapons == "Turrets") then
            TURRET_COLOUR = GREEN
        else
            TURRET_COLOUR = WHITE
        end
    end

    if (p.TurretsDisabled) then
        TURRET_COLOUR = RED
    end

    ENGINE_COLOUR = p.EngineDamaged and RED or BLUE -- (blue again after a repair)

    if (self.FPV) then
        num = math.Approach(num, h / 4 * -2.8, 10)
        mnum = math.Approach(mnum, h / 4 * 0.70, 10)
        enum = math.Approach(enum, h / 4 * 0.4, 10)
        hnum = math.Approach(hnum, h / 4 * 0.2, 10)
    else
        num = math.Approach(num, 0, 10)
        mnum = math.Approach(mnum, h / 4 * 3.5, 10)
        enum = math.Approach(enum, h / 4 * 3.2, 10)
        hnum = math.Approach(hnum, h / 4 * 3, 10)
    end

    if (IsValid(f302)) then
        if (f302 == self) then
            surface.SetTexture(HUD)
            surface.SetDrawColor(255, 255, 255, 125)
            surface.DrawTexturedRect(0, num, w, h)
            draw.DrawText(AGP.L("agp_ui_missiles", "Missiles"), "MainF302Font", w / 4 * 1.5, mnum, MISSILE_COLOUR, 1)
            draw.DrawText(AGP.L("agp_ui_turrets", "Turrets"), "MainF302Font", w / 4 * 2.5, mnum, TURRET_COLOUR, 1)
            draw.DrawText(AGP.L("agp_ui_engine", "Engine"), "MainF302Font", w / 4 * 2, enum, ENGINE_COLOUR, 1)
            draw.DrawText(AGP.L("agp_ui_hull", "Hull:") .. "\n" .. tostring(health) .. "%", "F302Font", w / 4 * 0.45, hnum, WHITE, 1)
            draw.DrawText(p.Missiles .. "/" .. (4 - p.Missiles), "F302Font", w / 4 * 3.55, enum, WHITE, 1)
        end
    end
end

hook.Add("HUDPaint", "F302HUD", F302Hud)

--######## Mainly Keyboard stuff @RononDex
function ENT:Think()
    self.BaseClass.Think(self)
    local p = LocalPlayer()
    local f302 = p:GetNetworkedEntity("ScriptedVehicle", NULL)

    if ((IsValid(f302)) and ((f302) == self)) then
        self.KBD:SetActive(true)
    else
        self.KBD:SetActive(false)
    end

    if ((IsValid(f302)) and ((f302) == self)) then
        if (p:KeyDown("F302", "Z+")) then
            self.Dist = self.Dist - 5
        elseif (p:KeyDown("F302", "Z-")) then
            self.Dist = self.Dist + 5
        end

        if (p:KeyDown("F302", "A+")) then
            self.UDist = self.UDist + 5
        elseif (p:KeyDown("F302", "A-")) then
            self.UDist = self.UDist - 5
        end

        local hidePress, fpvPress = AGP.KeyPress(self, p, self.Vehicle, "HIDE"), AGP.KeyPress(self, p, self.Vehicle, "FPV") -- AGP: read every frame
        if (self.NextPress < CurTime()) then
            if (hidePress) then
                if (self.HideHUD) then
                    self.HideHUD = false
                else
                    self.HideHUD = true
                end

                self.NextPress = CurTime() + 1
            end

            if (fpvPress) then
                if (self.FPV) then
                    self.FPV = false
                else
                    self.FPV = true
                end

                self.NextPress = CurTime() + 1
            end
        end
    end
end

function ENT:Remove()
    hook.Remove("HUDPaint", "F302HUD")
end