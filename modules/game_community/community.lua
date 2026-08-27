-- chunkname: @/assets/modules/game_community/community.klua

local MENU_TOGGLE_DELAY = 500
local p_lastFocusedTab, p_setupDone, p_showEvent
local p_openedFromDiamondShop = false
local p_referralShown = false
local p_referralNotificationParams = {
	temporary = true,
	type = "referral",
	duration = false,
	icon = "xe068",
	title = tr("Enjoying the game?"),
	description = tr("Help us!")
}

function init()
	e_styler = g_styler:fork("community"):import("referral")
	e_communityPanel = e_styler:createWidget("CommunityPanel", g_gameRootPanel)
	e_referralWindow = e_styler:createWidget("ReferralWindow", g_gameRootPanel)
	e_guarder = guarder.new(e_communityPanel, e_referralWindow)

	e_guarder:connect(g_game, "onGameStart", online)
	e_guarder:connect(g_game, "onGameEnd", offline)
	e_guarder:connect(g_game, "onWatchStart", onWatchStart)
	e_guarder:connect(g_game, "onWatchEnd", onWatchEnd)
	e_guarder:connect(LocalPlayer, "onLevelChange", onLevelChange)

	if g_game.isOnline() then
		offline()
		online()
	end

	p_setupDone = true
end

function terminate()
	hide()

	p_setupDone = false

	e_guarder:destroy()
end

function online()
	_addNewsTab()
	_addCommunityTab()
	e_guarder:addEvent(function()
		if shouldSeeReferralWindow() then
			showReferralNotification()
		end
	end)
end

function offline()
	hide()
	_removeNewsTab()
	_removeCommunityTab()
	closeReferralWindow()

	p_referralShown = false
end

function onWatchStart()
	e_communityPanel:setParent(g_gameWatchRootPanel, true)
	online()
end

function onWatchEnd()
	e_communityPanel:setParent(g_gameRootPanel, true)
	offline()
end

function show()
	if not e_communityPanel:isOn() then
		e_communityPanel:on()

		local playSound = true

		if p_lastFocusedTab and p_lastFocusedTab:getId() ~= "news" then
			local navPanel = modules.menu_community.getMenu():child("navPanel")

			if navPanel:getCurrentTab():getId() ~= p_lastFocusedTab:getId() then
				playSound = false
			end
		end

		if playSound then
			_playTransitionSound(250)
		end

		emit(e_tabBar, "onChildFocusChange", p_lastFocusedTab or e_newsTab)
	end

	e_communityPanel:raise()
	e_communityPanel:focus()
end

function hide()
	if e_communityPanel and e_communityPanel:isOn() then
		if p_showEvent then
			p_showEvent:execute()
		end

		e_communityPanel:off()

		local lastTab = e_tabBar:getFocusedChild()

		if lastTab and lastTab:getId() == "news" then
			_playTransitionSound(250)
		end

		emit(e_tabBar, "onChildFocusChange", nil, lastTab)
	end

	e_guarder:release("show-menu")
	modules.menu_community.hide()
	modules.menu_news.cancelRequests()
	modules.menu_news.getMenu():off()
end

function toggle()
	if not e_communityPanel:isOn() then
		show()
	else
		hide()
	end
end

function viewProfile(player)
	show()
	e_tabBar:child("characters"):focus()
	modules.menu_community.Characters.load(player, true, nil, true)
end

function onKeyDown(self, key)
	if not e_communityPanel:isOn() then
		return false
	end

	local keyCombo = g_keyboard.getKeyCombo(key)
	local ret = true

	if keyCombo == "Escape" then
		e_communityPanel:unfocus()
	elseif keyCombo == "Tab" then
		ret = false

		local menu = modules.menu_community.getMenu()
		local content = menu:child("navContent"):getFocusedChild()

		if content and menu:isOn() then
			local searchEdit = content:rchild("searchEdit")

			if searchEdit then
				if not searchEdit:isActive() then
					searchEdit:recursiveFocus()
				else
					menu:unfocus()
				end

				ret = true
			end
		end
	elseif keyCombo == "Ctrl+Tab" then
		e_tabBar:focusNextChild(FocusReason.Keyboard, true)
	elseif keyCombo == "Ctrl+Shift+Tab" then
		e_tabBar:focusPreviousChild(FocusReason.Keyboard, true)
	else
		ret = false
	end

	return ret
end

function _toggleMenu(show, previousTab, nextTab)
	local tab = show and nextTab or previousTab

	if tab:getId() == "news" then
		_toggleNewsTab(show)
	else
		_toggleCommunityTab(show, previousTab, nextTab)
	end
end

function _toggleNewsTab(show)
	if show then
		modules.menu_news.loadChangeLogAndBanners()
		modules.menu_background.uncheckUnseenNews()
	end

	modules.menu_news.getMenu():setOn(show)
end

function _toggleCommunityTab(show, previousTab, nextTab)
	local menu = modules.menu_community.getMenu()

	if show then
		local navPanel = menu:child("navPanel")

		if navPanel:getCurrentTab():getId() == nextTab:getId() and previousTab and previousTab:getId() == "news" then
			_playTransitionSound()
		else
			navPanel:selectTab(nextTab:getId())
		end

		menu:on()
	elseif nextTab and nextTab:getId() == "news" then
		menu:off()
	end
end

function _addNewsTab()
	local menu = modules.menu_news.getMenu()

	menu:setCustomState("reduced", false)
	menu:setMarginTop("120sp")
	menu:forwardTransitions()
	menu:raise()
end

function _removeNewsTab()
	local menu = modules.menu_news.getMenu()

	menu:setCustomState("reduced", true)
	menu:setMarginTop(0)
	menu:forwardTransitions()
