/*
	Enter Gate Effect for GarrysMod10
	Copyright (C) 2007  aVoN

	This program is free software: you can redistribute it and/or modify
	it under the terms of the GNU General Public License as published by
	the Free Software Foundation, either version 3 of the License, or
	(at your option) any later version.

	This program is distributed in the hope that it will be useful,
	but WITHOUT ANY WARRANTY; without even the implied warranty of
	MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
	GNU General Public License for more details.

	You should have received a copy of the GNU General Public License
	along with this program.  If not, see <http://www.gnu.org/licenses/>.
*/
EFFECT.Material = Material("refract_ring_v2");

--################# Init @aVoN
function EFFECT:Init(data)
	self.Size = 10;
	self.StartSize = math.Clamp(data:GetScale()-self.Size,0,1337)
	self.Refract = 0;
	local e = data:GetEntity();
	if(not e:IsValid()) then return end;
	self.Parent = e;
	self.Offset = e:WorldToLocal(self.Entity:GetPos());
	self.Draw = true;
	self.Normal = e:GetForward();
	-- Render bounds
	local offset = self.Size*Vector(1,1,1)*50;
	self.Entity:SetRenderBounds(-1*offset,offset);
end

--################# Think @aVoN
function EFFECT:Think()
	-- Actually the calculations how Catdaemon does it.
	self.Refract = self.Refract+FrameTime();
	self.Size = 20*self.Refract^(0.2) + self.StartSize;
	return (self.Draw and self.Refract < 1);
end

--################# Render @aVoN
function EFFECT:Render()
	if(self.Draw and self.Refract < 1 and IsValid(self.Parent)) then
		-- AGP: a funnel in the ring's opening draws the ripple in its turn; drawn before it, the ripple cut a hole into it
		local gate = self.Parent:GetParent();
		local funnel = IsValid(gate) and gate.AGPFunnel;
		if (IsValid(funnel) and funnel:AGPHides()) then return end -- (from behind the water of the funnel lies before the ring)
		if (not self.AGPTurn and IsValid(funnel) and funnel:AGPCover() >= 1) then
			funnel.AGPRipples = funnel.AGPRipples or {};
			funnel.AGPRipples[self] = true;
			return;
		end
		local pos = self.Parent:LocalToWorld(self.Offset);
		-- AGP: weaker from afar. It bends the picture by a part of the screen: far away that reached past the ring, and the
		-- grass beside the gate stood in the ripple
		local near = (IsValid(funnel) and 200 or 400)/math.max(EyePos():Distance(pos),1);
		self.Material:SetFloat("$refractamount",math.sin(self.Refract*math.pi)*0.1*math.min(near,1));
		render.SetMaterial(self.Material);
		render.UpdateRefractTexture();
		render.DrawQuadEasy(pos+self.Normal*3,self.Normal,self.Size,self.Size); -- Draw from the front
		render.DrawQuadEasy(pos-self.Normal*3,-1*self.Normal,self.Size,self.Size); -- And from the back
	end
end
