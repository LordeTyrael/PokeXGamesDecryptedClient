-- chunkname: @/assets/modules/game_minimap/mapconfs.klua

CAMERA_UPDATE_LOCK_TIME = 3000
DZ_OFFSET_X = 49000
HOUSE_FLAG_MIN_LEVEL = 30
MAP_SAVE_INTERVAL = 3600
MAX_MEMBER_DISTANCE = 10000
MOVE_TRANSITION_TIME = 500
FLY_TILES = {
	415,
	1024
}
FLY_MIN_FLOORS_ABOVE_GROUND = 3
REGION_GROUND_FLOOR = {
	Kanto = 7,
	Nightmare = 5,
	Johto = 6
}
GameTimeClockIcons = {
	{
		from = 0,
		color = "white",
		icon = "@FontAwesome-flat-17sp-xf186",
		to = 360
	},
	{
		from = 360,
		color = "pallet-yellow-idle",
		icon = "@FontAwesome-flat-17sp-xe28f",
		to = 1080
	},
	{
		from = 1080,
		color = "white",
		icon = "@FontAwesome-flat-17sp-xf186",
		to = 1440
	}
}
e_settings = {
	{
		default = true,
		type = "checkbox",
		key = "showMinimapFlags",
		text = tr("Show flags and marks"),
		callback = function(v)
			e_minimapWidget:toggleFlags(v)
			e_minimapWidget:updateMarks(g_game.isOnline())
		end
	},
	{
		default = false,
		type = "checkbox",
		key = "showMinimapPosition",
		text = tr("Show coordinates"),
		callback = function(v)
			e_mapCoordinates:setVisible(v)
		end
	},
	{
		type = "checkbox",
		default = false,
		hiddenOnMobile = true,
		key = "showButtons",
		text = tr("Always show buttons"),
		callback = function(v)
			setLegacy(toboolean(v))
		end
	},
	{
		hiddenOnMobile = true,
		default = "default",
		type = "combobox",
		key = "minimapHouseFlagsDisplay",
		text = tr("Available houses display"),
		tooltip = tr("In which circumstance flags from available houses should be shown.\nBy default, they are only shown when you have a character in your account with enough level to buy one."),
		values = {
			{
				data = "disabled",
				text = tr("Disabled___houses")
			},
			{
				data = "default",
				text = tr("Default")
			},
			{
				data = "always",
				text = tr("Always enabled")
			}
		},
		callback = function(v)
			onHouseFlagsDisplayChange(v)
		end
	},
	{
		hiddenOnMobile = true,
		default = true,
		type = "checkbox",
		key = "showGameTime2",
		text = tr("Show game time"),
		callback = function(v)
			e_minimapTimeWidget:setVisible(v)
			e_mapCoordinates:setCustomState("ignoreGameTime", not v)
		end
	}
}
MapLocations = {
	Kanto = {
		{
			teleport = "pallet",
			text = "Pallet Town",
			pos = {
				x = 3710,
				z = 7,
				y = 3816
			}
		},
		{
			teleport = "viridian",
			text = "Viridian City",
			pos = {
				x = 3735,
				z = 7,
				y = 3717
			}
		},
		{
			teleport = "pewter",
			text = "Pewter City",
			pos = {
				x = 3702,
				z = 7,
				y = 3503
			}
		},
		{
			teleport = true,
			text = "Coliseum",
			pos = {
				x = 3575,
				z = 7,
				y = 3717
			}
		},
		{
			teleport = "cerulean",
			text = "Cerulean City",
			pos = {
				x = 4061,
				z = 7,
				y = 3491
			}
		},
		{
			teleport = "lavender",
			text = "Lavender Town",
			pos = {
				x = 4252,
				z = 7,
				y = 3652
			}
		},
		{
			teleport = "saffron",
			text = "Saffron City",
			pos = {
				x = 4090,
				z = 7,
				y = 3648
			}
		},
		{
			teleport = "vermilion",
			text = "Vermilion City",
			pos = {
				x = 4084,
				z = 7,
				y = 3793
			}
		},
		{
			teleport = "celadon",
			text = "Celadon City",
			pos = {
				x = 3965,
				z = 7,
				y = 3622
			}
		},
		{
			teleport = "cinnabar",
			text = "Cinnabar Island",
			pos = {
				x = 3715,
				z = 7,
				y = 3963
			}
		},
		{
			teleport = "fuchsia",
			text = "Fuchsia City",
			pos = {
				x = 4151,
				z = 7,
				y = 3950
			}
		},
		{
			text = "Viridian Forest",
			pos = {
				x = 3700,
				z = 7,
				y = 3625
			}
		},
		{
			text = "Mt. Moon",
			pos = {
				x = 3827,
				z = 7,
				y = 3478
			}
		},
		{
			text = "Cerulean Swamp",
			pos = {
				x = 3941,
				z = 7,
				y = 3523
			}
		},
		{
			text = "Bill's Lighthouse",
			pos = {
				x = 4086,
				z = 7,
				y = 3410
			}
		},
		{
			text = "Cubone's Lair",
			pos = {
				x = 4168,
				z = 7,
				y = 3449
			}
		},
		{
			text = "Power Plant",
			pos = {
				x = 4333,
				z = 7,
				y = 3532
			}
		},
		{
			text = "Rock Tunnel",
			pos = {
				x = 4260,
				z = 7,
				y = 3500
			}
		},
		{
			text = "Diving Spot",
			pos = {
				x = 4301,
				z = 7,
				y = 3779
			}
		},
		{
			text = "Safari Zone",
			pos = {
				x = 4044,
				z = 7,
				y = 3925
			}
		},
		{
			text = "Ranch",
			pos = {
				x = 4144,
				z = 7,
				y = 3871
			}
		},
		{
			text = "Tropical Island",
			pos = {
				x = 4395,
				z = 7,
				y = 3856
			}
		},
		{
			text = "Jungle Island",
			pos = {
				x = 3870,
				z = 7,
				y = 3801
			}
		},
		{
			text = "Green Island",
			pos = {
				x = 3815,
				z = 7,
				y = 3322
			}
		},
		{
			text = "Wildwind Island",
			pos = {
				x = 3999,
				z = 7,
				y = 3283
			}
		},
		{
			text = "Hurricane Island",
			pos = {
				x = 4136,
				z = 7,
				y = 3287
			}
		},
		{
			text = "Lightstorm Island",
			pos = {
				x = 4595,
				z = 7,
				y = 3299
			}
		},
		{
			text = "Charicific Valley",
			pos = {
				x = 3578,
				z = 7,
				y = 3200
			}
		},
		{
			text = "Lost Island",
			pos = {
				x = 4583,
				z = 7,
				y = 4013
			}
		},
		{
			text = "Desert Island",
			pos = {
				x = 4611,
				z = 7,
				y = 3708
			}
		},
		{
			text = "Seafoam Islands",
			pos = {
				x = 4017,
				z = 7,
				y = 4142
			}
		},
		{
			text = "Dark Light Island",
			pos = {
				x = 4684,
				z = 7,
				y = 3490
			}
		},
		{
			teleport = "christmas",
			text = "Christmas Island",
			pos = {
				x = 3985,
				z = 7,
				y = 4279
			}
		},
		{
			text = "Shell Island",
			pos = {
				x = 4314,
				z = 7,
				y = 3354
			}
		},
		{
			text = "New Island",
			pos = {
				x = 3509,
				z = 7,
				y = 4315
			}
		},
		{
			text = "Leaf Island",
			pos = {
				x = 3695,
				z = 7,
				y = 4236
			}
		}
	},
	["Orange Archipelago"] = {
		{
			teleport = "ascorbia",
			text = "Ascorbia Island",
			pos = {
				x = 4414,
				z = 7,
				y = 4373
			}
		},
		{
			teleport = "hamlin",
			text = "Hamlin Island",
			pos = {
				x = 3649,
				z = 7,
				y = 4515
			}
		},
		{
			teleport = "shamouti",
			text = "Shamouti Island",
			pos = {
				x = 3640,
				z = 7,
				y = 5027
			}
		},
		{
			teleport = "mandarin",
			text = "Mandarin Island",
			pos = {
				x = 3774,
				z = 7,
				y = 6147
			}
		},
		{
			teleport = "magma",
			text = "Magma Island",
			pos = {
				x = 3647,
				z = 7,
				y = 4724
			}
		},
		{
			teleport = "butwal",
			text = "Butwal Island",
			pos = {
				x = 4078,
				z = 7,
				y = 4529
			}
		},
		{
			teleport = "tarroco",
			text = "Tarroco Island",
			pos = {
				x = 3367,
				z = 7,
				y = 4663
			}
		},
		{
			teleport = "cleopatra",
			text = "Cleopatra Island",
			pos = {
				x = 4045,
				z = 7,
				y = 4837
			}
		},
		{
			teleport = "moro",
			text = "Moro Island",
			pos = {
				x = 4462,
				z = 7,
				y = 5605
			}
		},
		{
			teleport = "murcott",
			text = "Murcott Island",
			pos = {
				x = 4610,
				z = 7,
				y = 6119
			}
		},
		{
			teleport = "golden",
			text = "Golden Island",
			pos = {
				x = 4225,
				z = 7,
				y = 6263
			}
		},
		{
			teleport = "valencia",
			text = "Valencia Island",
			pos = {
				x = 3393,
				z = 7,
				y = 6124
			}
		},
		{
			teleport = "tangelo",
			text = "Tangelo Island",
			pos = {
				x = 3028,
				z = 7,
				y = 5930
			}
		},
		{
			text = "Rocket Hideout",
			pos = {
				x = 4405,
				z = 7,
				y = 4301
			}
		},
		{
			text = "Abandoned City",
			pos = {
				x = 3714,
				z = 7,
				y = 4453
			}
		},
		{
			text = "Abandoned City_2",
			pos = {
				x = 3540,
				z = 7,
				y = 4542
			}
		},
		{
			text = "Mysterious Shrine",
			pos = {
				x = 3660,
				z = 7,
				y = 5157
			}
		},
		{
			text = "Pinkan Island",
			pos = {
				x = 3204,
				z = 7,
				y = 5052
			}
		},
		{
			text = "Main Police Station",
			pos = {
				x = 3369,
				z = 7,
				y = 4608
			}
		},
		{
			text = "Lakeshore Island",
			pos = {
				x = 3372,
				z = 7,
				y = 4853
			}
		},
		{
			text = "Lightning Island",
			pos = {
				x = 3456,
				z = 7,
				y = 5485
			}
		},
		{
			text = "Ice Island",
			pos = {
				x = 3746,
				z = 7,
				y = 5465
			}
		},
		{
			text = "Fire Island",
			pos = {
				x = 4000,
				z = 7,
				y = 5339
			}
		},
		{
			text = "Seven Grapefruit Islands",
			pos = {
				x = 4450,
				z = 7,
				y = 5270
			}
		},
		{
			text = "Kabuto Fossil Island",
			pos = {
				x = 3409,
				z = 7,
				y = 5783
			}
		},
		{
			text = "Trovitopolis City",
			pos = {
				x = 3781,
				z = 7,
				y = 5956
			}
		},
		{
			text = "Old Village",
			pos = {
				x = 3750,
				z = 7,
				y = 6373
			}
		},
		{
			text = "Kinnow Islands",
			pos = {
				x = 4181,
				z = 7,
				y = 5836
			}
		},
		{
			text = "Fight Club",
			pos = {
				x = 3576,
				z = 7,
				y = 4927
			}
		},
		{
			text = "Excavation Site",
			pos = {
				x = 3460,
				z = 7,
				y = 5838
			}
		},
		{
			text = "Camping Site",
			pos = {
				x = 4026,
				z = 7,
				y = 4221
			}
		},
		{
			text = "Metal Ship",
			pos = {
				x = 4417,
				z = 7,
				y = 5729
			}
		},
		{
			teleport = "easter",
			text = "Easter Island",
			pos = {
				x = 4492,
				z = 7,
				y = 4155
			}
		},
		{
			text = "Dark Moon Island",
			pos = {
				x = 4153,
				z = 7,
				y = 4705
			}
		},
		{
			text = "Sphinx Island",
			pos = {
				x = 4068,
				z = 7,
				y = 5462
			}
		},
		{
			text = "Ghost Ship",
			pos = {
				x = 4660,
				z = 7,
				y = 5595
			}
		},
		{
			text = "Fairchild Island",
			pos = {
				x = 3774,
				z = 7,
				y = 5747
			}
		},
		{
			text = "Leek Island",
			pos = {
				x = 4128,
				z = 7,
				y = 6122
			}
		},
		{
			text = "Petalgroove Island",
			pos = {
				x = 4540,
				z = 7,
				y = 4639
			}
		}
	},
	Orre = {
		{
			teleport = "phenac",
			text = "Phenac City",
			pos = {
				x = 5482,
				z = 7,
				y = 5696
			}
		},
		{
			teleport = "agate",
			text = "Agate Village",
			pos = {
				x = 5487,
				z = 7,
				y = 5931
			}
		},
		{
			text = "Artificial Safari",
			pos = {
				x = 5829,
				z = 7,
				y = 5603
			}
		},
		{
			teleport = "embedded",
			text = "Embedded Tower",
			pos = {
				x = 5602,
				z = 7,
				y = 5773
			}
		},
		{
			text = "HQ Lab",
			pos = {
				x = 5398,
				z = 7,
				y = 5961
			}
		},
		{
			text = "Outskirt Stands",
			pos = {
				x = 5545,
				z = 7,
				y = 5608
			}
		},
		{
			teleport = "gateon",
			text = "Gateon Port",
			pos = {
				x = 5672,
				z = 7,
				y = 6083
			}
		}
	},
	Outland = {
		{
			teleport = true,
			text = "Outland North",
			pos = {
				x = 2709,
				z = 7,
				y = 2917
			}
		},
		{
			teleport = true,
			text = "Outland East",
			pos = {
				x = 2927,
				z = 7,
				y = 3050
			}
		},
		{
			teleport = true,
			text = "Outland South",
			pos = {
				x = 2713,
				z = 7,
				y = 3180
			}
		}
	},
	Nightmare = {
		{
			text = "Cerulean Resistance",
			pos = {
				x = 30637,
				z = 5,
				y = 20301
			}
		},
		{
			text = "Lavender Resistance",
			pos = {
				x = 30824,
				z = 5,
				y = 20464
			}
		},
		{
			text = "Fuchsia Resistance",
			pos = {
				x = 30691,
				z = 5,
				y = 20792
			}
		},
		{
			text = "Cinnabar Resistance",
			pos = {
				x = 30338,
				z = 5,
				y = 20721
			}
		},
		{
			text = "Pallet Resistance",
			pos = {
				x = 30285,
				z = 5,
				y = 20622
			}
		},
		{
			text = "Pewter Resistance",
			pos = {
				x = 30346,
				z = 5,
				y = 20344
			}
		},
		{
			text = "Cerulean Swamp_2",
			pos = {
				x = 30512,
				z = 5,
				y = 20316
			}
		},
		{
			text = "Fire Island_2",
			pos = {
				x = 30454,
				z = 5,
				y = 20620
			}
		},
		{
			text = "Frozen Lands",
			pos = {
				x = 30934,
				z = 5,
				y = 20373
			}
		},
		{
			text = "Dried Diving Spot",
			pos = {
				x = 30864,
				z = 5,
				y = 20621
			}
		},
		{
			text = "Tropical Island",
			pos = {
				x = 31088,
				z = 5,
				y = 20590
			}
		},
		{
			text = "Cosmic Island",
			pos = {
				x = 30898,
				z = 5,
				y = 20111
			}
		},
		{
			text = "Mt. Moon_2",
			pos = {
				x = 30406,
				z = 5,
				y = 20288
			}
		},
		{
			text = "Dragon Tunnel",
			pos = {
				x = 30843,
				z = 5,
				y = 20345
			}
		},
		{
			text = "Peaky Mountains",
			pos = {
				x = 30400,
				z = 5,
				y = 20428
			}
		},
		{
			text = "Sarkies' Fortress",
			pos = {
				x = 30260,
				z = 5,
				y = 20298
			}
		},
		{
			text = "Sarkies' Factory",
			pos = {
				x = 30032,
				z = 5,
				y = 20097
			}
		},
		{
			text = "Alakazam Lair",
			pos = {
				x = 30743,
				z = 5,
				y = 20245
			}
		},
		{
			text = "Power Plant_2",
			pos = {
				x = 30634,
				z = 5,
				y = 20606
			}
		},
		{
			text = "Seafoam Island",
			pos = {
				x = 30584,
				z = 5,
				y = 20906
			}
		},
		{
			text = "Cinnabar Island",
			pos = {
				x = 30286,
				z = 5,
				y = 20817
			}
		},
		{
			text = "Shadow Crypt",
			pos = {
				x = 30202,
				z = 5,
				y = 20547
			}
		},
		{
			text = "Fighting Dojo",
			pos = {
				x = 30753,
				z = 5,
				y = 20539
			}
		},
		{
			text = "Safari Zone_2",
			pos = {
				x = 30605,
				z = 5,
				y = 20735
			}
		},
		{
			text = "New Island_2",
			pos = {
				x = 30005,
				z = 5,
				y = 21117
			}
		},
		{
			text = "Wastelands",
			pos = {
				x = 30671,
				z = 5,
				y = 20369
			}
		},
		{
			text = "Dark Manor",
			pos = {
				x = 30223,
				z = 5,
				y = 20393
			}
		},
		{
			text = "Butterfree Island",
			pos = {
				x = 30452,
				z = 5,
				y = 20774
			}
		},
		{
			text = "Wildwind Island_2",
			pos = {
				x = 30521,
				z = 5,
				y = 20066
			}
		},
		{
			text = "Isolated Sands",
			pos = {
				x = 30436,
				z = 5,
				y = 20962
			}
		},
		{
			text = "Hurricane Island_2",
			pos = {
				x = 30685,
				z = 5,
				y = 20087
			}
		},
		{
			text = "Lightstorm Island_2",
			pos = {
				x = 31169,
				z = 5,
				y = 20037
			}
		},
		{
			text = "Lost Island_2",
			pos = {
				x = 31041,
				z = 5,
				y = 20739
			}
		},
		{
			text = "Green Island_2",
			pos = {
				x = 30370,
				z = 5,
				y = 20131
			}
		},
		{
			text = "Desert Island_2",
			pos = {
				x = 33269,
				z = 7,
				y = 27419
			}
		}
	},
	Johto = {
		{
			teleport = "new bark",
			text = "New Bark Town",
			pos = {
				x = 3561,
				z = 6,
				y = 30484
			}
		},
		{
			teleport = "cherrygrove",
			text = "Cherrygrove City",
			pos = {
				x = 3325,
				z = 6,
				y = 30503
			}
		},
		{
			teleport = "violet",
			text = "Violet City",
			pos = {
				x = 3189,
				z = 6,
				y = 30346
			}
		},
		{
			teleport = "azalea",
			text = "Azalea Town",
			pos = {
				x = 2983,
				z = 6,
				y = 30825
			}
		},
		{
			teleport = "goldenrod",
			text = "Goldenrod City",
			pos = {
				x = 2843,
				z = 6,
				y = 30602
			}
		},
		{
			teleport = "ecruteak",
			text = "Ecruteak City",
			pos = {
				x = 3038,
				z = 6,
				y = 30193
			}
		},
		{
			teleport = "olivine",
			text = "Olivine City",
			pos = {
				x = 2655,
				z = 6,
				y = 30398
			}
		},
		{
			teleport = "cianwood",
			text = "Cianwood City",
			pos = {
				x = 2304,
				z = 6,
				y = 30735
			}
		},
		{
			teleport = "mahogany",
			text = "Mahogany Town",
			pos = {
				x = 3317,
				z = 6,
				y = 30209
			}
		},
		{
			teleport = "blackthorn",
			text = "Blackthorn City",
			pos = {
				x = 3558,
				z = 6,
				y = 30227
			}
		},
		{
			teleport = "alto mare",
			text = "Alto Mare City",
			pos = {
				x = 3138,
				z = 6,
				y = 31312
			}
		},
		{
			text = "Lake of Rage",
			pos = {
				x = 3313,
				z = 6,
				y = 29997
			}
		},
		{
			teleport = "arborville",
			text = "Arborville Town",
			pos = {
				x = 2702,
				z = 6,
				y = 30094
			}
		},
		{
			text = "Whirl Islands",
			pos = {
				x = 2568,
				z = 6,
				y = 30684
			}
		},
		{
			teleport = "silver",
			text = "Silver Town",
			pos = {
				x = 3735,
				z = 6,
				y = 30272
			}
		},
		{
			text = "Indigo Plateau",
			pos = {
				x = 3848,
				z = 6,
				y = 30205
			}
		},
		{
			text = "Safari Zone",
			pos = {
				x = 2256,
				z = 6,
				y = 30537
			}
		},
		{
			text = "Ilex Forest",
			pos = {
				x = 2816,
				z = 6,
				y = 30830
			}
		},
		{
			text = "Slowpoke Well",
			pos = {
				x = 3067,
				z = 6,
				y = 30798
			}
		},
		{
			text = "Victory Road",
			pos = {
				x = 3859,
				z = 6,
				y = 30274
			}
		},
		{
			text = "Lake of Life",
			pos = {
				x = 2689,
				z = 6,
				y = 29978
			}
		},
		{
			text = "Secret Garden",
			pos = {
				x = 3138,
				z = 6,
				y = 31148
			}
		},
		{
			text = "Ruins of Alph",
			pos = {
				x = 3019,
				z = 6,
				y = 30426
			}
		},
		{
			text = "National Park",
			pos = {
				x = 2861,
				z = 6,
				y = 30318
			}
		},
		{
			text = "Mt. Mortar",
			pos = {
				x = 3213,
				z = 6,
				y = 30136
			}
		},
		{
			text = "Moomoo Farm",
			pos = {
				x = 2672,
				z = 6,
				y = 30220
			}
		},
		{
			text = "Battle Frontier",
			pos = {
				x = 2490,
				z = 6,
				y = 30336
			}
		},
		{
			text = "Dragon's Den",
			pos = {
				x = 3561,
				z = 6,
				y = 30152
			}
		},
		{
			text = "Ice Path",
			pos = {
				x = 3527,
				z = 6,
				y = 30190
			}
		},
		{
			text = "Burned Tower",
			pos = {
				x = 3022,
				z = 6,
				y = 30138
			}
		},
		{
			text = "Sprout Tower",
			pos = {
				x = 3191,
				z = 6,
				y = 30269
			}
		},
		{
			text = "Cliff Cave",
			pos = {
				x = 2232,
				z = 6,
				y = 30787
			}
		},
		{
			text = "Dark Cave",
			pos = {
				x = 3432,
				z = 6,
				y = 30376
			}
		},
		{
			text = "Mt. Silver",
			pos = {
				x = 3681,
				z = 6,
				y = 30252
			}
		},
		{
			text = "Bell Tower",
			pos = {
				x = 3072,
				z = 6,
				y = 30110
			}
		},
		{
			text = "Union Cave",
			pos = {
				x = 2968,
				z = 6,
				y = 30756
			}
		},
		{
			text = "Fishing Spot",
			pos = {
				x = 3066,
				z = 6,
				y = 30641
			}
		},
		{
			teleport = "mt. ember",
			text = "Mt. Ember",
			pos = {
				x = 3662,
				z = 6,
				y = 31233
			}
		},
		{
			text = "Tangle Island",
			pos = {
				x = 2310,
				z = 6,
				y = 30032
			}
		},
		{
			text = "Dust Island",
			pos = {
				x = 4015,
				z = 6,
				y = 29976
			}
		},
		{
			text = "Spark Island",
			pos = {
				x = 3545,
				z = 6,
				y = 30753
			}
		},
		{
			text = "Dunes of Silence",
			pos = {
				x = 2289,
				z = 6,
				y = 31227
			}
		},
		{
			text = "Blaze Island",
			pos = {
				x = 3789,
				z = 6,
				y = 29958
			}
		},
		{
			text = "Blossom Island",
			pos = {
				x = 3946,
				z = 6,
				y = 30889
			}
		},
		{
			text = "Palm Island",
			pos = {
				x = 2635,
				z = 6,
				y = 31172
			}
		},
		{
			text = "Forgotten Island",
			pos = {
				x = 2625,
				z = 6,
				y = 31348
			}
		},
		{
			text = "Dragonstone Island",
			pos = {
				x = 3546,
				z = 6,
				y = 30020
			}
		},
		{
			text = "Palm Hills",
			pos = {
				x = 3434,
				z = 6,
				y = 30582
			}
		},
		{
			text = "Sunny Islands",
			pos = {
				x = 3203,
				z = 6,
				y = 30640
			}
		},
		{
			text = "Astral Ruins",
			pos = {
				x = 3391,
				z = 6,
				y = 30965
			}
		},
		{
			text = "Star Islands",
			pos = {
				x = 4005,
				z = 6,
				y = 30691
			}
		},
		{
			text = "Quiet Island",
			pos = {
				x = 3988,
				z = 6,
				y = 31369
			}
		},
		{
			text = "Coconut Island",
			pos = {
				x = 2826,
				z = 6,
				y = 31428
			}
		},
		{
			text = "Savanna Island",
			pos = {
				x = 2863,
				z = 6,
				y = 31105
			}
		},
		{
			text = "Lost Ruins",
			pos = {
				x = 1774,
				z = 6,
				y = 29969
			}
		},
		{
			text = "Wildfire Island",
			pos = {
				x = 2560,
				z = 6,
				y = 30981
			}
		},
		{
			text = "Wetland Island",
			pos = {
				x = 2157,
				z = 6,
				y = 30240
			}
		}
	}
}
MapImages = {
	{
		image = "/assets/images/minimap/mainmap",
		refPos = {
			x = 3690,
			z = 7,
			y = 3722
		},
		pixelPos = {
			x = 861,
			y = 592
		}
	},
	{
		image = "/assets/images/minimap/outland",
		refPos = {
			x = 2714,
			z = 7,
			y = 3197
		},
		pixelPos = {
			x = 222,
			y = 417
		}
	},
	{
		image = "/assets/images/minimap/nightmare",
		refPos = {
			x = 30630,
			z = 5,
			y = 20245
		},
		pixelPos = {
			x = 681,
			y = 268
		}
	},
	{
		image = "/assets/images/minimap/orre",
		refPos = {
			x = 5474,
			z = 7,
			y = 5699
		},
		pixelPos = {
			x = 227,
			y = 187
		}
	},
	{
		image = "/assets/images/minimap/johto",
		refPos = {
			x = 2812,
			z = 6,
			y = 30636
		},
		pixelPos = {
			x = 1073,
			y = 767
		}
	},
	{
		image = "/assets/images/minimap/hoenn_nw",
		refPos = {
			x = 33298,
			z = 5,
			y = 20881
		},
		pixelPos = {
			x = 277,
			y = 355
		}
	},
	{
		image = "/assets/images/minimap/trade_center",
		refPos = {
			x = 269,
			z = 7,
			y = 347
		},
		pixelPos = {
			x = 56,
			y = 52
		}
	}
}
MapIcons = {
	{
		name = "Mewtwo",
		maxZoom = -1,
		source = "mewtwo",
		pos = {
			x = 3511,
			z = 7,
			y = 4300
		}
	},
	{
		name = "Zapdos",
		maxZoom = -2,
		source = "zapdos",
		pos = {
			x = 3458,
			z = 7,
			y = 5400
		}
	},
	{
		name = "Moltres",
		maxZoom = -2,
		source = "moltres",
		pos = {
			x = 3982,
			z = 7,
			y = 5289
		}
	},
	{
		name = "Articuno",
		maxZoom = -2,
		source = "articuno",
		pos = {
			x = 3737,
			z = 7,
			y = 5383
		}
	},
	{
		name = "Entei",
		maxZoom = 0,
		source = "entei",
		pos = {
			x = 2748,
			z = 7,
			y = 3142
		}
	},
	{
		name = "Raikou",
		maxZoom = 0,
		source = "raikou",
		pos = {
			x = 2479,
			z = 7,
			y = 3054
		}
	},
	{
		name = "Suicune",
		maxZoom = 0,
		source = "suicune",
		pos = {
			x = 2892,
			z = 7,
			y = 2834
		}
	},
	{
		name = "Crystal Onix",
		maxZoom = 0,
		source = "conix",
		pos = {
			x = 4316,
			z = 7,
			y = 3621
		}
	},
	{
		name = "Aerodactyl",
		maxZoom = 0,
		source = "aerodactyl",
		pos = {
			x = 4459,
			z = 7,
			y = 3415
		}
	},
	{
		name = "Big Snorlax",
		maxZoom = 0,
		source = "snorlax",
		pos = {
			x = 4419,
			z = 7,
			y = 5155
		}
	}
}
MapFlagsColor = {
	"#CCC",
	"#4CFF4C",
	"#FFFF18",
	"#ff4000",
	"#FF38B6",
	"#CD57FF",
	"#389BFF",
	"#c0835c",
	"#888"
}
TEMPLATE_MAP_FLAG = {
	source = "@FontAwesome-blackrounded-11sp-xf128",
	defaultColor = MapFlagsColor[7]
}
MapFlags = {
	{
		source = "@FontAwesome-blackrounded-12sp-xf00c",
		id = "checkmark",
		defaultColor = MapFlagsColor[2]
	},
	{
		source = "@FontAwesome-blackrounded-11sp-xf128",
		id = "questionmark",
		defaultColor = MapFlagsColor[7]
	},
	{
		source = "@FontAwesome-blackrounded-11sp-xf12a",
		id = "exclamationmark",
		defaultColor = MapFlagsColor[4]
	},
	{
		source = "@FontAwesome-blackrounded-11sp-xf005",
		id = "star",
		defaultColor = MapFlagsColor[3]
	},
	{
		source = "@FontAwesome-blackrounded-11sp-xf062",
		id = "pointup",
		defaultColor = MapFlagsColor[4]
	},
	{
		source = "@FontAwesome-blackrounded-11sp-xf061",
		id = "pointright",
		defaultColor = MapFlagsColor[4]
	},
	{
		source = "@FontAwesome-blackrounded-16sp-xf0d8",
		id = "arrowup",
		defaultColor = MapFlagsColor[2]
	},
	{
		source = "@FontAwesome-blackrounded-13sp-xf00d",
		id = "times",
		defaultColor = MapFlagsColor[4]
	},
	{
		source = "@FontAwesome-blackrounded-11sp-xf654",
		id = "cross",
		defaultColor = MapFlagsColor[8]
	},
	{
		id = "food",
		source = "/assets/modules/game_minimap/images/food"
	},
	{
		source = "@FontAwesome-blackrounded-11sp-xf024",
		id = "flag",
		defaultColor = MapFlagsColor[7]
	},
	{
		source = "@FontAwesome-blackrounded-11sp-xf023",
		id = "lock",
		defaultColor = MapFlagsColor[3]
	},
	{
		source = "@FontAwesome-blackrounded-11sp-xf063",
		id = "pointdown",
		defaultColor = MapFlagsColor[4]
	},
	{
		source = "@FontAwesome-blackrounded-11sp-xf060",
		id = "pointleft",
		defaultColor = MapFlagsColor[4]
	},
	{
		source = "@FontAwesome-blackrounded-16sp-xf0d7",
		id = "arrowdown",
		defaultColor = MapFlagsColor[2]
	},
	{
		source = "@FontAwesome-blackrounded-11sp-xf290",
		id = "shoppingbag",
		defaultColor = MapFlagsColor[2]
	},
	{
		source = "@FontAwesome-blackrounded-11sp-xf155",
		id = "dollar",
		defaultColor = MapFlagsColor[2]
	},
	{
		source = "@FontAwesome-blackrounded-11sp-xf015",
		id = "house",
		defaultColor = MapFlagsColor[2]
	},
	{
		source = "@FontAwesome-blackrounded-11sp-xf54c",
		id = "skull",
		defaultColor = MapFlagsColor[9]
	},
	{
		source = "@FontAwesome-blackrounded-11sp-xf071",
		id = "warning",
		defaultColor = MapFlagsColor[3]
	},
	{
		id = "magikarp",
		source = "/assets/modules/game_minimap/images/magikarp"
	},
	{
		source = "/assets/images_ui/pokeball_icon",
		id = "pokeball",
		defaultColor = MapFlagsColor[7]
	},
	{
		id = "chansey",
		source = "/assets/modules/game_minimap/images/chansey"
	},
	{
		id = "snorlax",
		source = "/assets/modules/game_minimap/images/snorlax"
	},
	{
		id = "lapras",
		source = "/assets/modules/game_minimap/images/lapras"
	},
	{
		id = "pikachu",
		source = "/assets/modules/game_minimap/images/pikachu"
	},
	{
		id = "noctowl",
		source = "/assets/modules/game_minimap/images/noctowl"
	},
	{
		id = "rhyhorn",
		source = "/assets/modules/game_minimap/images/rhyhorn"
	},
	{
		id = "chest2",
		source = "/assets/modules/game_minimap/images/chest"
	},
	{
		id = "orb",
		source = "/assets/modules/game_minimap/images/orb"
	},
	{
		id = "gardestrike",
		source = "/assets/images/clans/gardestrike"
	},
	{
		id = "ironhard",
		source = "/assets/images/clans/ironhard"
	},
	{
		id = "malefic",
		source = "/assets/images/clans/malefic"
	},
	{
		id = "naturia",
		source = "/assets/images/clans/naturia"
	},
	{
		id = "orebound",
		source = "/assets/images/clans/orebound"
	},
	{
		id = "psycraft",
		source = "/assets/images/clans/psycraft"
	},
	{
		id = "raibolt",
		source = "/assets/images/clans/raibolt"
	},
	{
		id = "seavell",
		source = "/assets/images/clans/seavell"
	},
	{
		id = "volcanic",
		source = "/assets/images/clans/volcanic"
	},
	{
		id = "wingeon",
		source = "/assets/images/clans/wingeon"
	}
}
MapFlagsOld = {
	{
		source = "@FontAwesome-blackrounded-11sp-xf005",
		id = "3",
		defaultColor = MapFlagsColor[3]
	},
	{
		source = "@FontAwesome-blackrounded-13sp-xf00d",
		id = "4",
		defaultColor = MapFlagsColor[4]
	},
	{
		source = "@FontAwesome-blackrounded-11sp-xf024",
		id = "12",
		defaultColor = MapFlagsColor[7]
	},
	{
		source = "@FontAwesome-blackrounded-11sp-xf12a",
		id = "exclamation_gray",
		defaultColor = MapFlagsColor[9]
	},
	{
		source = "@FontAwesome-blackrounded-11sp-xf12a",
		id = "exclamation_yellow",
		defaultColor = MapFlagsColor[3]
	},
	{
		source = "@FontAwesome-blackrounded-11sp-xf6d7",
		id = "f",
		defaultColor = MapFlagsColor[8]
	},
	{
		source = "@FontAwesome-blackrounded-11sp-xf578",
		id = "g",
		defaultColor = MapFlagsColor[7]
	},
	{
		source = "@FontAwesome-blackrounded-11sp-xf015",
		id = "house",
		resizeToFit = {
			count = 50,
			size = math.max(7, dpunittopixels("7sp"))
		},
		defaultColor = MapFlagsColor[2]
	},
	{
		source = "@FontAwesome-blackrounded-11sp-xf055",
		defaultColor = "#ff5f5f",
		id = "j"
	},
	{
		source = "@FontAwesome-blackrounded-11sp-xf12a",
		id = "q",
		defaultColor = MapFlagsColor[3]
	},
	{
		source = "@FontAwesome-blackrounded-11sp-xf128",
		id = "question_gray",
		defaultColor = MapFlagsColor[9]
	},
	{
		source = "@FontAwesome-blackrounded-11sp-xf128",
		id = "question_yellow",
		defaultColor = MapFlagsColor[3]
	},
	{
		source = "@FontAwesome-blackrounded-11sp-xf155",
		id = "s",
		defaultColor = MapFlagsColor[2]
	},
	{
		id = "stone",
		source = "/assets/images_ui/game/minimap/flagstone"
	},
	{
		id = "poke",
		source = "/assets/images_ui/pokeball"
	},
	{
		source = "/assets/images_ui/game/chest",
		id = "chest",
		defaultColor = MapFlagsColor[8],
		size = {
			width = dpunittopixels("16sp"),
			height = dpunittopixels("16sp")
		}
	},
	{
		source = "@FontAwesome-blackrounded-11sp-xf6d7",
		id = "meat",
		defaultColor = MapFlagsColor[8]
	},
	{
		source = "@FontAwesome-blackrounded-11sp-xf578",
		id = "fish",
		defaultColor = MapFlagsColor[7]
	},
	{
		source = "@FontAwesome-blackrounded-11sp-xf0e0",
		id = "bhcontract",
		defaultColor = MapFlagsColor[5]
	},
	{
		source = "@FontAwesome-blackrounded-11sp-xf30e",
		id = "halloween",
		defaultColor = MapFlagsColor[4]
	},
	{
		source = "@FontAwesome-blackrounded-11sp-xf7dc",
		id = "christmas",
		defaultColor = MapFlagsColor[2]
	},
	{
		source = "@FontAwesome-blackrounded-13sp-xe38d",
		id = "sleeping",
		defaultColor = MapFlagsColor[2]
	},
	{
		source = "@FontAwesome-blackrounded-13sp-xf25d",
		id = "team_rocket",
		defaultColor = MapFlagsColor[4]
	},
	{
		source = "@FontAwesome-blackrounded-13sp-xe0b8",
		id = "out_of_energy",
		defaultColor = MapFlagsColor[3]
	},
	{
		id = "brick",
		source = "/assets/modules/game_minimap/images/brick"
	},
	{
		id = "heather",
		source = "/assets/modules/game_minimap/images/heather"
	},
	{
		id = "gym_icon",
		source = "/assets/modules/game_minimap/images/gym_icon"
	}
}
