-- chunkname: @/assets/modules/menu_background/menu_background.klua

local p_unlockCallback, p_currentMessage

function init()
	local styler = g_styler:fork("menu_background")

	e_background = styler:createWidget("MenuBackground", g_rootWidget)

	e_background:setImageSource(modules.loading.getBestBackgroundImage())

	e_overlay = styler:createWidget("BackgroundOverlay", g_rootWidget)
	e_messagePanel = styler:createWidget("BackgroundLoadingMessage", g_rootWidget)
	e_cancelButton = styler:createWidget("BackgroundCancelButton", g_rootWidget)
	e_message = e_messagePanel:getChildById("message")
	e_progress = e_messagePanel:getChildById("progress")
	e_hideNews = e_background:getChildById("hideNews")

	e_hideNews:setChecked(g_settings.getBoolean("hideNews") == true)
	e_hideNews:change()

	e_muteBtn = e_background:getChildById("muteBtn")

	e_muteBtn:setChecked(g_settings.getBoolean("muteStartupMusic") == true)

	e_backgroundTextWindow = styler:createWidget("BackgroundTextWindow", g_rootWidget)

	g_states:refreshState()
end

function terminate()
	e_background:destroy()
	e_overlay:destroy()
	e_cancelButton:destroy()
	e_messagePanel:destroy()
	e_backgroundTextWindow:destroy()
end

function show()
	if e_background:isOn() then
		return
	end

	e_background:on()

	if not g_states:isState("menu_login") then
		e_hideNews:off()
		e_muteBtn:off()
	end

	playStartupMusic()
	unlock()

	return true
end

function hide()
	e_background:off()
end

function lock(cb)
	if e_overlay:isOn() then
		return false
	end

	e_overlay:on()

	p_unlockCallback = cb

	return true
end

function unlock(callcb)
	if not e_overlay:isOn() then
		return false
	end

	e_overlay:off()

	if p_unlockCallback and callcb == true then
		p_unlockCallback()
	end

	p_unlockCallback = nil

	return true
end

function displayMessage(msg, style, isCentered, cancelCb, cancelText)
	if msg == p_currentMessage then
		return
	end

	local delay = "250ms"

	if not e_messagePanel:isChecked() then
		_resetMessage()
	end

	if not isCentered then
		e_messagePanel:setMargin(0)
	end

	e_messagePanel:check()
	e_progress:setChecked(style == "load")

	local dots = 0
	local cycleMessage

	function cycleMessage(self, forwarded)
		if forwarded then
			return
		end

		dots = (dots + 1) % 4

		local text = e_message:getText() .. "."
		local transition = e_message:applyTransition("text", dots == 0 and msg or text, delay)

		transition:setFinishedCallback(cycleMessage)
	end

	e_message:cancelTransitions()

	local transition = e_message:applyTransition("text", msg, delay)

	if style == "load" and not g_particleFactory.isEnabled() then
		transition:setFinishedCallback(cycleMessage)
	end

	if g_game.isOnline() then
		e_messagePanel:raise()
	end

	if cancelCb then
		e_cancelButton:setText(cancelText or e_cancelButton.baseText)
		e_cancelButton:on()

		e_cancelButton.onClick = cancelCb
	else
		e_cancelButton:off()

		e_cancelButton.onClick = nil
	end

	p_currentMessage = msg
end

function displayLoadMessage(msg, isCentered, cancelCb)
	displayMessage(msg, "load", isCentered, cancelCb)

	if isCentered then
		return e_messagePanel
	end
end

function displayStaticMessage(msg, isCentered)
	displayMessage(msg, "static", isCentered)

	if isCentered then
		return e_messagePanel
	end
end

function displayTextWindow(title, text, callback)
	local titleWidget = e_backgroundTextWindow:rchild("title")

	titleWidget:setText(title)

	local textWidget = e_backgroundTextWindow:rchild("text")

	textWidget:clearText()
	textWidget:setHeight(1)
	textWidget:setHTML(text)

	local scrollbar = e_backgroundTextWindow:rchild("scrollbar")

	scrollbar:reset()

	e_closeTextWindowCallback = callback

	e_backgroundTextWindow:raiseActivate()
