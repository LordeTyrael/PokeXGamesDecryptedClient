-- chunkname: @/assets/modules/gamelib/const.klua

ThingCategory = {
	Invalid = 4,
	Missile = 3,
	Effect = 2,
	Creature = 1,
	Item = 0
}
GameFeatures = {
	GameShadelessAttachedEffect = 95,
	GameHighlightedNumber = 97,
	GameMissileKeepPixelOffset = 89,
	GameExtendCreatureMove = 88,
	GameEqualWalkAnimation = 87,
	GameWideScreenSupport = 86,
	GameKeepWalkAnimationDelayDiagonal = 85,
	GameUndergroundLight = 83,
	GameCreatureDrawZPatternLater = 82,
	GameRandomDiagonalAnimatedText = 80,
	GameCreatureNameColor = 78,
	GameHideFullHealth = 74,
	GameTileBorderPriority3 = 73,
	GameWalkableWaterHack = 72,
	GameInventoryBag0 = 71,
	GameBottomEffectsBelowCreatures = 69,
	GameRepairOnSpriteError = 68,
	GameFightModes = 67,
	GameLegacyLoginPackets = 66,
	GameShadows = 65,
	GameLockWalkOnTeleport = 64,
	GameReverseWalk = 63,
	GameExtendedWalkAnimation = 62,
	GameQuestLogOutfits = 61,
	GameSmartFloorView = 60,
	GameCreatureUpdateShield = 59,
	GameAdvancedPlayerTrade = 58,
	GameCreatureTags = 57,
	GameCreatureSubNames = 56,
	GameTradeOutfit = 53,
	GameItemDescriptionOnTrade = 52,
	GameNpcTradeShopName = 51,
	GameMinimapTiles = 49,
	GameTileLimitedThings = 48,
	GameWalkKeepDirection = 47,
	GameParseMapAwareTransition = 46,
	GameTopDown = 44,
	GameThingEncryptedSprites = 43,
	GameBlueNpcNameColor = 33,
	GameSelectiveNameDisplay = 94,
	GameAddThingStackPos = 93,
	GameKeepLocalPlayerCreatureLight = 92,
	GameAdjustCreatureNameWhenNoBar = 91,
	GameSyncAttachedEffectDuration = 98,
	GameItemIdU32 = 99,
	LastGameFeature = 101
}
AttachedEffectsMasks = {
	Tracker = 2147483647
}
DrawLabels = {
	SubName = 1
}
MusicChannels = {
	Music = 0,
	Environment = 1
}
WalkModes = {
	Turn = 1,
	Normal = 0,
	NormalDash = 5,
	NoChange = 4,
	DashWalk = 3,
	NoWalk = 2
}
Directions = {
	South = 2,
	East = 1,
	North = 0,
	NorthWest = 7,
	SouthWest = 6,
	SouthEast = 5,
	NorthEast = 4,
	West = 3
}
InverseDirections = {
	[Directions.North] = Directions.South,
	[Directions.East] = Directions.West,
	[Directions.South] = Directions.North,
	[Directions.West] = Directions.East,
	[Directions.NorthEast] = Directions.SouthWest,
	[Directions.SouthEast] = Directions.NorthWest,
	[Directions.SouthWest] = Directions.NorthEast,
	[Directions.NorthWest] = Directions.SouthEast
}
Skull = {
	None = 0,
	Orange = 6,
	Black = 5,
	Red = 4,
	White = 3,
	Green = 2,
	Yellow = 1
}
Shield = {
	WhiteYellow = 1,
	YellowSharedExp = 6,
	BlueNoSharedExpBlink = 7,
	YellowNoSharedExpBlink = 8,
	Yellow = 4,
	None = 0,
	YellowNoSharedExp = 10,
	BlueNoSharedExp = 9,
	BlueSharedExp = 5,
	Blue = 3,
	WhiteBlue = 2
}
Emblem = {
	None = 0,
	Red = 2,
	Green = 1,
	Blue = 3
}
VipState = {
	Offline = 0,
	Spectating = 2,
	Online = 1
}
MessageModes = {
	DamageDealed = 21,
	Look = 20,
	Failure = 19,
	Game = 18,
	Warning = 17,
	Login = 16,
	GamemasterPrivateTo = 15,
	GamemasterPrivateFrom = 14,
	GamemasterChannel = 13,
	GamemasterBroadcast = 12,
	NpcTo = 11,
	NpcFrom = 10,
	Spell = 9,
	ChannelHighlight = 8,
	Channel = 7,
	ChannelManagement = 6,
	PrivateTo = 5,
	PrivateFrom = 4,
	Yell = 3,
	Whisper = 2,
	Say = 1,
	None = 0,
	Red = 44,
	Blue = 45,
	Invalid = 255,
	Private = 254,
	Last = 50,
	ItemDescription = 49,
	RVRContinue = 48,
	RVRAnswer = 47,
	RVRChannel = 46,
	MonsterSay = 43,
	MonsterYell = 42,
	BeyondLast = 41,
	Market = 40,
	Thankyou = 39,
	TutorialHint = 38,
	HotkeyUse = 37,
	Report = 36,
	BarkLoud = 35,
	BarkLow = 34,
	Party = 33,
	PartyManagement = 32,
	Guild = 31,
	TradeNpc = 30,
	Loot = 29,
	Status = 28,
	ExpOthers = 27,
	HealOthers = 26,
	DamageOthers = 25,
	Exp = 24,
	Heal = 23,
	DamageReceived = 22
}
PlayerStates = {
	Energy = 4,
	Burn = 2,
	Poison = 1,
	None = 0,
	Hungry = 65536,
	Bleeding = 32768,
	Pz = 16384,
	PzBlock = 8192,
	PartyBuff = 4096,
	Cursed = 2048,
	Dazzled = 1024,
	Freezing = 512,
	Drowning = 256,
	Fight = 128,
	Haste = 64,
	Paralyze = 32,
	ManaShield = 16,
	Drunk = 8
}
InventorySlot = {
	Other = 0,
	Leg = 7,
	Left = 6,
	Feet = 8,
	Finger = 9,
	Last = 10,
	Purse = 11,
	First = 1,
	Ammo = 10,
	Right = 5,
	Body = 4,
	Back = 3,
	Neck = 2,
	Head = 1
}
Slots = {
	Pokedex = 6,
	Order = 4,
	Fishing = 2,
	Bag = 10,
	SecondPokemon = 9,
	FirstPokemon = 8,
	Portrait = 7
}
FightModes = {
	FightDefensive = 3,
	FightBalanced = 2,
	FightOffensive = 1
}
BlockRespawnNameColor = {
	a = 255,
	g = 95,
	b = 198,
	r = 136
}
Elements = {
	Dragon = 15,
	Ghost = 14,
	Rock = 13,
	Bug = 12,
	Psychic = 11,
	Flying = 10,
	Ground = 9,
	Fighting = 7,
	Ice = 6,
	Electric = 5,
	Grass = 4,
	Water = 3,
	Fire = 2,
	Poison = 8,
	Normal = 1,
	Fairy = 22,
	Neutral = 21,
	Crystal = 20,
	Dark = 19,
	Steel = 18
}
ElementNames = {
	Normal = tr("Normal"),
	Fire = tr("Fire"),
	Water = tr("Water"),
	Grass = tr("Grass"),
	Electric = tr("Electric"),
	Ice = tr("Ice"),
	Fighting = tr("Fighting"),
	Poison = tr("Poison"),
	Ground = tr("Ground"),
	Flying = tr("Flying"),
	Psychic = tr("Psychic"),
	Bug = tr("Bug"),
	Rock = tr("Rock"),
	Ghost = tr("Ghost"),
	Dragon = tr("Dragon"),
	Steel = tr("Steel"),
	Dark = tr("Dark"),
	Crystal = tr("Crystal"),
	Neutral = tr("Neutral"),
	Fairy = tr("Fairy")
}
Clans = {
	"naturia",
	"gardestrike",
	"malefic",
	"wingeon",
	"raibolt",
	"psycraft",
	"orebound",
	"seavell",
	"volcanic",
	"equipe",
	"trainer",
	"ironhard"
}
ClanInfos = {
	naturia = {
		elements = {
			Elements.Grass,
			Elements.Bug
		}
	},
	gardestrike = {
		elements = {
			Elements.Normal,
			Elements.Fighting
		}
	},
	malefic = {
		elements = {
			Elements.Poison,
			Elements.Ghost,
			Elements.Dark
		}
	},
	wingeon = {
		elements = {
			Elements.Flying,
			Elements.Dragon
		}
	},
	raibolt = {
		elements = {
			Elements.Electric
		}
	},
	psycraft = {
		elements = {
			Elements.Psychic,
			Elements.Fairy
		}
	},
	orebound = {
		elements = {
			Elements.Rock,
			Elements.Ground
		}
	},
	seavell = {
		elements = {
			Elements.Water,
			Elements.Ice
		}
	},
	volcanic = {
		elements = {
			Elements.Fire
		}
	},
	ironhard = {
		elements = {
			Elements.Steel,
			Elements.Crystal
		}
	}
}
AvailableTgClans = {
	"ironhard",
	"seavell",
	"orebound",
	"malefic",
	"wingeon",
	"psycraft",
	"volcanic",
	"naturia",
	"raibolt",
	"gardestrike"
}
ClanRanks = {
	Malefic = {
		Troublemaker = 1,
		LordLady = 5
	},
	Wingeon = {
		Dragon = 5,
		Cloud = 1
	},
	Raibolt = {
		Legend = 5,
		Shock = 1
	},
	Psycraft = {
		Mind = 1,
		Medium = 5
	},
	Orebound = {
		Sand = 1,
		Heroine = 5,
		Hero = 5
	},
	Seavell = {
		Drop = 1,
		KingQueen = 5
	},
	Volcanic = {
		Master = 5,
		Spark = 1
	},
	Naturia = {
		Seed = 1,
		Keeper = 5
	},
	Gardestrike = {
		Champion = 5,
		Fist = 1
	},
	Ironhard = {
		Smither = 1,
		Titan = 5
	}
}
MoveTypes = {
	"target",
	"self",
	"aoe",
	"passive",
	"nosketch",
	"nofocus"
}
MoveTypesName = {
	nosketch = tr("Sketch Blocked"),
	nofocus = tr("Focus Blocked")
}
MoveEffects = {
	"damage",
	"buff",
	"silence",
	"stun",
	"lifesteal",
	"burn",
	"poison",
	"debuff",
	"blind",
	"healing",
	"paralyze",
	"knockback",
	"slow",
	"confusion",
	"locked",
	"nevermiss",
	"neverboost",
	"stuck"
}
GuildRank = {
	Member = 1,
	None = 0,
	ViceLeader = 3,
	Leader = 2
}
HouseAccess = {
	Owner = 3,
	Guest = 1,
	SubOwner = 2
}
FishingOutfits = {
	139,
	141,
	6753,
	6754
}
RarePokeBlacklist = {
	"001.3",
	"004.3",
	"007.3",
	"026.2",
	"050.2",
	"051.1",
	"052.2",
	"053.1",
	"057.1",
	"062.1",
	"088.2",
	"089.2",
	"095.2",
	"152.2",
	"155.2",
	"158.2",
	"252.1",
	"255.1",
	"258.1",
	"312.1",
	"413.1",
	"413.2",
	"668.1",
	{
		"129",
		2,
		4
	},
	{
		"235",
		2,
		7
	},
	{
		"201",
		1,
		26
	},
	{
		"201",
		28,
		29
	}
}
RarePokeWhitelist = {
	"142",
	"144",
	"145",
	"146",
	"150",
	"151",
	"243",
	"244",
	"245",
	"249",
	"250",
	"251",
	"289",
	"350",
	"373",
	"376",
	"377",
	"378",
	"380",
	"381",
	"386",
	"464",
	"465",
	"466",
	"467",
	"473",
	"474",
	"477",
	"485",
	"534",
	"571",
	"899",
	"900",
	"901",
	"903",
	"904"
}
ShortenKeys = {
	NPlus = "N+",
	NPeriod = "N.",
	NumLock = "NLk",
	NEnter = "NEnt",
	PageUp = "PgU",
	CapsLock = "Caps",
	PageDown = "PgD",
	Shift = "S",
	Ctrl = "C",
	NDivide = "N/",
	Alt = "A",
	NMultiply = "N*",
	NMinus = "N-"
}
KeyboardModifier = {
	Shift = 2,
	Ctrl = 1,
	Alt = 3
}
ActionUseType = {
	Self = 1,
	Pokemon = 4,
	UseWith = 3,
	Quick = 2
}
ActionUseType.Default = ActionUseType.UseWith
BackgroundColorByElement = {
	[Elements.Normal] = "#7c4e58",
	[Elements.Fire] = "#cd582b",
	[Elements.Water] = "#436f9e",
	[Elements.Grass] = "#607d3d",
	[Elements.Electric] = "#a39418",
	[Elements.Ice] = "#529597",
	[Elements.Fighting] = "#923830",
	[Elements.Poison] = "#784273",
	[Elements.Ground] = "#887e4d",
	[Elements.Flying] = "#8a999f",
	[Elements.Psychic] = "#a8547d",
	[Elements.Bug] = "#789511",
	[Elements.Rock] = "#646464",
	[Elements.Ghost] = "#3e3570",
	[Elements.Dragon] = "#8f333a",
	[Elements.Steel] = "#9e9e9e",
	[Elements.Dark] = "#5a6472",
	[Elements.Crystal] = "#708c98",
	[Elements.Fairy] = "#b28298",
	[Elements.Neutral] = "#555555"
}
PokemonOffsets = {
	["009"] = {
		x = 3,
		y = -1
	},
	["009.1"] = {
		x = 3,
		y = -1
	},
	["010"] = {
		x = 3
	},
	["016"] = {
		x = 4
	},
	["019"] = {
		x = -2
	},
	["019.1"] = {
		x = -2
	},
	["023.1"] = {
		x = 3
	},
	["023"] = {
		x = 3
	},
	["024.1"] = {
		x = -2
	},
	["024"] = {
		x = -2
	},
	["026.1"] = {
		x = 3
	},
	["026"] = {
		x = 3
	},
	["027"] = {
		x = 5,
		y = 2
	},
	["029"] = {
		x = 2,
		y = 3
	},
	["031"] = {
		x = -3,
		y = -3
	},
	["031.1"] = {
		x = -3,
		y = -3
	},
	["032"] = {
		y = -2
	},
	["033"] = {
		x = 2,
		y = -2
	},
	["035"] = {
		x = 1
	},
	["036"] = {
		x = 1
	},
	["037"] = {
		x = 2
	},
	["043.1"] = {
		x = 4
	},
	["043"] = {
		x = 4
	},
	["044"] = {
		x = -2
	},
	["058"] = {
		x = -2
	},
	["058.1"] = {
		x = -2
	},
	["059"] = {
		x = 2
	},
	["059.1"] = {
		x = 2
	},
	["068"] = {
		x = 3
	},
	["068.1"] = {
		x = 3
	},
	["072"] = {
		x = 4
	},
	["072.1"] = {
		x = 4
	},
	["076"] = {
		x = -2
	},
	["076.1"] = {
		x = -2
	},
	["079"] = {
		x = 2
	},
	["084"] = {
		x = -4
	},
	["085"] = {
		x = -1
	},
	["085.1"] = {
		x = -1
	},
	["088.2"] = {
		x = -2
	},
	["096"] = {
		x = 3
	},
	["097"] = {
		x = 3
	},
	["097.1"] = {
		x = 3
	},
	["104.1"] = {
		x = 2
	},
	["104"] = {
		x = 2
	},
	["116"] = {
		x = 3
	},
	["116.1"] = {
		x = 3
	},
	["117"] = {
		x = 2
	},
	["117.1"] = {
		x = 2
	},
	["120"] = {
		x = 2
	},
	["120.1"] = {
		x = 2
	},
	["123"] = {
		y = -2
	},
	["123.1"] = {
		y = -2
	},
	["125"] = {
		x = 3
	},
	["125.1"] = {
		x = 3
	},
	["128"] = {
		x = -3
	},
	["128.1"] = {
		x = -3
	},
	["130"] = {
		x = -1,
		y = -1
	},
	["130.1"] = {
		x = -1,
		y = -1
	},
	["131"] = {
		y = -3
	},
	["133"] = {
		x = 4
	},
	["133.1"] = {
		x = 4
	},
	["136"] = {
		x = -1
	},
	["136.1"] = {
		x = -1
	},
	["144"] = {
		x = 3,
		y = 3
	},
	["145"] = {
		x = -2,
		y = 3
	},
	["147"] = {
		x = -3
	},
	["147.1"] = {
		x = -3
	},
	["151"] = {
		x = -1,
		y = -1
	},
	["152"] = {
		x = -2
	},
	["162"] = {
		x = -2
	},
	["164"] = {
		x = 3
	},
	["164.1"] = {
		x = 3
	},
	["172"] = {
		x = 3
	},
	["172.1"] = {
		x = 3
	},
	["177"] = {
		x = -2,
		y = 2
	},
	["178"] = {
		x = 2
	},
	["178.1"] = {
		x = 2
	},
	["180"] = {
		x = 2
	},
	["185"] = {
		x = 1
	},
	["185.1"] = {
		x = 1
	},
	["202"] = {
		x = 2
	},
	["207"] = {
		y = -7
	},
	["211"] = {
		x = 1,
		y = -1
	},
	["211.1"] = {
		x = 1,
		y = -1
	},
	["214"] = {
		y = -3
	},
	["221"] = {
		y = -1
	},
	["229"] = {
		x = 3
	},
	["230"] = {
		x = -2,
		y = -2
	},
	["230.1"] = {
		x = -2,
		y = -2
	},
	["236"] = {
		x = -3,
		y = -5
	},
	["244"] = {
		x = 4
	},
	["245"] = {
		x = 3,
		y = -2
	},
	["248.1"] = {
		x = 5,
		y = -1
	},
	["254.1"] = {
		x = -4
	},
	["260.1"] = {
		x = 1,
		y = -2
	},
	["262"] = {
		x = 1,
		y = 1
	},
	["265"] = {
		x = -1
	},
	["282.2"] = {
		y = -1
	},
	["286"] = {
		x = 4
	},
	["297"] = {
		x = 1,
		y = -1
	},
	["297.1"] = {
		x = 1,
		y = -1
	},
	["299"] = {
		x = 3
	},
	["302.1"] = {
		x = 1
	},
	["303.1"] = {
		x = 1
	},
	["306"] = {
		x = -3,
		y = -2
	},
	["311"] = {
		x = 1
	},
	["312"] = {
		x = 2
	},
	["335"] = {
		x = 3
	},
	["337"] = {
		x = 3
	},
	["343"] = {
		x = 1
	},
	["348"] = {
		x = 2
	},
	["349"] = {
		y = -2
	},
	["354.1"] = {
		x = 2
	},
	["355"] = {
		y = -3
	},
	["376.1"] = {
		x = 1
	},
	["386.1"] = {
		x = 2
	},
	["388"] = {
		x = 2
	},
	["430"] = {
		x = 1
	},
	["430.1"] = {
		x = 1
	},
	["432"] = {
		x = -3
	},
	["443"] = {
		y = 2
	},
	["453"] = {
		x = -3
	},
	["467"] = {
		x = 4
	},
	["467.2"] = {
		x = 4
	},
	["476"] = {
		x = 2,
		y = -5
	},
	["495"] = {
		x = 4,
		y = 2
	},
	["538"] = {
		x = 2
	},
	["539"] = {
		x = 2
	},
	["555"] = {
		x = -2
	},
	["557"] = {
		x = 4,
		y = -2
	},
	["558"] = {
		x = 2
	},
	["561"] = {
		x = -2
	},
	["611"] = {
		x = -3
	},
	["649"] = {
		x = -1
	},
	["656"] = {
		x = 2
	},
	["681"] = {
		x = 2
	},
	["715"] = {
		x = -2
	},
	["766"] = {
		x = -3
	},
	["777"] = {
		x = -3
	},
	["800.1"] = {
		x = 3
	},
	["827"] = {
		x = 1
	},
	["890"] = {
		x = -2,
		y = 2
	}
}
PokemonRoles = {
	bdd = {
		PvE = "/assets/images/role_icons/pve_burst_damage_dealer",
		PvP = "/assets/images/role_icons/pvp_burst_damage_dealer",
		tooltip = tr("Burst Damage Dealer")
	},
	otdd = {
		PvE = "/assets/images/role_icons/pve_over_time_damage_dealer",
		PvP = "/assets/images/role_icons/pvp_over_time_damage_dealer",
		tooltip = tr("Over Time Damage Dealer")
	},
	sup = {
		PvE = "/assets/images/role_icons/pve_support",
		PvP = "/assets/images/role_icons/pvp_support",
		tooltip = tr("Support")
	},
	offtank = {
		PvE = "/assets/images/role_icons/pve_offensive_tanker",
		PvP = "/assets/images/role_icons/pvp_offensive_tanker",
		tooltip = tr("Offensive Tanker")
	},
	sot = {
		PvE = "/assets/images/role_icons/pve_support_over_time",
		PvP = "/assets/images/role_icons/pvp_support_over_time",
		tooltip = tr("Support Over Time")
	},
	tank = {
		PvE = "/assets/images/role_icons/pve_tanker",
		PvP = "/assets/images/role_icons/pvp_tanker",
		tooltip = tr("Tanker")
	},
	drt = {
		PvE = "/assets/images/role_icons/pve_disrupter",
		PvP = "/assets/images/role_icons/pvp_disrupter",
		tooltip = tr("Disrupter")
	},
	spd = {
		PvE = "/assets/images/role_icons/pve_speedster",
		PvP = "/assets/images/role_icons/pvp_speedster",
		tooltip = tr("Speedster")
	},
	none = {
		PvE = "/assets/images/role_icons/pve_none",
		PvP = "/assets/images/role_icons/pvp_none",
		tooltip = tr("No Role")
	}
}
PokemonTiers = {
	T1S = {
		image = "/assets/modules/game_duel/images/tiertop",
		priority = 6,
		name = "T1S"
	},
	Uncommon = {
		image = "/assets/modules/game_duel/images/tiertop",
		priority = 7,
		name = tr("Uncommon")
	},
	Legendary = {
		image = "/assets/modules/game_duel/images/tiertop",
		priority = 8,
		name = tr("Legendary")
	},
	T1 = {
		image = "/assets/modules/game_duel/images/tier1",
		priority = 3,
		name = "T1"
	},
	T1A = {
		image = "/assets/modules/game_duel/images/tier1",
		priority = 5,
		name = "T1A"
	},
	T1B = {
		image = "/assets/modules/game_duel/images/tier1",
		priority = 4,
		name = "T1B"
	},
	T1C = {
		image = "/assets/modules/game_duel/images/tier1",
		priority = 3,
		name = "T1C"
	},
	T1H = {
		image = "/assets/modules/game_duel/images/tier1",
		priority = 3,
		name = "T1H"
	},
	TM = {
		image = "/assets/modules/game_duel/images/tier1",
		priority = 3,
		name = "TM"
	},
	T2 = {
		image = "/assets/modules/game_duel/images/tier2",
		priority = 2,
		name = "T2"
	},
	TR = {
		image = "/assets/modules/game_duel/images/tier2",
		priority = 2,
		name = "TR"
	},
	T3 = {
		image = "/assets/modules/game_duel/images/tier3",
		priority = 1,
		name = "T3"
	}
}
RewardRarityNames = {
	tr("Common"),
	tr("Rare"),
	tr("Epic"),
	tr("Legendary")
}
ACTION_USE_EXHAUST = 311
FOOD_MIN_LEVEL = 30
MAX_LEVEL = 625
MAX_DEFAULT_LEVEL = 600
Regions = {
	Kanto = 0,
	Johto = 1
}
RegionConfig = {
	[Regions.Kanto] = {
		icon = "/assets/images_ui/game/kanto_icon",
		region = "Kanto"
	},
	[Regions.Johto] = {
		icon = "/assets/images_ui/game/johto_icon",
		region = "Johto"
	}
}
RegionsByName = {}

