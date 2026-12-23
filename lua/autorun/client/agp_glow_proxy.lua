-- Ascension Gates: the "AGPGlow" material proxy. The reactor core, the Asgard ion generator, the Destiny lights and the
-- small power cell breathe with it ($selfillumtint follows ent.AGPGlow, 1 for anything else). PowerGrid defines the
-- same proxy; this copy makes it work without PowerGrid too (whichever loads last wins, both are the same).
matproxy.Add({
    name = "AGPGlow",
    init = function(self, mat, values)
        self.ResultTo = values.resultvar
    end,
    bind = function(self, mat, ent)
        local v = IsValid(ent) and ent.AGPGlow or 1
        mat:SetVector(self.ResultTo, Vector(v, v, v))
    end,
})
