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

	Movie Stargate for Garry's Mod
	File modified By AlexALX
	(c) 2010 by http://alex-php.net/
*/

--################# HEADER #################
if (StarGate==nil or StarGate.CheckModule==nil or not StarGate.CheckModule("extra")) then return end
--################# Include
AddCSLuaFile("cl_init.lua");
AddCSLuaFile("shared.lua");
include("shared.lua");
include("modules/dialling.lua");
include("modules/wire_dial.lua");
--################# Defines
-- Models
ENT.Models = {
	Base="models/Madman07/Stargate/base_movie.mdl",
	Ring="models/Madman07/Stargate/ring_sg1.mdl",
	Chevron="models/Madman07/Stargate/chevron.mdl",
	ChevronMovie="models/Madman07/Stargate/chevron_movie.mdl",
}
-- Sounds
ENT.SoundsBak = {
	Open=Sound("AlexALX/stargate/movie/open.mp3"),
	Travel=Sound("stargate/gate_travel.mp3"),
	Close=Sound("AlexALX/stargate/movie/close.mp3"),
	ChevronDHD=Sound("stargate/chevron_dhd.mp3"),
	Inbound=Sound("stargate/chevron_incoming.mp3");
	Chevron={Sound("AlexALX/stargate/movie/locked.mp3"),Sound("AlexALX/stargate/movie/unlocked.mp3")},
	Lock=Sound("AlexALX/stargate/movie/lock.mp3"),
	LockDHD=Sound("stargate/chevron_lock_dhd.mp3"),
	Fail=Sound("stargate/dial_fail_nc.mp3"),
	Slow=Sound("AlexALX/stargate/gate_roll_long.wav"),
	Chev9Dial=Sound("stargate/universe/fail3.wav"),
	OnButtonLock=Sound("stargate/stargate/dhd/dhd_usual_dial.wav"),
}

ENT.SoundsClassic = {
	Open=Sound("stargate/sg1/open.mp3"),
	Travel=Sound("stargate/gate_travel.mp3"),
	Close=Sound("stargate/stargate/eh/eh_usual_close.wav"),
	ChevronDHD=Sound("stargate/chevron_dhd.mp3"),
	Inbound=Sound("stargate/chevron_incoming.mp3");
	Lock=Sound("stargate/chevron_lock.mp3"),
	LockDHD=Sound("stargate/chevron_lock_dhd.mp3"),
	Fail=Sound("stargate/dial_fail_sg1.mp3"),
	Fail_NC=Sound("stargate/dial_fail_nc.mp3"),
	Slow=Sound("AlexALX/stargate/gate_roll_long.wav"),
	Chev9Dial=Sound("stargate/universe/fail3.wav"),
	OnButtonLock=Sound("stargate/stargate/dhd/dhd_usual_dial.wav"),
}

ENT.Sounds = ENT.SoundsBak;

ENT.SGCChevron = {
	Sound("AlexALX/stargate/movie/sgc_chevron.mp3"),
	Sound("AlexALX/stargate/movie/sgc_chevron2.mp3")
}

ENT.SGCLock = {
	Sound("stargate/sg1/lock.mp3"),
	Sound("stargate/sg1/lock_2.mp3"),
	Sound("stargate/sg1/lock_3.mp3"),
}

ENT.ButtChevSounds = {
	Sound("stargate/chevron/chev_usual_1.wav"),
	Sound("stargate/chevron/chev_usual_2.wav"),
	Sound("stargate/chevron/chev_usual_3.wav"),
	Sound("stargate/chevron/chev_usual_4.wav"),
	Sound("stargate/chevron/chev_usual_5.wav"),
	Sound("stargate/chevron/chev_usual_6.wav"),
	Sound("stargate/chevron/chev_usual_7.wav")
}

--################# Added by AlexALX

ENT.SymbolsLockGroup = {
	["?"] = 0,		[0] = 9,
	J = 18,			K = 27,
	N = 36,  		T = 45,
	R = 54,			[3] = 63,
	M = 72,			B = 81,
	Z = 90,			X = 99,
	["*"] = 108, -- not exists on dhd
	H = 117,  		[6] = 126,
	[9] = 135,		I = 144,
	G = 153,		P = 162,
	L = 171,		["#"] = 180,
	["@"] = 189,	Q = 198,
	F = 207,  		S = 216,
	[1] = 225,		E = 234,
	[4] = 243,		A = 252,
	U = 261,  		[8] = 270,
	[5] = 279,		O = 288,
	C = 297,    	W = 306,
	[7] = 315,		[2] = 324,
	Y = 333,    	V = 342,
	D = 351,
}

ENT.SymbolsLockConceptGroup = {
	["#"] = 0,		[0] = 9,
	J = 18,			K = 27,
	N = 36,  		T = 45,
	R = 54,			[3] = 63,
	M = 72,			B = 81,
	Z = 90,			X = 99,
	["*"] = 108, -- not exists on dhd
	H = 117,  		[6] = 126,
	[9] = 135,		I = 144,
	G = 153,		P = 162,
	L = 171,		["?"] = 180,
	["@"] = 189,	Q = 198,
	F = 207,  		S = 216,
	[1] = 225,		E = 234,
	[4] = 243,		A = 252,
	U = 261,  		[8] = 270,
	[5] = 279,		O = 288,
	C = 297,    	W = 306,
	[7] = 315,		[2] = 324,
	Y = 333,    	V = 342,
	D = 351,
}

ENT.SymbolsLockGalaxy = {
	["?"] = 0,		["!"] = 9,
	J = 18,			K = 27,
	N = 36,  		T = 45,
	R = 54,			[3] = 63,
	M = 72,			B = 81,
	Z = 90,			X = 99,
	["*"] = 108, -- not exists on dhd
	H = 117,  		[6] = 126,
	[9] = 135,		I = 144,
	G = 153,		P = 162,
	L = 171,		["#"] = 180,
	["@"] = 189,	Q = 198,
	F = 207,  		S = 216,
	[1] = 225,		E = 234,
	[4] = 243,		A = 252,
	U = 261,  		[8] = 270,
	[5] = 279,		O = 288,
	C = 297,    	W = 306,
	[7] = 315,		[2] = 324,
	Y = 333,    	V = 342,
	D = 351,
}

ENT.SymbolsLockConceptGalaxy = {
	["#"] = 0,		["!"] = 9,
	J = 18,			K = 27,
	N = 36,  		T = 45,
	R = 54,			[3] = 63,
	M = 72,			B = 81,
	Z = 90,			X = 99,
	["*"] = 108, -- not exists on dhd
	H = 117,  		[6] = 126,
	[9] = 135,		I = 144,
	G = 153,		P = 162,
	L = 171,		["?"] = 180,
	["@"] = 189,	Q = 198,
	F = 207,  		S = 216,
	[1] = 225,		E = 234,
	[4] = 243,		A = 252,
	U = 261,  		[8] = 270,
	[5] = 279,		O = 288,
	C = 297,    	W = 306,
	[7] = 315,		[2] = 324,
	Y = 333,    	V = 342,
	D = 351,
}

--################# SENT CODE ###############

