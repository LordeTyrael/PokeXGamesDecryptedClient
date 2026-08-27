-- chunkname: @/assets/modules/gameui/gamemessagebox.klua

function g_game.displayErrorBox(message, destroyOnLoseFocus, okCb, buttonText, singleLine)
	local messageBox = UIMessageBox.displayOkBox(singleLine and "SingleLineErrorMessageBox" or "ErrorMessageBox", "xf071", message, okCb)

	messageBox:setDestroyOnLoseFocus(destroyOnLoseFocus == true)

	if buttonText then
		messageBox:rchild("okButton"):setText(buttonText)
	end
end

function g_game.displayYesNoBox(message, yesCb, noCb, destroyOnLoseFocus, yesText, noText, singleLine, delayToConfirm)
	local messageBox = UIMessageBox.displayYesNoBox("MessageBox", "xf128", message, yesCb, noCb, delayToConfirm)

	messageBox:setDestroyOnLoseFocus(destroyOnLoseFocus == true)

	if yesText then
		messageBox:rchild("yesButton"):setText(yesText)
	end

	if noText then
		messageBox:rchild("noButton"):setText(noText)
	end
end

function g_game.displayCustomBox(message, buttons)
	local function confirmCallback(messageBox)
		local focusedChild = messageBox:getFocusedChild()

		if not focusedChild then
			return
		end

		local index = focusedChild:getIndex()
		local button = buttons[index]

		if not button then
			return
		end

		if button.callbackFunc then
			button.callbackFunc()
		end
	end

	local function cancelCallback()
		return
	end

	local messageBox = UIMessageBox.displayCustomBox("LargeMessageBox", nil, message, buttons, confirmCallback, cancelCallback)

	messageBox:bindKeyPress("Left", function()
		messageBox:focusPreviousChild()
	end)
	messageBox:bindKeyPress("Right", function()
		messageBox:focusNextChild()
	end)

	for index, button in ipairs(buttons) do
		if button.focus then
			local child = messageBox:getChildByIndex(index)

			if child then
				child:focus()

				break
			end
		end
	end
end
