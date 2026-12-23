include("shared.lua");
include("modules/bullets.lua");
include("modules/agp_ride.lua");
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
	if (not IsValid(p) or p:GetClass() == "stargate_supergate") then return end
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
		if (g.IsStargate and g:GetClass() ~= "stargate_supergate") then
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
function ENT:DrawTranslucent(flags)
	local kawoosh = self.AGPKawoosh;
	if (kawoosh and sky3d) then
		-- the vortex reaches far; a gate outside the sky's room must not appear as a giant in the sky
		skytr.start = EyePos(); skytr.endpos = self:GetPos();
		if (util.TraceLine(skytr).HitWorld) then return end
	end
	local over = self.AGPOverlays;
	if (over and #over == 0) then over = nil end
	if (not kawoosh and not over) then self:Draw(flags) return end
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
	if (over) then
		for _,fx in ipairs(over) do if (IsValid(fx) and (fx:GetPos()-pos):Dot(forward)*side >= -0.1) then overlay(fx,true) end end
	end
	if (kawoosh) then for _,k in ipairs(kawoosh) do if (k.dir == side) then k.em:Draw() end end end
end

function ENT:Draw()
	local hdm = HDMaterial(self)
	if (hdm) then render.MaterialOverride(hdm) end
	self.BaseClass.Draw(self);
	if (hdm) then render.MaterialOverride(nil) end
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
	e:SetRenderClipPlaneEnabled(true);
	e:SetRenderClipPlane(norm, norm:Dot(target:GetPos()));
end)

usermessage.Hook( "StarGate.EventHorizon.ClipStop", function(um)
	local e = um:ReadEntity();
	if(not(IsValid(e))) then return end;
	e.dir = nil;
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

