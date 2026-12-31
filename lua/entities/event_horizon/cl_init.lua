include("shared.lua");
include("modules/bullets.lua");
include("modules/agp_ride.lua");
include("modules/agp_traveller.lua");
include("modules/collision.lua");

ENT.RenderGroup = RENDERGROUP_BOTH -- This FUCKING THING avoids the clipping bug I have had for ages since stargate BETA 1.0. DAMN!
if (SGLanguage and SGLanguage.GetMessage) then
	ENT.PrintName = SGLanguage.GetMessage("event_horizon");
	language.Add("event_horizon",SGLanguage.GetMessage("event_horizon"))
end

if(file.Exists("materials/VGUI/weapons/event_horizon_killicon.vmt","GAME")) then
	killicon.Add("event_horizon","VGUI/weapons/event_horizon_killicon",Color(255,255,255));
end

function ENT:Initialize()
	net.Receive("supergate_sounds"..self:EntIndex(),function(len)
		local SndPath = "sound/"..net.ReadString()

		local ent = self
		sound.PlayFile(SndPath,"3d mono",function(snd,ercode,erstr)
			-- AGP: the file loads a moment later - the horizon can be gone by then (its Supergate removed while closing:
			-- "Tried to use a NULL entity")
			if(IsValid(snd) and not IsValid(ent)) then snd:Stop() return end
			if(IsValid(snd)) then
				snd:Set3DFadeDistance(10000,33000)
				snd:SetPos(ent:GetPos())
				snd:SetVolume(2.5)
				snd:Set3DEnabled(true)
				snd:Play()
			end
		end)
	end)
end

--################# Think @aVoN
function ENT:Think()
	if (self.AGPKawoosh) then self:AGPKawooshThink() end
	--###### Update the clientside self.Target (Necessary for the ENT:GetTeleportedVector function, if used clientside)
	self.Target = self.Entity:GetNWEntity("Target",self.Entity);
	--###### Clientside lights, yeah! Can be toggled by clients this causes much less lag when deactivated. Method below is from Catdaemon's harvester
	if(not StarGate.VisualsMisc("cl_stargate_dynlights")) then return end;
	if(not self.Entity:GetNWBool("activate_lights",false)) then return end;
	self.Brightness = math.Clamp((self.Brightness or 0) + FrameTime()*10,0,1); -- Make the light fade in!
	if((self.NextLight or 0) < CurTime()) then -- Fixes a crashing bug, which spawns more and more lights all over the time until the clientside "overflowed blubb" message appears
		self.NextLight = CurTime()+0.001;
		local dlight = DynamicLight(self:EntIndex());
		if(dlight) then
			dlight.Pos = self.Entity:GetPos()+self.Entity:GetForward()*50;
			if (self.Entity:GetNWBool("LightCustom",false)) then
				local col = self.Entity:GetColor() --GetNWVector("LightColor")
				dlight.r = col.r*0.3
				dlight.g = col.g*0.3
				dlight.b = col.b*0.3
			elseif (self.Entity:GetNWBool("LightSync",false)) then
				local r = self.Entity:GetNWVector("LightColR")
				local rand = math.random(r[1],r[2]);
				dlight.r = rand;
				dlight.g = rand;
				dlight.b = rand;
			else
				local r,g,b = self.Entity:GetNWVector("LightColR"),self.Entity:GetNWVector("LightColG"),self.Entity:GetNWVector("LightColB")
				dlight.r = math.random(r[1],r[2]);
				dlight.g = math.random(g[1],g[2]);
				dlight.b = math.random(b[1],b[2]);
			end
			dlight.Brightness = self.Brightness;
			dlight.Decay = math.random(300,350);
			dlight.Size = math.random(700,750);
			dlight.DieTime = CurTime()+1;
		end
	end
end

--################# Draw (for the EH being translucent from behind) @aVoN
--################# HD event horizons (AGP): a client setting; on = each gate's standard horizon is drawn with its HD twin
-- (only on this player's screen; the gate's horizon type, kawoosh, light and sounds stay as they are)
local cvHD = CreateClientConVar("cl_stargate_eh_hd", "1", true, false, "Ascension Gates: draw the HD version of each gate's standard event horizon (1) or the standard one (0)", 0, 1)
local HD_OF = { new_sg1 = "sg1_hd", old_sg1 = "sg1_classic_hd", new_sga = "sga_hd", atlantis = "atlantis_hd", infinity = "infinity_hd", universe = "universe_hd" }
local hdMats = {}
local function bare(s) return (string.lower(s or ""):gsub("%.vmt$", "")) end
local function HDMaterial(self)
	if (not cvHD:GetBool()) then return end
	local p = self:GetParent()
	if (not IsValid(p)) then return end
	local t = p:GetNWString("EventHorizonType", "")
	local hd = HD_OF[t]
	local types = StarGate.EventHorizonTypes or {}
	local d, hdd = types[t], hd and types[hd]
	if (not d or not hdd or not hdd.Material or hdd.Material == "") then return end
	-- only while it shows the standard look (an unstable horizon keeps its flicker material)
	if (bare(self:GetMaterial()) ~= bare(d.Material)) then return end
	local m = hdMats[hd]
	if (not m) then m = Material(bare(hdd.Material)); hdMats[hd] = m end
	if (m:IsError()) then return end
	return m
