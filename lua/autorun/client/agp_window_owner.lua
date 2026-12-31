--[[
	Ascension Gates: a window that belongs to a device closes when the device is gone (removed, blown up, cleaned up). The settings of
	a removed gate and the name window of a removed ring stayed on the screen with buttons that did nothing.
	  AGP.CloseWith(window, device, also)   device = the entity, or a function that gives it (for windows that learn it later)
	  also = a second device the window needs (a DHD's dial window: the gate and the DHD)
]]
AGP = AGP or {}
local open = {}   -- window -> { get, device, gone }

function AGP.CloseWith(window, device, also)
	if (not IsValid(window) or device == nil) then return end
	-- E pressed twice quickly (on a server the first window is still on its way) opened the same window twice, one on the other:
	-- the older one goes. The same window = opened at the same place of the code, for the same device
	local from = debug.getinfo(2, "Sl")
	from = from and from.short_src .. ":" .. from.currentline
	local dev = device
	if (isfunction(device)) then dev = device() end
	for w, o in pairs(open) do
		if (w ~= window and IsValid(w) and from and o.from == from and (not IsValid(o.device) or not IsValid(dev) or o.device == dev)) then
			open[w] = nil
			w:Remove()
		end
	end
	open[window] = { from = from, get = isfunction(device) and device or nil, device = not isfunction(device) and device or nil, also = also }
	-- (from now on, not from the next look: a device gone in that quarter of a second left its window open)
	local o = open[window]
	if (o.get) then local e = o.get() if (IsValid(e)) then o.device = e end end
	o.had = IsValid(o.device)
end

timer.Create("AGP.WindowOwner", 0.25, 0, function()
	for w, o in pairs(open) do
		if (not IsValid(w)) then open[w] = nil
		else
			if (o.get and not IsValid(o.device)) then local e = o.get() if (IsValid(e)) then o.device = e end end
			if (IsValid(o.device) and (o.also == nil or IsValid(o.also))) then o.had, o.gone = true, nil
			elseif (o.had) then
				-- (half a second: a full update of the game takes every entity away for a moment)
				o.gone = o.gone or RealTime()
				if (RealTime() - o.gone > 0.5) then open[w] = nil w:Remove() end
			end
		end
	end
end)

-- The box a hub, generator, analyser or ZPM shows to whoever looks at it: only the device itself took it away, the next time it was
-- drawn. Whoever stepped through a gate or was beamed away while looking at one kept the box on the screen.
local BOX = { SGAsuranH = true, SGCH = true, SGAH = true, Stone = true, StonDev = true, MCD = true, ION = true, MK1 = true, MK2 = true, powercell_small = true, power_hub = true, SC = true, ShieldGen = true, TP = true, zpm_a = true, ZMK = true, ZMK4 = true }
timer.Create("AGP.LookBoxes", 0.25, 0, function()
	local t = hook.GetTable().HUDPaint
	if (not t) then return end
	local me, seen, drop = LocalPlayer(), nil, nil
	for name in pairs(t) do
		local n = isstring(name) and name:match("^Entity %[%d+%]%[[^%]]*%]([%w_]+)$") or isstring(name) and name:match("^%[NULL Entity%]([%w_]+)$")
		if (n and BOX[n]) then
			seen = seen or (IsValid(me) and tostring(me:GetEyeTrace().Entity) or "")
			if (name ~= seen .. n) then drop = drop or {} drop[#drop + 1] = name end
		end
	end
	for _, name in ipairs(drop or {}) do hook.Remove("HUDPaint", name) end
end)
