-- chunkname: @/assets/modules/game_story/stories/chapter04/chapter04.klua

modules.game_story.installStory("mewtwo_ch04", {
	{
		image = "chapter04/image01",
		time = 8000,
		text = tr("Mewtwo went back to New Island where he was created, and decided to find his own purpose and purge the planet from all who oppose him."),
		imageClipI = {
			height = 432,
			width = 800,
			y = 0,
			x = 0
		},
		imageClipF = {
			height = 432,
			width = 800,
			y = 144,
			x = 224
		}
	},
	{
		image = "chapter04/image02",
		time = 8000,
		text = tr("He built a fortress on the island with his own laboratory to clone other Pokémon as himself."),
		imageClipI = {
			height = 576,
			width = 800,
			y = 0,
			x = 0
		},
		imageClipF = {
			height = 576,
			width = 800,
			y = 0,
			x = 224
		}
	},
	{
		image = "chapter04/image03",
		time = 8000,
		text = tr("Mewtwo controlled a nurse joy and used her knowledge of Pokémon physiology to clone an army of stronger Pokémon."),
		imageClipI = {
			height = 200,
			width = 200,
			y = 260,
			x = 440
		},
		imageClipF = {
			height = 576,
			width = 1024,
			y = 0,
			x = 0
		}
	},
	{
		image = "chapter04/image04",
		time = 8000,
		text = tr("Now, Mewtwo used his powers to create a storm where only the best trainers would be worthy of a challenge with Mewtwo."),
		imageClipI = {
			height = 432,
			width = 800,
			y = 144,
			x = 224
		},
		imageClipF = {
			height = 576,
			width = 800,
			y = 0,
			x = 0
		}
	},
	fadeOut = 500,
	fadeIn = 500,
	music = "music/mewtwo"
})
