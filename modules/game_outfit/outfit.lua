-- chunkname: @/assets/modules/game_outfit/outfit.klua

opCode = AdditionalExtendedIds.Outfit

local _onReceiveOpCode, _hideAll

function init()
	g_game.handleExtended(opCode, _onReceiveOpCode)

	e_styler = g_styler:fork("outfit_selector"):import("outfit_skins")
	e_guarder = guarder.new()

	e_guarder:connect(g_game, "onGameEnd", _hideAll)
	e_guarder:connect(g_game, "onGameStart", loadSavedOutfits)
	Outfit.init()
	Skins.init()

	if g_game.isOnline() then
		loadSavedOutfits()
	end
end

function terminate()
	g_game.unhandleExtended(opCode, _onReceiveOpCode)
	Outfit.terminate()
	e_guarder:destroy()
end

function loadSavedOutfits()
	Outfit.loadFavorites()
end

function _onReceiveOpCode(params)
	local action = params.action

	if action == "openSelector" then
		Outfit.parseOutfitList(params)
	elseif action == "openCollection" then
		-- block empty
	elseif action == "openSkins" then
		Skins.parseSkinsList(params)
	end
end

function _hideAll()
	Outfit.onEscape()
end
