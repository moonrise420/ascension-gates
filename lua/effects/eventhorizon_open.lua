/*
	Eventhorizon opening effect for GarrysMod10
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

EFFECT.Material = Material("zup/stargate/eventhorizon_establish");
-- Taken from the collapse effect. Looks also cool on opening sequence
EFFECT.Collapse = Material("zup/stargate/eh_closing"); -- Thanks to flyboi who sent me this good material! (We will play it reversed!)
--################# Init @aVoN
function EFFECT:Init(data)
	if (not StarGate.VisualsMisc("cl_stargate_effects",true)) then return end
	local e = data:GetEntity()
	if(not (e and e:IsValid())) then return end;
	local mdl = e:GetModel();
	if(not (mdl and mdl ~= "" and mdl ~= "models/error.mdl")) then return end; -- Stops crashing ppl
	if(self.Material:GetName() == "___error") then return end; -- Also fixed ppl crashing
	if(self.Collapse:GetName() == "___error") then return end; -- Also fixed ppl crashing
	self.Angle = math.Rand(-20,20); -- Random angle for the collapse effect
	self.Entity:SetModel(mdl);
	self.Entity:SetPos(e:GetPos());
	self.Entity:SetAngles(e:GetAngles());
	self.Entity:SetParent(e);
	self.LifeTime = data:GetScale(); -- How long does the effect last?
	self.Entity:SetColor(Color(255,255,255,1)); -- Make us nearly invisible (but not completely or it wont be drawn!)

	local g = math.Round(data:GetRadius());
	self.Delay = 0.5;
	self.EffDelay = 0.16;
	if (g==1) then
		self.Delay = 1.26;
		self.EffDelay = 0.76;
	end
	self.Spawned = CurTime();
	self.Parent = e;
	e.CurrentHorizonEffect = self.Entity;
	e.AGPOverlays = e.AGPOverlays or {};
	table.insert(e.AGPOverlays,self.Entity);
	self.FrameRate = 25; -- This is for the collapse effect
	self.FrameEnd = 17; -- The last frame of the animated texture above
	self.Size = e:BoundingRadius()*1.4; -- The "Collapse's" size
	-- (AGP: these bounds stay as they were although the Supergate's horizon is bigger - the engine sorts see-through things by
	-- their bounds, and with a bigger box this white overlay was drawn after the vortex and covered it)
	self:SetRenderBounds(Vector(1,1,1)*-1024,Vector(1,1,1)*1024);
	self.Entity:SetRenderMode(RENDERMODE_TRANSALPHA);
	self.Draw = true;
end

--################# Think @aVoN
function EFFECT:Think() return (self.Draw and (self.Spawned+self.LifeTime) > CurTime()) end;

--################# Render @aVoN
function EFFECT:Render()
	if(self.Draw and not (self.Parent and self.Parent:IsValid() and self.Parent.CurrentHorizonEffect == self.Entity)) then
		self.Draw = false;
		return;
	end
	if(not self.Draw) then return end; -- Stops crashing ppl
	if(not self.AGPTurn and FrameNumber()-(self.Parent.AGPDrawnFrame or -9) <= 1) then return end; -- AGP: the horizon draws it in its turn (event_horizon/cl_init.lua)
	--if(CurTime()-self.Spawned < self.Delay/3) then return end;

	-- test fix for client crash
	if (self.Collapse:GetName()!="zup/stargate/eh_closing") then
		self.Collapse = Material("zup/stargate/eh_closing");
	end
	if (self.Material:GetName()!="zup/stargate/eventhorizon_establish") then
		self.Material = Material("zup/stargate/eventhorizon_establish");
	end

	local agpC = (AGPKawooshHD and AGPKawooshHD.Mat("zup/stargate/eh_closing")) or self.Collapse; -- AGP: the same patches, 4x sharper (cl_stargate_eh_hd)
	local agpE = (AGPKawooshHD and AGPKawooshHD.Mat("zup/stargate/eventhorizon_establish")) or self.Material; -- AGP: the same white layer, sharper
	self.StartedCollapse = self.StartedCollapse or CurTime()+self.EffDelay;
	local frame = math.floor((CurTime()-self.StartedCollapse)*self.FrameRate);
	local frm = self.FrameEnd-frame; -- fix for crash
	-- AGP: the last, fully white picture stays until the horizon behind it is there. On the SG-1 gate the pictures ended 0.02 s before the
	-- horizon came, and a player's ping came on top: for that time one looked through the gate at the landscape
	if(frame > self.FrameEnd and self.Parent:GetColor().a < 100) then frame = self.FrameEnd; frm = 0; end
	if(frame <= self.FrameEnd and self.Collapse:GetName()=="zup/stargate/eh_closing" and frm>=0 and frm<=17) then
		local pos = self.Entity:GetPos();
		local normal = self.Entity:GetForward();
		-- AGP: a hair on the eye's side of the horizon. In its own place the two fought over the depth for the 0.2 s in which the
		-- horizon is there already: the white was cut into hard wedges (filmed: gskawc, openpatch)
		local front = pos+normal*(((EyePos()-pos):Dot(normal) < 0) and -0.5 or 0.5);
		-- Took me 3 hours to figure out how to manually animate a texture. Well, that's the solution
		agpC:SetInt("$frame",self.FrameEnd-frame);
		render.SetMaterial(agpC);
		render.DepthRange(0,0.99999);
		if (not (self.Parent.AGPPatches and self.Parent:AGPPatches(agpC,self.Angle))) then -- (AGP: the Supergate's own, out to its ring)
			render.DrawQuadEasy(front,normal,self.Size,self.Size,Color(255,255,255,255),self.Angle); -- Draw from the front
			render.DrawQuadEasy(front,-1*normal,self.Size,self.Size,Color(255,255,255,255),-1*self.Angle); -- Draw from the back
		end
		render.DepthRange(0,1);
	end
	if(CurTime()-self.Spawned < self.Delay) then return end;
	--IT MUST NEVER BE 0 OR IT WILL INSTANTLY STOP DRAWING! I HATE VALVE (or maybe garry?) IMPLEMENTING THIS SHIT! (maybe added for resource saving? who KNOWs!)
	local mul = math.Clamp((CurTime()-self.Spawned-self.Delay)/(self.LifeTime-self.Delay),0,1);
	if(mul > 0) then
		self.Entity:SetColor(Color(255,255,255,math.Clamp(mul*130,1,130)));
		-- AGP: this overlay is the horizon's own model in the horizon's own place - on the Supergate's huge horizon the two fought
		-- over the depth buffer (dark streaks through the opening, filmed). Drawn a hair nearer to the eye.
		render.MaterialOverride(agpE);
		-- AGP: its own strength (130 of 255) also when the horizon draws it in its turn: the engine sets only the
		-- strength of the thing it draws itself, so it came out solid white over the horizon. The horizon sets its own
		-- strength back afterwards (render.GetBlend does not tell what the engine set: "put back", it hid what followed)
		if (self.AGPTurn) then render.SetBlend((math.Clamp(mul*130,1,130))/255) end;
		render.DepthRange(0,0.99999);
		if (not (self.Parent.AGPLight and self.Parent:AGPLight(math.Clamp(mul*130,1,130)/255))) then self.Entity:DrawModel() end -- (AGP: the Supergate's own disc, out to its ring)
		render.DepthRange(0,1);
		render.MaterialOverride(0);
		-- Not cutting this down somewhere makes the following effects UGLY white. Don't ask em why.
		-- don't know what this should do, but in gmod13 it create bug
	end
end