end

function hideTextWindow()
	e_backgroundTextWindow:hide()

	if e_closeTextWindowCallback then
		e_closeTextWindowCallback()

		e_closeTextWindowCallback = nil
	end
end

function toggleCancelButton(cb, text)
	if cb then
		e_cancelButton:setText(text or e_cancelButton.baseText)
		e_cancelButton:on()

		e_cancelButton.onClick = cb
	else
		e_cancelButton:off()

		e_cancelButton.onClick = nil
	end
end

function hideMessage(now)
	p_currentMessage = nil

	e_messagePanel:uncheck()

	if now then
		e_messagePanel:forwardTransitions()
		e_message:forwardTransitions()
		e_progress:forwardTransitions()
	end

	if e_cancelButton:isOn() then
		e_cancelButton:off()

		e_cancelButton.onClick = nil

		if now then
			e_cancelButton:forwardTransitions()
		end
	end
end

function displayOkBox(icon, ...)
	return UIMessageBox.displayOkBox(icon == "error" and "ErrorMessageBox" or "MessageBox", icon, ...)
end

function displayOkBoxCentered(widget, icon, ...)
	return UIMessageBox.displayOkBox(icon == "error" and "ErrorMessageBox" or "MessageBox", icon, ...):centerIn(widget:getId())
end

function handleException(e, cb, widget)
	local msg

	if type(e) == "string" then
		msg = e
	elseif e:isError("HttpError", HttpStatus.OperationAborted) then
		return false
	elseif e:isError("HttpError", HttpStatus.BadGateway) then
		msg = tr("Maintenance in progress. Please check our social media channels for more information.")
	elseif e:isError("HttpError") then
		msg = tr(e:getMessage())
	else
		msg = e:getUserMessage()

		lError(e:getTracebackMessage())
	end

	if widget then
		displayOkBoxCentered(widget, "error", msg, cb)
	else
		displayOkBox("error", msg, cb)
	end

	return true
end

function canHideNews(canHide)
	e_hideNews:setOn(canHide)
	e_hideNews:setEnabled(canHide)
	e_muteBtn:setOn(canHide)
end

function isNewsHidden()
	return e_hideNews:isChecked()
end

function isShowingMessage()
	return e_messagePanel:isChecked()
end

function checkUnseenNews(ignoreHideNews)
	local menu = modules.menu_news.getMenu()

	if menu:isOn() then
		uncheckUnseenNews()
		modules.menu_news.setLastSeenNews()

		return
	end

	modules.menu_navbar.checkNews()

	if not ignoreHideNews and e_hideNews:isChecked() and e_hideNews:isOn() then
		e_hideNews:setCustomState("unseen", true)
	end
end

function uncheckUnseenNews()
	e_hideNews:setCustomState("unseen", false)
	modules.menu_navbar.uncheckNews()
end

function onToggleStartupMusic(mute)
	if not g_game.isOnline() then
		g_sounds.clearMusicQueue()

		if mute then
			g_sounds.stopMusic(1000)
		else
			g_sounds.queueMusicEx("music/startup", 0.15)
		end
	end

	if mute ~= e_muteBtn:isChecked() then
		e_muteBtn:setChecked(mute)
	end
end

function _resetMessage()
	e_message:clearText()
	e_message:setWidth("190sp")
	e_progress:setWidth("1sp")
	e_messagePanel:setWidth("190sp")
end

function _onCheckHideNews(self)
	if e_hideNews:hasCustomState("unseen") then
		modules.menu_navbar.uncheckNews()
		self:setCustomState("unseen", false)
	end

	local checked = self:isChecked()

	if g_states:isState("menu_login") then
		modules.menu_news.setMenuOn(not checked)
	end

	g_settings.set("hideNews", checked)
end

function playStartupMusic()
	g_sounds.clearMusicQueue()

	if not g_settings.getBoolean("muteStartupMusic") then
		g_sounds.queueMusicEx("music/startup", 0.15)
	end
end
