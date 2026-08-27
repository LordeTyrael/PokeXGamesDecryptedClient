-- chunkname: @/assets/modules/game_actionbar/const.klua

ACTION_SLOT_SIZE = dpunittopixels("32sp") + math.round(dpunittopixels("1sp")) * 2
ACTION_SLOT_SPACING = math.ceil(dpunittopixels("4sp"))
ACTION_SLOTS_DEFAULT = 17
ACTION_SLOTS_MIN = 9
ACTION_SLOTS_MAX = 72
ACTION_BODY_PADDING_LEFT = math.max(6, math.ceil(dpunittopixels("6sp")))
ACTION_BODY_PADDING_RIGHT = math.max(46, math.ceil(dpunittopixels("46sp")))
ACTION_ITEM_COUNT_LOW = 10
ACTION_USE_QUEUE_MAX = 6
ACTION_PROFILES_LIMIT = 30
ACTION_PAGES_LIMIT = 30
FISHING_SKILL_ID = 6
FISHING_BAR_DISPLAY_TIME = 60000
UNBLESSED_TOOLTIP_MIN_LEVEL = 80
ActionBorderByType = {
	"#4c7c4c",
	"#4c4cc8",
	"#4c4c4c",
	"#7c7c4c"
}
ActionPreviewTimes = {
	fade = 500,
	maxDisplay = 5000,
	display = 2000
}
HealthColorByPercent = {
	{
		percent = 100,
		color = "#64f064"
	},
	{
		percent = 61,
		color = "#459745"
	},
	{
		percent = 31,
		color = "#a1a100"
	},
	{
		percent = 9,
		color = "#cb3a3a"
	},
	{
		percent = 1,
		color = "#ab0909"
	},
	{
		color = "#5f0a0a"
	}
}
ExperienceBarMargins = {
	naturia = {
		clan = "2sp",
		bar = "11sp"
	},
	gardestrike = {
		clan = "2sp",
		bar = "12sp"
	},
	malefic = {
		clan = "3sp",
		bar = "13sp"
	},
	wingeon = {
		clan = "2sp",
		bar = "9sp"
	},
	raibolt = {
		clan = "2sp",
		bar = "10sp"
	},
	psycraft = {
		clan = "2sp",
		bar = "12sp"
	},
	orebound = {
		clan = "3sp",
		bar = "13sp"
	},
	seavell = {
		clan = "3sp",
		bar = "10sp"
	},
	volcanic = {
		clan = "2sp",
		bar = "12sp"
	},
	ironhard = {
		clan = "0",
		bar = "7sp"
	}
}
CONDITION_FOOD = 19
CONDITION_ITEM_CD = 36
CONDITION_ITEM_BUFF = 37
CONDITION_ITEM_DEBUFF = 38
CONDITION_PATH_PREFIX = "/assets/images/conditions/"
TEMPLATE_CONDITION_INFO = {
	path = "condition_neutral",
	tooltip = tr("Condition %s")
}
ConditionInfo = {
	[0] = {
		ignore = true
	},
	{
		path = "poisoned",
		tooltip = tr("Poisoned")
	},
	{
		path = "burning",
		tooltip = tr("Burning")
	},
	{
		path = "silenced",
		tooltip = tr("Silenced")
	},
	{
		ignore = true
	},
	{
		path = "stuck",
		tooltip = tr("Tongue")
	},
	{
		path = "strengthened_by_dark_accurate",
		tooltip = tr("Dark Eye")
	},
	{
		path = "strengthened_by_miracle_eye",
		tooltip = tr("Attack Dark")
	},
	{
		path = "defense_increased",
		tooltip = tr("Hardened")
	},
	{
		path = "vulnerable_to_ground-type_moves",
		tooltip = tr("Attack Flying")
	},
	{
		ignore = true
	},
	{
		path = "locked",
		tooltip = tr("Barrier")
	},
	{
		ignore = true
	},
	{
		path = "slowed",
		tooltip = tr("Slowed")
	},
	{
		path = "healing_up",
		tooltip = tr("Healing")
	},
	{
		path = "healing_up",
		tooltip = tr("Healing 2")
	},
	{
		path = "hastened",
		tooltip = tr("Hasted")
	},
	{
		path = "harden_dragon",
		tooltip = tr("Harden Dragon")
	},
	{
		path = "dizzy",
		tooltip = tr("Dizzy")
	},
	{
		path = "hungry",
		parseInSeconds = true,
		tooltip = tr("Hungry")
	},
	{
		path = "harden_grass",
		tooltip = tr("Harden Grass")
	},
	{
		ignore = true
	},
	{
		ignore = true
	},
	{
		ignore = true
	},
	{
		ignore = true
	},
	{
		ignore = true
	},
	{
		ignore = true
	},
	{
		ignore = true
	},
	{
		ignore = true
	},
	{
		path = "harden_ground",
		tooltip = tr("Harden Ground")
	},
	{
		path = "defense_increased",
		tooltip = tr("Harden Melee")
	},
	{
		ignore = true
	},
	{
		path = "paralyzed",
		tooltip = tr("Paralyze")
	},
	{
		path = "teleport",
		tooltip = tr("Teleport")
	},
	{
		path = "protection_zone",
		tooltip = tr("Protection Zone")
	},
	{
		path = "blink",
		tooltip = tr("Blink")
	},
	[39] = {
		path = "zone",
		tooltip = tr("Zone")
	},
	[40] = {
		path = "defense_broken",
		keepLongestDuration = true,
		tooltip = tr("Defense Broken")
	},
	[41] = {
		path = "unbreakable",
		tooltip = tr("Invulnerable")
	},
	[42] = {
		showInQuestTracker = true,
		stackById = true,
		path = "time",
		tooltip = tr("Time Remaining")
	},
	[43] = {
		path = "no_move",
		tooltip = tr("Blocked Movement")
	},
	[44] = {
		path = "weakened",
		keepLongestDuration = true,
		tooltip = tr("Attack Broken")
	},
	[45] = {
		path = "stunned",
		tooltip = tr("Self-stunned")
	},
	[46] = {
		path = "blink_blocked",
		tooltip = tr("Blink Blocked")
	},
	[47] = {
		path = "self_silence",
		tooltip = tr("Self-silence")
	},
	[48] = {
		ignore = true
	},
	[49] = {
		ignore = true
	},
	[50] = {
		ignore = true
	},
	[51] = {
		ignore = true
	},
	[52] = {
		ignore = true
	},
	[53] = {
		ignore = true
	},
	[54] = {
		ignore = true
	},
	[55] = {
		ignore = true
	},
	[56] = {
		path = "unstoppable",
		tooltip = tr("Unstoppable")
	},
	[57] = {
		path = "heal_reduced",
		tooltip = tr("Heal reduced")
	},
	[58] = {
		path = "no_turn",
		tooltip = tr("Unable to Turn")
	},
	[59] = {
		path = "no_move",
		tooltip = tr("Blocked Movement")
	},
	[60] = {
		path = "taunted",
		tooltip = tr("Taunted")
	},
	[61] = {
		path = "boost_broken",
		tooltip = tr("Boost Blocked")
	},
	[62] = {
		path = "harden_grass",
		tooltip = tr("Harden Water")
	},
	[63] = {
		path = "drowsy",
		tooltip = tr("Drowsy")
	},
	[64] = {
		ignore = true
	},
	[65] = {
		path = "critical",
		tooltip = tr("Guaranteed Critical Hit")
	},
	[66] = {
		path = "harden_dark",
		tooltip = tr("Harden Dark")
	},
	[67] = {
		path = "harden_electric",
		tooltip = tr("Harden Electric")
	},
	[68] = {
		path = "harden_flying",
		tooltip = tr("Harden Flying")
	},
	[69] = {
		path = "harden_bug",
		tooltip = tr("Harden Bug")
	},
	[70] = {
		path = "harden_fighting",
		tooltip = tr("Harden Fighting")
	},
	[71] = {
		path = "enraged",
		keepLongestDuration = true,
		tooltip = tr("Attack Buff")
	},
	[72] = {
		path = "defense_increased",
		keepLongestDuration = true,
		tooltip = tr("Defense Buff")
	},
	[73] = {
		path = "hastened",
		keepLongestDuration = true,
		tooltip = tr("Speed Buff")
	},
	[75] = {
		path = "shielded",
		keepLongestDuration = true,
		tooltip = tr("Shielded")
	},
	[76] = {
		path = "mean_look",
		keepLongestDuration = true,
		tooltip = tr("Block Back Pokémon")
	},
	[77] = {
		path = "cooldown_reduction",
		tooltip = tr("Cooldown Reduction")
	},
	[128] = {
		path = "invisible",
		tooltip = tr("Invisible")
	},
	[256] = {
		ignore = true
	},
	[512] = {
		path = "scared",
		tooltip = tr("Feared")
	},
	[1024] = {
		isStatic = true,
		path = "in_combat",
		tooltip = tr("Fighting")
	},
	[2048] = {
		path = "confused",
		tooltip = tr("Confused")
	},
	[4096] = {
		ignore = true
	},
	[8192] = {
		path = "healing_up",
		tooltip = tr("Regenerating")
	},
	[16384] = {
		path = "reflecting",
		tooltip = tr("Reflecting")
	},
	[32768] = {
		ignore = true
	},
	[65536] = {
		path = "silenced",
		tooltip = tr("Muted")
	},
	[131072] = {
		path = "enraged",
		tooltip = tr("Strengthened")
	},
	[262144] = {
		path = "enraged",
		tooltip = tr("Enraged")
	},
	[524288] = {
		path = "focused",
		tooltip = tr("Focused")
	},
	[1048576] = {
		ignore = true
	},
	[4194304] = {
		path = "healing_up",
		tooltip = tr("Potion")
	},
	[8388608] = {
		path = "sleeping",
		tooltip = tr("Sleeping")
	},
	[16777216] = {
		path = "paralyzed",
		tooltip = tr("Paralyzed 2")
	},
	[30059549] = {
		path = "leech_seed_buff",
		ignore = true,
		tooltip = tr("Leechlife")
	},
	[33554432] = {
		path = "leech_seed_debuff",
		tooltip = tr("Leechlife")
	},
	[54050642] = {
		path = "heal_blocked",
		tooltip = tr("Heal Blocked")
	},
	[67108864] = {
		path = "locked",
		tooltip = tr("Freezing")
	},
	[134217728] = {
		path = "blind",
		tooltip = tr("Blind")
	},
	[268435456] = {
		path = "strafing",
		tooltip = tr("Strife")
	},
	[CONDITION_ITEM_CD] = {
		parseInSeconds = true,
		stackById = true,
		path = "condition_neutral"
	},
	[CONDITION_ITEM_BUFF] = {
		parseInSeconds = true,
		stackById = true,
		path = "condition_buff"
	},
	[CONDITION_ITEM_DEBUFF] = {
		parseInSeconds = true,
		stackById = true,
		path = "condition_debuff"
	}
}
HealthDisplay = {
	Icon = 2,
	Bar = 1,
	Disabled = 0
}
FishingDisplay = {
	Disabled = 0,
	Always = 2,
	WhileFishing = 1
}
StaminaDisplay = {
	Icon = 2,
	Bar = 1,
	Disabled = 0
}
EnergyDisplay = {
	Icon = 2,
	Bar = 1,
	Disabled = 0
}
e_settings = {
	{
		showValue = "%d ",
		type = "slider",
		key = "actions-visible",
		text = tr("Action slots per page"),
		tooltip = tr("How many action slots should be displayed for each page.\nA new page is created when all action slots are being used."),
		default = ACTION_SLOTS_DEFAULT,
		minimum = ACTION_SLOTS_MIN,
		maximum = ACTION_SLOTS_MAX,
		callback = function(v)
			setActionsVisibleCount(v)
		end
	},
	{
		type = "combobox",
		key = "actions-health-display",
		text = tr("Health display"),
		default = HealthDisplay.Disabled,
		values = {
			{
				text = tr("Disabled"),
				data = HealthDisplay.Disabled
			},
			{
				text = tr("Icon"),
				data = HealthDisplay.Icon
			},
			{
				text = tr("Icon and bar"),
				data = HealthDisplay.Bar
			}
		},
		callback = function(v)
			onHealthDisplayChange(v)
		end
	},
	{
		type = "combobox",
		key = "actions-stamina-display",
		text = tr("Stamina display"),
		default = StaminaDisplay.Disabled,
		values = {
			{
				text = tr("Disabled"),
				data = StaminaDisplay.Disabled
			},
			{
				text = tr("Icon"),
				data = StaminaDisplay.Icon
			},
			{
				text = tr("Icon and bar"),
				data = StaminaDisplay.Bar
			}
		},
		callback = function(v)
			onStaminaDisplayChange(v)
		end
	},
	{
		type = "combobox",
		key = "actions-blue-energy-display",
		text = tr("Blue Energy display"),
		default = EnergyDisplay.Disabled,
		values = {
			{
				text = tr("Disabled"),
				data = EnergyDisplay.Disabled
			},
			{
				text = tr("Icon"),
				data = EnergyDisplay.Icon
			},
			{
				text = tr("Icon and bar"),
				data = EnergyDisplay.Bar
			}
		},
		callback = function(v)
			onBlueEnergyDisplayChange(v)
		end
	},
	{
		type = "combobox",
		key = "actions-red-energy-display",
		text = tr("Red Energy display"),
		default = EnergyDisplay.Disabled,
		values = {
			{
				text = tr("Disabled"),
				data = EnergyDisplay.Disabled
			},
			{
				text = tr("Icon"),
				data = EnergyDisplay.Icon
			},
			{
				text = tr("Icon and bar"),
				data = EnergyDisplay.Bar
			}
		},
		callback = function(v)
			onRedEnergyDisplayChange(v)
		end
	},
	{
		type = "combobox",
		key = "actions-fishing-display",
		text = tr("Show fishing bar"),
		tooltip = tr("When the fishing bar should be shown.\nIf the option \"While fishing\" is active, it'll hide automatically after %d seconds without fishing.", FISHING_BAR_DISPLAY_TIME / 1000),
		default = FishingDisplay.WhileFishing,
		values = {
			{
				text = tr("Never"),
				data = FishingDisplay.Disabled
			},
			{
				text = tr("While fishing"),
				data = FishingDisplay.WhileFishing
			},
			{
				text = tr("Always"),
				data = FishingDisplay.Always
			}
		},
		callback = function(v)
			onFishingDisplayChange(v)
		end
	},
	{
		type = "checkbox",
		key = "actions-nw-display",
		default = false,
		text = tr("Show nightmare bar"),
		callback = function(v)
			onNightmareDisplayChange(toboolean(v))
		end
	},
	{
		type = "checkbox",
		key = "actions-show-bars-minimized",
		default = true,
		text = tr("Show the bars while minimized"),
		tooltip = tr("Keeps bars visible while the action bar is minimized."),
		callback = function(v)
			onToggleShowBarsMinimized(toboolean(v))
		end
	}
}
