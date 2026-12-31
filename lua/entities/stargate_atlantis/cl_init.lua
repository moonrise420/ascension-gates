include("shared.lua");
ENT.ChevronColor = Color(30,135,180);
if (SGLanguage!=nil and SGLanguage.GetMessage!=nil) then
ENT.Category = SGLanguage.GetMessage("stargate_category")
ENT.PrintName = SGLanguage.GetMessage("stargate_atlantis")
end

--################# AGP: another set of symbols on the ring (right-click "Ring symbols")
-- The ring models' own symbols are invisible then (AGPSetRingSymbols in init.lua); this draws the symbols where those
-- models have a light. The sheets come from a build script: 8 x 8 cells, in this order:
local SHEET = {
	[1] = { mat = Material("agp/gates/pegasus_sym_mw"), cells = "?0JKNTR3MBZX*H69IGPL#@QFS1E4AU85OCW72YVD", origin = "?" },
	[2] = { mat = Material("agp/gates/pegasus_sym_u"), cells = "ZB9JQNLMVKO6DCWY#R@S8APUT7H54IG012E3FX", origin = "#" },
}
for n,s in pairs(SHEET) do
	s.cell = {};
	for i=1,#s.cells do s.cell[s.cells:sub(i,i)] = i-1 end
	s.cell["#"] = s.cell[s.origin]; -- the point of origin
	s.cell["!"] = s.cell["0"]; -- the old address system's name for it
	s.rest = {};
end
-- At rest, place 1 to 36 clockwise from the top, the origin between the second and the third chevron. The Milky Way's 39
-- keep their order both ways from the origin; three (B, Z, X) have no place at rest at the bottom and appear when dialled.
for i=0,35 do
	SHEET[2].rest[(10+i-1)%36+1] = (16+i)%36;
	if (i <= 8) then SHEET[1].rest[10+i] = i;
	else
		local c = 40-(36-i); -- counted back from the origin
		if (c <= 20) then c = c-1 end -- without the second origin, Abydos
		SHEET[1].rest[(10+i-1)%36+1] = c;
	end
end

-- which places the gate's bodygroup lights, in the order in which the chevrons lock
local LOCKED = {
	{}, {}, {4}, {4,8}, {4,8,12}, {4,8,12,24}, {4,8,12,24,28}, {4,8,12,24,28,32}, {4,8,12,24,28,32,36}, {4,8,12,24,28,32,16},
	{4,8,12,24,28,32,16,20}, {4,8,12,24,28,32,16,36}, {4,8,12,24,28,32,16,20,36},
}

-- each place's four corners on the ring (the inner ring leans back a little)
local QUAD = {};
do
	local R,H = 116.9,6.6;
	for i=1,36 do
		local a = math.rad(i*10);
		local out,side = Vector(0,math.sin(a),math.cos(a)),Vector(0,math.cos(a),-math.sin(a));
		local function at(o,s) return out*(R+o)+side*s+Vector(1.75+(R+o-109.9)*0.15,0,0) end
		QUAD[i] = { at(H,-H),at(H,H),at(-H,H),at(-H,-H) };
	end
end

local PARTS = {
	["models/zup/stargate/sga_dial_part1.mdl"] = 1, ["models/zup/stargate/sga_dial_part2.mdl"] = 2,
	["models/zup/stargate/sga_incoming_part1.mdl"] = 3, ["models/zup/stargate/sga_incoming_part2.mdl"] = 4,
};
function ENT:AGPRingParts()
	local p = self.AGPParts;
	if (p and IsValid(p[1]) and IsValid(p[2]) and IsValid(p[3]) and IsValid(p[4])) then return p end
	if ((self.AGPPartsNext or 0) > CurTime()) then return p end
	self.AGPPartsNext = CurTime()+0.5;
	p = {};
	for _,c in pairs(self:GetChildren()) do
		local k = PARTS[(c:GetModel() or ""):lower()];
		if (k) then p[k] = c end
	end
	self.AGPParts = p;
	return p;
end

local function light(a,b) -- the light's place, 0 for none
	local n = IsValid(b) and b:GetBodygroup(0) or 0;
	if (n > 0) then return n+18 end
	return IsValid(a) and a:GetBodygroup(0) or 0;
end

local REST = 0.36; -- an unlit symbol's brightness
local cells,bright = {},{};
function ENT:AGPDrawSymbols()
	local sheet = SHEET[self:GetNWInt("AGP_RingSym",0)];
	if (not sheet) then return end
	for i=1,36 do cells[i] = sheet.rest[i]; bright[i] = REST end
	local parts = self:AGPRingParts() or {};
	local body = self:GetBodygroup(1);
	local address = self:GetNWString("AGP_RingAddr","");
	-- dialled in: the lights fill the ring
	local inc = light(parts[3],parts[4]);
	if (inc > 0) then
		local lit = IsValid(parts[3]) and parts[3] or parts[4]; -- (one of them may not have arrived yet)
		local b = Lerp(lit:GetColor().a/255,REST,1);
		for i=1,math.min(inc,36) do bright[i] = b end
	end
	-- dialling out: the locked symbols, and the next one on its way round the ring
	local locked = LOCKED[body+1] or {};
	for i,place in ipairs(locked) do
		cells[place] = sheet.cell[address:sub(i,i)] or cells[place]; bright[place] = 1;
	end
	if (body == 13) then for i=1,36 do bright[i] = 1 end end
	local run = light(parts[1],parts[2]);
	if (run > 0 and run <= 36) then
		local n = #locked+1;
		cells[run] = sheet.cell[address:sub(n,n)] or cells[run]; bright[run] = 1;
	end
	render.SetMaterial(sheet.mat);
	cam.PushModelMatrix(self:GetWorldTransformMatrix());
	mesh.Begin(MATERIAL_QUADS,36);
	for i=1,36 do
		local c,q,b = cells[i],QUAD[i],255*bright[i];
		local u,v = (c%8)/8,math.floor(c/8)/8;
		for k=1,4 do
			mesh.Position(q[k]);
			mesh.TexCoord(0,u+((k == 2 or k == 3) and 0.125 or 0),v+(k > 2 and 0.125 or 0));
			mesh.Color(b,b,b,255);
			mesh.AdvanceVertex();
		end
	end
	mesh.End();
	cam.PopModelMatrix();
end

function ENT:Draw()
	if (not IsValid(self.Entity)) then return end
	baseclass.Get("stargate_base").Draw(self);
	if (self:GetNWInt("AGP_RingSym",0) > 0) then self:AGPDrawSymbols() end
end