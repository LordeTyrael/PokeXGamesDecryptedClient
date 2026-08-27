-- chunkname: @/assets/modules/menu_login/menu_login.klua

local p_body, p_accountEdit, p_passwordEdit, p_rememberBox, p_loginButton, p_createAccount, p_lostAccount, p_lostAccountEdit, p_backArrow, p_createOrRecover, p_testServerLabel, p_exitButton, p_optionsButton, p_newsButton, p_settingsSuffix, p_needAcceptRules
local p_updateCheckDone = false
local p_updateCheckFailed = false
local _tryAutoLogin

function init()
	g_sounds.preloadSound("ui/success_01")

	if g_app.isMobile() then
		e_styler = g_styler:fork("menu_login_me")
		e_menu = e_styler:createWidget("MenuLoginME", g_rootWidget)
		p_newsButton = e_menu:child("news")
	else
		e_styler = g_styler:fork("menu_login")
		e_menu = e_styler:createWidget("MenuLogin", g_rootWidget)
		p_exitButton = e_menu:child("exit")
	end

	if g_app.isMobile() then
		p_body = e_menu:recursiveGetChildById("body")
	end

	p_accountEdit = e_menu:recursiveGetChildById("account")
	p_passwordEdit = e_menu:recursiveGetChildById("password")
	p_rememberBox = e_menu:recursiveGetChildById("remember")
	p_loginButton = e_menu:recursiveGetChildById("loginButton")
	p_optionsButton = e_menu:child("options")
	p_settingsSuffix = ""

	if g_app.hasStartupOption("-test-server") then
		p_settingsSuffix = "-test"
	end

	local lastTimeAccepted = g_settings.getNumber("rule-accepted" .. p_settingsSuffix) or 0

	p_needAcceptRules = lastTimeAccepted + 15552000 < os.time()

	if g_app.hasStartupOption("-login") then
		local acc, pass = unpack(g_app.getStartupOption("-login"):split(","))

		if acc and pass then
			setCredentials(acc, pass)
			p_rememberBox:check()
		end
	elseif g_settings.getBoolean("login_remember" .. p_settingsSuffix) then
		local acc = g_crypt.decrypt(g_settings.getString("login_account" .. p_settingsSuffix))
		local pass = g_crypt.decrypt(g_settings.getString("login_password" .. p_settingsSuffix))

		if string.len(acc) > 0 and string.len(pass) > 0 then
			setCredentials(acc, pass)
			p_rememberBox:check()
		end
	end

	p_accountEdit:setChecked(g_settings.getBoolean("hideAccount" .. p_settingsSuffix))

	if g_app.isMobile() then
		p_createAccount = e_menu:recursiveGetChildById("createAccount")
	end

	p_lostAccount = e_menu:recursiveGetChildById("lostAccount")
	p_lostAccountEdit = p_lostAccount:recursiveGetChildById("lostAccountEdit")

	function p_lostAccountEdit:validator(text)
		local ret1 = valua:new().type("string").not_empty().email()(text)
		local ret2 = valua:new().type("number").not_empty().min(1).max(99999999)(tonumber(text))

		if ret1 or ret2 then
			return true
		end

		return false, text ~= "" and string.format(tr("%s is not a valid email address or account number"), text) or ""
	end

	local function onEnterFunc()
		if p_lostAccount:isChecked() then
			submitLostAccount()
		elseif p_loginButton:isEnabled() then
			login()
		end

		return true
	end

	local function onEscapeFunc()
		if cancelLogin() then
			return true
		elseif p_lostAccount:isChecked() then
			_hideLostAccount()

			return true
		else
			return false
		end
	end

	e_menu:bindKeyDown("Enter", onEnterFunc)
	e_menu:bindKeyDown("NumpadEnter", onEnterFunc)
	e_menu:bindKeyDown("Escape", onEscapeFunc)

	p_createOrRecover = e_menu:recursiveGetChildById("createOrRecover")
	p_testServerLabel = e_menu:recursiveGetChildById("testServerLabel")

	if gameutil.isDevServer() then
		p_createOrRecover:hide()
		p_testServerLabel:show()
	end

	e_stateGuard = guarder.new()
	e_web = g_gameWeb:newSession(e_stateGuard)
	e_guarder = guarder.new()

	if not g_app.isMobile() then
		p_backArrow = e_menu:recursiveGetChildById("back")
		e_loadMessage = e_menu:recursiveGetChildById("load_message")
		e_loadProgress = e_loadMessage:recursiveGetChildById("progress")
	end

	setLoginEnabled(false)
	g_states:refreshState("menu_login")
end

function terminate()
	if g_account then
		g_account:logout()
	end

	e_stateGuard:destroy()
	e_guarder:destroy()
	e_menu:destroy()
