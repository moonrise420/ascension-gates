ENT.Type = "anim";
ENT.Base = "stargate_base";
ENT.PrintName = "Stargate (Atlantis)";
ENT.Author = "aVoN, Madman07, Llapp, Rafael De Jongh, AlexALX";
ENT.Category = "Ascension Gates: Gates and Rings"

list.Set("CAP.Entity", ENT.PrintName, ENT);
ENT.WireDebugName = "Stargate Atlantis"

ENT.EventHorizonData = {
	OpeningDelay = 0.9,
	OpenTime = 2.2,
	NNFix = 0,
	Type = "new_sga",
}

StarGate.RegisterEventHorizon("new_sga",{
	ID=6,
	Name="SGA ",
	Material="enhanced_textures/enhanced_atlantis_horizon.vmt",
	UnstableMaterial="enhanced_textures/enhanced_shock.vmt",
	LightColor={
		r = Vector(20,40),
		g = Vector(60,80),
		b = Vector(150,230),
		sync = false, -- sync random (for white), will be used only first value from this table (r)
	},
	Color=Color(255,255,255),
})

-- AGP: our own HD version of the "SGA" horizon, an extra type to choose: generated to the measured colours and glints of
-- the current one, sharper up close; texture built by a build script
StarGate.RegisterEventHorizon("sga_hd",{
	ID=10,
	Name=(SGLanguage and SGLanguage.ValidMessage and SGLanguage.ValidMessage("stargate_c_tool_21_sga_hd")) and SGLanguage.GetMessage("stargate_c_tool_21_sga_hd") or "SGA HD",
	Material="agp/horizon/sga_hd.vmt",
	UnstableMaterial="enhanced_textures/enhanced_shock.vmt",
	LightColor={
		r = Vector(20,40),
		g = Vector(60,80),
		b = Vector(150,230),
		sync = false, -- sync random (for white), will be used only first value from this table (r)
	},
	Color=Color(255,255,255),
})

-- the classic Atlantis event horizon (ID 4 was free): the series' horizon (MGM). Selectable as an extra horizon type
-- and used by stargate_alteran (EventHorizonData.Type = "atlantis").
StarGate.RegisterEventHorizon("atlantis",{
	ID=4,
	Name=(SGLanguage and SGLanguage.ValidMessage and SGLanguage.ValidMessage("stargate_c_tool_21_atl")) and SGLanguage.GetMessage("stargate_c_tool_21_atl") or "Atlantis (classic)",
	Material="sgorlin/effect_01.vmt",
	UnstableMaterial="sgorlin/effect_shock.vmt",
	LightColor={
		r = Vector(20,40),
		g = Vector(60,80),
		b = Vector(150,230),
		sync = false, -- sync random (for white), will be used only first value from this table (r)
	},
	Color=Color(255,255,255),
})

-- AGP: our own HD version of the classic Atlantis horizon (same script, type atlantis_hd)
StarGate.RegisterEventHorizon("atlantis_hd",{
	ID=11,
	Name=(SGLanguage and SGLanguage.ValidMessage and SGLanguage.ValidMessage("stargate_c_tool_21_atlantis_hd")) and SGLanguage.GetMessage("stargate_c_tool_21_atlantis_hd") or "Atlantis (classic) HD",
	Material="agp/horizon/atlantis_hd.vmt",
	UnstableMaterial="sgorlin/effect_shock.vmt",
	LightColor={
		r = Vector(20,40),
		g = Vector(60,80),
		b = Vector(150,230),
		sync = false, -- sync random (for white), will be used only first value from this table (r)
	},
	Color=Color(255,255,255),
})

