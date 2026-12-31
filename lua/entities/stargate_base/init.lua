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

-- Reload handler
-- Someone just entered lua_reloadents into console. Therefore, remove all stargates in the map or they will get all fucked
if(CurTime() > 10) then StarGate.CallReload(_) end;
if (StarGate==nil or StarGate.CheckModule==nil or not StarGate.CheckModule("base",true)) then return end

--Include
AddCSLuaFile("cl_init.lua");
AddCSLuaFile("shared.lua");

include("shared.lua");
include("modules/lib.lua");
include("modules/wire_lib.lua");
include("modules/events.lua");

-- Defines
ENT.CDSIgnore = true; -- CDS Immunity
function ENT:gcbt_breakactions() end; ENT.hasdamagecase = true; -- GCombat invulnarability!

ENT.chevron_posd = {
	Vector(0,88.2829,104.5427),
	Vector(0,134.7614,23.2695),
	Vector(0,118.6142,-68.3697),
	Vector(0,-118.5464,-68.4004),
	Vector(0,-134.9181,22.6665),
	Vector(0,-86.8867,105.0110),
	Vector(0,0.0461,136.2538),
	Vector(0,47.0651,-128.8588),
	Vector(0,-46.6631,-128.9825),
}

ENT.chevron_poss = {
	Vector(6,88.2829,104.5427),
	Vector(6,134.7614,23.2695),
	Vector(6,118.6142,-68.3697),
	Vector(6,-118.5464,-68.4004),
	Vector(6,-134.9181,22.6665),
	Vector(6,-86.8867,105.0110),
	Vector(6,0.0461,136.2538),
	Vector(6,47.0651,-128.8588),
	Vector(6,-46.6631,-128.9825),
}

ENT.UnstableSound = Sound("stargate/orlin/gateflicker.wav");

--################# SENT CODE #################
--################# Initialize
function ENT:Initialize()
	--################# Config
	self.DHDRange = StarGate.CFG:Get("dhd","range",1000); -- Maximum range a DHD can be in before the gate says "Hey, you do not belong to me, get the fuck out"
	self.DialBlocked = StarGate.CFG:Get("stargate","dial_blocked",false);
	self.DialBlockedWorld = StarGate.CFG:Get("stargate","world_blocked",false);
	self.WormHoleJumpNDMG = StarGate.CFG:Get("stargate","wormholejump",3000);
	self.EnergyTransInterval = StarGate.CFG:Get("stargate","en_trans_interval",0.1);
	self.MaxEnergyTransfer = StarGate.CFG:Get("stargate","max_energy_transfer",80000);
	self.EnergyTransfer = StarGate.CFG:Get("stargate","energy_transfer",true);
	self.ResTransInterval = StarGate.CFG:Get("stargate","res_trans_interval",0.1);
	self.MaxResTransfer = StarGate.CFG:Get("stargate","max_res_transfer",5000);
	self.ResTransfer = StarGate.CFG:Get("stargate","resource_transfer",true);

	self.ResTransferClasses = {};
	local classes = StarGate.CFG:Get("stargate","res_classes","");
	if (classes!="") then
		for _,v in pairs(classes:TrimExplode(",")) do
			self.ResTransferClasses[v:lower()] = true;
		end
	end

	self.WormHoleJumpDMG = 0;
	self:SetNWInt("DHDRange",self.DHDRange);
	--################# General defines and inits
	self:RegisterSequenceTable(); -- Register a "Copy" of the self.Sequence table, so out sequence won't be mixed between Atlantis/SG1 gates
	self.GatePrivat = self.GatePrivat or false; -- Is the gate Private?
	self.GateLocal = self.GateLocal or false; -- Is the gate local?
	self.GateGalaxy = self.GateGalaxy or false; -- Is the gate Galaxy?
	self.GateName = self.GateName or ""; -- The name of this gate
	self.GateAddress = self.GateAddress or ""; -- Our Address
	self.GateGroup = self.GateGroup or "";
	self.GateBlocked = self.GateBlocked or false;
	self.DialledAddress = {}; -- Still used for compatibility reasons
	self.IsOpen = false; -- Still used for compatibility reasons
	self.Dialling = false; -- Still used for compatibility reasons
	self.Virus = false;
	self.WireDialledAddress = {};
	self.WireManualDial = false;
	self.WireBlock = false;
	self.WireEncodeSymbol = "";
	self.WireLockSymbol = "";
	self.InboundDelay = 29.5;
	self.DialType = {};
	self.Jumped = false; -- FixJumping issues
	self.Jumping = false; -- don't allow close while jumping
	self.NoxDialingType = false;
	self.NoxIrisReactivated = false;
	self.Shutingdown = false;
	self.Charged = false
	self.GateCaller = nil
	self.EntitiesOnRoute = 0
	
	self.BlackholeActive = false
	self.HasBlackhole = false

	self.Entity:SetUseType(SIMPLE_USE);
	--################# Wire!
	self:ChangeSystemType(GetConVar("stargate_group_system"):GetBool());
	self.WireChevrons = {};
	self:SetChevrons(0,0);
	self.EnergyDelay = 0
	--################# Fix for Duplicator, or the ring and chevron will look strange when loading a saved gate
	local ang = self.Entity:GetAngles();
	if(ang ~= Angle(0,0,0)) then
		self.Entity:SetAngles(Angle(0,0,0));
		local e = self.Entity;
		timer.Simple(0,
			function()
				if(ang and IsValid(e)) then
					e:SetAngles(ang);
				end
			end
		);
	end
	--################# Set physic and entity properties
	local phys = self.Entity:GetPhysicsObject();
	if(phys:IsValid()) then
		phys:EnableMotion(false);
		phys:SetMass(32000); -- A stargate weights 32 tons!
	end

	-- Energy support
	if (self.HasRD) then
		self:AddResource("energy",1);
		self:SetNWBool("HAS_RD",true);
	end
	self.EnergyConsume = 10;
	self.ConnectionSGU = false;
	self.ConnectionGalaxy = false;
	self.LastDistance = 0;
	self.LastEnergy = 0;

	-- for jumper, probably temporarily, fast-code
	local oldSetWire = self.SetWire;
	self.SetWire = function(self,k,v,i)
		if (k=="Dialing Address" and self.Outbound) then
			self.Entity:SetNWString("DialledAddress",v);
		end
		oldSetWire(self,k,v,i);
	end

	self.EventHorizonType = self.EventHorizonData.Type or self.EventHorizonData.BaseClass.Type
	self.DefEventHorizonType = self.EventHorizonType
	self.EventHorizonKawoosh = self.EventHorizonData.Kawoosh or self.EventHorizonData.BaseClass.Kawoosh
	self:SetNWString("EventHorizonType",self.EventHorizonType);

	-- I dont like it, but llapp is using think for rotation stuff, so had to do Low Proity think
	timer.Create("LowPriorityThink"..self:EntIndex(), 0.5, 0, function() if IsValid(self) then self:LowPriorityThink() end end);

	self.chev_health = { 5000, 5000, 5000, 5000, 5000, 5000, 5000, 5000, 5000 }
	self.chev_destroyed = { false, false, false, false, false, false, false, false, false }
	self.ChevDestroyed = false;

	if (self.Entity:GetClass()!="stargate_supergate") then
		self:Spark();
		StarGate.UpdateGateTemperatures(self);
	end

	if (GetConVar("stargate_global_default",0):GetBool()) then
		timer.Simple(0.1, function ()
			if (IsValid(self)) then self:SetLocale(false) end
		end)
	end


	self:SetNWBool("SG_GROUP_SYSTEM",GetConVar("stargate_group_system"):GetBool());
	timer.Create("ConvarsThink"..self:EntIndex(), 5.0, 0, function() if IsValid(self) then self:ConvarsThink() end end);
	self:ConvarsThink();
	self.DisAutoClose = false;
	self.DisMenu = false;

	if (pewpew and pewpew.NeverEverList and not table.HasValue(pewpew.NeverEverList,self.Entity:GetClass())) then table.insert(pewpew.NeverEverList,self.Entity:GetClass()); end -- pewpew support
end

    
function ENT:DeriveOnSetColor(color)
	self.OrigColor = color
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
	self:CreateWireInputs("Dial Address","Dial String [STRING]","Dial Mode","Start String Dial","Close","Disable Autoclose","Disable Menu","Transmit [STRING]");
end

function ENT:GateWireOutputs(groupsystem)
	self:CreateWireOutputs("Active","Open","Inbound","Chevron","Chevron Locked","Chevrons [STRING]","Dialing Address [STRING]","Dialing Mode","Dialing Symbol [STRING]","Dialed Symbol [STRING]","Received [STRING]","Entities On Route");
end

