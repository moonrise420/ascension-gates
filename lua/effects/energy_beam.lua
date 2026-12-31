--[[
	Energy Beam
	Copyright (C) 2011 Madman07
]]--

EFFECT.LineB = Material("effects/beam_blue_asgard");
EFFECT.LineO = Material("effects/beam_orange");
EFFECT.SpriteB = Material("effects/sprite_blue");
EFFECT.SpriteO = Material("effects/sprite_orange");

function EFFECT:Init(data)
	self.Parent = data:GetEntity();
	self.Eff = math.ceil(data:GetMagnitude());
	self.StartPos =  data:GetStart();
	self.EndPos = self.StartPos;
	self.Dir = data:GetNormal();
	self.Speed = data:GetRadius()/2.9;

	self.Length = 2;
	self.Time = CurTime();
	self.UpdateEnd = true;

	if (self.Eff == 1) then
		self.Size = 100
		self.Sprite = self.SpriteO;
		self.Line = self.LineO;
	else
		self.Size = 40;
		self.Sprite = self.SpriteB;
		self.Line = self.LineB;
	end

	-- AGP: the beam entity can reach this client after its effect (or be gone already): Think then ends it
	self.StartTime = (IsValid(self.Parent) and self.Parent:GetNetworkedInt("StartTime", 1) or 1) + CurTime();

	self:SetRenderBounds(-10000000*Vector(1,1,1), 10000000*Vector(1,1,1)	)
end

function EFFECT:Think()
	if not IsValid(self.Parent) then return false end
	if (self.Length <= 1) then self:Remove(); end

	if ((CurTime() - self.Time) > 0.03 )then
		self.Time = CurTime();
		self.StargateTrace = self.LastStargateTrace or StarGate.Trace:New(self.EndPos,self.Dir*self.Speed,{self.Entity, self.Parent});

		if (self.StartTime < CurTime()) then self:UpdateStartPos(); end
		if self.UpdateEnd then self:UpdateEndPos(); end
	end
	return true
end

function EFFECT:Render()
	if (AGP and AGP.SkyView) then return end   -- (not once more in the map's 3D sky)
	render.SetMaterial(self.Line);
	render.DrawBeam(self.StartPos, self.EndPos, self.Size, 0, 1, Color(255,255,255,255));

	render.SetMaterial(self.Sprite);
	render.DrawSprite(self.StartPos, self.Size, self.Size, Color(255,255,255,255));
	render.DrawSprite(self.EndPos, self.Size, self.Size, Color(255,255,255,255));
	render.DrawSprite(self.StartPos, self.Size+20, self.Size+20, Color(255,255,255,255));
	render.DrawSprite(self.EndPos, self.Size+20, self.Size+20, Color(255,255,255,255));
end

function EFFECT:UpdateEndPos()
	-- a Ha'tak's raised shield is a shell, not an entity: the trace does not meet it
	if (AGP and AGP.HatakShieldDrawnStop) then
		local tr = self.StargateTrace;
		local reach = self.EndPos + self.Dir*self.Speed;
		if (tr.Hit and not tr.HitSky and tr.HitPos:Distance(self.EndPos) < self.Speed) then reach = tr.HitPos end
		local at = self.AGPStop or AGP.HatakShieldDrawnStop(self.StartPos, reach);
		if (at) then
			self.AGPStop = at;
			-- its tail has reached the shield too: over (it went on inside as a short dash)
			if ((at - self.StartPos):Dot(self.Dir) <= 0) then self.StartPos = at; self.EndPos = at; self.Length = 0; self.UpdateEnd = false; return end
			self.EndPos = at;
			self.Length = self.StartPos:Distance(at);
			return
		end
	end
	if not (self.StargateTrace.HitSky) then
		if self.StargateTrace.Hit then
			local dist = self.StargateTrace.HitPos:Distance(self.EndPos);
			if dist < self.Speed then
				local ent = self.StargateTrace.Entity;

				if IsValid(ent) then
					local class = ent:GetClass();
					if (class == "shield" or class == "shield_core_buble" or class == "ship_shield" or class=="event_horizon") then
						self.LastStargateTrace = self.StargateTrace;
					end
				end

				self.EndPos = self.StargateTrace.HitPos;
				self.Length = self.Length + dist;
			else
				self.EndPos = self.EndPos + self.Dir*self.Speed;
				self.Length = self.Length + self.Speed;
			end
		else
			self.EndPos = self.EndPos + self.Dir*self.Speed;
			self.Length = self.Length + self.Speed;
		end
	end
end

function EFFECT:UpdateStartPos()
	self.StartPos = self.StartPos + self.Dir*self.Speed;
	self.Length = self.Length - self.Speed;
end