for id, config in pairs(RegionConfig) do
	RegionsByName[config.region:lower()] = config
	config.id = id
end

STARTER_POKES = {
	{
		id = "001",
		name = "baby bulbasaur"
	},
	{
		id = "004",
		name = "baby charmander"
	},
	{
		id = "007",
		name = "baby squirtle"
	},
	{
		id = "152",
		name = "baby chikorita"
	},
	{
		id = "155",
		name = "baby cyndaquil"
	},
	{
		id = "158",
		name = "baby totodile"
	},
	{
		id = "252",
		name = "baby treecko"
	},
	{
		id = "255",
		name = "baby torchic"
	},
	{
		id = "258",
		name = "baby mudkip"
	}
}
STARTER_TOWNS = {
	{
		region = "kanto",
		beginner = true,
		name = "pallet",
		shortcut = {
			color = "#66FF66",
			text = tr("RECOMMENDED")
		}
	},
	{
		region = "kanto",
		name = "cerulean"
	},
	{
		region = "kanto",
		name = "saffron"
	},
	{
		region = "kanto",
		name = "ascorbia"
	},
	{
		region = "kanto",
		name = "celadon"
	},
	{
		region = "kanto",
		name = "cinnabar"
	},
	{
		region = "kanto",
		name = "fuchsia"
	},
	{
		region = "kanto",
		name = "hamlin"
	},
	{
		region = "kanto",
		name = "mandarin"
	},
	{
		region = "kanto",
		name = "pewter"
	},
	{
		region = "kanto",
		name = "shamouti"
	},
	{
		region = "kanto",
		name = "vermilion"
	},
	{
		region = "kanto",
		name = "viridian"
	},
	{
		region = "johto",
		beginner = true,
		name = "new bark",
		shortcut = {
			color = "#66FF66",
			text = tr("RECOMMENDED")
		}
	},
	{
		region = "johto",
		name = "cherrygrove"
	},
	{
		region = "johto",
		name = "violet"
	},
	{
		region = "johto",
		name = "azalea"
	},
	{
		region = "johto",
		name = "goldenrod"
	},
	{
		region = "johto",
		name = "ecruteak"
	},
	{
		region = "johto",
		name = "olivine"
	},
	{
		region = "johto",
		name = "cianwood"
	},
	{
		region = "johto",
		name = "mahogany"
	},
	{
		region = "johto",
		name = "blackthorn"
	},
	{
		region = "johto",
		name = "arborville"
	}
}
POPULATION_STYLES = {
	veryhigh = {
		color = "#FF3300",
		text = tr("VERY HIGH")
	},
	high = {
		color = "#FF9900",
		text = tr("HIGH")
	},
	medium = {
		color = "#FFFF66",
		text = tr("MEDIUM")
	},
	low = {
		color = "#66FF66",
		text = tr("LOW")
	}
}
AttributesIds = {
	DisplacementY = 58,
	DisplacementX = 57,
	Mask = 45,
	Visual = 44,
	AttachmentDevice = 2,
	Opacity = 1
}
RELEASE_NUMBER = 5003
WEBSITE_HOST = "access-main.loginto.me"
WEBSITE_PORTS = {
	443
}
WEBSITE_URL = "https://access-main.loginto.me"
FACEBOOK_URL = "https://www.facebook.com/pokexgames"
YOUTUBE_URL = "https://www.youtube.com/PxGTeam"
TWITTER_URL = "https://twitter.com/pokexgames"
INSTAGRAM_URL = "https://www.instagram.com/playpokexgames"
DISCORD_URL = "https://discord.gg/3Hxs4XT"
WIKI_URL = "https://wiki.pokexgames.com/"
INTERNAL_WEBSITE_HOST = "access-secondary.loginto.me"
INTERNAL_WEBSITE_URL = "https://access-secondary.loginto.me"
INTERNAL_WEBSITE_PORTS = {
	443
}
USE_SGP = true

