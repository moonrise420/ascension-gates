/*
	DHD SENT for GarrysMod10
	Copyright (C) 2007  aVoN

	This program is free software: you can redistribute it and/or modify
	it under the terms of the GNU General Public License as published by
	the Free Software Foundation, either version 3 of the License, or
	(at your option) any later version.

	This program is distributed in the hope that it will be useful,
	but WITHOUT ANY WARRANTY; without even the implied warranty of
	MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
	GNU General Public License for more details.

	You should have received a copy of the GNU General Public License
	along with this program.  If not, see <http://www.gnu.org/licenses/>.
*/

include("shared.lua")
ENT.RenderGroup = RENDERGROUP_BOTH -- This FUCKING THING avoids the clipping bug I have had for ages since stargate BETA 1.0. DAMN!
-- Damn u aVoN. It need to be setted to BOTH. I spend many hours on trying to fix Z-index issue. @Mad

ENT.ChevronColor = Color(200,150,150);

local font = {
	font = "Calibri",
	size = 65,
	weight = 400,
	antialias = true,
	additive = true,
}
font.extended = true surface.CreateFont("DHD_font", font)
-- AGP: the same letters drawn solid (not additive) for the Pegasus concept stand: on its light stone additive letters
-- vanish and dark ones cannot show at all
surface.CreateFont("AGP_DHD_font_solid", { font = "Calibri", size = 65, weight = 600, antialias = true, extended = true })


-- AGP: seen very flat (crouched at the stand, or from afar) three letters of the concept stand's last row fell behind the row
-- before them (B behind I, D behind H, C behind J). Then these three stand a letter's height higher. Standing at the stand: 0.
local AGP_CONCEPT_LAST = { B = true, C = true, D = true }
local function AGP_ConceptLift(eye, bl, mid, key)
	if (not mid or not AGP_CONCEPT_LAST[key]) then return 0 end
	local slope = (eye.z - bl.z) / math.max(math.Distance(eye.x, eye.y, mid.x, mid.y), 24);
	return math.Clamp((0.36 - slope) / 0.15, 0, 1) * 2.8;
end

