-- chunkname: @/assets/modules/game_story/story.klua

StoryExtended = AdditionalExtendedIds.Story

local p_stories = {}
local p_playing = false
local p_sounds = {}
local p_nextPlay, p_story

function init()
	g_game.handleExtended(StoryExtended, playStory)

	e_styler = g_styler:fork("story")
	e_storyWindow = e_styler:createWidget("StoryWindow", g_gameRootPanel)

	e_storyWindow:bindKeyDown("Escape", onClickSkip)

	e_guarder = guarder.new(e_storyWindow)
	e_guarderEvents = guarder.new()
	e_storyImage = e_storyWindow:getChildById("storyImage")
	e_storyLabel = e_storyWindow:getChildById("storyLabel")

	e_guarder:connect(g_game, "onGameEnd", stop)
	e_guarder:connect(LocalPlayer, "onPositionChange", stop)
end

function terminate()
	g_game.unhandleExtended(StoryExtended)
	stop()
	e_guarder:destroy()
	e_guarderEvents:destroy()
end

function playStory(name)
	if not name then
		return
	end

	if p_playing then
		p_nextPlay = name

		stop()

		return
	end

	p_story = p_stories[name]

	if not p_story then
		lError("unable to play story " .. name)

		return
	end

	p_playing = true

	e_storyWindow:setOpacity(0)
	e_storyWindow:applyTransition("opacity", 1, p_story.fadeIn .. "ms")
	playMusic(p_story.music)

	local textSpeed = 40
	local time = 1 + p_story.fadeIn

	for i = 1, #p_story do
		local part = p_story[i]

		e_guarderEvents:scheduleEvent(function()
			e_storyImage:setImageSource("stories/" .. part.image)
			e_storyImage:setImageClip(part.imageClipI)

			local clip = part.imageClipF.x .. " " .. part.imageClipF.y .. " " .. part.imageClipF.width .. " " .. part.imageClipF.height

			e_storyImage:applyTransition("image-clip", clip, part.time .. "ms")
			e_storyLabel:setText(part.text)
			e_storyLabel:setOpacity(0)
			e_storyLabel:applyTransition("opacity", 1, "1s")
			e_guarderEvents:scheduleEvent(function()
				e_storyLabel:applyTransition("opacity", 0, "1s")
			end, part.time - 1000)

			if part.music then
				playMusic(part.music)
			end
		end, time)

		time = time + part.time
	end

	e_storyWindow:raiseActivate()
	e_guarderEvents:scheduleEvent(stop, time)
	g_game.sendExtended(StoryExtended, "time", time)
end

function playMusic(musicPath)
	g_sounds.pauseMusic()

	local music = g_sounds.playMusic(musicPath)

	if music then
		table.insert(p_sounds, music)
	end
end

function onClickSkip()
	local function yesFunc()
		stop()
	end

	local msgBox = UIMessageBox.displayYesNoBox("MessageBox", "xf128", tr("Are you sure you want to skip this story? You won't be able to see the story again."), yesFunc)

	msgBox:setDestroyOnLoseFocus(true)
end

function stop(name)
	if not p_playing then
		return
	end

	e_guarderEvents:releaseAll()
	g_sounds.stopMusic()
	g_sounds.playNextQueuedMusic()
	e_storyWindow:cancelTransitions()

	for _, sound in ipairs(p_sounds) do
		sound:stop()
	end

	p_sounds = {}

	if p_story then
		e_storyWindow:applyTransition("opacity", 0, p_story.fadeOut .. "ms")
		e_guarder:scheduleEvent(function()
			e_storyImage:setImageSource("")
			e_storyImage:cancelTransitions()
			e_storyImage:restartImageAnimation()
			e_storyLabel:setText("")
			e_storyWindow:hide()

			if p_nextPlay then
				playStory(p_nextPlay)

				p_nextPlay = nil
			end
		end, p_story.fadeOut)
	else
		e_storyImage:setImageSource("")
		e_storyLabel:setText("")
		e_storyWindow:hide()
	end

	g_game.sendExtended(StoryExtended, "end-story", 1)

	p_playing = false
end

function installStory(name, parts)
	p_stories[name] = parts
end