end

function enterBegin()
	if g_account then
		g_account:logout()
	end

	modules.menu_navbar.hide()
	modules.menu_game.leaveWaitList()
end

function enter()
	p_updateCheckDone = false
	p_updateCheckFailed = false

	if not e_entraceDone then
		coroutine.spawn(function()
			if modules.menu_background.show() then
				coroutine.timed_wait(200)
			end

			p_accountEdit:focus()
			e_menu:on()
			e_menu:focus()
			e_stateGuard:acquire(e_menu, function()
				e_menu:off()
				modules.menu_news.hide()
				modules.menu_background.canHideNews(false)
			end)
			modules.menu_background.canHideNews(true)
		end)

		return 500
	else
		p_accountEdit:focus()
		e_menu:on()
		e_menu:focus()
		e_stateGuard:acquire(e_menu, function()
			e_menu:off()
			modules.menu_news.hide()
			modules.menu_background.canHideNews(false)
		end)
		modules.menu_background.canHideNews(true)

		return 500
	end
end

function enterFinish()
	if p_needAcceptRules then
		showAcceptRules()
	end

	e_menu:enable()

	if modules.menu_updater.isUpdated() then
		setLoginEnabled(true)
	end

	local showNews = false

	if not e_entraceDone and p_rememberBox:isChecked() then
		if modules.menu_updater.isUpdated() then
			if p_needAcceptRules then
				return
			end

			login()
		else
			e_isWaitingUpdate = true
		end
	else
		showNews = not g_app.isMobile()

		g_settings.remove("login_account" .. p_settingsSuffix)
		g_settings.remove("login_password" .. p_settingsSuffix)
		g_settings.remove("login_remember" .. p_settingsSuffix)
		g_settings.save()
	end

	e_entraceDone = true

	if showNews then
		modules.menu_news.show()
	else
		modules.menu_news.loadChangeLog(true)
	end
end

function leave()
	e_stateGuard:releaseAll()

	return 500
end

function createAccount()
	if g_app.isMobile() then
		p_createAccount:child("email"):reset()
		p_createAccount:child("password"):reset()
		p_createAccount:child("passwordConfirm"):reset()
		p_createAccount:rchild("agree"):uncheck()
		p_body:off()
		p_createAccount:check()
		e_stateGuard:acquire(p_createAccount, function()
			p_createAccount:uncheck()

			if p_body then
				p_body:on()
			end
		end)
	else
		g_states:pushState("menu_createaccount")
	end
end

function lostAccount()
	if p_body then
		p_body:off()
	end

	if p_backArrow then
		p_backArrow:check()
	end

	p_createOrRecover:check()
	p_lostAccount:check()
	p_lostAccount:focus()
	p_lostAccountEdit:reset()
end

function login(relogin)
	if p_needAcceptRules then
		return
	end

	local credentials = {
		username = p_accountEdit:getText(),
		password = p_passwordEdit:getText()
	}

	if relogin then
		credentials.username = g_account:getNumber()
		credentials.password = g_account:getPassword()
	else
		setLoginEnabled(false)
		e_stateGuard:reacquire("login-lock", function()
			if not modules.menu_updater or modules.menu_updater.isUpdated() then
				setLoginEnabled(true)
			end
		end)
		_hideLostAccount()
		_displayLoadMessage(tr("Logging account..."))
	end

	e_isWaitingUpdate = false

	local tries = 1
	local retry = true
	local funcs

	funcs = {
		function()
			local body, header = e_web:asyncPost("/api/login", cjson.encode(credentials), true)

			_onLoginSuccess(credentials, cjson.decode(body), relogin)

			retry = false
		end,
		function(...)
			if not relogin and not retry then
				_onLoginError(...)
			end
		end,
		function()
			if not relogin and not retry then
				_hideLoadMessage()
			elseif retry then
				tries = tries + 1
				retry = tries < 3

				coroutine.try(unpack(funcs))
			end
		end
	}

	coroutine.try(unpack(funcs))
end

function submitLostAccount()
	g_http:cancel(e_requestId)

	e_requestId = g_http:post("/api/lost", cjson.encode({
		account = p_lostAccountEdit:getText()
	}), function(status, body, header)
		if status == HttpStatus.ClientDisconnect or status == HttpStatus.OperationAborted then
			return
		end

		local messageBox

		if status == HttpStatus.Ok then
			body = g_http:getBodyFromReceivedRequest(e_requestId)
			messageBox = UIMessageBox.displayOkBox("MessageBox", "xf00c", body)

			_hideLostAccount()
		elseif status == HttpStatus.BadRequest then
			messageBox = UIMessageBox.displayOkBox("ErrorMessageBox", "xf071", body)
		else
			messageBox = UIMessageBox.displayOkBox("ErrorMessageBox", "xf071", tr("%s (Error %d)", body, status))
		end

		messageBox:centerIn(e_menu:getId())
	end)
