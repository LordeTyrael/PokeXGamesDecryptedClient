-- chunkname: @/assets/modules/menu_navbar/menu_navbar.klua

local p_escapeHotkeyEnabled = true
local p_refreshIntervalEndTime = 0
local p_refreshInterval = 60

function init()
	e_menu = g_styler:fork("menu_navbar"):createWidget("MenuNavBar", g_rootWidget)
	e_options = e_menu:recursiveGetChildById("options")
	e_profileInfos = e_menu:recursiveGetChildById("profileInfos")
	e_profileAvatar = e_menu:recursiveGetChildById("profileAvatar")
	e_newsButton = e_menu:recursiveGetChildById("news")
	e_guarder = guarder.new(e_menu)

	e_guarder:connect(g_game, "onGameStart", _onGameStart)
	e_guarder:connect(g_game, "onGameEnd", _onGameEnd)
	e_guarder:connect(g_states, "onEnterState", _onEnterState)

	function g_rootWidget.onKeyDown(widget, key)
		if not Key or not p_escapeHotkeyEnabled then
			return false
		end

		if key == Key.ACBack or key == Key.Escape then
			if g_states:getState() == "menu_game" then
				g_states:setState("menu_characters")
			elseif g_states:getState() == "menu_gamewatch" and not g_game.isOnline() then
				modules.menu_gamewatch.logout()
			elseif g_account and g_account:isLogged() then
				askLogout()
			elseif not modules.menu_login.cancelLogin() then
				askQuit()
			end

			return true
		end
	end

	g_states:refreshState()
end

function terminate()
	e_guarder:destroy()
end

function show()
	local lastCharacter = modules.menu_characters.getLastCharacter()
	local name
	local avatar = "common112"

	if lastCharacter then
		local name = lastCharacter.name or g_account:getEmail()
		local avatar = lastCharacter.avatar or avatar

		setProfile({
			name = name,
			avatar = avatar
		})
	end

	updateAccountDiamonds()
	updateVipLabel()
	modules.menu_background.show()
	e_menu:on()
end

function hide()
	e_menu:off()
end

function isVisible()
	return e_menu:isVisible()
end

function askLogout()
	local messageBox = g_styler:createWidget("LogoutMessageBox", g_rootWidget)

	messageBox:setText(tr("What do you want to do?"))

	local function cancelCb()
		_destroyMessageBox(messageBox)
	end

	local function quitCb()
		local transition = messageBox:applyTransition("opacity", 0, "200ms")

		transition:setFinishedCallback(quit)
	end

	local function logoutCb()
		if g_states:isState("menu_game") and not modules.menu_game.isInWaitList() then
			modules.menu_game.tryLogout()
		elseif g_game.isWatching() then
			modules.menu_gamewatch.logout()
		else
			modules.menu_login.resetCredentials()
			modules.menu_characters.resetSelectedCharacter()
			g_states:setState("menu_login")
		end

		_destroyMessageBox(messageBox)
	end

	local function doSelectedCb()
		local button = messageBox:getFocusedChild()

		if button then
			button.callback()
		end
	end

	local quitButton = messageBox:addButton(tr("QUIT"), quitCb, "MessageBoxButtonMain")

	quitButton:setFocusable(true)

	quitButton.callback = quitCb

	local logoutButton = messageBox:addButton(tr("LOGOUT"), logoutCb, "MessageBoxButtonMain")

	logoutButton:setFocusable(true)

	logoutButton.callback = logoutCb

	local cancelButton = messageBox:addButton(tr("CANCEL"), cancelCb, "MessageBoxButton")

	cancelButton:setFocusable(true)

	cancelButton.callback = cancelCb

	cancelButton:focus()

	if not g_app.isMobile() then
		modules.menu_background.lock(function()
			messageBox:destroy()
		end)
	elseif messageBox.overlayStyle then
		messageBox.overlay = UIOverlay.display(messageBox.overlayStyle, cancelCb)
	end

	connect(messageBox, "onEnter", doSelectedCb)
	connect(messageBox, "onEscape", cancelCb)
	connect(messageBox, "onFocusChange", function(self, focused)
		if not focused then
			_destroyMessageBox(self)
		end
	end)
	messageBox:bindKeyPress("Left", function()
		messageBox:focusPreviousChild()
	end)
	messageBox:bindKeyPress("Right", function()
		messageBox:focusNextChild()
	end)
	messageBox:applyTransition("width", math.max(messageBox:getTextSize(true).width, messageBox:getWidth()), "200ms")
	messageBox:applyTransition("height", messageBox:getTextSize(true).height, "200ms")
	messageBox:on()
	messageBox:focus()
	messageBox:raise()
end

