--[[
	Pyramid of Ra with the Abydos gate - Ascension Gates' own code: a spawn-menu entry only. It spawns the Pyramid of Ra
	(agp_ra_pyramid) with the Abydos ramp, the Movie gate with the Abydos symbols and the Movie DHD in its gate room. They
	are welded to the pyramid (a copy takes them along) and go with it. Nothing of this class ever stands in the world.
]]
ENT.Type = "anim"
ENT.Base = "base_anim"
ENT.PrintName = "Pyramid of Ra + Gate"
ENT.Author = "Ascension Gates; CAP's Movie gate (aVoN, Madman07, Llapp, Rafael De Jongh, AlexALX)"
ENT.Category = "Ascension Gates"
if (SGLanguage ~= nil and SGLanguage.GetMessage ~= nil) then
	ENT.PrintName = SGLanguage.GetMessage("ent_ra_pyramid_abydos")
	ENT.Category = SGLanguage.GetMessage("entity_main_cat")
end
ENT.Spawnable = false
ENT.AdminSpawnable = false
list.Set("CAP.Entity", ENT.PrintName, ENT)

if CLIENT then return end
if (StarGate == nil or StarGate.CheckModule == nil or not StarGate.CheckModule("base")) then return end
AddCSLuaFile()

local RAMP = "models/agp/gates/agp_sun_dais.mdl"
local RAMP_AT = Vector(-300, 0, 216)   -- in the pyramid's gate room (its floor is at 216, the back wall at -500)
local GATE_AT = Vector(-380, 0, 216)   -- without the ramp
local TINT = Color(125, 88, 60)
local DHD_AT, DHD_YAW = Vector(-65, -165, 216), 0   -- (beside the foot of the ramp's steps)

local function own(e, p)
	if (CPPI and IsValid(p) and e.CPPISetOwner) then e:CPPISetOwner(p) end
end

local function hit(e, at)
	return { Hit = true, HitPos = at, HitNormal = Vector(0, 0, 1), Entity = e, HitNonWorld = true, StartPos = at + Vector(0, 0, 64), Normal = Vector(0, 0, -1) }
end

function ENT:SpawnFunction(p, t)
	local pyr = scripted_ents.Get("agp_ra_pyramid")
	if (not (pyr and pyr.SpawnFunction and t.Hit)) then return end
	if (StarGate.NotSpawnable and StarGate.NotSpawnable("agp_ra_pyramid", p)) then return end   -- a server that blocks the pyramid blocks this too
	local e = pyr:SpawnFunction(p, t, "agp_ra_pyramid")
	if (not IsValid(e)) then return end
	if (StarGate.SpawnClear) then StarGate.SpawnClear(p, e) end   -- (before the rest stands in it: afterwards it is not moved any more)
	local parts = {}

	local r
	if (util.IsValidModel(RAMP)) then
		r = ents.Create("ramp")
		if (IsValid(r)) then
			r:SetModel(RAMP)
			r:SetPos(e:LocalToWorld(RAMP_AT))
			r:SetAngles(e:GetAngles())
			r:Spawn()
			r:Activate()
			r:SetColor(TINT)
			duplicator.StoreEntityModifier(r, "colour", { Color = TINT })   -- (the engine lights it like the open air: this is the light of the fire bowls)
			parts[#parts + 1] = r
		end
	end

	local film = scripted_ents.Get("agp_film_gate_abydos")
	local g = film and film.SpawnFunction and film:SpawnFunction(p, IsValid(r) and hit(r, r:GetPos()) or hit(e, e:LocalToWorld(GATE_AT)))   -- (nil: blocked on this server)
	if (IsValid(g)) then
		if (not IsValid(r)) then g:SetAngles(e:GetAngles()) end
		if (StarGate.RandomGateName) then StarGate.RandomGateName(nil, g, nil, true, 1) end   -- an address: ready to dial
		g:SetGateName("Abydos")
		g:TriggerInput("Chevron Light", 1)   -- (in the dim room its chevrons glow when they lock; the gate's menu switches it off)
		parts[#parts + 1] = g
	end

	local dhd = scripted_ents.Get("dhd_movie")
	if (dhd and dhd.SpawnFunction and not (StarGate.NotSpawnable and StarGate.NotSpawnable("dhd_movie", p))) then
		local at = e:LocalToWorld(DHD_AT)
		local d = dhd:SpawnFunction(p, hit(e, at), "dhd_movie")
		if (IsValid(d)) then
			d:SetAngles(e:LocalToWorldAngles(Angle(15, DHD_YAW, 0)))
			parts[#parts + 1] = d
		end
	end

	for _, x in ipairs(parts) do
		own(x, p)
		local ph = x:GetPhysicsObject()
		if (IsValid(ph)) then ph:EnableMotion(false) end
		constraint.Weld(e, x, 0, 0, 0, true)
		e:AGPTakeAlong(x)
	end
	-- (unfrozen, the ramp, the gate in it and the DHD rubbed against each other)
	for i = 1, #parts do for k = i + 1, #parts do constraint.NoCollide(parts[i], parts[k], 0, 0) end end
	return e
end

function ENT:Initialize() self:Remove() end   -- never meant to exist on its own
