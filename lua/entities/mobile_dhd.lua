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

if (StarGate!=nil and StarGate.LifeSupportAndWire!=nil) then StarGate.LifeSupportAndWire(ENT); end -- When you need to add LifeSupport and Wire capabilities, you NEED TO CALL this before anything else or it wont work!
ENT.Type = "anim"
ENT.Base = "base_gmodentity"
ENT.PrintName = "DHD (Mobile)"
ENT.Author = "aVoN / AlexALX"
ENT.WireDebugName = "Mobile DHD"

ENT.Spawnable = false
ENT.AdminSpawnable = false

-- AGP: the field laptop, a mobile DHD whose screen shows its gate
function ENT:IsLaptop() return (self:GetModel() or ""):lower() == "models/agp/earth/dial_laptop.mdl" end

if SERVER then

--################# HEADER #################
if (StarGate==nil or StarGate.CheckModule==nil or not StarGate.CheckModule("base")) then return end
--################# Include
AddCSLuaFile();

--################# SENT CODE #################

--################# Init @aVoN
function ENT:Initialize()
	self:PhysicsInit(SOLID_VPHYSICS);
	self:SetMoveType(MOVETYPE_VPHYSICS);
	self:SetSolid(SOLID_VPHYSICS);
	self:SetUseType(SIMPLE_USE);
	self.Range = StarGate.CFG:Get("mobile_dhd","range",3000);
	--################# Wire!
	self:CreateWireInputs("Dial Address","Dial String [STRING]","Dial Mode","Transmit [STRING]","Start String Dial","Close","Disable Autoclose");
	self:CreateWireOutputs("Active","Open","Inbound","Chevron","Chevron Locked","Chevrons [STRING]","Dialing Address [STRING]","Dialing Mode","Dialing Symbol [STRING]","Dialed Symbol [STRING]","Received [STRING]");
	--################# Set physic and entity properties
	local phys = self:GetPhysicsObject();
	if(phys:IsValid()) then
		phys:Wake();
		phys:SetMass(10);
	end
	self.LockedGate = NULL;
end

--################# Find nearest stargate @aVoN
-- FIXME: Add this to the stargate lib!
function ENT:FindGate()
	if (IsValid(self.LockedGate)) then return self.LockedGate; end
	local gate;
	local dist = self.Range;
	local pos = self:GetPos();
	for _,v in pairs(ents.FindByClass("stargate_*")) do
		if(v.IsStargate and not v.IsSupergate and (not IsValid(v.LockedMDHD) or v.LockedMDHD==self)) then
			local sg_dist = (pos - v:GetPos()):Length();
			if(dist >= sg_dist) then
				dist = sg_dist;
				gate = v;
			end
		end
	end
	return gate;
end

function ENT:Touch(ent)
	if not IsValid(self.LockedGate) then
		if (string.find(ent:GetClass(), "stargate")) then
			local gate = self:FindGate()
			if IsValid(gate) and gate==ent and not IsValid(gate.LockedMDHD) then
				self.LockedGate = gate;
				self:SetNWEntity("LockedGate",gate);
				gate.LockedMDHD = self;
				gate:SetNWEntity("LockedMDHD",self);
				local ed = EffectData()
 					ed:SetEntity( self )
 				util.Effect( "propspawn", ed, true, true )
			end
		end
	end
end

--################# Update the speech bubbles @aVoN
function ENT:Think()
	self:SetOverlayText("Mobile DHD");
	if (self:IsLaptop()) then self:LaptopThink() return true end
	self:NextThink(CurTime() + 5);
	return true;
end

-- what the laptop shows: its gate and 0 no gate, 1 ready, 2 dialling, 3 open, 4 incoming; and in "AGPDial" which chevron
-- locked for which symbol (the format: ParseDial in autorun/client/agp_laptop_screen.lua)
local CHEVKEY, LIT = {}, {};
for i = 1, 9 do CHEVKEY[i] = "chevron" .. i end
local USUAL = { [7] = { 1, 2, 3, 4, 5, 6, 7 }, [8] = { 1, 2, 3, 4, 5, 6, 8, 7 }, [9] = { 1, 2, 3, 4, 5, 6, 8, 9, 7 } };   -- the order most gates lock in

