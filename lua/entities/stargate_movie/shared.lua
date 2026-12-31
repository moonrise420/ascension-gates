ENT.Type = "anim"
ENT.Base = "stargate_base"
ENT.PrintName = "Stargate (Movie)"
ENT.Author = "aVoN, Madman07, Llapp, Rafael De Jongh, AlexALX"
ENT.Category = "Ascension Gates: Gates and Rings"

list.Set("CAP.Entity", ENT.PrintName, ENT);
ENT.WireDebugName = "Stargate Movie"

ENT.IsNewSlowDial = true; // this gate use new slow dial (with chevron lock on symbol)

ENT.EventHorizonDataBak = {
	OpeningDelay = 0.8,
	OpenTime = 2.5,
	NNFix = 0,
	Kawoosh = "movie",
}

ENT.EventHorizonDataClassic = {
	OpeningDelay = 1.5,
	OpenTime = 2.2,
	NNFix = 1,
}

ENT.DialSlowDelay = 2.0
ENT.EventHorizonData = ENT.EventHorizonDataBak

ENT.StargateRingRotate = true
ENT.StargateHasSGCType = true
ENT.StargateTwoPoO = true
ENT.AGPPoOGlyphs = true -- AGP: the SG-1 ring, so the extra points of origin can be shown (stargate_base/init.lua)
ENT.IsStargateMovieType = true

function ENT:GetRingAng()
	if not IsValid(self.EntRing) then self.EntRing=self:GetNWEntity("EntRing") if not IsValid(self.EntRing) then return end end   -- Use this trick beacause NWVars hooks not works yet...
	local angle = tonumber(math.NormalizeAngle(self.EntRing:GetLocalAngles().r));
	return (angle<0) and angle+360 or angle
end

properties.Add( "Stargate.MChevL.On",
{
	MenuLabel	=	SGLanguage.GetMessage("stargate_c_tool_16"), AGPLabel = "stargate_c_tool_16",
	Order		=	-145,
	MenuIcon	=	"icon16/plugin_disabled.png",

	Filter		=	function( self, ent, ply )
						if ( !IsValid( ent ) || !IsValid( ply ) || !ent.IsStargate || ent.IsStargateMovieType ~= true|| ent:GetNWBool("GateSpawnerProtected",false) || ent:GetNWBool("ActMChevL",false)) then return false end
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

						ent:TriggerInput("Chevron Light",1);
					end

});

properties.Add( "Stargate.MChevL.Off",
{
	MenuLabel	=	SGLanguage.GetMessage("stargate_c_tool_16d"), AGPLabel = "stargate_c_tool_16d",
	Order		=	-145,
	MenuIcon	=	"icon16/plugin.png",

	Filter		=	function( self, ent, ply )
						if ( !IsValid( ent ) || !IsValid( ply ) || !ent.IsStargate || ent.IsStargateMovieType ~= true || ent:GetNWBool("GateSpawnerProtected",false) || !ent:GetNWBool("ActMChevL",false)) then return false end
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

						ent:TriggerInput("Chevron Light",0);
					end

});

-- AGP: the film's symbols on the ring (Giza; Abydos when the point of origin is Abydos), a player's wish
properties.Add( "Stargate.AGPFilm.On",
{
	MenuLabel	=	SGLanguage.GetMessage("stargate_c_tool_agp_film"), AGPLabel = "stargate_c_tool_agp_film",
	Order		=	-143,
	MenuIcon	=	"icon16/plugin_disabled.png",

	Filter		=	function( self, ent, ply )
						if ( !IsValid( ent ) || !IsValid( ply ) || !ent.IsStargate || ent.IsStargateMovieType ~= true || ent:GetNWBool("GateSpawnerProtected",false) || ent:GetNWBool("AGP_FilmGlyphs",false)) then return false end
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
						ent:TriggerInput("Film Symbols",1);
					end
});

properties.Add( "Stargate.AGPFilm.Off",
{
	MenuLabel	=	SGLanguage.GetMessage("stargate_c_tool_agp_filmd"), AGPLabel = "stargate_c_tool_agp_filmd",
	Order		=	-143,
	MenuIcon	=	"icon16/plugin.png",

	Filter		=	function( self, ent, ply )
						if ( !IsValid( ent ) || !IsValid( ply ) || !ent.IsStargate || ent.IsStargateMovieType ~= true || ent:GetNWBool("GateSpawnerProtected",false) || !ent:GetNWBool("AGP_FilmGlyphs",false) || ent:GetNWBool("AGPConceptGate",false)) then return false end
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
						ent:TriggerInput("Film Symbols",0);
					end
});

properties.Add( "Stargate.MCl.On",
{
	MenuLabel	=	SGLanguage.GetMessage("stargate_c_tool_15"), AGPLabel = "stargate_c_tool_15",
	Order		=	-144,
	MenuIcon	=	"icon16/plugin_disabled.png",

	Filter		=	function( self, ent, ply )
						if ( !IsValid( ent ) || !IsValid( ply ) || !ent.IsStargate || ent.IsStargateMovieType ~= true || ent:GetNWBool("GateSpawnerProtected",false) || ent:GetNWBool("ActMCl",false)) then return false end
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

						ent:TriggerInput("Classic Mode",1);
					end

});

properties.Add( "Stargate.MCl.Off",
{
	MenuLabel	=	SGLanguage.GetMessage("stargate_c_tool_15d"), AGPLabel = "stargate_c_tool_15d",
	Order		=	-144,
	MenuIcon	=	"icon16/plugin.png",

	Filter		=	function( self, ent, ply )
                        local vg = {"stargate_movie","stargate_sg1","stargate_infinity"}
						if ( !IsValid( ent ) || !IsValid( ply ) || !ent.IsStargate || ent.IsStargateMovieType ~= true || ent:GetNWBool("GateSpawnerProtected",false) || !ent:GetNWBool("ActMCl",false)) then return false end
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

						ent:TriggerInput("Classic Mode",0);
					end

});