if g_app.hasStartupOption("-test-server") then
	WEBSITE_HOST = "pxg-newts.hopto.me"
	WEBSITE_PORTS = {
		4000
	}
	WEBSITE_URL = "https://pxg-newts.hopto.me:4000"
	INTERNAL_WEBSITE_HOST = "pxg-newts.hopto.me"
	INTERNAL_WEBSITE_PORTS = {
		8100
	}
	INTERNAL_WEBSITE_URL = "https://pxg-newts.hopto.me:8100"
	USE_SGP = false
end

if USE_SGP then
	SGP = {
		ProtectedGameConnections = 2,
		PublicProxies = {
			"sgppub-na.sytes.net",
			"sgppub-sa.sytes.net",
			"sgppub-eu.sytes.net",
			"sgppub-as.sytes.net"
		}
	}

	for k, host in ipairs(SGP.PublicProxies) do
		local port = math.random(7000, 7003)

		SGP.PublicProxies[k] = host .. ":" .. port
	end
end

WORLDS = {
	"gold"
}
WORLD_INFOS = {}
HYPERLINK_PREFIXES = {
	"https://www%.",
	"http://www%.",
	"https://",
	"http://",
	"www%.",
	""
}
TV_HYPERLINK_URLS = {
	"twitch%.tv"
}
NPC_HYPERLINK_URLS = {
	"twitch%.tv",
	"facebook%.com",
	"instagram%.com",
	"reidoscoins%.com%.br",
	"forum%.pokexgames%.com",
	"wiki%.pokexgames%.com",
	"discord%.gg"
}
ClientOpcodes = {
	ClientCloseContainer = 135,
	ClientRotateItem = 133,
	ClientUseOnCreature = 132,
	ClientUseItemWith = 131,
	ClientUseItem = 130,
	ClientUseItemOnPokeball = 129,
	ClientRejectTrade = 128,
	ClientAcceptTrade = 127,
	ClientInspectTrade = 126,
	ClientRequestTrade = 125,
	ClientCloseNpcTrade = 124,
	ClientSellItem = 123,
	ClientBuyItem = 122,
	ClientInspectNpcTrade = 121,
	ClientMove = 120,
	ClientEquipItem = 119,
	ClientTurnWest = 114,
	ClientTurnSouth = 113,
	ClientTurnEast = 112,
	ClientTurnNorth = 111,
	ClientWalkNorthWest = 109,
	ClientWalkSouthWest = 108,
	ClientWalkSouthEast = 107,
	ClientWalkNorthEast = 106,
	ClientStop = 105,
	ClientWalkWest = 104,
	ClientWalkSouth = 103,
	ClientWalkEast = 102,
	ClientWalkNorth = 101,
	ClientAutoWalk = 100,
	ClientExtendedOpcode = 50,
	ClientFirstGameOpcode = 50,
	ClientPingBack = 30,
	ClientPing = 29,
	ClientLeaveGame = 20,
	ClientEnterGame = 10,
	ClientEnterAccount = 1,
	ClientRequestQuestLog = 240,
	ClientDebugReport = 232,
	ClientRuleViolation = 231,
	ClientBugReport = 230,
	ClientRemoveVip = 221,
	ClientAddVip = 220,
	ClientMount = 212,
	ClientChangeOutfit = 211,
	ClientRequestOutfit = 210,
	ClientRequestQuestLine = 241,
	ClientNewRuleViolation = 242,
	ClientRequestItemInfo = 243,
	ClientMarketLeave = 244,
	ClientMarketBrowse = 245,
	ClientMarketCreate = 246,
	ClientMarketCancel = 247,
	ClientMarketAccept = 248,
	ClientAnswerModalDialog = 249,
	ClientRefreshContainer = 202,
	ClientCancelAttackAndFollow = 190,
	ClientExcludeFromOwnChannel = 172,
	ClientInviteToOwnChannel = 171,
	ClientOpenOwnChannel = 170,
	ClientDisbandParty = 169,
	ClientShareExperience = 168,
	ClientLeaveParty = 167,
	ClientPassLeadership = 166,
	ClientRevokeInvitation = 165,
	ClientJoinParty = 164,
	ClientInviteToParty = 163,
	ClientFollow = 162,
	ClientAttack = 161,
	ClientChangeFightModes = 160,
	ClientCloseNpcChannel = 158,
	ClientOpenPrivateChannel = 154,
	ClientLeaveChannel = 153,
	ClientJoinChannel = 152,
	ClientRequestChannels = 151,
	ClientTalk = 150,
	ClientLook = 140,
	ClientEditList = 138,
	ClientEditText = 137,
	ClientUpContainer = 136
}