--################# Draw @aVoN
function ENT:Draw()
	if (not IsValid(self.Entity)) then return end
	self.Entity:DrawModel();
	if (StarGate.VisualsMisc==nil or not StarGate.VisualsMisc("cl_dhd_letters",true)) then return end
	if self.Entity:GetNetworkedInt("DHD_LETTERS",0)<=0 then return end
	if self:GetNetworkedBool("DisGlyphs",false) then return end
	if self.IsCityDHD and not self:GetNetworkedBool("HasEnergy",false) then return end
	if self:GetNetworkedBool("Destroyed",false) then return end
	if self:GetNetworkedBool("Disabled",false) then return end

	local a = self.Entity:GetAngles();
	-- ################# Get the chevrons
	local address = self.Entity:GetNetworkedString("ADDRESS"):TrimExplode(",");

	local ChevronPositions
	if (self.IsCityDHD) then
		if (self.Entity:GetNetworkedBool("SG_GROUP_SYSTEM")) then
			self.ChevronPositions2 = self.ChevronPositionsGroup2;
		else
			self.ChevronPositions2 = self.ChevronPositionsGalaxy2;
		end
		ChevronPositions = self.ChevronPositions2;
	else
		if (self.Entity:GetNetworkedBool("SG_GROUP_SYSTEM")) then
			self.ChevronPositions = self.ChevronPositionsGroup;
		else
			self.ChevronPositions = self.ChevronPositionsGalaxy;
		end
		ChevronPositions = self.ChevronPositions;
	end
	-- AGP: the City DHDs' middle button is also their # (point of origin): it gets its "#" like the point-of-origin key of
	-- every other DHD (before, it had no letter at all)
	if (self.IsCityDHD and ChevronPositions and ChevronPositions.DIAL and not ChevronPositions["#"]) then
		self.AGPHashPos = self.AGPHashPos or {}
		local w = self.AGPHashPos[ChevronPositions]
		if (not w) then
			w = {}
			for k, v in pairs(ChevronPositions) do w[k] = v end
			w["#"] = ChevronPositions.DIAL
			self.AGPHashPos[ChevronPositions] = w
		end
		ChevronPositions = w
	end
	
	
	local buttonsmode = self.Entity:GetNetworkedBool("ButtonsMode",false)
	
	-- ################# Draw keyboard - Idea of how to use the cam3D2D stuff comes from Night-Eagles Computer SENT. Thank god, you coded it ;)
	local btn;
	if((LocalPlayer():GetShootPos() - self.Entity:LocalToWorld(ChevronPositions.DIAL)):Length() <= 90) then
		btn = self:GetCurrentButton(LocalPlayer());
	end
	local count = #address;
	-- Draw near buttons
	local button_angle = 20; -- Maximum distant-angle of a button to get drawn - High value = massive (clientside)lags, because the SENT will calculate vector/matrix multiplication - and this is very CPU heavy
	if (self.IsCityDHD) then button_angle = 30 end
	local btns = {};
	if(not self.Entity:GetNetworkedBool("Busy",false)/* and not self.Entity:GetNetworkedBool("CITYBUSY",false)*/) then
		if((btn and btn ~= "DIAL") and (buttonsmode or not table.HasValue(address,"DIAL"))) then
			btns = self:GetCurrentButton(LocalPlayer(),button_angle);
			-- AGP: the concept stand's corner keys have no glyph or crystal, so their letters always show with the others
			if (self.IsCityDHD and self:GetNWBool("AGPConceptLook", false)) then
				for i=#btns,1,-1 do
					local k = btns[i].button
					if (k == "@" or k == "*" or k == "IRIS") then table.remove(btns,i) end
				end
				for _,k in ipairs({"@","*","IRIS"}) do table.insert(btns,{button=k,angle=0}) end
			end
			if (self.IsCityDHD) then
				for _,b in ipairs(btns) do if (b.button == "DIAL") then b.button = "#" end end
			end
		elseif (btn == "DIAL" and self.IsCityDHD and not table.HasValue(address,"DIAL")) then
			btns = {{button="#",angle=0}};
		end
	end
	-- AGP: on the concept stand the letters show in an area around the point one looks at on the panel: full within 6.5 units
	-- of it, getting smaller out to 12. The point is where the line of sight touches the stand, so the middle button, the edges
	-- and the space between keys all work alike (the old angle from the stand's middle lost the letters while one looked at the
	-- middle button; each key's own height put the point behind the middle for the lower step). The corner keys have no glyph
	-- or crystal: their letters show whenever the area does. Looking beside the stand or away: no letters (dialled ones stay,
	-- as on every DHD).
	if (self.IsCityDHD and self:GetNWBool("AGPConceptLook", false)) then
		btns = {};
		self.AGPAreaN = 0
		if (not table.HasValue(address,"DIAL") and (LocalPlayer():GetShootPos() - self.Entity:LocalToWorld(ChevronPositions.DIAL)):Length() <= 130) then
			local t = LocalPlayer():GetEyeTrace()
			local te = t.Entity
			if (IsValid(te) and (te == self.Entity or te:GetParent() == self.Entity)) then
				local h = self.Entity:WorldToLocal(t.HitPos)
				do
					for k, v in pairs(ChevronPositions) do
						if (k ~= "DIAL" and not table.HasValue(address,tostring(k))) then
							local fade = 0
							if (k ~= "@" and k ~= "*" and k ~= "IRIS") then
								local dist = math.sqrt((h.x - v.x) ^ 2 + (h.y - v.y) ^ 2)
								fade = math.Clamp((dist - 6.5) / 5.5, 0, 1)
							end
							if (fade < 1) then
								table.insert(btns,{button=k,angle=0,fade=fade})
								self.AGPAreaN = self.AGPAreaN + 1
							end
						end
					end
				end
			end
		end
	end
	-- ################# Lower the alpha for buttons when 6 are dialled to make the user clear to press chevron 7 now
	local alpha = 60;
	if self.IsCityDHD then alpha = 180; end
	if(not buttonsmode and count >= 6) then
		if self.IsCityDHD then
			alpha = 60;
			local has = false
			for _,b in ipairs(btns) do if (b.button == "#") then has = true end end
			if(not has and not table.HasValue(address,"#")) then
				table.insert(btns,{button="#",angle=0});
			end
		else
			alpha = 20;
			if(count >= 6 and count <= 8 and not table.HasValue(address,"#") and not table.HasValue(address,"DIAL")) then
				table.insert(btns,{button="#",angle=0});
			end
		end
	end
	for _,v in pairs(address) do
		if(v ~= "" and v ~= "DIAL" and not v:find(",")) then
			table.insert(btns,{button=tonumber(v) or v,angle=0});
		end
	end
	-- ################# Draw buttons
	local candialg = self.Entity:GetNetworkedInt("CANDIAL_GROUP_DHD");
	local allowed_symbols = 9
	if (not self.IsCityDHD and (candialg==0 or self.Entity:GetNetworkedBool("Locale")==true)) then
		allowed_symbols = 7
	end
	local aimed = btn
	if (self.IsCityDHD and btn == "DIAL") then aimed = "#" end
	for _,v in pairs(btns) do
		if (ChevronPositions[v.button]) then
			if(v.button ~= "DIAL" and v.button ~= "IRIS") then
				if(buttonsmode and not self:GetNWBool("DisableBtns") or not buttonsmode and count < allowed_symbols or table.HasValue(address,tostring(v.button))) then
					local a = self.Entity:GetAngles();
					local vc = Vector(0,0,1);
					if (self.IsConceptDHD) then vc = Vector(0,0,-1); end
					if (self.IsCityDHD) then vc = Vector(0,0,-0.1); end
					-- AGP: the City DHD on the Pegasus concept stand: its stone is light grey, so white letters vanished, and 0.1 above
					-- the button they flickered with it; they stand 0.45 above the button's middle, in dark blue
					local concept = self.IsCityDHD and self:GetNWBool("AGPConceptLook", false)
					if (concept) then vc = Vector(0,0,-0.45); end
					local p = self.Entity:LocalToWorld(ChevronPositions[v.button]-vc); -- Position of chevron
					local d = self.Entity:LocalToWorld(ChevronPositions[v.button]-ChevronPositions.DIAL)-self.Entity:GetPos(); -- Direction from the DHD's center to the chevron
					-- Yaw Rotate, or the buttons face to the wrong direction
					a:RotateAroundAxis(self.Entity:GetUp(),90);
					if not self.IsCityDHD then
						-- Pitch angle - Make the buttons face better to the surface
						if (self.IsConceptDHD) then
							a:RotateAroundAxis(self.Entity:GetRight(),-45); -- Correct little pitch for texturesurface
						else
							local pitch = self.Entity:GetForward():Dot(d:GetNormalized());
							a:RotateAroundAxis(self.Entity:GetRight(),-15*pitch); -- Correct little pitch for texturesurface
						end
					end
					-- Fading color for the buttons pendent from their distance
					local color = Color(255,255,255,alpha*(1-v.angle/button_angle));
					-- When 6 buttons are dialled, highligh chevron 7 white. Furthermore the alpha (watch above) is lowered from 255 to 100 for all other buttons, so even noobs will find out, to press chevron 7
					if(table.HasValue(address,tostring(v.button))) then
						color = Color(255,255,255,60);
						if (self.IsCityDHD) then color.a = 180 end
					end
					if (self.IsCityDHD) then allowed_symbols = 8 end
					-- ################# Highlight current button aimed at orange or gray when already dialled
					if(v.button == aimed and (buttonsmode or count <= allowed_symbols)) then
						if(count < allowed_symbols or buttonsmode or self.IsCityDHD and (v.button == "#" or v.button == "@")) then
							local sel = false;
							if(table.HasValue(address,tostring(aimed))) then
								sel = true;
							end
							-- ################# Button already dialled - Make it white
							if(sel) then
								color = Color(255,255,255,60);
								if (self.IsCityDHD) then color.a = 180 end
							else
								local brightness = 55;
								color = (self.Color.chevron.." 80"):TrimExplode(" ");
								if (self.IsCityDHD) then color[4] = 180 end
								color[1] = color[1]+brightness;
								color[2] = color[2]+brightness;
								color[3] = color[3]+brightness;
								color = Color(color[1],color[2],color[3],color[4]);
							end
						end
					end
					-- ################# Make C7 blink!
					if(not buttonsmode and count >= 6 and count <= 8 and not table.HasValue(address,"#")) then
						if(v.button == "#") then
							self.StartedBlinking = self.StartedBlinking or CurTime();
							color.a = math.Clamp(255*(1+math.cos((CurTime()-self.StartedBlinking)*math.pi))/2,20,120);
						end
					else
						self.StartedBlinking = nil;
					end
					-- ################# Draw the buttons
					d:Normalize()
					-- AGP: on the concept stand the letters lay flat, so the ones at the back were thin slivers from where one stands;
					-- each letter now turns to the player and leans up (half standing), rising from just above its button
					local ca, cp = a, p
					if (concept) then
						local bl = ChevronPositions[v.button] + (self.AGPConceptLetters and self.AGPConceptLetters[v.button] or vector_origin)
						local eyeL = self.Entity:WorldToLocal(EyePos())
						local yaw = Vector(bl.x - eyeL.x, bl.y - eyeL.y, 0):Angle().y
						ca = self.Entity:LocalToWorldAngles(Angle(0, yaw - 90, 55))
						cp = self.Entity:LocalToWorld(bl + Vector(0, 0, 0.3 + AGP_ConceptLift(eyeL, bl, ChevronPositions.DIAL, v.button)))
					end
					cam.Start3D2D(concept and cp or p+d*0.5,ca,concept and .045 * (1 - 0.45 * (v.fade or 0)) or .05);
						if (concept or self.AGPDarkLetters) then
							-- dark letters on the light stone; the aimed button keeps its highlight colour, on a dark edge
							-- (also on DHDs with light keys, AGPDarkLetters: white letters vanished on the altar DHD's cream keys)
							local white = color.r >= 250 and color.g >= 250 and color.b >= 250
							if (white) then
								local al = math.Clamp(120 + color.a * 1.2, 150, 255)   -- dark blue at low alpha over the light stone read as pale grey
								-- (the edge of the looked-at area: smaller first, fading only at the end. The white edge goes first: it is drawn
								-- many times around the letter, so even faint it piled up to a white ghost letter)
								local m = math.Clamp((1 - (v.fade or 0)) * 3, 0, 1)
								al = al * m
								if (not concept) then al = math.max(al, 240) end   -- (light keys: half-transparent dark letters read as pale grey there)
								draw.SimpleTextOutlined(v.button,"AGP_DHD_font_solid",0,0,Color(12,30,75,al),1,4,2,Color(255,255,255,al*0.35*m^6));
							else   -- the aimed button: clear orange on a thin dark edge (the chevron colour with a thick edge made a blot)
								draw.SimpleTextOutlined(v.button,"AGP_DHD_font_solid",0,0,Color(255,140,20,255),1,4,2,Color(20,20,30,230));
							end
						else
							draw.SimpleText(v.button,"DHD_font",0,0,color,1,1);
						end
					cam.End3D2D();
				end
			elseif (v.button == "IRIS") then
				local a = self.Entity:GetAngles();
				local vc = Vector(0,0,-0.1);
				local p = self.Entity:LocalToWorld(ChevronPositions[v.button]-vc); -- Position of chevron
				local d = self.Entity:LocalToWorld(ChevronPositions[v.button]-ChevronPositions.DIAL)-self.Entity:GetPos(); -- Direction from the DHD's center to the chevron
				a:RotateAroundAxis(self.Entity:GetUp(),90);
				d:Normalize()
				local color = Color(255,255,255,180);
				if (self:GetNWBool("AGPConceptLook", false)) then
					-- AGP: on the concept stand solid and turned to the player, like its other letters
					local bl = ChevronPositions[v.button]
					local eyeL = self.Entity:WorldToLocal(EyePos())
					local yaw = Vector(bl.x - eyeL.x, bl.y - eyeL.y, 0):Angle().y
					cam.Start3D2D(self.Entity:LocalToWorld(bl + Vector(0, 0, 0.3)),self.Entity:LocalToWorldAngles(Angle(0, yaw - 90, 55)),.05);
						if (v.button == btn) then
							draw.SimpleTextOutlined(v.button,"AGP_DHD_font_solid",0,0,Color(255,140,20,255),1,4,2,Color(20,20,30,230));
						else
							draw.SimpleTextOutlined(v.button,"AGP_DHD_font_solid",0,0,Color(12,30,75,255),1,4,2,Color(255,255,255,90));
						end
					cam.End3D2D();
				else
					cam.Start3D2D(p+d*0.5,a,.05);
						draw.SimpleText(v.button,"DHD_font",0,0,color,1,1);
					cam.End3D2D();
				end
			end
		end
	end
end


hook.Add("OnGamemodeLoaded","FixDHDHalos",function()
	hook.Add( "PreDrawHalos", "PropertiesHover", function()
		-- only in the context menu, as in the game itself: with any other window open nothing in the world is outlined
		local over = vgui.GetHoveredPanel()
		if ( !IsValid( over ) or !over:IsWorldClicker() ) then return end

		local ent = properties.GetHovered( MainEyePos(), LocalPlayer():GetAimVector() )
		if ( !IsValid( ent ) or ent.IsDHD) then return end
		-- something the player stands inside (the rooms of a ship): its outline would run round the player's own hands
		if ( MainEyePos():WithinAABox( ent:WorldSpaceAABB() ) ) then return end

		local c = Color( 255, 255, 255, 255 )
		c.r = 200 + math.sin( RealTime() * 50 ) * 55
		c.g = 200 + math.sin( RealTime() * 20 ) * 55
		c.b = 200 + math.cos( RealTime() * 60 ) * 55

		halo.Add( { ent }, c, 2, 2, 2, true, false )
	end )
end)

-- fix for content menu not opens sometimes without halo effect somewhy.
hook.Add( "GUIMousePressed", "StarGate.DHD.GUIMousePressed", function()
	local ply = LocalPlayer()
	if ( !IsValid( ply ) ) then return end
	if ( input.IsButtonDown(MOUSE_RIGHT)) then
		local hovered = properties.GetHovered( ply:EyePos(), ply:GetAimVector() )
		if ( IsValid( hovered ) and hovered.IsDHD ) then
			properties.OpenEntityMenu(hovered.Entity,hovered)
		end
	end
end );

-- fix for attack when press left mouse button on dhd
hook.Add( "PreventScreenClicks", "StarGate.DHD.PropertiesPreventClicks", function()
	local ply = LocalPlayer()
	if ( !IsValid( ply ) ) then return end
	if ( input.IsButtonDown( MOUSE_LEFT ) ) then
		local hovered = properties.GetHovered( ply:EyePos(), ply:GetAimVector() )
		if ( IsValid( hovered ) and hovered.IsDHD ) then
			return true
		end
	end
end );