/*
	Eventhorizon refract effect for GarrysMod10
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

-- WHY I ADDED THIS.
-- Well some people dislike the event horizon beeing non-refractable. But I added this for purpose due to several problems I got with refract (aka. Clipping Bugs).
-- So people can turn on this now clientside if they wish to.
-- And the othere reason, why this is in effect form is, the SENT needs to have ENT.RenderGroup = RENDERGROUP_OPAQUE enabled, or it will also do a clipping bug.
-- Now, the effect is the only thing which can start clipping but not the event horizon. Further more, you can turn off the event horizon's refract so nobody is losing anything

-- AGP: zup/stargate/effect_03 never existed (Material() gave ___error, so Init bailed and the refraction never
-- drew), and sgorlin/effect_03 is no refraction (an UnlitGeneric with the Atlantis shield texture). A refract
-- material on the horizon's own ripple normal map (sgs/horizon_normal, 29 frames at the horizon's 15 fps); the
-- strength ($refractamount) is set every frame in Render as before.
-- agp/horizon/ripple_normal is that normal map with the bending faded out towards the rim: at full strength up to the
-- ring it pulled the ring's edge in and out, and the edge wobbled, more or less with the angle one looks from.
EFFECT.Material = CreateMaterial("AGPEventHorizonRefract", "Refract", {
	["$model"] = 1,
	["$refractamount"] = 0,
	["$normalmap"] = "agp/horizon/ripple_normal",
	["$dudvmap"] = "sgs/horizon_dudv",
	["Proxies"] = {
		["AnimatedTexture"] = {
			["animatedtexturevar"] = "$normalmap",
			["animatedtextureframenumvar"] = "$bumpframe",
			["animatedtextureframerate"] = 15,
		},
	},
});
--################# Init @aVoN
function EFFECT:Init(data)
	if(not StarGate.VisualsMisc("cl_stargate_ripple")) then return end;
	local e = data:GetEntity()
	if(not (e and e:IsValid())) then return end;
	local mdl = e:GetModel();
	if(not (mdl and mdl ~= "" and mdl ~= "models/error.mdl")) then return end; -- Stops crashing ppl
	if(self.Material:GetName() == "___error") then return end; -- Also fixed ppl crashing
	self.Entity:SetModel(mdl);
	self.Entity:SetPos(e:GetPos());
	self.Entity:SetAngles(e:GetAngles());
	self.Entity:SetParent(e);
	self.Created = CurTime();
	self.Delay = 0.6;
	self.Refract = 0;
	self.Parent = e;
	self.Draw = true;
	self.OneTimeActivated = false;
	e.AGPOverlays = e.AGPOverlays or {};
	table.insert(e.AGPOverlays,self.Entity);
	self:SetRenderBounds(Vector(1,1,1)*-1024,Vector(1,1,1)*1024);
	self.Entity:SetRenderMode(RENDERMODE_TRANSALPHA);
end

--################# Think @aVoN
function EFFECT:Think() return self.Draw end;

-- AGP: the waves are a bent copy of the whole picture. With an iris half open before the horizon they smeared its steel into the
-- opening, all round the edge: no waves while a leaf of it is to be seen, afterwards they come in softly
local function irisBefore(self)
	if ((self.AGPLookAt or 0) > CurTime()) then return self.AGPIris end
	self.AGPLookAt = CurTime()+0.1;
	self.AGPIris = false;
	local kinds = list.GetForEdit("StargateIrisModels");
	for _,v in ipairs(ents.FindInSphere(self.Parent:GetPos(),10)) do
		local m = v:GetModel() or "";
		if ((kinds[m] or m == "models/agp/gates/agp_tollan_concept_face.mdl") and not v:IsDormant() and not v:GetNoDraw()) then self.AGPIris = true; break end
	end
	return self.AGPIris;
end

--################# Render @aVoN
function EFFECT:Render()
	if(self.Draw and not IsValid(self.Parent)) then
		self.Draw = false;
		return;
	end
	if(not self.Draw) then return end; -- Stops crashing ppl
	if(not self.AGPTurn and FrameNumber()-(self.Parent.AGPDrawnFrame or -9) <= 1) then return end; -- AGP: the horizon draws it in its turn (event_horizon/cl_init.lua)
	if(self.Parent.DrawRipple) then -- Controlled by the other effects like "opening" and "closing"
		if(self.Parent.AllowBacksideDrawing) then
			self.Parent:SetAlpha(255); -- Fix up that the EH disappears sometimes
		end
		local dx = render.GetDXLevel();
		if(dx >= 80) then
			local multiplier = 1;
			if(dx == 80 or dx == 81) then multiplier = 0.2 end; -- Fix for DX8 users, because there, the shader looks ugly
			if (irisBefore(self)) then self.Started = nil; self.Refract = 0; return end
			-- Fade in the effect
			if(self.Refract < 1) then
				self.Started = self.Started or CurTime();
				self.Refract = math.Clamp((CurTime()-self.Started)/self.Delay,0,1);
			end
			local dist = (self.Entity:GetPos()-LocalPlayer():GetPos()):Length();
			self.Material:SetFloat("$refractamount",multiplier*self.Refract*0.01*math.Clamp(500/dist,1,5));
			render.UpdateScreenEffectTexture(); -- Necessary for shaders or they can't get drawn (like the refract)
			render.UpdateRefractTexture(); -- Fixes issues with RTCam on the event horizon
			render.MaterialOverride(self.Material);
			self.Entity:DrawModel();
			render.MaterialOverride(0);
			self.OneTimeActivated = true;
		end
	elseif(self.Parent.DrawRipple == nil) then
		-- Well, the effect which initilize the ripple havent done this because we actually weren't in their FieldOfView- So do workaround here (Nobody will mention this, trust me)
		if(not self.OneTimeActivated and self.Created + 2 < CurTime()) then
			self.OneTimeActivated = true; -- Don't do this activation twice
			self.Parent.DrawRipple = true;
			self.Refract = 1; -- Start with instant ripple!
		end
	end
end
