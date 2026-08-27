-- chunkname: @/assets/modules/game_depot/depot.klua

local DEPOT_NO_PASS = 0
local DEPOT_PASSWORD_SET = 1
local DEPOT_UNLOCKED = 2

function init()
	e_styler = g_styler:fork("depotwindows")
	e_depotPasswordWindow = e_styler:createWidget("DepotPasswordWindow", g_gameRootPanel)
	e_currentPasswordWidget = e_depotPasswordWindow:rchild("currentPassword")
	e_currentPasswordLabel = e_depotPasswordWindow:rchild("currentPasswordLabel")
	e_newPasswordWidget = e_depotPasswordWindow:rchild("newPassword")
	e_newPasswordLabel = e_depotPasswordWindow:rchild("newPasswordLabel")
	e_confirmPasswordWidget = e_depotPasswordWindow:rchild("confirmPassword")
	e_confirmPasswordLabel = e_depotPasswordWindow:rchild("confirmPasswordLabel")
	e_resetPasswordButton = e_depotPasswordWindow:rchild("recoverPassword")
	e_guarder = guarder.new(e_depotPasswordWindow)

	e_guarder:connect(g_game, "onDepotState", onDepotState)
	e_guarder:connect(g_game, "onDepotPasswordWindow", onDepotPasswordWindow)
	e_guarder:connect(g_game, "onGameEnd", offline)
end

function terminate()
	e_guarder:destroy()
end

function offline()
	resetFields()
	e_depotPasswordWindow:hide()
end

function show()
	e_depotPasswordWindow:show()
	e_depotPasswordWindow:raise()
	e_depotPasswordWindow:focus()
end

function onClickCancel()
	resetFields()
	e_depotPasswordWindow:hide()
end

function onClickBackspace()
	local focusedTextEdit = e_depotPasswordWindow:child("windowBody"):getFocusedChild()

	focusedTextEdit:eraseLeft()
end

function resetFields()
	e_currentPasswordWidget:setText("")
	e_newPasswordWidget:setText("")
	e_confirmPasswordWidget:setText("")
end

function resetPassword()
	UIMessageBox.displayYesNoBox("MessageBox", "xf128", tr("Are you sure you want to reset your Pokémon Center locker password?"), function()
		g_game.depotLostPassword()
		e_depotPasswordWindow:hide()
	end)
end

function doPasswordWindow(current, new, func)
	resetFields()
	show()
	e_currentPasswordWidget:setVisible(current)
	e_currentPasswordLabel:setVisible(current)
	e_resetPasswordButton:setVisible(current)

	if current then
		e_currentPasswordWidget:focus()
	else
		e_newPasswordWidget:focus()
	end

	e_newPasswordWidget:setVisible(new)
	e_newPasswordLabel:setVisible(new)
	e_confirmPasswordWidget:setVisible(new)
	e_confirmPasswordLabel:setVisible(new)

	local function okFunc()
		func(e_currentPasswordWidget:getText(), e_newPasswordWidget:getText(), e_confirmPasswordWidget:getText())
		e_depotPasswordWindow:hide()
	end

	disconnect(e_depotPasswordWindow, "onEnter")
	disconnect(e_depotPasswordWindow, "onEscape")
	connect(e_depotPasswordWindow, "onEnter", okFunc)
	connect(e_depotPasswordWindow, "onEscape", onClickCancel)
	disconnect(e_depotPasswordWindow:rchild("buttonOk"), "onClick")
	connect(e_depotPasswordWindow:rchild("buttonOk"), "onClick", okFunc)
end

function displayErrorBox(error)
	local errorBox = UIMessageBox.displayOkBox("MessageBox", "xf128", error)

	errorBox:setDestroyOnLoseFocus(true)
end

function openChangePasswordWindow()
	doPasswordWindow(isPasswordSet(), true, function(currentPass, newPass, confirmPass)
		if #newPass ~= 8 then
			displayErrorBox(tr("New password must have 8 characters."))

			return
		elseif newPass ~= confirmPass then
			displayErrorBox(tr("New password confirmation is wrong."))

			return
		end

		if not isPasswordSet() then
			g_game.depotCreatePassword(newPass, confirmPass)

			g_localPlayer.depotState = DEPOT_PASSWORD_SET
		else
			g_game.depotChangePassword(currentPass, newPass, confirmPass)
		end
	end)
end

function openEnterPasswordWindow()
	doPasswordWindow(true, false, function(currentPass, newPass, confirmpass)
		g_game.depotEnterPassword(currentPass)
	end)
end

function openRemovePasswordWindow()
	doPasswordWindow(true, false, function(currentPass, newPass, confirmpass)
		g_game.depotRemovePassword(currentPass)
	end)
end

function isPasswordSet()
	return g_localPlayer.depotState ~= DEPOT_NO_PASS
end

function isUnlocked()
	return g_localPlayer.depotState == DEPOT_UNLOCKED
end

function onDepotState(state)
	g_localPlayer.depotState = state
end

function onDepotPasswordWindow()
	openEnterPasswordWindow()
end
