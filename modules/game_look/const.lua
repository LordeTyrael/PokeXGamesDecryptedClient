-- chunkname: @/assets/modules/game_look/const.klua

HoverTimes = {
	Disabled = -1,
	Slow = 6000,
	Default = 1000,
	Fast = 800,
	Instant = 200
}
OldHoverTimes = {
	[200] = "Instant",
	[800] = "Fast",
	[6000] = "Slow",
	[-1] = "Disabled",
	[1000] = "Default"
}
e_options = {
	{
		type = "combobox",
		key = "hoverDuration",
		default = "Default",
		text = tr("Delay to show item details"),
		tooltip = tr("It doesn't work on map items"),
		values = {
			{
				data = "Instant",
				text = tr("Instant")
			},
			{
				data = "Fast",
				text = tr("Fast")
			},
			{
				data = "Default",
				text = tr("Default")
			},
			{
				data = "Slow",
				text = tr("slow"):capitalize()
			},
			{
				data = "Disabled",
				text = tr("Disabled")
			}
		},
		callback = function(v)
			if type(v) == "number" then
				local data = OldHoverTimes[v]

				if v <= 200 and v >= 0 then
					data = "Default"
				end

				changeHoverTime(OldHoverTimes[v])

				return
			end

			changeHoverTime(v)
		end
	}
}