--#################  When getting removed..
function ENT:OnRemove()
	StarGate.StopUpdateGateTemperatures(self);
	if timer.Exists("LowPriorityThink"..self:EntIndex()) then timer.Remove("LowPriorityThink"..self:EntIndex()) end
	if timer.Exists("ConvarsThink"..self:EntIndex()) then timer.Remove("ConvarsThink"..self:EntIndex()) end
	timer.Remove("Stargate_blackhole_active"..self:EntIndex())
	timer.Remove("stargate_blackhole_whirlpool"..self:EntIndex())
	timer.Remove("stargate_whirlpool_check"..self:EntIndex())

	self:Close(); -- Close the horizon
	self:StopActions(); -- Stop all actions and sounds
	self:DHDDisable(0); -- Shutdown near DHD's
	if(IsValid(self.Target)) then
		if(self.IsOpen) then
			self.Target:DeactivateStargate(true);
		elseif(self.Dialling) then
			self.Target:EmergencyShutdown(true);
		end
	end
	StarGate.WireRD.OnRemove(self);
	self:RemoveGateFromList();
end

-- AGP: the funnel behind this gate (a player's wish, the C menu): 0 only with a black hole, 1 always, 2 never.
-- A look only: what is pulled in does not depend on it. Without a choice the Movie gate always has its water vortex, as in
-- the film; with the SG-1 look chosen for it, it goes by the black hole like the others
function ENT:AGPRearVortexMode()
	return self.AGPRearVortex or (self.IsStargateMovieType and not self.Classic and 1 or 0);
end

function ENT:AGPSetRearVortex(n)
	self.AGPRearVortex = math.Clamp(math.floor(tonumber(n) or 0),0,2);
	self:AGPFunnelCheck();
end

function ENT:AGPFunnelCheck()
	local eh, mode = self.EventHorizon, self:AGPRearVortexMode();
	if (self:GetNWInt("AGP_RearVortex",0) ~= mode) then self:SetNWInt("AGP_RearVortex",mode) end -- (the menu's mark)
	-- (a closing gate still counts as open; the film's vortex comes while the kawoosh is falling back)
	local open = self.IsOpen and IsValid(eh) and (eh:IsOpen() or eh.AGPFallsBack) and self.AGPShutEH ~= eh;
	local want = open and mode ~= 2 and (mode == 1 or self.AGPFunnelDue == eh) and self:AGPHasFunnel();
	if (want) then
		if (not IsValid(self.whirlpool)) then self.whirlpool = AGPBlackHoleFunnel(self) end
	elseif (IsValid(self.whirlpool)) then
		self.whirlpool:AGPClose();
	end
end

function ENT:LowPriorityThink()
	self:AGPFunnelCheck();
	-- have energy check for energy and eat it at same time, shorter code
	if (self.Active ==false) then
		self.EntitiesOnRoute = 0
	end
	self:SetWire("Entities On Route",self.EntitiesOnRoute)


	if not self.IsOpen and self.Jumped then self.Jumped = false; end
	if not self.IsOpen and self.WormHoleJumpDMG>0 then self.WormHoleJumpDMG = 0; end

		if(self.Outbound) then
			if(self.HasRD and self.IsOpen and IsValid(self.EventHorizon) and self.EventHorizon:IsOpen()) then
				if not self:HaveEnergy() then
					 self:Disconnect() 			 
				end
			end
		end
		if (self.HasRD) then
			local energy = self.Entity:GetResource("energy");
			if (self.Entity:GetNetworkedInt("RD_ENERGY",0) != energy) then
				self.Entity:SetNWInt("RD_ENERGY",energy);
			end
			-- a gate aboard a ship: the dial menu knows that the ship powers it
			local sp = self:AGPShipPowered();
			if (self.Entity:GetNWBool("AGPShipPowered",false) != sp) then self.Entity:SetNWBool("AGPShipPowered",sp); end
		end


	if(not timer.Exists("Stargate_blackhole_active"..self:EntIndex()) and self.IsOpen and IsValid(self.EventHorizon) and self.EventHorizon:IsOpen() and self.BlackholeActive) then --black hole searches for gate and turns this on
		local HasWhirl = false
		local pullforce = 50

		if(self:AGPHasFunnel()) then
			HasWhirl = true --this is unused currently

			-- AGP: after a minute the horizon is drawn out of the back of the ring as a funnel, like in SG-1 "A Matter of Time"
			timer.Create("stargate_blackhole_whirlpool"..self:EntIndex(),60,1,function()
				if(IsValid(self) and IsValid(self.EventHorizon)) then
					pullforce = 100
					self.AGPFunnelDue = self.EventHorizon
					self:AGPFunnelCheck()
				end
			end)

			local id = self:EntIndex() -- (the gate may be gone when the timer looks)
			timer.Create("stargate_whirlpool_check"..id,0.1,0,function()
				if(not IsValid(self) or not IsValid(self.EventHorizon)) then
					timer.Remove("stargate_whirlpool_check"..id)

					if(IsValid(self.whirlpool)) then self.whirlpool:Remove() end
				end
			end)
		end

		--setting angular velocity might be better, will have to test later, but i know this will just work so
		local id = self:EntIndex()
		timer.Create("Stargate_blackhole_active"..id,0.01,0,function()
			if(IsValid(self) and IsValid(self.EventHorizon)) then
				if(self.Outbound and not self.HasBlackhole) then
					local targets = ents.FindInSphere(self.Entity:GetPos(),2000) --make this range slowly increase later
					local mid, front = self.Entity:GetPos(), self.Entity:GetForward()

					for k,v in pairs(targets) do
						-- AGP: only what is in front of the ring: the back of the horizon draws nothing in
						if(v:GetClass() ~= "black_hole_power" and (v:GetPos() - mid):Dot(front) > 0) then
							local direction = (v:GetPos() - self.Entity:GetPos()):GetNormalized()

							if(v:IsPlayer()) then
								v:SetVelocity(direction * -pullforce) --make push force increase slowly to something like 2x gravity so it can pull you off the ground
							elseif(IsValid(v:GetPhysicsObject())) then
								v:GetPhysicsObject():AddVelocity(direction * -pullforce)
							end
						end
					end
				end

				-- AGP: the horizon is not turned any more (it stuttered, the series shows a still horizon)
				
			else
				timer.Remove("Stargate_blackhole_active"..id)
			end
		end)
	end
end

--################# Server convars to client by AlexALX
function ENT:ConvarsThink(send)
	if (not IsValid(self)) then return end;

	local convar = GetConVar("stargate_candial_groups_dhd"):GetInt()
	if (send or convar != self.Entity:GetNetworkedInt("CANDIAL_GROUP_DHD")) then
		if (send) then self.Entity:SetNWInt("CANDIAL_GROUP_DHD",0); end
		self.Entity:SetNWInt("CANDIAL_GROUP_DHD",convar);
	end
	convar = GetConVar("stargate_candial_groups_menu"):GetInt()
	if (send or convar != self.Entity:GetNetworkedInt("CANDIAL_GROUP_MENU")) then
		if (send) then self.Entity:SetNWInt("CANDIAL_GROUP_MENU",0); end
		self.Entity:SetNWInt("CANDIAL_GROUP_MENU",convar);
	end
	convar = GetConVar("stargate_sgu_find_range"):GetInt()
	if (send or convar != self.Entity:GetNetworkedInt("SGU_FIND_RANDE")) then
		if (send) then self.Entity:SetNWInt("SGU_FIND_RANDE",0); end
		self.Entity:SetNWInt("SGU_FIND_RANDE",convar);
	end
	convar = GetConVar("stargate_group_system"):GetBool()
	if (send or convar != self.Entity:GetNetworkedBool("SG_GROUP_SYSTEM")) then
		if (send) then self.Entity:SetNWInt("SG_GROUP_SYSTEM",0); end
		self.Entity:SetNWBool("SG_GROUP_SYSTEM",convar);
		if (not send) then self.Entity:ChangeSystemType(convar,true); end -- reload
	end
	convar = GetConVar("stargate_block_address"):GetInt()
	if (send or convar != self.Entity:GetNetworkedInt("SG_BLOCK_ADDRESS")) then
		if (send) then self.Entity:SetNWInt("SG_BLOCK_ADDRESS",0); end
		self.Entity:SetNWInt("SG_BLOCK_ADDRESS",convar);
	end
	convar = GetConVar("stargate_energy_dial"):GetInt()
	if (send or convar != self.Entity:GetNetworkedInt("SG_ENERGY")) then
		if (send) then self.Entity:SetNWInt("SG_ENERGY",0); end
		self.Entity:SetNWInt("SG_ENERGY",convar);
	end
	convar = GetConVar("stargate_energy_dial_spawner"):GetInt()
	if (send or convar != self.Entity:GetNetworkedInt("SG_ENERGY_SP")) then
		if (send) then self.Entity:SetNWInt("SG_ENERGY_SP",0); end
		self.Entity:SetNWInt("SG_ENERGY_SP",convar);
	end
	convar = GetConVar("stargate_dhd_destroyed_energy"):GetInt()
	if (send or convar != self.Entity:GetNetworkedInt("SG_ENERGY_DHD_K")) then
		if (send) then self.Entity:SetNWInt("SG_ENERGY_DHD_K",0); end
		self.Entity:SetNWInt("SG_ENERGY_DHD_K",convar);
	end
	convar = GetConVar("stargate_vgui_glyphs"):GetInt()
	if (send or convar != self.Entity:GetNetworkedInt("SG_VGUI_GLYPHS")) then
		if (send) then self.Entity:SetNWInt("SG_VGUI_GLYPHS",0); end
		self.Entity:SetNWInt("SG_VGUI_GLYPHS",convar);
	end
	convar = GetConVar("stargate_atlantis_override"):GetInt()
	if (send or convar != self.Entity:GetNetworkedInt("SG_ATL_OVERRIDE")) then
		if (send) then self.Entity:SetNWInt("SG_ATL_OVERRIDE",0); end
		self.Entity:SetNWInt("SG_ATL_OVERRIDE",convar);
	end
	if (send or self.sendpos==nil or self.sendpos != self.Entity:GetPos()) then
		self.sendpos = self.Entity:GetPos();
		self:RefreshGateList("pos",self.sendpos,"vector");
	end
	self:AGPSendDialPos(send);
end

-- AGP: a gate aboard a walk-in ship counts from the ship: the dial menu needs that place too (it took the parked interior's,
-- and listed the short address of a gate that is out of its range, or the long one of a gate that is not)
function ENT:AGPSendDialPos(send)
	if (not IsValid(self.AGPDialFrom)) then return end
	local from = AGPDialPos(self.Entity);
	if (send or self.senddialpos==nil or self.senddialpos:DistToSqr(from) > 20*20) then
		self.senddialpos = from;
		self:RefreshGateList("dialpos",from,"vector");
	end
end

--################# @Llapp
function ENT:Spark()
    local spawnflags = 512;
    local maxdelay = math.Round(math.Clamp(60, .12, 120));
    local magnitude = math.Round(math.Clamp(0.38, .5, 15));
    local traillength = math.Round(math.Clamp(0.45, .12, 15));
    if(math.Round(math.Clamp(1, 0, 1)) == 1)then
	    spawnflags = spawnflags + 128;
	end
    if(math.Round(math.Clamp(1, 0, 1)) == 0)then
	    spawnflags = spawnflags + 256;
	end
    local e = ents.Create("env_spark");
    e:SetPos(self.Entity:GetPos());
    e:SetAngles(self.Entity:GetAngles());
    e:SetParent(self.Entity);
    e:SetKeyValue("MaxDelay", tostring(maxdelay));
    e:SetKeyValue("Magnitude", tostring(magnitude));
    e:SetKeyValue("TrailLength", tostring(traillength));
    e:SetKeyValue("spawnflags", tostring(spawnflags));
    e:Spawn();
    e:Activate();
    self.SparkEnt = e;
    return e;
end

--################# @Llapp
function ENT:Sparks(chev)
	local pos = self.chevron_poss[chev];
	local rang = math.random(-45,45);
	self.SparkEnt:SetPos(self.Entity:LocalToWorld(pos));
	self.SparkEnt:SetAngles(self.Entity:GetAngles()+Angle(rang,rang,0));
	self.SparkEnt:Fire("SparkOnce", "", 0);
    self.SparkEnt:Fire("StartSpark", "", 0);
end

--################# When it get's hurt, make it flicker etc
function ENT:OnTakeDamage(dmg)
	if (not IsValid(dmg:GetAttacker()) || dmg:GetAttacker():GetClass() == "point_hurt" || dmg:GetAttacker():GetClass() == "kawoosh_hurt" || self:GetClass()=="stargate_orlin") then return end
	local damage = dmg:GetDamage();

	if(dmg:GetDamageType() == DMG_BLAST and (not self.GateSpawnerSpawned and not util.tobool(GetConVar("stargate_protect"):GetInt()) or self.GateSpawnerSpawned and not util.tobool(GetConVar("stargate_protect_spawner"):GetInt())))then
		local class = self.Entity:GetClass();
		if (class!="stargate_supergate" and not self.IsUniverseGate and class ~= "stargate_orlin") then
			for i=1,9 do
				if ((self.Entity:LocalToWorld(self.chevron_posd[i])-dmg:GetDamagePosition()):Length()<30) then
					if (self.chev_health[i]<0 and not self.chev_destroyed[i]) then
						self.chev_destroyed[i] = true;
						if (not (i==8 or i==9)) then
							self.ChevDestroyed = true;
						end
						self.Chevron[i]:Remove();
						self.Entity:SetNWBool("chevron"..i,false);
						if (self.Active) then
							self:AbortDialling();
							if(IsValid(self.EventHorizon)) then
								if(not self.EventHorizon:IsOpen()) then
									timer.Simple(3, function()
										if (IsValid(self.Entity) and self.IsOpen) then self:AbortDialling(); end
									end);
								end
							end
						end
						local effectdata = EffectData()
						effectdata:SetStart(self.Entity:LocalToWorld(self.chevron_posd[i])) // not sure if we need a start and origin (endpoint) for this effect, but whatever
						effectdata:SetOrigin(self.Entity:LocalToWorld(self.chevron_posd[i]))
						effectdata:SetScale(2)
						util.Effect( "HelicopterMegaBomb", effectdata )
					else
						self.chev_health[i] = self.chev_health[i]-damage;
					end
				end
			end
		end
	end

	if (dmg:GetDamageType() == DMG_BLAST) then
		if (self.WormHoleJumpNDMG>0 and IsValid(self.EventHorizon) and self.EventHorizon:IsOpen() and self.Outbound and not self.Jumped) then
			if (self.WormHoleJumpDMG>self.WormHoleJumpNDMG) then
				if (math.random(1,4)==4) then
					self:AbortDialling();
				else
					self:WormHoleJump();
				end
				self.WormHoleJumpDMG = 0;
				return
			else
				self.WormHoleJumpDMG = self.WormHoleJumpDMG + damage*math.Rand(0.5,1.1); -- bit randomise
			end
		end

		if (damage<=30) then
			self:Flicker(1);
		elseif (damage>30 and damage<=60) then
			self:Flicker(2);
		elseif (damage>60) then
			self:Flicker(3);
		end
	end

	// WormholeJump call is in gate_nuke
end

function ENT:SubFlicker(target,jump,super,dly)
	if (not IsValid(self.Entity)) then return end
	local delay = 0.5;
	if (jump) then
		if (self.EventHorizon.Unstable) then return end
		delay = 4.0;
		if (super) then	delay = 6.0; end
	end                   
	if (dly) then delay = dly end
	if (self.Jumping and not jump) then return end
	self.EventHorizon:Flicker()
	if (target) then
		self.Target.EventHorizon:Flicker()
	end
	timer.Simple(delay,function()
		if (self.Jumping) then return end
	    if(IsValid(self.EventHorizon) and self.EventHorizon:IsOpen())then
			self.EventHorizon:Flicker(true)
		    if (IsValid(self.Target) and not self.Target.IsSupergate and IsValid(self.Target.EventHorizon) and self.Target.EventHorizon:IsOpen()) then
				self.Target.EventHorizon:Flicker(true)
			end
		end
	end)
end

function ENT:Flicker(magnitude)
	if (not IsValid(self.Entity)) then return end
	if (not magnitude) then return end
	if(self.IsOpen) then
		if(not(IsValid(self.EventHorizon)) or IsValid(self.EventHorizon) and not self.EventHorizon:IsOpen()) then return end
		local target = false
		if (IsValid(self.Target) and not self.Target.IsSupergate and IsValid(self.Target.EventHorizon) and self.Target.EventHorizon:IsOpen()) then target = true end
		for i=1,magnitude do
			self:SubFlicker(target);
		end
	end
end

util.AddNetworkString("StarGate.VGUI.Menu");

--#################  Use - Open the Dial Menu @aVoN
function ENT:Use(p)
	if self.Cooldown or self.jammed then return end;
	if(IsValid(p) and p:IsPlayer()) then
		if(hook.Call("StarGate.Player.CanDialGate",GAMEMODE,p,self.Entity) == false) then return end; -- Not allowed to dial!
		if (self.DisMenu) then return end;
		local groupmenus = GetConVar("stargate_group_system"):GetBool();
		local alternatemenu = GetConVar("stargate_different_dial_menu"):GetBool();
		local candialg = GetConVar("stargate_candial_groups_menu"):GetBool();

		local allowed = true;
		if(hook.Call("StarGate.Player.CanModifyGate",GAMEMODE,p,self.Entity) == false) then
			-- He is not allowed to modify stuff!
			if (alternatemenu) then
				return false; -- no menu
			else
				allowed = false;
			end
		elseif(self.GateSpawnerProtected) then -- It's a protected gate. Can this user change it?
			allowed = hook.Call("StarGate.Player.CanModifyProtectedGate",GAMEMODE,p,self.Entity);
			if(allowed == nil) then allowed = (p:IsAdmin() or game.SinglePlayer()) end;
			if(not allowed and alternatemenu) then
				return false; -- no menu
			end
		end

		net.Start("StarGate.VGUI.Menu");
		net.WriteEntity(self.Entity);
		if (allowed) then
			if (alternatemenu) then
				net.WriteInt(-1,8);
			else
				net.WriteInt(0,8);
			end
		else
			net.WriteInt(2,8);
			net.WriteBit(candialg);
		end
		net.Send(p);
	end
end

function ENT:CAP_CanModify(ply)
	if (not IsValid(ply)) then return false end
	local allowed = true;
	if(hook.Call("StarGate.Player.CanModifyGate",GAMEMODE,ply,self.Entity) == false) then
		allowed = false;
	elseif(self.GateSpawnerProtected) then
		allowed = hook.Call("StarGate.Player.CanModifyProtectedGate",GAMEMODE,ply,self.Entity);
		if(allowed == nil) then allowed = (ply:IsAdmin() or game.SinglePlayer()) end;
	end
	return allowed;
end

--##################################
--#### Wire Inputs
--##################################

function ENT:TriggerInput(k,v,mobile,mdhd)
	self:TriggerInputDefault(k,v,mobile,mdhd);
end

--################# Wire input @aVoN
function ENT:TriggerInputDefault(k,v,mobile,mdhd)
	if(k == "Disable Autoclose") then
		self.DisAutoClose = util.tobool(v);
		self.Entity:SetNWBool("DisAutoClose",util.tobool(v));
	elseif(k == "Disable Menu") then
		self.DisMenu = util.tobool(v);
		self.Entity:SetNWBool("DisMenu",util.tobool(v));
	elseif(k == "Dial Address") then
		if ((self:GetWire("Dial Address",0) >= 1 or mobile and IsValid(mdhd) and mdhd:GetWire("Dial Address",0) >= 1) and not self.Active and self:CheckEnergy(true,true)) then
			local candialg = GetConVar("stargate_candial_groups_wire"):GetInt()
			if (self:GetLocale()==true or self.Entity:GetClass()=="stargate_supergate") then candialg = 0 end
			local char = string.char(v):upper();
			local a = self.DialledAddress;
			if(v == StarGate.KeysConst[KEY_ENTER] and (#a >= 6 and #a <= 9 and candialg==1 or #a == 6 or #a == 7 and a[7] == "#")) then -- Enter Key
				if(#a == 6 or #a == 7 and a[7] != "#") then
					table.insert(self.DialledAddress,"#");
				end
				if (#self.DialledAddress >= 7 and #self.DialledAddress <= 9) then
					table.insert(self.DialledAddress,"DIAL");
					local fast = self:GetWire("Dial Mode",0) == 1;
					local nox = self:GetWire("Dial Mode",0) >= 2;
					if (mobile and IsValid(mdhd)) then fast = mdhd:GetWire("Dial Mode",0) >= 1; nox = mdhd:GetWire("Dial Mode",0) >= 2; end
					if(self.Entity:GetClass() == "stargate_orlin") then fast = true end; -- orlin is ALWAYS dialling fast!
					if(self.Entity:GetClass()=="stargate_supergate" and nox) then nox = false; fast = true end -- fix: was "fasle" (undefined global)
					if (nox) then
						self:SetDialMode(false,true,true); -- If DialMode is 0, we dial slowly, if Dial Mode is greater we dial fast
						self.NoxDialingType = true;
						self:NoxStartDialling();
					else
						self:SetDialMode(false,fast); -- If DialMode is 0, we dial slowly, if Dial Mode is greater we dial fast
						self:StartDialling();
					end
				end
			elseif(v == 127) then -- Backspace key
				table.remove(self.DialledAddress);
			elseif(char:find("["..self.WireCharters.."]")) then -- Only alphanumerical and the @, #
				if(#self.DialledAddress < 9 and not table.HasValue(self.DialledAddress,char)) then
					table.insert(self.DialledAddress,char);
				end
			elseif ((v == StarGate.KeysConst[KEY_ENTER] or v == StarGate.KeysConst[KEY_BACKSPACE]) and self.Active and not self:IsShutdown()) then
				self:AbortDialling();
			end
		end
	elseif(k == "Start String Dial") then
		if ((self:GetWire("Start String Dial",0) >= 1 or mobile and IsValid(mdhd) and mdhd:GetWire("Start String Dial",0) >= 1) and not self.Active and self:CheckEnergy(true,true)) then
			local candialg = GetConVar("stargate_candial_groups_wire"):GetInt()
			if (self:GetLocale()==true or self.Entity:GetClass()=="stargate_supergate") then candialg = 0 end
			local a = self:GetWire("Dial String",""):upper():TrimExplode("");
			if (mobile and IsValid(mdhd)) then a = mdhd:GetWire("Dial String",""):upper():TrimExplode(""); end
			if (#a >= 6 and #a <= 9 and candialg==1 or #a == 6 or #a == 7 and a[7] == "#") then
				local abort = false
				self.DialledAddress = {}
				for _,v in pairs(a) do
					if (not abort and not table.HasValue(self.DialledAddress,v) and v:find("["..self.WireCharters.."]")) then
						table.insert(self.DialledAddress,v);
					else
						abort = true;
					end
				end
				if (not abort) then
					if(#a == 6 or #a == 7 and a[7] != "#") then
						table.insert(self.DialledAddress,"#");
					end
					if (#self.DialledAddress >= 7 and #self.DialledAddress <= 9) then
						table.insert(self.DialledAddress,"DIAL");
						local fast = self:GetWire("Dial Mode",0) == 1;
						local nox = self:GetWire("Dial Mode",0) >= 2;
						if (mobile and IsValid(mdhd)) then fast = mdhd:GetWire("Dial Mode",0) >= 1; nox = mdhd:GetWire("Dial Mode",0) >= 2; end
						if(self.Entity:GetClass() == "stargate_orlin") then fast = true end; -- orlin is ALWAYS dialling fast!
						if(self.Entity:GetClass()=="stargate_supergate" and nox) then nox = false; fast = true end -- fix: was "fasle" (undefined global)
						if (nox) then
							self:SetDialMode(false,true,true); -- If DialMode is 0, we dial slowly, if Dial Mode is greater we dial fast
							self.NoxDialingType = true;
							self:NoxStartDialling();
						else
							self:SetDialMode(false,fast); -- If DialMode is 0, we dial slowly, if Dial Mode is greater we dial fast
							self:StartDialling();
						end
					end
				end
			end
		end
	elseif(k == "Close") then
		if (v >= 1) then
			if (self.WireManualDial) then
				local n = table.getn(self.WireDialledAddress);
				local action = self.Sequence:New();
				action = self.Sequence:OnButtonDialFail(n,true);
				action = action + self.Sequence:DialFail(nil,true);
				self:RunActions(action);
			else
				self:AbortDialling();
			end
		end
	elseif(k == "Set Point of Origin") then
		-- AGP (a player's wish): more points of origin. 3 = Earth's Antarctic gate, 4 = P7J-989, 5 = the Phoenix
		-- planet: their symbol takes the top slot of the ring (where Earth's is) and the SG-1 DHD's "#" button, so the
		-- gate dials as in Earth mode. Only on gates with the SG-1 ring (SG-1, movie, Infinity, Virgo).
		v = math.floor(tonumber(v) or 0);
		if (v>=3 and v<=5 and self.FilmGlyphs) then v = 1 end -- the film ring has only Earth and Abydos
		if (v>=3 and v<=5 and self.AGPPoOGlyphs) then
			self.Entity:SetNWInt("Point_of_Origin",1);
			self.Entity:SetNWInt("AGP_PoO",v);
		elseif (v==1) then
			self.Entity:SetNWInt("Point_of_Origin",1);
			self.Entity:SetNWInt("AGP_PoO",1);
		elseif (v>=2) then
			self.Entity:SetNWInt("Point_of_Origin",2);
			self.Entity:SetNWInt("AGP_PoO",2);
		else
			self.Entity:SetNWInt("Point_of_Origin",0);
			self.Entity:SetNWInt("AGP_PoO",0);
		end
		if (self.AGPApplyPoO) then self:AGPApplyPoO() end
	elseif(k == "Transmit") then
		if (self.IsOpen and IsValid(self.Target) and self.Target.IsStargate and self.Target.IsOpen) then
			self.Target:SetWire("Received", v);
		end
	elseif(k == "Event Horizon Type") then
		if (StarGate.EventHorizonTypes[v] and not self.IsSuperGate) then
			self.EventHorizonType = v;
			self:SetNWString("EventHorizonType",self.EventHorizonType);
			if (IsValid(self.EventHorizon)) then
				self.EventHorizon:EHType(true);
			end
			if (v==self.DefEventHorizonType) then
				self.CustomEHType = nil
			else
				self.CustomEHType = true
			end
		end
	elseif(k == "Event Horizon Color") then
		self.CustomEHColor = true
		if (v.x==0 and v.y==0 and v.z==0) then
			local type = self.EventHorizonType;
			local Data = StarGate.EventHorizonTypes[type] or {}
			if (Data.Color) then v = Vector(Data.Color.r,Data.Color.g,Data.Color.b) self.CustomEHColor = nil end
		end
		self.EHColor = Color(v.x,v.y,v.z);
		self:SetNWVector("EHColor",v)
		if (IsValid(self.EventHorizon)) then
			self.EventHorizon:SetEHColor(self.EHColor);
		end
	end
end

--################# Wire ouput - Relay to a mobile DHD @aVoN
function ENT:WireOutput(k,v)
	if (not IsValid(self.Entity)) then return end
	--
	--
	--
	if (self.IsSupergate) then
		for _,e in pairs(ents.FindByClass("supergate_dhd")) do
			if (IsValid(e) and e.FindGate and e.SetWire and e:FindGate() == self) then
				e:SetWire(k,v);
			end
		end
		return
	end
	if (not self.DHDRange) then return end
	if (IsValid(self.LockedMDHD)) then
		self.LockedMDHD:SetWire(k,v);
	else
		local pos = self.Entity:GetPos();
		for _,e in pairs(ents.FindByClass("mobile_dhd")) do
			if(IsValid(e) and not IsValid(e.LockedGate)) then
				local e_pos = e:GetPos();
				local dist = (e_pos - pos):Length();
			 	if (dist <= self.DHDRange) then
					local add = true;
					for _,gate in pairs(self:GetAllGates()) do
						if(gate ~= self.Entity and (gate:GetPos() - e_pos):Length() < dist and not IsValid(gate.LockedMDHD)) then
							add = false;
							break;
						end
					end
					if(add) then
						e:SetWire(k,v);
					end
			 	end
			end
		end
	end
end

--################# If DHD is concept added by AlexALX
function ENT:IsConceptDHD()
	if(not (self and self.FindDHD)) then return false end;
	if (self.Entity:GetClass()=="stargate_atlantis" or self.IsUniverseGate) then return true end
	if (self.Entity:GetNetworkedInt("Point_of_Origin",0)==1) then
		return true;
	elseif (self.Entity:GetNetworkedInt("Point_of_Origin",0)>=2) then
		return false;
	end
	for _,v in pairs(self:FindDHD()) do
		if(v:IsValid() and v:GetClass() == "dhd_concept") then
			return true;
		end
	end
	if (table.Count(self:FindDHD())==0) then return true end
	return false;
end

--######################## @Alex, aVoN -- snap gates to cap ramps
-- a ramp with a holder at each end (Midway): the holder the player looks at. Straight into the open end the line of sight
-- runs through the whole station and hits nothing of it, so the holders themselves are looked for along it
-- returns the ramp and its holder (1 or 3 in its RampOffset), or nil
local function AimedHolder(t)
	if (not t.StartPos or not t.Normal) then return end
	local hit = IsValid(t.Entity) and t.Entity or nil;
	local far = (t.HitSky and 4096 or t.StartPos:Distance(t.HitPos)) + 64;
	local best, ramp, slot;
	for mdl, off in pairs(StarGate.RampOffset.Gates) do
		if (off[3]) then
			for _, e in ipairs(ents.FindByModel(mdl)) do
				if (e == hit or not hit) then
					for _, i in ipairs({ 1, 3 }) do
						-- where the line of sight crosses the holder's opening
						local c, n = e:LocalToWorld(off[i]), e:GetForward();
						local d = t.Normal:Dot(n);
						local s = math.abs(d) > 0.05 and (c - t.StartPos):Dot(n) / d or -1;
						if (s > 0 and s < far and (t.StartPos + t.Normal * s):Distance(c) < 240 and (not best or s < best)) then
							best, ramp, slot = s, e, i;
						end
					end
				end
			end
		end
	end
	if (ramp) then return ramp, slot end
	-- the station's side: the nearer end
	local off = hit and StarGate.RampOffset.Gates[(hit:GetModel() or ""):lower()];
	if (off and off[3]) then
		return hit, hit:LocalToWorld(off[1]):DistToSqr(t.HitPos) <= hit:LocalToWorld(off[3]):DistToSqr(t.HitPos) and 1 or 3;
	end
end

function ENT:CartersRamps(t)
	local e, slot = AimedHolder(t);
	e = e or t.Entity;
	if(not IsValid(e)) then return end;
	local RampOffset = StarGate.RampOffset.Gates;
	local mdl = (e:GetModel() or ""):lower();
	if(RampOffset[mdl]) then
		local i = slot or 1;
		-- Check, if there is already a gate snapped to it...
		local taken = {};
		for _,v in pairs(StarGate.GetConstrainedEnts(e,2) or {}) do
			if(IsValid(v) and v != self.Entity and not v:IsMarkedForDeletion() and v:GetClass():find("stargate_")) then
				if (not RampOffset[mdl][3]) then return end;
				taken[v:GetPos():DistToSqr(e:LocalToWorld(RampOffset[mdl][1])) <= v:GetPos():DistToSqr(e:LocalToWorld(RampOffset[mdl][3])) and 1 or 3] = true;
			end
		end
		if (taken[i]) then i = 4 - i end; -- that holder has its gate: the other one
		if (taken[i]) then return end;
		-- Freeze ramp
		local phys = e:GetPhysicsObject();
		if(phys:IsValid()) then
			phys:EnableMotion(false);
		end
		if (RampOffset[mdl][i+1]) then
			self.Entity:SetAngles(e:GetAngles() + RampOffset[mdl][i+1]);
		else
			self.Entity:SetAngles(e:GetAngles());
		end
		self.Entity:SetPos(e:LocalToWorld(RampOffset[mdl][i]));
		constraint.Weld(self.Entity,e,0,0,0,true);
		e.CDSIgnore = true; -- Fixes Combat Damage System destroying Ramps - http://mantis.39051.vs.webtropia.com/view.php?id=45
		return e;
	end
	if (e.AGPIsGround) then return end -- (as on the map: StandOnGround)
	-- set on the floor of a ship or on a prop (not a ramp, not the map): the ring stands a little above that floor. It sank
	-- into it, could not be moved, and its kawoosh tore into the floor.
	if (not t.HitNormal or t.HitNormal.z < 0.7) then return end
	local p = self.Entity:GetPhysicsObject();
	if (not IsValid(p)) then return end
	local mn, mx = p:GetAABB();
	local low = math.huge;
	for _, x in ipairs({ mn.x, mx.x }) do for _, y in ipairs({ mn.y, mx.y }) do for _, z in ipairs({ mn.z, mx.z }) do
		low = math.min(low, self.Entity:LocalToWorld(Vector(x, y, z)).z);
	end end end
	local lift = t.HitPos.z + 4 - low;
	if (lift > 0) then self.Entity:SetPos(self.Entity:GetPos() + Vector(0, 0, lift)) end
end

--
--
--
--
local LowPoints = {} -- model -> the points of its lowest 128 units, in its own space (4 units apart)
local function ModelLowPoints(ent)
	local mdl = tostring(ent:GetModel() or ""):lower();
	if (not mdl:find("%.mdl$")) then return end
	if (LowPoints[mdl] ~= nil) then return LowPoints[mdl] or nil end
	local verts = {};
	local ok, meshes = pcall(util.GetModelMeshes, mdl, 0);
	if (ok and istable(meshes)) then
		for _, m in ipairs(meshes) do
			for _, v in ipairs(m.verticies or m.triangles or {}) do
				if (v.pos) then verts[#verts + 1] = v.pos end
			end
		end
	end
	if (#verts == 0) then -- not readable here: the collision model
		local phys = ent:GetPhysicsObject();
		local cv = IsValid(phys) and phys.GetMeshConvexes and phys:GetMeshConvexes();
		for _, c in ipairs(cv or {}) do
			for _, v in ipairs(c) do if (v.pos) then verts[#verts + 1] = v.pos end end
		end
	end
	if (#verts == 0) then LowPoints[mdl] = false return end
	local low = math.huge;
	for _, v in ipairs(verts) do low = math.min(low, v.z) end
	local out, seen = {}, {};
	for _, v in ipairs(verts) do
		if (v.z < low + 128) then
			local k = math.floor(v.x / 4) .. "," .. math.floor(v.y / 4) .. "," .. math.floor(v.z / 4);
			-- (the lowest point itself always, not only the first one of its 4-unit cell)
			if (not seen[k] or v.z < seen[k].z) then
				if (not seen[k]) then out[#out + 1] = k end
				seen[k] = v;
			end
		end
	end
	for i, k in ipairs(out) do out[i] = seen[k] end
	LowPoints[mdl] = out;
	return out;
end

-- the gate's lowest points in the world: its own model and the parts parented to it that are drawn
function ENT:GroundPoints()
	local pts = {};
	local function add(ent, depth)
		if (ent == self.Entity or not ent:GetNoDraw()) then
			for _, v in ipairs(ModelLowPoints(ent) or {}) do pts[#pts + 1] = ent:LocalToWorld(v) end
		end
		if (depth < 3) then
			for _, c in ipairs(ent:GetChildren()) do if (IsValid(c)) then add(c, depth + 1) end end
		end
	end
	add(self.Entity, 0);
	return pts;
end

-- the ground under a point: the map, or something as firm as it (AGPIsGround: the Pyramid of Ra), whatever comes first
local function groundTrace(from, to)
	local g = util.TraceLine({ start = from, endpos = to, mask = MASK_SOLID_BRUSHONLY });
	local e = util.TraceLine({ start = from, endpos = to, mask = MASK_SOLID, ignoreworld = true, filter = function(x) return x.AGPIsGround == true end });
	if (e.Hit and not e.StartSolid and (not g.Hit or e.Fraction < g.Fraction)) then return e end
	return g;
end

-- called by the spawn functions when the gate was not set into a ramp (t = the spawn trace, p = the player)
function ENT:StandOnGround(t, p, gap)
	if (not t or not t.Hit or not t.HitPos or IsValid(t.Entity) and not t.Entity.AGPIsGround) then return end -- a ramp or a prop: CartersRamps
	gap = gap or 1;
	local e = self.Entity;
	-- a big gate moves away from the player first (as the spawn menu does afterwards), then it is set on the ground there
	if (IsValid(p) and StarGate.SpawnClear) then StarGate.SpawnClear(p, e) end
	local pts = e:GroundPoints();
	if (#pts == 0) then return end
	local low = math.huge;
	for _, v in ipairs(pts) do low = math.min(low, v.z) end
	-- flat: the lowest point gap above the aim point
	local lift = t.HitPos.z + gap - low;
	-- a slope: gap above the map under each point near the bottom (traced down from the gate's middle)
	local top = e:GetPos().z + lift;
	local need = lift;
	for _, v in ipairs(pts) do
		local z = v.z + lift;
		if (z < low + lift + 96) then
			local tr = util.TraceLine({ start = Vector(v.x, v.y, math.max(top, z)), endpos = Vector(v.x, v.y, z - 64), mask = MASK_SOLID, filter = function(x) return x:IsWorld() or x.AGPIsGround == true end });
			if (tr.Hit and not tr.StartSolid) then need = math.max(need, lift + tr.HitPos.z + gap - z) end
		end
	end
	e:SetPos(e:GetPos() + Vector(0, 0, need));
	--
	--
	--
	local up = self:AGPOpeningOverGround();
	if (up and up > 0) then e:SetPos(e:GetPos() - Vector(0, 0, up)); need = need - up; end
	return need;
end

-- how far the opening's lower edge (the ring's inside, under the gate's middle) is over the ground there (nil: no ground).
-- (traced down beside the middle too and the nearest kept: the Alteran and Wormhole X-Treme! rings are made of pieces with a
-- seam right under the middle, a single line there met only the ring's foot, 36 lower - the gate stood 36 too high; the lines
-- pass through the ground: on a slope across the gate the uphill ground beside the middle was taken for the ring, 4.6 high,
-- gateground 15-33-07)
function ENT:AGPOpeningOverGround()
	local e = self.Entity;
	local c = e:WorldSpaceCenter();
	local R, U = e:GetRight(), e:GetUp();
	local best;
	for s = -12, 12, 3 do
		local q = c + R * s;
		local tr = util.TraceLine({ start = q, endpos = q - U * 600, mask = MASK_SOLID, ignoreworld = true, filter = function(x) return x == e end });
		if (tr.Hit and tr.Entity == e and not tr.StartSolid and (not best or tr.HitPos.z > best)) then best = tr.HitPos.z end
	end
	if (not best) then return end
	local g = groundTrace(c, c - Vector(0, 0, 1200));
	if (not g.Hit or g.StartSolid) then return end
	return best - g.HitPos.z;
end

-- the gate's own collision hull (its points in the gate's frame, per model; false: none readable)
local HullPoints = {};
local function hullPoints(e)
	local mdl = tostring(e:GetModel() or ""):lower();
	if (HullPoints[mdl] ~= nil) then return HullPoints[mdl] or nil end
	local ph = e:GetPhysicsObject();
	local cv = IsValid(ph) and ph.GetMeshConvexes and ph:GetMeshConvexes();
	local pts = {};
	for _, c in ipairs(cv or {}) do
		for _, v in ipairs(c) do if (v.pos) then pts[#pts + 1] = v.pos end end
	end
	if (not IsValid(ph)) then return end -- (no physics yet: asked again later)
	HullPoints[mdl] = (#pts > 0) and pts or false;
	return HullPoints[mdl] or nil;
end

-- the gate's lowest point over the ground under it (negative: in the ground; nil: no ground)
-- AGP: measured on the gate's collision hull - what lies on the ground. The drawn model's low points (GroundPoints, still used
-- to stand a gate up) hold parts that reach far out of the ring's plane: a gate lying flat on the ground read 126 in the
-- ground, so it was taken for a gate standing in the ground - R would not unfreeze it, the physgun turned its collisions
-- off and on letting go it was lifted ~127 (gatetopple)
function ENT:AGPLowOverGround()
	local e = self.Entity;
	local low = math.huge;
	local hp = hullPoints(e);
	if (hp) then
		for _, v in ipairs(hp) do low = math.min(low, e:LocalToWorld(v).z) end
	else
		for _, v in ipairs(e:GroundPoints()) do low = math.min(low, v.z) end
	end
	if (low == math.huge) then return end
	local c = e:WorldSpaceCenter();
	local g = groundTrace(c, c - Vector(0, 0, 1200));
	if (not g.Hit or g.StartSolid) then return end
	return low - g.HitPos.z;
end

-- AGP: a gate that stands in the ground is moved with the physgun as if the ground were not there - its collisions are
-- off while it is held, so it does not pop out, fling or shake - and it is put down where it is let go: upright and in
-- or at the ground, set in again so far that the opening's lower edge is at the ground, and frozen (as gates
-- are); higher up it falls as any prop. Frozen in the ground, it is not unfrozen (the ground would throw it out): the
-- physgun moves it. Only a loose gate - one on a ramp or welded to something moves with that.
--
local function groundGate(e)
	return (IsValid(e) and e.IsStargate and e.AGPOpeningOverGround and not e.IsSupergate and not IsValid(e:GetParent())
		and not constraint.HasConstraints(e));
end
hook.Add("OnPhysgunPickup", "AGP.GateGroundHold", function(ply, e)
	if (not groundGate(e)) then return end
	local low = e:AGPLowOverGround();
	if (not low or low > -1) then return end
	local ph = e:GetPhysicsObject();
	if (not IsValid(ph)) then return end
	ph:EnableCollisions(false);
	e.AGPGroundHeld = true;
end);
local function putDown(e)
	if (not IsValid(e) or not e.AGPGroundHeld or e:IsPlayerHolding()) then return end
	e.AGPGroundHeld = nil;
	local ph = e:GetPhysicsObject();
	if (not IsValid(ph)) then return end
	local low = e:AGPLowOverGround();
	if (low and low <= 4 and e:GetUp().z > 0.9) then
		ph:EnableMotion(false);
		local up = e:AGPOpeningOverGround();
		if (up) then e:SetPos(e:GetPos() - Vector(0, 0, up)) end
	elseif (low and low < 1) then
		e:SetPos(e:GetPos() + Vector(0, 0, 1 - low)); -- (tipped over in the ground: out of it, then it falls as any prop)
	end
	ph:EnableCollisions(true);
	ph:Wake();
end
hook.Add("PhysgunDrop", "AGP.GateGroundHold", function(ply, e)
	if (IsValid(e) and e.AGPGroundHeld) then timer.Simple(0, function() putDown(e) end) end
end);
-- (frozen in the hand with a right click: the same, once the physgun has let go of it)
hook.Add("OnPhysgunFreeze", "AGP.GateGroundHold", function(wep, phys, e, ply)
	if (IsValid(e) and e.AGPGroundHeld) then timer.Simple(0, function() putDown(e) end) end
end);
hook.Add("CanPlayerUnfreeze", "AGP.GateGroundHold", function(ply, e)
	if (groundGate(e)) then
		local low = e:AGPLowOverGround();
		if (low and low < -1) then return false end
	end
end);
-- AGP: a physgun ray that lies exactly in a gate's mirror plane can make the physgun take hold of the gate at the
-- player's eye instead of where the beam meets it: the gate then only swings around the player when he turns and
-- cannot be lifted or lowered. It happens with a gate from the menu (it stands on the crosshair, facing the player) when
-- the player only looks up or down before he grabs it, and the physgun keeps it so: it turns a held gate with the player.
-- Such a ray moves the gate a hair (0.1) to the side before the physgun takes it.
hook.Add("PhysgunPickup", "AGP.GateMirrorRay", function(ply, e)
	if (not IsValid(e) or not e.IsStargate or not IsValid(ply) or not ply:IsPlayer() or IsValid(e:GetParent())) then return end
	if (StarGate.Hook and StarGate.Hook.PhysgunPickup and StarGate.Hook.PhysgunPickup(ply, e) == false) then return end
	local sp, aim = ply:GetShootPos(), ply:GetAimVector();
	local right = e:GetRight();
	if (math.abs(aim:Dot(right)) > 0.001) then return end
	local tr = util.TraceLine({ start = sp, endpos = sp + aim * 32768, filter = ply, mask = MASK_SHOT });
	if (tr.Entity ~= e or math.abs((tr.HitPos - e:GetPos()):Dot(right)) > 0.01) then return end
	e:SetPos(e:GetPos() + right * 0.1);
end);

--######################## Check if gate in ramp (for gatespawner) by AlexALX
function ENT:CheckRamp()
	if (self.Entity:GetClass()=="stargate_orlin"||self.Entity:GetClass()=="stargate_supergate") then return false; end;
	for _,e in pairs(ents.FindInSphere(self.Entity:GetPos(),100)) do
		if (e.IsRamp) then
			constraint.Weld(self.Entity,e,0,0,0,true);
			break;
		end
	end
end

-- AGP: a new look: the model's own physics body, frozen or not as the old one, and still welded to its ramp (the old body's welds go with it)
function ENT:AGPNewBody(model)
	local phys = self.Entity:GetPhysicsObject();
	local moves = IsValid(phys) and phys:IsMotionEnabled();
	local ramps = {};
	for _,c in ipairs(constraint.FindConstraints(self.Entity,"Weld")) do
		local o = c.Ent1 == self.Entity and c.Ent2 or c.Ent1;
		if (IsValid(o) and o.IsRamp) then ramps[o] = true end
	end
	constraint.RemoveConstraints(self.Entity,"Weld"); -- (takes them out of the list at once: a weld still listed keeps the new one away)
	self.Entity:SetModel(model);
	self.Entity:PhysicsInit(SOLID_VPHYSICS);
	self.Entity:SetMoveType(MOVETYPE_VPHYSICS);
	self.Entity:SetSolid(SOLID_VPHYSICS);
	phys = self.Entity:GetPhysicsObject();
	if (IsValid(phys)) then phys:EnableMotion(moves) end
	for o in pairs(ramps) do constraint.Weld(self.Entity,o,0,0,0,true) end
end

-- simple energy transfer function @AlexALX
function ENT:TransferResource(resname,value)
	if not resname then return -1; end
	resname = resname:lower();
	value = tonumber(value);
	local is_energy = (resname=="energy")
	local Transfer = self.EnergyTransfer
	local NextTransfer = self.NextTransfer
	local MaxTransfer = self.MaxEnergyTransfer
	if not is_energy then
		Transfer = self.ResTransfer
		NextTransfer = self.NextResTransfer
		MaxTransfer = self.MaxResTransfer
	end
	if not self.HasRD or not value or not Transfer then return -1; end
	if not is_energy and table.Count(self.ResTransferClasses)>0 and not self.ResTransferClasses[resname] then return -1 end
	if NextTransfer and NextTransfer>CurTime() then return 0; end
	if self.IsOpen and IsValid(self.Target) and self.Target.IsOpen then
		local origin = self;
		local target = self.Target;
		if (value<0) then
			value = value * -1;
			origin = self.Target;
			target = self;
		end
		if MaxTransfer>0 and value>MaxTransfer then value = MaxTransfer end
		if (StarGate.WireRD.Connected(target) and origin:GetResource(resname)>0) then
			-- we can only transport energy at both ends due to stargate rules, also if there is iris then block tranfser
			if not is_energy and not origin.Outbound or origin:IsBlocked(true) or target:IsBlocked(true) then return 0 end
			local energy = origin:GetResource(resname);
			local capacity = target:GetNetworkCapacity(resname);
			local tenergy = target:GetResource(resname);
			if (value>capacity) then value = capacity end
			if (energy<value) then value = energy end
			if (tenergy+value>capacity) then value = capacity-tenergy end
			if (value>0) then
				origin:ConsumeResource(resname,value);
				target:SupplyResource(resname,value);
				if is_energy then
					self.NextTransfer = CurTime()+self.EnergyTransInterval;
				else
					self.NextResTransfer = CurTime()+self.ResTransInterval;
				end
				return value;
			end
		end
	end
	return 0;
end

function ENT:FakeDelay() return true end;

-- AGP: CAP's "StarGateExtraDupeInfo" is back (already missing in the CAP Enhanced import): copies, Adv. Dupe and game
-- saves lost the SGC type, 9-chevron mode, chevron light, classic mode, Atlantis type, destroyed chevrons and a custom
-- event horizon colour/type. Same modifier name and fields as CAP (old CAP dupes paste right), plus the Atlantis
-- "Alternative Slow Dial". Each setting is restored through the gate's own Wire input, which also sets the network
-- bool (right-click menu) and the Wire output; a gate without that input ignores it.
local AGPDupeVars = {
	{"RingInbound", "SGC Type"},
	{"ChevLight", "Chevron Light"},
	{"Classic", "Classic Mode"},
	{"AtlType", "Atlantis Type"},
	{"Chev9Special", "9 Chevron Mode"},
	{"FasterDial", "Alternative Slow Dial"},
	{"FilmGlyphs", "Film Symbols"},
};
-- the one StarGate.LifeSupportAndWire gave us in shared.lua (Wire and Resource Distribution links): still called
local AGPWirePreEntityCopy = ENT.PreEntityCopy;

function ENT:PreEntityCopy()
	local dupeInfo = {};
	if (self.IsGroupStargate) then
		if (self.ChevDestroyed) then
			dupeInfo.ChevDestroyed = self.ChevDestroyed;
		end
		for key,value in pairs(self.chev_destroyed or {}) do
			if (value) then
				dupeInfo.chev_destroyed = dupeInfo.chev_destroyed or {}
				dupeInfo.chev_destroyed[key] = value;
			end
		end
	end
	for _,var in ipairs(AGPDupeVars) do
		if (self[var[1]]) then
			dupeInfo[var[1]] = self[var[1]];
		end
	end
	if (self.CustomEHColor and self.EHColor) then
		dupeInfo.CustomEHColor = self.EHColor;
	end
	if (self.CustomEHType) then
		dupeInfo.CustomEHType = self.EventHorizonType;
	end
	-- the point-of-origin choice (right-click menu or wire) was lost in dupes and saves
	local poo = self.Entity:GetNWInt("AGP_PoO",self.Entity:GetNWInt("Point_of_Origin",0));
	if (poo > 0) then dupeInfo.AGPPoO = poo; end
	dupeInfo.AGPRingSymbols = self.AGPRingSymbols; -- the Pegasus gate's ring symbols
	dupeInfo.AGPRearVortex = self.AGPRearVortex;
	dupeInfo.AGPConcept = self.AGPConcept; -- the Universe, Movie or Tollan gate as first drawn
	dupeInfo.AGPNoFace = self.AGPNoFace; -- (the Tollan one without its steel sheet)
	dupeInfo.AGPDark = (self.AGPRim and not self.ChevLight) or nil; -- (the Movie one has its lights on from the start)
	duplicator.StoreEntityModifier(self, "StarGateExtraDupeInfo", dupeInfo);
	if (AGPWirePreEntityCopy) then
		AGPWirePreEntityCopy(self);
	elseif (StarGate.WireRD and StarGate.WireRD.PreEntityCopy) then
		StarGate.WireRD.PreEntityCopy(self);
	end
end

function ENT:PostEntityPaste(ply, Ent, CreatedEntities)
	if (StarGate.NotSpawnable(Ent:GetClass(),ply)) then self.Entity:Remove(); return end
	-- AGP: CAP's extra dupe info (see ENT:PreEntityCopy)
	local dupeInfo = Ent.EntityMods and Ent.EntityMods.StarGateExtraDupeInfo;
	if (istable(dupeInfo)) then
		if (self.IsGroupStargate and dupeInfo.ChevDestroyed) then
			self.ChevDestroyed = dupeInfo.ChevDestroyed;
		end
		local destroyed = self.IsGroupStargate and self.chev_destroyed and istable(dupeInfo.chev_destroyed) and dupeInfo.chev_destroyed or {};
		for key,value in pairs(destroyed) do
			local i = tonumber(key); -- a save's JSON may turn the numbers into strings
			if (i and value) then
				self.chev_destroyed[i] = true;
				-- gone, as when it was shot off (ENT:OnTakeDamage) or comes from the gate spawner
				if (istable(self.Chevron) and IsValid(self.Chevron[i])) then self.Chevron[i]:Remove() end
				self:SetNWBool("chevron" .. i, false);
			end
		end
		for _,var in ipairs(AGPDupeVars) do
			if (dupeInfo[var[1]]) then
				self[var[1]] = dupeInfo[var[1]];
				self:TriggerInput(var[2],1);
			end
		end
		local col = dupeInfo.CustomEHColor;
		if (istable(col) and col.r and col.g and col.b) then
			self:TriggerInput("Event Horizon Color",Vector(col.r,col.g,col.b));
		end
		if (isstring(dupeInfo.CustomEHType)) then
			self:TriggerInput("Event Horizon Type",dupeInfo.CustomEHType);
		end
		if (tonumber(dupeInfo.AGPPoO)) then
			self:TriggerInput("Set Point of Origin",tonumber(dupeInfo.AGPPoO));
		end
		if (dupeInfo.AGPConcept and self.AGPSetConcept) then self:AGPSetConcept() end
		if (dupeInfo.AGPNoFace and self.AGPSetFace) then self:AGPSetFace(false) end
		if (dupeInfo.AGPDark) then self:TriggerInput("Chevron Light",0) end
		if (tonumber(dupeInfo.AGPRearVortex)) then self:AGPSetRearVortex(dupeInfo.AGPRearVortex) end
		if (tonumber(dupeInfo.AGPRingSymbols)) then
			self:TriggerInput("Ring Symbols",tonumber(dupeInfo.AGPRingSymbols));
		end
	end
	StarGate.WireRD.PostEntityPaste(self,ply,Ent,CreatedEntities)
end

--################# AGP: show the chosen point of origin (a player's wish) The SG-1
-- ring (SG-1, movie, Infinity, Virgo gates) carries Earth's symbol at the top and Abydos' at the bottom as raised pieces.
-- For Earth's Antarctic gate, P7J-989 and the Phoenix planet our copy of that ring is shown instead, its top piece picked
-- by bodygroup "origin" (0 Earth, 1 Antarctic, 2 P7J-989, 3 Phoenix planet); the SG-1 DHDs near the gate show the same
-- symbol on their "#" button.
local AGP_RING_CAP = "models/madman07/stargate/ring_sg1.mdl"
local AGP_RING_POO = "models/agp/gates/agp_ring_sg1_poo.mdl"
local AGP_RING_MOVIE = "models/agp/gates/agp_ring_movie.mdl" -- the film's symbols, bodygroup "glyphs": 0 Earth (Giza), 1 Abydos
local AGP_RING_DRAWN = "models/agp/gates/agp_movie_concept_ring.mdl" -- the ring of the Movie gate as first drawn, always with the film's symbols: "glyphs" as above
local AGP_POO_NAME = { [1] = "earth", [2] = "abydos", [3] = "antarctic", [4] = "p7j989", [5] = "phoenix" }
-- each DHD's "#" button: texture prefix, unlit and lit material index (Abydos is CAP's own button, so it has none)
local AGP_POO_DHD = {
	dhd_sg1 = { "agp_dhd_sg1_", 0, 1 },
	dhd_infinity = { "agp_dhd_sgi_", 6, 7 },
	dhd_virgo = { "agp_dhd_sgi_", 6, 7 },
	dhd_concept = { "agp_dhd_concept_", 0, 1 }, -- CAP's concept "#" already shows Earth Alpha
}
local function AGPPoOMat(path) -- only textures that are installed
	return file.Exists("materials/" .. path .. ".vmt", "GAME") and path or nil
end

function ENT:AGPApplyPoO()
	if (not self.AGPPoOGlyphs or not IsValid(self.Ring)) then return end
	local poo = self.Entity:GetNWInt("AGP_PoO",0);
	local own = poo >= 3 and poo <= 5;
	local film = self.FilmGlyphs and util.IsValidModel(AGP_RING_MOVIE);
	for _, c in pairs(self.Ring:GetChildren()) do
		local m = IsValid(c) and c:GetModel() and c:GetModel():lower() or "";
		if (m == AGP_RING_DRAWN) then
			local bg = c:FindBodygroupByName("glyphs");
			if (bg >= 0) then c:SetBodygroup(bg, poo == 2 and 1 or 0) end
		elseif (m == AGP_RING_CAP or m == AGP_RING_POO or m == AGP_RING_MOVIE) then
			local skin = c:GetSkin();
			if (film) then
				c:SetModel(AGP_RING_MOVIE);
				c:SetSkin(skin);
				local bg = c:FindBodygroupByName("glyphs");
				if (bg >= 0) then c:SetBodygroup(bg, poo == 2 and 1 or 0) end
			else
				c:SetModel(own and AGP_RING_POO or AGP_RING_CAP);
				c:SetSkin(skin);
				if (own) then c:SetBodygroup(1, poo - 2) end
			end
		end
	end
	-- (a player's report: "changes on the DHD but stays as Earth"): the ring at rest shows the chosen origin at the top. Abydos'
	-- piece sits opposite Earth's; where a dial with it ends anyway. The film's ring has it at the top already
	if (not self.AGPRim and not self.Active and not self.NewActive and not self.IsOpen and not self.Ring.Moving and not self.Ring.WireMoving) then
		local a = self.Ring:GetLocalAngles();
		local abydos = poo == 2 and not self.FilmGlyphs;
		if (abydos or (poo >= 1 and not self.FilmGlyphs) or math.abs(math.abs(math.NormalizeAngle(a.r)) - 180) < 3) then
			self.Ring:SetLocalAngles(Angle(a.p, a.y, abydos and 180 or 0));
		end
	end
	for _, d in pairs(self.FindDHD and self:FindDHD() or {}) do
		StarGate.AGPDHDShowPoO(d);
	end
end

-- dhd_sg1: the "#" button (models/MarkJaw/dhd_new/buttons/b1.mdl) of a DHD whose gate has one of the new points of origin
function StarGate.AGPDHDShowPoO(d)
	if (not IsValid(d) or not d.Chevron or not d.ChevronNumber) then return end
	local cls = d:GetClass();
	local g = d.FindGate and d:FindGate();
	local v = IsValid(g) and g:GetNWInt("AGP_PoO",0) or 0;
	if (v >= 3 and not g.AGPPoOGlyphs) then v = 0 end
	local name = AGP_POO_NAME[v];
	if (cls == "dhd_city") then -- the City DHD with Milky Way glyphs: its centre button
		if (d.SetAGPPoOCentre) then d:SetAGPPoOCentre(name) end
		return
	end
	local t = AGP_POO_DHD[cls];
	if (not t) then return end
	local b = d.Chevron[d.ChevronNumber["#"] or 0];
	if (not IsValid(b)) then return end
	local off = name and AGPPoOMat("models/agp/dhd/" .. t[1] .. name .. "_off");
	if (b.AGPPoOShown == (off or false)) then return end
	b.AGPPoOShown = off or false;
	b:SetSubMaterial(t[2], off or "");
	b:SetSubMaterial(t[3], off and AGPPoOMat("models/agp/dhd/" .. t[1] .. name .. "_on") or "");
end

-- a DHD can be placed or moved near a gate at any time: check the few Milky Way DHDs now and then
local AGP_POO_DHD_CLASSES = { "dhd_sg1", "dhd_infinity", "dhd_virgo", "dhd_concept", "dhd_city" }
timer.Create("AGP_PoODHDs", 2, 0, function()
	for _, c in ipairs(AGP_POO_DHD_CLASSES) do
		for _, d in ipairs(ents.FindByClass(c)) do StarGate.AGPDHDShowPoO(d) end
	end
end)
