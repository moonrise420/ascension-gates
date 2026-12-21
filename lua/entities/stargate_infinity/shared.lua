ENT.Type = "anim"
ENT.Base = "stargate_base"
ENT.PrintName = "Stargate (Infinity)"
ENT.Author = "aVoN, Madman07, Llapp, Rafael De Jongh, AlexALX"
ENT.Category = "Ascension Gates: Gates and Rings"

list.Set("CAP.Entity", ENT.PrintName, ENT);
ENT.WireDebugName = "Stargate Infinity"

ENT.IsNewSlowDial = true; // this gate use new slow dial (with chevron lock on symbol)

ENT.EventHorizonData = {
	OpeningDelay = 1.5,
	OpenTime = 2.2,
	NNFix = 1,
	Type = "infinity"
}

StarGate.RegisterEventHorizon("infinity",{
	ID=2,
	Name=SGLanguage.GetMessage("stargate_c_tool_21_infinity"),
	Material="CoS/stargate/effect_02.vmt",
	UnstableMaterial="",
	LightColor={
		r = Vector(20,40),
		g = Vector(60,80),
		b = Vector(150,230),
		sync = false, -- sync random (for white), will be used only first value from this table (r)
	},
	Color=Color(255,255,255),
})

-- AGP: our own HD version of the Infinity horizon (the drawn swirl), an extra type to choose;
-- texture built by a build script
StarGate.RegisterEventHorizon("infinity_hd",{
	ID=12,
	Name=(SGLanguage and SGLanguage.ValidMessage and SGLanguage.ValidMessage("stargate_c_tool_21_infinity_hd")) and SGLanguage.GetMessage("stargate_c_tool_21_infinity_hd") or "Infinity HD",
	Material="agp/horizon/infinity_hd.vmt",
	UnstableMaterial="",
	LightColor={
		r = Vector(20,40),
		g = Vector(60,80),
		b = Vector(150,230),
		sync = false, -- sync random (for white), will be used only first value from this table (r)
	},
	Color=Color(255,255,255),
})

ENT.DialSlowDelay = 2.0

ENT.StargateRingRotate = true
ENT.StargateHasSGCType = true
ENT.StargateTwoPoO = true
ENT.AGPPoOGlyphs = true -- AGP: the SG-1 ring, so the extra points of origin can be shown (stargate_base/init.lua)
ENT.StargateHas9ChevSpecial = true

function ENT:GetRingAng()
	if not IsValid(self.EntRing) then self.EntRing=self:GetNWEntity("EntRing") if not IsValid(self.EntRing) then return end end   -- Use this trick beacause NWVars hooks not works yet...
	local angle = tonumber(math.NormalizeAngle(self.EntRing:GetLocalAngles().r));
	return (angle<0) and angle+360 or angle
end