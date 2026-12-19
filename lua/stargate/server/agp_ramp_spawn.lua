--[[
	Ascension Gates: the ramps of the three ramp tools from the spawn menu (Ascension Gates > StarGates and Rings, under
	"Ramps", lua/stargate/client/menu.lua). A click spawns the ramp where the player looks, as its tool does with that
	model: the same class, place and angle, the same limits, welding, undo and cleanup - so gates, DHDs and rings snap
	onto it as onto a ramp from the tool.
]]
if (StarGate == nil or StarGate.CheckModule == nil or not StarGate.CheckModule("extra")) then return end

-- which tool a model belongs to (an animated ramp before the same model without animation, as the menu lists it)
local function RampTool(mdl)
	local R = StarGate.Ramps or {}
	if (R.Anim and R.Anim[mdl]) then return "anim_ramps", R.Anim[mdl] end
	if (R.NonAnim and R.NonAnim[mdl]) then return "non_anim_ramps", R.NonAnim[mdl] end
	if (R.Ring and R.Ring[mdl]) then return "ring_ramps", R.Ring[mdl] end
end

local function Notify(p, key)
	p:SendLua("GAMEMODE:AddNotify(SGLanguage.GetMessage(\"" .. key .. "\"), NOTIFY_ERROR, 5); surface.PlaySound( \"buttons/button2.wav\" )")
end

-- the anim_ramps tool's MakeEntity: its own class, set at the aim point + the model's offset, turned to the player
local function SpawnAnim(p, t, mdl, data)
	local max = GetConVar("sbox_maxanim_ramps")
	if (max and p:GetCount("CAP_anim_ramps") >= max:GetInt()) then Notify(p, "stool_ramp_anim_limit") return end
	local ang = p:GetAimVector():Angle(); ang.p = 0; ang.r = 0; ang.y = (ang.y + 180) % 360
	if (data[3]) then ang = ang + data[3] end
	local e = ents.Create(data[1] or StarGate.Ramps.AnimDefault[2])
	if (not IsValid(e)) then return end
	e:SetAngles(ang)
	e:SetPos(t.HitPos + (data[2] or Vector(0, 0, 0)))
	e:SetVar("Owner", p)
	e:SetModel(mdl)
	e:Spawn()
	p:AddCount("CAP_anim_ramps", e)
	return e
end

-- the non_anim_ramps / ring_ramps tools: a "ramp" with the model, lying on the surface that was hit, turned to the
-- player (stargate_base_tool's SetPositionAndAngles)
local function SpawnStatic(p, t, mdl, data)
	local spawner = StarGate.TOOL and StarGate.TOOL.Entities and StarGate.TOOL.Entities.ramp
	if (not spawner or not spawner.func) then return end
	if (IsValid(t.Entity) and t.Entity:GetClass() == "ramp") then return end -- the tools do nothing on a ramp
	local e = spawner.func(p, Angle(), t.HitPos, mdl) -- the limit, the model, the count
	if (not IsValid(e)) then return end
	if (e:GetModel() ~= mdl) then e:SetModel(mdl) end
	local ang = t.HitNormal:Angle()
	ang.p = (ang.p + 90) % 360
	if (data[2]) then ang = ang + data[2] end
	if (math.abs(t.HitNormal:Dot(Vector(0, 0, 1))) >= 1 / math.sqrt(2)) then
		ang:RotateAroundAxis(t.HitNormal, p:GetAimVector():Angle().y + 180)
	end
	e:SetAngles(ang)
	e:SetPos(t.HitPos - t.HitNormal * e:OBBMins().z)
	if (data[1]) then e:SetPos(e:LocalToWorld(data[1])) end
	if (DoPropSpawnedEffect) then DoPropSpawnedEffect(e) end
	return e
end

concommand.Add("agp_spawn_ramp", function(p, _, args)
	if (not IsValid(p)) then return end
	local mdl = tostring(args[1] or ""):lower():gsub("\\", "/")
	local mode, data = RampTool(mdl)
	if (not mode or not util.IsValidModel(mdl)) then return end
	if (StarGate_Group and StarGate_Group.Error == true) then StarGate_Group.ShowError(p) return
	elseif (StarGate_Group == nil or StarGate_Group.Error == nil) then
		Msg("Ascension Gates - Unknown Error\n")
		Notify(p, "agp_unknown_error")
		return
	end
	if (StarGate.CFG and StarGate.CFG:Get("cap_disabled_tool", mode, false)) then return end
	if (StarGate.NotSpawnable(mode, p, "tool")) then return end
	local t = util.TraceLine(util.GetPlayerTrace(p, p:GetAimVector()))
	if (not t.Hit or (IsValid(t.Entity) and t.Entity:IsPlayer())) then return end
	-- the server's tool rules (prop protection, tools allowed on an entity)
	local ok, allowed = pcall(hook.Run, "CanTool", p, t, mode)
	if (ok and allowed == false) then return end
	local e
	if (mode == "anim_ramps") then e = SpawnAnim(p, t, mdl, data) else e = SpawnStatic(p, t, mdl, data) end
	if (not IsValid(e)) then return end
	if (e.CPPISetOwner) then e:CPPISetOwner(p) end
	-- as the tools: welded to what was hit (their "autoweld", on by default), on the map frozen
	local c
	if (p:GetInfoNum(mode .. "_autoweld", 1) ~= 0 and IsValid(t.Entity)) then
		c = constraint.Weld(e, t.Entity, 0, 0, 0, true)
		t.Entity:DeleteOnRemove(e)
	else
		local phys = e:GetPhysicsObject()
		if (IsValid(phys)) then phys:EnableMotion(false) end
	end
	local class = (mode == "anim_ramps") and "anim_ramps" or "ramp"
	undo.Create(class)
	undo.AddEntity(e)
	if (IsValid(c)) then undo.AddEntity(c) end
	undo.SetPlayer(p)
	undo.Finish()
	p:AddCleanup(class, e)
	if (IsValid(c)) then p:AddCleanup(class, c) end
end)
