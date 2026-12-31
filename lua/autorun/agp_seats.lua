-- Ascension Gates: Goa'uld seats in the spawn menu (Vehicles tab). Real prisoner-pod vehicles, so the Wire Pod
-- Controller and the Wire Adv. Pod Controller can link them like any GMod seat. The same models are the pilot seat
-- and the throne of the Ha'tak (agp_hatak). Models from Sketchfab, see CREDITS.md.
local function HandleSitAnimation(vehicle, ply) return ply:SelectWeightedSequence(ACT_HL2MP_SIT) end

local SEATS = {
	agp_seat_pharaoh = { "Goa'uld Pilot Chair", "models/agp/hatak/props/pilot_chair.mdl", "agp_seat_pilot" },
	agp_seat_throne = { "Goa'uld Throne", "models/agp/hatak/props/throne.mdl", "agp_seat_throne" },
}
for id, v in pairs(SEATS) do
	list.Set("Vehicles", id, {
		Name = v[1],
		Model = v[2],
		Class = "prop_vehicle_prisoner_pod",
		Category = "Ascension Gates",
		Author = "Ascension Gates",
		Information = "Goa'uld seat (links to a Wire pod controller)",
		KeyValues = { vehiclescript = "scripts/vehicles/prisoner_pod.txt", limitview = "0" },
		Members = { HandleAnimation = HandleSitAnimation },
	})
end
if CLIENT then
	-- the names in the player's language, before the spawn menu is built
	hook.Add("OnGamemodeLoaded", "AGP.SeatNames", function()
		for id, v in pairs(SEATS) do
			local t = list.GetForEdit("Vehicles")[id]
			if t and AGP and AGP.L then t.Name = AGP.L(v[3], v[1]) end
		end
	end)
end