--################# Init @aVoN
function ENT:Initialize()
	util.PrecacheModel(self.Models.Base);
	util.PrecacheModel(self.Models.Chevron);
	util.PrecacheModel(self.Models.Ring);
	util.PrecacheModel(self.Models.ChevronMovie);
	self.Entity:SetModel(self.Models.Base);
	self.Entity:PhysicsInit(SOLID_VPHYSICS);
	self.Entity:SetMoveType(MOVETYPE_VPHYSICS);
	self.Entity:SetSolid(SOLID_VPHYSICS);
	self.BaseClass.Initialize(self); -- BaseClass Initialize call
	self.DiallingSymbol = "";
	self.DiallingChevron = "";
	self.RingSymbol = "";
	self.RingSymbol7Chev = "";
	self.RingSpeed = 0;
	self.RingDir = -1;
	self.ClassicMode = false;
	self.LightMode = false;
	self:AddRing();
	self:AddChevron();
	self.IsConcept = false;
	self.RingInbound = false;
	self.ChevLight = false;
	self.Classic = false;
	hook.Add("Tick", self, self.RingTickMovie);

	-- Cache for tickrate rate calculations, save some CPU time
	self.tickRateRelation = 66.666668156783 / (1 / engine.TickInterval())
	self.tickSlowDial = self:tickRateCalc(17,0.4)
	self.tickSlowerDial = self:tickRateCalc(17,2)
end

function ENT:tickRateCalc(inBetween,diff)
	-- Adjusting ranges to actually be big enough so it works with the set Tickrate.
	local n = inBetween + diff * self.tickRateRelation
	local n2 = inBetween - diff * self.tickRateRelation
	
	return {n,n2}
end 

--#################  Called when stargate_group_system changed
function ENT:ChangeSystemType(groupsystem,reload)
	local delay = 3.5
	if (reload) then delay = 1.5 end
	if (groupsystem) then
		if (self.GateSpawnerSpawned) then
			timer.Simple(delay, function()
				if (IsValid(self)) then
					self:GateWireInputs(groupsystem);
				end
			end)
			timer.Simple(2.25, function()
				if (IsValid(self)) then
					self:GateWireOutputs(groupsystem);
					self:SetWire("Dialing Mode",-1);
					self:SetChevrons(0,0);
				end
			end)
		else
			self:GateWireInputs(groupsystem);
			self:GateWireOutputs(groupsystem);
			self:SetWire("Dialing Mode",-1);
			self:SetChevrons(0,0);
		end
		self.SymbolsLock = self.SymbolsLockGroup;
		self.SymbolsLockConcept = self.SymbolsLockConceptGroup;
		self.WireCharters = "A-Z0-9@#";
	else
		if (self.GateSpawnerSpawned) then
			timer.Simple(delay, function()
				if (IsValid(self)) then
					self:GateWireInputs(groupsystem);
				end
			end)
			timer.Simple(2.25, function()
				if (IsValid(self)) then
					self:GateWireOutputs(groupsystem);
					self:SetWire("Dialing Mode",-1);
					self:SetChevrons(0,0);
				end
			end)
		else
			self:GateWireInputs(groupsystem);
			self:GateWireOutputs(groupsystem);
			self:SetWire("Dialing Mode",-1);
			self:SetChevrons(0,0);
		end
		self.SymbolsLock = self.SymbolsLockGalaxy;
		self.SymbolsLockConcept = self.SymbolsLockConceptGalaxy;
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
	self:CreateWireInputs("Dial Address","Dial String [STRING]","Dial Mode","Start String Dial","Close","Disable Autoclose","Transmit [STRING]","Chevron Light","Classic Mode","Rotate Ring","Ring Speed Mode","Chevron Encode","Chevrons Lock","Encode Symbol [STRING]","Lock Symbol [STRING]","Activate chevron numbers [STRING]","SGC Type","Set Point of Origin","Film Symbols","Disable Menu","Event Horizon Type [STRING]","Event Horizon Color [VECTOR]","TargetGate [ENTITY]","Switch Gate","Pause Routing","Resume Routing");
end

function ENT:GateWireOutputs(groupsystem)
	self:CreateWireOutputs("Active","Open","Inbound","Chevron","Chevron Locked","Chevrons [STRING]","Ring Symbol [STRING]","Ring Rotation","Ring Chev7 Symbol [STRING]","Earth Point of Origin","Dialing Address [STRING]","Dialing Mode","Dialing Symbol [STRING]","Dialed Symbol [STRING]","SGC Type","Received [STRING]","Entities On Route");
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
	local e = ents.Create("stargate_movie");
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

--################# Creates the ring for the gate @aVoN
function ENT:AddRing()
	local pos = self.Entity:GetPos();
	local e = ents.Create("func_rotating");
	e:SetKeyValue("spawnflags",4 + 16); -- rotate around x-axis
	e:SetKeyValue("rendermode",10); -- dont draw,or the game crashes on touch
	e:SetKeyValue("maxspeed",30);
	e:SetKeyValue("friction",100);
	e:SetModel(self.Models.Ring);  -- Dummy model, or the game crashes if you touch the func_rotating
	e:SetParent(self.Entity);
	e:SetPos(pos);
	e:Spawn();
	e:Activate();
	self.Ring = e;
	self.Ring.Entity = e;
	self:SetNWEntity("EntRing",e)
	--Spawn the "real" ring (model)
	local e = ents.Create("prop_dynamic_override");
	e:SetModel(self.Models.Ring);
	e:SetKeyValue("solid",0);
	e:SetPos(pos);
	e:SetParent(self.Ring);
	e:SetDerive(self.Entity); -- Derive Material/Color from "Parent"
	e:DrawShadow(false);
	e:Spawn();
	e:Activate();
end

