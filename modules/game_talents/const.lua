-- chunkname: @/assets/modules/game_talents/const.klua

WIDGET_STATES = {
	CanUnlock = 1,
	Locked = 0,
	Unlocked = 2
}
LINE_CONFIG = {
	[WIDGET_STATES.Locked] = {
		opacity = 0.4,
		image = "images/line_locked"
	},
	[WIDGET_STATES.CanUnlock] = {
		opacity = 0.8,
		image = "images/line_locked"
	},
	[WIDGET_STATES.Unlocked] = {
		opacity = 1,
		image = "images/line_unlocked"
	}
}
WIDGET_SIZES = {
	small = {
		[WIDGET_STATES.Locked] = {
			opacity = 0.4,
			pointImage = "images/point_locked",
			firstTalentImage = "images/talent_special_small",
			talentImage = "images/talent_after"
		},
		[WIDGET_STATES.CanUnlock] = {
			opacity = 0.8,
			pointImage = "images/point_locked",
			firstTalentImage = "images/talent_special_small",
			talentImage = "images/talent_after"
		},
		[WIDGET_STATES.Unlocked] = {
			opacity = 1,
			pointImage = "images/point_default",
			talentImage = "images/talent_default_unlocked"
		}
	},
	special = {
		[WIDGET_STATES.Locked] = {
			opacity = 0.6,
			iconColor = "white",
			talentImage = "images/talent_special"
		},
		[WIDGET_STATES.CanUnlock] = {
			opacity = 0.8,
			iconColor = "white",
			talentImage = "images/talent_special"
		},
		[WIDGET_STATES.Unlocked] = {
			opacity = 1,
			iconColor = "pallet-yellow-idle",
			talentImage = "images/talent_special_unlocked"
		}
	}
}
TRANSITIONS = {
	fakeLegendaryImageSize = "768sp 432sp",
	fakeLegendaryFinalSize = "1920sp 1080sp",
	fakeLegendarySize = "650sp 432sp"
}
DEFAULT_TITLE_COLOR = "#7ef9ff"
TALENT_OTML_NODE = OTMLNode.fromTable({
	"1",
	"0.5"
})
VALID_ALTERNATE_TIMES = {
	"750ms,750ms -1 alternate",
	"850ms,850ms -1 alternate",
	"950ms,950ms -1 alternate"
}