end

function setLoginEnabled(enabled, onlyButton)
	p_loginButton:setEnabled(enabled)

	if onlyButton then
		return
	end

	p_rememberBox:setEnabled(enabled)
	p_passwordEdit:setEnabled(enabled)

	local wasEnabled = p_accountEdit:isEnabled()

	p_accountEdit:setEnabled(enabled)

	if enabled and not wasEnabled and p_accountEdit:getText():len() == 0 then
		p_accountEdit:focus()
		p_accountEdit:moveCursorLineEnd()
	end

	p_createOrRecover:setEnabled(enabled)
	p_lostAccount:setEnabled(enabled)
	p_optionsButton:setEnabled(enabled)

	if p_exitButton then
		p_exitButton:setEnabled(enabled)
	end

	if p_newsButton then
		p_newsButton:setEnabled(enabled)
	end
end

function showUpdater(updaterWidget)
	if g_states:isState("menu_login") and not modules.menu_news.getMenu():isOn() then
		modules.menu_news.show()
	end

	updaterWidget:setParent(e_menu)
	updaterWidget:centerIn("parent")
	setLoginEnabled(false)
	_showLoadMessage(true)
end

function hideUpdater()
	setLoginEnabled(true)

	if e_isWaitingUpdate and p_accountEdit:getText():len() > 0 and p_passwordEdit:getText():len() > 0 and g_states:isState("menu_login") then
		login()
	end

	_hideLoadMessage()
end

function setCredentials(acc, pass, isNewAccount)
	p_accountEdit:setText(acc)
	p_passwordEdit:setText(pass)

	if isNewAccount then
		e_isWaitingUpdate = true
	end
end

function resetCredentials()
	p_accountEdit:clearText()
	p_passwordEdit:clearText()
	p_rememberBox:uncheck()
end

function cancelLogin()
	if g_states:isState("menu_login") and e_web.guard:isAcquired("/api/login") then
		e_web.guard:release("/api/login")
		_hideLoadMessage()
		_onLoginCancelled()

		return true
	end

	return false
end

function getCreateAccountMenu()
	return p_createAccount
end

function _displayLoadMessage(msg)
	if g_app.isMobile() then
		p_loginButton:check()

		return
	end

	_showLoadMessage()
	e_loadMessage:applyTransition("text", msg, "250ms")
end

function _showLoadMessage(hideProgress)
	e_loadProgress:setVisible(hideProgress ~= true)
	e_loadMessage:clearText()
	e_loadMessage:check()
end

function _toggleHideAccount(self)
	local checked = not self:isChecked()

	self:getParent():setChecked(checked)
	g_settings.set("hideAccount" .. p_settingsSuffix, checked)
end

function _toggleHidePassword(self)
	local checked = not self:isChecked()

	self:getParent():setChecked(checked)
end

function _hideLoadMessage()
	if g_app.isMobile() then
		p_loginButton:uncheck()

		return
	end

	e_loadMessage:uncheck()
end

function _hideLostAccount(isFocusChange)
	if p_backArrow then
		p_backArrow:uncheck()
	end

	p_createOrRecover:uncheck()
	p_lostAccount:uncheck()

	if not isFocusChange and p_accountEdit:getText():len() == 0 then
		p_accountEdit:focus()
	end

	if p_body then
		p_body:on()
	end
end

function _hideCreateAccount()
	g_settings.setBoolean("haveAccount", true)
	e_stateGuard:release(p_createAccount)
end

function _onLoginCancelled()
	if g_states:isState("menu_login") then
		modules.menu_news.show()
	end

	e_stateGuard:release("login-lock")
end

function _onLoginError(e)
	_onLoginCancelled()

	if type(e) ~= "string" and e:isError("HttpError", HttpStatus.Unauthorized) then
		e = tr("Invalid account number or password.")

		resetCredentials()
		p_accountEdit:focus()
	end

	modules.menu_background.handleException(e, _hideLoadMessage(), e_menu)
end

