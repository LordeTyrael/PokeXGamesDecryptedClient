-- chunkname: @/assets/modules/game_story/stories/chapter03/chapter03.klua

modules.game_story.installStory("mewtwo_ch03", {
	{
		time = 8000,
		image = "chapter03/image01",
		text = tr("Immediately thereafter, Giovanni spoke with Mewtwo and convinced him that they could be valuable partners with mutual benefits."),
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
		time = 8000,
		image = "chapter03/image02",
		text = tr("Mewtwo received a robotic armor that focus his powers, but he would have to battle for Giovanni in the Viridian Gym and help Team Rocket's plans."),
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
		time = 8000,
		image = "chapter03/image03",
		text = tr("After Mewtwo fully perceived his powers, he realized Giovanni was only using him. He developed a strong hatred for humans that only used and betrayed him."),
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
		time = 8000,
		image = "chapter03/image04",
		text = tr("Mewtwo decided to escape from Giovanni and destroyed the Team Rocket headquarters. From that moment, he stand alone."),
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
	fadeOut = 500,
	fadeIn = 500,
	music = "music/mewtwo"
})
