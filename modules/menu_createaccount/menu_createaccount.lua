-- chunkname: @/assets/modules/menu_createaccount/menu_createaccount.klua

function init()
	if g_app.isMobile() then
		return
	end

	local styler = g_styler:fork("menu_createaccount")

	e_menu = styler:createWidget("Menu", g_rootWidget)
	e_topMenu = styler:createWidget("TopMenu", g_rootWidget)
	e_createAccountPanel = e_menu:getChildById("createAccountPanel")
	e_emailEdit = e_createAccountPanel:getChildById("email")
	e_emailConfirmEdit = e_createAccountPanel:getChildById("emailConfirm")
	e_passwordEdit = e_createAccountPanel:getChildById("password")
	e_passwordConfirmEdit = e_createAccountPanel:getChildById("passwordConfirm")
	e_agreeCheck = e_createAccountPanel:getChildById("agree")
	e_createButton = e_createAccountPanel:getChildById("createButton")

	e_menu:bindKeyDown("Escape", function()
		g_states:setState("menu_login")
		g_settings.setBoolean("haveAccount", true)

		return true
	end)

	e_guarder = guarder.new(e_menu, e_topMenu)

	g_states:refreshState("menu_createaccount")
end

function terminate()
	if e_guarder then
		e_guarder:destroy()
	end
end

function enter()
	modules.menu_background.show()
	e_menu:on()
	e_topMenu:show()
	e_topMenu:on()
	reset()

	return 500
end

function leave()
	g_http:cancel(e_requestId)
	e_menu:off()
	e_topMenu:off()

	return 500
end

function reset()
	e_emailEdit:recursiveFocus()
	e_emailEdit:reset()
	e_passwordEdit:reset()
	e_passwordConfirmEdit:reset()
	e_agreeCheck:uncheck()
	e_createButton:uncheck()
end

function createAccount()
	if g_app.isMobile() then
		local menu = modules.menu_login.getCreateAccountMenu()

		e_emailEdit = menu:child("email")
		e_passwordEdit = menu:child("password")
		e_passwordConfirmEdit = menu:child("passwordConfirm")
		e_agreeCheck = menu:rchild("agree")
	end

	if not e_agreeCheck:isChecked() then
		UIMessageBox.displayOkBox("ErrorMessageBox", "xf071", tr("You must agree to the Terms and rules of PokeXGames"))

		return
	end

	if not e_emailConfirmEdit.valid then
		UIMessageBox.displayOkBox("ErrorMessageBox", "xf071", tr("The email and its confirmation are not the same."))

		return
	end

	if e_createButton then
		if e_createButton:isChecked() then
			return
		end

		e_createButton:check()
	end

	local credentials = {
		email = e_emailEdit:getText(),
		password = e_passwordEdit:getText(),
		confirmPassword = e_passwordConfirmEdit:getText(),
		agree = e_agreeCheck:isChecked()
	}

	if g_app.isMobile() then
		e_emailEdit = nil
		e_passwordEdit = nil
		e_passwordConfirmEdit = nil
		e_agreeCheck = nil
	end

	e_requestId = g_http:post("/api/create", cjson.encode(credentials), function(status, body, header)
		if e_createButton then
			e_createButton:uncheck()
		end

		if status == HttpStatus.ClientDisconnect or status == HttpStatus.OperationAborted then
			return
		end

		if status == HttpStatus.Ok then
			body = g_http:getBodyFromReceivedRequest(e_requestId)

			local res = cjson.decode(body)

			if res.worlds then
				_G.WORLDS = res.worlds

				modules.menu_community.Highscores.updateWorlds()
				modules.menu_community.Pokemons.updateWorlds()
				modules.menu_createcharacter.updateWorldInfos()
			end

			g_settings.setBoolean("haveAccount", true)

			if not modules.menu_updater.isUpdated() then
				local accountResult = Account.create(res.account.id, credentials.password, res.account)

				modules.menu_login.setCredentials(accountResult:getNumber(), credentials.password, true)
				g_states:pushState("menu_login")

				return
			end

			_G.g_account = Account.create(res.account.id, credentials.password, res.account, true)

			modules.menu_navbar.setProfile({
				avatar = "common112",
				name = g_account:getEmail()
			})
			g_states:pushState("menu_createcharacter")
			g_sounds.playSoundEffectEx("ui/success_01", g_sounds.getInterfaceVolume())
		elseif status == HttpStatus.BadRequest then
			UIMessageBox.displayOkBox("ErrorMessageBox", "xf071", body)
		else
			UIMessageBox.displayOkBox("ErrorMessageBox", "xf071", tr("%s (Error %d)", body, status))
		end
	end)
end
