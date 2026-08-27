-- chunkname: @/assets/modules/game_cinematics/cinematics.klua

local p_mainWindow, p_historySubtitle, p_synopsisText, p_coverImage, p_deniedImage, p_prevButton, p_nextButton, p_playButton
local p_opcode = AdditionalExtendedIds.Cinematics
local p_currentCinematicList, p_currentCinematicIndex, p_currentCinematicPanelId

function init()
	e_styler = g_styler:fork("cinematics")
	p_mainWindow = e_styler:createWidget("CinematicsWindow", g_gameRootPanel)

	p_mainWindow:bindKeyDown("Left", prevPage)
	p_mainWindow:bindKeyDown("Right", nextPage)

	e_guarder = guarder.new(p_mainWindow)

	e_guarder:connect(g_game, "onGameEnd", hide)
	g_game.handleExtended(p_opcode, onReceiveOpCode)

	p_historySubtitle = p_mainWindow:getChildById("historySubtitle")
	p_synopsisText = p_mainWindow:recursiveGetChildById("synopsisText")
	p_coverImage = p_mainWindow:getChildById("coverImage")
	p_deniedImage = p_coverImage:getChildById("deniedImage")
	p_prevButton = p_mainWindow:getChildById("prevButton")
	p_nextButton = p_mainWindow:getChildById("nextButton")
	p_playButton = p_mainWindow:getChildById("playButton")
end

function terminate()
	e_guarder:destroy()
	g_game.unhandleExtended(p_opcode, onReceiveOpCode)
end

function _parseCinematicsList(cinematicList, panelId, index)
	p_currentCinematicList = cinematicList
	p_currentCinematicPanelId = panelId
	index = index or 1

	loadCinematicIndex(index)
	show()
end

function onReceiveOpCode(params)
	local action = params.action

	if action == "cinematics-list" then
		_parseCinematicsList(params.cinematics, params.panelId, params.startIndex)
	end
end

function onClickPlay()
	if not p_currentCinematicIndex or not p_currentCinematicPanelId or not p_playButton:isEnabled() then
		return
	end

	g_game.sendExtended(p_opcode, "play-cinematic", p_currentCinematicPanelId, p_currentCinematicIndex)
	hide()
end

function onWindowKeyDown(widget, keyCode)
	if keyCode == KeyLeft then
		prevPage()
	elseif keyCode == KeyRight then
		nextPage()
	end
end

function prevPage()
	if not p_currentCinematicIndex then
		return
	end

	local toIndex = p_currentCinematicIndex - 1

	if toIndex < 1 then
		return
	end

	loadCinematicIndex(toIndex)
end

function nextPage()
	if not p_currentCinematicIndex then
		return
	end

	local toIndex = p_currentCinematicIndex + 1

	if toIndex > #p_currentCinematicList then
		return
	end

	loadCinematicIndex(toIndex)
end

function loadCinematicIndex(index)
	local cinematic = p_currentCinematicList[index]

	if not cinematic then
		return
	end

	p_prevButton:setEnabled(index > 1)
	p_nextButton:setEnabled(index < #p_currentCinematicList)

	p_currentCinematicIndex = index

	setTitle(cinematic.title)
	setSubtitle(cinematic.subtitle)
	setDenied(not cinematic.blocked)
	setCoverImage(cinematic.image)
	setSynopsisText(cinematic.synopsis)
end

function show()
	p_mainWindow:show()
	p_mainWindow:raise()
	p_mainWindow:focus()
end

function hide()
	p_mainWindow:hide()

	p_currentCinematicList = nil
	p_currentCinematicIndex = nil
end

function setTitle(text)
	p_mainWindow:setText(text)
end

function setSubtitle(text)
	p_historySubtitle:setText(text)
end

function setCoverImage(path)
	p_coverImage:setImageSource("images/covers/" .. path)
end

function setSynopsisText(text)
	p_synopsisText:setText(text)
end

function setDenied(state)
	p_deniedImage:setVisible(not state)
	p_playButton:setEnabled(state)
end
