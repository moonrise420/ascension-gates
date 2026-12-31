-- the foot of the Gadmeer ship's wall of fire: pale flames roll outwards along the ground, to both sides of the curtain; dark smoke rises behind them
function EFFECT:Init(d)
	local at, out = d:GetOrigin(), d:GetNormal()
	local em = ParticleEmitter(at)
	if (not em) then return end
	out.z = 0
	if (out:LengthSqr() < 0.01) then out = Angle(0, math.random(0, 360), 0):Forward() end
	out:Normalize()
	local along = Vector(-out.y, out.x, 0)
	for i = 1, 4 do
		local smoke = i == 4
		local dir = out * (i % 2 == 0 and -1 or 1)
		local p = em:Add(smoke and "particle/particle_smokegrenade" or "particles/flamelet" .. math.random(1, 5), at + along * math.Rand(-70, 70) + dir * math.Rand(20, 90) + Vector(0, 0, math.Rand(10, 50)))
		if (p) then
			p:SetVelocity(dir * math.random(260, 520) + along * math.Rand(-80, 80) + Vector(0, 0, smoke and math.random(180, 320) or math.random(10, 90)))
			p:SetAirResistance(smoke and 40 or 120)
			p:SetGravity(Vector(0, 0, smoke and 60 or 140))      -- (the rolled flame lifts at its end)
			p:SetDieTime(smoke and math.Rand(1.6, 2.6) or math.Rand(0.6, 1.1))
			p:SetStartAlpha(smoke and 110 or 235)
			p:SetEndAlpha(0)
			p:SetStartSize(math.random(90, 150))
			p:SetEndSize(math.random(220, 380))
			p:SetRoll(math.Rand(0, 6))
			p:SetRollDelta(math.Rand(-1.4, 1.4))
			if (smoke) then p:SetColor(58, 46, 38) else p:SetColor(255, 232, 190) end
		end
	end
	em:Finish()
end
function EFFECT:Think() return false end
function EFFECT:Render() end
