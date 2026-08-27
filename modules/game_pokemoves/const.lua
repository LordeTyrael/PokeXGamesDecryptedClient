-- chunkname: @/assets/modules/game_pokemoves/const.klua

MOVE_SLOT_SIZE = math.round(dpunittopixels("32sp")) + math.round(dpunittopixels("1sp")) * 2 + math.round(dpunittopixels("1sp")) * 2
DetailsDisplay = {
	Instant = 5,
	Fast = 4,
	Default = 3,
	Slow = 2,
	CtrlOnly = 1,
	Disabled = 0
}
LabelDisplay = {
	Number = 2,
	Disabled = 0,
	Hotkey = 1
}
DetailsDelay = {}
DetailsDelay[DetailsDisplay.Slow] = 4000
DetailsDelay[DetailsDisplay.Default] = 2000
DetailsDelay[DetailsDisplay.Fast] = 500
e_settings = {
	{
		type = "combobox",
		key = "moves-details-display",
		text = tr("Details display"),
		tooltip = tr("Delay to display the moves details"),
		default = DetailsDisplay.Default,
		values = {
			{
				text = tr("Disabled"),
				data = DetailsDisplay.Disabled
			},
			{
				text = tr("Only by holding Ctrl"),
				data = DetailsDisplay.CtrlOnly
			},
			{
				text = tr("slow"):capitalize(),
				data = DetailsDisplay.Slow
			},
			{
				text = tr("Default"),
				data = DetailsDisplay.Default
			},
			{
				text = tr("Fast"),
				data = DetailsDisplay.Fast
			},
			{
				text = tr("Instant"),
				data = DetailsDisplay.Instant
			}
		},
		callback = function(v)
			onDetailsDisplayChange(v)
		end
	},
	{
		type = "combobox",
		key = "moves-label-type",
		text = tr("Labels' display"),
		default = LabelDisplay.Hotkey,
		values = {
			{
				text = tr("Disabled"),
				data = LabelDisplay.Disabled
			},
			{
				text = tr("Numbers"),
				data = LabelDisplay.Number
			},
			{
				text = tr("Hotkeys"),
				data = LabelDisplay.Hotkey
			}
		},
		callback = function(v)
			setMovesLabelType(v)
		end
	},
	{
		type = "checkbox",
		key = "moves-tooltips",
		default = true,
		text = tr("Show moves name"),
		tooltip = tr("Shows the name of the moves while hovering"),
		callback = function(v)
			onToggleTooltips(v)
		end
	}
}
