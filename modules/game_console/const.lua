-- chunkname: @/assets/modules/game_console/const.klua

SpeakTypesSettings = {
	none = {},
	spell = {
		color = "#FFFF00",
		default = true,
		hideInConsole = true,
		speakType = MessageModes.Say
	},
	say = {
		color = "#FFFF00",
		default = true,
		hidePreview = true,
		speakType = MessageModes.Say
	},
	whisper = {
		color = "#FFFF00",
		default = true,
		hidePreview = true,
		speakType = MessageModes.Whisper
	},
	yell = {
		color = "#FFFF00",
		default = true,
		hidePreview = true,
		speakType = MessageModes.Yell
	},
	broadcast = {
		color = "#F55E5E",
		speakType = MessageModes.GamemasterPrivateFrom
	},
	private = {
		color = "#5FF7F7",
		private = true,
		speakType = MessageModes.PrivateFrom
	},
	privateRed = {
		color = "#F55E5E",
		private = true,
		speakType = MessageModes.GamemasterTo
	},
	antiTheftMessage = {
		color = "#F55E5E",
		private = true,
		hidePreview = true,
		speakType = MessageModes.GamemasterTo
	},
	privatePlayerToPlayer = {
		color = "#9F9DFD",
		private = true,
		speakType = MessageModes.PrivateTo
	},
	privatePlayerToNpc = {
		npcChat = true,
		private = true,
		color = "#9F9DFD",
		highlight = "#1f9ffe",
		speakType = MessageModes.NpcTo
	},
	privateNpcToPlayer = {
		npcChat = true,
		private = true,
		color = "#5FF7F7",
		highlight = "#1f9ffe",
		speakType = MessageModes.NpcFrom
	},
	npc = {
		color = "#FF9500",
		hidePreview = true,
		default = true,
		highlight = "#FE6500",
		speakType = MessageModes.NpcFrom
	},
	channelYellow = {
		color = "#FFFF00",
		speakType = MessageModes.Channel
	},
	channelWhite = {
		color = "#FFFFFF",
		speakType = MessageModes.ChannelManagement
	},
	channelRed = {
		color = "#F55E5E",
		speakType = MessageModes.GamemasterChannel
	},
	channelOrange = {
		color = "#FE6500",
		speakType = MessageModes.ChannelHighlight
	},
	monsterSay = {
		color = "#FE6500",
		hideInConsole = true,
		speakType = MessageModes.MonsterSay
	},
	monsterYell = {
		color = "#FE6500",
		hideInConsole = true,
		speakType = MessageModes.MonsterYell
	},
	rvrAnswerFrom = {
		color = "#F55E5E",
		speakType = MessageModes.RVRAnswer
	},
	rvrAnswerTo = {
		color = "#F55E5E",
		speakType = MessageModes.RVRAnswer
	},
	rvrContinue = {
		color = "#FFFF00",
		speakType = MessageModes.RVRContinue
	}
}
SpeakTypes = {
	[MessageModes.Say] = SpeakTypesSettings.say,
	[MessageModes.Whisper] = SpeakTypesSettings.whisper,
	[MessageModes.Yell] = SpeakTypesSettings.yell,
	[MessageModes.GamemasterBroadcast] = SpeakTypesSettings.broadcast,
	[MessageModes.PrivateFrom] = SpeakTypesSettings.private,
	[MessageModes.GamemasterPrivateFrom] = SpeakTypesSettings.privateRed,
	[MessageModes.NpcTo] = SpeakTypesSettings.privatePlayerToNpc,
	[MessageModes.Channel] = SpeakTypesSettings.channelYellow,
	[MessageModes.ChannelManagement] = SpeakTypesSettings.channelWhite,
	[MessageModes.GamemasterChannel] = SpeakTypesSettings.channelRed,
	[MessageModes.ChannelHighlight] = SpeakTypesSettings.channelOrange,
	[MessageModes.MonsterSay] = SpeakTypesSettings.monsterSay,
	[MessageModes.MonsterYell] = SpeakTypesSettings.monsterYell,
	[MessageModes.RVRChannel] = SpeakTypesSettings.channelWhite,
	[MessageModes.RVRContinue] = SpeakTypesSettings.rvrContinue,
	[MessageModes.RVRAnswer] = SpeakTypesSettings.rvrAnswerFrom,
	[MessageModes.Spell] = SpeakTypesSettings.spell,
	[MessageModes.NpcFrom] = SpeakTypesSettings.npc,
	[MessageModes.BarkLow] = SpeakTypesSettings.none,
	[MessageModes.BarkLoud] = SpeakTypesSettings.none
}
SayModes = {
	{
		icon = "/assets/images_ui/game/console/whisper",
		speakTypeDesc = "whisper"
	},
	{
		icon = "/assets/images_ui/game/console/say",
		speakTypeDesc = "say"
	},
	{
		icon = "/assets/images_ui/game/console/yell",
		speakTypeDesc = "yell"
	}
}
ChatStatus = {
	Active = 1,
	Hidden = 0
}
MAX_HISTORY = 500
MAX_LINES = 100
MAX_LINES_GM = 500
e_emoticons = {
	{
		name = "troll",
		id = 403
	},
	{
		name = "alone",
		id = 410
	},
	{
		name = "face",
		id = 409
	},
	{
		name = "yao",
		id = 408
	},
	{
		name = "smile",
		command = ":)",
		id = 171
	},
	{
		name = "happy",
		command = ":D",
		id = 184
	},
	{
		name = "sad",
		command = ":(",
		id = 170
	},
	{
		name = "angry",
		command = ":@",
		id = 169
	},
	{
		name = "exclamation",
		command = "!",
		id = 174
	},
	{
		name = "question",
		command = "?",
		id = 166
	},
	{
		name = "idea",
		id = 165
	},
	{
		name = "dollar",
		command = "$",
		id = 172
	},
	{
		name = "ellipsis",
		command = "...",
		id = 167
	},
	{
		name = "lol",
		id = 180
	},
	{
		name = "yes",
		id = 176
	},
	{
		name = "no",
		id = 177
	},
	{
		name = "go",
		id = 178
	},
	{
		name = "neutral",
		command = ":l",
		id = 183
	},
	{
		name = "nauseated",
		command = ":S",
		id = 168
	},
	{
		name = "damn",
		id = 173
	},
	{
		name = "pikachu",
		id = 182
	},
	{
		name = "pb",
		id = 179
	},
	{
		name = "wow",
		command = "O.o",
		id = 187
	},
	{
		name = "xD",
		id = 186
	}
}
ConsoleNotificationDisplay = {
	Default = 1,
	TopRight = 4,
	TopLeft = 3,
	BottomRight = 2,
	BottomLeft = 1,
	Disabled = 0
}
p_settings = {
	{
		text = tr("Chat")
	},
	{
		type = "checkbox",
		key = "chatAlwaysActive",
		default = false,
		hiddenOnMobile = true,
		text = tr("Chat always active"),
		tooltip = tr("Chat will show up if any key that generates text is pressed"),
		callback = function(v, oldv)
			updateChatAlwaysActive()
		end
	},
	{
		type = "checkbox",
		default = true,
		key = "showInfoMessagesInChat",
		text = tr("Show info messages in chat")
	},
	{
		type = "checkbox",
		default = true,
		key = "showEventMessagesInChat",
		text = tr("Show event messages in chat")
	},
	{
		type = "checkbox",
		default = true,
		key = "showStatusMessagesInChat",
		text = tr("Show status messages in chat")
	},
	{
		type = "checkbox",
		default = true,
		key = "showTimestampsInChat",
		text = tr("Show timestamps in chat")
	},
	{
		type = "checkbox",
		default = true,
		key = "showLevelsInChat",
		text = tr("Show levels in chat")
	},
	{
		type = "checkbox",
		key = "autoOpenPrivateChannel",
		default = true,
		text = tr("Automatically open private message channels"),
		tooltip = tr("Automatically opens private message channels with players who message you")
	},
	{
		type = "checkbox",
		key = "privateMessageFromFriends",
		default = false,
		text = tr("Only receive private message from friends"),
		tooltip = tr("Private messages from players that are not in your friends list or that you don't have an open chat will not be shown")
	},
	{
		type = "checkbox",
		default = false,
		key = "ignorePrivateMessages",
		text = tr("Ignore all private messages")
	},
	{
		type = "checkbox",
		key = "hideChatPreview",
		default = false,
		text = tr("Hide all message previews"),
		dependencies = {
			legacyInterface = false
		}
	},
	{
		type = "combobox",
		key = "consoleNotificationDisplay",
		text = tr("New messages notification"),
		tooltip = tr("By default, it only works for private tabs.\nYou can enable it for different tabs by changing its settings (right mouse button on the desired tab)."),
		default = ConsoleNotificationDisplay.Default,
		values = {
			{
				text = tr("Disabled"),
				data = ConsoleNotificationDisplay.Disabled
			},
			{
				text = tr("Bottom Left"),
				data = ConsoleNotificationDisplay.BottomLeft
			},
			{
				text = tr("Bottom Right"),
				data = ConsoleNotificationDisplay.BottomRight
			},
			{
				text = tr("Top Left"),
				data = ConsoleNotificationDisplay.TopLeft
			},
			{
				text = tr("Top Right"),
				data = ConsoleNotificationDisplay.TopRight
			}
		},
		dependencies = {
			legacyInterface = false
		},
		callback = function(v)
			onChangeNotificationDisplay(v)
		end
	}
}
Channels = {
	GameGlobalEn = 80,
	GameGlobalEs = 81,
	GameGlobalPl = 71,
	GameGlobalPt = 69,
	Help = 8,
	GlobalTrade = 6,
	Trade = 5
}
Links = {
	[Channels.Trade] = "https://support.pokexgames.com/#/rules",
	[Channels.GlobalTrade] = "https://support.pokexgames.com/#/rules",
	[Channels.Help] = "https://support.pokexgames.com/#/rules",
	[Channels.GameGlobalPt] = "https://support.pokexgames.com/#/rules",
	[Channels.GameGlobalPl] = "https://support.pokexgames.com/#/rules",
	[Channels.GameGlobalEs] = "https://support.pokexgames.com/#/rules",
	[Channels.GameGlobalEn] = "https://support.pokexgames.com/#/rules"
}
IntroductionMessages = {
	[Channels.Trade] = tr("Welcome to the Trade Center Channel! Here, you can trade items and Pokémon with other players or find teammates for quests and hunting. Check out the channel rules here: %s"),
	[Channels.GlobalTrade] = tr("Welcome to the Global Trade Center Channel! Here, you can advertise items and Pokémon for all servers or find teammates for quests and hunting. Check out the channel rules here: %s"),
	[Channels.Help] = tr("Welcome to the Help Channel! Feel free to ask any questions about rules, game mechanics, systems, or overall gameplay. Check out the channel rules here: %s"),
	[Channels.GameGlobalPt] = tr("Welcome to the Global Game-Chat PT-BR Channel! This is the place for Portuguese-speaking players to chat, ask for tips, and share spoilers. Please be respectful to everyone. Check out the channel rules here: %s"),
	[Channels.GameGlobalPl] = tr("Welcome to the Global Game-Chat PL Channel! This is the place for Polish-speaking players to chat, ask for tips, and share spoilers. Please be respectful to everyone. Check out the channel rules here: %s"),
	[Channels.GameGlobalEs] = tr("Welcome to the Global Game-Chat ESP Channel! This is the place for Spanish-speaking players to chat, ask for tips, and share spoilers. Please be respectful to everyone. Check out the channel rules here: %s"),
	[Channels.GameGlobalEn] = tr("Welcome to the Global Game-Chat ENG Channel! This is the place for English-speaking players to chat, ask for tips, and share spoilers. Please be respectful to everyone. Check out the channel rules here: %s")
}
AntiTheftPrivateMessages = {
	MinimumLevel = 30,
	UnderMinLevel = {
		tr("Exercise caution when low-level players make requests for Pokémon or items."),
		tr("As low-level players often have limited resources, be wary of any inconsistent offers you may receive.")
	},
	OverMinLevel = {
		tr("This player is not on your friend list. Be extra cautious of proposals that seem overly advantageous."),
		tr("Exercise caution when sharing personal information with other players. Some may use your information to scam or harm you."),
		tr("Avoid clicking on suspicious links. These could contain malware or other harmful software that could damage your computer or steal your information."),
		tr("To ensure safe and efficient World Trade, it is mandatory to have a Game Master to assist and supervise the process. For further information, please contact our support team (CTRL + R).")
	}
}
