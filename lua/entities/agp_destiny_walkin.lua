--[[
	Destiny, walk-in - spawn entry (Ascension Gates) Spawns the
	Destiny (sg_vehicle_destiny, the same ship and code as the plain one) with a walkable inside: the gate room, corridor,
	bridge and observation deck (lua/autorun/agp_destiny_walkin.lua). Walk in through its Stargate; fly it from the bridge
	chair. This entry only makes that ship; it never exists itself.
]]
ENT.Type = "anim"
ENT.Base = "base_anim"
ENT.Spawnable = false -- in our spawn tab
ENT.PrintName = "Destiny 2.0"
if (SGLanguage ~= nil and SGLanguage.GetMessage ~= nil) then ENT.PrintName = SGLanguage.GetMessage("ent_ship_destiny_walk") end
ENT.Author = "Ascension Gates"
ENT.Category = "Ships"
if (SGLanguage ~= nil and SGLanguage.GetMessage ~= nil) then ENT.Category = SGLanguage.GetMessage("cat_capital_ship") end
-- (the author's wish): shown as plain "Destiny" in Bigger Motherships (menu.lua AGP_CLASS_GROUP). The list is keyed by
-- name, and the flyable Destiny (sg_vehicle_destiny, Fleet) is "Destiny" too: under the same key one would overwrite
-- the other. Every reader of the list (spawn menu, cap_spawnsent, admin/disabled settings) goes by ent.ClassName, so this
-- entry is keyed by its class name.
list.Set("CAP.Entity", "agp_destiny_walkin", ENT)

if SERVER then
	AddCSLuaFile()

	function ENT:SpawnFunction(ply, tr)
		local st = scripted_ents.GetStored("sg_vehicle_destiny")
		local e = st and st.t.SpawnFunction and st.t:SpawnFunction(ply, tr)
		if (not IsValid(e)) then return end
		if (e.CPPISetOwner and IsValid(ply)) then e:CPPISetOwner(ply) end
		e.Owner = ply
		e:AGPMakeWalkIn(ply)
		return e
	end

	-- made some other way (not from the spawn menu): a walk-in Destiny in its place
	function ENT:Initialize()
		local e = ents.Create("sg_vehicle_destiny")
		if (IsValid(e)) then
			e:SetPos(self:GetPos()); e:SetAngles(self:GetAngles())
			e:Spawn(); e:Activate()
			e:AGPMakeWalkIn()
		end
		self:Remove()
	end
end
