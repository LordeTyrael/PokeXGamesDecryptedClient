-- chunkname: @/assets/modules/game_hotkeys/const.klua

e_settings = {
	{
		default = true,
		key = "turnPokemon",
		type = "checkbox",
		text = tr("Turn Pokémon when turning character")
	}
}
e_chatSettings = {
	{
		key = "activateHotkeysTyping",
		default = false,
		type = "checkbox",
		text = tr("Activate hotkeys while typing in chat"),
		callback = function(v)
			e_activateHotkeysTyping = v
		end
	}
}
TypableKeys = {
	"Space",
	"Divide",
	"Multiply",
	"Minus",
	"Plus",
	"Bar"
}
NumLockTypableKeys = {
	"Period"
}
BypassableTextEditKeys = {
	"Up",
	"Down",
	"Left",
	"Right"
}
TextEditKeys = {
	"Backspace",
	"Delete",
	"Ctrl+Left",
	"Ctrl+Right",
	"Home",
	"End",
	"Ctrl+Home",
	"Ctrl+End",
	"Ctrl+A",
	"Shift+Home",
	"Shift+End",
	"Shift+Left",
	"Shift+Right",
	"Ctrl+Shift+Left",
	"Ctrl+Shift+Right",
	"Ctrl+Shift+Home",
	"Ctrl+Shift+End",
	"Ctrl+C",
	"Ctrl+V",
	"Ctrl+X",
	"Ctrl+Y",
	"Ctrl+Z",
	"Ctrl+Insert",
	"Shift+Delete",
	"Shift+Insert"
}
OldCommands = {
	{
		action = "pokestop",
		text = "!pokestop"
	},
	{
		action = "fightoffensive",
		text = "!offensive"
	},
	{
		action = "fightbalanced",
		text = "!balanced"
	},
	{
		action = "fightdefensive",
		text = "!defensive"
	},
	{
		action = "autowalk",
		text = "!walk"
	},
	{
		action = "turnpokemonnorth",
		text = "t1"
	},
	{
		action = "turnpokemoneast",
		text = "t2"
	},
	{
		action = "turnpokemonsouth",
		text = "t3"
	},
	{
		action = "turnpokemonwest",
		text = "t4"
	},
	{
		action = "flyhigher",
		text = "h1"
	},
	{
		action = "flylower",
		text = "h2"
	}
}

for i = 1, 12 do
	_.push(OldCommands, {
		text = string.format("m%d", i),
		action = string.format("spell%.2d", i)
	})
end

HOTKEY_BIT_GAME = 1
HOTKEY_BIT_TEXTEDIT = 2
HOTKEY_BIT_CONSOLE = 4
HOTKEY_PRESET_DEFAULT = 1
HOTKEY_PRESET_LEGACY = 2
HOTKEY_PROFILE_LIMIT = 30
HIDE_CALLBACK_DURATION = 30000
