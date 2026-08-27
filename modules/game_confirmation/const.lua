-- chunkname: @/assets/modules/game_confirmation/const.klua

antiBotThemes = {
	default = {
		orientation = "horizontal",
		iconSource = "f0d8"
	}
}
FISHING_THEMES = {
	default = {
		iconSource = "f578"
	}
}
ANTIBOT_TRANSITION_DELAY = "1200ms"
COOK_TRANSITION_DELAY = "1000ms"
COOK_MIN_MARGIN = "45sp"
COOK_MAX_MARGIN = "125sp"
MARGIN_BETWEEN_CARDS = math.round(dpunittopixels("30sp"))
CARDS_WIDTH = math.round(dpunittopixels("130sp"))
CARDS_MARGIN_DIFFERENCE = math.round(dpunittopixels("100sp"))
ANTIBOT_DEFAULT_HEIGHT = "128sp"
MASTERMIND_PANEL_WIDTH = math.ceil(dpunittopixels("120sp"))
MASTERMIND_PASSWORD_SIZE = 3
MASTERMIND_IMAGES = {
	pokemon = {
		"images/nw_boss/alakazam.png",
		"images/nw_boss/blastoise.png",
		"images/nw_boss/charizard.png",
		"images/nw_boss/electabuzz.png",
		"images/nw_boss/gengar.png",
		"images/nw_boss/kabutops.png",
		"images/nw_boss/machamp.png",
		"images/nw_boss/mega_aerodactyl.png",
		"images/nw_boss/mega_gyarados.png",
		"images/nw_boss/venusaur.png",
		"images/nw_boss/zoroark.png"
	},
	clan = {}
}
MUSICGAME_START_TIME = 1500
MUSICGAME_RESULT_TIME = 3000
MUSICGAME_MAXCOLUMN = 5
MUSICGAME_ICON_SIZE = "80sp 80sp"
MUSICGAME_HIT_SIZE = "100sp 100sp"
MUSICGAME_ERROR_EFFECT = OTMLNode.fromTable({
	"5",
	"-5",
	"5"
})
MUSICGAME_REFERENCE_HEIGHT = 1080
MUSICGAME_DISABLED_OPACITY = 0.5
MUSICGAME_ENABLED_OPACITY = 1
MUSICGAME_IMAGES = {
	lose = "images/musicgame/interface/lose",
	losingBar = "images/musicgame/interface/minun",
	winningBar = "images/musicgame/interface/plusle",
	win = "images/musicgame/interface/win",
	buttons = {
		"images/musicgame/notes/green_button",
		"images/musicgame/notes/red_button",
		"images/musicgame/notes/yellow_button",
		"images/musicgame/notes/blue_button",
		"images/musicgame/notes/orange_button"
	},
	notes = {
		"images/musicgame/notes/green_note",
		"images/musicgame/notes/red_note",
		"images/musicgame/notes/yellow_note",
		"images/musicgame/notes/blue_note",
		"images/musicgame/notes/orange_note"
	},
	colors = {
		"#00FF00",
		"#FF0000",
		"#FFFF00",
		"#0000FF",
		"#FFA500"
	}
}
MUSICGAME_DISPLACEMENTS = {
	90,
	45,
	0,
	-45,
	-90
}
