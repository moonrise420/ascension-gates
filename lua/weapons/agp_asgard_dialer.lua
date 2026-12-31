--[[
	Asgard Dialer - Ascension Gates' own code and model, after the series (the thing in Thor's palm that opens the gate): opens the
	dialling menu of the Stargate nearby, no DHD needed. It glows and the gate opens at once, without a burst.
]]
if (StarGate == nil or StarGate.CheckModule == nil or not StarGate.CheckModule("base")) then return end
if SERVER then AddCSLuaFile() end
SWEP.PrintName = "Asgard Dialer"
SWEP.Category = "Misc"
if (SGLanguage ~= nil and SGLanguage.GetMessage ~= nil) then
	SWEP.PrintName = SGLanguage.GetMessage("wp_asgard_dialer")
	SWEP.Category = SGLanguage.GetMessage("weapon_misc_cat")
end
list.Set("CAP.Weapon", SWEP.PrintName or "", SWEP)
SWEP.Author = "Ascension Gates"
SWEP.Purpose = (AGP and AGP.L) and AGP.L("agp_wp_asgard_dialer_p", "Dials a Stargate from the hand, no DHD needed") or "Dials a Stargate from the hand, no DHD needed"
SWEP.Instructions = (AGP and AGP.L) and AGP.L("agp_wp_asgard_dialer_i", "Left click: open the Stargate dialling menu") or "Left click: open the Stargate dialling menu"
SWEP.Base = "weapon_base"
SWEP.Slot = 1
SWEP.SlotPos = 5
SWEP.DrawAmmo = false
SWEP.DrawCrosshair = true
SWEP.ViewModel = "models/weapons/c_bugbait.mdl"
SWEP.UseHands = true
SWEP.WorldModel = "models/agp/wishes/w_asgard_dialer.mdl"
SWEP.HoldType = "slam"
SWEP.Spawnable = true
SWEP.AdminSpawnable = true
SWEP.Primary.ClipSize = -1
SWEP.Primary.DefaultClip = -1
SWEP.Primary.Automatic = false
SWEP.Primary.Ammo = "none"
SWEP.Secondary.ClipSize = -1
SWEP.Secondary.DefaultClip = -1
SWEP.Secondary.Automatic = false
SWEP.Secondary.Ammo = "none"

function SWEP:Initialize() self:SetHoldType(self.HoldType) end

function SWEP:PrimaryAttack()
	self:SetNextPrimaryFire(CurTime() + 1)
	self:SendWeaponAnim(ACT_VM_SECONDARYATTACK)
	if (CLIENT) then return end
	local p = self:GetOwner()
	local gate = StarGate.FindGate(p, 1000)
	if (not IsValid(gate)) then
		if (AGP and AGP.SayAs) then AGP.SayAs(p, "hint", "agp_asgard_nogate", "No Stargate nearby.") end
		return
	end
	if (hook.Call("StarGate.Player.CanDialGate", GAMEMODE, p, gate) == false) then return end
	-- (it glows when that gate really opens)
	self.AGPGate, self.AGPGateUntil = gate, CurTime() + 120
	self.AGPGateWas = gate.IsOpen or gate.Dialling or nil   -- (open already: not until it is dialled anew)
	net.Start("StarGate.VGUI.Menu")
	net.WriteEntity(gate)
	net.WriteInt(3, 8)
	net.Send(p)
end

function SWEP:SecondaryAttack() end

function SWEP:Think()
	if (CLIENT) then return end
	local now, g = CurTime(), self.AGPGate
	if (g and (not IsValid(g) or now > self.AGPGateUntil)) then self.AGPGate = nil
	elseif (g and self.AGPGateWas) then self.AGPGateWas = g.IsOpen or g.Dialling or nil
	elseif (g and g.NoxDialingType and (g.IsOpen or g.Dialling)) then
		self.AGPGate = nil
		self:SetNWFloat("AGPGlow", now + 3)
		self:GetOwner():EmitSound("agp/wishes/asgard_glow_cut.wav", 72, 100)
	end
end

if CLIENT then
	local GLOW = Material("sprites/light_glow02_add")
	-- the orange light in the palm
	local function glow(self, size)
		local left = self:GetNWFloat("AGPGlow", 0) - CurTime()
		if (not IsValid(self.AGPHandItem)) then return end
		self.AGPHandItem:SetSkin(left > 0 and 1 or 0)
		if (left <= 0) then return end
		local a = math.min(left * 1.2, 1) * math.min((3 - left) * 5, 1)
		render.SetMaterial(GLOW)
		render.DrawSprite(self.AGPHandItem:GetPos(), size, size, Color(255, 140, 40, 230 * a))
		render.DrawSprite(self.AGPHandItem:GetPos(), size * 0.4, size * 0.4, Color(255, 220, 170, 255 * a))
	end
	function SWEP:PostDrawViewModel() glow(self, 13) end
	SWEP.AGPPalmGlow = glow
end

if (AGP and AGP.HandItem) then
	AGP.HandItem(SWEP, { vm = "models/weapons/c_bugbait.mdl", model = "models/agp/wishes/w_asgard_dialer.mdl", pos = Vector(3.6, 1.8, 0), ang = Angle(0, 0, 180), world = true,
		fp = { pos = Vector(3.6, 1.8, 0), ang = Angle(-35, 0, 145) } })   -- (first person: its face to the eye)
	if CLIENT then
		local draw = SWEP.DrawWorldModel
		function SWEP:DrawWorldModel()
			draw(self)
			if (IsValid(self:GetOwner())) then self:AGPPalmGlow(24) end
		end
	end
end
