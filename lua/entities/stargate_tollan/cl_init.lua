include("shared.lua");
ENT.ChevronColor = Color(30,135,180);
if (SGLanguage!=nil and SGLanguage.GetMessage!=nil) then
ENT.Category = SGLanguage.GetMessage("stargate_category");
ENT.PrintName = SGLanguage.GetMessage("stargate_tollan");
end

ENT.LightPositions = {
	Vector(4.0449, 72.9496, 86.4997),
	Vector(4.0425, 111.3255, 19.6062),
	Vector(4.0450, 96.8318, -55.8982),
	Vector(4.0448, -97.6934, -56.3638),
	Vector(4.0449, -111.6171, 19.7085),
	Vector(4.0439, -72.7159, 86.5669),
	Vector(4.0449, -0.1033, 113.0031),
	Vector(4.0450, 38.3674, -105.9060),
	Vector(4.0450, -38.3754, -105.8053),
}
ENT.SpritePositions = {
	Vector(4.0449, 72.9496, 86.4997),
	Vector(4.0425, 111.3255, 19.6062),
	Vector(4.0450, 96.8318, -55.8982),
	Vector(4.0448, -97.6934, -56.3638),
	Vector(4.0449, -111.6171, 19.7085),
	Vector(4.0439, -72.7159, 86.5669),
	Vector(4.0449, -0.1033, 113.0031),
	Vector(4.0450, 38.3674, -105.9060),
	Vector(4.0450, -38.3754, -105.8053),
}

-- AGP: the sketched gate's bars glow at places of their own
local BAR_X, BAR_R, BARS = 4.6, 121.4;
local drawFace;
function ENT:Think()
	local f = Entity(self:GetNWInt("AGPFaceIndex",0));
	if (IsValid(f) and f:GetParent() == self and f.RenderOverride ~= drawFace) then f.RenderOverride = drawFace end
	if (self.LightPositions ~= BARS and self:GetNWBool("AGPConceptGate",false)) then
		if (not BARS) then
			BARS = {};
			for i,deg in ipairs({40,80,120,240,280,320,0,160,200}) do BARS[i] = Vector(BAR_X,BAR_R*math.sin(math.rad(deg)),BAR_R*math.cos(math.rad(deg))) end
		end
		self.LightPositions, self.SpritePositions = BARS, BARS;
	end
	return baseclass.Get("stargate_base").Think(self);
end

-- The steel sheet melts from the middle into the ring and flows back out of it, with a soft edge that runs a little unevenly.
-- The stencil buffer parts the opening into bands round that edge, and the same sheet is drawn into each with a strength of its own.
local FADE, SHEET, SOFT, BANDS = 1, 103, 46, 18; -- (seconds as in init.lua; the sheet's radius; how wide the edge is, in how many steps)
local TURN = {}; for i=0,96 do TURN[i] = {math.sin(i/48*math.pi),math.cos(i/48*math.pi),i/48*math.pi} end
local clear = Material("color");
local function hole(m,x,r,time)
	local wide = math.min(1,r/45)*3.2;
	local function at(i)
		local t = TURN[i];
		local d = r+wide*(math.sin(t[3]*5+time*3.1)+0.7*math.sin(t[3]*9-time*4.3)+0.45*math.sin(t[3]*16+time*5.7));
		return Vector(x,t[1]*d,t[2]*d);
	end
	cam.PushModelMatrix(m);
	mesh.Begin(MATERIAL_TRIANGLES,192);
	local mid,was = Vector(x,0,0),at(0);
	for i=1,96 do
		local new = i == 96 and at(0) or at(i);
		for _,v in ipairs({mid,was,new,mid,new,was}) do mesh.Position(v); mesh.Color(255,255,255,255); mesh.AdvanceVertex() end
		was = new;
	end
	mesh.End();
	cam.PopModelMatrix();
end
drawFace = function(f)
	local way = f:GetNWInt("AGPWay",0);
	local there = way == 0 and 1 or math.Clamp(f:GetNWFloat("AGPWas",0)+way*(CurTime()-f:GetNWFloat("AGPSince",0))/FADE,0,1);
	if (there >= 1) then f:DrawModel() return end
	if (there <= 0) then return end
	local gone = 1-there;
	gone = gone*gone*(3-2*gone);
	local m = f:GetWorldTransformMatrix();
	local x = (EyePos()-f:GetPos()):Dot(f:GetForward()) > 0 and 0.6 or -0.6; -- (the sheet's face on the eye's side)
	local edge = -SOFT/2-6+gone*(SHEET+SOFT+12);
	local time = CurTime();
	render.SetStencilWriteMask(255); render.SetStencilTestMask(255);
	render.ClearStencil();
	render.SetStencilEnable(true);
	render.SetStencilCompareFunction(STENCIL_ALWAYS);
	render.SetStencilPassOperation(STENCIL_REPLACE); render.SetStencilFailOperation(STENCIL_KEEP); render.SetStencilZFailOperation(STENCIL_REPLACE);
	render.OverrideColorWriteEnable(true,false); render.OverrideDepthEnable(true,false);
	render.SetMaterial(clear);
	-- from the outermost hole to the innermost: 0 = whole steel, BANDS = nothing left
	for i=1,BANDS do
		local r = edge+SOFT*(0.5-(i-0.5)/BANDS);
		if (r <= 0) then break end
		render.SetStencilReferenceValue(i);
		hole(m,x,r,time);
	end
	render.OverrideDepthEnable(false,false); render.OverrideColorWriteEnable(false,false);
	render.SetStencilCompareFunction(STENCIL_EQUAL);
	render.SetStencilPassOperation(STENCIL_KEEP); render.SetStencilZFailOperation(STENCIL_KEEP);
	for i=0,BANDS-1 do
		local a = 1-i/BANDS;
		render.SetStencilReferenceValue(i);
		render.SetBlend(a*a*(3-2*a));
		f:DrawModel();
	end
	render.SetBlend(1);
	render.SetStencilEnable(false);
end

function ENT:Draw()
	self.Entity:DrawModel();
	if(not self.ChevronColor) then return end;
	render.SetMaterial(self.ChevronSprite);
	local col = Color(self.ChevronColor.r,self.ChevronColor.g,self.ChevronColor.b,100); -- Decent please -> Less alpha
	for i=1,9 do
		if(self.Entity:GetNetworkedBool("chevron"..i,false)) then
			local endpos = self.Entity:LocalToWorld(self.SpritePositions[i]);
			if StarGate.LOSVector(EyePos(), endpos, LocalPlayer(), 5) then
				render.DrawSprite(endpos,24,24,col);
			end
		end
	end
end