function ENT:LaptopThink()
	local now = CurTime();
	local g = self.AGPGateEnt;
	if (now >= (self.AGPNextFind or 0) or not IsValid(g)) then   -- the gate and its iris: looked up twice a second
		g = self:FindGate();
		self.AGPGateEnt, self.AGPNextFind = g, now + 0.45;
		local iris = IsValid(g) and g.GetIris and g:GetIris();
		self.AGPIrisShut = (IsValid(iris) and iris.IsActivated) and true or false;
	end
	local s = 0;
	if (IsValid(g)) then
		local busy = g.Active or g.NewActive or g.IsOpen;
		if (not busy) then s = 1 elseif (g.Outbound == false) then s = 4 elseif (g.IsOpen) then s = 3 else s = 2 end
	end
	self:SetNWEntity("AGPGate", IsValid(g) and g or NULL);
	self:SetNWInt("AGPGateState", s);
	local fast = false;
	if (s > 0) then
		fast = self:LaptopChevrons(g, s, now);
	elseif (self.AGPOrd) then
		self.AGPOrd = nil;
		self:SetNWString("AGPDial", "");
	end
	self:NextThink(now + (fast and 0.1 or 0.5));
end

-- the address a gate has dialled so far, as one string
local function DialString(g)
	local v;
	if (WireAddon and g.GetWire) then v = g:GetWire("Dialing Address", "", true) else v = g:GetNWString("DialledAddress", "") end
	return isstring(v) and v or "";
end