end
-- AGP: an HD horizon is 70 to 105 MB. Loaded the first time it showed, it froze the game for a quarter of a second
-- about a second after the gate opened (picture and sound stuttered there, once per gate type). It loads now as soon
-- as a gate of that type stands in this player's game, one per second: the pause comes with the spawn, not in the
-- middle of the kawoosh. (Test dialsmooth.)
local hdNextLoad = 0
hook.Add("Think", "AGP_EHHDPreload", function()
	if (CurTime() < hdNextLoad) then return end
	hdNextLoad = CurTime() + 1
	if (not cvHD:GetBool()) then return end
	local types = StarGate.EventHorizonTypes or {}
	for _, g in ipairs(ents.FindByClass("stargate_*")) do
		if (g.IsStargate) then
			local hd = HD_OF[g:GetNWString("EventHorizonType", "")]
			local hdd = hd and types[hd]
			if (hdd and not hdMats[hd] and hdd.Material and hdd.Material ~= "") then
				hdMats[hd] = Material(bare(hdd.Material))
				return
			end
		end
	end
end)

-- AGP: the order of what is drawn at the horizon while a kawoosh is out. The horizon, its white overlays, the ripple and the
-- vortex are see-through things in the same place, and the engine sorts such things by their middle: it was chance whether
-- the horizon was painted over the start of the vortex (the kawoosh then seemed to begin outside the ring), and whether
-- the white of the opening and the ripple showed. The horizon draws them all itself: a vortex on the far side first,
-- then what lies behind the horizon, the horizon, what lies before it, and last the vortex on the eye's side. (Test
-- kawooshorder.) dir: 1 = the vortex comes
-- out of the front, -1 = out of the back; reach: how far it gets, wide: how far from its middle line
function ENT:AGPAddKawoosh(emitter,dir,life,reach,wide)
	if (not emitter.SetNoDraw) then return end
	emitter:SetNoDraw(true);
	if (not self.AGPKawoosh) then
		self.AGPKawoosh = {};
		self.AGPBoundsWere = {self:GetRenderBounds()};
	end
	table.insert(self.AGPKawoosh,{em=emitter,dir=dir,die=CurTime()+life+0.3});
	-- the vortex must show with the ring itself out of sight
	-- (a box around the vortex, not a cube: the Supergate's would reach through the ground into the room of the map's sky)
	local mins,maxs = self:GetRenderBounds();
	local w = wide or reach;
	self:SetRenderBounds(
		Vector(math.min(mins.x,dir < 0 and -reach or -16),math.min(mins.y,-w),math.min(mins.z,-w)),
		Vector(math.max(maxs.x,dir > 0 and reach or 16),math.max(maxs.y,w),math.max(maxs.z,w))
	);
