-- chunkname: @/assets/modules/game_sounds/sounds.klua

local MIN_AUDIBLE_DISTANCE = 0
local MAX_AUDIBLE_DISTANCE = 10
local p_soundsVolume = 1
local p_sounds = {}
local p_sounds3D = {}
local p_soundsVar = {}

function init()
	e_guarderEvents = guarder.new()
	e_guarder = guarder.new(e_guarderEvents)

	e_guarder:connect(g_game, "onGameEnd", offline)
	e_guarder:connect(g_game, "onWatchEnd", offline)
	e_guarder:connect(g_game, "onTalk", onTalk)
	e_guarder:connect(g_game, "onTextMessage", onTextMessage)
	e_guarder:connect(g_map, "onEffectAppear", onEffectAppear)
	e_guarder:connect(g_map, "onMissileAppear", onMissileAppear)
	e_guarder:connect(LocalPlayer, "onPositionChange", _onPositionChange)
	modules.menu_options.registerOptions(tr("Volume"), tr("Audio"), e_settings)
end

function terminate()
	modules.menu_options.unregisterOptions(tr("Volume"), tr("Audio"), e_settings)
	e_guarder:destroy()
end

function offline()
	e_guarderEvents:releaseAll()
	g_sounds.clearMusicQueue(MusicChannels.Environment)
	g_sounds.haltSoundEffects()

	p_sounds3D = {}
	p_soundsVar = {}
end

function onTalk(name, level, mode, text, channelId, pos)
	if name == g_localPlayer:getName() then
		pos = nil
	elseif pos and pos.z ~= g_localPlayer:getPosition().z then
		return
	end

	for sfx in values(e_talks) do
		if sfx.mode and sfx.mode == mode and sfx.name and sfx.text then
			text = text:lower()

			local hasText

			if type(sfx.text) == "table" then
				for sfxText in ivalues(sfx.text) do
					if string.find(text, sfxText) then
						hasText = true

						break
					end
				end
			elseif string.find(text, sfx.text) then
				hasText = true
			end

			if hasText then
				local file = string.format("%s/%s", sfx.path or "abilities", getSoundName(sfx))

				if not sfx.delay then
					playSound(file, sfx.gain, pos)
				else
					e_guarderEvents:scheduleEvent(function()
						playSound(file, sfx.gain, pos)
					end, sfx.delay)
				end

				break
			end
		end
	end
end

function onTextMessage(mode, text)
	for sfx in values(e_textMessages) do
		if sfx.mode and sfx.mode == mode and sfx.name and sfx.text then
			text = text:lower()

			local hasText

			if type(sfx.text) == "table" then
				for _, sfxText in ipairs(sfx.text) do
					if string.find(text, sfxText) then
						hasText = true

						break
					end
				end
			elseif string.find(text, sfx.text) then
				hasText = true
			end

			if hasText then
				local file = string.format("%s/%s", sfx.path or "effects", getSoundName(sfx))

				local function func()
					playSound(file, sfx.gain)
				end

				if not sfx.delay then
					func()
				else
					e_guarder:scheduleEvent(func, sfx.delay)
				end

				break
			end
		end
	end
end

function onEffectAppear(effect, pos)
	if pos.z ~= g_localPlayer:getPosition().z then
		return
	end

	local id = effect:getId()

	for effect in values(e_effects) do
		local found = type(effect.id) == "table" and _.contains(effect.id, id) or effect.id == id

		if found then
			playSoundEffect(effect.sfx, pos)

			return
		end
	end
end

function onMissileAppear(missile, pos)
	if pos.z ~= g_localPlayer:getPosition().z then
		return
	end

	local id = missile:getId()
	local sfx = e_missiles[id]

	if not sfx then
		return
	end

	local path = (sfx.path or "missiles") .. "/"
	local file = path .. getSoundName(sfx)

	playSound(file, sfx.gain, pos)
end

function onAppear(creature)
	local name = creature:getName()

	if creature:isMonster() then
		local file = "pokemon/" .. name

		playSound(file, 0.2, 3)
	end
end

function onDisappear(creature)
	return
end

function onMeleeAttack(attackerId, targetId)
	local attacker = g_map.getCreatureById(attackerId)

	if attacker then
		local name = attacker:getName()
		local sfx = e_attacks[name] or e_attacks.default

		if sfx and sfx.name then
			local path = (sfx.path or "attacks") .. "/"
			local file = path .. getSoundName(sfx)

			playSound(file, sfx.gain, attacker:getPosition(), sfx.replace)
		end
	end
end

