-- chunkname: @/assets/modules/game_tg/const.klua

ShopErrorsMessages = {
	emptyList = tr("Your edit list is empty."),
	identicalHelds = tr("You cannot place two identical held items on a Pokémon."),
	needActive = tr("You need to add active held items to a Pokémon first before you can add inactive held items."),
	loadingCategory = tr("Loading category. Please wait a second.")
}
e_opcode = AdditionalExtendedIds.Tg
ClansConfig = {
	{
		name = "ironhard",
		description = tr("The Ironhard clan, comprised of Steel- and Crystal-type Pokémon, is unmatched in defense and endurance. Their strategy revolves around impenetrable defenses and perfectly timed counterattacks. Known for their resilience, they excel at deflecting incoming strikes and wearing down enemies through sheer persistence, making them a daunting opponent in any battle."),
		sideImages = {
			"/assets/images/clans/characters/ironhard_female.png",
			"/assets/images/clans/characters/ironhard_male.png"
		},
		pokemons = {
			{
				pokedexId = 303,
				shinyId = 1
			},
			{
				pokedexId = 306,
				shinyId = 1
			},
			{
				pokedexId = 448,
				shinyId = 2
			}
		},
		elements = {
			18,
			20
		}
	},
	{
		name = "naturia",
		description = tr("Naturia, a clan of Bug- and Grass-type Pokémon, embodies the seamless harmony between nature and its creatures. Masters of adaptation, they draw from their surroundings to sharpen both offense and defense, excelling in complex strategic encounters. Their expertise in inflicting status effects like poison and paralysis gives them a distinct tactical edge, making them a formidable force in extended battles where every move counts."),
		sideImages = {
			"/assets/images/clans/characters/naturia_female.png",
			"/assets/images/clans/characters/naturia_male.png"
		},
		pokemons = {
			{
				pokedexId = 3,
				shinyId = 2
			},
			{
				pokedexId = 470,
				shinyId = 1
			},
			{
				pokedexId = 168,
				shinyId = 1
			}
		},
		elements = {
			4,
			12
		}
	},
	{
		name = "seavell",
		description = tr("Seavell's Ice- and Water-type Pokémon command the elements, shaping the battlefield with chilling precision. By raising ice barriers and unleashing torrents of water and freezing blizzards, they cripple foes while striking with deadly accuracy. This clan embodies the perfect blend of adaptability and raw elemental power, overwhelming enemies with both control and force."),
		sideImages = {
			"/assets/images/clans/characters/seavell_female.png",
			"/assets/images/clans/characters/seavell_male.png"
		},
		pokemons = {
			{
				pokedexId = 9,
				shinyId = 2
			},
			{
				pokedexId = 471,
				shinyId = 1
			},
			{
				pokedexId = 160,
				shinyId = 1
			}
		},
		elements = {
			6,
			3
		}
	},
	{
		name = "malefic",
		description = tr("Malefic, a clan of Dark-, Ghost-, and Poison-type Pokémon, thrives in the shadows, using stealth, poison, and curses to outmaneuver and outlast their enemies. Experts in confusion and status effects, they keep their foes on edge, waiting for the perfect moment to turn the tide of battle with one devastating, unpredictable move."),
		sideImages = {
			"/assets/images/clans/characters/malefic_female.png",
			"/assets/images/clans/characters/malefic_male.png"
		},
		pokemons = {
			{
				pokedexId = 197,
				shinyId = 1
			},
			{
				pokedexId = 94,
				shinyId = 1
			},
			{
				pokedexId = 89,
				shinyId = 1
			}
		},
		elements = {
			14,
			8,
			19
		}
	},
	{
		name = "orebound",
		description = tr("The Orebound clan, made up of Ground- and Rock-type Pokémon, is revered for its unshakable durability and immense power. Thriving in rugged terrain, they channel their deep connection to the earth to deliver crushing blows and fortify their defenses. Their rock-solid forms and relentless strength make them nearly invincible in prolonged confrontations."),
		sideImages = {
			"/assets/images/clans/characters/orebound_female.png",
			"/assets/images/clans/characters/orebound_male.png"
		},
		pokemons = {
			{
				pokedexId = 142
			},
			{
				pokedexId = 247,
				shinyId = 1
			},
			{
				pokedexId = 105,
				shinyId = 1
			}
		},
		elements = {
			13,
			9
		}
	},
	{
		name = "psycraft",
		description = tr("The Psycraft clan blends the mental brilliance of Psychic-type Pokémon with the mystical powers of Fairy-types. Masters of illusion and telepathy, they dominate battles with clever strategies, manipulating foes through sheer mental prowess and magical force. Their battles are defined by surgical precision and a perfect balance between offense and defense, making every move a calculated strike."),
		sideImages = {
			"/assets/images/clans/characters/psycraft_female.png",
			"/assets/images/clans/characters/psycraft_male.png"
		},
		pokemons = {
			{
				pokedexId = 196,
				shinyId = 1
			},
			{
				pokedexId = 700,
				shinyId = 1
			},
			{
				pokedexId = 282,
				shinyId = 1
			}
		},
		elements = {
			11,
			22
		}
	},
	{
		name = "raibolt",
		description = tr("Raibolt's Electric-type Pokémon are masters of speed and energy manipulation. With lightning-fast strikes, they overwhelm opponents, paralyzing them with pinpoint precision. Their unparalleled agility lets them control the flow of battle, often taking down enemies before they have a chance to react, leaving no room for retaliation."),
		sideImages = {
			"/assets/images/clans/characters/raibolt_female.png",
			"/assets/images/clans/characters/raibolt_male.png"
		},
		pokemons = {
			{
				pokedexId = 171,
				shinyId = 1
			},
			{
				pokedexId = 310,
				shinyId = 2
			},
			{
				pokedexId = 26,
				shinyId = 1
			}
		},
		elements = {
			5
		}
	},
	{
		name = "volcanic",
		description = tr("The Volcanic clan, made up of Fire-type Pokémon, is legendary for its destructive power and unbreakable will. Living in volcanic regions, they harness flames and molten magma to incinerate foes, shatter defenses, and unleash relentless destruction. Their overwhelming offense is only rivaled by their extraordinary resilience, solidifying their reputation as an unstoppable force."),
		sideImages = {
			"/assets/images/clans/characters/volcanic_female.png",
			"/assets/images/clans/characters/volcanic_male.png"
		},
		pokemons = {
			{
				pokedexId = 157,
				shinyId = 1
			},
			{
				pokedexId = 59,
				shinyId = 1
			},
			{
				pokedexId = 6,
				shinyId = 1
			}
		},
		elements = {
			2
		}
	},
	{
		name = "wingeon",
		description = tr("Wingeon's Dragon- and Flying-type Pokémon reign supreme in the skies, combining raw power with unmatched agility. By merging the strength of dragons with aerial mobility, they disorient foes with high-speed maneuvers, raining down devastating attacks from above. Their complete mastery of the skies makes them nearly untouchable in aerial combat."),
		sideImages = {
			"/assets/images/clans/characters/wingeon_female.png",
			"/assets/images/clans/characters/wingeon_male.png"
		},
		pokemons = {
			{
				pokedexId = 373
			},
			{
				pokedexId = 148,
				shinyId = 1
			},
			{
				pokedexId = 18,
				shinyId = 1
			}
		},
		elements = {
			15,
			10
		}
	},
	{
		name = "gardestrike",
		description = tr("The Gardestrike clan, specializing in Fighting- and Normal-type Pokémon, masters the art of hand-to-hand combat, employing unrivaled techniques. They combine raw physical power with precise martial arts, dominating battles with unmatched speed and flawless execution. Their fighting style reflects unwavering discipline, perfect balance, and overwhelming strength, always ready to face any challenge head-on."),
		sideImages = {
			"/assets/images/clans/characters/gardestrike_female.png",
			"/assets/images/clans/characters/gardestrike_male.png"
		},
		pokemons = {
			{
				pokedexId = 115,
				shinyId = 1
			},
			{
				pokedexId = 128,
				shinyId = 1
			},
			{
				pokedexId = 68,
				shinyId = 1
			}
		},
		elements = {
			1,
			7
		}
	}
}
ClansConfigMap = {}

for config in ivalues(ClansConfig) do
	ClansConfigMap[config.name] = config
end