function _onLoginSuccess(credentials, res, relogin)
	if g_account then
		g_account:logout()
	end

	_G.g_account = Account.create(res.account.id, credentials.password, res.account, true)

	if relogin then
		return
	end

	g_sounds.playSoundEffectEx("ui/success_01", g_sounds.getInterfaceVolume())
	modules.menu_news.loadUpdateContent()

	if not g_app.hasStartupOption("-login") then
		if p_rememberBox:isChecked() then
			g_settings.set("login_account" .. p_settingsSuffix, g_crypt.encrypt(p_accountEdit:getText()))
			g_settings.set("login_password" .. p_settingsSuffix, g_crypt.encrypt(p_passwordEdit:getText()))
			g_settings.set("login_remember" .. p_settingsSuffix, true)
			g_settings.save()
		else
			g_settings.remove("login_account" .. p_settingsSuffix)
			g_settings.remove("login_password" .. p_settingsSuffix)
			g_settings.remove("login_remember" .. p_settingsSuffix)
			g_settings.save()
		end
	end

	e_stateGuard:release(e_menu)

	if res.worlds then
		_G.WORLDS = res.worlds

		modules.menu_community.Highscores.updateWorlds()
		modules.menu_community.Pokemons.updateWorlds()
		modules.menu_createcharacter.updateWorldInfos()

		if modules.game_join_dungeon then
			modules.game_join_dungeon.updateRankingWorlds()
		end
	end

	_G.TG_INFO = res.tg

	modules.menu_navbar.clearProfile()

	if g_app.hasStartupOption("-game-auto-login") and not e_autoLogged then
		g_states:pushState("menu_characters", true)

		e_autoLogged = true
	elseif g_app.isMobile() and g_settings.get("show-tv-on-login") and g_settings.getTable("last-character-" .. g_account:getSettingsHash()) then
		g_states:pushState("menu_watch")
	else
		g_states:pushState("menu_characters")
	end

	modules.menu_background.canHideNews(false)
	modules.menu_news.hide()
end

function showAcceptRules()
	e_rulesOverlay = e_styler:createWidget("BackgroundOverlayLogin", g_rootWidget)

	e_guarder:acquire(e_rulesOverlay)
	e_rulesOverlay:on()

	e_acceptWindow = e_styler:createWidget("AcceptRulesWindow", g_rootWidget)

	e_guarder:acquire(e_acceptWindow)

	local message = tr("By registering to create an account or connect to the game, the user declares to fully accept and comply with these terms and rules.<br><br>The platform is completely PRIVATE; only the [rules](https://support.pokexgames.com/#/rules) of PokeXGames are applied. When there is no agreement with them, users must not accept the terms or log in.<br><br>By disagreeing with the terms and rules, creating accounts or logging into PokeXGames servers is prohibited.<br><br>The rules exist for better game organization, balance, and mutual respect between players.<br><br>The user with a suspended, banned or deleted account is prohibited from using any service on any PokexGames platform, cannot create new accounts or connect with old accounts. Servers are private and have their own rules.<br><br>The game rules may be changed without any prior notice. You should check them as often as possible, at least every 30 days.<br><br>Punishment for violating the rules may occur at any time, regardless of prior notice.<br><br>Concerning the external data provided, the PokeXGames will never share them with third parties (except when it involves payments and for credit protection; in these cases, the data may be shared with the financial institutions in case of disputes), its use is only for accounts and users identification, everything is kept in an encrypted environment. On the data provided by the user, PxG will retain the email address and login IP for 60 days. Other external data, if any, will be deleted within 6 months. When requested, the email address provided will be deleted from the system within 30 days after proof of their account; deletion should be requested to privacy@pokexgames.com. All internal data such as character name, account numbers, items will never be deleted voluntarily; these are internal server data and do not belong to the user. Any disagreement with the data storage policy or the terms of service and rules, the user should request the deletion and invalidation of the account at privacy@pokexgames.com. When requested, within 30 days, PxG will provide the access login for the last 15 days of the account. An account linked to an email that has been deleted or invalidated at the user's request will not be reversed. When emailing privacy@pokexgames.com, you must send a copy of your valid official identification and proof of address.<br><br>[Terms and Rules](https://support.pokexgames.com/#/rules)")

	e_acceptWindow:rchild("text"):setMarkdown(message)
	e_acceptWindow:focus()
	e_acceptWindow:on()
	e_guarder:scheduleEvent(function()
		local scrollbar = e_acceptWindow:rchild("scrollbar")

		onScrollChange(scrollbar)
	end, 1000)
end

function onAcceptRules()
	g_settings.set("rule-accepted" .. p_settingsSuffix, os.time())
	e_acceptWindow:off()
	e_acceptWindow:rchild("acceptButton"):disable()
	e_rulesOverlay:hide()

	p_needAcceptRules = false
end

function onDeclineRules()
	UIMessageBox.displayYesNoBox("MessageBox", "xf128", tr("Are you sure you want to decline the rules?"), function()
		g_app.quit()
	end)
end

function onScrollChange(widget)
	if widget:getValue() == widget:getMaximum() then
		e_acceptWindow:rchild("acceptButton"):setEnabled(true)
	end
end

function onGeometryChange(self)
	self:rchild("text"):setSize(self:getSize())
end