function playSound(file, gain, pos, replace, duration, translate)
	file = e_soundEffectsOld[file] or file

	if translate then
		local language = g_app.getLanguage()

		if language ~= "en-US" then
			local newFile = file .. "_" .. language
			local checkFile = "/assets/sounds/" .. newFile

			if g_resources.guessFileExists(checkFile, "ogg") then
				file = newFile
			end
		end
	end

	local playingSound = p_sounds[file]

	if playingSound then
		if replace then
			local sound = playingSound.sound

			if sound then
				if type(replace) == "table" and replace.fadeOut then
					sound:setFadeOut(sound:getTotalTime() * replace.fadeOut)
				else
					sound:halt()
				end
			end

			playingSound = nil
		elseif g_clock.millis() < playingSound.start + 200 then
			return
		end
	end

	if not playingSound then
		playingSound = {
			start = g_clock.millis()
		}
		p_sounds[file] = playingSound
	end

	local sound = g_sounds.asyncPlaySoundEffectEx(file, gain and gain * p_soundsVolume or p_soundsVolume)

	if sound then
		if pos then
			_setSoundPosition(sound, pos)
			_.push(p_sounds3D, {
				sound = sound,
				pos = pos
			})
		end

		if duration and duration ~= 0 then
			sound:setLooping(true)

			if duration > 0 then
				e_guarderEvents:scheduleEvent(function()
					sound:halt()
				end, duration)
			end
		end

		playingSound.start = g_clock.millis()
		playingSound.sound = sound

		connect(sound, "onPlayEnd", function(self)
			if p_sounds[file] and p_sounds[file].sound == self then
				p_sounds[file] = nil
			end

			if pos then
				_.pull(p_sounds3D, _.findWhere(p_sounds3D, {
					sound = self
				}))
			end
		end)
	else
		p_sounds[file] = nil
	end
end

function stopSound()
	for file, info in pairs(p_sounds) do
		info.sound:halt()
	end
end

function playInterfaceSound(file, gain, delay)
	gain = gain or 1

	local function playFunc()
		g_sounds.asyncPlaySoundEffectEx("ui/" .. file, g_sounds.getInterfaceVolume() * gain)
	end

	if delay then
		e_guarder:scheduleEvent(playFunc, delay)
	else
		playFunc()
	end
end

function playSoundEffect(sfx, pos)
	if type(sfx) ~= "table" then
		sfx = {
			name = sfx
		}
	elseif sfx.sfxs then
		for sfx in values(sfx.sfxs) do
			playSoundEffect(sfx, pos)
		end

		return
	end

	local path = (sfx.path or "effects") .. "/"
	local file = path .. getSoundName(sfx)

	local function func()
		playSound(file, sfx.gain, pos, sfx.replace)
	end

	if sfx.delay then
		e_guarderEvents:scheduleEvent(func, sfx.delay)
	else
		func()
	end
end

function queueMusic(file, gain, fade, channel)
	gain = gain or 1
	file = e_musicsOld[file] or file
	gain = e_musics[file] and e_musics[file].gain and gain * e_musics[file].gain or gain

	g_sounds.queueMusicEx(file, gain, fade, channel)
end

function setSoundsVolume(volume)
	p_soundsVolume = volume
end

function getSoundName(soundInfo)
	local soundName = soundInfo.name

	if not soundInfo.vars then
		return soundName
	else
		local var
		local noRepeat = soundInfo.vars > 2

		if noRepeat and p_soundsVar[soundName] then
			local lastVar = p_soundsVar[soundName]
			local vars = {}

			for i = 1, soundInfo.vars do
				if i ~= lastVar then
					table.insert(vars, i)
				end
			end

			var = vars[math.random(1, #vars)]
		else
			var = math.random(1, soundInfo.vars)
		end

		if noRepeat then
			p_soundsVar[soundName] = var
		end

		return string.format("%s_%.2d", soundName, var)
	end
end

function getSoundsVolume()
	return p_soundsVolume
end

function _setSoundPosition(sound, pos, playerPos)
	if not playerPos then
		local cameraPos = g_gameMapPanel:getCameraPosition()

		if not cameraPos then
			return
		end

		playerPos = cameraPos
	end

	local distance = math.max(math.abs(playerPos.x - pos.x), math.abs(playerPos.y - pos.y)) - 1

	distance = math.max(0, distance)

	local normalizedDistance = math.clamp((distance - MIN_AUDIBLE_DISTANCE) / MAX_AUDIBLE_DISTANCE, 0, 1)
	local deltaPos = {
		x = pos.x - playerPos.x,
		y = pos.y - playerPos.y
	}
	local angle = distance > 0 and math.atan2(-deltaPos.y / distance, deltaPos.x / distance) or math.pi / 2

	sound:setPosition(angle, normalizedDistance)
end

function _onPositionChange(self, pos)
	for sfx in values(p_sounds3D) do
		if sfx.sound and sfx.sound:isPlaying() then
			_setSoundPosition(sfx.sound, sfx.pos, pos)
		end
	end
end

g_game.playSound = playSound
g_game.stopSound = stopSound
g_game.playInterfaceSound = playInterfaceSound
g_game.playSoundEffect = playSoundEffect
g_game.queueMusic = queueMusic
g_game.getSoundsVolume = getSoundsVolume
g_game.setSoundsVolume = setSoundsVolume
