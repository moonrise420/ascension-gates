/*
	Stargate Orlin for GarrysMod10
	Copyright (C) 2010  Llapp
*/

include("shared.lua");
ENT.ChevronColor = Color(255,255,205);

if (SGLanguage!=nil and SGLanguage.GetMessage!=nil) then
ENT.Category = SGLanguage.GetMessage("stargate_category");
ENT.PrintName = SGLanguage.GetMessage("stargate_orlin");
end

ENT.LightPositions = {
	Vector(3.7, 0, 45),
	Vector(3.7, 36.5, 26.5),
	Vector(3.7, 43, -14),
	Vector(3.7, 20.6, -40.5),
	Vector(3.7, -20, -40.5),
	Vector(3.7, -43, -14.5),
	Vector(3.7, -36.5, 26.1),
}
ENT.SpritePositions = {
	Vector(3.7, 0, 45),
	Vector(3.7, 36.5, 26.5),
	Vector(3.7, 43, -14),
	Vector(3.7, 20.6, -40.5),
	Vector(3.7, -20, -40.5),
	Vector(3.7, -43, -14.5),
	Vector(3.7, -36.5, 26.1),
}

-- AGP: the gate built on Earth: nine lamps on its own model, orange
local EARTH_SPRITES = {
	Vector(5.6,-15.4,42.3),Vector(5.6,15.4,42.3),Vector(5.6,-39,22.5),Vector(5.6,39,22.5),Vector(5.6,-44.4,-7.8),
	Vector(5.6,44.4,-7.8),Vector(5.6,-29,-34.5),Vector(5.6,29,-34.5),Vector(5.6,0,-45.05),
};
local EARTH_COLOR = Color(255,120,45);

function ENT:Initialize()
	-- AGP: the smoke before and the smoke behind the gate's middle, for the horizon to draw in the right order
	local pos = self.Entity:GetPos();
	self.AGPSmoke = {front=ParticleEmitter(pos),back=ParticleEmitter(pos)};
end

function ENT:OnRemove(full)
	if (full or not self.AGPSmoke) then return end
	for _,k in ipairs({"front","back"}) do
		local em = self.AGPSmoke[k];
		if (em and em:IsValid()) then em:SetNoDraw(false); em:Finish() end
	end
	self.AGPSmoke = nil;
end

-- a puff that starts at pos and goes to the front (forward >= 0) or to the back
function ENT:AGPPuff(mat,pos,forward)
	local em = self.AGPSmoke and self.AGPSmoke[forward < 0 and "back" or "front"];
	return em and em:IsValid() and em:Add(mat,pos) or nil;
end

function ENT:Draw()
	self.Entity:DrawModel();
	if (self.Entity:GetNWBool("AGPEarthGate",false) and self.SpritePositions ~= EARTH_SPRITES) then
		self.SpritePositions,self.LightPositions,self.ChevronColor = EARTH_SPRITES,EARTH_SPRITES,EARTH_COLOR;
	end
	if (self.Entity:GetNWBool("AGPOrlinConcept",false)) then return self:AGPColdVapour() end -- (the drawn gate has no lamps)
	if(not self.ChevronColor) then return end;
	render.SetMaterial(self.ChevronSprite);
	local col = Color(self.ChevronColor.r,self.ChevronColor.g,self.ChevronColor.b,120); -- Decent please -> Less alpha
	local scale = self.Entity:GetNWBool("AGPOrlinFull",false) and 2.594 or 1; -- AGP: the full size gate
	for i=1,9 do
		if(self.Entity:GetNetworkedBool("chevron"..i,false)) then
			local endpos = self.Entity:LocalToWorld(self.SpritePositions[i]*scale);
			if StarGate.LOSVector(EyePos(), endpos, LocalPlayer(), 5) then
				render.DrawSprite(endpos,6*scale,6*scale,col);
			end
		end
	end
end

