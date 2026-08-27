-- chunkname: @/assets/modules/game_poke_album/poke_album.klua

local p_pokeAlbumWindow
local p_opCode = AdditionalExtendedIds.PokeAlbum
local p_firstFrameIndex = 0
local p_pageFrameCount = 9
local p_pokeList = {}
local p_hidePokedexNumber, p_countLabel, p_pageLeft, p_pageRight, p_pageLeftNumberLabel, p_pageRightNumberLabel
local p_currentTheme = "default"
local p_elements = {
	"normal",
	"fire",
	"water",
	"grass",
	"electric",
	"ice",
	"fighting",
	"poison",
	"ground",
	"flying",
	"psychic",
	"bug",
	"rock",
	"ghost",
	"dragon",
	nil,
	nil,
	"steel",
	"dark",
	"crystal",
	"no_element",
	"fairy"
}

function init()
	e_styler = g_styler:fork("poke_album")
	p_pokeAlbumWindow = e_styler:createWidget("PokeAlbumWindow", g_gameRootPanel)
	e_guarder = guarder.new(p_pokeAlbumWindow)
	p_countLabel = p_pokeAlbumWindow:getChildById("count")
	p_pageLeftNumberLabel = p_pokeAlbumWindow:getChildById("pageLeftNumber")
	p_pageRightNumberLabel = p_pokeAlbumWindow:getChildById("pageRightNumber")
	p_pageLeft = p_pokeAlbumWindow:getChildById("pageLeft")
	p_pageRight = p_pokeAlbumWindow:getChildById("pageRight")

	p_pokeAlbumWindow:bindKeyPress("Left", prevPage)
	p_pokeAlbumWindow:bindKeyPress("Right", nextPage)

	for i = 1, p_pageFrameCount do
		e_styler:createWidget("PokemonFrame", p_pageLeft)
		e_styler:createWidget("PokemonFrame", p_pageRight)
	end

	e_guarder:connect(g_game, "onGameEnd", close)
	e_guarder:connect(LocalPlayer, "onPositionChange", close)
	g_game.handleExtended(p_opCode, onReceiveOpCode)
end

function terminate()
	g_game.unhandleExtended(p_opCode, onReceiveOpCode)
	e_guarder:destroy()
end

function onReceiveOpCode(info)
	p_firstFrameIndex = 0
	p_pokeList = info.pokemons
	p_hidePokedexNumber = info.hidePokedexNumber

	updateTheme(info.theme)
	openPokeAlbumWindow()
end

function updateTheme(theme)
	p_currentTheme = theme or "default"

	p_pokeAlbumWindow:setImageSource(string.format("themes/%s/album", p_currentTheme))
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
	p_firstFrameIndex = p_firstFrameIndex + indexDelta

	if p_firstFrameIndex >= #p_pokeList then
		p_firstFrameIndex = 0
	elseif p_firstFrameIndex < 0 then
		p_firstFrameIndex = math.ceil(#p_pokeList / indexDelta) * indexDelta
	end

	local pageLeftNumber = math.floor(p_firstFrameIndex / p_pageFrameCount) + 1
	local pageRightNumber = pageLeftNumber + 1

	p_pageLeftNumberLabel:setText(pageLeftNumber)
	p_pageRightNumberLabel:setText(pageRightNumber)
	updatePages()
	updateCount()
end

function updatePages()
	for i = 1, p_pageFrameCount do
		local portraitLeft = p_pageLeft:getChildByIndex(i)

		if portraitLeft then
			updateFrame(portraitLeft, i + p_firstFrameIndex)
		end

		local portraitRight = p_pageRight:getChildByIndex(i)

		if portraitRight then
			updateFrame(portraitRight, i + p_firstFrameIndex + p_pageFrameCount)
		end
	end
end

function updateFrame(frame, id)
	if id > #p_pokeList then
		frame:setVisible(false)

		return
	end

	frame:setVisible(true)

	local data = p_pokeList[id]
	local str = string.format("%03d %s", id, data.name)

	if p_hidePokedexNumber then
		str = data.name
	end

	frame:child("name"):setText(str)
	frame:setImageSource(string.format("themes/%s/frame", p_currentTheme))

	local enabled = data.enabled

	if not enabled then
		frame:getChildById("background"):setImageSource(string.format("themes/%s/unknown", p_currentTheme))
	else
		frame:getChildById("background"):setImageSource(string.format("themes/%s/elements/%s", p_currentTheme, p_elements[data.element]))
	end

	if enabled then
		frame:getChildById("pokemon"):setImageSource(gameutil.getPokeImage(data.id, data.shinyId))
	else
		frame:getChildById("pokemon"):setImageSource()
	end
end

function updateCount()
	local visible = math.floor(#p_pokeList / (2 * p_pageFrameCount)) * (2 * p_pageFrameCount) == p_firstFrameIndex
	local count = 0

	for i = 1, #p_pokeList do
		if p_pokeList[i].enabled then
			count = count + 1
		end
	end

	p_countLabel:setText("Pokémon\n" .. count .. " / " .. #p_pokeList)
	p_countLabel:setVisible(visible)
end