end

function _addCommunityTab()
	local menu = modules.menu_community.getMenu()
	local navPanel = menu:child("navPanel")

	navPanel:hide()
	connect(menu, "onKeyDown", onKeyDown)
	connect(navPanel, "onSelectionChange", function(self, focusedChild)
		if e_tabBar then
			e_tabBar:child(focusedChild:getId()):focus()
		end
	end)

	e_filtersPanel = menu:child("filtersPanel")

	if e_filtersPanel then
		e_filtersPanel:setParent(e_communityPanel, true)
	end

	menu:child("navContent"):setMarginTop("50sp")
	menu:raise()
end

function _removeCommunityTab()
	local menu = modules.menu_community.getMenu()
	local navPanel = menu:child("navPanel")

	navPanel:show()
	disconnect(menu, "onKeyDown", onKeyDown)
	disconnect(navPanel, "onSelectionChange")

	if e_filtersPanel then
		e_filtersPanel:setParent(menu, true)

		e_filtersPanel = nil
	end

	menu:child("navContent"):setMarginTop(0)
end

function _playTransitionSound(delay)
	local function playFunc()
		g_sounds.asyncPlaySoundEffectEx("ui/transition_01", g_sounds.getInterfaceVolume())
	end

	if delay then
		e_guarder:scheduleEvent(playFunc, delay)
	else
		playFunc()
	end
end

function _onChildFocusChange(self, focusedChild, oldFocusedChild)
	if not p_setupDone then
		return
	end

	if oldFocusedChild and not e_guarder:isAcquired("show-menu") then
		_toggleMenu(false, oldFocusedChild, focusedChild)
		modules.menu_background.hideMessage()
	end

	if focusedChild then
		local function toggleFunc()
			_toggleMenu(true, oldFocusedChild, focusedChild)

			p_showEvent = nil
		end

		if not oldFocusedChild or oldFocusedChild:getId() ~= "news" and focusedChild:getId() ~= "news" then
			e_guarder:release("show-menu")
			toggleFunc()
		else
			p_showEvent = e_guarder:rescheduleEvent("show-menu", toggleFunc, MENU_TOGGLE_DELAY)
		end

		p_lastFocusedTab = focusedChild
	end
end

function shouldSeeReferralWindow(ignoreLevel)
	if not g_account:isNewbie() or g_account:hasReferral() or p_referralShown then
		return false
	end

	local level = g_localPlayer:getLevel()

	if not ignoreLevel and (level < 10 or level > 30) then
		return false
	end

	if g_settings.getBoolean(string.format("referral-seen-%s", g_account:getSettingsHash()), false) then
		return false
	end

	return true
end

function onLevelChange(localPlayer, level, percent)
	if not shouldSeeReferralWindow() then
		return
	end

	p_referralShown = true

	showReferralNotification()
end

function showReferralNotification()
	local params = p_referralNotificationParams
	local widget = modules.game_notification.getNotification(params.type)

	if widget then
		widget:dismiss(true)
	end

	widget = modules.game_notification.addNotificationId(params.type, params.title, params.description, params.icon, params.duration, showReferralWindow, params.sound, params.fixed)
	widget.params = params
end

function showReferralWindow(fromDiamondShop)
	e_referralWindow:raiseActivate()

	p_openedFromDiamondShop = fromDiamondShop
end

function closeReferralWindow(fromUser)
	local fromDiamondShop = p_openedFromDiamondShop

	p_openedFromDiamondShop = false

	if fromDiamondShop and not fromUser then
		local function yesCallback()
			p_referralShown = true

			closeReferralWindow()
		end

		local function noCallback()
			p_openedFromDiamondShop = true
		end

		UIMessageBox.displayYesNoBox("MessageBox", "xf071", tr("If you purchase VIP status for your account without first specifying a referrer, some of the referral benefits will be lost. Are you sure you want to proceed without entering someone's name?"), yesCallback, noCallback)

		return
	end

	if fromUser then
		g_settings.setBoolean(string.format("referral-seen-%s", g_account:getSettingsHash()), true)
	end

	e_referralWindow:hide()
end

function confirmReferral()
	local character = g_game.getCharacterName()
	local referral = e_referralWindow:rchild("referralLineEdit"):getText()

	if #referral < 3 then
		UIMessageBox.displayOkBox("ErrorMessageBox", "xf071", tr("Referral name is invalid."))

		return
	end

	local function yesCallback()
		local credentials = {
			name = character,
			referral = referral
		}
		local req

		req = g_http:post("/api/account/referenceplayer", cjson.encode(credentials), function(status, body)
			if status == HttpStatus.ClientDisconnect or status == HttpStatus.OperationAborted then
				return
			end

			if status == HttpStatus.Ok then
				UIMessageBox.displayOkBox("MessageBox", "xf79c", tr("Thank you! We have sent a reward to your Pokémon Center locker. \nWe hope you have fun playing PokeXGames."))

				g_account.ref_date = 1

				closeReferralWindow(true)
			else
				UIMessageBox.displayOkBox("ErrorMessageBox", "xf071", tr(body))
			end
		end)
	end

	local messageBox = UIMessageBox.displayYesNoBox("MessageBox", "xf128", tr("Make sure you didn't type it wrong: your friend's nick is \"%s\", correct?", referral), yesCallback)

	messageBox:setDestroyOnLoseFocus(true)
end

function ignoreReferral()
	local function yesCallback()
		closeReferralWindow(true)
	end

	local messageBox = UIMessageBox.displayYesNoBox("MessageBox", "xf128", tr("You won't be able to recommend someone later, are you sure?"), yesCallback)

	messageBox:setDestroyOnLoseFocus(true)
end
