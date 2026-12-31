/*
	Eventhorizon SENT for GarrysMod10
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

--################# Allowed for teleport? @aVoN
function ENT:Allowed(e,allow_parented)
	local class = e:GetClass();
	local phys = e:GetPhysicsObject();
	if(
		-- Must have a valid physics object and has to be unfrozen (except on crossbow_bolt or rpg_missile)
		(
			-- (a SpaceGrid ship's hull is a frozen body that its keel carries - it travels too)
			phys and phys:IsValid() and (phys:IsMoveable() or e.SpaceGridHull) and
			-- Do not teleport parente stuff or it may crash the server
			(allow_parented or not e:GetParent():IsValid()) and
			(
				--Players
				(e:IsPlayer() and not e:InVehicle()) or
				-- Vehicles
				e:IsVehicle() or
				-- NPCs
				e:IsNPC() or
				-- Weapons
				e:IsWeapon() or
				-- Allow props and constraints
				(class:find("prop_[prv]") or class:find("phys_")) or
				-- SENT's but not stargates
				(e.Type ~= nil and not class:find("stargate_"))
			)
		) or
		-- Grenades from weapons are always allowed
		class == "npc_grenade_frag" or
		class == "rpg_missile" or
		class == "grenade_ar2" or
		class == "crossbow_bolt" or
		class == "npc_satchel" or
		class == "prop_combine_ball" or
		class == "hunter_flechette" or -- Hunter flechette
		class == "grenade_helicopter" or -- Heli bombs
		class == "weapon_striderbuster" or -- Magnusson device
		class == "grenade_spit" -- Antlion poison blasts
	) then
		return true;
	end
	return false;
end

--################# Bones for vehicle teleportation @aVoN
function ENT:GetBones(e,pos)
	-- And as well, get the bones of an object
	local bones = {};
	if(e:IsVehicle() or e:GetClass() == "prop_ragdoll") then
		for i=0,e:GetPhysicsObjectCount()-1 do
			local bone = e:GetPhysicsObjectNum(i);
			if(bone:IsValid()) then
				table.insert(bones,{
					Entity=bone,
					Position=e:WorldToLocal(bone:GetPos()),
					Angles=e:WorldToLocalAngles(bone:GetAngles()), -- AGP: see ENT:AGPMoveBones
					Velocity=e:WorldToLocal(pos+bone:GetVelocity()),
					Spin=bone:GetAngleVelocity(), -- (its own turning, a wheel's rolling: the same at any angle)
				});
			end
		end
	end
	return bones;
end

--################# Retrieves an entities "Lenght", so it won't get stuck in a wall if you teleport it @aVoN
function ENT:GetEntityLenght(e,pos,fwd,lenght)
	if(lenght == 4096) then return 4096 end; -- Just stops CPU extensive calcs below if we are bigger than 4096.
	local offset = self.Entity:WorldToLocal(pos).x;
	local radius = e:BoundingRadius(); -- We use the bounding radius if calculation using the "better way" is too small.
	if(offset+radius <= lenght) then return lenght end; -- We are smaller compared to our previous lenght - So this object does not increase the size: Do not calc the stuff below because it might be CPU extensive.
	-- This is now a correct calculation of the length
	return math.Clamp(self.Entity:WorldToLocal(e:NearestPoint(pos+fwd)).x+offset,lenght,4096);
end

function ENT:GetAllGates(closed)
	local sg = {};
	for _,v in pairs(ents.FindByClass("stargate_*")) do
		if(v.IsStargate and not (closed and (v.IsOpen or v.Dialling))) then
			table.insert(sg,v);
		end
	end
	return sg;
end

function ENT:BlockedCFD(target,e)
	if (not IsValid(target)) then return false; end
    local pos = target:GetPos();
    for _,v in pairs(ents.FindByClass("call_forwarding_device")) do
     local e_pos = v:GetPos();
     local dist = (e_pos - pos):Length();
     if(dist <= 1000) then
	     local add = true;
	     for _,gate in pairs(self:GetAllGates()) do
	       if(gate ~= target:GetParent() and (gate:GetPos() - e_pos):Length() < dist) then
		       add = false;
		       break;
		     end
	     end
	     if(add and e:IsValid() and (e:IsPlayer() or e:IsNPC()))then
		     if(not target.Outbound and target.IsOpen and v.Activated)then
              return true;
           end
	     end
     end
    end
	return false;
end

--################# Prepares the teleport for the entity e and the attached entities a @aVoN
function ENT:PrepareTeleport(t)
	-- The BaseEntity (the one, which came first to the eventhorizon)
	local e = t.Entity;
	-- EventHorizons (Me,Target)
	local g ={self.Entity,self.Target}
	-- teleport us to the same passed gate, if the modul is exist and activated on he target gate @Llapp
	for _,gate in pairs(self:GetAllGates()) do
		if(gate == self.Target:GetParent()) then
       local pos = self.Target:GetPos();
	     for _,v in pairs(ents.FindByClass("call_forwarding_device")) do
		     local e_pos = v:GetPos();
		     local dist = (e_pos - pos):Length();
		     if(dist <= 1000) then
			     local add = true;
			     for _,gate in pairs(self:GetAllGates()) do
			       if(gate ~= self.Target:GetParent() and (gate:GetPos() - e_pos):Length() < dist) then
				       add = false;
				       break;
				     end
			     end
			     if(add and e:IsValid() and (e:IsPlayer() or e:IsNPC()))then
				     if(not gate.Outbound and gate.IsOpen and v.Activated)then
	              g ={self.Entity,self.Entity}
	            end
			     end
		     end
	     end
 		end
	end
	-- Positions of the EventHorizons and BaseEntity
	local p= {e:GetPos(),g[1]:GetPos(),g[2]:GetPos()};
	-- Angles
	local AngleDelta = g[2]:GetAngles()-g[1]:GetAngles();
	-- Return table
	local ret = {Attached={}};
	-- We need this for length calculation, so props wont get stuck after teleportation in a wall on the other side
	local fwd = self.Entity:GetForward()*4096; -- You should never have any bigger props - If yes, you seriously fail at using the gates
	local lenght = self:GetEntityLenght(e,p[1],fwd,0);
	-- ######### Calculate new positions,angles and velocity for attached
	for _,v in pairs(t.Attached) do
		local vel = v:GetVelocity();
		local ang = v:GetAngles();
		local pos = v:GetPos();
		local data = {
			Entity=v,
			Position={
				New=e:WorldToLocal(pos),
				Old=pos,
			},
			Velocity={
				New=e:WorldToLocal(vel+p[1]),
				Old=vel,
			},
			Angles={
				Old=ang,
				New=ang+AngleDelta,
				Delta=AngleDelta,
			},
			Bones=self:GetBones(v,pos),
		}
		lenght = self:GetEntityLenght(v,pos,fwd,lenght);
		table.insert(ret.Attached,data);
	end
	-- ######### Calculate new positions,angles and velocity for constraints
	-- No we don't do. Why? I found out, constraints are at the same placer - always. so, don't change them
	-- ######### Now change the base-entity itself
	local rotation_matrix = MMatrix.RotationMatrix(g[2]:GetUp(),180); -- It will rotate the new positions and velocity correctly to the enter/exit positions.
	local vel = e:GetVelocity();
	local ang = e:GetAngles();
	local new_pos = g[1]:WorldToLocal(p[1]); new_pos.x = 0; -- Making the x coordinate = 0 makes the prop getting teleported directly on the EH!
	ret.Entity={
		Entity=e;
		Position={
			New=g[2]:LocalToWorld(rotation_matrix*new_pos),
			Old=p[1],
		},
		Velocity={
			New=g[2]:LocalToWorld(rotation_matrix*g[1]:WorldToLocal(vel + p[2])) - p[3],
			Old=vel,
		},
		Angles={
			Old=ang,
			New=ang+AngleDelta,
			Delta=AngleDelta,
		},
		Bones=self:GetBones(e,p[1]),
	}
	-- ######### Calculate the heigh of the object, so it won't get stuck on the other sides ground
	-- FIXME: Seemed sometimes not to work properly. Invent a new check!
	local height = g[1]:BoundingRadius();
	local dir = Vector(0,0,height);
	-- AGP: the height on our side was measured from the base entity down, past it alone - the trace met the
	-- contraption's own floor (a ship's deck under its body) instead of the ground, and the far side set the ship
	-- that much lower. Its own parts are passed by.
	local own = {e};
	for _,v in pairs(t.Attached) do own[#own+1] = v end;
	for _,v in ipairs(table.Copy(own)) do for _,c in pairs(v:GetChildren()) do own[#own+1] = c end end;
	local trace={
		-- On our side
		util.QuickTrace(p[1],-1*dir,g[1]:GetTraceIgnoredEntities(unpack(own))),
		-- On the other event horizon
		util.QuickTrace(ret.Entity.Position.New+dir,-2*dir,g[2]:GetTraceIgnoredEntities()),
	}
	if(trace[1].Hit and trace[2].Hit) then
		local add_height = 5 + (1 - 2*trace[2].Fraction + trace[1].Fraction)*height;
		ret.Entity.Position.New = ret.Entity.Position.New + Vector(0,0,add_height);
	end
	-- ######### Calculate the lenght offset
	-- Do a similar thing now for the length/size of our "thing" we put into the eventhorizon, or it might get stuck on the other side (what we seriously do not want). - I hade some bad experiences with my puddle jumper getting stucked in a wall
	local dir = g[2]:GetForward();
	local trace = util.QuickTrace(p[3]-20*dir,-4096*dir,g[2]:GetTraceIgnoredEntities()); -- The -20*dir is a sort of "grace"-offset to make sure it does not collide really with anything
	ret.Entity.Position.New = ret.Entity.Position.New + dir*math.Clamp(lenght - (1-trace.Fraction)*4096,0,4096);
	ret.ExitEH = g[2]; -- AGP: the horizon it comes out of (ENT:AGPArriveFree)

	return ret;
end

--################# Get's every entity which should be ignored by a trace. For example, using it on the event horizon causes also getting the gate and the iris @aVoN
function ENT:GetTraceIgnoredEntities(...)
	local t = {};
	for _,v in pairs({...}) do
		table.insert(t,v);
	end
	table.insert(t,self.Entity);
	local parent = self.Entity:GetParent();
	if(IsValid(parent)) then
		table.insert(t,parent);
		if(IsValid(parent.Iris)) then
			table.insert(t,parent.Iris);
		end
	end
	return t;
end

-- AGP: a part that is no traveller by itself, but goes along on a ship: a Stargate, iris or DHD welded on (never a frozen
-- one: a base), and what rides on a SpaceGrid ship (frozen on its place, the ship carries it). Before, one such part and
-- the gate took nothing of the ship: it flew through the horizon as through air.
--
function ENT:AGPGoesAlong(v)
	if (IsValid(v.SGRiderOf)) then return true end
	local phys = v:GetPhysicsObject();
	if (not IsValid(phys) or not phys:IsMoveable()) then return false end
	return v.IsStargate == true or v.IsDHD == true or v:GetClass():find("stargate_") ~= nil;
end

--################# Retrieves the valid entites for a teleport from a given entity @aVoN
function ENT:GetEntitiesForTeleport(e)
	if(self:Allowed(e)) then
		local entities = {};
		--################# Attached Props and constraints
		local attached = StarGate.GetConstrainedEnts(e); -- Based on Tad2020's faster method to catch attached entities
		if(not attached) then attached = {e} end;
		--################# Filter specific entities
		-- FIXME: Check, if the stuff with "gmod_spawner" works right. I shrinked this function to have 1 instead of 3 for loops
		for _,v in pairs(attached) do
			if(v == self:GetParent()) then return false end; -- No stuff which is attached to the gate
			if(v:GetClass() == "gmod_spawner") then -- Do not teleport stuff which is attached to an gmod-spawner
				return {Entity=e,Attached={}};
			elseif(self:Allowed(v,true) or (v ~= e and self:AGPGoesAlong(v))) then -- Valid prop? If not, do not teleport the whole contraption!
				if(v ~= e and not IsValid(v:GetParent())) then -- test fix for not teleport parents by AlexALX (ent should be teleported with its parent automatically)
					table.insert(entities,v);
				end
			else
				return false;
			end
		end
		-- what goes along although nothing holds it to the contraption: a ship docked in its hangar (StarCore,
		-- sv_dock.lua, names its parts). It was left out of the ride and met the far gate on its own as the carrier
		-- came out - an incoming gate removed it. Only what may travel; it never stops the rest.
		local along = {};
		hook.Run("StarGate.TeleportAlong", e, entities, along);
		if (#along > 0) then
			local have = {[e] = true};
			for _,v in ipairs(entities) do have[v] = true end
			for _,v in ipairs(along) do
				if (IsValid(v) and not have[v] and v ~= self:GetParent() and not IsValid(v:GetParent()) and self:Allowed(v,true)) then
					have[v] = true;
					table.insert(entities,v);
				end
			end
		end
		return {Entity=e,Attached=entities};
	end
	return false;
end

-- AGP: a thing driven by physics leaves the far gate with exactly the speed it went in with, turned to that gate. Before,
-- the new speed was added to the old one it still had: with both gates facing the same way the two cancelled out and it only
-- crept out, with the gates facing each other's way it shot out twice as fast; a car or seat got no new speed at all. (Once
-- more a moment later: right after the move the engine can lose it.)
function ENT:AGPExitSpeed(e, vel)
	local function set()
		local phys = IsValid(e) and e:GetPhysicsObject();
		if (IsValid(phys) and phys:IsMoveable() and not e.AGPSetDownNow) then phys:Wake(); phys:SetVelocity(vel) end -- (a car: ENT:AGPSetDown)
	end
	set();
	timer.Simple(0.05, set);
end

-- AGP: a car's wheels, a body's limbs: each to its place on the thing, with its speed AND turned with it. Before, they kept
-- the direction they had at the first gate: the springs snapped them round and a car came out of the gate tumbling. (a body
-- that was moved still reports its old place and angle in the same tick, unless it was moved as a teleport: SetPos with
-- true first, then the angle. Nothing may read a place back here, so a second move sets them all again from the thing.)
function ENT:AGPMoveBones(e, bones)
	if (bones and #bones > 0) then e.AGPBonesNow = bones end -- (for ENT:AGPArriveFree in the same tick)
	for _,v in ipairs(bones or {}) do
		if (IsValid(v.Entity)) then
			v.Entity:SetPos(e:LocalToWorld(v.Position), true);
			if (v.Angles) then v.Entity:SetAngles(e:LocalToWorldAngles(v.Angles)) end
			v.Entity:SetVelocity(e:LocalToWorld(v.Velocity)-e:GetPos());
		end
	end
end

-- AGP: a car's wheels are the engine's: it brings them along by itself in the next tick, but facing as before, and turns them
-- round with a jerk in the moment the car's body is free (not before, however long the body stands). With its speed at
-- once, that jerk threw the car aside and sometimes spun it round. So all of it stands still where it comes out, is free
-- without speed for a few ticks (the body is kept quiet, the wheels turn round), then goes on with its speed.
function ENT:AGPSetDown(e, bones, settle)
	if (not IsValid(e) or not e:IsVehicle() or #bones < 2) then return end
	local list = {};
	for _, v in ipairs(bones) do
		local b = v.Entity;
		if (IsValid(b) and b:IsMotionEnabled()) then
			list[#list + 1] = { Body = b, Vel = e:LocalToWorld(v.Velocity) - e:GetPos(), Spin = v.Spin };
			b:EnableMotion(false);
		end
	end
	local tick = engine.TickInterval();
	settle = settle or 4;
	e.AGPSetDownNow = true;
	timer.Simple(tick * 2.5, function()
		for _, t in ipairs(list) do
			if (IsValid(t.Body)) then t.Body:EnableMotion(true); t.Body:Wake() end
		end
	end);
	for i = 0, settle do
		timer.Simple(tick * (2.6 + i), function()
			for _, t in ipairs(list) do
				local b = t.Body;
				if (IsValid(b)) then
					local go = i == settle;
					b:SetVelocity(go and t.Vel or vector_origin);
					if (b.SetAngleVelocity) then b:SetAngleVelocity(go and t.Spin or vector_origin) end
				end
			end
			if (i == settle and IsValid(e)) then e.AGPSetDownNow = nil end
		end);
	end
end

--################# Teleportation function for the EntityTables @aVoN
function ENT:TeleportEntity(t,base,basedata)
	-- Quick reference
	local g = {self.Entity,self.Target};
	local pos = t.Position;
	local bones = t.Bones;
	local e = t.Entity;
	local ang = t.Angles;
	local vel = t.Velocity;
	if(e == base) then -- Prop is the BaseEntity.
		--This thing here fixes the crashing bug for StaffBlasts and Drones, when they fly through the gate and collide before they actually were teleported (or during that time)
		-- I will not do this on the other entities to save resources because this is mainly for shots wich aren't constrained to any other things.
		-- Furthermore thirdparty SENTs will take their profits too with this method when they are "blasts" or "shots". And I actually do not know any Entity which can be constrained
		-- and uses Touch/StartTouch/EntTouch/PhysicsCollide and removes itself when this happens besides these "shots"
		local keys = {"Touch","StartTouch","EndTouch","PhysicsCollide","PhysicsSimulate"}; -- Backing up old functions
		local backup = {};
		for _,v in pairs(keys) do
			if(e[v]) then
				backup[v] = e[v];
				e[v] = function() end; -- Dummy
			end
		end
		timer.Simple(0.2,
			function()
				if(IsValid(e)) then
					for k,v in pairs(backup) do
						e[k] = v;
					end
				end
			end
		);
	else
		pos.New = base:LocalToWorld(pos.New);
		vel.New = base:LocalToWorld(vel.New)-base:GetPos();
	end
	-- ######### Player teleport
	if(e:IsPlayer()) then
		-- Start teleport effect
		umsg.Start("StarGate.CalcView.TeleportEffectStart",e);
		umsg.End();
		e.__PreviousMoveType = e.__PreviousMoveType or e:GetMoveType();
		e:SetMoveType(MOVETYPE_NOCLIP); -- Needed, or person dont get teleported correctly
		timer.Simple(0,
			function()
				if(IsValid(e)) then
					e:SetMoveType(e.__PreviousMoveType or 2);
					e.__PreviousMoveType = nil;
				end
			end
		);
		e:SetPos(pos.New);
		e:SetEyeAngles(e:GetAimVector():Angle() + Angle(0,ang.Delta.y+180,0));
		e:SetVelocity(vel.New-vel.Old);
	-- ######### Vehicle teleport
	elseif(e:IsVehicle()) then
		local ang = ang.New + Angle(0,180,0);
		-- This is a workaround: Vehicles should never have a pitch or roll if entering or exiting a gate (prevents them from spawning in ground and bug around)
		ang.r = 0;
		ang.p = 0;
		self:CleanBufferVars(e)
		e.___dir = 1;
		e:SetPos(pos.New);
		e:SetAngles(ang);
		self:AGPExitSpeed(e, vel.New);
		-- ######### Move the bones of the entity
		self:AGPMoveBones(e, bones);
	-- ######### normal Entity teleport (The "rest")
	else
		-- ######### Some special entity behaviour
		local class = e:GetClass();
		local immunity = e.__StargateTeleport;
		e = StarGate.Teleport:__Run(class,e,pos.New,ang.New,vel.New,pos.Old,ang.Old,vel.Old,ang.Delta);
		e.__StargateTeleport = immunity; -- Avoids a bug if we create a new prop (like it went wrong on the RPG missiles)
		if(not IsValid(e)) then return {} end; -- Must be a table, because in ENT:Teleport we "index" this entity (or we atleast try to)
		self:CleanBufferVars(e)
		e.___dir = 1;
		local phys = e:GetPhysicsObject();
		-- ######### Teleport
		if(e:GetClass()=="puddle_jumper") then
			if(not self:GetParent().IsSupergate) then
				e:SetPos(self.Target:GetPos());
			else
				e:SetPos(pos.New);
			end
		else
			e:SetPos(pos.New);
		end
		if(e:IsNPC()) then ang.Delta.p = 0 ang.Delta.r = 0 end -- Remove roll and pitch from NPCs
		local out = ang.Old + ang.Delta + Angle(0,180,0);
		if (e:IsNPC()) then out:Normalize() end -- AGP: a yaw of 360 instead of 0 made an NPC turn round on arrival
		e:SetAngles(out);
		if (e:IsNPC()) then
			if (e.SetIdealYawAndUpdate) then e:SetIdealYawAndUpdate(out.y) end -- and it wants to face the way it comes out
			StarGate.AGPJumped(e);
		end

		-- AGP: Half-Life 2's shots and thrown things (grenades, bolts, combine balls...) leave the far horizon with exactly
		-- their speed, turned to that gate. Below, a physics grenade kept its old speed and got the new one added 0.05 s
		-- later: with both gates facing the same way the two cancelled out and it dropped in the far horizon.
		-- (rpg_missile is re-created by its own teleport rule and steers by its angles: not here.)
		if (self.AGPShots and self.AGPShots[class] and not StarGate.Teleport.Class[class]) then
			if (e:GetMoveType() == MOVETYPE_VPHYSICS and phys:IsValid()) then
				phys:SetVelocityInstantaneous(vel.New);
				phys:Wake();
			else
				e:SetLocalVelocity(vel.New); -- bolts, SMG grenades, flechettes, spit: flying, not physics-driven
			end
		elseif (e:GetMoveType() == MOVETYPE_VPHYSICS and IsValid(phys)) then
			self:AGPExitSpeed(e, vel.New);
		else
			e:SetVelocity(-1*vel.Old+vel.New) -- Substract old velocity and add the new

			-- Because this doesn't have always an effect, we also apply force
			if(phys:IsValid()) then
				local ma = phys:GetMass();
				timer.Simple(0.05,function() if phys:IsValid() then phys:ApplyForceCenter(vel.New*ma) end end); -- Apply power so it has velocity again
			end
		end

		-- ######### Move the bones of the entity
		self:AGPMoveBones(e, bones);
	end
	return e;
end

--################# Teleports a whole contraption based on the entity given here @aVoN
function ENT:Teleport(e,block,attached)
	if(not attached) then
		attached = self:GetEntitiesForTeleport(e);
	end
	-- We are blocked. Kill this entity
	if(block) then
		self:DestroyEntity(e);
	end
	if(attached) then
		if(block) then
			-- Kill attached entities
			for _,v in pairs(attached.Attached) do
				self:DestroyEntity(v);
			end
		else
			--################# The immunity table, so an event horizon will not destroy an entity, which just exited an EH to slowly
			local immunity = {__TARGET=self.Target,__LastTeleport=CurTime()};
			immunity[e] = true;
			e.__StargateTeleport = immunity; -- Register this table to the base entity
			--################# Prepared teleportation - Modify angles, positions and velocity
			local entities = self:PrepareTeleport(attached);
			-- Teleport base Entity first (all other entities are "local" to that ent!
			local out = {}; -- AGP: what came through, pushed gently out of the far horizon (ENT:AGPExitPush)
			local be = self:TeleportEntity(entities.Entity,e);
			if (IsValid(be)) then out[be] = true end
			-- And now for all attached props too
			for _,v in pairs(entities.Attached) do
				local ent = self:TeleportEntity(v,e,entities.Entity);
				immunity[ent] = true;
				ent.__StargateTeleport = immunity;
				if (IsValid(ent)) then out[ent] = true end
			end
			self:AGPArriveFree(out, entities.ExitEH or self.Target);
			for v in pairs(out) do
				if (v.AGPBonesNow) then self:AGPSetDown(v, v.AGPBonesNow) v.AGPBonesNow = nil end
			end
			self:AGPExitPush(out);
			self:AGPTravellerOut(be, entities.ExitEH or self.Target); -- AGP: a person is seen coming out
		end
	end
end

--################# AGP: out of the far horizon. Whatever arrives is pushed gently forward until it is clear of the
-- horizon: a player who stops walking, an NPC, a prop, a hovering ship, a long ship or a construction coming through a
-- supergate is not left standing in it. Only up to walking pace - whatever moves faster does not notice it - and only
-- as long as some of it is still in the horizon (a long thing: until its rear end is out).
local PUSH = 120
function ENT:AGPExitPush(list)
	local eh = self.Target;
	if (not IsValid(eh) or not next(list)) then return end
	local radius = eh:BoundingRadius() * 1.3;
	local size = 0;
	for e in pairs(list) do if (IsValid(e)) then size = math.max(size, e:BoundingRadius() * 2) end end
	local t0, tmax = CurTime(), 3 + size / PUSH;
	local id = "AGPExitPush" .. eh:EntIndex() .. "_" .. math.floor(CurTime() * 1000) .. "_" .. math.random(1, 100000);
	timer.Create(id, 0.05, 0, function()
		if (not IsValid(eh) or CurTime() - t0 > tmax) then timer.Remove(id) return end
		local fwd, c = eh:GetForward(), eh:GetPos();
		local busy = false;
		for e in pairs(list) do
			if (not IsValid(e) or IsValid(e:GetParent()) or e.AGPReplicator) then list[e] = nil
			else
				-- the part of it furthest back: still behind the horizon's plane?
				local mn, mx = e:OBBMins(), e:OBBMaxs();
				local back = math.huge;
				for _, cx in ipairs({ mn.x, mx.x }) do for _, cy in ipairs({ mn.y, mx.y }) do for _, cz in ipairs({ mn.z, mx.z }) do
					back = math.min(back, (e:LocalToWorld(Vector(cx, cy, cz)) - c):Dot(fwd));
				end end end
				local rel = e:WorldSpaceCenter() - c;
				local side = (rel - fwd * rel:Dot(fwd)):Length();
				if (back < 10 and side < radius + e:BoundingRadius()) then
					busy = true;
					local phys = e:GetPhysicsObject();
					if (e:IsPlayer() or e:IsNPC()) then
						local v = e:GetVelocity():Dot(fwd);
						if (v < PUSH) then e:SetVelocity(fwd * (PUSH - v)) end
					elseif (IsValid(phys)) then
						local v = phys:GetVelocity():Dot(fwd);
						if (v < PUSH) then phys:AddVelocity(fwd * (PUSH - v)) end
					end
				else
					list[e] = nil;
				end
			end
		end
		if (not busy) then timer.Remove(id) end
	end);
end

--################# AGP: what comes out of a gate stands in free space. The far side was placed by the height
-- over the ground on this side; the far gate's ring and what it stands on were not looked at: from a gate set into
-- the ground to the Destiny's gate on its ramp a player came out in the ring and the ramp's floor and could not
-- move. Whatever comes out inside the world, the ring or a fixed thing is moved up / forward to the nearest free spot
-- in front of the gate that is reached from the opening (never through a floor or a wall), all of a contraption alike.
local FREE_F = { 0, 4, 8, 16, 24, 32, 48, 64, 96, 128, 160, 200 };
local FREE_U = { 0, 2, 4, 8, 12, 18, 24, 32, 40, 48, 56, 64, 80, 96, 128, 160 };
local FREE_STEPS = {};
for _, f in ipairs(FREE_F) do for _, u in ipairs(FREE_U) do
	if (f + u > 0) then FREE_STEPS[#FREE_STEPS + 1] = { f, u, math.sqrt(f * f + u * u) } end
end end
table.sort(FREE_STEPS, function(a, b) if (a[3] ~= b[3]) then return a[3] < b[3] end return a[2] > b[2] end);

-- what is in the way of an arrival: the world, the gate's ring and iris, fixed and big things. Not: what arrives,
-- the horizons, players and NPCs (they move apart), small loose props (physics pushes them away).
function StarGate.AGPArrivalFilter(moving, gate)
	return function(x)
		local own = x;
		for _ = 1, 8 do -- (a part of what arrives, parented to it or to another part of it)
			if (moving[own]) then return false end
			own = own:GetParent();
			if (not IsValid(own)) then break end
		end
		if (x:GetClass() == "event_horizon" or x:IsPlayer() or x:IsNPC()) then return false end
		if (x == gate or x.IsStargate or (IsValid(gate) and x == gate.Iris)) then return true end
		local ph = x:GetPhysicsObject();
		if (IsValid(ph) and ph:IsMoveable() and not IsValid(x:GetParent()) and x:BoundingRadius() < 60) then return false end
		return true;
	end
end

-- AGP: SetPos does not tell the clients that an NPC jumped: its feet went on looking for the ground of the other gate, and
-- in a pose that plants the feet the whole body folded down to the floor for a second. point_teleport tells them. (after
-- every SetPos that sends an NPC somewhere else: gate, rings, beam, obelisks, Thor's Hammer)
function StarGate.AGPJumped(e)
	if (not IsValid(e) or not e:IsNPC()) then return end
	local t = ents.Create("point_teleport");
	if (not IsValid(t)) then return end
	t:SetPos(e:GetPos());
	t:SetAngles(e:GetAngles());
	t:SetKeyValue("target", "!activator");
	t:Spawn();
	t:Activate();
	t:Input("Teleport", e, e);
	t:Remove();
end

-- e (players and NPCs by their walking box, the rest by its own collision) overlaps something at its place + off
function StarGate.AGPArrivalStuck(e, off, filter)
	local pos = e:GetPos() + off;
	local tr;
	if (e:IsPlayer() or e:IsNPC()) then
		local mn, mx;
		if (e:IsPlayer()) then
			if (e:Crouching()) then mn, mx = e:GetHullDuck() else mn, mx = e:GetHull() end
		else
			mn, mx = e:OBBMins(), e:OBBMaxs();
		end
		tr = util.TraceHull({ start = pos, endpos = pos, mins = mn, maxs = mx, mask = e:IsPlayer() and MASK_PLAYERSOLID or MASK_NPCSOLID, filter = filter });
	else
		tr = util.TraceEntity({ start = pos, endpos = pos, mask = MASK_SOLID, filter = filter }, e);
	end
	return tr.StartSolid or tr.Hit;
end

-- list: { [entity] = true } that just came out of horizon eh. Returns the offset it was moved by (or nil).
function ENT:AGPArriveFree(list, eh)
	if (not IsValid(eh) or not list or not next(list)) then return end
	local gate = eh:GetParent();
	local moving, movers = {}, {};
	for e in pairs(list) do
		if (IsValid(e)) then
			moving[e] = true;
			for _, c in pairs(e:GetChildren()) do moving[c] = true end
		end
	end
	for e in pairs(list) do
		if (IsValid(e) and not IsValid(e:GetParent()) and not e.AGPReplicator and not self:AGPIsShot(e) and e:IsSolid()) then
			movers[#movers + 1] = e;
		end
	end
	if (#movers == 0) then return end
	table.sort(movers, function(a, b) return a:BoundingRadius() > b:BoundingRadius() end);
	while (#movers > 40) do table.remove(movers) end
	local filter = StarGate.AGPArrivalFilter(moving, gate);
	local function anyStuck(off)
		for _, e in ipairs(movers) do if (StarGate.AGPArrivalStuck(e, off, filter)) then return e end end
	end
	local who = anyStuck(vector_origin);
	if (not who) then return end
	-- forward is out of the horizon; up is against gravity (a gate tilted back still lifts things up, not into it)
	local fwd, up = eh:GetForward(), Vector(0, 0, 1);
	local from = eh:GetPos();
	local base = movers[1];
	local found;
	local function try(off)
		if (anyStuck(off)) then return end
		-- reached from the opening: nothing solid between the horizon's middle and the spot
		local tr = util.TraceLine({ start = from, endpos = base:WorldSpaceCenter() + off, mask = MASK_SOLID, filter = filter });
		if (not tr.Hit) then found = off return true end
	end
	-- AGP: a ship is longer than the way forward in the list: its tail still stood in the ring, and the nearest free spot was
	-- above it (a ship of 450 came out 96 too high, its roof over the ring). Straight on first, until its tail is out.
	if (base:BoundingRadius() > 150) then
		local back = 0;
		for _, e in ipairs(movers) do
			local mn, mx = e:OBBMins(), e:OBBMaxs();
			for n = 0, 7 do
				local c = e:LocalToWorld(Vector(bit.band(n, 1) > 0 and mx.x or mn.x, bit.band(n, 2) > 0 and mx.y or mn.y, bit.band(n, 4) > 0 and mx.z or mn.z));
				back = math.min(back, (c - from):Dot(fwd));
			end
		end
		if (back < 0) then
			for _, u in ipairs(FREE_U) do if (try(fwd * (24 - back) + up * u)) then break end end
		end
	end
	if (not found) then
		for _, st in ipairs(FREE_STEPS) do if (try(fwd * st[1] + up * st[2])) then break end end
	end
	eh.AGPLastArriveFree = { who = who:GetClass(), off = found, at = CurTime() };
	if (not found) then return end
	for e in pairs(list) do
		if (IsValid(e) and not IsValid(e:GetParent())) then
			local n = e:GetPhysicsObjectCount();
			local bones = e.AGPBonesNow; -- a car's wheels, a body's limbs as the teleport has just set them
			local at = {}; -- anything else with several bodies (where they were, whether SetPos takes them along or not)
			if (n > 1 and not bones) then
				for i = 0, n - 1 do
					local b = e:GetPhysicsObjectNum(i);
					if (IsValid(b)) then at[b] = b:GetPos() + found end
				end
			end
			e:SetPos(e:GetPos() + found);
			if (bones) then self:AGPMoveBones(e, bones) end
			for b, p in pairs(at) do b:SetPos(p) end
		end
	end
	return found;
end

-- AGP: the floor in front of a gate for a player / NPC stepping out of it (the wormhole ride): a box the size of its
-- walking box goes down from the opening's middle, 30 in front of the horizon, to the first thing it stands on - the
-- ground, a ramp, the ring's lower edge. nil when the gate is not upright or there is nothing below.
function ENT:AGPFloorInFront(e, eh)
	if (not IsValid(eh)) then return end
	local fwd = eh:GetForward();
	if (math.abs(fwd.z) > 0.5) then return end
	local mn, mx;
	if (e:IsPlayer()) then mn, mx = e:GetHull() else mn, mx = e:OBBMins(), e:OBBMaxs() end
	local moving = { [e] = true };
	for _, c in pairs(e:GetChildren()) do moving[c] = true end
	local top = eh:GetPos() + fwd * 30 - Vector(0, 0, (mx.z - mn.z) / 2);
	local tr = util.TraceHull({ start = top, endpos = top - Vector(0, 0, eh:BoundingRadius() + 120), mins = mn, maxs = mx,
		mask = e:IsPlayer() and MASK_PLAYERSOLID or MASK_NPCSOLID, filter = StarGate.AGPArrivalFilter(moving, eh:GetParent()) });
	if (tr.StartSolid or not tr.Hit) then return end
	return tr.HitPos + Vector(0, 0, 1);
end

--################# The entity which should get teleported has been destroyed: Shield blocked or wrong side entered? @aVoN
function ENT:DestroyEntity(e)
	if(not IsValid(e)) then return end;
	hook.Run("StarGate.Lost",e); -- AGP: lost in the gate (SpaceGrid: who stands in the ship goes with it)
	if(e:IsPlayer()) then
		e:SetParent(); -- Unparent, when he is maybe parented to a SENT
		if (not e:HasGodMode()) then
			e:StripWeapons();
			e:KillSilent();
			umsg.Start("StarGate.EventHorizon.PlayerKill");
			umsg.Entity(e);
			umsg.End();
		end
	else
		if(e:IsVehicle()) then
			-- If it's a vehicle, kill the driver of it
			for _,v in pairs(player.GetAll()) do
				if(v:GetParent() == e) then
					if (not v:HasGodMode()) then
						v:StripWeapons();
						v:KillSilent();
						umsg.Start("StarGate.EventHorizon.PlayerKill");
						umsg.Entity(v);
						umsg.End();
					end
					break;
				end
			end
		elseif(e:GetClass() == "rpg_missile") then -- RPG Missile? Stop annoying looping sound
			e:StopSound("Missile.Accelerate");
		end
		e:Remove();
	end
end
