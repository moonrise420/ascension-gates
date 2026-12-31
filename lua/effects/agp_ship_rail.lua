--[[
	A big ship's rail gun shot - Ascension Gates' own effect: a flash at the muzzle, a bright streak that flies to where the bullet hit and a
	small burst there. Made to be seen from the camera of a ship 3000 units long. Origin = the muzzle, Start = the hit, Flags 1 = hit the sky.
]]
local STREAK, GLOW = Material("effects/bullet_orange"), Material("sprites/light_glow02_add")
local SPEED, LONG, WIDE = 22000, 900, 26
local WHITE, FLASH, BURST = Color(255, 255, 255), Color(255, 190, 90), Color(0, 0, 0)

function EFFECT:Init(data)
	self.From, self.To = data:GetOrigin(), data:GetStart()
	self.Sky = data:GetFlags() == 1
	self.Dir = (self.To - self.From):GetNormalized()
	self.Far = self.From:Distance(self.To)
	self.Born = CurTime()
	self.Lands = self.Born + self.Far / SPEED
	self:SetPos(self.From)
	self:SetRenderBoundsWS(self.From, self.To, Vector(200, 200, 200))
end

function EFFECT:Think() return CurTime() < self.Lands + 0.25 end

function EFFECT:Render()
	if (AGP and AGP.SkyView) then return end   -- (not once more in the map's 3D sky)
	local now = CurTime()
	local t = now - self.Born
	if (t < 0.06) then
		render.SetMaterial(GLOW)
		render.DrawSprite(self.From, 170, 170, FLASH)
	end
	local head = t * SPEED
	local tail = math.max(head - LONG, 0)
	if (tail < self.Far) then
		render.SetMaterial(STREAK)
		render.DrawBeam(self.From + self.Dir * tail, self.From + self.Dir * math.min(head, self.Far), WIDE, 1, 0, WHITE)
	end
	if (not self.Sky and now > self.Lands) then
		local k = 1 - (now - self.Lands) / 0.25
		BURST.r, BURST.g, BURST.b = 255 * k, 170 * k, 80 * k
		render.SetMaterial(GLOW)
		render.DrawSprite(self.To, 260 * k + 60, 260 * k + 60, BURST)
	end
end