function ENT:Think()
	local smoke = self.AGPSmoke;
	if (smoke and smoke.front:IsValid() and smoke.back:IsValid()) then
		local pos = self.Entity:GetPos();
		smoke.front:SetPos(pos); smoke.back:SetPos(pos);
		-- no horizon draws the smoke (any more): the engine does
		if (smoke.drawn and FrameNumber()-smoke.drawn > 2) then
			smoke.drawn = nil;
			smoke.front:SetNoDraw(false); smoke.back:SetNoDraw(false);
		end
	end
    ran = math.random(180,235);
	ran2 = math.random(0,5);
	die = math.random(-0.3,0);
	start = math.random(0,2);
	alph = math.random(0,5);
    rantime = math.random(0,2); --
	if(self.Entity:GetNWBool("smoke",false) and IsValid(self.Entity))then
		timer.Simple( rantime, function()
		    if(IsValid(self.Entity))then
                self:SmokeRight();
				self:WaveRight();
                self:SmokeLeft();
				self:WaveLeft();
			end
	    end )
	end
end

-- AGP: the drawn gate: cold vapour falls from its two coolers, less far away, none while it is burnt out
local COOLERS = { Vector(10.6,-46.4,-6), Vector(10.6,46.4,-6), Vector(-6,-46.4,-6), Vector(-6,46.4,-6) }
function ENT:AGPColdVapour()
	local now = CurTime();
	if (now < (self.AGPNextVapour or 0)) then return end
	self.AGPNextVapour = now + math.Rand(0.12,0.3);
	if (self.Entity:GetSkin() == 2 or self.Entity:GetPos():DistToSqr(EyePos()) > 1440000) then return end
	local at = COOLERS[math.random(#COOLERS)];
	local p = self:AGPPuff("particle/particle_smokegrenade",self.Entity:LocalToWorld(at + Vector(0,math.Rand(-4,4),math.Rand(-4,14))),at.x);
	if (not p) then return end
	p:SetVelocity(self.Entity:GetForward()*(at.x > 0 and 5 or -5)*math.Rand(0.5,1.5) + Vector(math.Rand(-2,2),math.Rand(-2,2),math.Rand(-14,-7)));
	p:SetDieTime(math.Rand(1.8,3));
	p:SetStartAlpha(self.Entity:GetSkin() == 1 and 60 or 34);
	p:SetEndAlpha(0);
	p:SetStartSize(math.Rand(2,3.5));
	p:SetEndSize(math.Rand(9,14));
	p:SetColor(225,238,250);
	p:SetRoll(math.Rand(-180,180));
	p:SetRollDelta(math.Rand(-0.4,0.4));
	p:SetAirResistance(12);
end

function ENT:SmokeRight()
	local UP = Vector(0,0,50);
	local roll = math.Rand(-90,90)
	local rand = math.random(-15,15);
	local angle = self.Entity:GetUp()*(-130)+self.Entity:GetRight()*(-20+rand)+self.Entity:GetForward()*rand
	local s = self.Entity:GetNWBool("AGPOrlinFull",false) and 2.594 or 1 -- AGP: the full size gate
	local pos = self.Entity:GetPos() + (self.Entity:GetRight()*(-40) - self.Entity:GetUp()*(-25))*s
	if (self.Entity:GetNWBool("AGPOrlinConcept",false)) then pos = self.Entity:LocalToWorld(Vector(0,46,-19)) end -- AGP: out of the cooler's lower end
	local particle = self:AGPPuff("Llapp/particles/Smoke01_Main",pos + self.Entity:GetForward()*(rand < 0 and -11 or 11)*s,rand)
	if (not particle) then return end
	particle:SetVelocity(UP+angle)
	particle:SetDieTime(0.7+die)
	particle:SetStartAlpha(140+alph)
	particle:SetEndAlpha(0)
	particle:SetStartSize((7+start)*s)
	particle:SetEndSize((7+start)*s)
	particle:SetColor(ran,ran,ran)
	particle:SetRoll(roll)
	particle:SetRollDelta(1)
	particle:SetAirResistance( 20 );
end

function ENT:WaveRight()
    local UP = Vector(0,0,50);
	local roll = math.Rand(-90,90)
	local rand = math.random(-15,15);
	local angle = self.Entity:GetUp()*(-130)+self.Entity:GetRight()*(-20+rand)+self.Entity:GetForward()*rand
	local s = self.Entity:GetNWBool("AGPOrlinFull",false) and 2.594 or 1 -- AGP: the full size gate
	local pos = self.Entity:GetPos() + (self.Entity:GetRight()*(-40) - self.Entity:GetUp()*(-25))*s
	if (self.Entity:GetNWBool("AGPOrlinConcept",false)) then pos = self.Entity:LocalToWorld(Vector(0,46,-19)) end -- AGP: out of the cooler's lower end
	local particle = self:AGPPuff("sprites/heatwave",pos + self.Entity:GetForward()*(rand < 0 and -11 or 11)*s,rand)
	if (not particle) then return end
	particle:SetVelocity(UP+angle)
	particle:SetDieTime(0.6+die)
	particle:SetStartAlpha(255)
	particle:SetEndAlpha(0)
	particle:SetStartSize((7+start)*s)
	particle:SetEndSize((7+ran2)*s)
	particle:SetColor(0,95,155)
	particle:SetRoll(roll)
	particle:SetRollDelta(1)
	particle:SetAirResistance( 20 );
end

function ENT:SmokeLeft()
	local UP = Vector(0,0,50);
	local roll = math.Rand(-90,90)
	local rand = math.random(-15,15);
	local angle = self.Entity:GetUp()*(-130)+self.Entity:GetRight()*(10+rand)+self.Entity:GetForward()*rand
	local s = self.Entity:GetNWBool("AGPOrlinFull",false) and 2.594 or 1 -- AGP: the full size gate
	local pos = self.Entity:GetPos() + (self.Entity:GetRight()*(45) - self.Entity:GetUp()*(15))*s
	if (self.Entity:GetNWBool("AGPOrlinConcept",false)) then pos = self.Entity:LocalToWorld(Vector(0,-46,-19)) end
	local particle = self:AGPPuff("Llapp/particles/Smoke01_Main",pos + self.Entity:GetForward()*(rand < 0 and -11 or 11)*s,rand)
	if (not particle) then return end
	particle:SetVelocity(UP+angle)
	particle:SetDieTime(0.6+die)
	particle:SetStartAlpha(140+alph)
	particle:SetEndAlpha(0)
	particle:SetStartSize((7+start)*s)
	particle:SetEndSize((7+start)*s)
	particle:SetColor(ran,ran,ran)
	particle:SetRoll(roll)
	particle:SetRollDelta(1)
	particle:SetAirResistance( 20 );
end

function ENT:WaveLeft()
    local UP = Vector(0,0,50);
	local roll = math.Rand(-90,90)
	local rand = math.random(-15,15);
	local angle = self.Entity:GetUp()*(-130)+self.Entity:GetRight()*(10+rand)+self.Entity:GetForward()*rand
	local s = self.Entity:GetNWBool("AGPOrlinFull",false) and 2.594 or 1 -- AGP: the full size gate
	local pos = self.Entity:GetPos() + (self.Entity:GetRight()*(45) - self.Entity:GetUp()*(15))*s
	if (self.Entity:GetNWBool("AGPOrlinConcept",false)) then pos = self.Entity:LocalToWorld(Vector(0,-46,-19)) end
	local particle = self:AGPPuff("sprites/heatwave",pos + self.Entity:GetForward()*(rand < 0 and -11 or 11)*s,rand)
	if (not particle) then return end
	particle:SetVelocity(UP+angle)
	particle:SetDieTime(0.5+die)
	particle:SetStartAlpha(255)
	particle:SetEndAlpha(0)
	particle:SetStartSize((7+start)*s)
	particle:SetEndSize((7+ran2)*s)
	particle:SetColor(0,95,155)
	particle:SetRoll(roll)
	particle:SetRollDelta(1)
	particle:SetAirResistance( 20 );
end