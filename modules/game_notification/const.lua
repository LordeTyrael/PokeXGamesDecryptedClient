-- chunkname: @/assets/modules/game_notification/const.klua

TimeLapsedEvent = {
	Hours = 3,
	Minutes = 2,
	Now = 1
}
ProfessionNotifications = {
	None = 3,
	All = 2,
	Others = 1
}
e_timeLapsedTexts = {
	[TimeLapsedEvent.Now] = {
		nextEventDelay = 60000,
		nextEvent = TimeLapsedEvent.Minutes,
		text = tr("Just now")
	},
	[TimeLapsedEvent.Minutes] = {
		nextEventDelay = 60000,
		nextEvent = function(t)
			if t < 3600 then
				return TimeLapsedEvent.Minutes
			else
				return TimeLapsedEvent.Hours
			end
		end,
		text = function(t)
			t = math.floor(t / 60)

			if t == 1 then
				return string.format(tr("%d minute ago"), t)
			else
				return string.format(tr("%d minutes ago"), t)
			end
		end
	},
	[TimeLapsedEvent.Hours] = {
		nextEventDelay = 3600000,
		nextEvent = TimeLapsedEvent.Hours,
		text = function(t)
			t = math.floor(t / 3600)

			if t == 1 then
				return string.format(tr("%d hour ago"), t)
			else
				return string.format(tr("%d hours ago"), t)
			end
		end
	}
}
e_notificationSettings = {}

local notificationCategories = {
	{
		key = "tournament",
		text = tr("Tournament")
	},
	{
		key = "party-invite",
		text = tr("Party invite")
	},
	{
		key = "market",
		text = tr("Market"),
		callback = function(v)
			g_settings.set("notification-ignore-market-sell", v)
			g_settings.set("notification-ignore-market-offer", v)
			g_settings.set("notification-ignore-market-request", v)
		end
	},
	{
		text = "Pokémon Park",
		key = "pokemon-park"
	},
	{
		key = "golden-arena",
		text = tr("Golden Arena")
	},
	{
		key = "invasion",
		text = tr("Invasions")
	},
	{
		key = "field-guardians",
		text = tr("Field Guardians")
	},
	{
		type = "combobox",
		key = "super-resources",
		text = tr("Super Resources"),
		default = ProfessionNotifications.Others,
		values = {
			{
				text = tr("Other Professions"),
				data = ProfessionNotifications.Others
			},
			{
				text = tr("All"),
				data = ProfessionNotifications.All
			},
			{
				text = tr("None"),
				data = ProfessionNotifications.None
			}
		}
	}
}

for _, ignore in ipairs(notificationCategories) do
	local ignoreSetting = {
		key = "notification-ignore-" .. ignore.key,
		text = ignore.text,
		type = ignore.type or "checkbox",
		default = ignore.default or false,
		values = ignore.values,
		callback = ignore.callback
	}

	table.insert(e_notificationSettings, ignoreSetting)
end
