-- chunkname: @/assets/modules/uilib/uipopup.klua

UIPopup = extends(UIWidget, "UIPopup")

local p_nextCreateTicks, _createPopup

function UIPopup.display(text, duration, icon, style, styler, sound)
	local t = g_clock.ticks()

	if not p_nextCreateTicks or t >= p_nextCreateTicks then
		_createPopup(text, duration, icon, style, styler, sound)

		p_nextCreateTicks = t + duration
	else
		g_eventDispatcher.schedule(function()
			_createPopup(text, duration, icon, style, styler, sound)
		end, p_nextCreateTicks - t)

		p_nextCreateTicks = p_nextCreateTicks + duration
	end
end

function _createPopup(text, duration, icon, style, styler, sound)
	local popup = styler:createWidget(style, g_rootWidget)

	popup:recursiveGetChildById("text"):setText(text)
	popup:recursiveGetChildById("icon"):setImageSource(icon)

	local guarder = popup:createOrGetGuarder()

	popup.destroyEvent = guarder:scheduleEvent(function()
		popup.destroyEvent = nil

		popup:destroy()
	end, duration)

	guarder:scheduleEvent(function()
		popup:setOn(false)
	end, duration - 500)
	connect(popup, "onDestroy", function(widget)
		if widget.destroyEvent then
			widget.destroyEvent:cancel()
		end
	end)
	popup:setOn(true)

	if sound then
		g_sounds.asyncPlaySoundEffect(sound)
	end
end
