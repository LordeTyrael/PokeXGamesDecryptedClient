-- chunkname: @/assets/modules/game_textmessage/textmessage.klua

function init()
	e_styler = g_styler:fork("textmessage")

	local parent = g_gameMapPanel:getParent()

	e_messagesPanel = e_styler:createWidget("TextMessage", parent)
	e_centerMessagesPanel = e_styler:createWidget("CenterTextMessage", parent)
	e_guarder = guarder.new(e_messagesPanel, e_centerMessagesPanel)

	e_guarder:connect(g_game, "onTextMessage", displayMessage)
	e_guarder:connect(g_game, "onEnterCity", displayTitle)
	e_guarder:connect(g_game, "onGameMessageBox", displayGameMessageBox)
	e_guarder:connect(g_game, "onGameEnd", clearMessages)
	e_guarder:connect(g_game, "onWatchEnd", clearMessages)
	e_guarder:connect(LocalPlayer, "onAutoWalkFail", function()
		displayFailureMessage(tr("There is no way."))
	end)
end

function terminate()
	e_guarder:destroy()
end

local function calculateVisibleTime(text)
	return math.max(#text * 100, 4000)
end

function displayMessage(mode, text)
	if not g_game.isOnline() then
		return
	end

	local msgtype = MessageTypes[mode]

	if not msgtype then
		lError("unhandled onTextMessage message mode " .. mode .. ": " .. text)

		return
	end

	if msgtype == MessageSettings.none then
		return
	end

	if msgtype.consoleTab ~= nil and (msgtype.consoleOption == nil or g_settings.getBoolean(msgtype.consoleOption)) and modules.game_console then
		modules.game_console.addText(text, msgtype, tr(msgtype.consoleTab))
	end

	if msgtype.screenTarget then
		local label = translateScreenTarget(msgtype.screenTarget)

		if label.hideEvent then
			label.hideEvent:cancel()
		end

		e_guarder:releaseAcquire(label, function()
			if label.hideEvent then
				label.hideEvent:cancel()
			end

			label:hide()
		end)

		label.hideEvent = g_eventDispatcher.schedule(function()
			label:hide()

			label.hideEvent = nil
		end, calculateVisibleTime(text))

		label:setText(text)
		label:setColor(msgtype.color)
		label:show()

		if label:getParent() == e_centerMessagesPanel then
			e_centerMessagesPanel:raise()
		end
	end
end

function displayPrivateMessage(text)
	displayMessage(MessageModes.Private, text)
end

function displayStatusMessage(text)
	displayMessage(MessageModes.Status, text)
end

function displayBlueMessage(text)
	displayMessage(MessageModes.Blue, text)
end

function displayFailureMessage(text)
	displayMessage(MessageModes.Failure, text)
end

function displayGameMessage(text)
	displayMessage(MessageModes.Game, text)
end

function displayBroadcastMessage(text)
	displayMessage(MessageModes.Warning, text)
end

function clearMessages()
	e_guarder:release(e_lowCenterLabel)
	e_guarder:release(e_highCenterLabel)
	e_guarder:release(e_middleCenterLabel)
	e_guarder:release(e_statusLabel)
	e_guarder:release(e_privateLabel)
	e_guarder:release(e_titleLabel)
	e_guarder:release(e_descriptionTitleLabel)
	modules.game_look.close(true)
end

function clearLabel(label)
	local labelWidget = translateScreenTarget(label)

	if labelWidget then
		e_guarder:release(labelWidget)
	end
end

function displayTitle(title, description, duration)
	title = title or ""
	duration = duration or TitleDefaultDuration

	local hideEvent = g_eventDispatcher.schedule(function()
		e_titleLabel:off()
	end, duration)

	e_guarder:releaseAcquire(e_titleLabel, function()
		hideEvent:cancel()
		e_titleLabel:off()
	end)
	e_titleLabel:forwardTransitions()
	e_titleLabel:on()
	e_titleLabel:setText(title)

	if description and description ~= "" then
		local hideDescEvent = g_eventDispatcher.schedule(function()
			e_descriptionTitleLabel:off()
		end, duration)

		e_guarder:releaseAcquire(e_descriptionTitleLabel, function()
			hideDescEvent:cancel()
			e_descriptionTitleLabel:off()
		end)
		e_descriptionTitleLabel:forwardTransitions()
		e_descriptionTitleLabel:on()
		e_descriptionTitleLabel:setText(description)
	end
end

function displayGameMessageBox(title, message)
	local msgBox = UIMessageBox.displayOkBox("MessageBox", "xf129", message)

	msgBox:setDestroyOnLoseFocus(true)
end

function setStatusMarginBottom(margin, skipTransition)
	if margin < 0 then
		e_messagesPanel:setMarginBottom(dpunittopixels(string.format("%dsp", 10 + margin)))

		margin = 0
	elseif e_messagesPanel:getMarginBottom() < math.round(dpunittopixels("10sp")) then
		e_messagesPanel:setMarginBottom("10sp")
	end

	if skipTransition then
		e_statusLabel:forwardTransitions()
		e_statusLabel:setMarginBottom(margin)
	else
		e_statusLabel:applyTransition("margin-bottom", margin, "200ms cubic")
	end
end

function translateScreenTarget(target)
	if target == "lowCenterLabel" then
		return e_lowCenterLabel
	elseif target == "highCenterLabel" then
		return e_highCenterLabel
	elseif target == "middleCenterLabel" then
		return e_middleCenterLabel
	elseif target == "statusLabel" then
		return e_statusLabel
	elseif target == "privateLabel" then
		return e_privateLabel
	end
end

function getMessagesPanel()
	return e_messagesPanel, e_centerMessagesPanel
end
