-- chunkname: @/assets/modules/translation/const.klua

PunctuationConfig = {
	{
		languages = {
			"zh-CN",
			"ja-JP"
		},
		chars = {
			。 = ".",
			？ = "?",
			！ = "!"
		}
	}
}
InvalidCharsConfig = {
	default = {
		"，",
		"、",
		"。",
		"！",
		"？",
		"；",
		"：",
		"“",
		"”",
		"‘",
		"’",
		"《",
		"》",
		"【",
		"】",
		"…",
		"（",
		"）",
		"\t"
	},
	{
		languages = {
			"zh-CN",
			"ja-JP"
		},
		chars = {
			"\t"
		}
	}
}
ErrorLevel = {
	High = 3,
	Medium = 2,
	Low = 1
}
ErrorSeverity = {
	[ErrorLevel.Low] = tr("Low"),
	[ErrorLevel.Medium] = tr("Medium"),
	[ErrorLevel.High] = tr("High")
}
ErrorColor = {
	[ErrorLevel.Low] = "green",
	[ErrorLevel.Medium] = "yellow",
	[ErrorLevel.High] = "red"
}
SpacesChar = {
	["\t"] = true,
	["\f"] = true,
	["\v"] = true,
	["\r"] = true,
	[" "] = true
}
ContextTooltip = tr("%d words from all sentences\n%d words from unique sentences")
NearLanguageTooltip = tr("This text is a similar match from the reference language.")
PhraseSpellError = tr("Phrase spell error.")
TranslationSpellError = tr("Translation spell error.")
SpellError = tr("Spell error")