function askQuit()
	local messageBox = g_styler:createWidget("MessageBox", g_rootWidget)

	messageBox:setText(tr("Are you sure you want to quit?"))
	messageBox:setIconSource("@FontAwesome-glowed-24sp-xf071")

	local function yesCallback()
		local transition = messageBox:applyTransition("opacity", 0, "200ms")

		transition:setFinishedCallback(quit)
	end

	local function noCallback()
		_destroyMessageBox(messageBox)
	end

	messageBox:addButton(tr("YES"), yesCallback, "MessageBoxButtonMain")
	messageBox:addButton(tr("NO"), noCallback, "MessageBoxButton")

	if not g_app.isMobile() then
		modules.menu_background.lock(function()
			messageBox:destroy()
		end)
	elseif messageBox.overlayStyle then
		messageBox.overlay = UIOverlay.display(messageBox.overlayStyle, noCallback)
	end

	connect(messageBox, "onEnter", yesCallback)
	connect(messageBox, "onEscape", noCallback)
	connect(messageBox, "onFocusChange", function(self, focused)
		if not focused then
			_destroyMessageBox(self)
		end
	end)
	messageBox:applyTransition("width", math.max(messageBox:getTextSize(true).width, messageBox:getWidth()), "200ms")
	messageBox:applyTransition("height", messageBox:getTextSize(true).height, "200ms")
	messageBox:on()
	messageBox:focus()
	messageBox:raise()
end

function turnOptions(visible)
	e_options:setOn(visible)
end

function setEscapeHotkeyEnabled(enabled)
	p_escapeHotkeyEnabled = enabled
end

function setProfile(character)
	setName(character.name)
	setAvatar(character.avatar)
end

function setName(name)
	local profileName = e_profileInfos:getChildById("nameLabel")

	profileName:setText(name)
	profileName:resizeFontToFit(profileName.baseFontSize, profileName:getParent().maximumWidth)
	e_profileInfos:check()
end

function setAvatar(avatar)
	e_profileAvatar:child("avatar"):setImageSource(gameutil.getRoundedAvatarImage(avatar))
	e_profileAvatar:check()
end

function getProfileCharacter()
	return {
		name = e_profileInfos:child("nameLabel"):getText(),
		avatar = e_profileAvatar:child("avatar"):getImageSource()
	}
end

function clearProfile()
	e_profileInfos:uncheck()
	e_profileAvatar:uncheck()
end

function setNavButtonEnabled(id, enabled)
	e_nav:child(id):setEnabled(enabled)
end

function checkNews()
	e_newsButton:check()
end

function uncheckNews(isFocusChange)
	if e_newsButton:isChecked() then
		e_newsButton:uncheck()
		modules.menu_news.setLastSeenNews()

		if isFocusChange then
			modules.menu_background.uncheckUnseenNews()
		end
	end
end

function getNavBar()
	return e_menu
end

function updateAccountDiamonds()
	local diamondsLabel = e_menu:recursiveGetChildById("diamondsLabel")
	local hideDiamonds = e_menu:recursiveGetChildById("hideDiamonds")
	local hidden = g_account:isDiamondHidden()

	hideDiamonds:setChecked(hidden)

	if hidden then
		diamondsLabel:setText("***")
	else
		diamondsLabel:setText(g_account:getDiamonds() or 0)
	end
end

function setAccountDiamondsHidden(hidden, fromUser)
	if fromUser then
		g_account:setDiamondHidden(not hidden)
	end

	updateAccountDiamonds()
end

function _destroyMessageBox(messageBox)
	if not g_app.isMobile() then
		modules.menu_background.unlock()
	elseif messageBox.overlay then
		if not g_app.isStopping() then
			messageBox.overlay:unlock()

			messageBox.overlay = nil
		else
			messageBox.overlay:destroy()

			messageBox.overlay = nil
		end
	end

	local transition = messageBox:applyTransition("opacity", 0, "200ms")

	transition:setFinishedCallback(function(self)
		self:destroy()
	end)
end

function _onGameStart()
	setEscapeHotkeyEnabled(false)
end

function _onGameEnd()
	setEscapeHotkeyEnabled(true)
	refreshVipStatus()
end

function _onEnterState(stateMachine, state)
	for child in ivalues(e_nav:getChildren()) do
		if child.state and child.state == state then
			child:focus()

			return
		end
	end
end

function _onNavButtonMouseDown(self)
	g_states:setState(self.state)
end

function refreshVipStatus()
	if not g_account or g_clock.seconds() < p_refreshIntervalEndTime then
		return
	end

	p_refreshIntervalEndTime = g_clock.seconds() + p_refreshInterval

	coroutine.try(function()
		local body, header = g_gameWeb:asyncGet("/api/loggedin")
		local res = cjson.decode(body)

		g_account.vip_ends_at = res.account.vip_ends_at

		updateVipLabel()
	end)
end

function updateVipLabel()
	local isVip = g_account:isVIP()
	local vipDays = 0
	local vipText

	if isVip then
		vipDays = g_account:getVIPLeft()
		vipText = string.format("%s %s", tr("VIP Account"), tr("(%dd)", vipDays))
	else
		vipText = tr("Normal Account")
	end

	local vipLabel = e_menu:recursiveGetChildById("vipLabel")

	vipLabel:setText(vipText)
	vipLabel:setChecked(isVip)
	vipLabel:setChanged(isVip and vipDays <= 7)
	vipLabel:resizeFontToFit(vipLabel.fontSize, vipLabel:getParent().maximumWidth)
end
