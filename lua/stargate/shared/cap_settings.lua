if SERVER then
    local convars_cache = {}
    util.AddNetworkString("_sg_convars")
    util.AddNetworkString("_sg_config")

    -- automatically get default values of convars, now all in one stargate/server/convars.lua file!
    local function build_cache()
        convars_cache = {
            ["stargate_has_rd"] = 0 -- not convar
        }

        table.Merge(convars_cache, StarGate.CAP_Convars)
        table.Merge(convars_cache, StarGate.CAP_SGConvars)
        local tools = list.Get("CAP.Tool")

        for k, v in pairs(tools) do
            --if (not v or not v.Entity or not v.Entity.Class or not v.Entity.Limit) then continue end
            convars_cache["sbox_max" .. v.Entity.Class] = v.Entity.Limit

            if (v.Entity.Limits) then
                for c, l in pairs(v.Entity.Limits) do
                    convars_cache["sbox_max" .. c] = l
                end
            end
        end
    end

    net.Receive("_sg_convars", function(len, ply)
        if (not IsValid(ply) or not ply:IsAdmin()) then return end

        if (table.Count(convars_cache) == 0) then
            build_cache()
        end

        local get = util.tobool(net.ReadBit())

        if (get) then
            net.Start("_sg_convars")
            net.WriteUInt(0, 4)
            net.WriteUInt(table.Count(convars_cache), 8)

            for k, v in pairs(convars_cache) do
                net.WriteString(k)

                if (k == "stargate_has_rd") then
                    net.WriteUInt((StarGate.HasResourceDistribution or StarGate.AGPPower) and 1 or 0, 20) -- AGP: our Grid Power counts too
                else
                    net.WriteUInt(GetConVarNumber(k), 20)
                end

                net.WriteUInt(v, 20)
            end

            net.Send(ply)
        else
            local convar, value = net.ReadString(), net.ReadUInt(20)

            local act = { stargate_gatespawner_createfile = true, stargate_close_all = true, stargate_open_all_iris = true, stargate_shutdown_shields = true, stargate_gatespawner_reload = true, stargate_reload = true }
            if (not act[convar] and convars_cache[convar] == nil) then
                -- AGP: only the settings this window shows (it ran any command name it was sent)
                return
            elseif (convar == "stargate_gatespawner_createfile") then
                if (StarGate and StarGate.GateSpawner and StarGate.GateSpawner.CreateFile) then
                    StarGate.GateSpawner.CreateFile(ply)
                end
            else
                RunConsoleCommand(convar, value)
            end
        end
    end)

    local function CfgBackup(fil)
        if (not file.IsDir("moonwatcher/cfg/backup", "DATA")) then
            file.CreateDir("moonwatcher/cfg/backup")
        end

        local cb = tonumber(StarGate.CFG:Get("cap_misc", "cfgbackup", 3)) or 3
        if (cb < 1) then return end

        for i = cb, 1, -1 do
            local ni = i - 1
            file.Delete("moonwatcher/cfg/backup/" .. fil .. i .. ".txt")

            if i ~= 1 and file.Exists("moonwatcher/cfg/backup/" .. fil .. ni .. ".txt", "DATA") then
                -- damn, why there is no rename function? modification time lost =(
                file.Write("moonwatcher/cfg/backup/" .. fil .. i .. ".txt", file.Read("moonwatcher/cfg/backup/" .. fil .. ni .. ".txt", "DATA"))
            end

            if i == 1 and file.Exists("moonwatcher/cfg/" .. fil .. ".txt", "DATA") then
                file.Write("moonwatcher/cfg/backup/" .. fil .. i .. ".txt", file.Read("moonwatcher/cfg/" .. fil .. ".txt", "DATA"))
            end
        end
    end

    local CfgTable = {}

    net.Receive("_sg_config", function(len, ply)
        if (not IsValid(ply) or not ply:IsAdmin()) then return end
        local typ = net.ReadUInt(8)

        if (typ == 0 or typ == 3 or typ == 4) then
            if (typ == 3) then
                file.Delete("moonwatcher/custom_config.txt")
            end

            if (typ == 3 or typ == 4) then
                StarGate.LoadConfig()
            end

            local ini = INIParser:new("moonwatcher/cfg/config.txt", false, false, false, true)

            if (not ini) then
                StarGate.LoadConfig()
                ini = INIParser:new("moonwatcher/cfg/config.txt", false, false, false, true)
            end

            local custom_config = INIParser:new("moonwatcher/cfg/custom_config.txt", false, false, false, true)

            -- Merge our custom config with the default one
            if (ini and custom_config) then
                for node, datas in pairs(custom_config.nodes) do
                    ini.nodes[node] = ini.nodes[node] or {}

                    for num, data in pairs(datas) do
                        ini.nodes[node][num] = ini.nodes[node][num] or {}

                        for k, v in pairs(data) do
                            ini.nodes[node][num][k] = v
                        end
                    end
                end
            end

            net.Start("_sg_config")
            net.WriteUInt(0, 8)
            net.Send(ply)

            if (ini) then
                for name, cfg in pairs(ini:get()) do
                    if (name ~= "config") then
                        if (cfg[1] == nil) then continue end
                        local tbl = {}

                        for k, v in pairs(cfg[1]) do
                            v = v:Trim()
                            local number = tonumber(v)

                            if (number) then
                                v = number
                            elseif (v == "false" or v == "true") then
                                v = util.tobool(v)
                            end

                            tbl[k] = v
                        end

                        net.Start("_sg_config")
                        net.WriteUInt(1, 8)
                        net.WriteString(name)
                        -- due to bug with floats in writetable i must use this until it will be fixed
                        net.WriteUInt(table.Count(tbl), 16)

                        for k, v in pairs(tbl) do
                            net.WriteString(k)

                            if (type(v) == "number") then
                                net.WriteUInt(0, 8)
                                net.WriteDouble(v)
                            elseif (type(v) == "boolean") then
                                net.WriteUInt(1, 8)
                                net.WriteBit(v)
                            else
                                net.WriteUInt(2, 8)
                                net.WriteString(v)
                            end
                        end

                        net.Send(ply)
                    end
                end
            end

            net.Start("_sg_config")
            net.WriteUInt(2, 8)
            net.Send(ply)
        elseif (typ == 2) then
            local cust = {"ent_groups_only", "swep_groups_only", "npc_groups_only", "tool_groups_only", "cap_disabled_ent", "cap_disabled_swep", "cap_disabled_npc", "cap_disabled_tool"}
            local ini = INIParser:new("moonwatcher/cfg/config.txt", false, false, false, true)
            local write = "# Config generated using Config Editor from Stargate Settings Menu.\r\n"
            write = write .. "# Config generator created by AlexALX (c) 2014\r\n"
            write = write .. "# Ascension Gates (based on Carter Addon Pack)\r\n"
            local written = {}
            local cust_write = {}

            if (not ini) then
                StarGate.LoadConfig()
                ini = INIParser:new("moonwatcher/cfg/config.txt", false, false, false, true)
            end

            if (ini) then
                for name, cfg in pairs(ini:get()) do
                    if (name ~= "config") then
                        if (cfg[1] == nil) then continue end

                        for k, v in pairs(cfg[1]) do
                            v = v:Trim()
                            local number = tonumber(v)

                            if (number) then
                                v = number
                            elseif (v == "false" or v == "true") then
                                v = util.tobool(v)
                            end

                            if (table.HasValue(cust, name)) then
                                if (not cust_write[name]) then
                                    cust_write[name] = {}
                                end

                                cust_write[name][tostring(k)] = v
                                continue
                            end

                            if (CfgTable[name][k] ~= v) then
                                if (not written[name]) then
                                    write = write .. "\r\n[" .. name .. "]\r\n"
                                    written[name] = true
                                end

                                write = write .. tostring(k) .. " = " .. tostring(CfgTable[name][k]) .. "\r\n"
                            end
                        end
                    end
                end

                for k, cat in pairs(cust) do
                    local dis = false

                    if (cat:find("cap_disabled_")) then
                        dis = true
                    end

                    for name, val in pairs(CfgTable[cat] or {}) do
                        local cw = (cust_write[cat] and cust_write[cat][name])
                        if ((val == "" or val == false and dis) and not cw) then continue end

                        if (not CfgTable[cat] or CfgTable[cat][name] and not cw or cw and val ~= cust_write[cat][name]) then
                            if (not written[cat]) then
                                write = write .. "\r\n[" .. cat .. "]\r\n"
                                written[cat] = {}
                            end

                            if (not written[cat][tostring(name)]) then
                                if (dis and cw) then
                                    val = false
                                end

                                write = write .. tostring(name) .. " = " .. tostring(val) .. "\r\n"
                                written[cat][tostring(name)] = true
                            end
                        end
                    end
                end
            end

            CfgBackup("custom_config")

            if (table.Count(written) > 0) then
                file.Write("moonwatcher/cfg/custom_config.txt", write)
            else
                file.Delete("moonwatcher/cfg/custom_config.txt")
            end

            StarGate.LoadConfig()
            CfgTable = {}
        elseif (typ == 1) then
            -- due to bug with floats in writetable i must use this until it will be fixed
            local cat = net.ReadString()
            CfgTable[cat] = {}
            local count = net.ReadUInt(16)

            for i = 1, count do
                local name = net.ReadString()
                local typ = net.ReadUInt(8)

                if (typ == 0) then
                    CfgTable[cat][name] = net.ReadDouble()
                elseif (typ == 1) then
                    CfgTable[cat][name] = util.tobool(net.ReadBit())
                else
                    CfgTable[cat][name] = net.ReadString()
                end
            end
        elseif (typ == 5 or typ == 7) then
            if (typ == 7) then
                StarGate.LoadGroupConfig()
            end

            local ini = INIParser:new("moonwatcher/cfg/custom_groups.txt", false, false, true, true)

            if (not ini) then
                StarGate.LoadGroupConfig()
                ini = INIParser:new("moonwatcher/cfg/custom_groups.txt", false, false, true, true)
            end

            net.Start("_sg_config")
            net.WriteUInt(4, 8)
            net.Send(ply)

            if (ini) then
                for name, cfg in pairs(ini:get()) do
                    if (cfg[1] == nil) then continue end
                    local tbl = {}

                    for k, v in pairs(cfg[1]) do
                        tbl[k] = v:Trim()
                    end

                    net.Start("_sg_config")
                    net.WriteUInt(1, 8)
                    net.WriteString(name)
                    net.WriteUInt(table.Count(tbl), 16)

                    for k, v in pairs(tbl) do
                        net.WriteString(k)
                        net.WriteUInt(2, 8)
                        net.WriteString(v)
                    end

                    net.Send(ply)
                end
            end

            net.Start("_sg_config")
            net.WriteUInt(3, 8)
            net.Send(ply)
        elseif (typ == 6) then
            local write = "// Config generated using Config Editor from Stargate Settings Menu.\r\n"
            write = write .. "// Config generator created by AlexALX (c) 2014\r\n"
            write = write .. "// Ascension Gates (based on Carter Addon Pack)\r\n"
            local written = {}

            for name, cfg in pairs(CfgTable) do
                if (not written[name]) then
                    write = write .. "\r\n[" .. name .. "]\r\n"
                    written[name] = true
                end

                for k, v in pairs(cfg) do
                    write = write .. tostring(k) .. " = " .. tostring(v) .. "\r\n"
                end
            end

            CfgBackup("custom_groups")

            if (table.Count(written) > 0) then
                file.Write("moonwatcher/cfg/custom_groups.txt", write)
            else
                file.Delete("moonwatcher/cfg/custom_groups.txt")
            end

            StarGate.LoadGroupConfig()
            CfgTable = {}
        elseif (typ == 8) then
            RunConsoleCommand("changelevel", game.GetMap())
        elseif (typ == 9) then
            local ConvarsTbl = {}
            local cat_count = net.ReadUInt(8)

            if (cat_count > 0) then
                for i = 1, cat_count do
                    local cat = net.ReadString()
                    local count = net.ReadUInt(16)

                    if (count > 0) then
                        ConvarsTbl[cat] = {}

                        for c = 1, count do
                            ConvarsTbl[cat][net.ReadString()] = net.ReadDouble()
                        end
                    end
                end
            end

            local write = "# Config generated using Cap Limits from Stargate Settings Menu.\r\n"
            write = write .. "# Config generator created by AlexALX (c) 2014\r\n"
            write = write .. "# Ascension Gates (based on Carter Addon Pack)\r\n"
            local written = {}

            for name, cfg in pairs(ConvarsTbl) do
                if (not written[name]) then
                    write = write .. "\r\n[" .. name .. "]\r\n"
                    written[name] = true
                end

                for k, v in pairs(cfg) do
                    write = write .. tostring(k) .. " = " .. tostring(v) .. "\r\n"
                end
            end

            CfgBackup("convars")

            if (table.Count(written) > 0) then
                file.Write("moonwatcher/cfg/convars.txt", write)
            else
                file.Delete("moonwatcher/cfg/convars.txt")
            end
        elseif (typ == 10) then
            CfgBackup("convars")
            file.Delete("moonwatcher/cfg/convars.txt")
        elseif (typ == 11) then
            local action = net.ReadUInt(4)
            local vfiles = {"custom_config[%d]+.txt", "custom_groups[%d]+.txt", "convars[%d]+.txt"}

            if (action == 1) then
                local rmf = net.ReadTable()

                for k, v in pairs(rmf) do
                    local allow = false

                    for i, vf in pairs(vfiles) do
                        if k:find(vf) then
                            allow = true
                            break
                        end
                    end

                    if (allow) then
                        file.Delete("moonwatcher/cfg/backup/" .. k)
                    end
                end
            elseif (action == 2) then
                local fil = net.ReadString()
                local allow = false

                for i, vf in pairs(vfiles) do
                    if fil:find(vf) then
                        allow = true
                        break
                    end
                end

                if (allow and file.Exists("moonwatcher/cfg/backup/" .. fil, "DATA")) then
                    net.Start("_sg_config")
                    net.WriteUInt(5, 8)
                    net.WriteUInt(1, 4)
                    net.WriteString(file.Read("moonwatcher/cfg/backup/" .. fil, "DATA"))
                    net.Send(ply)
                end
            elseif (action == 3) then
                local fil = net.ReadString()
                local allow = false

                for i, vf in pairs(vfiles) do
                    if fil:find(vf) then
                        allow = true
                        break
                    end
                end

                if (allow and file.Exists("moonwatcher/cfg/backup/" .. fil, "DATA")) then
                    if (fil:find("custom_config")) then
                        file.Write("moonwatcher/cfg/custom_config.txt", file.Read("moonwatcher/cfg/backup/" .. fil, "DATA"))
                        StarGate.LoadConfig()
                    elseif (fil:find("custom_groups")) then
                        file.Write("moonwatcher/cfg/custom_groups.txt", file.Read("moonwatcher/cfg/backup/" .. fil, "DATA"))
                        StarGate.LoadGroupConfig()
                    elseif (fil:find("convars")) then
                        local oldc = {}
                        local ini = INIParser:new("moonwatcher/cfg/convars.txt", false)

                        if (ini) then
                            if (ini.nodes.cap_convars and ini.nodes.cap_convars[1]) then
                                for k, v in pairs(ini.nodes.cap_convars[1]) do
                                    -- for security
                                    if (StarGate.CAP_Convars[k] or k:find("sbox_max")) then
                                        oldc[k] = convars_cache[k]
                                    end
                                end
                            end
                        end

                        file.Write("moonwatcher/cfg/convars.txt", file.Read("moonwatcher/cfg/backup/" .. fil, "DATA"))
                        local ref = StarGate.LoadConvars()

                        for k, v in pairs(oldc) do
                            if ref[k] == nil then
                                RunConsoleCommand(k, convars_cache[k])
                                ref[k] = convars_cache[k]
                            end
                        end

                        net.Start("_sg_convars")
                        net.WriteUInt(1, 4)
                        net.WriteUInt(table.Count(ref), 8)

                        for k, v in pairs(ref) do
                            net.WriteString(k)
                            net.WriteUInt(v, 20)
                        end

                        net.Send(ply)
                    end
                end
            else
                net.Start("_sg_config")
                net.WriteUInt(5, 8)
                net.WriteUInt(0, 4)
                local files = {}
                local vfiles = {"custom_config*.txt", "custom_groups*.txt", "convars*.txt"}

                for i, vf in pairs(vfiles) do
                    local f, d = file.Find("moonwatcher/cfg/backup/" .. vf, "DATA")

                    for k, v in pairs(f) do
                        files[v] = true
                    end
                end

                net.WriteTable(files)
                net.Send(ply)
            end
        end
    end)
else -- CLIENT
    local sg_convars = {}
    local sg_def_convars = {}
    CapPanel = CapPanel or nil

    local function SGGetConvar(convar)
        return sg_convars[convar] or 0
    end

    local function SGSetConvar(convar, value)
        if (LocalPlayer():IsAdmin()) then
            net.Start("_sg_convars")
            net.WriteBit(false)
            net.WriteString(convar)
            net.WriteUInt(value or 0, 20)
            net.SendToServer()
        else
            GAMEMODE:AddNotify(AGP.L("agp_not_admin", "You are not an admin!"), NOTIFY_ERROR, 5)
            surface.PlaySound("buttons/button2.wav")
        end
    end

    local function SG_Settings_Open()
        if (not LocalPlayer():IsAdmin()) then
            GAMEMODE:AddNotify(AGP.L("agp_not_admin", "You are not an admin!"), NOTIFY_ERROR, 5)
            surface.PlaySound("buttons/button2.wav")

            return
        end

        if (CapPanel and IsValid(CapPanel)) then
            CapPanel:Remove()
        end

        sg_convars = {}
        net.Start("_sg_convars")
        net.WriteBit(true)
        net.SendToServer()
    end

    local function SetupConvars(tbl, prep, app)
        prep = prep or ""
        app = app or ""

        for k, val in pairs(tbl) do
            local name = prep .. val[2] .. app
            tbl[k] = {SGLanguage.GetMessage(val[1]), name, sg_def_convars[name] or 0, val[3]}
        end
    end


    local function SG_Settings_OpenNet()
        local sizew, sizeh = 860, 560   -- AGP: was 600 x 460; longer languages ran out of the boxes and the tab bar
        local limits = {{"stargate_cap_menu_01", "destsmall"}, {"stargate_cap_menu_02", "destmedium"}, {"stargate_cap_menu_03", "destmain"}, {"stargate_cap_menu_04", "ioncannon"}, {"stargate_cap_menu_05", "shiprail"}, {"stargate_cap_menu_06", "statrail"}, {"stargate_cap_menu_08", "launchdrone"}, {"stargate_cap_menu_09", "minidrone"}, {"stargate_cap_menu_10", "asgbeam"}, {"stargate_cap_menu_11", "ag3"}, {"stargate_cap_menu_12", "overloader"}, {"stargate_cap_menu_13", "asuran_beam"}, {"stargate_cap_menu_15", "ori_beam"}, {"Wraith Plasma Cannon","wraith_cannon"}, {"stargate_cap_menu_16", "dakara"}, {"stargate_cap_menu_17", "dirn"}, {"stargate_cap_menu_18", "horizon"}, {"stargate_cap_menu_19", "ori"}, {"stargate_cap_menu_20", "staffstat"}, {"stargate_cap_menu_21", "dispenser"}, {"stargate_cap_menu_22", "destcon"}, {"stargate_cap_menu_23", "applecore"}, {"stargate_cap_menu_24", "lantholo"}, {"stargate_cap_menu_25", "shieldcore"}, {"stargate_cap_menu_26", "sod_obelisk"}, {"stargate_cap_menu_27", "anc_obelisk"}, {"entity_destiny_node", "destiny_node"}, {"MCD", "mcd"}, {"IMCD", "imcd"}, {"stargate_cap_menu_39", "ships"}, {"stargate_cap_menu_40", "iris_comp"}, {"weapon_misc_virus", "agv"}, {"CFD", "call_forwarding_device"}}
        SetupConvars(limits, "CAP_", "_max")
        local sboxlimits = {{"stargate_cap_sbox_01", "anim_ramps"}, {"stargate_cap_sbox_02", "ramp"}, {"stargate_cap_sbox_03", "asuran_zpm_hub"}, {"stargate_cap_menu_07", "ashen_defence"}, {"stargate_cap_sbox_04", "zpmhub"}, {"stargate_cap_sbox_05", "sgc_zpm_hub"}, {"stargate_cap_sbox_06", "bearing"}, {"stargate_cap_sbox_07", "brazier"}, {"stargate_cap_sbox_08", "cap_doors_contr"}, {"stargate_cap_sbox_09", "cap_doors_frame"}, {"stargate_cap_sbox_10", "cap_console"}, {"stool_controlpanel", "control_panel"}, {"stargate_cap_sbox_11", "drone_launcher"}, {"stargate_cap_sbox_12", "floorchevron"}, {"stargate_cap_sbox_13", "stargate_iris"}, {"stargate_cap_sbox_28", "goauld_iris"}, {"stargate_cap_sbox_14", "gravitycontroller"}, {"stargate_cap_sbox_15", "jamming_device"}, {"stargate_cap_sbox_16", "naq_gen_mks"}, {"stargate_cap_menu_14", "naquadah_bomb"}, {"stargate_cap_sbox_17", "staff_weapon_glider"}, {"stargate_cap_sbox_18", "cloaking_generator"}, {"stargate_cap_sbox_19", "mobile_dhd"}, {"stargate_cap_sbox_27", "supergate_dhd"}, {"stargate_cap_sbox_20", "shield_generator"}, {"stargate_cap_sbox_21", "tampered_zpm"}, {"stargate_cap_sbox_22", "tokra_emmiter"}, {"stargate_cap_sbox_23", "tokra_key"}, {"stargate_cap_sbox_24", "tollan_disabler"}, {"stargate_cap_sbox_25", "wraith_harvester"}, {"stargate_cap_sbox_26", "zpm_mk3"}, {"stool_naq_bottle", "naquadah_bottle"}, {"stool_sgcscreen", "sgc_monitor"}, {"stool_sgcscreen_srv", "sgc_server"}}
        SetupConvars(sboxlimits, "sbox_max")
        local allowdialgroup = {{"stargate_menu_01", "stargate_candial_groups_menu"}, {"stargate_menu_02", "stargate_candial_groups_dhd"}, {"stargate_menu_03", "stargate_candial_groups_wire"}}
        SetupConvars(allowdialgroup)
        local sgsettings = {{"stargate_menu_04", "stargate_different_dial_menu"}, {"stargate_menu_05", "stargate_energy_dial"}, {"stargate_menu_06", "stargate_energy_dial_spawner"}, {"stargate_menu_28", "stargate_energy_target"}, {"stargate_menu_21", "stargate_protect", 1}, {"stargate_menu_22", "stargate_protect_spawner", 1}, {"stargate_menu_33", "stargate_atlantis_override"}, {"stargate_menu_34", "stargate_gatespawner_enabled"}, {"stargate_menu_34b", "stargate_gatespawner_protect"}, {"stargate_menu_38", "stargate_model_clipping"}, {"stargate_menu_36", "stargate_physics_clipping"}, {"stargate_menu_41", "stargate_random_address"}, {"Stargates a global per default","stargate_global_default",0} }
        SetupConvars(sgsettings)
        local dhdsettings = {{"stargate_menu_07", "stargate_dhd_protect", 1}, {"stargate_menu_08", "stargate_dhd_protect_spawner", 1}, {"stargate_menu_09", "stargate_dhd_destroyed_energy"}, {"stargate_menu_10", "stargate_dhd_close_incoming"}, {"stargate_menu_31", "stargate_dhd_menu"}, {"stargate_menu_32", "stargate_dhd_letters"}, {"stargate_menu_35", "stargate_dhd_ring"}}
        SetupConvars(dhdsettings)
        CapPanel = vgui.Create("EditablePanel")
        CapPanel:SetPaintBackgroundEnabled(false)
        CapPanel:SetPaintBorderEnabled(false)
        CapPanel:SetSize(sizew + 10, sizeh + 10)
        CapPanel:Center()
        CapPanel:MakePopup()
        if AGP and AGP.ApplySkin then AGP.ApplySkin(CapPanel) end -- AGP: our 2026 look
        local PropertySheet = vgui.Create("DPropertySheet", CapPanel)
        PropertySheet:SetPos(5, 5)
        PropertySheet:SetSize(sizew, sizeh)
        PropertySheet.tabScroller:DockMargin(0, 0, 20, 0)

        -- fix for fade
        PropertySheet.CrossFade = function(self, anim, delta, data)
            local old = data.OldTab:GetPanel()
            local new = data.NewTab:GetPanel()

            if (anim.Finished) then
                old:SetVisible(false)
                new:SetAlpha(255)
                old:SetZPos(0)
                new:SetZPos(0)

                return
            end

            if (anim.Started) then
                old:SetZPos(0)
                new:SetZPos(1)
                old:SetAlpha(255)
                new:SetAlpha(0)
            end

            old:SetVisible(true)
            new:SetVisible(true)
            old:SetAlpha(255 * (1 - delta))
            new:SetAlpha(255 * delta)
        end

        PropertySheet.animFade = Derma_Anim("Fade", PropertySheet, PropertySheet.CrossFade)
        PropertySheet.CloseButton = vgui.Create("DImageButton", CapPanel)
        PropertySheet.CloseButton:SetImage("icon16/cross.png")
        PropertySheet.CloseButton:SetSize(16, 16)
        PropertySheet.CloseButton:SetPos(sizew - 12, 7)

        PropertySheet.CloseButton.DoClick = function()
            CapPanel:Remove()
        end

        local AdminFrame = vgui.Create("DPanel")

        AdminFrame.Paint = function(self)
            -- Thanks Overv, http://www.facepunch.com/threads/1041686-What-are-you-working-on-V4-John-Lua-Edition
            -- Background
            -- Small frames
            local alpha = self:GetAlpha()
            local col = Color(44, 70, 110, alpha) -- AGP colours
            local col2 = Color(24, 32, 46, alpha)
            local bor = 9
            local diff = 2
            -- AGP: two boxes side by side over the whole width (they sat stacked in the top left corner)
            local bw = math.floor((self:GetWide() - 15) / 2)
            for i = 0, 1 do
                draw.RoundedBox(bor, 5 + i * (bw + 5) - diff, 5 - diff, bw + 2 * diff, 120 + 2 * diff, col)
                draw.RoundedBox(bor, 5 + i * (bw + 5), 5, bw, 120, col2)
            end
        end

        local laber = vgui.Create("DLabel", AdminFrame)
        laber:SetFont("AGPSettings")
        laber:SetPos(10, 10)
        laber:SetText(SGLanguage.GetMessage("stargate_menu_44"))
        laber:SetSize(276, 15)
        laber:SetContentAlignment(5)
        local offset = 30
        local closeall = vgui.Create("DButton", AdminFrame)
        closeall:SetText(SGLanguage.GetMessage("stargate_menu_37"))
        closeall:SetPos(10, offset)
        closeall:SetSize(276, 25)

        closeall.DoClick = function(btn)
            SGSetConvar("stargate_close_all")
            GAMEMODE:AddNotify(SGLanguage.GetMessage("stargate_menu_37b"), NOTIFY_GENERIC, 5)
            surface.PlaySound("buttons/button9.wav")
        end

        offset = offset + 30
        local closeall = vgui.Create("DButton", AdminFrame)
        closeall:SetText(SGLanguage.GetMessage("stargate_menu_42"))
        closeall:SetPos(10, offset)
        closeall:SetSize(276, 25)

        closeall.DoClick = function(btn)
            SGSetConvar("stargate_open_all_iris")
            GAMEMODE:AddNotify(SGLanguage.GetMessage("stargate_menu_42b"), NOTIFY_GENERIC, 5)
            surface.PlaySound("buttons/button9.wav")
        end

        offset = offset + 30
        local closeall = vgui.Create("DButton", AdminFrame)
        closeall:SetText(SGLanguage.GetMessage("stargate_menu_43"))
        closeall:SetPos(10, offset)
        closeall:SetSize(276, 25)

        closeall.DoClick = function(btn)
            SGSetConvar("stargate_shutdown_shields")
            GAMEMODE:AddNotify(SGLanguage.GetMessage("stargate_menu_43b"), NOTIFY_GENERIC, 5)
            surface.PlaySound("buttons/button9.wav")
        end

        offset = 10   -- (second box, right)
        local laber = vgui.Create("DLabel", AdminFrame)
        laber:SetFont("AGPSettings")
        laber:SetPos(301, offset)
        laber:SetText(SGLanguage.GetMessage("stargate_menu_45"))
        laber:SetSize(276, 15)
        laber:SetContentAlignment(5)
        offset = offset + 20
        local dospawner = vgui.Create("DButton", AdminFrame)
        dospawner:SetText(SGLanguage.GetMessage("stargate_menu_19"))
        dospawner:SetPos(301, offset)
        dospawner:SetSize(276, 25)

        dospawner.DoClick = function(btn)
            SGSetConvar("stargate_gatespawner_createfile")
            GAMEMODE:AddNotify(SGLanguage.GetMessage("stargate_menu_20"), NOTIFY_GENERIC, 5)
            surface.PlaySound("buttons/button9.wav")
        end

        offset = offset + 30
        local reloadbut = vgui.Create("DButton", AdminFrame)
        reloadbut:SetText(SGLanguage.GetMessage("stargate_menu_40"))
        reloadbut:SetPos(301, offset)
        reloadbut:SetSize(276, 25)

        reloadbut.DoClick = function(btn)
            SGSetConvar("stargate_gatespawner_reload")
            GAMEMODE:AddNotify(SGLanguage.GetMessage("stargate_menu_40b"), NOTIFY_GENERIC, 5)
            surface.PlaySound("buttons/button9.wav")
        end

        -- AGP: the "Stargate settings" tab rebuilt. Every control sat at a fixed spot in three 200 px boxes and the labels
        -- were as long as their text: in every language they ran out of their box into the next one. Now three
        -- columns that fill the window, each control below the one before, labels wrap inside their column, a
        -- column scrolls if it is still too tall. Same settings, same "needs the box above" rules. The four energy
        -- boxes ask the server again whether gates have an energy network (the line went with the old energy notice and
        -- they stayed greyed out and unticked since).
        local has_energy = util.tobool(SGGetConvar("stargate_has_rd"))
        local C = (AGP and AGP.Colors) or {}
        local TXT = C.text or Color(225, 235, 245)
        local DIM = C.textDim or Color(150, 165, 185)
        local GroupConvarFrame = vgui.Create("DPanel")
        GroupConvarFrame.Paint = function() end
        local function lines(text, w)
            -- word wrap like the label does it: how many lines and how tall
            surface.SetFont("AGPSettings")
            local _, lh = surface.GetTextSize("Ay")
            local n = 0
            for para in (tostring(text) .. "\n"):gmatch("([^\n]*)\n") do
                local cur = ""
                n = n + 1
                for word in para:gmatch("%S+") do
                    local try = cur == "" and word or (cur .. " " .. word)
                    if (cur ~= "" and surface.GetTextSize(try) > w) then
                        n = n + 1
                        cur = word
                    else
                        cur = try
                    end
                end
            end
            return math.max(1, n) * lh + 2
        end
        local colW = math.floor((sizew - 26) / 3)
        local inner = colW - 26   -- room for the text: the column's padding and its scroll bar
        local function column(x, w)
            local back = vgui.Create("DPanel", GroupConvarFrame)
            back:SetPos(x, 5)
            back.Paint = function(self, pw, ph)
                draw.RoundedBox(9, 0, 0, pw, ph, Color(44, 70, 110, self:GetAlpha()))
                draw.RoundedBox(9, 2, 2, pw - 4, ph - 4, Color(24, 32, 46, self:GetAlpha()))
            end
            local sc = vgui.Create("DScrollPanel", back)
            sc:Dock(FILL)
            sc:DockMargin(8, 6, 4, 6)
            back.AGPScroll = sc
            back.AGPW = w
            return back, sc
        end
        local function title(sc, text, top)
            local l = vgui.Create("DLabel", sc)
            l:SetFont("AGPSettings")
            l:SetText(text)
            l:SetTextColor(C.accent or Color(120, 190, 255))
            l:SetWrap(true)
            l:Dock(TOP)
            l:DockMargin(2, top or 0, 0, 2)
            l:SetTall(lines(text, inner))
            return l
        end
        local function note(sc, text)
            local l = title(sc, text, 2)
            l:SetTextColor(TXT)
            return l
        end
        local function check(sc, text, convar, inverted, tip)
            local box = vgui.Create("DCheckBoxLabel", sc)
            box:SetText(text)
            box.Label:SetFont("AGPSettings")
            box.Label:SetWrap(true)
            box.Label:SetAutoStretchVertical(false)
            box.Label:SetContentAlignment(7)   -- text from the top, beside the box (two-line labels sat centred)
            box:SetTextColor(TXT)
            local h = lines(text, inner - 20)
            box:SetTall(h)
            box:Dock(TOP)
            box:DockMargin(0, 1, 0, 2)
            box.PerformLayout = function(self, w)
                self.Button:SetSize(14, 14)
                self.Button:SetPos(0, 1)
                self.Label:SetPos(20, 0)
                self.Label:SetSize(w - 20, h)
            end
            local v = SGGetConvar(convar)
            if (inverted) then v = (v == 1) and 0 or 1 end
            box:SetValue(v)
            box:SetToolTip(((tip and (tip .. " ")) or "") .. SGLanguage.GetMessage("stargate_menu_hint", convar))
            box.OnChange = function(self, on)
                if (self.AGPFilling) then return end
                local val = on
                if (inverted) then val = not val end
                SGSetConvar(convar, val and 1 or 0)
                if (self.AGPNext) then self.AGPNext:SetDisabled(not on) end
            end
            return box
        end
        local function off(box)   -- a box that cannot be used here (no energy network): unticked and dimmed, readable
            box:SetDisabled(true)
            box.AGPFilling = true
            box:SetValue(0)
            box.AGPFilling = nil
            box:SetTextColor(DIM)
        end
        local function needs(box, parent)   -- usable only while the box above it is ticked
            parent.AGPNext = box
            if (not parent:GetChecked()) then box:SetDisabled(true) end
        end
        local function choice(sc, label, convar, tip, opts)
            title(sc, label, 8):SetTextColor(TXT)
            local cb = vgui.Create("DMultiChoice", sc)
            cb:SetEditable(false)
            cb:SetTall(22)
            cb:Dock(TOP)
            cb:DockMargin(0, 0, 4, 2)
            cb:SetToolTip(tip .. " " .. SGLanguage.GetMessage("stargate_menu_hint", convar))
            local now = SGGetConvar(convar)
            for i, o in ipairs(opts) do
                cb:AddChoice(o[1], o[2])
                if (o[2] == now) then cb:ChooseOptionID(i) end
            end
            cb.OnSelect = function(_, _, _, data)
                if (convar == "stargate_group_system") then LocalPlayer():ChatPrint(SGLanguage.GetMessage("stargate_reload_start")) end
                SGSetConvar(convar, Format("%d", data))
            end
            return cb
        end
        local function msg(k) return SGLanguage.GetMessage(k) end
        local function T(k, f) return (AGP and AGP.L and AGP.L(k, f)) or f end

        -- column 1: the Stargates
        local back1, c1 = column(5, colW)
        title(c1, msg("stargate_menu_12"))
        local gb = {}
        for k, val in ipairs(sgsettings) do
            local text = val[1]
            if (val[2] == "stargate_global_default") then text = T("agp_sg_global_default", "New Stargates are global") end
            local tip = (k == 7 and msg("stargate_menu_33_tip")) or (k == 11 and msg("stargate_menu_36_tip")) or nil
            gb[k] = check(c1, text, val[2], val[4] == 1, tip)
        end
        needs(gb[3], gb[2]); needs(gb[6], gb[5]); needs(gb[9], gb[8]); needs(gb[11], gb[10])
        if (not has_energy) then off(gb[2]); off(gb[3]); off(gb[4]) end
        title(c1, msg("stargate_menu_13"), 10):SetTextColor(TXT)
        local slider = vgui.Create("DOldNumSlider", c1)
        slider:Dock(TOP)
        slider:DockMargin(0, 0, 4, 0)
        slider:SetTall(44)
        slider:SetText(msg("stargate_menu_14"))
        slider:SetMin(0)
        slider:SetMax(32000)
        slider:SetValue(SGGetConvar("stargate_sgu_find_range"))
        slider:SetDecimals(0)
        slider:SetToolTip(SGLanguage.GetMessage("stargate_menu_hint", "stargate_sgu_find_range"))
        slider.OnValueChanged = function(_, v) SGSetConvar("stargate_sgu_find_range", v) end
        slider.Wang.OnTextChanged = function() slider:ValueChanged(slider.Wang:GetValue()) end
        note(c1, msg("stargate_menu_15")):SetTextColor(DIM)

        -- column 2: the DHDs
        local back2, c2 = column(5 + colW + 8, colW)
        title(c2, msg("stargate_menu_16"))
        local db = {}
        for k, val in ipairs(dhdsettings) do db[k] = check(c2, val[1], val[2], val[4] == 1) end
        needs(db[2], db[1])
        if (not has_energy) then off(db[3]) end
        choice(c2, msg("stargate_menu_17"), "stargate_show_inbound_address", msg("stargate_menu_18"),
            { { msg("stargate_menu_18a"), 2 }, { msg("stargate_menu_18b"), 1 }, { msg("stargate_menu_18c"), 0 } })
        title(c2, msg("stargate_menu_11"), 8):SetTextColor(TXT)
        for _, val in ipairs(allowdialgroup) do check(c2, val[1], val[2], val[4] == 1) end

        -- column 3: addresses, glyphs, group or galaxy system, the logo
        local back3, c3 = column(5 + 2 * (colW + 8), colW)
        choice(c3, msg("stargate_menu_26"), "stargate_block_address", msg("stargate_menu_27"),
            { { msg("stargate_menu_27a"), 2 }, { msg("stargate_menu_27b"), 1 }, { msg("stargate_menu_27c"), 0 } })
        choice(c3, msg("stargate_menu_29"), "stargate_vgui_glyphs", msg("stargate_menu_30"),
            { { msg("stargate_menu_30a"), 2 }, { msg("stargate_menu_30b"), 1 }, { msg("stargate_menu_30c"), 0 } })
        choice(c3, msg("stargate_menu_23"), "stargate_group_system", msg("stargate_menu_24"),
            { { T("agp_ui_group_system", "Group system"), 1 }, { T("agp_ui_galaxy_system", "Galaxy system"), 0 } })
        local logoHolder = vgui.Create("DPanel", c3)
        logoHolder:Dock(TOP)
        logoHolder:DockMargin(0, 12, 0, 0)
        logoHolder:SetTall(math.min(140, inner))
        logoHolder.Paint = function() end
        local img = vgui.Create("DImageButton", logoHolder)
        img:SetImage("gui/agp_logo_256.png") -- AGP: our logo (was the CAP logo)
        img:SetToolTip(msg("agp_about"))
        img.DoClick = function() RunConsoleCommand("agp_info") end
        logoHolder.PerformLayout = function(self, w, h) img:SetSize(h, h); img:SetPos(math.floor((w - h) / 2), 0) end

        -- along the bottom: the note that the settings are saved on map change
        local info = vgui.Create("DPanel", GroupConvarFrame)
        info.Paint = function(self, pw, ph)
            draw.RoundedBox(9, 0, 0, pw, ph, Color(44, 70, 110, self:GetAlpha()))
            draw.RoundedBox(9, 2, 2, pw - 4, ph - 4, Color(24, 32, 46, self:GetAlpha()))
        end
        local infoImg = vgui.Create("DImage", info)
        infoImg:SetImage("icon16/information.png")
        infoImg:SetSize(16, 16)
        local infoText = vgui.Create("DLabel", info)
        infoText:SetFont("AGPSettings")
        infoText:SetTextColor(TXT)
        infoText:SetWrap(true)
        infoText:SetText(msg("stargate_menu_info"))
        local infoH = lines(msg("stargate_menu_info"), sizew - 80) + 14
        GroupConvarFrame.PerformLayout = function(self, w, h)
            local cw = math.floor((w - 26) / 3)
            local ch = h - infoH - 15
            back1:SetPos(5, 5); back1:SetSize(cw, ch)
            back2:SetPos(5 + cw + 8, 5); back2:SetSize(cw, ch)
            back3:SetPos(5 + 2 * (cw + 8), 5); back3:SetSize(cw, ch)
            info:SetPos(5, h - infoH - 5); info:SetSize(w - 10, infoH)
            infoImg:SetPos(10, math.floor(infoH / 2) - 8)
            infoText:SetPos(34, 7); infoText:SetSize(w - 10 - 44, infoH - 14)
        end

        local CapConvarFrame = vgui.Create("DPanel")

        CapConvarFrame.Paint = function(self)
            -- Small frames
            local alpha = self:GetAlpha()
            local col = Color(44, 70, 110, alpha) -- AGP colours
            local col2 = Color(24, 32, 46, alpha)
            local bor = 9
            local diff = 2
            for _, sc in ipairs(self.AGPScroll or {}) do   -- AGP: around the two lists, wherever they are
                local x, y = sc:GetPos()
                draw.RoundedBox(bor, x - 5 - diff, y - diff, sc:GetWide() + 10 + 2 * diff, sc:GetTall() + 2 * diff, col)
                draw.RoundedBox(bor, x - 5, y, sc:GetWide() + 10, sc:GetTall(), col2)
            end
        end

        local CapConvarsTbl = {}

        local function SetCapConvar(typ, id, convar, value)
            local tbl, cat = limits, "cap_convars"

            if (typ == "sbox") then
                tbl, cat = sboxlimits, "cap_convars"
            end

            if (not CapConvarsTbl[cat]) then
                CapConvarsTbl[cat] = {}
            end

            if (tbl[id] and tbl[id][3]) then
                local val = tonumber(value) or tbl[id][3]

                if (tbl[id][3] ~= val) then
                    CapConvarsTbl[cat][convar] = tonumber(value) or tbl[id][3]
                else
                    CapConvarsTbl[cat][convar] = nil
                end
            end
        end

        local limit_sliders = {}
        local DVScrollBar = vgui.Create("DScrollPanel", CapConvarFrame)
        DVScrollBar:SetPos(10, 20)
        DVScrollBar:SetSize(270, 367)   -- (old window coordinates: stretched to the window below)
        DVScrollBar.VBar:DockMargin(0, 5, 0, 5)
        CapConvarFrame.AGPScroll = CapConvarFrame.AGPScroll or {}
        table.insert(CapConvarFrame.AGPScroll, DVScrollBar)
        local i = 0

        for k, val in pairs(limits) do
            local convar = val[2]
            local slider = vgui.Create("DOldNumSlider", DVScrollBar)
            slider.ConvarID = k
            limit_sliders[convar] = slider
            slider:SetPos(5, 5 + 40 * i)
            slider:SetSize(245, 50)
            slider:SetText(val[1])
            slider:SetMin(0)
            slider:SetMax(val[3] * 5)
            slider:SetDecimals(0)
            slider.Wang:SetText(SGGetConvar(convar))
            slider:SetToolTip(SGLanguage.GetMessage("stargate_menu_hint", convar))

            slider.OnValueChanged = function(self, fValue)
                if not self.NoSend then
                    SGSetConvar(convar, fValue)
                end

                SetCapConvar("cap", self.ConvarID, convar, fValue)
            end

            slider.Wang.OnTextChanged = function(self)
                slider:ValueChanged(slider.Wang:GetValue())
            end

            SetCapConvar("cap", k, convar, SGGetConvar(convar))
            i = i + 1
        end

        local lframe = vgui.Create("DPanel", CapConvarFrame)
        lframe:SetPos(15, 0)
        lframe:SetSize(250, 15)
        local laber = vgui.Create("DLabel", lframe)
        laber:SetFont("AGPSettings")
        laber:SetPos(15, 0)
        laber:SetText(SGLanguage.GetMessage("stargate_menu_46"))
        laber:SizeToContents()
        laber:SetColor(Color(225, 235, 245))
        laber:Center()
        local lframe = vgui.Create("DPanel", CapConvarFrame)
        lframe:SetPos(310, 0)
        lframe:SetSize(250, 15)
        local laber = vgui.Create("DLabel", lframe)
        laber:SetFont("AGPSettings")
        laber:SetPos(15, 0)
        laber:SetText(SGLanguage.GetMessage("stargate_menu_47"))
        laber:SizeToContents()
        laber:SetColor(Color(225, 235, 245))
        laber:Center()
        local DVScrollBar = vgui.Create("DScrollPanel", CapConvarFrame)
        DVScrollBar:SetPos(305, 20)
        DVScrollBar:SetSize(270, 367)   -- (old window coordinates: stretched to the window below)
        DVScrollBar.VBar:DockMargin(0, 5, 0, 5)
        CapConvarFrame.AGPScroll = CapConvarFrame.AGPScroll or {}
        table.insert(CapConvarFrame.AGPScroll, DVScrollBar)
        i = 0

        if (game.SinglePlayer()) then
            local img = vgui.Create("DImage", DVScrollBar)
            img:SetPos(0, 10)
            img:SetImage("icon16/information.png")
            img:SetSize(16, 16)
            local laber = vgui.Create("DLabel", DVScrollBar)
            laber:SetFont("AGPSettings")
            laber:SetPos(19, 10)
            laber:SetText(SGLanguage.GetMessage("stargate_menu_sp"))
            laber:SetWide(225); laber:SetWrap(true); laber:SetAutoStretchVertical(true)   -- AGP: wrap, it ran out of the box
            i = i + 2
        end

        for k, val in pairs(sboxlimits) do
            local convar = val[2]
            local slider = vgui.Create("DOldNumSlider", DVScrollBar)
            slider.ConvarID = k
            limit_sliders[convar] = slider
            slider:SetPos(5, 5 + 40 * i)
            slider:SetSize(245, 50)
            slider:SetText(val[1])
            slider:SetMin(0)
            slider:SetMax(val[3] * 5)
            slider:SetDecimals(0)
            slider.Wang:SetText(SGGetConvar(convar))
            slider:SetToolTip(SGLanguage.GetMessage("stargate_menu_hint", convar))

            slider.OnValueChanged = function(self, fValue)
                if not self.NoSend then
                    SGSetConvar(convar, fValue)
                end

                SetCapConvar("sbox", self.ConvarID, convar, fValue)
            end

            slider.Wang.OnTextChanged = function(self)
                if self.NoSend then return end
                slider:ValueChanged(slider.Wang:GetValue())
            end

            SetCapConvar("sbox", k, convar, SGGetConvar(convar))
            i = i + 1
        end

        CapPanel.LimitSliders = limit_sliders
        local Frame = CapConvarFrame
        local cfgbutton = vgui.Create("DButton", Frame)
        cfgbutton:SetText(SGLanguage.GetMessage("stargate_cfg_restore_con"))
        cfgbutton:SetImage("icon16/server_delete.png")
        cfgbutton:SetPos(0, 395)
        cfgbutton:SetSize(290, 28)

        cfgbutton.DoClick = function(btn)
            if (lastWarn and IsValid(lastWarn) and lastWarn.Remove) then
                lastWarn:Remove()
            end

            local edit = vgui.Create("DFrame", Frame)
            edit:SetSize(400, 120)
            edit:SetPos(sizew / 2 - 200, sizeh / 2 - 130)
            edit:SetTitle(SGLanguage.GetMessage("stargate_cfg_restore_con"))
            edit:RequestFocus()
            lastWarn = edit
            local label = vgui.Create("DLabel", edit)
            label:SetPos(35, 35)
            label:SetText(SGLanguage.GetMessage("stargate_cfg_restore_desc_con"))
            label:SizeToContents()
            local img = vgui.Create("DImage", edit)
            img:SetPos(10, 47)
            img:SetImage("icon16/error.png")
            img:SetSize(16, 16)
            local butt = vgui.Create("DButton", edit)
            butt:SetPos(40, 85)
            butt:SetText(SGLanguage.GetMessage("stargate_cfg_restore_cancel"))
            butt:SetSize(150, 25)

            butt.DoClick = function(self)
                edit:Remove()
            end

            local butt = vgui.Create("DButton", edit)
            butt:SetPos(210, 85)
            butt:SetText(SGLanguage.GetMessage("stargate_cfg_restore_ok"))
            butt:SetSize(150, 25)

            butt.DoClick = function(self)
                net.Start("_sg_config")
                net.WriteUInt(10, 8)
                net.SendToServer()

                for k, val in pairs(limits) do
                    limit_sliders[val[2]]:SetValue(val[3])
                end

                for k, val in pairs(sboxlimits) do
                    limit_sliders[val[2]]:SetValue(val[3])
                end

                GAMEMODE:AddNotify(SGLanguage.GetMessage("stargate_cfg_restored_con"), NOTIFY_GENERIC, 5)
                surface.PlaySound("buttons/button9.wav")
                edit:Remove()
            end

            surface.PlaySound("buttons/button2.wav")
        end

        local cfgbutton = vgui.Create("DButton", Frame)
        cfgbutton:SetText(SGLanguage.GetMessage("stargate_cfg_save_con"))
        cfgbutton:SetImage("icon16/disk.png")
        cfgbutton:SetPos(294, 395)
        cfgbutton:SetSize(290, 28)

        cfgbutton.DoClick = function(btn)
            net.Start("_sg_config")
            net.WriteUInt(9, 8)
            net.WriteUInt(table.Count(CapConvarsTbl), 8)

            for name, cfg in pairs(CapConvarsTbl) do
                net.WriteString(name)
                net.WriteUInt(table.Count(cfg), 16)

                for convar, value in pairs(cfg) do
                    net.WriteString(convar)
                    net.WriteDouble(value)
                end
            end

            net.SendToServer()
            GAMEMODE:AddNotify(SGLanguage.GetMessage("stargate_cfg_saved_con"), NOTIFY_GENERIC, 5)
            surface.PlaySound("buttons/button9.wav")
        end

        local CfgFrame = vgui.Create("DPanel")
        CfgFrame.Paint = function(self) end
        local CfgPropertySheet = vgui.Create("DPropertySheet", CfgFrame)
        CfgPropertySheet:SetPos(1, 0)
        CfgPropertySheet:SetSize(sizew - 17, sizeh - 36)
        -- fix for fade
        CfgPropertySheet.CrossFade = PropertySheet.CrossFade
        CfgPropertySheet.animFade = Derma_Anim("Fade", CfgPropertySheet, CfgPropertySheet.CrossFade)
        local CfgEditorFrame = vgui.Create("DPanel")
        CfgEditorFrame.Paint = function(self) end
        local cust = {"ent_groups_only", "swep_groups_only", "npc_groups_only", "tool_groups_only", "cap_disabled_ent", "cap_disabled_swep", "cap_disabled_npc", "cap_disabled_tool"}

        CapPanel.CfgEditor = function(self, tbl)
            if (CfgEditorFrame.DProperties) then
                CfgEditorFrame.DProperties:Clear()
            end

            CfgFrame.CfgTable = tbl

            CfgFrame.SetCfg = function(v, val)
                if (v[3] == "number") then
                    val = tonumber(val)
                elseif (v[3] == "boolean") then
                    val = util.tobool(val)
                end

                CfgFrame.CfgTable[v[1]][v[2]] = val
            end

            CfgFrame:UpdateRest()
            CfgEditorFrame.DProperties = vgui.Create("DProperties", CfgEditorFrame)
            CfgEditorFrame.DProperties:SetPos(0, 0)
            CfgEditorFrame.DProperties:SetSize(567, 360)   -- (old window coordinates: stretched to the window below)
            CfgEditorFrame:InvalidateLayout()

            for name, t in SortedPairs(CfgFrame.CfgTable) do
                if (table.HasValue(cust, name)) then continue end
                local lang_name = name

                if (SGLanguage.ValidMessage("sg_sets[" .. name .. "]")) then
                    lang_name = SGLanguage.GetMessage("sg_sets[" .. name .. "]")
                end

                for k, v in pairs(t) do
                    if (k == "SYNC") then continue end
                    local lang_key = k

                    if (SGLanguage.ValidMessage("sg_sets[" .. name .. "][" .. k .. "]")) then
                        lang_key = SGLanguage.GetMessage("sg_sets[" .. name .. "][" .. k .. "]")
                    elseif (SGLanguage.ValidMessage("sg_sets_global[" .. k .. "]")) then
                        lang_key = SGLanguage.GetMessage("sg_sets_global[" .. k .. "]")
                    end

                    local typ = type(v)
                    local row = CfgEditorFrame.DProperties:CreateRow(lang_name, lang_key)
                    local cat = CfgEditorFrame.DProperties:GetCategory(lang_name)

                    if (cat) then
                        cat.Expand:SetVisible(false)
                        cat.Container:DockMargin(5, 0, 0, 0)

                        if (SGLanguage.ValidMessage("sg_sets[" .. name .. "][desc]")) then
                            cat:SetToolTip(SGLanguage.GetMessage("sg_sets[" .. name .. "][desc]"))
                        end
                    end

                    if (typ == "boolean") then
                        row:Setup("Boolean")
                    elseif (typ == "number") then
                        row:Setup("CapNumber")
                    else
                        row:Setup("Generic", {}) -- ??? whats wrong? why needed second parameter now?
                    end

                    if (SGLanguage.ValidMessage("sg_sets[" .. name .. "][" .. k .. "][desc]")) then
                        row:SetToolTip(SGLanguage.GetMessage("sg_sets[" .. name .. "][" .. k .. "][desc]"))
                    elseif (SGLanguage.ValidMessage("sg_sets_global[" .. k .. "][desc]")) then
                        row:SetToolTip(SGLanguage.GetMessage("sg_sets_global[" .. k .. "][desc]"))
                    end

                    row:SetValue(v)
                    row.KeyType = {name, k, type(v)}

                    row.DataChanged = function(self, val)
                        CfgFrame.SetCfg(self.KeyType, val)
                    end
                end
            end
        end

        local CfgRestFrame = vgui.Create("DPanel")
        CfgRestFrame.Paint = function(self) end
        local lastWarn

        for i = 1, 2 do
            local Frame = CfgEditorFrame

            if (i == 2) then
                Frame = CfgRestFrame
            end

            local cfgbutton = vgui.Create("DButton", Frame)
            cfgbutton:SetText(SGLanguage.GetMessage("stargate_cfg_restore"))
            cfgbutton:SetImage("icon16/database_delete.png")
            cfgbutton:SetPos(0, 363)
            cfgbutton:SetSize(187, 25)

            cfgbutton.DoClick = function(btn)
                if (lastWarn and IsValid(lastWarn) and lastWarn.Remove) then
                    lastWarn:Remove()
                end

                local edit = vgui.Create("DFrame", Frame)
                edit:SetSize(400, 120)
                edit:SetPos(sizew / 2 - 200, sizeh / 2 - 130)
                edit:SetTitle(SGLanguage.GetMessage("stargate_cfg_restore"))
                edit:RequestFocus()
                lastWarn = edit
                local label = vgui.Create("DLabel", edit)
                label:SetPos(35, 35)
                label:SetText(SGLanguage.GetMessage("stargate_cfg_restore_desc"))
                label:SizeToContents()
                local img = vgui.Create("DImage", edit)
                img:SetPos(10, 47)
                img:SetImage("icon16/error.png")
                img:SetSize(16, 16)
                local butt = vgui.Create("DButton", edit)
                butt:SetPos(40, 85)
                butt:SetText(SGLanguage.GetMessage("stargate_cfg_restore_cancel"))
                butt:SetSize(150, 25)

                butt.DoClick = function(self)
                    edit:Remove()
                end

                local butt = vgui.Create("DButton", edit)
                butt:SetPos(210, 85)
                butt:SetText(SGLanguage.GetMessage("stargate_cfg_restore_ok"))
                butt:SetSize(150, 25)

                butt.DoClick = function(self)
                    net.Start("_sg_config")
                    net.WriteUInt(3, 8)
                    net.SendToServer()
                    GAMEMODE:AddNotify(SGLanguage.GetMessage("stargate_cfg_restored"), NOTIFY_GENERIC, 5)
                    surface.PlaySound("buttons/button9.wav")
                    edit:Remove()
                end

                surface.PlaySound("buttons/button2.wav")
            end

            local cfgbutton = vgui.Create("DButton", Frame)
            cfgbutton:SetText(SGLanguage.GetMessage("stargate_cfg_reload"))
            cfgbutton:SetImage("icon16/database_refresh.png")
            cfgbutton:SetPos(190, 363)
            cfgbutton:SetSize(187, 25)

            cfgbutton.DoClick = function(btn)
                net.Start("_sg_config")
                net.WriteUInt(4, 8)
                net.SendToServer()
                GAMEMODE:AddNotify(SGLanguage.GetMessage("stargate_cfg_reloaded"), NOTIFY_GENERIC, 5)
                surface.PlaySound("buttons/button9.wav")
            end

            local cfgbutton = vgui.Create("DButton", Frame)
            cfgbutton:SetText(SGLanguage.GetMessage("stargate_cfg_save"))
            cfgbutton:SetImage("icon16/disk.png")
            cfgbutton:SetPos(380, 363)
            cfgbutton:SetSize(187, 25)

            cfgbutton.DoClick = function(btn)
                if (lastWarn and IsValid(lastWarn) and lastWarn.Remove) then
                    lastWarn:Remove()
                end

                for name, cfg in pairs(CfgFrame.CfgTable) do
                    net.Start("_sg_config")
                    net.WriteUInt(1, 8)
                    net.WriteString(name)
                    -- due to bug with floats in writetable i must use this until it will be fixed
                    net.WriteUInt(table.Count(cfg), 16)

                    for k, v in pairs(cfg) do
                        net.WriteString(k)

                        if (type(v) == "number") then
                            net.WriteUInt(0, 8)
                            net.WriteDouble(v)
                        elseif (type(v) == "boolean") then
                            net.WriteUInt(1, 8)
                            net.WriteBit(v)
                        else
                            net.WriteUInt(2, 8)
                            net.WriteString(v)
                        end
                    end

                    net.SendToServer()
                end

                net.Start("_sg_config")
                net.WriteUInt(2, 8)
                net.SendToServer()
                GAMEMODE:AddNotify(SGLanguage.GetMessage("stargate_cfg_saved"), NOTIFY_GENERIC, 5)
                surface.PlaySound("buttons/button9.wav")
                local edit = vgui.Create("DFrame", Frame)
                edit:SetSize(490, 120)
                edit:SetPos(sizew / 2 - 265, sizeh / 2 - 130)
                edit:SetTitle(SGLanguage.GetMessage("stargate_cfg_saved"))
                edit:RequestFocus()
                lastWarn = edit
                local label = vgui.Create("DLabel", edit)
                label:SetPos(35, 35)
                label:SetText(SGLanguage.GetMessage("stargate_cfg_saved_desc"))
                label:SizeToContents()
                local img = vgui.Create("DImage", edit)
                img:SetPos(10, 47)
                img:SetImage("icon16/information.png")
                img:SetSize(16, 16)
                local butt = vgui.Create("DButton", edit)
                butt:SetPos(10, 85)
                butt:SetText(SGLanguage.GetMessage("stargate_cfg_saved_restart"))
                butt:SetSize(150, 25)

                butt.DoClick = function(self)
                    net.Start("_sg_config")
                    net.WriteUInt(8, 8)
                    net.SendToServer()
                    edit:Remove()
                end

                local butt = vgui.Create("DButton", edit)
                butt:SetPos(170, 85)
                butt:SetText(SGLanguage.GetMessage("stargate_cfg_saved_reload"))
                butt:SetSize(150, 25)

                butt.DoClick = function(self)
                    SGSetConvar("stargate_reload")
                    surface.PlaySound("buttons/button9.wav")
                    edit:Remove()
                end

                local butt = vgui.Create("DButton", edit)
                butt:SetPos(330, 85)
                butt:SetText(SGLanguage.GetMessage("stargate_cfg_saved_close"))
                butt:SetSize(150, 25)

                butt.DoClick = function(self)
                    edit:Remove()
                end
            end
        end

        local CfgGroupFrame = vgui.Create("DPanel")
        CfgGroupFrame.Paint = function(self) end
        local name_tbl = {}

        -- this was best my idea (create own spawnmenu tab), because now i can also use this for menu... @ AlexALX
        local cap_ents = {
            ["ent"] = list.Get("CAP.Entity"),
            ["swep"] = list.Get("CAP.Weapon")
        }

        for c, e in pairs(cap_ents) do
            name_tbl[c] = {}

            for k, v in pairs(e) do
                if (v.ClassName) then
                    name_tbl[c][v.ClassName] = v.PrintName or c
                end
            end
        end

        name_tbl["npc"] = {}

        for k, v in pairs(list.Get("CAP.NPC")) do
            if (v.Name) then
                name_tbl["npc"][k] = v.Name
            end
        end

        name_tbl["tool"] = {}

        for k, v in pairs(list.Get("CAP.Tool")) do
            if (v.Name) then
                name_tbl["tool"][k] = v.Name
            end
        end

        local RestScrollBar = vgui.Create("DScrollPanel", CfgRestFrame)
        RestScrollBar:SetPos(0, 0)
        RestScrollBar:SetSize(567, 360)   -- (old window coordinates: stretched to the window below)

        local rest_types = {
            ["ent_groups_only"] = "ent",
            ["swep_groups_only"] = "swep",
            ["npc_groups_only"] = "npc",
            ["tool_groups_only"] = "tool"
        }

        local y_pos = 0
        local RestLists, RestListsD = {}, {}
        local lastLine

        for restk, rest in pairs(rest_types) do
            local lframe = vgui.Create("DPanel", RestScrollBar)
            lframe:SetPos(0, y_pos)
            lframe:SetSize(547, 15)
            local laber = vgui.Create("DLabel", lframe)
            laber:SetText(SGLanguage.GetMessage("stargate_cfg_rest_" .. rest))
            laber:SizeToContents()
            laber:SetColor(Color(225, 235, 245))
            laber:Center()
            local RestList = vgui.Create("DListView", RestScrollBar)
            RestLists[rest .. "_groups_only"] = RestList
            RestList:SetMultiSelect(true)
            RestList:SetPos(0, y_pos + 20)
            RestList:SetSize(547, 200)
            RestList:AddColumn(SGLanguage.GetMessage("stargate_cfg_rest_name"))
            RestList:AddColumn(SGLanguage.GetMessage("stargate_cfg_rest_group"))

            RestList.DoDoubleClick = function(self, line, data)
                if (lastLine and IsValid(lastLine) and lastLine.Remove) then
                    lastLine:Remove()
                end

                local edit = vgui.Create("DFrame", CfgRestFrame)
                edit:SetSize(400, 150)
                edit:SetPos(sizew / 2 - 200, sizeh / 2 - 130)
                edit:SetTitle(data:GetColumnText(1))
                edit:RequestFocus()
                edit.line = data
                lastLine = edit
                local value = data:GetColumnText(2):TrimExplode(",")
                local groups, add_shield, exclude = "", false, false

                for n, val in pairs(value) do
                    if (val == "add_shield") then
                        add_shield = true
                        continue
                    end

                    if (val == "exclude_mod") then
                        exclude = true
                        continue
                    end

                    if (groups ~= "") then
                        groups = groups .. ","
                    end

                    groups = groups .. val
                end

                local label = vgui.Create("DLabel", edit)
                label:SetPos(15, 30)
                label:SetText(SGLanguage.GetMessage("stargate_cfg_rest_ugroup"))
                label:SizeToContents()
                local text = vgui.Create("DTextEntry", edit)
                text:SetValue(groups)
                text:SetPos(10, 50)
                text:SetSize(380, 20)
                local check = vgui.Create("DCheckBoxLabel", edit)
                check:SetPos(10, 80)
                check:SetText(SGLanguage.GetMessage("stargate_cfg_rest_shield"))
                check:SetValue(add_shield)
                check:SizeToContents()
                local check_exc = vgui.Create("DCheckBoxLabel", edit)
                check_exc:SetPos(10, 100)
                check_exc:SetText(SGLanguage.GetMessage("stargate_cfg_rest_exclud"))
                check_exc:SetToolTip(SGLanguage.GetMessage("stargate_cfg_rest_exclud_desc"))
                check_exc:SetValue(exclude)
                check_exc:SizeToContents()
                local butt = vgui.Create("DButton", edit)
                butt:SetPos(130, 120)
                butt:SetText(SGLanguage.GetMessage("stargate_cfg_rest_save"))
                butt:SetSize(150, 25)

                butt.DoClick = function(self)
                    local val = text:GetValue():Trim()

                    if (val ~= "") then
                        if (check:GetChecked()) then
                            val = val .. ",add_shield"
                        end

                        if (check_exc:GetChecked()) then
                            val = val .. ",exclude_mod"
                        end

                        edit.line:SetColumnText(2, val)

                        if (not CfgFrame.CfgTable[rest .. "_groups_only"]) then
                            CfgFrame.CfgTable[rest .. "_groups_only"] = {}
                        end

                        CfgFrame.CfgTable[rest .. "_groups_only"][edit.line:GetColumnText(3)] = val
                        edit:Remove()
                    end
                end
            end

            local RestDel = vgui.Create("DButton", RestScrollBar)
            RestDel:SetPos(0, y_pos + 225)
            RestDel:SetText(SGLanguage.GetMessage("stargate_cfg_rest_del"))
            RestDel:SetImage("icon16/table_delete.png")
            RestDel:SetSize(270, 25)

            RestDel.DoClick = function(self)
                if (lastLine and IsValid(lastLine) and lastLine.Remove) then
                    lastLine:Remove()
                end

                local lines = RestList:GetSelected()

                for k, v in pairs(lines) do
                    CfgFrame.CfgTable[rest .. "_groups_only"][v:GetColumnText(3)] = ""
                    RestList:RemoveLine(v:GetID())
                end
            end

            local lframe = vgui.Create("DPanel", RestScrollBar)
            lframe:SetPos(0, y_pos + 255)
            lframe:SetSize(547, 15)
            local laber = vgui.Create("DLabel", lframe)
            laber:SetText(SGLanguage.GetMessage("stargate_cfg_restd_" .. rest))
            laber:SizeToContents()
            laber:SetColor(Color(225, 235, 245))
            laber:Center()
            local RestListD = vgui.Create("DListView", RestScrollBar)
            RestListsD["cap_disabled_" .. rest] = RestListD
            RestListD:SetMultiSelect(true)
            RestListD:SetPos(0, y_pos + 275)
            RestListD:SetSize(547, 200)
            RestListD:AddColumn(SGLanguage.GetMessage("stargate_cfg_rest_name"))
            local RestDel = vgui.Create("DButton", RestScrollBar)
            RestDel:SetPos(0, y_pos + 480)
            RestDel:SetText(SGLanguage.GetMessage("stargate_cfg_rest_del"))
            RestDel:SetImage("icon16/table_delete.png")
            RestDel:SetSize(270, 25)

            RestDel.DoClick = function(self)
                if (lastLine and IsValid(lastLine) and lastLine.Remove) then
                    lastLine:Remove()
                end

                local lines = RestListD:GetSelected()

                for k, v in pairs(lines) do
                    CfgFrame.CfgTable["cap_disabled_" .. rest][v:GetColumnText(2)] = ""
                    RestListD:RemoveLine(v:GetID())
                end
            end

            local RestAdd = vgui.Create("DButton", RestScrollBar)
            RestAdd:SetPos(277, y_pos + 225)
            RestAdd:SetText(SGLanguage.GetMessage("stargate_cfg_rest_add_" .. rest))
            RestAdd:SetImage("icon16/table_add.png")
            RestAdd:SetSize(270, 25)

            RestAdd.DoClick = function(self)
                if (lastLine and IsValid(lastLine) and lastLine.Remove) then
                    lastLine:Remove()
                end

                local edit = vgui.Create("DFrame", CfgRestFrame)
                edit:SetSize(400, 170)
                edit:SetPos(sizew / 2 - 200, sizeh / 2 - 130)
                edit:SetTitle(SGLanguage.GetMessage("stargate_cfg_rest_add_" .. rest))
                edit:RequestFocus()
                lastLine = edit
                local sel = vgui.Create("DComboBox", edit)
                sel:SetPos(10, 30)
                sel:SetSize(380, 20)
                sel:SetValue(SGLanguage.GetMessage("stargate_cfg_rest_sel_" .. rest))
                local exs_tbl = {}

                for k, v in pairs(RestList:GetLines()) do
                    exs_tbl[v:GetColumnText(3)] = true
                end

                for k, v in pairs(RestListD:GetLines()) do
                    exs_tbl[v:GetColumnText(2)] = true
                end

                for k, v in SortedPairsByValue(name_tbl[rest]) do
                    local key = table.KeyFromValue(name_tbl[rest], v)

                    if (not exs_tbl[key]) then
                        sel:AddChoice(v .. " (" .. key .. ")", key)
                    end
                end

                sel.OnSelect = function(self, index, name, key)
                    self.key = key
                    self.value = name
                end

                local label = vgui.Create("DLabel", edit)
                label:SetPos(15, 55)
                label:SetText(SGLanguage.GetMessage("stargate_cfg_rest_ugroup"))
                label:SizeToContents()
                local text = vgui.Create("DTextEntry", edit)
                text:SetValue("admin,superadmin")
                text:SetPos(10, 75)
                text:SetSize(380, 20)
                local check = vgui.Create("DCheckBoxLabel", edit)
                check:SetPos(10, 100)
                check:SetText(SGLanguage.GetMessage("stargate_cfg_rest_shield"))
                check:SetValue(true)
                check:SizeToContents()
                local check_exc = vgui.Create("DCheckBoxLabel", edit)
                check_exc:SetPos(10, 120)
                check_exc:SetText(SGLanguage.GetMessage("stargate_cfg_rest_exclud"))
                check_exc:SetToolTip(SGLanguage.GetMessage("stargate_cfg_rest_exclud_desc"))
                check_exc:SetValue(false)
                check_exc:SizeToContents()
                local butt = vgui.Create("DButton", edit)
                butt:SetPos(130, 140)
                butt:SetText(SGLanguage.GetMessage("stargate_cfg_rest_add"))
                butt:SetSize(150, 25)

                butt.DoClick = function(self)
                    local name = sel.value
                    if (not name) then return end
                    local key = sel.key
                    local val = text:GetValue():Trim()

                    if (val ~= "") then
                        if (check:GetChecked()) then
                            val = val .. ",add_shield"
                        end

                        if (check_exc:GetChecked()) then
                            val = val .. ",exclude_mod"
                        end

                        RestList:AddLine(name, val, key)

                        if (not CfgFrame.CfgTable[rest .. "_groups_only"]) then
                            CfgFrame.CfgTable[rest .. "_groups_only"] = {}
                        end

                        CfgFrame.CfgTable[rest .. "_groups_only"][key] = val
                        edit:Remove()
                    end
                end
            end

            local DRestAdd = vgui.Create("DButton", RestScrollBar)
            DRestAdd:SetPos(277, y_pos + 480)
            DRestAdd:SetText(SGLanguage.GetMessage("stargate_cfg_rest_dis_" .. rest))
            DRestAdd:SetImage("icon16/table_add.png")
            DRestAdd:SetSize(270, 25)

            DRestAdd.DoClick = function(self)
                if (lastLine and IsValid(lastLine) and lastLine.Remove) then
                    lastLine:Remove()
                end

                local edit = vgui.Create("DFrame", CfgRestFrame)
                edit:SetSize(400, 90)
                edit:SetPos(sizew / 2 - 200, sizeh / 2 - 130)
                edit:SetTitle(SGLanguage.GetMessage("stargate_cfg_rest_dis_" .. rest))
                edit:RequestFocus()
                lastLine = edit
                local sel = vgui.Create("DComboBox", edit)
                sel:SetPos(10, 30)
                sel:SetSize(380, 20)
                sel:SetValue(SGLanguage.GetMessage("stargate_cfg_rest_sel_" .. rest))
                local exs_tbl = {}

                for k, v in pairs(RestListD:GetLines()) do
                    exs_tbl[v:GetColumnText(2)] = true
                end

                for k, v in SortedPairsByValue(name_tbl[rest]) do
                    local key = table.KeyFromValue(name_tbl[rest], v)

                    if (not exs_tbl[key]) then
                        sel:AddChoice(v .. " (" .. key .. ")", key)
                    end
                end

                sel.OnSelect = function(self, index, name, key)
                    self.key = key
                    self.value = name
                end

                local butt = vgui.Create("DButton", edit)
                butt:SetPos(130, 60)
                butt:SetText(SGLanguage.GetMessage("stargate_cfg_rest_add"))
                butt:SetSize(150, 25)

                butt.DoClick = function(self)
                    local name = sel.value
                    if (not name) then return end
                    local key = sel.key
                    RestListD:AddLine(name, key)

                    if (not CfgFrame.CfgTable["cap_disabled_" .. rest]) then
                        CfgFrame.CfgTable["cap_disabled_" .. rest] = {}
                    end

                    CfgFrame.CfgTable["cap_disabled_" .. rest][key] = true
                    edit:Remove()

                    for k, v in pairs(RestList:GetLines()) do
                        if (v:GetColumnText(3) == key) then
                            CfgFrame.CfgTable[rest .. "_groups_only"][v:GetColumnText(3)] = ""
                            RestList:RemoveLine(v:GetID())
                        end
                    end
                end
            end

            y_pos = 510 + y_pos
        end

        CfgFrame.UpdateRest = function(self)
            local rest_types = rest_types
            rest_types["cap_disabled_ent"] = "ent"
            rest_types["cap_disabled_swep"] = "swep"
            rest_types["cap_disabled_npc"] = "npc"
            rest_types["cap_disabled_tool"] = "tool"

            for restk, rest in pairs(rest_types) do
                local RList, dis = RestLists[restk], false

                if (restk:find("cap_disabled_")) then
                    RList, dis = RestListsD[restk], true
                end

                RList:Clear()

                if (self.CfgTable[restk]) then
                    for k, v in pairs(self.CfgTable[restk]) do
                        if (v == "" or dis and v == false) then continue end
                        local cat_name = name_tbl[rest][k] or k

                        if (cat_name ~= k) then
                            cat_name = cat_name .. " (" .. k .. ")"
                        end

                        if (dis) then
                            RList:AddLine(cat_name, k)
                        else
                            RList:AddLine(cat_name, v, k)
                        end
                    end
                end
            end
        end

        local y_pos = 0
        local lastLine
        local GroupLists = {}

        local dgrp = {
            [1] = {"M@", "P@", "I@", "OT", "O@"},
            [2] = {"U@#", "SGI", "DST"}
        }

        for i = 1, 2 do
            local grp_type, grp_lang = "stargate_custom_groups", ""

            if (i == 2) then
                grp_type, grp_lang = "stargate_custom_types", "u"
            end

            local lframe = vgui.Create("DPanel", CfgGroupFrame)
            lframe:SetPos(0, y_pos)
            lframe:SetSize(567, 15)
            local laber = vgui.Create("DLabel", lframe)
            laber:SetText(SGLanguage.GetMessage("stargate_cfg_grp_title" .. grp_lang))
            laber:SizeToContents()
            laber:SetColor(Color(225, 235, 245))
            laber:Center()
            local GroupList = vgui.Create("DListView", CfgGroupFrame)
            CfgGroupFrame.AGPLists = CfgGroupFrame.AGPLists or {}
            table.insert(CfgGroupFrame.AGPLists, GroupList)
            GroupLists[grp_type] = GroupList
            GroupList:SetMultiSelect(true)
            GroupList:SetPos(0, y_pos + 20)
            GroupList:SetSize(567, 125)
            GroupList:AddColumn(SGLanguage.GetMessage("stargate_cfg_grp_addr"))
            GroupList:AddColumn(SGLanguage.GetMessage("stargate_cfg_grp_name"))

            GroupList.DoDoubleClick = function(self, line, data)
                if (lastLine and IsValid(lastLine) and lastLine.Remove) then
                    lastLine:Remove()
                end

                local val = data:GetColumnText(1)
                local nams = data:GetColumnText(2)
                local shar = false

                if (nams:sub(-8) == " !SHARED") then
                    shar = true
                    nams = nams:sub(0, -9)
                end

                local edit = vgui.Create("DFrame", CfgGroupFrame)

                if (i == 2) then
                    edit:SetSize(400, 110)
                else
                    edit:SetSize(400, 90)
                end

                edit:SetPos(sizew / 2 - 200, sizeh / 2 - 130)
                edit:SetTitle(val)
                edit:RequestFocus()
                lastLine = edit
                edit.line = data
                local label = vgui.Create("DLabel", edit)
                label:SetPos(15, 35)
                label:SetText(SGLanguage.GetMessage("stargate_cfg_grp_add2" .. grp_lang))
                label:SizeToContents()
                local name = vgui.Create("DTextEntry", edit)
                name:SetPos(label:GetWide() + 20, 33)
                name:SetSize(370 - label:GetWide(), 20)
                name:SetText(nams)
                name:SetAllowNonAsciiCharacters(true)
                local shared

                if (i == 2) then
                    shared = vgui.Create("DCheckBoxLabel", edit)
                    shared:SetPos(15, 60)
                    shared:SetText(SGLanguage.GetMessage("stargate_cfg_grp_shared"))
                    shared:SetToolTip(SGLanguage.GetMessage("stargate_cfg_grp_shared_desc"))
                    shared:SetValue(shar)
                    shared:SizeToContents()
                end

                local butt = vgui.Create("DButton", edit)

                if (i == 2) then
                    butt:SetPos(130, 80)
                else
                    butt:SetPos(130, 60)
                end

                butt:SetText(SGLanguage.GetMessage("stargate_cfg_rest_save"))
                butt:SetSize(150, 25)

                butt.DoClick = function(self)
                    local nam = name:GetValue():Trim()

                    if (nam ~= "") then
                        if (i == 2 and shared:GetChecked()) then
                            nam = nam .. " !SHARED"
                        end

                        edit.line:SetColumnText(2, nam)

                        if (not CfgGroupFrame.CfgTable[grp_type]) then
                            CfgGroupFrame.CfgTable[grp_type] = {}
                        end

                        CfgGroupFrame.CfgTable[grp_type][val] = nam
                        edit:Remove()
                    else
                        surface.PlaySound("buttons/button2.wav")
                    end
                end
            end

            local RestDel = vgui.Create("DButton", CfgGroupFrame)
            RestDel:SetPos(0, y_pos + 150)
            RestDel:SetText(SGLanguage.GetMessage("stargate_cfg_rest_del"))
            RestDel:SetImage("icon16/table_delete.png")
            RestDel:SetSize(280, 25)

            RestDel.DoClick = function(self)
                if (lastLine and IsValid(lastLine) and lastLine.Remove) then
                    lastLine:Remove()
                end

                local lines = GroupList:GetSelected()

                for k, v in pairs(lines) do
                    CfgGroupFrame.CfgTable[grp_type][v:GetColumnText(1)] = nil
                    GroupList:RemoveLine(v:GetID())
                end
            end

            local RestAdd = vgui.Create("DButton", CfgGroupFrame)
            RestAdd:SetPos(287, y_pos + 150)
            RestAdd:SetText(SGLanguage.GetMessage("stargate_cfg_grp_add" .. grp_lang))
            RestAdd:SetImage("icon16/table_add.png")
            RestAdd:SetSize(280, 25)

            RestAdd.DoClick = function(self)
                if (lastLine and IsValid(lastLine) and lastLine.Remove) then
                    lastLine:Remove()
                end

                local edit = vgui.Create("DFrame", CfgGroupFrame)

                if (i == 2) then
                    edit:SetSize(400, 130)
                else
                    edit:SetSize(400, 110)
                end

                edit:SetPos(sizew / 2 - 200, sizeh / 2 - 130)
                edit:SetTitle(SGLanguage.GetMessage("stargate_cfg_grp_add" .. grp_lang))
                edit:RequestFocus()
                lastLine = edit
                local exs_tbl = {}

                for k, v in pairs(GroupList:GetLines()) do
                    exs_tbl[v:GetColumnText(1)] = true
                end

                local label = vgui.Create("DLabel", edit)
                label:SetPos(15, 30)
                label:SetText(SGLanguage.GetMessage("stargate_cfg_grp_add1" .. grp_lang))
                label:SizeToContents()
                local warn = vgui.Create("DLabel", edit)
                warn:SetPos(label:GetWide() + 60 + (i - 1) * 10, 30)
                warn:SetText("")
                warn:SizeToContents()
                warn:SetVisible(false)
                local text = vgui.Create("DTextEntry", edit)
                text:SetPos(label:GetWide() + 20, 28)

                if (i == 2) then
                    text:SetSize(40, 20)
                else
                    text:SetSize(30, 20)
                end

                text:SetToolTip(SGLanguage.GetMessage("stargate_cfg_grp_desc" .. grp_lang, string.Implode(", ", dgrp[i])))

                text.OnTextChanged = function(TextEntry)
                    local text = TextEntry:GetValue()
                    local pos = TextEntry:GetCaretPos()
                    local len = text:len()
                    local letters = text:upper():gsub("[^0-9A-Z@#]", ""):TrimExplode("") -- Upper, remove invalid chars and split!
                    local text = "" -- Wipe

                    for k, v in pairs(letters) do
                        if (not text:find(v)) then
                            text = text .. v
                        end
                    end

                    text = text:sub(1, 3)

                    if (i == 2) then
                        if (letters[1] == "#") then
                            text = ""
                        end

                        if (letters[2] == "#") then
                            text = text:sub(1, 1)
                        end
                    end

                    if (table.HasValue(dgrp[i], text) or exs_tbl[text]) then
                        text = text:sub(1, i)
                        surface.PlaySound("buttons/button2.wav")
                        warn:SetVisible(true)
                        warn:SetText(SGLanguage.GetMessage("stargate_cfg_grp_err"))
                        warn:SizeToContents()
                    else
                        warn:SetVisible(false)
                    end

                    TextEntry:SetText(text)
                    TextEntry:SetCaretPos(math.Clamp(pos - (len - #letters), 0, text:len())) -- Reset the caretpos!
                end

                local label = vgui.Create("DLabel", edit)
                label:SetPos(15, 55)
                label:SetText(SGLanguage.GetMessage("stargate_cfg_grp_add2" .. grp_lang))
                label:SizeToContents()
                local name = vgui.Create("DTextEntry", edit)
                name:SetPos(label:GetWide() + 20, 53)
                name:SetSize(370 - label:GetWide(), 20)
                name:SetAllowNonAsciiCharacters(true)
                local shared

                if (i == 2) then
                    shared = vgui.Create("DCheckBoxLabel", edit)
                    shared:SetPos(15, 80)
                    shared:SetText(SGLanguage.GetMessage("stargate_cfg_grp_shared"))
                    shared:SetToolTip(SGLanguage.GetMessage("stargate_cfg_grp_shared_desc"))
                    shared:SetValue(true)
                    shared:SizeToContents()
                end

                local butt = vgui.Create("DButton", edit)

                if (i == 2) then
                    butt:SetPos(130, 100)
                else
                    butt:SetPos(130, 80)
                end

                butt:SetText(SGLanguage.GetMessage("stargate_cfg_rest_add"))
                butt:SetSize(150, 25)

                butt.DoClick = function(self)
                    local val = text:GetValue():Trim()
                    local nam = name:GetValue():Trim()

                    if (val:len() == (i + 1) and nam ~= "") then
                        if (i == 2 and shared:GetChecked()) then
                            nam = nam .. " !SHARED"
                        end

                        GroupList:AddLine(val, nam)

                        if (not CfgGroupFrame.CfgTable[grp_type]) then
                            CfgGroupFrame.CfgTable[grp_type] = {}
                        end

                        CfgGroupFrame.CfgTable[grp_type][val] = nam
                        edit:Remove()
                    else
                        warn:SetVisible(true)
                        warn:SetText(SGLanguage.GetMessage("stargate_cfg_grp_err2"))
                        warn:SizeToContents()
                        surface.PlaySound("buttons/button2.wav")
                    end
                end
            end

            y_pos = 180
        end

        local cfgbutton = vgui.Create("DButton", CfgGroupFrame)
        cfgbutton:SetText(SGLanguage.GetMessage("stargate_cfg_grp_reload"))
        cfgbutton:SetImage("icon16/database_refresh.png")
        cfgbutton:SetPos(0, 360)
        cfgbutton:SetSize(280, 28)

        cfgbutton.DoClick = function(btn)
            net.Start("_sg_config")
            net.WriteUInt(7, 8)
            net.SendToServer()
            GAMEMODE:AddNotify(SGLanguage.GetMessage("stargate_cfg_grp_reloaded"), NOTIFY_GENERIC, 5)
            surface.PlaySound("buttons/button9.wav")
        end

        local cfgbutton = vgui.Create("DButton", CfgGroupFrame)
        cfgbutton:SetText(SGLanguage.GetMessage("stargate_cfg_grp_save"))
        cfgbutton:SetImage("icon16/disk.png")
        cfgbutton:SetPos(287, 360)
        cfgbutton:SetSize(280, 28)

        cfgbutton.DoClick = function(btn)
            for name, cfg in pairs(CfgGroupFrame.CfgTable) do
                net.Start("_sg_config")
                net.WriteUInt(1, 8)
                net.WriteString(name)
                net.WriteUInt(table.Count(cfg), 16)

                for k, v in pairs(cfg) do
                    net.WriteString(k)
                    net.WriteUInt(2, 8)
                    net.WriteString(v)
                end

                net.SendToServer()
            end

            net.Start("_sg_config")
            net.WriteUInt(6, 8)
            net.SendToServer()
            GAMEMODE:AddNotify(SGLanguage.GetMessage("stargate_cfg_grp_saved"), NOTIFY_GENERIC, 5)
            surface.PlaySound("buttons/button9.wav")
        end

        CapPanel.CfgGrpEditor = function(self, tbl)
            CfgGroupFrame.CfgTable = tbl

            for cat, cfg in pairs(tbl) do
                local RList = GroupLists[cat]
                RList:Clear()

                for k, v in pairs(cfg) do
                    RList:AddLine(k, v)
                end
            end
        end

        CfgPropertySheet.__SetActiveTab = PropertySheet.SetActiveTab

        CfgPropertySheet.SetActiveTab = function(self, active)
            if (not CfgPropertySheet.CFGSended and active:GetText() == SGLanguage.GetMessage("stargate_cfg_tab3")) then
                CfgPropertySheet.CFGSended = true
                net.Start("_sg_config")
                net.WriteUInt(5, 8)
                net.SendToServer()
            end

            CfgPropertySheet:__SetActiveTab(active)
        end

        CfgPropertySheet:AddSheet(SGLanguage.GetMessage("stargate_cfg_tab1"), CfgEditorFrame, "icon16/script_edit.png", false, false)
        CfgPropertySheet:AddSheet(SGLanguage.GetMessage("stargate_cfg_tab2"), CfgRestFrame, "icon16/server_edit.png", false, false)
        CfgPropertySheet:AddSheet(SGLanguage.GetMessage("stargate_cfg_tab3"), CfgGroupFrame, "icon16/world_edit.png", false, false)
        local BackupFrame = vgui.Create("DPanel")

        BackupFrame.Paint = function(self)
            -- Small frames
            local alpha = self:GetAlpha()
            local col = Color(44, 70, 110, alpha) -- AGP colours
            local col2 = Color(24, 32, 46, alpha)
            local bor = 9
            local diff = 2
            local l = self.AGPList   -- AGP: around the list, wherever it is
            local lx, ly = 10, 30
            local lw, lh = 567, 355
            if (IsValid(l)) then lx, ly = l:GetPos(); lw, lh = l:GetWide(), l:GetTall() end
            draw.RoundedBox(bor, lx - 5 - diff, 5 - diff, lw + 10 + 2 * diff, ly + lh - 5 + 2 * diff, col)
            draw.RoundedBox(bor, lx - 5, 5, lw + 10, ly + lh - 5, col2)
        end

        local laber = vgui.Create("DLabel", BackupFrame)
        laber:SetFont("AGPSettings")
        laber:SetPos(10, 10)
        laber:SetText(SGLanguage.GetMessage("stargate_cfg_backup_title"))
        laber:SetSize(567, 15)
        laber:SetContentAlignment(5)
        local CfgList = vgui.Create("DListView", BackupFrame)
        CfgList:SetMultiSelect(true)
        CfgList:SetPos(10, 30)
        CfgList:SetSize(567, 355)   -- (old window coordinates: stretched to the window below)
        BackupFrame.AGPList = CfgList
        CfgList:AddColumn(SGLanguage.GetMessage("stargate_cfg_backup_file"))

        CfgList.DoDoubleClick = function(self, line, data)
            local val = data:GetColumnText(1)
            CapPanel:OpenCfgView(val, SGLanguage.GetMessage("stargate_cfg_backup_loading"))
            net.Start("_sg_config")
            net.WriteUInt(11, 8)
            net.WriteUInt(2, 4)
            net.WriteString(val)
            net.SendToServer()
        end

        local cfgbutton = vgui.Create("DButton", BackupFrame)
        cfgbutton:SetText(SGLanguage.GetMessage("stargate_cfg_backup_delete"))
        cfgbutton:SetImage("icon16/drive_delete.png")
        cfgbutton:SetPos(10, 395)
        cfgbutton:SetSize(185, 28)

        cfgbutton.DoClick = function(btn)
            local rmf = {}
            local lines = CfgList:GetSelected()

            for k, v in pairs(lines) do
                rmf[v:GetColumnText(1)] = true
                CfgList.CfgTable[v:GetColumnText(1)] = nil
                CfgList:RemoveLine(v:GetID())
            end

            if (table.Count(rmf) > 0) then
                net.Start("_sg_config")
                net.WriteUInt(11, 8)
                net.WriteUInt(1, 4)
                net.WriteTable(rmf)
                net.SendToServer()
            end
        end

        local cfgbutton = vgui.Create("DButton", BackupFrame)
        cfgbutton:SetText(SGLanguage.GetMessage("stargate_cfg_backup_view"))
        cfgbutton:SetImage("icon16/drive_magnify.png")
        cfgbutton:SetPos(201, 395)
        cfgbutton:SetSize(185, 28)

        cfgbutton.DoClick = function(btn)
            local lines = CfgList:GetSelected()

            for k, v in pairs(lines) do
                CfgList:DoDoubleClick(k, v)
                break
            end
        end

        local cfgbutton = vgui.Create("DButton", BackupFrame)
        cfgbutton:SetText(SGLanguage.GetMessage("stargate_cfg_backup_load"))
        cfgbutton:SetImage("icon16/drive_go.png")
        cfgbutton:SetPos(392, 395)
        cfgbutton:SetSize(185, 28)
        local lastWarn

        cfgbutton.DoClick = function(btn)
            if (lastWarn and IsValid(lastWarn) and lastWarn.Remove) then
                lastWarn:Remove()
            end

            local lines = CfgList:GetSelected()
            local fil = ""

            for k, v in pairs(lines) do
                fil = v:GetColumnText(1)
                break
            end

            if (fil == "") then return end
            local edit = vgui.Create("DFrame", BackupFrame)
            edit:SetSize(400, 120)
            edit:Center()
            edit:SetTitle(SGLanguage.GetMessage("stargate_cfg_backup_con"))
            edit:RequestFocus()
            lastWarn = edit
            local label = vgui.Create("DLabel", edit)
            label:SetPos(35, 35)
            label:SetText(SGLanguage.GetMessage("stargate_cfg_backup_desc_con", fil))
            label:SizeToContents()
            local img = vgui.Create("DImage", edit)
            img:SetPos(10, 47)
            img:SetImage("icon16/error.png")
            img:SetSize(16, 16)
            local butt = vgui.Create("DButton", edit)
            butt:SetPos(40, 85)
            butt:SetText(SGLanguage.GetMessage("stargate_cfg_backup_cancel"))
            butt:SetSize(150, 25)

            butt.DoClick = function(self)
                edit:Remove()
            end

            local butt = vgui.Create("DButton", edit)
            butt:SetPos(210, 85)
            butt:SetText(SGLanguage.GetMessage("stargate_cfg_backup_ok"))
            butt:SetSize(150, 25)

            butt.DoClick = function(self)
                net.Start("_sg_config")
                net.WriteUInt(11, 8)
                net.WriteUInt(3, 4)
                net.WriteString(fil)
                net.SendToServer()
                GAMEMODE:AddNotify(SGLanguage.GetMessage("stargate_cfg_backup_loaded"), NOTIFY_GENERIC, 5)
                surface.PlaySound("buttons/button9.wav")
                edit:Remove()
                CapPanel.CFGSended = false
                net.Start("_sg_config")
                net.WriteUInt(5, 8)
                net.SendToServer()
            end

            surface.PlaySound("buttons/button2.wav")
        end

        CapPanel.CfgList = function(self, tbl)
            CfgList.CfgTable = tbl
            CfgList:Clear()

            for k, v in pairs(tbl) do
                CfgList:AddLine(k)
            end

            CfgList:SortByColumn(1)
        end

        CapPanel.OpenCfgView = function(self, name, data)
            if (CapPanel.lastCfgView and IsValid(CapPanel.lastCfgView) and CapPanel.lastCfgView.Remove) then
                CapPanel.lastCfgView:Remove()
            end

            local edit = vgui.Create("DFrame", BackupFrame)
            edit:SetSize(550, 350)
            edit:SetTitle(name)
            edit:Center()
            edit:RequestFocus()
            CapPanel.lastCfgView = edit
            local label = vgui.Create("DTextEntry", edit)
            label:SetPos(10, 35)
            label:SetText(data)
            label.Text = data
            label:SizeToContents()
            label:Dock(FILL)
            label:SetEditable(true)
            label:SetMultiline(true)
            label:SetVerticalScrollbarEnabled(true)
            edit.TxtField = label
        end

        PropertySheet.__SetActiveTab = PropertySheet.SetActiveTab

        PropertySheet.SetActiveTab = function(self, active)
            if (not CapPanel.CFGSended and active:GetText() == SGLanguage.GetMessage("stargate_menu_t4")) then
                CapPanel.CFGSended = true
                net.Start("_sg_config")
                net.WriteUInt(0, 8)
                net.SendToServer()
            end

            if (not CapPanel.CFGBackupSended and active:GetText() == SGLanguage.GetMessage("stargate_menu_t6")) then
                net.Start("_sg_config")
                net.WriteUInt(11, 8)
                net.WriteUInt(0, 4)
                net.SendToServer()
            end

            PropertySheet:__SetActiveTab(active)
        end

        -- AGP: the tabs after the first were laid out by hand for the old 600 x 460 window and left the right side
        -- and the bottom of the bigger window empty. Each keeps its layout in those old coordinates and is stretched
        -- to the window: x and widths with the width; the panels in `grow` (rows of them) take the extra height
        -- and everything below a row moves down (the button rows end at the bottom edge); the controls in the scroll
        -- lists of `inner` widen with their list.
        local function relayout(frame, dw, dh, grow, inner)
            local base = frame.PerformLayout
            frame.PerformLayout = function(self, w, h)
                if (base) then base(self, w, h) end
                if (w < 100 or h < 100) then return end
                local kids = {}
                for _, c in ipairs(self:GetChildren()) do
                    if (c.ClassName ~= "DFrame") then   -- (the pop-up questions place themselves)
                        if (not c.AGPOrig) then local x, y = c:GetPos(); c.AGPOrig = { x, y, c:GetWide(), c:GetTall() } end
                        kids[#kids + 1] = c
                    end
                end
                local rows, isGrow = {}, {}
                for _, row in ipairs(grow or {}) do
                    local r = {}
                    for _, g in ipairs(row) do
                        if (isfunction(g)) then g = g() end
                        if (IsValid(g) and g.AGPOrig) then r[#r + 1] = g; isGrow[g] = true end
                    end
                    if (#r > 0) then rows[#rows + 1] = r[1].AGPOrig end
                end
                local share = (#rows > 0) and math.floor(math.max(0, h - dh) / #rows) or 0
                local fx = w / dw
                for _, c in ipairs(kids) do
                    local o, shift = c.AGPOrig, 0
                    for _, g in ipairs(rows) do if (o[2] >= g[2] + g[4] - 2) then shift = shift + share end end
                    c:SetPos(math.floor(o[1] * fx), o[2] + shift)
                    if (c.ClassName ~= "DImage") then c:SetSize(math.floor(o[3] * fx), o[4] + (isGrow[c] and share or 0)) end
                    local sub = c:GetChildren()   -- a title strip: its one label stays centred
                    if (c.ClassName == "DPanel" and #sub == 1 and sub[1].ClassName == "DLabel") then sub[1]:Center() end
                end
                for _, sc in ipairs(inner or {}) do
                    if (IsValid(sc) and sc.AGPOrig and sc.GetCanvas and IsValid(sc:GetCanvas())) then
                        local fi = (sc:GetWide() - 15) / math.max(1, sc.AGPOrig[3] - 15)
                        for _, c in ipairs(sc:GetCanvas():GetChildren()) do
                            if (not c.AGPOrig) then local x, y = c:GetPos(); c.AGPOrig = { x, y, c:GetWide(), c:GetTall() } end
                            c:SetPos(math.floor(c.AGPOrig[1] * fi), c.AGPOrig[2])
                            if (c.ClassName ~= "DImage") then c:SetWide(math.floor(c.AGPOrig[3] * fi)) end   -- (icons keep their size)
                            local sub = c:GetChildren()
                            if (c.ClassName == "DPanel" and #sub == 1 and sub[1].ClassName == "DLabel") then sub[1]:Center() end
                        end
                    end
                end
            end
        end
        relayout(CapConvarFrame, 585, 428, { CapConvarFrame.AGPScroll }, CapConvarFrame.AGPScroll)
        relayout(AdminFrame, 587, 428)
        relayout(BackupFrame, 587, 428, { { BackupFrame.AGPList } })
        relayout(CfgEditorFrame, 567, 390, { { function() return CfgEditorFrame.DProperties end } })
        relayout(CfgRestFrame, 567, 390, { { RestScrollBar } }, { RestScrollBar })
        relayout(CfgGroupFrame, 567, 390, { { function() return CfgGroupFrame.AGPLists and CfgGroupFrame.AGPLists[1] end }, { function() return CfgGroupFrame.AGPLists and CfgGroupFrame.AGPLists[2] end } })
        PropertySheet:AddSheet(SGLanguage.GetMessage("stargate_menu_t1"), GroupConvarFrame, "gui/agp_logo.png", false, false)
        PropertySheet:AddSheet(SGLanguage.GetMessage("stargate_menu_t2"), CapConvarFrame, "icon16/server.png", false, false)
        PropertySheet:AddSheet(SGLanguage.GetMessage("stargate_menu_t4"), CfgFrame, "icon16/wrench.png", false, false)
        PropertySheet:AddSheet(SGLanguage.GetMessage("stargate_menu_t5"), AdminFrame, "icon16/shield.png", false, false)
        PropertySheet:AddSheet(SGLanguage.GetMessage("stargate_menu_t6"), BackupFrame, "icon16/drive_disk.png", false, false)
    end

    concommand.Add("stargate_settings", SG_Settings_Open)

    net.Receive("_sg_convars", function(len)
        local mode = net.ReadUInt(4)
        local count = net.ReadUInt(8)
        local ref = {}

        for i = 1, count do
            local name = net.ReadString()
            sg_convars[name] = net.ReadUInt(20)

            if (mode == 0) then
                sg_def_convars[name] = net.ReadUInt(20)
            else
                ref[name] = sg_convars[name]
            end
        end

        if (mode == 1) then
            if (CapPanel and CapPanel.LimitSliders) then
                for k, v in pairs(ref) do
                    local slider = CapPanel.LimitSliders[k]
                    slider.NoSend = true
                    slider:SetValue(v)
                    slider.NoSend = false
                end
            end
        else
            SG_Settings_OpenNet()
        end
    end)

    local CFGEditor = {}

    net.Receive("_sg_config", function(len)
        local typ = net.ReadUInt(8)

        if (typ == 0) then
            CFGEditor = {}
        elseif (typ == 1) then
            -- due to bug with floats in writetable i must use this until it will be fixed
            local cat = net.ReadString()
            CFGEditor[cat] = {}
            local count = net.ReadUInt(16)

            for i = 1, count do
                local name = net.ReadString()
                local typ2 = net.ReadUInt(8)

                if (typ2 == 0) then
                    CFGEditor[cat][name] = net.ReadDouble()
                elseif (typ2 == 1) then
                    CFGEditor[cat][name] = util.tobool(net.ReadBit())
                else
                    CFGEditor[cat][name] = net.ReadString()
                end
            end
        elseif (typ == 2) then
            if (CapPanel and CapPanel.CfgEditor) then
                CapPanel:CfgEditor(CFGEditor)
            end
        elseif (typ == 3) then
            if (CapPanel and CapPanel.CfgGrpEditor) then
                CapPanel:CfgGrpEditor(CFGEditor)
            end
        elseif (typ == 4) then
            CFGEditor = {}
            CFGEditor["stargate_custom_groups"] = {}
            CFGEditor["stargate_custom_types"] = {}
        elseif (typ == 5) then
            if (CapPanel and CapPanel.CfgList) then
                local action = net.ReadUInt(4)

                if (action == 1) then
                    if (CapPanel.lastCfgView and IsValid(CapPanel.lastCfgView)) then
                        local str = net.ReadString()

                        if (str[1] == "#") then
                            str = "#" .. str -- special fix
                        end

                        CapPanel.lastCfgView.TxtField:SetText(str)

                        CapPanel.lastCfgView.TxtField.OnTextChanged = function(self)
                            self:SetText(str)

                            return
                        end
                    end
                else
                    CapPanel:CfgList(net.ReadTable())
                end
            end
        end
    end)
end