-- the symbol of lock i: from the gate's address table, else from what it has dialled so far ("." = not known)
local function SymbolAt(g, a, i, s)
	if (s == 4) then return "." end
	local c = istable(a) and a[i];
	c = (c != nil and c != false) and tostring(c) or "";
	if (#c != 1) then c = DialString(g):sub(i, i) end
	if (#c != 1 or c == ":" or c == ".") then return "." end
	return c;
end

-- the top chevron also lights while each symbol is encoded: it only counts as a lock for the last symbol, that is when
-- it comes on (rising) with all the others locked, or when the gate reports its lock
local function TopLocks(g, o, s, count, whole, rising)
	if (s != 2) then return true end
	if (rising and not o.fresh and o.n >= (whole and count - 1 or 6)) then return true end
	return WireAddon != nil and g.GetWire != nil and g:GetWire("Chevron Locked", 0, true) == 1;
end

-- keeps the order in which the gate's chevrons locked; true while it has to be watched closely
function ENT:LaptopChevrons(g, s, now)
	local o = self.AGPOrd;
	if (not o) then o = { sym = {}, n = 0, pend = 0, pendT = 0, boxes = 7 }; self.AGPOrd = o end
	local changed = false;
	if (o.gate != g) then o.gate, o.n, o.pend, o.boxes, o.fresh, changed = g, 0, 0, 7, true, true end   -- (fresh: its chevrons were not seen coming on)
	-- the address being dialled as far as the gate knows it ("DIAL" ends a whole one); incoming: only its length
	local a = g.DialledAddress;
	if (s == 4) then a = IsValid(g.Target) and g.Target.DialledAddress or nil end
	local count, whole = 0, false;
	if (istable(a)) then
		count = #a;
		if (a[count] == "DIAL") then count, whole = count - 1, true end
	end
	local any = false;
	for i = 1, 9 do
		LIT[i] = g:GetNWBool(CHEVKEY[i], false);
		if (not LIT[i] and istable(g.Chevron) and IsValid(g.Chevron[i])) then   -- the film gate's chevrons lock without a light
			LIT[i] = g.Chevron[i]:GetNWString("ChevAnim", "") == "chevlocked";
		end
		any = any or LIT[i];
	end
	any = any or (g.IsUniverseGate and s == 4) or false;   -- (called, a Universe gate lights no chevron)
	local boxes = math.max(math.Clamp(count, 7, 9), any and o.boxes or 7);
	if (not any) then
		if (o.n > 0 or o.pend != 0) then o.n, o.pend, changed = 0, 0, true end
	elseif (g.IsUniverseGate) then   -- its chevrons all light together: the boxes follow the dialled symbols
		local k = (s == 2) and math.max(o.n, #DialString(g)) or boxes;
		if (o.pend != 0) then o.pend, changed = 0, true end
		for i = o.n + 1, math.min(k, boxes) do
			o[i], o.sym[i], o.n, changed = USUAL[boxes][i], SymbolAt(g, a, i, s), i, true;
		end
	else
		local w = 0;
		for r = 1, o.n do   -- a chevron that went dark again was no lock
			local c = o[r];
			if (LIT[c]) then w = w + 1; o[w], o.sym[w] = c, o.sym[r] else changed = true end
		end
		o.n = w;
		if (o.pend != 0 and not LIT[o.pend]) then o.pend, changed = 0, true end
		for j = 1, 9 do   -- new ones; several in one step count in the usual order
			local c = USUAL[9][j];
			local known = (c == o.pend);
			for r = 1, o.n do known = known or o[r] == c end
			if (LIT[c] and not known) then
				changed = true;
				if (c == 7 and not TopLocks(g, o, s, count, whole, true)) then
					o.pend, o.pendT = 7, now;
				else
					o.n = o.n + 1;
					o[o.n], o.sym[o.n] = c, SymbolAt(g, a, o.n, s);
				end
			end
		end
		if (o.pend != 0 and (now - o.pendT > 2.5 or TopLocks(g, o, s, count, whole, false))) then
			o.n = o.n + 1;
			o[o.n], o.sym[o.n], o.pend, changed = o.pend, SymbolAt(g, a, o.n, s), 0, true;
		end
	end
	boxes = math.Clamp(math.max(boxes, o.n), 7, 9);
	local dsym = ".";
	if (s == 2) then
		local c = g.DiallingSymbol;
		if (c == nil and WireAddon and g.GetWire) then c = g:GetWire("Dialing Symbol", "", true) end
		c = tostring(c or "");
		if (#c == 1 and c != ":") then dsym = c end
	end
	local flags = (self.AGPIrisShut and 1 or 0) + (g.IsOpen and 2 or 0);
	if (changed or dsym != o.dsym or flags != o.flags or boxes != o.boxes or not o.sent) then
		o.dsym, o.flags, o.sent = dsym, flags, true;
		self:SetNWString("AGPDial", boxes .. flags .. dsym .. o.pend .. table.concat(o, "", 1, o.n) .. ":" .. table.concat(o.sym, "", 1, o.n));
	end
	o.boxes, o.fresh = boxes, false;
	return o.pend != 0 or (not g.IsOpen and (any or s == 2 or s == 4));
end

--################# Use @aVoN
function ENT:Use(p)
	self:OpenMenu(p);
end

--################# Open the menue @aVoN
function ENT:OpenMenu(p)
	if(not IsValid(p)) then return end;
	local e = self:FindGate();
	if(not IsValid(e)) then return end;
	if(hook.Call("StarGate.Player.CanDialGate",GAMEMODE,p,e) == false) then return end;
	net.Start("StarGate.VGUI.Menu");
	net.WriteEntity(e);
	net.WriteInt(1,8);
	net.WriteEntity(self.Entity); -- (the window closes with this device too)
	net.Send(p);
end

--################# Wire input - Relay to the gate @aVoN
function ENT:TriggerInput(k,v)
	local gate = self:FindGate();
	if(IsValid(gate)) then
		gate:TriggerInput(k,v,true,self);
	end
end

function ENT:OnRemove()
	if (IsValid(self.LockedGate)) then
		self.LockedGate.LockedMDHD = nil;
		self.LockedGate:SetNWEntity("LockedMDHD",NULL);
	end
end

function ENT:PreEntityCopy()
	local dupeInfo = {};

	if (IsValid(self.LockedGate)) then
		dupeInfo.LockedGate = self.LockedGate:EntIndex();
	end

    duplicator.StoreEntityModifier(self, "StarGateMDHDInfo", dupeInfo)
	StarGate.WireRD.PreEntityCopy(self);
end

function ENT:PostEntityPaste(ply, Ent, CreatedEntities)
	if (StarGate.NotSpawnable(Ent:GetClass(),ply)) then self.Entity:Remove(); return end

	local dupeInfo = Ent.EntityMods.StarGateMDHDInfo
	if (dupeInfo and dupeInfo.LockedGate and CreatedEntities[dupeInfo.LockedGate]) then
		self.LockedGate = CreatedEntities[dupeInfo.LockedGate];
		self:SetNWEntity("LockedGate",self.LockedGate);
		CreatedEntities[dupeInfo.LockedGate].LockedMDHD = self.Entity;
		CreatedEntities[dupeInfo.LockedGate]:SetNWEntity("LockedMDHD",self.Entity);
	end

	StarGate.WireRD.PostEntityPaste(self,ply,Ent,CreatedEntities)
end

end

if CLIENT then

-- the laptop's screen: drawn by autorun/client/agp_laptop_screen.lua
function ENT:DrawLaptopScreen()
	AGP.LaptopScreen.Draw(self);
end

function ENT:Draw()
	self:DrawModel();
	if (not self:IsLaptop() or not (AGP and AGP.LaptopScreen)) then return end
	local eye = self:WorldToLocal(EyePos());
	if (eye.x < -10.5 or eye:LengthSqr() > 1000000) then return end
	AGP.LaptopScreen.Prepare();
	cam.Start3D2D(self:LocalToWorld(Vector(-11.325 + 0.058, -8.4, 17.295 + 0.016)), self:LocalToWorldAngles(Angle(0, 90, 75)), 16.8 / 896);
	local ok, err = pcall(self.DrawLaptopScreen, self);
	cam.End3D2D();
	if (not ok) then error(err, 0) end
end

end