-- AGP: the gate as it was first drawn for the 1994 film (black teeth over brown fields, a tread round the rim, a bar down
-- the top). Same gate, other models: same size, chevrons, symbols and ring, so dialling, wire and sounds stay as they are
local CONCEPT = "models/agp/gates/agp_movie_concept_";
function ENT:AGPSetConcept()
	if (self.AGPConcept or not util.IsValidModel(CONCEPT.."rim_a.mdl") or not IsValid(self.Ring) or not self.Chevron) then return end
	self.AGPConcept = true;
	self.Models = { Base=CONCEPT.."frame.mdl", Ring=CONCEPT.."ring.mdl", Chevron=CONCEPT.."pair.mdl", ChevronMovie=CONCEPT.."holder.mdl", Rim=CONCEPT.."rim_a.mdl", RimB=CONCEPT.."rim_b.mdl" };
	self:AGPNewBody(self.Models.Base);
	for _,c in pairs(self.Ring:GetChildren()) do
		if (IsValid(c) and c:GetClass():find("^prop_dynamic")) then
			c:SetModel(self.Models.Ring);
			self.AGPGlyphs = c;
		end
	end
	for i=1,9 do
		local c = self.Chevron[i];
		if (IsValid(c)) then
			local skin = c:GetSkin();
			c:SetModel(i==7 and self.Models.ChevronMovie or self.Models.Chevron);
			c:SetSkin(skin);
		end
	end
	if (IsValid(self.Chevron[7])) then self.Chevron[7]:DrawShadow(true) end
	self:AGPAddRim();
	self.Entity:SetNWBool("AGPConceptGate",true); -- (the places of the chevrons' light: cl_init.lua)
	self:TriggerInput("Film Symbols",1); -- (its ring has no others)
	self:TriggerInput("Chevron Light",1); -- points and clamp light up when they grip, as drawn (a copy or a gate spawner's gate with its lights off: they switch it off again)
end

-- The drawn gate turns as a whole, held in the clamp at its top (a player's find in the drawing: it looks like a clamp on a gear). Its
-- rim with tread and 40 teeth is one piece with the ring: a tooth on each border of the ring's 40 fields, so each symbol stands
-- between two teeth. Those two are its chevron: when it locks under the clamp they grip it. The clamp (chevron 7) and the hoop stand
-- still. Teeth that belong to a chevron are left out of the rim (body groups) and shown by the chevron's own model instead.
-- TOOTH_AT: where chevron 1-9 stands on a gate at rest, degrees from the top
local TOOTH_AT = {40,80,120,240,280,320,0,160,200};
local FIELD, FIELDS = 9, 40; -- degrees of a field, fields round the ring
local REST_SPEED = 12; -- degrees a second, for a rim that rests beside a field (a copy, an old save)
local BRAKE = 55; -- degrees a second, each second: how the gate stops

function ENT:AGPRimPart(mdl,parent)
	local e = ents.Create("prop_dynamic_override");
	e:SetModel(mdl);
	e:SetKeyValue("solid",0);
	e:SetPos(self.Entity:GetPos());
	e:SetAngles(parent:GetAngles());
	e:SetParent(parent);
	e:SetDerive(self.Entity); -- Derive Material/Color from "Parent"
	e:DrawShadow(false);
	e:Spawn();
	e:Activate();
	e:SetLocalPos(vector_origin);
	e:SetLocalAngles(angle_zero);
	return e;
end

function ENT:AGPAddRim()
	local rim = self:AGPRimPart(self.Models.Rim,self.Ring); -- (no shadow: a turning one flickered on the ground. The standing frame throws it)
	self.AGPRim = rim;
	self.AGPRimB = self:AGPRimPart(self.Models.RimB,rim); -- (teeth 20-39: a model takes no more than about 30 switches)
	self.AGPSlip = 0;     -- how far the rim and the symbols stand from the ring's own angle, less than half a field
	self.AGPNamed = {};   -- chevrons that have their place in this dialling
	self.AGPFieldOf = {}; -- chevron -> field between its two teeth
	self.AGPTurns = {};   -- chevrons, the one named last at the end: a tooth between two chevrons belongs to the later one
	self.AGPPair = {};
	for c=1,9 do
		local t = self.Chevron[c];
		if (c == 7) then t = self:AGPRimPart(self.Models.Chevron,rim); t:Fire("skin",6) end -- (chevron 7 is the clamp; its symbol has two teeth too)
		if (IsValid(t)) then
			t:SetParent(rim);
			t:SetLocalPos(vector_origin);
			self.AGPPair[c] = t;
			self:AGPNameTeeth(c,self:AGPFieldAt(TOOTH_AT[c]),true);
		end
	end
	self:AGPDealTeeth();
	self.Entity:SetNWInt("AGPRimIndex",rim:EntIndex()); -- (the chevrons' light: cl_init.lua. The number: a player who got the gate before its rim kept no entity)
end

-- the field that stands so many degrees from the top now, or will as soon as the gate has stopped
function ENT:AGPFieldAt(deg)
	return math.Round(((self.AGPGoal or self.Ring:GetLocalAngles().r+self.AGPSlip)+deg)/FIELD)%FIELDS;
end

-- the two teeth beside this field are this chevron now
function ENT:AGPNameTeeth(chev,field,later)
	self.AGPFieldOf[chev] = field;
	table.RemoveByValue(self.AGPTurns,chev);
	table.insert(self.AGPTurns,chev);
	if (IsValid(self.AGPPair[chev])) then self.AGPPair[chev]:SetLocalAngles(Angle(0,0,-field*FIELD)) end
	self.Entity:SetNWInt("AGPField"..chev,field);
	if (not later) then self:AGPDealTeeth() end
end

-- shows each tooth once: at its chevron, or on the rim. Tooth k stands between field k and k+1
function ENT:AGPDealTeeth()
	local owner = {};
	for _,c in ipairs(self.AGPTurns) do
		local f = self.AGPFieldOf[c];
		if (IsValid(self.AGPPair[c])) then owner[(f-1)%FIELDS], owner[f] = c, c end
	end
	for k=0,FIELDS-1 do
		local part = k < 20 and self.AGPRim or self.AGPRimB;
		if (IsValid(part)) then
			local bg = part:FindBodygroupByName("tooth"..k);
			if (bg >= 0) then part:SetBodygroup(bg,owner[k] and 1 or 0) end
		end
	end
	for c,t in pairs(self.AGPPair) do
		if (IsValid(t)) then
			local f = self.AGPFieldOf[c];
			t:SetBodygroup(t:FindBodygroupByName("left"),owner[(f-1)%FIELDS] == c and 0 or 1);
			t:SetBodygroup(t:FindBodygroupByName("right"),owner[f] == c and 0 or 1);
		end
	end
end

-- nothing is dialled and nothing is lit: chevron 1-9 are again the teeth nearest to the usual places of a gate
function ENT:AGPTeethHome()
	if (self.Active or self.NewActive or self.WireManualDial or self.IsOpen) then return false end
	for c=1,9 do
		if (self.Entity:GetNWBool("chevron"..c,false) or IsValid(self.Chevron[c]) and self.Chevron[c]:GetNWString("ChevAnim") == "chevlocked") then return false end
	end
	self.AGPNamed, self.AGPSymbolUp = {}, nil;
	for c,deg in ipairs(TOOTH_AT) do self:AGPNameTeeth(c,self:AGPFieldAt(deg),true) end
	self:AGPDealTeeth();
	return true;
end

-- a chevron begins to lock. Dialled slowly or by hand its symbol stands under the clamp: the teeth beside it are this chevron.
-- Dialled fast (or called) the chevrons stay where they are and only the last one is under the clamp
function ENT:AGPTopTeeth(chev)
	if (not self.AGPRim or not self.AGPPair[chev] or self.AGPNamed[chev]) then return end
	if (chev != 7 and not self.AGPSymbolUp and not self.WireManualDial) then return end
	self.AGPNamed[chev] = true;
	self:AGPNameTeeth(chev,self:AGPFieldAt(0));
end

-- what the teeth beside the last symbol do along with the clamp, and the clamp along with the teeth of the others
function ENT:AGPGrip(chev,input,value,delay)
	if (not self.AGPRim) then return end
	local t = self.AGPPair[7];
	if (chev != 7) then t = self.AGPNamed[chev] and tostring(value):find("^LockUnlock") and self.Chevron[7] or nil end
	if (IsValid(t)) then t:Fire(input,value,delay or 0) end
end

-- a stopped ring that turns on (it does after a very short way): stopped again
function ENT:AGPHoldRing()
	local gate, ring = self.Entity, self.Ring;
	for _,t in ipairs({0.05,0.15,0.3}) do
		timer.Simple(t,function()
			if (IsValid(gate) and IsValid(ring) and not gate.AGPRingOn) then ring:Fire("stop","",0) end
		end);
	end
end

-- how far the gate still turns when it is told to stop now
function ENT:AGPStopWay()
	local v = self.AGPSpeed or 0;
	return v*v/(2*BRAKE)+(v > 1 and 2.2 or 0);
end

-- by hand (Wire): the angle the gate would stop at now
function ENT:AGPStopAngle()
	return self.Ring:GetLocalAngles().r+self.AGPSlip+(self.AGPTurnDir or 1)*self:AGPStopWay();
end

-- The ring is told to stop: it coasts, and never to the same place. What is seen brakes evenly instead and stands still exactly
-- with the wanted symbol under the clamp ("want": the symbol's angle; none: the next field), never past it and back
function ENT:AGPStopAt(want)
	if (not IsValid(self.AGPRim) or self.AGPGoal and not want) then return end
	local at, dir = self.Ring:GetLocalAngles().r+self.AGPSlip, self.AGPTurnDir or 1;
	local way = want and math.AngleDifference(want,at)*dir;
	if (not way or way <= 0) then
		local v = self.AGPSpeed or 0;
		if (v < 1) then want = math.Round(at/FIELD)*FIELD;
		else want = dir*math.ceil((at*dir+v*v/(2*BRAKE))/FIELD-0.001)*FIELD end
		way = math.max((want-at)*dir,0);
	end
	self.AGPGoal = math.NormalizeAngle(want);
	self.AGPSpeed = self.AGPSpeed or 0;
	self.AGPGoalSpeed = math.max(self.AGPSpeed,way*1.8); -- (it stands before the clamp grips, 0.97 seconds from now)
	self.AGPBrake = math.max(BRAKE,way > 0.1 and self.AGPGoalSpeed^2/(2*way) or BRAKE);
end

-- a symbol's angle on this ring, and the symbol that comes to stand under the clamp (turned by hand, it is the one to be taken)
function ENT:AGPSymbolAngle(k)
	local symbols = self.IsConcept and self.SymbolsLockConcept or self.SymbolsLock;
	return tonumber(symbols[tonumber(k) or k]);
end
function ENT:AGPNameSymbol()
	local name = "";
	for k,v in pairs(self.IsConcept and self.SymbolsLockConcept or self.SymbolsLock) do
		if (math.abs(math.AngleDifference(tonumber(v) or 999,self.AGPGoal)) < 1) then name = tostring(k) end
	end
	self.RingSymbol, self.RingSymbol7Chev = name, name;
	self.Entity:SetWire("Ring Symbol",name);
	self.Entity:SetWire("Ring Chev7 Symbol",name);
end

function ENT:AGPTurnTick()
	if (not IsValid(self.AGPRim)) then return end
	local dt = engine.TickInterval();
	local ring = self.Ring:GetLocalAngles().r;
	local d = math.AngleDifference(ring,self.AGPRingWas or ring);
	self.AGPRingWas = ring;
	local slip = self.AGPSlip;
	if (self.AGPRingOn) then
		-- it turns with the ring; what was left between the two goes away on the move, never against the way it turns
		self.AGPGoal = nil;
		if (math.abs(d) > 0.001) then
			slip = math.Approach(slip,0,math.abs(d)*0.6);
			self.AGPTurnDir = d > 0 and 1 or -1;
		end
		self.AGPSpeed = math.abs(d+slip-self.AGPSlip)/dt;
	else
		if (not self.AGPGoal) then self:AGPStopAt() end
		local at = ring-d+self.AGPSlip; -- (what was seen a moment ago)
		local way = math.AngleDifference(self.AGPGoal,at);
		local left = math.abs(way);
		local v = REST_SPEED;
		if (way*(self.AGPTurnDir or 1) > 0 and self.AGPGoalSpeed > 1) then
			v = math.min(math.Approach(self.AGPSpeed,self.AGPGoalSpeed,150*dt),math.sqrt(2*self.AGPBrake*left));
			v = math.max(v,1);
		end
		local step = math.min(v*dt,left);
		self.AGPSpeed = step/dt;
		slip = math.AngleDifference(at+(way > 0 and step or -step),ring);
	end
	if (self.AGPSlip != slip) then
		self.AGPSlip = slip;
		local a = Angle(0,0,slip);
		self.AGPRim:SetLocalAngles(a);
		if (IsValid(self.AGPGlyphs)) then self.AGPGlyphs:SetLocalAngles(a) end
	end
	self.AGPTurning = self.AGPRingOn or self.AGPSpeed > 0;
	if (self.AGPTurning) then self.AGPAway = true;
	elseif (self.AGPAway and self:AGPTeethHome()) then self.AGPAway = nil end
end

function ENT:ActivateRingSound(pitch)
 	util.PrecacheSound(self.Sounds.Slow);
	self.RingSound = CreateSound(self.Entity, self.Sounds.Slow);
	self.RingSound:ChangePitch(pitch,0);
   	self.RingSound:SetSoundLevel(94);
	self.RingSound:PlayEx(1,pitch);
end

--################# Makes it rotate or stop @aVoN
function ENT:ActivateRing(b,classic,loop,fast,dir)
	if(not IsValid(self.Ring)) then return end;
	self.AGPRingOn = b;
	if (b and self.AGPClampLit) then -- it let go
		self.AGPClampLit = nil;
		if (IsValid(self.Chevron[7]) and not self.Entity:GetNWBool("chevron7",false)) then self.Chevron[7]:Fire("skin",2) end
	end
	if(b) then
		if (not fast) then
			self.IsConcept = self:IsConceptDHD();
			self:SetWire("Earth Point of Origin",self.IsConcept);
		end
		local pitch = 97;
		if (not loop) then
			self.Ring.Entity:SetKeyValue("maxspeed",30);
			self.Ring.Entity:SetKeyValue("spawnflags",4 + 16);
		else
			self.Ring.Entity:SetKeyValue("spawnflags",4);
			if (self.RingSpeed == 1) then
				self.Ring.Entity:SetKeyValue("maxspeed",30);
			elseif (self.RingSpeed == 2) then
				self.Ring.Entity:SetKeyValue("maxspeed",45);
				pitch = 102;
			elseif (self.RingSpeed == 3) then
				self.Ring.Entity:SetKeyValue("maxspeed",60);
				pitch = 106;
			elseif (self.RingSpeed == -1) then
				self.Ring.Entity:SetKeyValue("maxspeed",7.5);
				pitch = 93;
			else
				self.Ring.Entity:SetKeyValue("maxspeed",15);
				pitch = 95;
			end
		end
		self:ActivateRingSound(pitch);
		if (not dir or self.RingDir!=dir) then
			if (self.RingDir==1) then self.RingDir = -1; else self.RingDir = 1 end
			self.Ring:Fire("Reverse","",0); -- Reverse direction first
		end
		self.Ring:Fire("start","",0);
		self.Entity:SetWire("Ring Rotation",self.RingDir);
		if (loop or loop==nil) then
			self.Ring.WireMoving = true;
		end
	else
		if (self.AGPRim) then
			local hand = self.Ring.WireMoving and self.WireEncodeSymbol == "" and self.WireLockSymbol == "";
			if (not self.AGPGoal) then self:AGPStopAt(hand and self.RingSymbol7Chev != "" and self:AGPSymbolAngle(self.RingSymbol7Chev) or nil) end
			if (hand) then self:AGPNameSymbol() end
		end
		if (self.RingSound and not loop) then
			self.RingSound:Stop();
			self.Entity:SetWire("Ring Rotation",0);
		end
		self.Ring:Fire("stop","",0);
		self:AGPHoldRing();
		self.Ring.Moving = false;
		self.Ring.WireMoving = false;
		self.WireEncodeSymbol = "";
		self.WireLockSymbol = "";
		self.Entity:SetNWBool("ActRotRingL",false);
	end
end

function ENT:SetRingMoving()
	if (IsValid(self.Ring)) then
		self.Ring.Moving = true;
	end
end

function ENT:StopRingSound()
	if (self.RingSound) then
		self.RingSound:Stop();
		self.Entity:SetWire("Ring Rotation",0);
	end
end

-- Damn, I spent the whole day and night for calculating this formula.
function ENT:StopFormula(y,x,n,n2)
	if (y==nil or x==nil) then return end
	local stop = false;
	local b,c;
	if (self.RingDir==-1) then
		if (x<n) then
			b = 360-(n-x);
			if (x<n2) then
				c = 360-(n2-x);
				if (y >= b and y <= c) then stop = true; end
			else
				c = x-n2;
				if (y >= b and c <= y) then stop = true; end
			end
		else
			b = x-n;
			c = x-n2;
			if (y >= b and y <= c) then stop = true; end
		end
	elseif(self.RingDir==1) then
		local b
		if (x>=(360-n)) then
			b = (x+n)-360;
			if (x>=(360-n2)) then
				c = (x+n2)-360;
				if (y <= b and y >= c) then stop = true; end
			else
				c = x+n2;
				if (y <= b and c >= y) then stop = true; end
			end
		else
			b = x+n;
			c = x+n2;
			if (y <= b and y >= c) then stop = true; end
		end
	end
	return stop;
end

--################# Think function added by AlexALX
function ENT:RingTickMovie()
		if (IsValid(self.Ring)) then
			if (self.AGPRim) then self:AGPTurnTick() end -- AGP: the drawn gate turns as a whole, all its symbols lock at the top
			if (self.Outbound and self.Ring.Moving and self.DiallingSymbol != "" and self.DiallingChevron != "") then
				local angle = tonumber(math.NormalizeAngle(self.Ring.Entity:GetLocalAngles().r))+3;
				local isconcept = self.IsConcept;
				if (angle<0) then angle = angle+360; end
				local angle2 = angle;
				local symbols = self.SymbolsLock;
				if (isconcept) then symbols = self.SymbolsLockConcept; end
				local need = tonumber(symbols[tonumber(self.DiallingSymbol) or self.DiallingSymbol]);
				if (!need) then self:AbortDialling(); self.Ring.Moving = false; else
					need = need+3;
					local chevron = self.AGPRim and 7 or tonumber(self.DiallingChevron);
					if (chevron <= 3) then
						need = need - (40*chevron);
					elseif (chevron >= 4 and chevron < 7) then
						need = need - (40*(chevron+2));
					elseif (chevron == 8) then
						need = need - (40*4);
					elseif (chevron == 9) then
						need = need - (40*5);
					end
					if (need<0) then need = need+360; end
					local stop = self:StopFormula(angle,need,self.tickSlowDial[1],self.tickSlowDial[2]); --(angle >= need-0.3 and angle <= need+0.3);
					if (stop and not self.Shutingdown) then
						if (self.AGPRim) then self:AGPStopAt(need-3) end
						self.Entity:ActivateRing(false,false,true);
						self.AGPSymbolUp = true;
						self.Entity:DHDSetAllBusy();
						self.Ring.Moving = false;
						self.Entity:PauseActions(true);
					end
					if (chevron <= 3) then
						angle2 = angle2 + (40*chevron);
					elseif (chevron >= 4 and chevron < 7) then
						angle2 = angle2 + (40*(chevron+2));
					elseif (chevron == 8) then
						angle2 = angle2 + (40*4);
					elseif (chevron == 9) then
						angle2 = angle2 + (40*5);
					end
					if (angle2>=360) then angle2 = angle2-360; end
					local reset = true;
					local reset2 = true;
					for k, v in pairs(symbols) do
						v = v+3;
						local symbol = self:StopFormula(angle2,v,self.tickSlowerDial[1],self.tickSlowerDial[2]);
						if (symbol) then
							self.Entity:SetWire("Ring Symbol",tostring(k)); -- Wire
							self.RingSymbol = tostring(k);
							reset = false;
						end
						local symbol2 = self:StopFormula(angle,v,self.tickSlowerDial[1],self.tickSlowerDial[2]);
						if (symbol2) then
							self.Entity:SetWire("Ring Chev7 Symbol",tostring(k)); -- Wire
							self.RingSymbol7Chev = tostring(k);
							reset2 = false;
						end
					end
					if (reset and self.RingSymbol != "") then
						self.Entity:SetWire("Ring Symbol",""); -- Wire
						self.RingSymbol = "";
					end
					if (reset2 and self.RingSymbol7Chev != "") then
						self.Entity:SetWire("Ring Chev7 Symbol",""); -- Wire
						self.RingSymbol7Chev = "";
					end
				end
			end
			if (self.Ring.WireMoving and (self.WireEncodeSymbol!="" or self.WireLockSymbol!="")) then
				local angle = tonumber(math.NormalizeAngle(self.Ring.Entity:GetLocalAngles().r))--+3;
				local isconcept = self.IsConcept;
				if (angle<0) then angle = angle+360; end
				local angle2 = angle;
				local symbols = self.SymbolsLock;
				if (isconcept) then symbols = self.SymbolsLockConcept; end
				local nsym = self.WireEncodeSymbol;
				local lock = false;
				if (self.WireLockSymbol!="") then nsym = self.WireLockSymbol; lock = true; end
				local need = tonumber(symbols[tonumber(nsym) or nsym]);
				if (!need) then self:AbortDialling(); self.Ring.Moving = false; else
					local chevron = 1;
					if (self.DiallingChevron!="") then
						if (self.Outbound and self.Ring.Moving) then
							chevron = tonumber(self.DiallingChevron);
						else
							chevron = tonumber(self.DiallingChevron)+1;
						end
					end;
					if (chevron==7) then chevron = 8 end;
					if (lock or self.AGPRim) then chevron = 7 end;
					if (chevron <= 3) then
						need = need - (40*chevron);
					elseif (chevron >= 4 and chevron < 7) then
						need = need - (40*(chevron+2));
					elseif (chevron == 8) then
						need = need - (40*4);
					elseif (chevron == 9) then
						need = need - (40*5);
					end
					if (need<0) then need = need+360; end
					if (lock) then
						local stop = self:StopFormula(angle2,need,self.tickSlowDial[1],self.tickSlowDial[2]); --(angle >= need-0.3 and angle <= need+0.3);
						if (stop and not self.Shutingdown) then
							if (self.AGPRim) then self:AGPStopAt(need) end
							self.Entity:ActivateRing(false,false,true);
							self.Entity:SetNWBool("ActRotRingL",false);
							self.Ring.WireMoving = false;
							self:BlockWire(true);
							self.WireEncodeSymbol = "";
							self.WireLockSymbol = "";
							timer.Simple(1,function()
								if (IsValid(self)) then
									self.Entity:Chevron7Lock();
								end
							end)
						end
					else
						local stop = self:StopFormula(angle,need,self.tickSlowDial[1],self.tickSlowDial[2]); --(angle >= need-0.3 and angle <= need+0.3);
						if (stop and not self.Shutingdown) then
							if (self.AGPRim) then self:AGPStopAt(need) end
							self.Entity:ActivateRing(false,false,true);
							self.Entity:SetNWBool("ActRotRingL",false);
							self.Ring.WireMoving = false;
							self:BlockWire(true);
							self.WireEncodeSymbol = "";
							self.WireLockSymbol = "";
							timer.Simple(1,function()
								if (IsValid(self)) then
									self.Entity:EncodeChevron();
								end
							end)
						end
					end
					if (chevron <= 3) then
						angle2 = angle2 + (40*chevron);
					elseif (chevron >= 4 and chevron < 7) then
						angle2 = angle2 + (40*(chevron+2));
					elseif (chevron == 8) then
						angle2 = angle2 + (40*4);
					elseif (chevron == 9) then
						angle2 = angle2 + (40*5);
					end
					if (angle2>=360) then angle2 = angle2-360; end
					local reset = true;
					local reset2 = true;
					for k, v in pairs(symbols) do
						local symbol = self:StopFormula(angle2,v,self.tickSlowerDial[1],self.tickSlowerDial[2]);
						if (symbol) then
							self.Entity:SetWire("Ring Symbol",tostring(k)); -- Wire
							self.RingSymbol = tostring(k);
							reset = false;
						end
						local symbol2 = self:StopFormula(angle,v,self.tickSlowerDial[1],self.tickSlowerDial[2]);
						if (symbol2) then
							self.Entity:SetWire("Ring Chev7 Symbol",tostring(k)); -- Wire
							self.RingSymbol7Chev = tostring(k);
							reset2 = false;
						end
					end
					if (reset and self.RingSymbol != "") then
						self.Entity:SetWire("Ring Symbol",""); -- Wire
						self.RingSymbol = "";
					end
					if (reset2 and self.RingSymbol7Chev != "") then
						self.Entity:SetWire("Ring Chev7 Symbol",""); -- Wire
						self.RingSymbol7Chev = "";
					end
				end
			elseif (self.Ring.WireMoving) then
				local angle = tonumber(math.NormalizeAngle(self.Ring.Entity:GetLocalAngles().r))+3;
				local isconcept = self.IsConcept;
				if (angle<0) then angle = angle+360; end
				local angle2 = angle;
				local chevron = 1;
				if (self.DiallingChevron!="") then
					if (self.Outbound and self.Ring.Moving) then
						chevron = tonumber(self.DiallingChevron);
					else
						chevron = tonumber(self.DiallingChevron)+1;
					end
				end;
				if (chevron==7) then chevron = 8 end;
				if (self.AGPRim) then
					chevron = 7; -- the symbol it would stop at now
					angle2 = (self:AGPStopAngle()+3)%360;
					angle = angle2;
				end
				if (chevron <= 3) then
					angle2 = angle2 + (40*chevron);
				elseif (chevron >= 4 and chevron < 7) then
					angle2 = angle2 + (40*(chevron+2));
				elseif (chevron == 8) then
					angle2 = angle2 + (40*4);
				elseif (chevron == 9) then
					angle2 = angle2 + (40*5);
				end
				if (angle2>=360) then angle2 = angle2-360; end
				local reset = true;
				local reset2 = true;
				local symbols = self.SymbolsLock;
				if (isconcept) then symbols = self.SymbolsLockConcept; end
				for k, v in pairs(symbols) do
					-- special fix for 360/0 symbol, still might not work right on lower tickrates
					v = v+3;
					
					local wiredial = self:tickRateCalc(v,2)
					local symbol = (angle >= wiredial[2] and angle <= wiredial[1]);
					if (symbol) then
						self.Entity:SetWire("Ring Chev7 Symbol",tostring(k)); -- Wire
						self.RingSymbol7Chev = tostring(k);
						reset = false;
					end
					
					local symbol2 = (angle2 >= wiredial[2] and angle2 <= wiredial[1]);
					if (symbol2) then
						self.Entity:SetWire("Ring Symbol",tostring(k)); -- Wire
						self.RingSymbol = tostring(k);
						reset2 = false;
					end
				end
				if (reset and self.RingSymbol7Chev != "") then
					self.Entity:SetWire("Ring Chev7 Symbol",""); -- Wire
					self.RingSymbol7Chev = "";
				end
				if (reset2 and self.RingSymbol != "") then
					self.Entity:SetWire("Ring Symbol",""); -- Wire
					self.RingSymbol = "";
				end
			end
		end
end

function ENT:SetDiallingSymbol(symbol,chev)
	if (symbol and chev) then
		self.DiallingSymbol = tostring(symbol);
		self.DiallingChevron = tonumber(chev);
	end
end

--################# Adds all chevrons @aVoN
function ENT:AddChevron()
	self.Chevron={};
	local pos = self.Entity:GetPos();
	local angForw = self.Entity:GetAngles():Up();
	local ang = self.Entity:GetAngles();
	for i=1,9 do
		local e = ents.Create("prop_dynamic_override");
		if (i==9) then e:SetModel(self.Models.ChevronMovie);
		else e:SetModel(self.Models.Chevron); end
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
		if (i==9) then
			e:Fire("skin",2);
		else
			e:Fire("skin",6);
		end
	end
end

--################# Wire input @aVoN / AlexALX
function ENT:TriggerInput(k,v,mobile,mdhd)
	self:TriggerInputDefault(k,v,mobile,mdhd);
	if(k == "Rotate Ring" and not self.Active and (not self.NewActive or self.WireManualDial) and not self.WireBlock) then
		if (v >= 1) then
			if (IsValid(self.Ring) and not self.Ring.WireMoving and (self:CheckEnergy(true,true) or self.WireManualDial)) then
				local dir
				if (v==2) then dir = 1; elseif (v>=3) then dir = -1; end
				self:ActivateRing(true,false,true,false,dir);
				self.Entity:SetNWBool("ActRotRingL",true);
			end
		else
			self:ActivateRing(false,false,false);
			self.Entity:SetNWBool("ActRotRingL",false);
		end
	elseif(k == "Chevron Encode" and not self.Active and (not self.NewActive or self.WireManualDial) and not self.WireBlock) then
		if (v >= 1) then
			self:EncodeChevron();
		end
	elseif(k == "Chevrons Lock" and not self.Active and (not self.NewActive or self.WireManualDial) and not self.WireBlock) then
		if (v >= 1) then
			self.RingSymbol = self.RingSymbol7Chev;
			self:Chevron7Lock();
		end
	elseif(k == "Ring Speed Mode" and not self.Active and (not self.NewActive or self.WireManualDial)) then
		if (v == 1) then
			self.RingSpeed = 1;
			if (not self.NewActive or self.WireManualDial) then
				self.Ring.Entity:SetKeyValue("maxspeed",30);
				if (self.Ring.WireMoving) then self.Ring:Fire("start","",0); end
				if (self.RingSound) then self.RingSound:ChangePitch(97,0); end
			end
		elseif (v == 2) then
			self.RingSpeed = 2;
			if (not self.NewActive or self.WireManualDial) then
				self.Ring.Entity:SetKeyValue("maxspeed",45);
				if (self.Ring.WireMoving) then self.Ring:Fire("start","",0); end
				if (self.RingSound) then self.RingSound:ChangePitch(102,0); end
			end
		elseif (v >= 3) then
			self.RingSpeed = 3;
			if (not self.NewActive or self.WireManualDial) then
				self.Ring.Entity:SetKeyValue("maxspeed",60);
				if (self.Ring.WireMoving) then self.Ring:Fire("start","",0); end
				if (self.RingSound) then self.RingSound:ChangePitch(106); end
			end
		elseif (v <= -1) then
			self.RingSpeed = -1;
			if (not self.NewActive or self.WireManualDial) then
				self.Ring.Entity:SetKeyValue("maxspeed",7.5);
				if (self.Ring.WireMoving) then self.Ring:Fire("start","",0); end
				if (self.RingSound) then self.RingSound:ChangePitch(93,0); end
			end
		else
			self.RingSpeed = 0;
			if (not self.NewActive or self.WireManualDial) then
				self.Ring.Entity:SetKeyValue("maxspeed",15);
				if (self.Ring.WireMoving) then self.Ring:Fire("start","",0); end
				if (self.RingSound) then self.RingSound:ChangePitch(95,0); end
			end
		end
	elseif(k == "Activate chevron numbers" and not self.NewActive and not self.WireManualDial) then
		if (v != "" and self:CheckEnergy(true,true)) then
			local chevs = v:gsub("[^0-9]",""):TrimExplode("");
			local sound = true;
			local act = false;
			local action = self.Sequence:New();
			for i=1,9 do
				if (chevs[i] and tonumber(chevs[i]) >= 1) then
					if (tonumber(chevs[i]) >= 2) then sound = false; end
					if (self.Classic or self.ChevLight) then
						self:ActivateChevronLight(i,true);
					end if (not self.Classic) then
						self:ActivateChevron(i,true);
						sound = false;
					end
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
			if (sound and act) then self:ChevronSound(7,true,true,false,true,true); end
		else
			for i=1,9 do
				self:ActivateChevron(i);
				self:SetChevrons(0,0);
			end
			self.Entity:SetNWBool("ActChevronsL",false);
		end
	elseif(k == "SGC Type") then
		if (v >= 1) then
			self.RingInbound = true;
			self.Entity:SetNWBool("ActSGCT",true);
			self:SetWire("SGC Type",true);
		else
			self.RingInbound = false;
			self.Entity:SetNWBool("ActSGCT",false);
			self:SetWire("SGC Type",false);
		end
	elseif(k == "Chevron Light") then
		if (v >= 1)	then
			self.ChevLight = true;
			self.Entity:SetNWBool("ActMChevL",true);
		else
			self.ChevLight = false;
			self.Entity:SetNWBool("ActMChevL",false);
		end
	elseif(k == "Classic Mode") then
		if (v >= 1) then
			self.Classic = true;
			self.Entity:SetNWBool("ActMCl",true);
		else
			self.Classic = false;
			self.Entity:SetNWBool("ActMCl",false);
		end
		if (not self.Active and (not self.NewActive or self.WireManualDial)) then
			self:ApplyClassic()
		end
	elseif(k == "Film Symbols") then -- AGP: the film's symbols on the ring (Giza, or Abydos when the point of origin is Abydos)
		self.FilmGlyphs = (v >= 1 or self.AGPConcept == true);
		self.Entity:SetNWBool("AGP_FilmGlyphs",self.FilmGlyphs);
		local poo = self.Entity:GetNWInt("AGP_PoO",0);
		if (self.FilmGlyphs and poo >= 3 and poo <= 5) then
			self:TriggerInput("Set Point of Origin",1); -- the film ring has no Antarctic / P7J-989 / Phoenix symbol
		elseif (self.AGPApplyPoO) then
			self:AGPApplyPoO();
		end
	elseif(k == "Encode Symbol" and not self.Active and (not self.NewActive or self.WireManualDial) and not self.WireBlock) then
		if (v != "" and v:len()==1 and not self.Ring.WireMoving) then
			if (self:GetWire("Chevron",0,true)==0) then
				self.WireManualDial = true;
				local action = self.Sequence:New();
				action = self.Sequence:SeqFirstActivation();
				self:RunActions(action);
			end
			self.Ring.WireMoving = true;
			self:ActivateRing(true);
			self.Entity:SetNWBool("ActRotRingL",true);
			self.WireEncodeSymbol = v;
			self.Entity:SetWire("Dialing Symbol",v);
		end
	elseif(k == "Lock Symbol" and not self.Active and (not self.NewActive or self.WireManualDial) and not self.WireBlock) then
		if (v != "" and v:len()==1 and not self.Ring.WireMoving) then
			if (self:GetWire("Chevron",0,true)==0) then
				self.WireManualDial = true;
				local action = self.Sequence:New();
				action = self.Sequence:SeqFirstActivation();
				self:RunActions(action);
			end
			self.Ring.WireMoving = true;
			self.Entity:SetNWBool("ActRotRingL",true);
			self:ActivateRing(true);
			self.WireLockSymbol = v;
			self.Entity:SetWire("Dialing Symbol",v);
		end
	elseif (k == "TargetGate") then

			if (IsValid(v)) then
				self.TargetGate = v
			else
				self.TargetGate = nil
			end
	elseif (k == "Switch Gate") then
		if (v >= 1) then -- AGP: any value >= 1, as on the SG-1 gate (was only 42; 42 still works)
			if (IsValid(self.TargetGate)) then
				self:ControlledJump(self.TargetGate)
			end
		end
	elseif(k == "Pause Routing" and self.Active and IsValid(self.EventHorizon)) then
		if (v >= 1) then
			self.EventHorizon:PauseAllRouting()
		end
	elseif(k == "Resume Routing" and self.Active and IsValid(self.EventHorizon)) then
		if (v >= 1) then
			self.EventHorizon:ResumeAllRouting()
		end
	end
end

--#################  When getting removed..
function ENT:OnRemove()
	StarGate.StopUpdateGateTemperatures(self);
	if timer.Exists("LowPriorityThink"..self:EntIndex()) then timer.Remove("LowPriorityThink"..self:EntIndex()) end
	if timer.Exists("ConvarsThink"..self:EntIndex()) then timer.Remove("ConvarsThink"..self:EntIndex()) end
	self:Close(); -- Close the horizon
	self:StopActions(); -- Stop all actions and sounds
	self:DHDDisable(0); -- Shutdown near DHD's
	if (self.RingSound) then
		self.RingSound:Stop();
	end
	if(IsValid(self.Target)) then
		if(self.IsOpen) then
			self.Target:DeactivateStargate(true);
		elseif(self.Dialling) then
			self.Target:EmergencyShutdown(true);
		end
	end
	if (self.HasRD) then StarGate.WireRD.OnRemove(self) end;
	self:RemoveGateFromList();
end

--################# Activates or deactivates a chevron @aVoN
function ENT:ActivateChevron(chev,b,inbound,nosound)
	if(not (self and self.Chevron)) then return end;
	if (b) then self:AGPTopTeeth(chev) end
	if(self.Chevron[chev]) then
		if(b and (not IsValid(self.Chevron[chev]) or self.Chevron[chev]:GetNetworkedString("ChevAnim") != "chevlocked")) then
			if (not IsValid(self.Chevron[chev])) then
				self.Entity:Sparks(chev);
			    timer.Simple(0.1, function()
		            if (IsValid(self) and IsValid(self.SparkEnt)) then self.SparkEnt:Fire("StopSpark", "", 0) end
			    end);
				return
			end
			self.Chevron[chev]:Fire("SetAnimation","Lock",0);
			self:AGPGrip(chev,"SetAnimation","Lock");
			self.Chevron[chev]:SetNWString("ChevAnim","chevlocked");
			if (not nosound) then self.Entity:ChevronSound(chev,true,inbound,false); end
		elseif (not b and IsValid(self.Chevron[chev]) and self.Chevron[chev]:GetNWString("ChevAnim") == "chevlocked") then
			self.Chevron[chev]:Fire("SetAnimation","UnLock",0);
			self:AGPGrip(chev,"SetAnimation","UnLock");
			self.Chevron[chev]:SetNWString("ChevAnim","chevunlocked");
			if (not nosound) then self.Entity:ChevronSound(chev,true,false,true); end;
		end
		if (not b) then
			self.Entity:ActivateChevronLight(chev,false);
		end
	end
end

function ENT:ActivateChevronLight(chev,b)
	if(not (self and self.Chevron)) then return end;
	if (b) then self:AGPTopTeeth(chev) end
	if(self.Chevron[chev]) then
		if(b) then
			if (IsValid(self.Chevron[chev])) then
				self.Chevron[chev]:Fire("skin",1);
				self:AGPGrip(chev,"skin",1);
				if (self.AGPRim and chev != 7 and self.AGPNamed[chev] and IsValid(self.Chevron[7])) then self.Chevron[7]:Fire("skin",1); self.AGPClampLit = true end -- (the clamp glows with the points it grips)
				self.Entity:SetNWBool("chevron"..chev,true); -- Dynamic light of the chevron
			else
				self.Entity:Sparks(chev);
			    timer.Simple(0.1, function()
		            if (IsValid(self) and IsValid(self.SparkEnt)) then self.SparkEnt:Fire("StopSpark", "", 0) end
			    end);
			end
		else
			if (not IsValid(self.Chevron[chev])) then -- (missing: only the light below)
			elseif (chev == 7) then
				self.Chevron[chev]:Fire("skin",2);
				self:AGPGrip(chev,"skin",6);
			else
 				self.Chevron[chev]:Fire("skin",6);
			end
			self.Entity:SetNWBool("chevron"..chev,false); -- Dynamic light of the chevron
		end
	end
end

--################# Makes chevrons go up and down @aVoN
function ENT:ChevronAnimation(chev,classic)
	self:AGPTopTeeth(chev);
	if (not IsValid(self.Chevron[chev])) then
		self.Entity:Sparks(chev);
	    timer.Simple(0.1, function()
            if (IsValid(self) and IsValid(self.SparkEnt)) then self.SparkEnt:Fire("StopSpark", "", 0) end
	    end);
		return
	end
	if (classic) then
		if (self.RingInbound) then
			self.Chevron[chev]:Fire("SetAnimation","LockUnlock",0.4);
			self:AGPGrip(chev,"SetAnimation","LockUnlock",0.4);
		else
			self.Chevron[chev]:Fire("SetAnimation","LockUnlockLong",0);
			self:AGPGrip(chev,"SetAnimation","LockUnlockLong");
		end
	else
		self.Chevron[chev]:Fire("SetAnimation","LockUnlockMovie",0);
		self:AGPGrip(chev,"SetAnimation","LockUnlockMovie");
	end
end

--################# Chevron locking sound? @aVoN
function ENT:ChevronSound(chev,fast,inbound,b,classic,wire)
	if (not IsValid(self.Chevron[chev])) then return end
	local snd = self.SoundsBak.Chevron[1]; -- Fast dial with DHD
	if (classic) then
		snd = self.SoundsClassic.ChevronDHD;
	end
	-- Manual slowdial
	if(not fast) then
		if (classic) then
			if (self.RingInbound) then
				snd = self.SGCChevron[math.random(1,2)]
			else
				snd = self.SoundsClassic.Lock;
			end
		else
			snd = self.SoundsBak.Lock;
		end
	end
	-- Inbound dial
	if(inbound and classic) then
		snd = self.SoundsClassic.Inbound;
	end
	if (b == true and not classic) then
		snd = self.SoundsBak.Chevron[2];
	end
	if(chev == 7 and not inbound and classic) then
		snd = self.SoundsClassic.Lock;
	end
	if(classic and self.RingInbound) then
		if (chev == 7 and not wire) then
			snd = self.SGCLock[math.random(1,3)]
		elseif(inbound) then
			snd = self.ButtChevSounds[math.random(1,7)]
		end
	end
	self.Entity:EmitSound(snd,90,math.random(97,104));
end

function ENT:Shutdown() -- It is called at the end of ENT:Close or ENT.Sequence:DialFail
	self.AGPAway, self.AGPSymbolUp = true, nil; -- (the drawn gate, AGPTurnTick)
	if (self.AGPNamed) then self.AGPNamed = {} end
	self.DiallingSymbol = "";
	self.DiallingChevron = "";
	self.RingSymbol = "";
	self.RingSymbol7Chev = "";
	self.WireDialledAddress = {};
	self.WireManualDial = false;
	self.WireEncodeSymbol = "";
	self.WireLockSymbol = "";
	self.WireBlock = false;
	if (IsValid(self.Entity)) then
		self.Entity:SetNWBool("ActChevronsL",false);
		self.Entity:SetNWBool("ActRotRingL",false);
		self:SetWire("Ring Symbol",""); -- Wire
		self:SetWire("Ring Chev7 Symbol",""); -- Wire
		self:ApplyClassic()
	end
end

function ENT:ApplyClassic()
	if (self.Classic) then
		self.Sounds = self.SoundsClassic;
		self.EventHorizonData = self.EventHorizonDataClassic;
		self.EventHorizonKawoosh = "sg1";
	else
		self.Sounds = self.SoundsBak;
		self.EventHorizonData = self.EventHorizonDataBak;
		self.EventHorizonKawoosh = "movie";
	end
end

function ENT:DialFailSound()
	if (self.Classic) then
		if (self.Sounds.Fail_NC and self.Entity:GetWire("Chevron",0,true)==0) then
			self.Entity:EmitSound(self.Sounds.Fail_NC,90,math.random(90,92));
		else
			self.Entity:EmitSound(self.Sounds.Fail,90,math.random(95,105));
		end
	else
		self.Entity:EmitSound(self.Sounds.Fail,90,math.random(87,88));
	end
end

if (StarGate and StarGate.CAP_GmodDuplicator) then
	duplicator.RegisterEntityClass( "stargate_movie", function(ply,data)
		local e = StarGate.CAP_GmodDuplicator(ply,data);
		-- AGP: the drawn look at once, before anything is welded to it (a new model gets a new physics body)
		local info = istable(data.EntityMods) and data.EntityMods.StarGateExtraDupeInfo;
		if (IsValid(e) and istable(info) and info.AGPConcept) then e:AGPSetConcept() end
		return e;
	end, "Data" )
end
