-- chunkname: @/assets/modules/game_creature/const.klua

local p_topMenu = modules.game_topmenu.getTopMenu()
local p_pokemonPanel = modules.game_pokemon.getPokemonPanel()
local p_conditionBar = modules.game_actionbar.getConditionBar()
local p_mapPanel = g_game.getMapPanel()
local p_questlog = modules.game_questlog.getQuestlogTrackerPanel()
local p_leftPanel = g_gameRootPanel:getChildById("gameLeftPanel")
local p_rightPanel = g_gameRootPanel:getChildById("gameRightPanel")

HealthColorByPercent = {
	{
		percent = 92,
		color = "#599d54"
	},
	{
		percent = 60,
		color = "#8aba87"
	},
	{
		percent = 30,
		color = "#d7e371"
	},
	{
		percent = 15,
		color = "#f08a77"
	},
	{
		percent = 7,
		color = "#ea583e"
	},
	{
		color = "#e51e1e"
	}
}
RemoveBarDelays = {
	Default = 10000,
	CreatureDied = 2000
}
POKEMON_BARS_FONT_SIZE = math.clamp(math.round(dpunittopixels("0.8em")), 11, math.round(dpunittopixels("13sp")))
InterfacePosition = {
	TopRight = 4,
	TopLeft = 3,
	Bottom = 2,
	Top = 1,
	Hide = 7,
	BottomRight = 6,
	BottomLeft = 5
}
PokemonPanelConst = {
	topLeft = InterfacePosition.TopLeft,
	bottomLeft = InterfacePosition.BottomLeft,
	topRight = InterfacePosition.TopRight,
	bottomRight = InterfacePosition.BottomRight
}
InterfaceAnchors = {
	[InterfacePosition.Top] = {
		[AnchorEdge.Top] = {
			default = {
				widget = p_topMenu:getId(),
				anchorsIn = AnchorEdge.Bottom
			}
		},
		[AnchorEdge.HorizontalCenter] = {
			default = {
				widget = "parent",
				anchorsIn = AnchorEdge.HorizontalCenter
			}
		}
	},
	[InterfacePosition.Bottom] = {
		[AnchorEdge.Bottom] = {
			default = {
				widget = p_conditionBar:getId(),
				anchorsIn = AnchorEdge.Top
			},
			legacy = {
				widget = p_mapPanel:getId(),
				anchorsIn = AnchorEdge.Bottom
			}
		},
		[AnchorEdge.HorizontalCenter] = {
			default = {
				widget = "parent",
				anchorsIn = AnchorEdge.HorizontalCenter
			}
		}
	},
	[InterfacePosition.TopLeft] = {
		[AnchorEdge.Top] = {
			default = {
				widget = "parent",
				anchorsIn = AnchorEdge.Top
			},
			pokemonPanel = {
				widget = p_pokemonPanel:getId(),
				anchorsIn = AnchorEdge.Bottom
			}
		},
		[AnchorEdge.Left] = {
			default = {
				widget = p_leftPanel:getId(),
				anchorsIn = AnchorEdge.Right
			}
		}
	},
	[InterfacePosition.TopRight] = {
		[AnchorEdge.Top] = {
			default = {
				widget = p_questlog:getId(),
				anchorsIn = AnchorEdge.Bottom
			}
		},
		[AnchorEdge.Right] = {
			default = {
				widget = p_rightPanel:getId(),
				anchorsIn = AnchorEdge.Left
			},
			pokemonPanel = {
				widget = p_pokemonPanel:getId(),
				anchorsIn = AnchorEdge.Left
			}
		}
	},
	[InterfacePosition.BottomLeft] = {
		[AnchorEdge.Bottom] = {
			default = {
				widget = "parent",
				anchorsIn = AnchorEdge.Bottom
			},
			pokemonPanel = {
				widget = p_pokemonPanel:getId(),
				anchorsIn = AnchorEdge.Top
			},
			legacy = {
				widget = p_mapPanel:getId(),
				anchorsIn = AnchorEdge.Bottom
			}
		},
		[AnchorEdge.Left] = {
			default = {
				widget = p_leftPanel:getId(),
				anchorsIn = AnchorEdge.Right
			}
		}
	},
	[InterfacePosition.BottomRight] = {
		[AnchorEdge.Bottom] = {
			default = {
				widget = p_conditionBar:getId(),
				anchorsIn = AnchorEdge.Top
			},
			pokemonPanel = {
				widget = p_pokemonPanel:getId(),
				anchorsIn = AnchorEdge.Top
			},
			legacy = {
				widget = p_mapPanel:getId(),
				anchorsIn = AnchorEdge.Bottom
			}
		},
		[AnchorEdge.Right] = {
			default = {
				widget = p_rightPanel:getId(),
				anchorsIn = AnchorEdge.Left
			}
		}
	}
}
InterfaceMargins = {
	[InterfacePosition.Bottom] = {
		marginBottom = "50sp"
	}
}
e_settings = {
	{
		key = "health-bar-position",
		type = "combobox",
		text = tr("Boss health bar position"),
		default = InterfacePosition.Default,
		values = {
			{
				text = tr("Top"),
				data = InterfacePosition.Top
			},
			{
				text = tr("Bottom"),
				data = InterfacePosition.Bottom
			},
			{
				text = tr("Top Left"),
				data = InterfacePosition.TopLeft
			},
			{
				text = tr("Top Right"),
				data = InterfacePosition.TopRight
			},
			{
				text = tr("Bottom Left"),
				data = InterfacePosition.BottomLeft
			},
			{
				text = tr("Bottom Right"),
				data = InterfacePosition.BottomRight
			},
			{
				text = tr("Hide"),
				data = InterfacePosition.Hide
			}
		},
		callback = function(v)
			changeHealthBarPosition(v)
		end
	}
}
