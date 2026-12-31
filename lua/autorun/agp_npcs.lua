--[[







]]
local P2 = "models/player/agp_cap/"      -- CAP's SG soldier in our cloth

local ALLY = { citizentype = "4" }                                  -- CT_UNIQUE: keeps our model

-- a group's models: CAP's soldier in the group's cloth, and the same with a woman's head (three faces)
local function soldiers(key)
	local t = { P2 .. "cap_soldier_" .. key .. ".mdl" }
	for i = 1, 3 do t[#t + 1] = P2 .. "cap_soldier_" .. key .. "_f" .. i .. ".mdl" end
	return t
end

-- key, name, class, models, weapon, health, keyvalues, skins (a random one of 0 .. skins-1; Atlantis: the flag)
AGP_NPCS = {
	{ "agp_npc_sg", "SG Team", "npc_citizen", soldiers("sg"), "fnp90", 100, ALLY, 1 },
	{ "agp_npc_sgc", "SGC Personnel", "npc_citizen", soldiers("sgc"), "fnp90", 100, ALLY, 1 },
	{ "agp_npc_atl", "Atlantis Expedition", "npc_citizen", soldiers("atl"), "fnp90", 100, ALLY, 2 },
	{ "agp_npc_dst", "Destiny Crew", "npc_citizen", soldiers("dst"), "fnp90", 100, ALLY, 1 },
}

-- where an NPC's shot leaves its weapon: CAP's energy weapons started it at the NPC's eyes (the shooter's view for a
-- player), so a Jaffa's staff blast came out of his head, a staff length behind the staff's head. An NPC firing
-- points its weapon at the target: the muzzle is the right hand plus the weapon's reach along the aim (staff ~50,
-- Wraith stunner ~20, Zat ~8), never through a wall in front of it.
if (SERVER) then
	AGP = AGP or {}
	function AGP.NPCMuzzle(npc, reach, weapon)
		local b = npc:LookupBone("ValveBiped.Bip01_R_Hand")
		local hand = b and npc:GetBonePosition(b)
		if (not hand) then return npc:GetShootPos() end
		local aim = npc:GetAimVector()
		local tr = util.TraceLine({ start = hand, endpos = hand + aim * reach, filter = { npc, weapon }, mask = MASK_SHOT })
		return tr.Hit and (tr.HitPos - aim * 2) or tr.HitPos
	end
end

if (StarGate and StarGate.CheckModule and not StarGate.CheckModule("npc")) then return end

for _, n in ipairs(AGP_NPCS) do
	list.Set("CAP.NPC", n[1], {
		Name = n[2], Class = n[3], Model = n[4], Weapons = { n[5] }, KeyValues = n[7],
		Category = "NPCs", Author = "Ascension Gates",
	})
end

if (CLIENT) then return end

-- three sides like in the series: the Tau'ri, the Goa'uld with their Jaffa and guards, and the Wraith, who are
-- everyone's enemy. (Underneath the Goa'uld's people and the Wraith are all Combine soldiers, which would make them
-- allies: each pair of our NPCs is told whom to like and whom to hate.)
local SIDE = {
	agp_npc_sg = "tauri", agp_npc_sgc = "tauri", agp_npc_atl = "tauri", agp_npc_dst = "tauri",
	agp_npc_jaf = "goauld", agp_npc_srp = "goauld", agp_npc_hor = "goauld", agp_npc_gou = "goauld",
	agp_npc_wra = "wraith",
}
AGP_NPC_SIDE = SIDE

-- does this one carry a symbiote? "host" (a player or an NPC somebody has made a host, a player with a larva), "npc" (a Goa'uld of
-- the spawn menu), "jaffa" (one who lives by it) or nil
local LOOKS = { ["models/viktork/player/anubis.mdl"] = true }
function AGP.HasSymbiote(e)
	if (not IsValid(e)) then return end
	if (e.AGPGoauldHost or e:IsPlayer() and e:HasWeapon("goauld_larva")) then return "host" end
	if (not e:IsNPC()) then return end
	if (e.AGPNPC == "agp_npc_gou" or not e.AGPNPC and LOOKS[string.lower(e:GetModel() or "")]) then return "npc" end
	if (SIDE[e.AGPNPC] == "goauld") then return "jaffa" end
end

local function relate(a, b)
	local sa, sb = SIDE[a.AGPNPC], SIDE[b.AGPNPC]
	if (not sa or not sb) then return end
	local d = (sa == sb) and D_LI or D_HT
	a:AddEntityRelationship(b, d, 90)
	b:AddEntityRelationship(a, d, 90)
end

-- after the spawn: health, a skin (team number, uniform colour, department), and where it came from (agp_npc_voices)
hook.Add("PlayerSpawnedNPC", "AGP.OurNPCs", function(ply, npc)
	if (not IsValid(npc)) then return end
	local mdl = string.lower(npc:GetModel() or "")
	if (mdl:sub(1, #P2) ~= P2) then return end
	for _, n in ipairs(AGP_NPCS) do
		if (table.HasValue(n[4], mdl)) then
			npc.AGPNPC = n[1]
			npc:SetMaxHealth(n[6]); npc:SetHealth(n[6])
			if (n[8] > 1) then npc:SetSkin(math.random(0, n[8] - 1)) end
			for _, o in ipairs(ents.FindByClass("npc_*")) do
				if (o ~= npc and IsValid(o) and o.AGPNPC) then relate(npc, o) end
			end
			return
		end
	end
end)
