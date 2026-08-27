-- chunkname: @/assets/modules/game_story/stories/chapter02/chapter02.klua

modules.game_story.installStory("mewtwo_ch02", {
	{
		time = 8000,
		image = "chapter02/image01",
		text = tr("Mewtwo was unconscious inside its tube, but he was able to communicate telepathically with Ambertwo and the other clones: Bulbasaurtwo, Squirtletwo, Charmandertwo."),
		imageClipI = {
			width = 800,
			y = 0,
			x = 0,
			height = 432
		},
		imageClipF = {
			width = 800,
			y = 144,
			x = 224,
			height = 432
		}
	},
	{
		time = 8000,
		image = "chapter02/image02",
		text = tr("However, Mewtwo's life force was far stronger than the others, so he was the only one to survive."),
		imageClipI = {
			width = 800,
			y = 0,
			x = 0,
			height = 576
		},
		imageClipF = {
			width = 800,
			y = 0,
			x = 224,
			height = 576
		}
	},
	{
		time = 8000,
		image = "chapter02/image03",
		text = tr("When Mewtwo was fully grown and gained consciousness, he knew that a laboratory specimen was not his destiny."),
		imageClipI = {
			width = 584,
			y = 260,
			x = 440,
			height = 316
		},
		imageClipF = {
			width = 1024,
			y = 0,
			x = 0,
			height = 576
		}
	},
	{
		time = 8000,
		image = "chapter02/image04",
		text = tr("Mewtwo got angry with the purpose of his creation and destroyed the whole laboratory."),
		imageClipI = {
			width = 200,
			y = 260,
			x = 440,
			height = 200
		},
		imageClipF = {
			width = 1024,
			y = 0,
			x = 0,
			height = 576
		}
	},
	fadeIn = 500,
	music = "music/mewtwo",
	fadeOut = 500
})
