-- chunkname: @/assets/modules/game_tg/tg.klua

local _getFirstTab, _changeTab, _onReceiveOpCode, _onFocusManagementContent, _setupPlayerResetsInfo, _resetSucess, _loadResetSuccess

function init()
	e_styler = g_styler:fork("tg")

	e_styler:import("styles")
	e_styler:import("reset")
	e_styler:import("current_team")
	e_styler:import("manage")
	e_styler:import("public_resets")

	e_resetsManagementContent = modules.game_duel.getManagementContentPanel("resets")
	e_resetsPanel = e_styler:createWidget("ResetsMainPanel", e_resetsManagementContent)
	e_guarder = guarder.new()

	initCurrentTeam()
	initPublicResets()
	initResets()
	e_guarder:connect(g_game, "onGameEnd", close)
	g_game.handleExtended(e_opcode, _onReceiveOpCode)
end

function terminate()
	close()
	g_game.unhandleExtended(e_opcode, _onReceiveOpCode)

	if not e_resetsPanel:isDestroyed() then
		e_resetsPanel:destroy()
	end

	e_guarder:destroy()
end

function close()
	cleanCurrentTeamVariables()
	cleanPublicResetsVariables()
end

function _onReceiveOpCode(params)
	local action = params.action

	if action == "open-reset" then
		modules.game_duel.changeTab("resets")
		_changeTab("reset")
		modules.game_duel.toggleManagement()
	elseif action == "resets-info" then
		_setupPlayerResetsInfo(params.hasInfiniteReset, params.resetsAmount, params.clan, params.isGM)
		setupResetsInfo(params.hasInfiniteReset, params.resetsAmount, params.clan)
	elseif params.action == "update-reset-keys" then
		populateResetsList(params.keys, params.clanInfoList, params.actualKey)
		populatePokemons(params.purchase)
	elseif params.action == "clear-manage" then
		clearManage()
	elseif action == "public-resets-list-startdata" then
		startReceivePublicResetsList()
	elseif action == "public-resets-list-data" then
		parsePublicResetsList(params.resets)
	elseif action == "public-resets-list-finishdata" then
		parsePublicResetsList(params.resets)
		finishReceivePublicResetsList()
	elseif action == "send-pokemons-list" then
		setupPublicResetDetails(params.list, params.currencies, params.isOwner)
	elseif action == "send-shop" then
		parseShop(params.shopItems, params.categories, params.first, params.last, params.hasInfiniteReset)
	elseif action == "reset-success" then
		_resetSucess()
	elseif action == "load-reset-success" then
		_loadResetSuccess(params.resetName)
	elseif action == "send-current-team" then
		populateCurrentTeam(params.currentTeam, params.extraPokemonsByTier)
	elseif action == "send-extra-shop" then
		setExtraShop(params.items, params.category)
	elseif action == "update-pokemons-by-index" then
		updatePokemonsByIndex(params.updatedPokemons)
	elseif action == "change-off-clan-success" then
		changeOffClanSucess()
	end
end

function _getFirstTab()
	return "reset"
end

function _changeTab(childId)
	local transition = e_contentPanel:applyTransition("opacity", 1e-12, "250ms")

	transition:setFinishedCallback(function(self, skipped)
		local button = e_tabBar:child(childId)

		if button then
			button:focus()
		end

		local panel = e_contentPanel:child(childId)

		if panel then
			panel:focus()
		end

		g_game.playInterfaceSound("transition_01")
		e_contentPanel:applyTransition("opacity", 1, "250ms")
	end)
end

function onChildFocusChange(self, focusedChild, oldFocusedChild)
	if focusedChild then
		_changeTab(focusedChild:getId())
	end
end

function setupCurrencyWidget(currencyWidget, currency, value)
	currencyWidget:setText(value .. "x")
	currencyWidget:rchild("currencyItem"):setItemId(currency)
end

function openResets()
	local focusedTab = e_tabBar:getFocusedChild()
	local focusedContent = e_contentPanel:getFocusedChild()

	if not focusedTab or not focusedContent then
		_changeTab(_getFirstTab())
	end
end

function getResetsInfo()
	g_game.sendExtended(e_opcode, "get-resets-info")
end

function _setupPlayerResetsInfo(hasInfiniteResets, resetsAmount, clan, isGM)
	e_tabBar:rchild("currentTeam"):setVisible(clan ~= "none")
	e_tabBar:rchild("manage"):setVisible(hasInfiniteResets)
	e_tabBar:rchild("publicResets"):setVisible(isGM or hasInfiniteResets)
	e_resetButton:setEnabled(hasInfiniteResets or resetsAmount > 0)
end

function _resetSucess()
	_changeTab("currentTeam")

	local box = UIMessageBox.displayOkBox("MessageBox", "xf00c", tr("You have successfully selected your clan!"))

	box:setDestroyOnLoseFocus(true)
end

function _loadResetSuccess(teamName)
	_changeTab("currentTeam")

	local box = UIMessageBox.displayOkBox("MessageBox", "xf00c", tr("The team '%s' has been loaded.", teamName))

	box:setDestroyOnLoseFocus(true)
end
