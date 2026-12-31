AddCSLuaFile("shared.lua")
AddCSLuaFile("cl_init.lua")
AddCSLuaFile("look.lua")
AddCSLuaFile("film.lua")
include("shared.lua")

-- the funnel for a gate (stargate_base/init.lua makes it, the gate lets it go when it closes)
function AGPBlackHoleFunnel(gate)
	if (not IsValid(gate)) then return end
	local e = ents.Create("agp_blackhole_funnel")
	if (not IsValid(e)) then return end
	e:SetPos(gate:GetPos())
	e:SetAngles(gate:GetAngles())
	e:SetParent(gate)
	e:Spawn()
	e:SetSize(1)
	e:SetFilm(gate.IsStargateMovieType == true and not gate.Classic)
	return e
end

function ENT:Initialize()
	self:SetModel("models/hunter/plates/plate.mdl")   -- (never drawn; an entity without a model is not sent to the players)
	self:SetMoveType(MOVETYPE_NONE)
	self:SetSolid(SOLID_NONE)
	self:DrawShadow(false)
	self:SetBorn(CurTime())
	if (self:GetSize() == 0) then self:SetSize(1) end
end

-- the gate closes: it is drawn back in, and the flat horizon shows again before it goes white
function ENT:AGPClose()
	if (self:GetGone() > 0) then return end
	self:SetGone(CurTime())
	SafeRemoveEntityDelayed(self, 1)
end

-- never without an open gate (a loaded save, a gate taken away)
function ENT:Think()
	local gate = self:GetParent()
	if (not IsValid(gate) or not gate.IsOpen) then self:Remove() return end
	self:NextThink(CurTime() + 1)
	return true
end
