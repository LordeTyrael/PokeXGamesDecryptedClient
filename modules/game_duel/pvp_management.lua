-- chunkname: @/assets/modules/game_duel/pvp_management.klua

local _getFirstTab, p_currentTab

function initManagement()
	e_styler:import("pvp_management")

	e_pvpManagementPanel = e_styler:createWidget("PvpManagementPanel", g_gameRootPanel)

	e_guarder:acquire(e_pvpManagementPanel)
	e_guarder:connect(g_game, "onGameStart", onlineManagement)
	e_guarder:connect(g_game, "onGameEnd", offlineManagement)
end

function onlineManagement()
	e_resetsTab:setVisible(g_game.isTgServer() or gameutil.isDevServer())
end

function offlineManagement()
	hideManagement()

	p_currentTab = nil
end

function showManagement()
	local topMenuButton = getTopMenuButton()

	if not topMenuButton:isExplicitlyVisible() then
		g_game.displayErrorBox(tr("PvP Management is not available on this server."), true)

		return
	end

	e_pvpManagementPanel:on()
	changeTab(p_currentTab or _getFirstTab())
	e_pvpManagementPanel:raiseActivate()
end

function hideManagement(window, confirm)
	if confirm and p_currentTab == "duel" and e_duelState == DuelState.Select and not s_pokemonSelectLegacyMode then
		local message = tr("Closing this window will not cancel the ongoing Pokémon team selection. If you want to choose your team manually, you must click the button below.\n\nWhat do you want to do?")
		local buttons = {
			{
				text = tr("Close"),
				callbackFunc = function()
					hideManagement()
				end
			},
			{
				text = tr("Choose Team Manually"),
				callbackFunc = function()
					setPokemonSelectLegacyMode(true, true)
					hideManagement()
					checkTeamReady()
				end
			},
			{
				focus = true,
				style = "LargeMessageBoxButton",
				text = tr("Cancel")
			}
		}

		g_game.displayCustomBox(message, buttons)

		return
	end

	window = window or e_pvpManagementPanel

	if not window:isOn() then
		return
	end

	window:off()
	window:unfocus()
	e_contentPanel:applyTransition("opacity", 1e-12, MENU_TOGGLE_DELAY .. "ms")

	if modules.game_tg then
		modules.game_tg.hideOffClanPanel()
	end

	local filterHeader = e_currentDuelPanel:rchild("filterHeader")
	local searchEditWidget = filterHeader:rchild("searchPokemonEdit")

	searchEditWidget:unfocus()
	g_game.playInterfaceSound("transition_01", 1, 250)
end

function toggleManagement()
	if e_pvpManagementPanel:isOn() then
		hideManagement(nil, true)
	else
		showManagement()
	end
end

function onManagementWindowFocusChange(self, focused)
	local hide = not focused
	local parent = self:getParent()
	local focusChild = parent:getFocusedChild()

	if focusChild == e_duelFiltersWindow then
		hide = false
	elseif modules.game_console and focusChild == modules.game_console.getConsoleWindow() then
		hide = false
	end

	if hide then
		hideManagement(self)
	end
end

function onKeyDown(self, key)
	if not e_pvpManagementPanel:isOn() then
		return false
	end

	local keyCombo = g_keyboard.getKeyCombo(key)
	local ret = true

	if keyCombo == "Escape" then
		hideManagement(nil, true)
	elseif keyCombo == "Tab" then
		ret = false
	elseif keyCombo == "Ctrl+Tab" then
		e_tabBar:focusNextChild(FocusReason.Keyboard, true)
	elseif keyCombo == "Ctrl+Shift+Tab" then
		e_tabBar:focusPreviousChild(FocusReason.Keyboard, true)
	else
		ret = false
	end

	return ret
end

function onChildFocusChange(self, focusedChild, oldFocusedChild)
	if focusedChild then
		changeTab(focusedChild:getId(), oldFocusedChild)
	end
end

function getManagementContentPanel(name)
	return e_contentPanel:child(name)
end

function changeTab(tab, currentTab)
	local changed = true

	if currentTab then
		changed = currentTab:getId() ~= tab
	end

	local transition = e_contentPanel:applyTransition("opacity", 1e-12, MENU_TOGGLE_DELAY .. "ms")

	transition:setFinishedCallback(function(self, skipped)
		local button = e_tabBar:child(tab)

		if button then
			button:focus()
		end

		local panel = e_contentPanel:child(tab)

		if panel then
			panel:focus()
		end

		g_game.playInterfaceSound("transition_01")
		e_contentPanel:applyTransition("opacity", 1, MENU_TOGGLE_DELAY .. "ms")
	end)

	if changed then
		if tab == "duel" then
			openDuel()
		elseif tab == "ranking" then
			openRanking()
		elseif tab == "resets" and modules.game_tg then
			modules.game_tg.openResets()
		end
	end

	p_currentTab = tab
end

function _getFirstTab()
	return (g_game.isTgServer() or gameutil.isDevServer()) and "resets" or "duel"
end