end
function ENT:AGPKawooshThink()
	for i=#self.AGPKawoosh,1,-1 do
		if (self.AGPKawoosh[i].die < CurTime()) then
			self.AGPKawoosh[i].em:Finish();
			table.remove(self.AGPKawoosh,i);
		end
	end
	if (#self.AGPKawoosh == 0) then
		self.AGPKawoosh = nil;
		if (self.AGPBoundsWere) then self:SetRenderBounds(self.AGPBoundsWere[1],self.AGPBoundsWere[2]) end
	end
end
function ENT:OnRemove()
	-- (the horizon gone in the middle of it: the vortex finishes by itself)
	for _,k in ipairs(self.AGPKawoosh or {}) do k.em:SetNoDraw(false); k.em:Finish() end
	self.AGPKawoosh = nil;
end
-- the picture of the map's 3D sky is being drawn (its camera stands in a small room of its own somewhere in the map)
local sky3d = false;
hook.Add("PreDrawTranslucentRenderables","AGP.HorizonSky",function(_,_,sky) sky3d = sky and true or false end);
hook.Add("PostDrawTranslucentRenderables","AGP.HorizonSky",function() sky3d = false end);
local skytr = {mask=MASK_OPAQUE,filter=function() return false end};
local blendWas = 1;
local function overlay(fx,before)
	fx.AGPTurn = true;
	fx.AGPBefore = before; -- (it lies between the eye and the horizon)
	fx:Render();
	if (IsValid(fx)) then fx.AGPTurn = nil end
	render.SetBlend(blendWas); -- (the overlay set its own strength: the horizon's again)
end
-- AGP: the Supergate's horizon is one picture stretched over 4472 units: from near it is blurred. Near the horizon a flat
-- disc of tiled layers is drawn a hair on the eye's side of it, and it shows the SAME horizon, only sharper:
--   water   our horizon's own colours by ring (deep blue rim, pale middle; measured on the picture) times a soft cloudy
--           water texture. It fades in over the picture and takes its place, with its blurred large glints.
--   swell   soft light, added in the ring's blue: the slow waves one sees on the dark rim.
--   glints  white comma glints, added (white on black: they stay white), 60 frames at 15 a second, in three sizes. Each
--           size fades in when its glints are about 9 pixels long and out again before they get blurred; the next finer
--           size is there by then. Towards the rim the glints fade out, as in the picture.
-- Far away nothing is drawn. Only the Supergate. An entity field AGPWaves = false switches it off.
-- (Textures, an offline preview and the pictures: - look_new.py holds the same tables.)
local WAVE_TILE = 950; -- units per repeat at scale 1
local WAVE_FPS,WAVE_FRAMES = 15,60; -- the glint texture's frames
local WAVE_BEHIND = 0.6; -- seen from behind the water is this much weaker: the horizon stays see-through
-- material, mesh, scale, turn (degrees), scroll u and v (repeats per second), first frame, strength,
-- fades in from .. to (the eye's distance in units), fades out from .. to (0 = stays)
local WAVE_LAYERS = {
	{"water1","water",1.056, 0, 0.0050,0.0027, 0,1, 700,330,  0,  0},
	{"swell1","swell",1.830,31,-0.0075,0.0110, 0,1, 700,300,  0,  0},
	{"glints1","glint",1.000, 0,0,0, 0,1,1400,700,420,230},
	{"glints2","glint",2.900,37,0,0,23,1, 640,330,150, 75},
	{"glints3","glint",8.410,71,0,0,41,1, 230,110,  0,  0},
};
local WAVE_FAR = 1400; -- (the largest "fades in from")
-- per mesh: radius share, then the colour there (red, green, blue, alpha)
local WAVE_RINGS = {
	-- the picture's own colour of each ring, divided by the water texture's mean (the middle capped a little below
	-- white: near by it must not be a plain white screen)
	water = {
		{0.00,209,224,250,255},
		{0.06,209,224,250,255},
		{0.12,209,224,250,255},
		{0.20,201,217,248,255},
		{0.30,167,188,240,255},
		{0.40,130,156,226,255},
		{0.50,100,120,201,255},
		{0.60, 70, 89,170,255},
		{0.70, 46, 61,136,255},
		{0.80, 30, 41,109,255},
		{0.88, 20, 30, 85,255},
		{0.94, 18, 22, 72,255},
		{1.00, 14, 17, 64,255},
		{1.007,14, 17, 64,255}, -- (out over the soft rim, see below)
		{1.015,14, 17, 64,140},
		{1.025,14, 17, 64,  0},
	},
	-- the colour of the added soft light
	swell = {
		{0.00, 40, 46, 60,255},
		{0.30, 70, 90,150,255},
		{0.50, 75,100,190,255},
		{0.70, 60, 85,190,255},
		{0.85, 50, 72,180,255},
		{1.00, 44, 64,170,255},
		{1.007,40, 58,155,255},
		{1.025, 0,  0,  0,255},
	},
	-- the glints' colour; alpha = how strong they are in that ring (none at the rim, as in the picture)
	glint = {
		{0.00,240,240,226,150},
		{0.20,240,240,226,215},
		{0.30,240,240,226,255},
		{0.60,240,240,226,255},
		{0.68,215,225,240,200},
		{0.74,150,175,240,110},
		{0.80, 90,120,220, 30},
		{0.86, 60, 90,200,  0},
		{1.00, 60, 90,200,  0},
	},
};
local WAVE_SIDES = 64;
-- AGP (and its edge is jagged): the model of the Supergate's horizon ends at 2236 units, the tips of the ring's blocks
-- begin at 2252, and its edge was a hard cut against the sky. The Supergate's horizon is drawn as one disc of our own that
-- goes on in behind the tips of the blocks and gets see-through there; so are the white light over it and the white
-- patches of the opening and closing. (A rim beside the model showed its seam from behind and while closing.) An
-- unstable horizon keeps the model. (Test superrim.) radius share, alpha
--
local DISC_RINGS = {{0,255},{0.25,255},{0.5,255},{0.75,255},{1.0,255},{1.007,255},{1.015,140},{1.025,0}};
local DISC_SOLID = 6; -- up to this ring the horizon hides what is drawn later behind it
local DISC_SIDES = 144;
local DISC_UV = 0.4902; -- the edge at radius share 1 in the picture, from its middle
-- the patches' picture is no true circle: how far it reaches from its middle, every 10 degrees (right, down, left, up)
local PATCH_EDGE = {0.500,0.500,0.499,0.498,0.498,0.498,0.496,0.494,0.497,0.496,0.495,0.496,0.496,0.498,0.498,0.498,0.500,0.488,
	0.476,0.472,0.481,0.486,0.503,0.503,0.505,0.504,0.502,0.501,0.503,0.504,0.505,0.502,0.502,0.501,0.502,0.500};
local PATCH_RINGS = {{0,255},{0.5,255},{1.0,255},{1.0125,255},{1.025,0}}; -- (the picture's edge comes to 1.0125)
local disc,discSolid,discPatch,discMat,discGlow;
local waveMeshes,waveRadius,waveUnit;
local waveMatrix,waveColor = Matrix(),Vector(1,1,1);
local function waveVertex(radius,ring,ang)
	local y,z = math.cos(ang)*radius*ring[1],math.sin(ang)*radius*ring[1];
	mesh.Position(Vector(0,y,z));
	mesh.TexCoord(0,y/(WAVE_TILE*waveUnit),-z/(WAVE_TILE*waveUnit)); -- from the place in the gate's plane: tiled
	mesh.Color(ring[2],ring[3],ring[4],ring[5]);
	mesh.AdvanceVertex();
end
local function waveBuild(radius)
	waveRadius = radius;
	waveUnit = radius/2236; -- (all sizes and distances are for the Supergate's 2236 units)
	waveMeshes = {};
	for name,rings in pairs(WAVE_RINGS) do
		local m = Mesh();
		mesh.Begin(m,MATERIAL_TRIANGLES,(#rings-1)*WAVE_SIDES*2);
		for r=1,#rings-1 do
			local a,b = rings[r],rings[r+1];
			for s=0,WAVE_SIDES-1 do
				local a1,a2 = s/WAVE_SIDES*math.pi*2,(s+1)/WAVE_SIDES*math.pi*2;
				waveVertex(radius,a,a1); waveVertex(radius,b,a1); waveVertex(radius,b,a2);
				waveVertex(radius,a,a1); waveVertex(radius,b,a2); waveVertex(radius,a,a2);
			end
		end
		mesh.End();
		waveMeshes[name] = m;
	end
	for _,l in ipairs(WAVE_LAYERS) do
		l.mat = Material("agp/horizon/supergate_"..l[1]);
		l.mesh = waveMeshes[l[2]];
		l.cos,l.sin = math.cos(math.rad(l[4]))*l[3],math.sin(math.rad(l[4]))*l[3];
	end
end
-- rings: radius share, alpha; uv(angle,share) = the place in the picture; both: seen from both sides without $nocull
local function discMake(radius,rings,last,uv,both)
	local m = Mesh();
	mesh.Begin(m,MATERIAL_TRIANGLES,(last-1)*DISC_SIDES*(both and 4 or 2));
	local function v(ring,ang)
		local u,w = uv(ang,ring[1]);
		mesh.Position(Vector(0,math.cos(ang)*radius*ring[1],math.sin(ang)*radius*ring[1]));
		mesh.Normal(Vector(1,0,0));
		mesh.TexCoord(0,u,w);
		mesh.Color(255,255,255,ring[2]);
		mesh.AdvanceVertex();
	end
	for r=1,last-1 do
		local a,b = rings[r],rings[r+1];
		for s=0,DISC_SIDES-1 do
			local a1,a2 = s/DISC_SIDES*math.pi*2,(s+1)/DISC_SIDES*math.pi*2;
			v(a,a1); v(b,a1); v(b,a2);
			v(a,a1); v(b,a2); v(a,a2);
			if (both) then
				v(a,a1); v(b,a2); v(b,a1);
				v(a,a1); v(a,a2); v(b,a2);
			end
		end
	end
	mesh.End();
	return m;
end
local function discBuild(radius)
	discMat,discGlow = Material("agp/horizon/supergate_disc"),Material("agp/horizon/supergate_light");
	-- (mirrored at the edge: beyond it the older picture is black)
	local function uv(ang,share)
		local l = DISC_UV*(share > 1 and 2-share or share);
		return 0.5+math.cos(ang)*l,0.5-math.sin(ang)*l;
	end
	disc,discSolid = discMake(radius,DISC_RINGS,#DISC_RINGS,uv),discMake(radius,DISC_RINGS,DISC_SOLID,uv);
	local function patch(ang,share)
		local at = (-math.deg(ang)/10)%36;
		local n = math.floor(at);
		local edge = Lerp(at-n,PATCH_EDGE[n%36+1],PATCH_EDGE[(n+1)%36+1]);
		local l = share/1.0125;
		if (l > 1) then l = 2-l end
		return 0.5+math.cos(ang)*l*edge,0.5-math.sin(ang)*l*edge;
	end
	discPatch = discMake(radius,PATCH_RINGS,#PATCH_RINGS,patch,true);
end
-- a Supergate's horizon, and its disc is ready
local function isSuper(self)
	if (self.AGPDisc == false) then return false end
	if (self.AGPSuper == nil) then
		local p = self:GetParent();
		if (not IsValid(p)) then return false end
		self.AGPSuper = (p:GetClass() == "stargate_supergate");
	end
	if (not self.AGPSuper) then return false end
	if (not disc) then
		local _,maxs = self:GetModelBounds();
		discBuild((maxs and maxs.y > 100) and maxs.y or 2236);
	end
	return true;
end
-- the horizon itself; false = not drawn, the model must do it
local function discDraw(self,hdm)
	if (not isSuper(self)) then return false end
	local of = hdm;
	if (not of) then
		local name = self:GetMaterial() or "";
		if (string.find(name,"shock",1,true)) then return false end
		if (name == "") then name = "enhanced_textures/enhanced_sg1_horizon" end
		if (self.AGPDiscOf ~= name) then self.AGPDiscOf,self.AGPDiscMat = name,Material(name) end
		of = self.AGPDiscMat;
	end
	local tex = of:GetTexture("$basetexture");
	if (of:IsError() or not tex or tex:IsError()) then return false end
	local col = self:GetColor();
	local alpha = col.a/255;
	discMat:SetTexture("$basetexture",tex);
	discMat:SetInt("$frame",math.floor(CurTime()*15)%math.max(tex:GetNumAnimationFrames(),1));
	discMat:SetFloat("$alpha",alpha);
	discMat:SetVector("$color",Vector(col.r/255,col.g/255,col.b/255));
	cam.PushModelMatrix(self:GetWorldTransformMatrix());
	render.SetMaterial(discMat);
	disc:Draw();
	if (alpha > 0.995) then
		render.OverrideColorWriteEnable(true,false);
		render.OverrideDepthEnable(true,true);
		discSolid:Draw();
		render.OverrideDepthEnable(false,false);
		render.OverrideColorWriteEnable(false,false);
	end
	cam.PopModelMatrix();
	return true;
end
-- for the opening and closing effects; false = not a Supergate, they draw it themselves
local discWhite = Vector(1,1,1);
function ENT:AGPLight(strength,col)
	if (not isSuper(self)) then return false end
	local of = (AGPKawooshHD and AGPKawooshHD.Mat("zup/stargate/eventhorizon_establish")) or Material("zup/stargate/eventhorizon_establish");
	discGlow:SetTexture("$basetexture",of:GetTexture("$basetexture"));
	discGlow:SetFloat("$alpha",strength);
	discGlow:SetVector("$color",col or discWhite);
	cam.PushModelMatrix(self:GetWorldTransformMatrix());
	render.SetMaterial(discGlow);
	disc:Draw(); disc:Draw(); -- (the model has two faces, one behind the other, and its light came from both)
	cam.PopModelMatrix();
	return true;
end
function ENT:AGPPatches(mat,angle)
	if (not isSuper(self)) then return false end
	local m = self:GetWorldTransformMatrix();
	m:Rotate(Angle(0,0,angle));
	cam.PushModelMatrix(m);
	render.SetMaterial(mat);
	discPatch:Draw();
	cam.PopModelMatrix();
	return true;
end
-- 0 at "far" and beyond, 1 at "near" and nearer, soft at both ends
local function waveStep(dist,far,near)
	local t = math.Clamp((far-dist)/(far-near),0,1);
	return t*t*(3-2*t);
end
local function SupergateWaves(self)
	local on = self.AGPWaves;
	if (on == false or sky3d) then return end
	if (on == nil) then
		local p = self:GetParent();
		if (not IsValid(p)) then return end
		self.AGPWaves = (p:GetClass() == "stargate_supergate");
		return;
	end
	if (not waveMeshes) then
		local _,maxs = self:GetModelBounds();
		waveBuild((maxs and maxs.y > 100) and maxs.y or 2236);
	end
	-- how near the eye is to the disc (not to its middle)
	local eye = self:WorldToLocal(EyePos());
	local out = math.max(0,math.sqrt(eye.y*eye.y+eye.z*eye.z)-waveRadius);
	local dist = math.sqrt(eye.x*eye.x+out*out);
	local near = dist/waveUnit;
	local col = self:GetColor();
	local alpha = col.a/255; -- (the horizon's own strength: opening, closing, seen from behind)
	if (alpha < 0.004) then return end
	if (near >= WAVE_FAR) then return end
	waveColor.x,waveColor.y,waveColor.z = col.r/255,col.g/255,col.b/255;
	local behind = eye.x < 0;
	if (string.find(self:GetMaterial() or "","shock",1,true)) then return end -- (an unstable horizon keeps its flicker look)
	local m = self:GetWorldTransformMatrix();
	m:Translate(Vector((behind and -1 or 1)*(2.6+dist*0.001),0,0)); -- (the model's faces lie at +1.85 and -2.02)
	local now = CurTime();
	cam.PushModelMatrix(m);
	for _,l in ipairs(WAVE_LAYERS) do
		local s = l[8]*waveStep(near,l[9],l[10])*alpha;
		if (l[11] > 0) then s = s*(1-waveStep(near,l[11],l[12])) end
		if (behind and l[2] == "water") then s = s*WAVE_BEHIND end
		if (s > 0.004) then
			local mat = l.mat;
			waveMatrix:SetUnpacked(l.cos,-l.sin,0,(l[5]*now)%1, l.sin,l.cos,0,(l[6]*now)%1, 0,0,1,0, 0,0,0,1);
			mat:SetMatrix("$basetexturetransform",waveMatrix);
			mat:SetFloat("$alpha",s);
			mat:SetVector("$color",waveColor);
			if (l[2] == "glint") then mat:SetInt("$frame",math.floor(now*WAVE_FPS+l[7])%WAVE_FRAMES) end
			render.SetMaterial(mat);
			l.mesh:Draw();
		end
	end
	cam.PopModelMatrix();
end
-- AGP: a gate's own smoke is see-through too, and the engine sorted the whole cloud against the horizon by their middles:
-- the horizon was often painted over smoke in front of it. A smoking gate keeps the smoke before and behind its horizon
-- apart (gate.AGPSmoke = {front,back}, two emitters): the far one is drawn first, then the horizon, then the near one.
-- (Test orlinconcept.)
function ENT:DrawTranslucent(flags)
	local gate = self:GetParent();
	local smoke = IsValid(gate) and gate.AGPSmoke;
	if (not smoke or sky3d or not (smoke.front:IsValid() and smoke.back:IsValid())) then return self:AGPDrawHorizon(flags) end
	local near,far = smoke.front,smoke.back;
	if ((EyePos()-self:GetPos()):Dot(self:GetForward()) < 0) then near,far = far,near end
	if (not smoke.drawn) then near:SetNoDraw(true); far:SetNoDraw(true) end
	smoke.drawn = FrameNumber(); -- (the gate gives the smoke back to the engine when the horizon draws it no more)
	far:Draw();
	self:AGPDrawHorizon(flags);
	if (near:GetNumActiveParticles() > 0) then
		render.UpdateRefractTexture(); -- (the hot air bends the picture with the horizon in it)
		near:Draw();
	end
end
-- a gate connected to a black hole: its horizon goes over into the funnel behind the ring (entities/agp_blackhole_funnel)
-- 0 = the horizon shows as ever, 1 = the funnel has taken its place
local function funnelCover(self)
	local gate = self:GetParent();
	local funnel = IsValid(gate) and gate.AGPFunnel;
	if (not (funnel and IsValid(funnel))) then return 0 end
	funnel.AGPOff = self:GetNWBool("AGPUnstable");
	return funnel.AGPOff and 0 or funnel:AGPCover();
end
function ENT:AGPDrawHorizon(flags)
	if (funnelCover(self) >= 1) then -- (what lies on the horizon stays away too)
		self.AGPDrawnFrame = FrameNumber();
		-- only the burst of the opening goes on to its end: the film's vortex grows while the burst still falls back
		if (self.AGPKawoosh and not sky3d) then for _,k in ipairs(self.AGPKawoosh) do k.em:Draw() end end
		return
	end
	local kawoosh = self.AGPKawoosh;
	if (kawoosh and sky3d) then
		-- the vortex reaches far; a gate outside the sky's room must not appear as a giant in the sky
		skytr.start = EyePos(); skytr.endpos = self:GetPos();
		if (util.TraceLine(skytr).HitWorld) then return end
	end
	local over = self.AGPOverlays;
	if (over and #over == 0) then over = nil end
	if (not kawoosh and not over) then self:Draw(flags) SupergateWaves(self) return end
	local pos,forward = self:GetPos(),self:GetForward();
	local side = ((EyePos()-pos):Dot(forward) < 0) and -1 or 1;
	if (kawoosh) then for _,k in ipairs(kawoosh) do if (k.dir ~= side) then k.em:Draw() end end end
	-- the white of the opening has two layers, a hair before and a hair behind the horizon: each on its side of it
	self.AGPDrawnFrame = FrameNumber();
	blendWas = self:GetColor().a/255;
	if (over) then
		for i=#over,1,-1 do if (not IsValid(over[i])) then table.remove(over,i) end end
		for _,fx in ipairs(over) do if ((fx:GetPos()-pos):Dot(forward)*side < -0.1) then overlay(fx) end end
	end
	self:Draw(flags);
	SupergateWaves(self);
	if (over) then
		for _,fx in ipairs(over) do if (IsValid(fx) and (fx:GetPos()-pos):Dot(forward)*side >= -0.1) then overlay(fx,true) end end
	end
	if (kawoosh) then for _,k in ipairs(kawoosh) do if (k.dir == side) then k.em:Draw() end end end
end

-- behind the closed steel of the concept Tollan gate: nothing of it is to be seen from the front (its rim stood out as a thin blue line)
local function behindSteel(e)
	local g = e:GetParent();
	local f = IsValid(g) and Entity(g:GetNWInt("AGPFaceIndex",0)) or NULL;
	if (not IsValid(f) or f:GetParent() ~= g or f:GetNoDraw() or f:IsDormant()) then return false end
	local way = f:GetNWInt("AGPWay",0);
	if (way < 0 or (way > 0 and CurTime()-f:GetNWFloat("AGPSince",0) < 1.05)) then return false end
	return (EyePos()-f:GetPos()):Dot(g:GetForward()) > 1;
end

function ENT:Draw()
	if (funnelCover(self) >= 1) then return end
	if (behindSteel(self)) then return end
	-- AGP: its strength belongs to the view drawn now. It was set after the drawing, for the next one: with a second view of the
	-- gate from behind (a camera, a M.A.L.P. halfway in) the front was see-through too as long as that ran
	if (self.AllowBacksideDrawing) then
		local col = self:GetColor();
		local a = col.a;
		if ((EyePos()-self:GetPos()):Dot(self:GetForward()) < 0) then a = math.Clamp(a,1,150) elseif (a == 150) then a = 255 end
		if (a ~= col.a) then
			col.a = a;
			self:SetColor(col);
			render.SetBlend(a/255); -- (the engine sets it anew for whatever comes next)
		end
	end
	local hdm = HDMaterial(self)
	if (not discDraw(self,hdm)) then
		if (hdm) then render.MaterialOverride(hdm) end
		self.BaseClass.Draw(self);
		if (hdm) then render.MaterialOverride(nil) end
	end
	local alpha = self.Entity:GetColor().a;
	--if((LocalPlayer():GetShootPos()-self.Entity:GetPos()):DotProduct(self.Entity:GetForward()) < 0) then -- Behind
	if ((EyePos()-self.Entity:GetPos()):DotProduct(self.Entity:GetForward()) < 0) then
		alpha = math.Clamp(alpha,1,150);
		-- We are looking from behind on the gate
	elseif(alpha == 150) then
		alpha = 255;
	end
	self.MaxAlpha = alpha;
	local color = self.Entity:GetColor()
	-- Just set the alpha if we aren't initializing it, or it will look ugly from behind
	if (not self.AllowBacksideDrawing) then
		if (self:GetNWBool("AllowBacksideDrawing",false)) then
			color.a = 255
			self.Entity:SetColor(color); -- fix for invisible eh
		end
		self.AllowBacksideDrawing = self:GetNWBool("AllowBacksideDrawing",false);
	end
	if(self.AllowBacksideDrawing) then -- This is getting set by the "eventhorizon_stabilize" effect
		color.a = alpha --math.Clamp(alpha,0,color.a)
		self.Entity:SetColor(color);
	end
end

--################# Sets the alpha of the gate and  @aVoN
function ENT:SetAlpha(alpha,min)
	local col = self:GetColor()
	if(min) then
		self.Entity:SetColor(Color(col.r,col.g,col.b,math.Clamp(alpha or 1,self.MaxAlpha or 1,255)));
	else
		self.Entity:SetColor(Color(col.r,col.g,col.b,math.Clamp(alpha or 1,1,self.MaxAlpha or 255)));
	end
end


--################# Draw teleport effect when entering/exiting the gate (somewhat inspired from catdaemon's Rings, LOL) @aVoN & Catdaemon

local started; -- When did we started the effect?
--################# FOV changing @aVoN
hook.Add("CalcView","StarGate.CalcView.TeleportEffect",
	function(p,pos,ang,fov)
		if(not started) then return end;
		local time = CurTime()-started;
		local mul = 1+math.cos(math.Clamp(time,0,1)*2*math.pi)*0.2; -- Will do the job in 1/4 second
		if(mul < 1 or time > 0.25) then
			started = nil;
			return;
		end
		local t = {
			origin = pos,
			angles = ang,
			fov=fov*mul,
		}
		return t;
	end
);

--################# White flash @aVoN
hook.Add("HUDPaint","StarGate.HUDPaint.TeleportEffect",
	function()
		if(not started) then return end;
		local time = CurTime()-started;
		local mul = math.cos(math.Clamp(time,0,1)*2*math.pi); -- Will do the job in 1/4 second
		if(mul < 0 or time > 0.25) then
			started = nil;
			return;
		end
		surface.SetDrawColor(255,255,255,mul*255);
		surface.DrawRect(0,0,ScrW(),ScrH());
	end
);

--################# Start the FOV changed @aVoN
usermessage.Hook("StarGate.CalcView.TeleportEffectStart",
	function()
		started = CurTime();
	end
);


--########### All this handle's model clipping @RononDex
usermessage.Hook("StarGate.EventHorizon.ClipStart", function(um)
	local dir = um:ReadShort();
	local e = um:ReadEntity();
	local target = um:ReadEntity();
	if(not(IsValid(e) and IsValid(target))) then return end;
	local norm = target:GetForward()*dir;
	e.dir = dir;
	e.AGPCut = {norm, norm:Dot(target:GetPos())}; -- (for parts a player's game draws by itself: the tracks of the film's M.A.L.P.)
	e:SetRenderClipPlaneEnabled(true);
	e:SetRenderClipPlane(norm, norm:Dot(target:GetPos()));
end)

usermessage.Hook( "StarGate.EventHorizon.ClipStop", function(um)
	local e = um:ReadEntity();
	if(not(IsValid(e))) then return end;
	e.dir = nil;
	e.AGPCut = nil;
	e:SetRenderClipPlaneEnabled(false);
end)

usermessage.Hook( "StarGate.EventHorizon.PlayerKill", function(um)
	local e = um:ReadEntity();
	if(not(IsValid(e))) then return end;
	GAMEMODE:AddDeathNotice("#event_horizon",-1,"event_horizon",e:Name(),e:Team());
end)

local mat_Overlay = {}
local mats = {"effects/tp_eyefx/3tpeyefx_.vtf","effects/tp_eyefx/2tpeyefx_.vtf","effects/tp_eyefx/tpeyefx_.vtf"}

usermessage.Hook( "StarGate.EventHorizon.SecretStart", function(um)
	started = CurTime();
	local e = LocalPlayer();
	e:EmitSound( "stargate/travel.mp3" )
	local rnd = math.random(1,3);
	hook.Add("EntityEmitSound","Stargate.EH.Secret",function() return false end)
	hook.Add("PlayerBindPress","Stargate.EH.Secret",function() return true end)
	hook.Add("PostRender","Stargate.EH.Secret",function()
		if ( mat_Overlay[rnd] == nil ) then
			mat_Overlay[rnd] = StarGate.MaterialFromVMT(
				"SGTeleportSecret"..rnd,
				[["UnLitGeneric"
				{
					"$basetexture"		]]..mats[rnd]..[[
					"$nocull" 1
					"$additive"0
					"$vertexalpha" 1
					"$vertexcolor" 1
					"Proxies"
					{
						"AnimatedTexture"
						{
							"animatedtexturevar" "$basetexture"
							"animatedtextureframenumvar" "$frame"
							"animatedtextureframerate" 23
						}
					}
				}]]
			);
		end

		if ( mat_Overlay[rnd] == nil ) then return end

		render.UpdateScreenEffectTexture()

		render.SetMaterial( mat_Overlay[rnd] )
		render.DrawScreenQuad()
		return true;
	end)
end)

usermessage.Hook( "StarGate.EventHorizon.SecretReset", function(um)
	local e = LocalPlayer();
	hook.Remove("PostRender","Stargate.EH.Secret");
	hook.Remove("EntityEmitSound","Stargate.EH.Secret");
	hook.Remove("PlayerBindPress","Stargate.EH.Secret");
	hook.Remove("RenderScreenspaceEffects","Stargate.EH.Secret");
	e.SGSecretEffect = false;
	started = CurTime();
end)

usermessage.Hook( "StarGate.EventHorizon.SecretOut", function(um)
	local e = LocalPlayer();
	hook.Remove("PostRender","Stargate.EH.Secret");
	hook.Remove("EntityEmitSound","Stargate.EH.Secret");
	hook.Remove("PlayerBindPress","Stargate.EH.Secret");
	started = CurTime();

	local rnd = math.random(1,10);

	if (e.SGSecretEffect) then
		hook.Remove("RenderScreenspaceEffects","Stargate.EH.Secret");
		e.SGSecretEffect = false;
	else
		e.SGSecretEffect = true;

		hook.Add( "RenderScreenspaceEffects", "Stargate.EH.Secret", function()
			if (rnd==1) then
				DrawSharpen(5,5.2)
			elseif (rnd==2) then
				DrawSharpen(5,5.2)
				DrawTexturize(1, Material("pp/texturize/rainbow.png") )
			elseif (rnd==3) then
				DrawSharpen(5,5.2)
				DrawTexturize(0.05, Material("none_mat_lol") ) -- haha black purple world :D
			elseif (rnd==4) then
				DrawSharpen(5,5.2)
				DrawMaterialOverlay("effects/strider_pinch_dudv",0.1)
			elseif (rnd==5) then
				DrawTexturize(1, Material("pp/texturize/rainbow.png") )
				DrawSobel(0.11)
				DrawTexturize(1, Material("pp/texturize/rainbow.png") )
			elseif (rnd==6) then
				DrawTexturize(1, Material("pp/texturize/rainbow.png") )
				DrawMaterialOverlay("effects/water_warp01",0.15)
			elseif (rnd==7) then
				DrawTexturize(1, Material("pp/texturize/rainbow.png") )
				DrawTexturize(1, Material("pp/texturize/pattern1.png") )
			elseif (rnd==8) then
				DrawTexturize(1, Material("pp/texturize/rainbow.png") )
				DrawMaterialOverlay("models/props_lab/tank_glass001",-0.1)
			elseif (rnd==9) then
				DrawTexturize(1, Material("pp/texturize/pattern1.png") )
				DrawMaterialOverlay("models/props_lab/tank_glass001",0.1)
			elseif (rnd==10) then
				DrawTexturize(1, Material("pp/texturize/lines.png") )
				DrawSharpen(2,5.2)
			end
			return true
		end)
	end
end)

-- from CAP: the server sends SecretStop when the player dies during secret travel; without this handler
-- the secret-travel hooks stayed active (sounds muted, binds blocked) until the next trip.
usermessage.Hook( "StarGate.EventHorizon.SecretStop", function(um)
	hook.Remove("PostRender","Stargate.EH.Secret");
	hook.Remove("EntityEmitSound","Stargate.EH.Secret");
	hook.Remove("PlayerBindPress","Stargate.EH.Secret");
	hook.Remove("RenderScreenspaceEffects","Stargate.EH.Secret");
	local e = LocalPlayer();
	if (IsValid(e)) then e.SGSecretEffect = false; end
end)

-- the wormhole ride's tunnel and sound (and cl_stargate_wormhole): modules/agp_ride.lua (our own; was EAP's)

--universe_travel_end.mp3

