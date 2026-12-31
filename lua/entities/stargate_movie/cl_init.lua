include("shared.lua");
ENT.ChevronColor = Color(200,65,0);
if (SGLanguage!=nil and SGLanguage.GetMessage!=nil) then
ENT.Category = SGLanguage.GetMessage("stargate_category");
ENT.PrintName = SGLanguage.GetMessage("stargate_movie");
end

-- AGP: the gate as first drawn turns as a whole: its chevrons' light goes with the teeth on its rim (init.lua, AGPAddRim)
local TOOTH_X, TOOTH_R, CLAMP = 13, 124, Vector(13.5,0,115); -- (between the two teeth; in the window of the clamp)
function ENT:AGPConceptLights()
	if (not self:GetNWBool("AGPConceptGate",false)) then return end
	local rim = Entity(self:GetNWInt("AGPRimIndex",0));
	if (not IsValid(rim) or rim:GetModel() ~= "models/agp/gates/agp_movie_concept_rim_a.mdl") then return true end -- (no rim here: no light, rather than one at the ordinary places)
	if (not self.AGPLights) then
		self.AGPLights = {};
		self.LightPositions, self.SpritePositions = self.AGPLights, self.AGPLights;
	end
	for i=1,9 do
		if (i == 7) then self.AGPLights[i] = CLAMP;
		else
			local a = math.rad(self:GetNWInt("AGPField"..i,0)*9);
			self.AGPLights[i] = self:WorldToLocal(rim:LocalToWorld(Vector(TOOTH_X,TOOTH_R*math.sin(a),TOOTH_R*math.cos(a))));
		end
	end
end
function ENT:Draw()
	if (self:AGPConceptLights()) then self:DrawModel() return end
	baseclass.Get("stargate_base").Draw(self);
end
function ENT:Think()
	if (self:AGPConceptLights()) then return end
	return baseclass.Get("stargate_base").Think(self);
end
