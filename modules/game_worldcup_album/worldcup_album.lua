-- chunkname: @/assets/modules/game_worldcup_album/worldcup_album.klua

local p_pokeAlbumWindow, p_pageLeft, p_pageRight, p_pageLeftNumberLabelShadow, p_pageLeftNumberLabel, p_pageRightNumberLabelShadow, p_pageRightNumberLabel
local p_opCode = AdditionalExtendedIds.WorldcupAlbum
local p_firstFrameIndex = 0
local p_pageFrameCount = 4
local p_currentIdentifier = "fifaCompletedCards"
local p_pokeList = {}
local p_totalCardsAmount = 0

function init()
	e_styler = g_styler:fork("worldcup_album")
	p_pokeAlbumWindow = e_styler:createWidget("WorldCupAlbumWindow", g_gameRootPanel)

	g_game.handleExtended(p_opCode, onReceiveOpCode)

	e_guarder = guarder.new(p_pokeAlbumWindow)

	e_guarder:connect(g_game, "onGameEnd", close)
	e_guarder:connect(LocalPlayer, "onPositionChange", close)
	p_pokeAlbumWindow:bindKeyPress("Left", prevPage)
	p_pokeAlbumWindow:bindKeyPress("Right", nextPage)

	p_pageLeftNumberLabelShadow = p_pokeAlbumWindow:getChildById("pageLeftNumberShadow")
	p_pageLeftNumberLabel = p_pokeAlbumWindow:getChildById("pageLeftNumber")
	p_pageRightNumberLabelShadow = p_pokeAlbumWindow:getChildById("pageRightNumberShadow")
	p_pageRightNumberLabel = p_pokeAlbumWindow:getChildById("pageRightNumber")
	p_pageLeft = p_pokeAlbumWindow:getChildById("pageLeft")
	p_pageRight = p_pokeAlbumWindow:getChildById("pageRight")

	for i = 1, p_pageFrameCount do
		e_styler:createWidget("PokemonFrame", p_pageLeft)
		e_styler:createWidget("PokemonFrame", p_pageRight)
	end
end

function terminate()
	g_game.unhandleExtended(p_opCode, onReceiveOpCode)
	e_guarder:destroy()
end

function onReceiveOpCode(params)
	local action = params.action

	if action == "cards-list" then
		p_currentIdentifier = params.identifier
		p_pokeList = params.cardsList
		p_totalCardsAmount = params.totalCardsAmount

		openPokeAlbumWindow()
	end
end

function openPokeAlbumWindow()
	onMovePage(0)
	p_pokeAlbumWindow:show()
	p_pokeAlbumWindow:raise()
	p_pokeAlbumWindow:focus()
end

function close()
	p_pokeAlbumWindow:hide()
end

function prevPage()
	onMovePage(-2 * p_pageFrameCount)
end

function nextPage()
	onMovePage(2 * p_pageFrameCount)
end

function onMovePage(indexDelta)
	p_firstFrameIndex = math.min(p_totalCardsAmount - p_pageFrameCount * 2, math.max(0, p_firstFrameIndex + indexDelta))

	local pageLeftNumber = math.floor(p_firstFrameIndex / p_pageFrameCount) + 1
	local pageRightNumber = pageLeftNumber + 1

	p_pageLeftNumberLabel:setText(pageLeftNumber)
	p_pageLeftNumberLabelShadow:setText(pageLeftNumber)
	p_pageRightNumberLabel:setText(pageRightNumber)
	p_pageRightNumberLabelShadow:setText(pageRightNumber)
	updatePages()
end

function updatePages()
	for i = 1, p_pageFrameCount do
		local portraitLeft = p_pageLeft:getChildByIndex(i)

		updateFrame(portraitLeft, i + p_firstFrameIndex)

		local portraitRight = p_pageRight:getChildByIndex(i)

		updateFrame(portraitRight, i + p_firstFrameIndex + p_pageFrameCount)
	end
end

function updateFrame(frame, id)
	if id > p_totalCardsAmount then
		frame:setVisible(false)

		return
	end

	frame:setVisible(true)

	if table.contains(p_pokeList, id) then
		frame:setImageSource("img/cards/" .. p_currentIdentifier .. "/" .. id)
	else
		frame:setImageSource("img/cards/" .. p_currentIdentifier .. "/0")
	end
end
