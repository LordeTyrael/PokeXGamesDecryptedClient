-- chunkname: @/assets/modules/game_sounds/config/effects.klua

local CATCH_FAIL_IDS = {
	24,
	198,
	200,
	202,
	204,
	701,
	704,
	707,
	710,
	713,
	716,
	719,
	722,
	725,
	728,
	731,
	734,
	737,
	740,
	743,
	746,
	751,
	1210,
	1213,
	1653,
	1827,
	2630,
	2411,
	4390,
	4722,
	3672,
	5507
}
local CATCH_FAIL_SOUNDS = {
	sfxs = {
		{
			name = "catch_throw_01",
			replace = {
				fadeOut = 0.5
			}
		},
		{
			delay = 3042,
			name = "catch_fail",
			vars = 3
		}
	}
}
local CATCH_SUCCESS_IDS = {
	25,
	199,
	201,
	203,
	205,
	700,
	703,
	706,
	709,
	712,
	715,
	718,
	721,
	724,
	727,
	730,
	733,
	736,
	739,
	742,
	745,
	748,
	750,
	1209,
	1212,
	1652,
	1826,
	2629,
	2410,
	3949,
	4721,
	3671,
	5506
}
local CATCH_SUCCESS_SOUNDS = {
	sfxs = {
		{
			name = "catch_throw_01",
			replace = {
				fadeOut = 0.5
			}
		},
		{
			delay = 3042,
			name = "catch_success_01"
		}
	}
}

e_effects = {
	{
		id = CATCH_FAIL_IDS,
		sfx = CATCH_FAIL_SOUNDS
	},
	{
		id = CATCH_SUCCESS_IDS,
		sfx = CATCH_SUCCESS_SOUNDS
	},
	{
		sfx = "pokedex",
		id = 211
	}
}