-- this names should be unique for each option!
-- if you using this code as base for another gate please change this names to new one!
-- also you need to change class name in this checks
properties.Add( "Stargate.Atl.RingLight.On",
{
	MenuLabel	=	SGLanguage.GetMessage("stargate_c_tool_08"), AGPLabel = "stargate_c_tool_08",
	Order		=	-120,
	MenuIcon	=	"icon16/plugin_disabled.png",

	Filter		=	function( self, ent, ply )
						if ( !IsValid( ent ) || !IsValid( ply ) || !ent.IsStargate || ent:GetClass()!="stargate_atlantis" || ent:GetNWBool("GateSpawnerProtected",false) || ent:GetNWBool("ActRingL",false)) then return false end
						if ( !gamemode.Call( "CanProperty", ply, "stargatemodify", ent ) ) then return false end
						return true

					end,

	Action		=	function( self, ent )

						self:MsgStart()
							net.WriteEntity( ent )
						self:MsgEnd()

					end,

	Receive		=	function( self, length, player )

						local ent = net.ReadEntity()
						if ( !self:Filter( ent, player ) ) then return false end

						ent:TriggerInput("Turn on ring light",2);
					end

});

properties.Add( "Stargate.Atl.RingLight.Off",
{
	MenuLabel	=	SGLanguage.GetMessage("stargate_c_tool_08d"), AGPLabel = "stargate_c_tool_08d",
	Order		=	-120,
	MenuIcon	=	"icon16/plugin.png",

	Filter		=	function( self, ent, ply )

						if ( !IsValid( ent ) || !IsValid( ply ) || !ent.IsStargate || ent:GetClass()!="stargate_atlantis" || ent:GetNWBool("GateSpawnerProtected",false) || !ent:GetNWBool("ActRingL",false)) then return false end
						if ( !gamemode.Call( "CanProperty", ply, "stargatemodify", ent ) ) then return false end
						return true

					end,

	Action		=	function( self, ent )

						self:MsgStart()
							net.WriteEntity( ent )
						self:MsgEnd()

					end,

	Receive		=	function( self, length, player )

						local ent = net.ReadEntity()
						if ( !self:Filter( ent, player ) ) then return false end

						ent:TriggerInput("Turn on ring light",0);
					end

});

properties.Add( "Stargate.Atl.AtlType.On",
{
	MenuLabel	=	SGLanguage.GetMessage("stargate_c_tool_19"), AGPLabel = "stargate_c_tool_19",
	Order		=	-125,
	MenuIcon	=	"icon16/plugin_disabled.png",

	Filter		=	function( self, ent, ply )
						if ( !IsValid( ent ) || !IsValid( ply ) || !ent.IsStargate || ent:GetClass()!="stargate_atlantis" || ent:GetNWBool("GateSpawnerProtected",false) || ent:GetNWBool("AtlType",false)) then return false end
						if ( !gamemode.Call( "CanProperty", ply, "stargatemodify", ent ) ) then return false end
						return true

					end,

	Action		=	function( self, ent )

						self:MsgStart()
							net.WriteEntity( ent )
						self:MsgEnd()

					end,

	Receive		=	function( self, length, player )

						local ent = net.ReadEntity()
						if ( !self:Filter( ent, player ) ) then return false end

						ent:TriggerInput("Atlantis Type",1);
					end

});

properties.Add( "Stargate.Atl.AtlType.Off",
{
	MenuLabel	=	SGLanguage.GetMessage("stargate_c_tool_19d"), AGPLabel = "stargate_c_tool_19d",
	Order		=	-125,
	MenuIcon	=	"icon16/plugin.png",

	Filter		=	function( self, ent, ply )

						if ( !IsValid( ent ) || !IsValid( ply ) || !ent.IsStargate || ent:GetClass()!="stargate_atlantis" || ent:GetNWBool("GateSpawnerProtected",false) || !ent:GetNWBool("AtlType",false)) then return false end
						if ( !gamemode.Call( "CanProperty", ply, "stargatemodify", ent ) ) then return false end
						return true

					end,

	Action		=	function( self, ent )

						self:MsgStart()
							net.WriteEntity( ent )
						self:MsgEnd()

					end,

	Receive		=	function( self, length, player )

						local ent = net.ReadEntity()
						if ( !self:Filter( ent, player ) ) then return false end

						ent:TriggerInput("Atlantis Type",0);
					end

});

