/*
	Stargate Orlin for GarrysMod10
	Copyright (C) 2010  Llapp,Assassin21,aVoN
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
	Base="models/Iziraider/minigate/minigate.mdl",
	Earth="models/agp/gates/agp_earth_gate.mdl",
	Concept="models/agp/gates/agp_orlin_concept_gate.mdl", -- AGP: as first drawn for the episode (ENT:AGPSetConcept)
	Full="models/agp/gates/agp_orlin_gate_full.mdl", -- AGP: the same gate as big as a normal one (ENT:AGPSetFull)
}
-- Sounds
ENT.Sounds = {
	Gate=Sound("stargate/orlin/orlin_dial.wav"),
	Ring=Sound("stargate/universe/gate_roll.mp3"),
	Open=Sound("stargate/orlin/orlin_open.wav"),
	Travel=Sound("stargate/gate_travel.mp3"),
	Close=Sound("stargate/orlin/orlin_close.wav"),
	ChevronDHD=Sound("stargate/universe/chevron.mp3"),
	Inbound=Sound("stargate/universe/chevron.mp3");
	Lock=Sound("stargate/universe/chevron_lock.mp3"),
	LockDHD=Sound("stargate/universe/chevron.mp3"),
	Chevron={Sound("stargate/universe/chevron.mp3"),Sound("stargate/universe/chevron2.mp3")},
	Fail=Sound("stargate/dial_fail.mp3"),
	OnButtonLock=Sound("stargate/stargate/dhd/dhd_usual_dial.wav"),
}

--################# SENT CODE ###############

--################# Init @assassin21,aVoN,Llapp
function ENT:Initialize()
	util.PrecacheModel(self.Models.Base);
	self.Entity:SetModel(self.Models.Base);
	self.Entity:PhysicsInit(SOLID_VPHYSICS);
	self.Entity:SetMoveType(MOVETYPE_VPHYSICS);
	self.Entity:SetSolid(SOLID_VPHYSICS);
	self.BaseClass.Initialize(self); -- BaseClass Initialize call
	self.DeactivateGate = false;
	self.EHOpen = false;
	self.GateActive = false;
	self.Jamming = false;
	self.Entity:SetNWInt("timer",0);
    self.Entity:SetNWInt("closetimer",0);
	self.Entity:SetNWInt("deactivetimer",0);
	self:IdleSound()
	self.Entity:SetSkin(0)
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
	end
	if (reload) then
		StarGate.ReloadSystem(groupsystem);
	end
end

function ENT:GateWireInputs(groupsystem)
	self:CreateWireInputs("Dial Address","Dial String [STRING]","Dial Mode","Start String Dial","Close","Transmit [STRING]","Set Point of Origin","Disable Menu","Event Horizon Type [STRING]","Event Horizon Color [VECTOR]");
end

function ENT:GateWireOutputs(groupsystem)
	self:CreateWireOutputs("Active","Open","Chevron","Chevron Locked","Earth Point of Origin","Dialing Address [STRING]","Dialing Mode","Received [STRING]","Entities On Route");
end

function ENT:WireOrigin()
	self:SetWire("Earth Point of Origin",self:IsConceptDHD());
end

--################# @Llapp
function ENT:SpawnFunction(p,t) return self:AGPSpawnSmall(p,t) end

function ENT:AGPSpawnSmall(p,t,kind) -- (kind: true = built on Earth, "concept" = the drawn one in its frame)
	if (not t.Hit) then return end
	local ang = p:GetAimVector():Angle(); ang.p = 0; ang.r = 0; ang.y = (ang.y+180) % 360;
	local pos = t.HitPos+Vector(0,0,57);
	local e = ents.Create("ramp");
	e:SetModel(kind == "concept" and "models/agp/gates/agp_orlin_concept_frame.mdl" or "models/ZsDaniel/minigate-ramp/ramp.mdl");
	e:SetPos(pos);
	e:DrawShadow(true);
	e:Spawn();
	e:Activate();
	if (kind == "concept") then pos = t.HitPos-Vector(0,0,e:OBBMins().z-0.3); e:SetPos(pos) end -- (its feet on the ground)
	e:SetAngles(ang);
	if CPPI and IsValid(p) and e.CPPISetOwner then e:CPPISetOwner(p) end
	local ramp = e;
	local phys = e:GetPhysicsObject();
	if(phys and phys:IsValid())then
		phys:EnableMotion(false);
	end
	local e = ents.Create("stargate_orlin");
	e:SetPos(pos);
	e:DrawShadow(true);
	e:Spawn();
	e:Activate();
	e:SetPrivate(true);
	e:SetGateName("Stargate Orlin");
	e:SetGateGroup("M@");
	e:SetAngles(ang);
	e:SetWire("Dialing Mode",-1);
	if (kind == "concept") then e:AGPSetConcept() elseif (kind) then e:AGPSetEarth() end -- (before the weld: a new model gets a new physics body, a weld made earlier is lost)
	e.Ramp = ramp; -- AGP: noted on the gate itself (it was on the class): removed and copied with it
	constraint.NoCollide(ramp,e,0,0);
	    constraint.Weld(ramp,e,0,0,0,true);
	local phys = e:GetPhysicsObject();
	if(phys and phys:IsValid())then
		phys:EnableMotion(true);
	end
	return e;
end

--################# AGP (a player's wish): the full size Orlin gate. The same class, so everything that knows an Orlin gate
-- (dials fast, burns out, private) treats it as one; only the model and what depends on its size change: the normal
-- gates' horizon and kawoosh, and the lamps, sparks and smoke moved out (AGPScale, also read by cl_init.lua)
function ENT:AGPSetFull()
	if (self.AGPFull or not util.IsValidModel(self.Models.Full)) then return end
	local phys = self.Entity:GetPhysicsObject();
	local moves = IsValid(phys) and phys:IsMotionEnabled();
	self.AGPFull = true;
	self.AGPScale = 2.594;
	self.AGPOpeningR = 101.5; -- the opening's radius, for what asks how big a gate is (SpaceGrid's ships)
	self.Entity:SetNWBool("AGPOrlinFull",true);
	self.Entity:SetModel(self.Models.Full);
	self.Entity:PhysicsInit(SOLID_VPHYSICS);
	self.Entity:SetMoveType(MOVETYPE_VPHYSICS);
	self.Entity:SetSolid(SOLID_VPHYSICS);
	phys = self.Entity:GetPhysicsObject();
	if (IsValid(phys)) then phys:EnableMotion(moves) end
	self.EventHorizonData = {
		OpeningDelay = self.EventHorizonData.OpeningDelay,
		OpenTime = self.EventHorizonData.OpenTime,
		NNFix = self.EventHorizonData.NNFix,
		Type = self.DefEventHorizonType,
		Kawoosh = "sg1",
	};
	self.EventHorizonKawoosh = "sg1";
end

-- a player's wish: the small gate built on Earth as a proper machine. The same class and size with our own model; it never
-- burns out: no close timer, no dead minute, no jammed gates, a trip changes nothing, its lamps burn steadily
function ENT:AGPSetEarth()
	if (self.AGPEarth or self.AGPFull or not util.IsValidModel(self.Models.Earth)) then return end
	local phys = self.Entity:GetPhysicsObject();
	local moves = IsValid(phys) and phys:IsMotionEnabled();
	self.AGPEarth = true;
	self.Entity:SetNWBool("AGPEarthGate",true);
	self.Entity:SetModel(self.Models.Earth);
	self.Entity:PhysicsInit(SOLID_VPHYSICS);
	self.Entity:SetMoveType(MOVETYPE_VPHYSICS);
	self.Entity:SetSolid(SOLID_VPHYSICS);
	phys = self.Entity:GetPhysicsObject();
	if (IsValid(phys)) then phys:EnableMotion(moves) end
	self.Entity:SetSkin(0);
	self.Entity:SetNWBool("smoke",false);
end

-- the gate as it was first drawn for the episode (6 ft, silver, frost on its coolers). Dials, burns out and is private like
-- Orlin's; skin 1 = running, skin 2 = burnt out, its wrapping melted
function ENT:AGPSetConcept()
	if (self.AGPConcept or self.AGPEarth or self.AGPFull or not util.IsValidModel(self.Models.Concept)) then return end
	local phys = self.Entity:GetPhysicsObject();
	local moves = IsValid(phys) and phys:IsMotionEnabled();
	self.AGPConcept = true;
	self.Entity:SetNWBool("AGPOrlinConcept",true);
	self.Entity:SetModel(self.Models.Concept);
	self.Entity:PhysicsInit(SOLID_VPHYSICS);
	self.Entity:SetMoveType(MOVETYPE_VPHYSICS);
	self.Entity:SetSolid(SOLID_VPHYSICS);
	phys = self.Entity:GetPhysicsObject();
	if (IsValid(phys)) then phys:EnableMotion(moves) end
	self.Entity:SetSkin(0);
end

function ENT:AGPRestSkin() return (self.AGPConcept and self.DeactivateGate and not self.Entity.Active) and 2 or 0 end

function ENT:AGPEarthThink()
	local on = self.Active and true or false;
	if (self.AGPEarthLit ~= on) then
		self.AGPEarthLit = on;
		self.Entity:SetSkin(on and 1 or 0);
		for i=1,9 do self.Entity:SetNWBool("chevron"..i,on) end
		if (not on and self.ActiveSound ~= nil) then self.ActiveSound:Stop() end
	end
	self.Entity:NextThink(CurTime()+0.1);
	return true;
end

-- the full size gate stands in the full size ramp, as the small one does in its own
function ENT:AGPSpawnFull(p,t)
	if (not t.Hit) then return end
	local ang = p:GetAimVector():Angle(); ang.p = 0; ang.r = 0; ang.y = (ang.y+180) % 360;
	local r = ents.Create("ramp");
	r:SetModel("models/agp/gates/agp_orlin_ramp_full.mdl");
	r:SetPos(t.HitPos);
	r:SetAngles(ang);
	r:Spawn();
	r:Activate();
	local pos = t.HitPos-Vector(0,0,r:OBBMins().z);
	r:SetPos(pos);
	if CPPI and IsValid(p) and r.CPPISetOwner then r:CPPISetOwner(p) end
	local phys = r:GetPhysicsObject();
	if (IsValid(phys)) then phys:EnableMotion(false) end
	local e = ents.Create("stargate_orlin");
	e:SetPos(pos);
	e:SetAngles(ang);
	e:Spawn();
	e:Activate();
	e:AGPSetFull();
	e:SetPrivate(true);
	e:SetGateName("Stargate Orlin");
	e:SetGateGroup("M@");
	e:SetWire("Dialing Mode",-1);
	e.Ramp = r;
	constraint.NoCollide(r,e,0,0);
	constraint.Weld(r,e,0,0,0,true);
	return e;
end

--################# @Llapp, sound file by Assassin21
function ENT:GateSound()
	self.ActiveSound = util.PrecacheSound(self.Sounds.Gate);
    self.ActiveSound = CreateSound(self.Entity, Sound(self.Sounds.Gate));
    self.ActiveSound:Play();
	self.ActiveSound:ChangeVolume(100,0.1);
end

--################# @Llapp
function ENT:IdleSound()
	self.IdleSound = util.PrecacheSound("stargate/supergate/chevron.mp3");
    self.IdleSound = CreateSound(self.Entity, Sound("stargate/supergate/chevron.mp3"));

end

--################# @Llapp
function ENT:Sparks()
	local pos = Vector(3.7, 0, 45);
	local rand = math.random(1,7);
	if(rand==1)then
        pos = Vector(3.7, 0, 45);
	elseif(rand==2)then
        pos = Vector(3.7, 36.5, 26.5);
	elseif(rand==3)then
        pos = Vector(3.7, 43, -14);
	elseif(rand==4)then
        pos = Vector(3.7, 20.6, -40.5);
	elseif(rand==5)then
        pos = Vector(3.7, -20, -40.5);
	elseif(rand==6)then
        pos = Vector(3.7, -43, -14.5);
	elseif(rand==7)then
        pos = Vector(3.7, -36.5, 26.1);
	end
	local rang = math.random(-45,45);
	self.SparkEnt:SetPos(self.Entity:LocalToWorld(pos*(self.AGPScale or 1)));
	self.SparkEnt:SetAngles(self.Entity:GetAngles()+Angle(rang,rang,0));
	self.SparkEnt:Fire("SparkOnce", "", 0);
    self.SparkEnt:Fire("StartSpark", "", 0);
end

--################# AGP: a trip through the gate burns it out 3 s later. Its close timer is pulled forward to then,
-- never pushed back (the first trip counts, an earlier close stays); the close, the dial-fail sound and the 60 s
-- burnt-out time are LowThink's, as for the timer. A trip either way counts: sent out of this gate's horizon, or
-- arrived in it (the gate's timers, jamming and burn-out have always run the same for both). Nothing is stored: a
-- dupe or save of the gate is not touched by it.
--
local AGP_BURN = 3
local AGPSending = setmetatable({}, { __mode = "k" }) -- horizon -> its own Teleport, wrapped
function ENT:AGPTripBurn()
	local close = self.Entity:GetNWInt("closetimer", 0);
	local at = math.ceil(CurTime() + AGP_BURN);
	if (self.Entity.IsOpen and close > 0 and at < close) then self.Entity:SetNWInt("closetimer", at) end
end
function ENT:AGPWatchTrips()
	local eh = self.EventHorizon;
	if (not IsValid(eh)) then return end
	-- out: the horizon's teleport of something that really went (ENT:Teleport in event_horizon/modules/teleport.lua
	-- marks it: __TARGET, __LastTeleport now; a blocked one is destroyed instead)
	if (AGPSending[eh] == nil or eh.Teleport ~= AGPSending[eh]) then
		local send = eh.Teleport;
		local gate = self;
		AGPSending[eh] = function(h, e, block, attached)
			local r = send(h, e, block, attached);
			local m = IsValid(e) and e.__StargateTeleport;
			if (not block and m and m.__LastTeleport == CurTime() and IsValid(gate)) then gate:AGPTripBurn() end
			return r;
		end
		eh.Teleport = AGPSending[eh];
	end
	-- in: something just come out of this horizon (sent here by the far gate's)
	if (not IsValid(eh.Target)) then
		for _, v in ipairs(ents.FindInSphere(eh:GetPos(), eh:BoundingRadius() * 2 + 100)) do
			local m = v.__StargateTeleport;
			if (m and m.__TARGET == eh and CurTime() - (m.__LastTeleport or 0) < 0.5) then self:AGPTripBurn() break end
		end
	end
end

--################# @Llapp
function ENT:LowThink()
    local tim = CurTime();
    if(self.Entity.IsOpen)then
		self:AGPWatchTrips(); -- (AGP: a trip burns it out 3 s later)
		if(self.Entity:GetNetworkedInt("timer")==0)then
		    self.Entity:SetNWInt("timer",math.Round(tim)+50);
			self.Entity:SetNWInt("closetimer",math.Round(tim)+60);
			self.DeactivateGate = true;
			self.GateActive = true;
			self:JammingGates(true);
		end
        if(tim >= self.Entity:GetNWInt("closetimer"))then
		    self:JammingGates(false);
		    self.Entity:AbortDialling();
		end
	else
	    if(self.DeactivateGate == true)then
		    if(self.Entity:GetNWInt("deactivetimer")==0)then
		        self.Entity:SetNWInt("deactivetimer",math.Round(tim)+60);
				self.Entity:SetNWInt("timer",0);
		        self.Entity:SetNWInt("closetimer",0);
				self:JammingGates(true);
				-- from CAP: the burnt-out gate plays the dial-fail sound (was silent)
				timer.Simple(0.2,function()
					if (IsValid(self) and self.Sounds and self.Sounds.Fail) then
						self:EmitSound(self.Sounds.Fail,90,math.random(130,150));
					end
				end)
			end
			if(tim >= self.Entity:GetNWInt("deactivetimer"))then
		        self.DeactivateGate = false;
		        self.Entity:SetNWInt("deactivetimer",0);
		        self.Entity:EmitSound("weapons/staff_engage.mp3",90,math.random(230,250));
				self:JammingGates(false);
	        end
		end
		if(self.GateActive == true)then
	        local ran = math.random(0,1);
		    if(ran == 1)then
	            self:Sparks();
			    timer.Simple(0.1, function()
			    	if (IsValid(self.SparkEnt)) then
		            	self.SparkEnt:Fire("StopSpark", "", 0);
		            end
			    end);
		    end
	        timer.Simple(5,function()
	            self.GateActive = false;
	        end);
	    end
	end
end

--################# @Llapp
function ENT:Think()
	if (not IsValid(self)) then return false end;
	if (self.AGPEarth) then return self:AGPEarthThink() end

    local tim = CurTime();
	local number = 0;
    if(self.Entity.Active) then
	    if(not self.Entity.IsOpen)then
            number = 20;
		elseif(tim < self.Entity:GetNWInt("timer") and self.Entity.IsOpen)then
	        number = 100;
	        if(self.EHOpen == false)then
	            timer.Simple(2,function() self.EHOpen = true; end);
		    end
		elseif(tim >= self.Entity:GetNWInt("timer") and self.Entity.IsOpen)then
            number = 10;
	    end
	    self.Entity:SetNWBool("smoke",true);
		self.Entity:SetSkin(1);
		for i=1,7 do
            self.Entity:SetNWBool("chevron"..i,true);
		end
        for i=1,7 do
		    if(math.random(1,number)==number)then
		        for i=1,7 do
                    self.Entity:SetNWBool("chevron"..i,false);
		        end
				if (self.EHOpen and IsValid(self.EventHorizon)) then
					local target = self.Target
					if (!IsValid(target)) then target = false end
					self:SubFlicker(target,false,false,0.3)
				end
		        self:Sparks();
		        timer.Simple(0.1, function()
		        	if (not IsValid(self.Entity)) then return end
				    self.Entity:SetSkin(0);
	                for i=1,7 do
	                    if(IsValid(self.Entity))then
                            self.Entity:SetNWBool("chevron"..i,true);
		                    if (IsValid(self.SparkEnt)) then self.SparkEnt:Fire("StopSpark", "", 0); end
		                end
	                end
	            end);
		    end
	    end
	else
	    self.EHOpen = false;
	    if(self.ActiveSound!=nil)then
	        self.ActiveSound:Stop();
		end
        self.Entity:SetNWBool("smoke",false);
		for i=1,7 do
		    self.Entity:SetSkin(self:AGPRestSkin());
            self.Entity:SetNWBool("chevron"..i,false);
			self.SparkEnt:Fire("StopSpark", "", 0);

		end
	end
	self:LowThink();
	self.Entity:NextThink(CurTime()+0.1);
	return true;
end

--################# @Llapp
function ENT:JammingGates(bool)
	if (self.AGPEarth) then return false end
    if(bool==true)then
	    if(self.Jamming == false)then
		    self.Jamming = true;
            for i=1,2 do
                local gate = nil;
                if(i==1)then
                    gate = self.Entity
                elseif(i==2)then
			        if(IsValid(self.Target))then
                        gate = self.Target;
				    else
				        return false;
				    end
                end
                function DummyFunction(...)
                    return false;
                end
                gate.backups = {}
                gate.backups.AcceptInput = gate.AcceptInput;
                gate.AcceptInput = DummyFunction;
                gate.backups.EmergencyShutdown = gate.EmergencyShutdown;
                gate.EmergencyShutdown = DummyFunction;
                gate.backups.DeactivateStargate = gate.DeactivateStargate;
                gate.DeactivateStargate = DummyFunction;
                gate.backups.Close = gate.Close;
                gate.Close = DummyFunction;
                gate.backups.ActivateStargate = gate.ActivateStargate;
                gate.ActivateStargate = DummyFunction;
                gate.backups.Open = gate.Open;
                gate.Open = DummyFunction;
                gate.backups.auto_close = gate.auto_close;
                gate.auto_close = false;
                gate.jammed = true;
			end
        end
	else
	    if(self.Jamming == true)then
	        for i=1,2 do
			    self.Jamming = false;
		        local gate = nil;
                if(i==1)then
                    gate = self.Entity;
                elseif(i==2)then
                    if(IsValid(self.Target))then
                        gate = self.Target;
				    else
				        return false;
				    end
                end
		        gate.AcceptInput = gate.backups.AcceptInput;
                gate.EmergencyShutdown = gate.backups.EmergencyShutdown;
                gate.DeactivateStargate = gate.backups.DeactivateStargate;
                gate.Close = gate.backups.Close;
                gate.ActivateStargate = gate.backups.ActivateStargate;
                gate.Open = gate.backups.Open;
                gate.auto_close = gate.backups.auto_close;
                gate.jammed = false;
			end
		end
	end
end

--################# @Llapp,aVoN
function ENT:OnRemove()
	StarGate.StopUpdateGateTemperatures(self);
	if timer.Exists("LowPriorityThink"..self:EntIndex()) then timer.Remove("LowPriorityThink"..self:EntIndex()) end
	if timer.Exists("ConvarsThink"..self:EntIndex()) then timer.Remove("ConvarsThink"..self:EntIndex()) end
    self:JammingGates(false);
	self:Close();
	self:StopActions();
	self:DHDDisable(0);
	if(IsValid(self.Entity.Target)) then
		if(self.Entity.IsOpen) then
			self.Entity.Target:DeactivateStargate(true);
		elseif(self.Entity.Dialling) then
			self.Entity.Target:EmergencyShutdown(true);
		end
	end
	if(IsValid(self.Ramp))then
	    self.Ramp:Remove();
	end
	if (self.HasRD) then StarGate.WireRD.OnRemove(self) end;
	self:RemoveGateFromList();
end

function ENT:Shutdown() end -- Not needed but added for example. It is called at the end of ENT:Close or ENT.Sequence:DialFail

function ENT:Open()
	local e = ents.Create("event_horizon");
	e:SetPos(self.Entity:GetPos());
	e:SetAngles(self.Entity:GetAngles());
	e:SetParent(self.Entity);
	-- Set another sound to the gate (must be done before spawning it)
	if(self.Sounds and self.Sounds.Open) then
		e.Sounds.Open = self.Sounds.Open;
	end
   	e:Spawn();
	e:Activate();
	if(self.Outbound) then e:SetTarget(self.Target) end;  -- We tell the Eventhorizon the GATE (not the EH of the gate) where to find the EH of this gate
	if(IsValid(self.EventHorizon)) then self.EventHorizon:Remove() end; -- WORKAROUND for the EH-Stay bug: New EH's will definitely override the old!
	self.EventHorizon = e;
	constraint.NoCollide( e, self.Entity, 0, 0 );
end

function ENT:DialGate(address,mode)
	if (self.DeactivateGate) then return nil; end
	local allow_override_dial = false;
	-- Someone dials in. Are we getting dialled slowly? If yes, allow dialling out (and abort the dial-in)
	if(not self.Outbound and not self.Active and IsValid(self.Target)) then
		allow_override_dial = false;
	end
	 -- We can't dial again while we already dial!
	if(not allow_override_dial and (self.Dialling or self.IsOpen)) then return end;
	if(not mode) then mode = true end;

	-- I hope this fixes issues the EH staying open
	if(IsValid(self.EventHorizon)) then
		if(self.IsOpen or self.Dialling) then return end; -- We are opened or dialling - Do not allow additional dialling.
		self.EventHorizon:Remove(); -- Remove the EH. We neither are dialling, nor we are opened so it's a bug and the EH stood. Remove it now immediately!
	end
	-- Do we override this dial-in?
	if(allow_override_dial) then
		self.Target:AbortDialling();
	end
	self:SetAddress(address);
	self:SetDialMode(false,true); -- mode
	self:StartDialling();
end

--#################  Use - Open the Dial Menu @aVoN
function ENT:Use(p)
	if (self.AGPEarth) then return self.BaseClass.Use(self,p) end -- the normal gates' menu: it has an address
	if self.Jamming then return end;
	if(IsValid(p) and p:IsPlayer()) then
		if(hook.Call("StarGate.Player.CanDialGate",GAMEMODE,p,self.Entity) == false) then return end; -- Not allowed to dial!
		local allowed = true;
		if(hook.Call("StarGate.Player.CanModifyGate",GAMEMODE,p,self.Entity) == false) then
			allowed = false; -- He is not allowed to modify stuff, so show him the normal dialling dialoge!
		elseif(self.GateSpawnerProtected) then -- It's a protected gate. Can this user change it?
			allowed = hook.Call("StarGate.Player.CanModifyProtectedGate",GAMEMODE,p,self.Entity);
			if(allowed == nil) then allowed = (p:IsAdmin() or game.SinglePlayer()) end;
		end
		local candialg = GetConVar("stargate_candial_groups_menu"):GetBool();
		net.Start("StarGate.VGUI.Menu");
		net.WriteEntity(self.Entity);
		if (allowed) then
			net.WriteInt(4,8);
		else
			net.WriteInt(2,8);
			net.WriteBit(candialg);
		end
		net.Send(p);
	end
end

--################# DialFail sequence @aVoN
function ENT.Sequence:DialFail(instant_stop,play_sound)
	local action = self:New();
	local delay = 1.5;
	if(instant_stop) then delay = 0 end;
	action:Add({f=self.SetStatus,v={self,false,true,true},d=0}); -- We need to keep in "dialling" mode to get around with conflicts
	action:Add({f=self.SetShutdown,v={self,true},d=0});
	if(self.Entity.Active or play_sound) then
		action:Add({f=self.EmitSound,v={self.Entity,self.Sounds.Fail,90,math.random(130,150)},d=0});-- Fail sound
	end
	action:Add({f=self.DHDDisable,v={self,1.5,true},d=delay});-- Shutdown EVERY DHD
	action:Add({f=self.ActivateRing,v={self,false},d=0}); -- Deactivate ring (if existant);
	-- Stop all chevrons (if active only!)
	if(self.Entity.Active or play_sound) then
		for i=1,9 do
			action:Add({f=self.ActivateChevron,v={self,i,false},d=0});
		end
	end
	if(self.Shutdown) then
		action:Add({f=self.Shutdown,v={self},d=0});
	end
	action:Add({f=self.SetWire,v={self,"Dialing Address",""},d=0}); -- Wire
	action:Add({f=self.SetWire,v={self,"Received",""},d=0}); -- Wire
	action:Add({f=self.SetStatus,v={self,false,false},d=0.8}); -- Make the Wire-Value of "-7" = dial-fail stay longer so people's script work along with the sound
	action:Add({f=self.SetWire,v={self,"Chevron",0},d=0}); -- Wire
	action:Add({f=self.SetWire,v={self,"Chevron Locked",0},d=0}); -- Wire
	action:Add({f=self.SetShutdown,v={self,false},d=0});
	return action;
end

function ENT:PreEntityCopy()
	local dupeInfo = {};

	if (IsValid(self.Ramp)) then
		dupeInfo.Ramp = self.Ramp:EntIndex();
	end
	dupeInfo.Full = self.AGPFull; -- AGP: the full size gate stays one in dupes and saves
	dupeInfo.Earth = self.AGPEarth; -- and so does the one built on Earth
	dupeInfo.Concept = self.AGPConcept; -- and the drawn one
	dupeInfo.RearVortex = self.AGPRearVortex;

	duplicator.StoreEntityModifier(self, "SGOrlinDupeInfo", dupeInfo)
	StarGate.WireRD.PreEntityCopy(self)
end

function ENT:PostEntityPaste(ply, Ent, CreatedEntities)
	local dupeInfo = Ent.EntityMods.SGOrlinDupeInfo

	if (dupeInfo.Full) then self:AGPSetFull() end
	if (dupeInfo.Concept) then self:AGPSetConcept() end
	if (tonumber(dupeInfo.RearVortex) and self.AGPSetRearVortex) then self:AGPSetRearVortex(dupeInfo.RearVortex) end
	if (dupeInfo.Earth) then
		self:AGPSetEarth();
		-- its address and the rest came before it was this gate, and the Orlin gate takes none
		local info = Ent.EntityMods.StarGate;
		if (istable(info)) then self.DuplicatorEntityModifier(ply,self,info) end
	end
	if (dupeInfo.Ramp) then
		self.Ramp = CreatedEntities[dupeInfo.Ramp];
	end
	StarGate.WireRD.PostEntityPaste(self,ply,Ent,CreatedEntities)
end

if (StarGate and StarGate.CAP_GmodDuplicator) then
	duplicator.RegisterEntityClass( "stargate_orlin", function(ply,data)
		local e = StarGate.CAP_GmodDuplicator(ply,data);
		-- AGP: its kind at once, before anything is welded to it (a new model gets a new physics body)
		local info = istable(data.EntityMods) and data.EntityMods.SGOrlinDupeInfo;
		if (IsValid(e) and istable(info)) then
			if (info.Full) then e:AGPSetFull() elseif (info.Earth) then e:AGPSetEarth() elseif (info.Concept) then e:AGPSetConcept() end
		end
		return e;
	end, "Data" )
end