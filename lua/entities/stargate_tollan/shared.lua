ENT.Type = "anim"
ENT.Base = "stargate_base"
ENT.PrintName = "Stargate (Tollan)"
ENT.Author = "aVoN, Madman07, Llapp, Rafael De Jongh, assassin21, AlexALX"
ENT.Category = "Ascension Gates: Gates and Rings"

list.Set("CAP.Entity", ENT.PrintName, ENT);
ENT.WireDebugName = "Stargate Tollan"

ENT.EventHorizonData = {
	OpeningDelay = 1.5,
	OpenTime = 2.2,
	NNFix = 1,
}

ENT.StargateTwoPoO = true

-- AGP: the steel sheet in the opening of the sketched gate (init.lua, AGPAddFace), on and off in the C menu
if (SGLanguage != nil and SGLanguage.GetMessage != nil) then
	for _,on in ipairs({true,false}) do
		properties.Add(on and "Stargate.AGPFace.On" or "Stargate.AGPFace.Off",
		{
			MenuLabel = SGLanguage.GetMessage(on and "stargate_c_tool_agp_face" or "stargate_c_tool_agp_faced"), AGPLabel = on and "stargate_c_tool_agp_face" or "stargate_c_tool_agp_faced",
			Order = -143,
			MenuIcon = on and "icon16/plugin_disabled.png" or "icon16/plugin.png",
			Filter = function(self,ent,ply)
				if (not IsValid(ent) or not IsValid(ply) or ent:GetClass() != "stargate_tollan" or not ent:GetNWBool("AGPConceptGate",false)) then return false end
				if (ent:GetNWBool("GateSpawnerProtected",false) or ent:GetNWBool("AGPNoFace",false) != on) then return false end
				return gamemode.Call("CanProperty",ply,"stargatemodify",ent) and true or false;
			end,
			Action = function(self,ent)
				self:MsgStart()
					net.WriteEntity(ent)
				self:MsgEnd()
			end,
			Receive = function(self,length,ply)
				local ent = net.ReadEntity();
				if (self:Filter(ent,ply)) then ent:AGPSetFace(on) end
			end
		});
	end
end

-- AGP: the closed sheet fills the whole opening. Whoever aims there with a tool or opens the C menu means the gate
local SHEET = "models/agp/gates/agp_tollan_concept_face.mdl";
local function gateOf(e)
	if (not IsValid(e) or e:GetModel() != SHEET) then return end
	local g = e:GetParent();
	return IsValid(g) and g:GetClass() == "stargate_tollan" and g or nil;
end
hook.Add("CanTool","AGP.TollanSheet",function(p,t,mode)
	local g = istable(t) and gateOf(t.Entity);
	if (not g) then return end
	t.Entity = g;
	if (SERVER and StarGate.Hook.CanTool and StarGate.Hook.CanTool(p,t,mode) == false) then return false end -- (a protected gate stays protected)
end);
if (CLIENT and properties and properties.GetHovered) then
	properties.AGPHovered = properties.AGPHovered or properties.GetHovered;
	function properties.GetHovered(...)
		local e,t = properties.AGPHovered(...);
		return gateOf(e) or e,t;
	end
end
