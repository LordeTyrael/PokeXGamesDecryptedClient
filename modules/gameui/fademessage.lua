-- chunkname: @/assets/modules/gameui/fademessage.klua

local fadeMessage

g_fadeMessage = {}

function g_fadeMessage.init()
	fadeMessage = g_styler:fork("fademessage"):createWidget("FadeMessage", g_rootWidget)
	e_guarder = fadeMessage:createOrGetGuarder()

	e_guarder:connect(g_game, "onGameEnd", function()
		fadeMessage:hide()
	end)
end

function g_fadeMessage.terminate()
	fadeMessage = nil
	_G.displayFadeMessage = nil
end

function g_fadeMessage.display(message, position, fadeDelay, centerInPosition)
	fadeMessage:cancelTransitions()
	fadeMessage:raise()
	fadeMessage:show()
	fadeMessage:setOpacity(1)
	fadeMessage:setText(message)

	if centerInPosition then
		local textSize = fadeMessage:getTextSize()

		position.x = position.x - textSize.width / 2
		position.y = position.y - textSize.height / 2
	end

	fadeMessage:setPosition(position)
	fadeMessage:bindRectToParent()

	fadeDelay = fadeDelay or 500

	local fadeDuration = 1500
	local fadeDistance = (fadeDelay + fadeDuration) / 1000 * 15

	fadeMessage:applyTransition("y", position.y - dpunittopixels(fadeDistance .. "sp"), fadeDuration + fadeDelay .. "ms")
	e_guarder:rescheduleEvent("fade-start", function()
		local transition = fadeMessage:applyTransition("opacity", 0, fadeDuration .. "ms")

		transition:setFinishedCallback(function(self)
			self:hide()
		end)
	end, fadeDelay)
end

_G.displayFadeMessage = g_fadeMessage.display
