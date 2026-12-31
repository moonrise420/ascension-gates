-- Ascension Gates: a device's particle emitter is closed when the device is gone (the game never closes one by itself; its
-- particles fly on to their end). Not on a "full update" (a lag spike on a server): there the device lives on.
AGP = AGP or {}
local open = setmetatable({}, { __mode = "k" })

function AGP.KeepEmitter(ent, em)
    if (not em) then return em end
    open[ent] = open[ent] or {}
    table.insert(open[ent], em)
    return em
end

hook.Add("EntityRemoved", "AGP.Emitters", function(ent, fullUpdate)
    local list = open[ent]
    if (not list or fullUpdate) then return end
    open[ent] = nil
    for _, em in ipairs(list) do
        if (em:IsValid()) then em:Finish() end
    end
end)