-- AGP: own name again (CAP's): as "Stargate.Atl.AtlType.On/Off" these two replaced the Atlantis Type entries above
properties.Add( "Stargate.Atl.AltSlowDial.On",
{
	MenuLabel	=	SGLanguage.GetMessage("stargate_c_tool_22"), AGPLabel = "stargate_c_tool_22",
	Order		=	-130,
	MenuIcon	=	"icon16/plugin_disabled.png",

	Filter		=	function( self, ent, ply )

						if ( !IsValid( ent ) || !IsValid( ply ) || !ent.IsStargate || ent:GetClass()!="stargate_atlantis" || ent:GetNWBool("GateSpawnerProtected",false) || ent:GetNWBool("FasterDial",false)) then return false end
						if ( !gamemode.Call( "CanProperty", ply, "stargatemodify", ent ) ) then return false end
						return true

					end,

	Action		=	function( self, ent )

						self:MsgStart()
							net.WriteEntity( ent )
						self:MsgEnd()

					end,

	Receive		=	function( self, length, player )

						local ent = net.ReadEntity()
						if ( !self:Filter( ent, player ) ) then return false end

						ent:TriggerInput("Alternative Slow Dial",1);
					end

});

properties.Add( "Stargate.Atl.AltSlowDial.Off", -- AGP: own name (see above)
{
	MenuLabel	=	SGLanguage.GetMessage("stargate_c_tool_22d"), AGPLabel = "stargate_c_tool_22d",
	Order		=	-130,
	MenuIcon	=	"icon16/plugin.png",

	Filter		=	function( self, ent, ply )

						if ( !IsValid( ent ) || !IsValid( ply ) || !ent.IsStargate || ent:GetClass()!="stargate_atlantis" || ent:GetNWBool("GateSpawnerProtected",false) || !ent:GetNWBool("FasterDial",false)) then return false end
						if ( !gamemode.Call( "CanProperty", ply, "stargatemodify", ent ) ) then return false end
						return true

					end,

	Action		=	function( self, ent )

						self:MsgStart()
							net.WriteEntity( ent )
						self:MsgEnd()

					end,

	Receive		=	function( self, length, player )

						local ent = net.ReadEntity()
						if ( !self:Filter( ent, player ) ) then return false end

						ent:TriggerInput("Alternative Slow Dial",0);
					end

});

-- AGP: which symbols the ring shows (a player's wish)
properties.Add( "Stargate.Atl.AGPRingSymbols",
{
	MenuLabel	=	SGLanguage.GetMessage("stargate_c_tool_agp_ringsym"), AGPLabel = "stargate_c_tool_agp_ringsym",
	Order		=	-126,
	MenuIcon	=	"icon16/plugin_link.png",

	Filter		=	function( self, ent, ply )
						if ( !IsValid( ent ) || !IsValid( ply ) || !ent.IsStargate || ent:GetClass()!="stargate_atlantis" || ent:GetNWBool("GateSpawnerProtected",false)) then return false end
						if ( !gamemode.Call( "CanProperty", ply, "stargatemodify", ent ) ) then return false end
						return true
					end,

	MenuOpen	=	function( self, option, ent, tr )
						local submenu = option:AddSubMenu()
						local now = ent:GetNWInt("AGP_RingSym",0)
						for i=0,2 do
							local o = submenu:AddOption( SGLanguage.GetMessage("stargate_c_tool_agp_ringsym_"..i), function() self:SetSymbols( ent, i ) end )
							if ( now == i ) then o:SetChecked( true ) end
						end
					end,

	SetSymbols	=	function( self, ent, i )
						self:MsgStart()
							net.WriteEntity( ent )
							net.WriteUInt( i, 2 )
						self:MsgEnd()
					end,

	Action		=	function() end,

	Receive		=	function( self, length, player )
						local ent = net.ReadEntity()
						if ( !self:Filter( ent, player ) ) then return false end
						ent:TriggerInput("Ring Symbols",net.ReadUInt(2));
					end
});