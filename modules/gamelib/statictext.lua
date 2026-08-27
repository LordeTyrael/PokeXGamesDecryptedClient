-- chunkname: @/assets/modules/gamelib/statictext.klua

local p_configByMode = {
	[MessageModes.Say] = {
		color = {
			g = 239,
			b = 0,
			r = 239
		},
		text = tr("says")
	},
	[MessageModes.Whisper] = {
		color = {
			g = 239,
			b = 0,
			r = 239
		},
		text = tr("whispers")
	},
	[MessageModes.Yell] = {
		color = {
			g = 239,
			b = 0,
			r = 239
		},
		text = tr("yells")
	},
	[MessageModes.MonsterSay] = {
		color = {
			g = 101,
			b = 0,
			r = 254
		}
	},
	[MessageModes.MonsterYell] = {
		color = {
			g = 101,
			b = 0,
			r = 254
		}
	},
	[MessageModes.BarkLow] = {
		color = {
			g = 101,
			b = 0,
			r = 254
		}
	},
	[MessageModes.BarkLoud] = {
		color = {
			g = 101,
			b = 0,
			r = 254
		}
	},
	[MessageModes.Spell] = {
		color = {
			g = 170,
			b = 0,
			r = 246
		}
	},
	[MessageModes.NpcFrom] = {
		color = {
			g = 149,
			b = 0,
			r = 255
		},
		text = tr("says")
	}
}

function StaticText:compose(mode, creatureName)
	local color, text = nil, ""
	local config = p_configByMode[mode]

	if config then
		color = config.color

		if config.text then
			text = string.format("%s %s:\n", creatureName, config.text)
		end
	else
		lError("Unknown speak type: %d, creature: %s, mode type: %s", mode, creatureName, type(mode))
	end

	self:setColor(color)

	return text
end
