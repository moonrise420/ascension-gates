/*
	Stargate SENT for GarrysMod10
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

--################# HEADER #################
if (StarGate==nil or StarGate.CheckModule==nil or not StarGate.CheckModule("extra")) then return end
--################# Include
AddCSLuaFile("cl_init.lua");
AddCSLuaFile("shared.lua");
include("shared.lua");
include("modules/dialling.lua");
--################# Defines
-- Models
ENT.Models = {
	Base="models/AlexALX/Stargate_Cebt/sgtbase.mdl",
	Chevron="models/AlexALX/Stargate_Cebt/sgtchev.mdl",
}
-- Sounds
ENT.Sounds = {
	Open=Sound("stargate/sg1/open.mp3"),
	Travel=Sound("stargate/gate_travel.mp3"),
	Close=Sound("stargate/stargate/eh/eh_usual_close.wav"),
	ChevronDHD=Sound("stargate/dhd_sg1.mp3"),
	Inbound=Sound("stargate/chevron_incoming.mp3");
	Fail=Sound("stargate/dial_fail.mp3"),
	OnButtonLock=Sound("stargate/stargate/dhd/dhd_usual_dial.wav"),
}

ENT.chevron_posd = {
	Vector(0, 72.9496, 86.4997),
	Vector(0, 111.3255, 19.6062),
	Vector(0, 96.8318, -55.8982),
	Vector(0, -97.6934, -56.3638),
	Vector(0, -111.6171, 19.7085),
	Vector(0, -72.7159, 86.5669),
	Vector(0, -0.1033, 113.0031),
	Vector(0, 38.3674, -105.9060),
	Vector(0, -38.3754, -105.8053),
}

ENT.chevron_poss = {
	Vector(3.5, 72.9496, 86.4997),
	Vector(3.5, 111.3255, 19.6062),
	Vector(3.5, 96.8318, -55.8982),
	Vector(3.5, -97.6934, -56.3638),
	Vector(3.5, -111.6171, 19.7085),
	Vector(3.5, -72.7159, 86.5669),
	Vector(3.5, -0.1033, 113.0031),
	Vector(3.5, 38.3674, -105.9060),
	Vector(3.5, -38.3754, -105.8053),
}

--################# SENT CODE ###############

--################# Init @aVoN,Assassin21
function ENT:Initialize()
	util.PrecacheModel(self.Models.Base);
	util.PrecacheModel(self.Models.Chevron);
	self.Entity:SetModel(self.Models.Base);
	self.Entity:PhysicsInit(SOLID_VPHYSICS);
	self.Entity:SetMoveType(MOVETYPE_VPHYSICS);
	self.Entity:SetSolid(SOLID_VPHYSICS);
	self.BaseClass.Initialize(self); -- BaseClass Initialize call
	self:AddChevron();
end

--#################  Called when stargate_group_system changed
function ENT:ChangeSystemType(groupsystem,reload)
	self:GateWireInputs(groupsystem);
	self:GateWireOutputs(groupsystem);
	if (groupsystem) then
		self:SetWire("Dialing Mode",-1);
		self:SetChevrons(0,0);
		self.WireCharters = "A-Z0-9@#";
	else
		self:SetWire("Dialing Mode",-1);
		self:SetChevrons(0,0);
		self.WireCharters = "A-Z1-9@#!";
		if (self:GetGateAddress():find("[0]")) then self:SetGateAddress("");
		elseif (self:GetGateAddress()!="") then
			for _,v in pairs(ents.FindByClass("stargate_*")) do
				if (self.Entity != v.Entity and v.IsStargate and v:GetClass()!="stargate_supergate" and v:GetGateAddress()!="") then
					local address, a = self:GetGateAddress(), string.Explode("",v:GetGateAddress());
					if (address:find(a[1]) and address:find(a[2]) and address:find(a[3]) and address:find(a[4]) and address:find(a[5]) and address:find(a[6])) then self:SetGateAddress(""); end
				end
			end
		end
	end
	if (reload) then
		StarGate.ReloadSystem(groupsystem);
	end
end

function ENT:GateWireInputs(groupsystem)
	-- AGP: "Activate chevron numbers" as on the other gates (was "...number": TriggerInput below never matched)
	self:CreateWireInputs("Dial Address","Dial String [STRING]","Dial Mode","Start String Dial","Close","Disable Autoclose","Transmit [STRING]","Activate chevron numbers [STRING]","Set Point of Origin","Disable Menu","Event Horizon Type [STRING]","Event Horizon Color [VECTOR]","TargetGate [ENTITY]","Switch Gate",unpack(self.AGPConcept and {"Steel Sheet Shut","Steel Sheet Toggle"} or {}));
end

function ENT:GateWireOutputs(groupsystem)
	self:CreateWireOutputs("Active","Open","Inbound","Chevron","Chevron Locked","Chevrons [STRING]","Earth Point of Origin","Dialing Address [STRING]","Dialing Mode","Dialing Symbol [STRING]","Dialed Symbol [STRING]","Received [STRING]","Entities On Route",unpack(self.AGPConcept and {"Steel Sheet Shut"} or {}));
end

function ENT:WireOrigin()
	if (not self.Outbound and IsValid(self.Target)) then
		self:SetWire("Earth Point of Origin",self.Target:IsConceptDHD());
	else
		self:SetWire("Earth Point of Origin",self:IsConceptDHD());
	end
end

--################# Either allow the player to spawn this or not
function ENT:SpawnFunction(p,t)
	if (not t.Hit) then return end
	local e = ents.Create("stargate_tollan");
	e:SetPos(t.HitPos+Vector(0,0,90));
	e:Spawn();
	e:Activate();
	--################# Set correct angle for the spawned prop
	local ang = p:GetAimVector():Angle(); ang.p = 0; ang.r = 0; ang.y = (ang.y+180) % 360
	e:SetAngles(ang);
	e:SetGateGroup("M@");
	e:SetLocale(true);
	if (not e:CartersRamps(t)) then e:StandOnGround(t, p) end; -- put gate on carters ramps @Llapp; AGP: not on a ramp: on the ground (stargate_base)
	e:SetWire("Dialing Mode",-1);
	return e;
end

--################# Adds all chevrons @aVoN
function ENT:AddChevron()
	self.Chevron={};
	local pos = self.Entity:GetPos();
	local angForw = self.Entity:GetAngles():Up();
	local ang = self.Entity:GetAngles();
	for i=1,9 do
		local e = ents.Create("prop_dynamic_override");
		e:SetModel(self.Models.Chevron);
		e:SetParent(self.Entity);
		e:SetDerive(self.Entity); -- Derive Material/Color from "Parent"
		e:DrawShadow(false);
		e:SetPos(pos);
		local a = angForw*i*40;
		e:SetAngles(ang-Angle(a[1],a[2],a[3]));
		e:Spawn();
		e:Activate();
		if (i >= 6) then self.Chevron[i-2] = e;
		elseif (i <= 3) then self.Chevron[i] = e;
		elseif (i == 4) or (i == 5) then self.Chevron[i+4] = e;
		end
		e:SetDerive(self.Entity); -- Derive Material/Color from "Parent"
		-- (lit from the middle of the gate, like its ring: the two at the foot took their light in the ground and were black)
		if (e.SetLightingOriginEntity) then e:SetLightingOriginEntity(self.Entity) end
	end
end

-- AGP: the gate as it was sketched for season 3 (a flat stainless steel ring, plain bars for chevrons, star patterns etched
-- into 36 fields). Same gate, other models: dialling, wire and sounds stay as they are
local CONCEPT = "models/agp/gates/agp_tollan_concept_";
function ENT:AGPSetConcept()
	if (self.AGPConcept or not util.IsValidModel(CONCEPT.."base.mdl") or not self.Chevron) then return end
	self.AGPConcept = true;
	self.Models = { Base=CONCEPT.."base.mdl", Chevron=CONCEPT.."chevron.mdl", Face=CONCEPT.."face.mdl" };
	self:AGPNewBody(self.Models.Base);
	for i=1,9 do
		local c = self.Chevron[i];
		if (IsValid(c)) then
			local skin = c:GetSkin();
			c:SetModel(self.Models.Chevron);
			c:SetSkin(skin);
		end
	end
	self.Entity:SetNWBool("AGPConceptGate",true); -- (the places of the chevrons' light, the C menu: cl_init.lua, shared.lua)
	self:AGPAddFace();
	self:GateWireInputs(); -- (this gate has a sheet to control)
	self:GateWireOutputs();
end

-- The sketch's "face": a polished steel sheet closes the opening while the gate is off. As the horizon forms it melts from the
-- middle into the ring, and it flows back out of the ring when the gate is shut again (drawn by cl_init.lua, AGPDrawFace). The C menu takes it off (AGPNoFace).
-- Held shut (AGPFaceHeld) it stays before an open wormhole too and is the gate's iris: what comes against it is lost, and
-- everything that works an iris works it: the iris computer with its codes (GDO), Wire, Expression 2.
local FADE = 1;
local FRONT = 1.8;
function ENT:AGPAddFace()
	local f = ents.Create("prop_dynamic_override");
	f:SetModel(self.Models.Face);
	f:SetKeyValue("solid",6);
	f:SetPos(self.Entity:GetPos());
	f:SetAngles(self.Entity:GetAngles());
	f:SetParent(self.Entity);
	f:DrawShadow(false);
	f.NoDissolve = true;
	f.NotTeleportable = true;
	f.CDSIgnore = true;
	f:Spawn();
	f:Activate();
	f:SetDerive(self.Entity); -- Derive Material/Color from "Parent"
	f:SetNotSolid(true);
	f:SetNoDraw(true);
	self.AGPFace = f;
	self.AGPFaceIn = 0; -- 0: gone, 1: there
	self.AGPFaceSolid, self.AGPFaceWay = nil, nil;
	self.Entity:SetNWInt("AGPFaceIndex",f:EntIndex()); -- (the number: a player who gets the gate before its sheet keeps no entity)
	-- what an iris is asked and told by others
	local gate = self;
	f.AGPSheet = gate;
	f.IsIris = true;
	f.IsActivated = false;
	function f:IsBusy() return (self.AGPBusy or 0) > CurTime() end
	function f:Toggle() if (IsValid(gate) and not self:IsBusy()) then gate:AGPHoldFace(not self.IsActivated) end end
	function f:TrueActivate(open) if (IsValid(gate)) then gate:AGPHoldFace(not open) end end
	function f:TriggerInput(k,v)
		if (k == "Activate" and IsValid(gate)) then gate:AGPHoldFace(v >= 1) elseif (k == "Toggle" and v > 0) then self:Toggle() end
	end
	function f:HitIris() self:EmitSound("stargate/iris/hit"..table.Random({"","_2","_3","_4"})..".mp3",90,math.random(98,103)) end
	hook.Add("Tick",self,self.AGPFaceTick);
end

function ENT:AGPSetFace(on)
	self.AGPNoFace = not on or nil;
	self.Entity:SetNWBool("AGPNoFace",not on);
	if (not on) then self:AGPHoldFace(false) end
	if (on and self.AGPConcept and not IsValid(self.AGPFace)) then self:AGPAddFace() end -- (somebody took it away with a tool)
	self.AGPIrisNext = nil;
end

-- hold the sheet shut (true), or let it open by itself for a wormhole (false)
function ENT:AGPHoldFace(on)
	local f = self.AGPFace;
	if (not IsValid(f)) then return end
	on = on and f.IsIris and not self.AGPNoFace or false;
	if (f.IsActivated == on) then return end
	f.IsActivated = on;
	f.AGPBusy = CurTime()+FADE;
	self.AGPFaceNext = nil;
	self:SetWire("Steel Sheet Shut",on);
end

function ENT:AGPFaceTick()
	local f = self.AGPFace;
	if (not IsValid(f)) then return end
	if ((self.AGPIrisNext or 0) <= CurTime()) then -- with an iris from the Iris tool on the gate, that one is the gate's iris
		self.AGPIrisNext = CurTime()+0.5;
		local other = false;
		for _,v in ipairs(ents.FindInSphere(self.Entity:GetPos(),10)) do if (v.IsIris and v != f) then other = true end end
		if (other) then self:AGPHoldFace(false) end
		f.IsIris = not other and not self.AGPNoFace;
	end
	local want = not self.AGPNoFace and (f.IsActivated or not (self.IsOpen or IsValid(self.EventHorizon)));
	if (want and not self.AGPFaceSolid) then
		if ((self.AGPFaceNext or 0) > CurTime()) then return end
		self.AGPFaceNext = CurTime()+0.2;
		-- not into somebody who stands in the opening
		local own;
		for _,v in ipairs(ents.FindInSphere(self.Entity:GetPos(),110)) do
			if (v != self.Entity and v:GetParent() != self.Entity and not v.IsIris) then
				if (v:IsPlayer() and v:GetMoveType() != MOVETYPE_NOCLIP or v:IsNPC()) then
					local at = self.Entity:WorldToLocal(v:WorldSpaceCenter());
					if (math.abs(at.x) < math.min(v:BoundingRadius(),40)+4 and math.sqrt(at.y^2+at.z^2) < 100) then return end
				elseif (v:GetMoveType() == MOVETYPE_VPHYSICS and not v.IsRamp) then
					-- (what is frozen or built onto the gate stays where it is, and a floor under the gate does not reach into the opening)
					local phys = v:GetPhysicsObject();
					if (IsValid(phys) and phys:IsMotionEnabled()) then
						local at = self.Entity:WorldToLocal(v:NearestPoint(self.Entity:GetPos()));
						if (math.abs(at.x) < 6 and math.sqrt(at.y^2+at.z^2) < 80) then
							own = own or StarGate.GetConstrainedEnts(self.Entity) or {};
							if (not table.HasValue(own,v)) then return end
						end
					end
				end
			end
		end
	end
	if (want != (self.AGPFaceSolid == true)) then
		self.AGPFaceSolid = want;
		f:SetNotSolid(not want);
	end
	-- in the middle of the ring the horizon would hide it (that one is a little thicker): before a horizon, and while it is held
	-- shut, it stands this far forward in the ring, as an iris does
	local at = f.IsIris and (f.IsActivated or IsValid(self.EventHorizon)) and FRONT or 0;
	local x = f:GetLocalPos().x;
	if (math.abs(x-at) > 0.001) then
		f:SetLocalPos(Vector(self.AGPFaceIn == 0 and at or math.Approach(x,at,FRONT*engine.TickInterval()/FADE),0,0));
	end
	local now = math.Approach(self.AGPFaceIn,want and 1 or 0,engine.TickInterval()/FADE);
	if (now == self.AGPFaceIn) then return end
	-- the players' games are told once each way and count on by themselves: smooth on a slow server too
	if (self.AGPFaceWay != want) then
		self.AGPFaceWay = want;
		f:SetNWFloat("AGPWas",self.AGPFaceIn);
		f:SetNWFloat("AGPSince",CurTime());
		f:SetNWInt("AGPWay",want and 1 or -1);
	end
	self.AGPFaceIn = now;
	f:SetNoDraw(now == 0);
	local whole = now == 1;
	f:SetRenderMode(whole and RENDERMODE_NORMAL or RENDERMODE_TRANSALPHA);
	local col = self.Entity:GetColor();
	f:SetColor(Color(col.r,col.g,col.b,whole and 255 or 250)); -- (a little see-through for the engine, so it is drawn after what stands behind it)
end

--################# Activates or deactivates a chevron @aVoN
function ENT:ActivateChevron(chev,b)
	if(not (self and self.Chevron)) then return end;
	if(self.Chevron[chev]) then
		if(b) then
			if (IsValid(self.Chevron[chev])) then
				self.Chevron[chev]:Fire("skin",1);
				self.Entity:SetNWBool("chevron"..chev,true); -- Dynamic light of the chevron
			else
				self.Entity:Sparks(chev);
			    timer.Simple(0.1, function()
		            if (IsValid(self) and IsValid(self.SparkEnt)) then self.SparkEnt:Fire("StopSpark", "", 0) end
			    end);
			end
		else
			if (IsValid(self.Chevron[chev])) then self.Chevron[chev]:Fire("skin",0); end
			self.Entity:SetNWBool("chevron"..chev,false); -- Dynamic light of the chevron
		end
	end
end

--################# Wire input @aVoN / AlexALX
function ENT:TriggerInput(k,v,mobile,mdhd)
	self:TriggerInputDefault(k,v,mobile,mdhd);
	if(k == "Activate chevron numbers" and not self.NewActive and not self.WireManualDial) then
		if (v != "" and self:CheckEnergy(true,true)) then
			local chevs = v:gsub("[^0-9]",""):TrimExplode("");
			local sound = true;
			local act = false;
			local action = self.Sequence:New();
			for i=1,9 do
				if (chevs[i] and tonumber(chevs[i]) >= 1) then
					if (tonumber(chevs[i]) >= 2) then sound = false; end
					self:ActivateChevron(i,true);
					action:Add({f=self.SetChevrons,v={self,i,1},d=0.01}); -- Wire;
					act = true;
				else
					self:ActivateChevron(i,false);
					action:Add({f=self.SetChevrons,v={self,i,0},d=0.01}); -- Wire;
				end
			end
			self:RunActions(action);
			if (v!="000000000") then
				self.Entity:SetNWBool("ActChevronsL",true);
			else
				self.Entity:SetNWBool("ActChevronsL",false);
			end
			if (sound and act) then self:ChevronSound(7,true,true); end
		else
			for i=1,9 do
				self:ActivateChevron(i,false);
				self:SetChevrons(0,0);
			end
			self.Entity:SetNWBool("ActChevronsL",false);
		end
	elseif (k == "Steel Sheet Shut") then
		self:AGPHoldFace(v >= 1);
	elseif (k == "Steel Sheet Toggle") then
		if (v >= 1 and IsValid(self.AGPFace)) then self.AGPFace:Toggle() end
	elseif (k == "TargetGate") then

		if (IsValid(v)) then
			self.TargetGate = v
		else
			self.TargetGate = nil
		end
	-- elseif(k == "Pause Routing" and self.Active and IsValid(self.EventHorizon)) then
	-- elseif(k == "Resume Routing" and self.Active and IsValid(self.EventHorizon)) then
	elseif (k == "Switch Gate") then
		if (v >= 1) then -- AGP: any value >= 1, as on the SG-1 gate (was only 42; 42 still works)
			if (IsValid(self.TargetGate)) then
				self:ControlledJump(self.TargetGate)
			end
		end
	end
end

--################# Makes chevron 7 go up and down @aVoN
function ENT:Chevron7Animation(fast)
	-- Up and down animation
	local delay = 0.4;
	if(fast) then delay = 0 end;
end

--################# Chevron locking sound? @aVoN
function ENT:ChevronSound(chev,fast,inbound)
	if (fast and not IsValid(self.Chevron[chev])) then return end
	if (not fast and not IsValid(self.Chevron[7])) then return end
	local snd = self.Sounds.ChevronDHD; -- Fast dial with DHD
	if(not fast or inbound) then
		snd = self.Sounds.Inbound;
	end
	self.Entity:EmitSound(snd,90,math.random(85,105));
end

function ENT:Shutdown()
	if (IsValid(self.Entity)) then
		self.Entity:SetNWBool("ActChevronsL",false);
	end
end

function ENT:DialSlowTime(chevs,caller)
	local dly = 17
	if (chevs==8) then dly = 19;
	elseif (chevs==9) then dly = 21 end
	if (caller.EventHorizonData.OpeningDelay>self.EventHorizonData.OpeningDelay) then
		dly = dly - (caller.EventHorizonData.OpeningDelay-self.EventHorizonData.OpeningDelay)
	end
	dly = dly - caller.DialFastTime
	return dly                 
end 

if (StarGate and StarGate.CAP_GmodDuplicator) then
	duplicator.RegisterEntityClass( "stargate_tollan", function(ply,data)
		local e = StarGate.CAP_GmodDuplicator(ply,data);
		-- AGP: the sketched look at once, before anything is welded to it (a new model gets a new physics body)
		local info = istable(data.EntityMods) and data.EntityMods.StarGateExtraDupeInfo;
		if (IsValid(e) and istable(info) and info.AGPConcept) then e:AGPSetConcept() end
		return e;
	end, "Data" )
end