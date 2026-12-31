local matRefraction	= Material("refract_ring")
matRefraction:SetInt("$noclull", 1)

function EFFECT:Init(data)
	self.Ent = data:GetEntity();
	self.Scale = 10;
	if(not IsValid(self.Ent)) then return end   -- (too far away: this game does not know it)

	local b = self.Ent:GetAttachment(self.Ent:LookupAttachment("Front"))
	if(not (b and b.Pos)) then return end

	self.StartPos = b.Pos;
	 self.Init_ 	= CurTime()
	 self.Time 	= self.Init_
	 self.Relative	= 0

end

function EFFECT:Think()
	if(not self.Init_) then return false end
	self.Time = CurTime()
	self.Relative = self.Time-self.Init_
end

function EFFECT:Render()
	if (AGP and AGP.SkyView) then return end   -- (not once more in the map's 3D sky)
	if self.Relative and self.Relative < 24 then -- Mostly TetaBonitas
		local eye = EyePos()
		local Distance = eye:Distance(self.StartPos)
		local Pos = self.StartPos+(eye-self.StartPos):GetNormal()*math.sin(self.Relative/2)*1.1*Distance
		matRefraction:SetFloat( "$refractamount", math.sin(self.Relative/2)*0.2)

		render.SetMaterial(matRefraction)
		render.UpdateRefractTexture()
		AGP.NoFog(function() render.DrawSprite(Pos, self.Relative*1000*self.Scale, self.Relative*1000*self.Scale) end)
	end
end
