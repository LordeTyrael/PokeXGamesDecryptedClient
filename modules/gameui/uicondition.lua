-- chunkname: @/assets/modules/gameui/uicondition.klua

UICondition = extends(UIWidget, "UICondition")

function UICondition.create()
	local condition = UICondition.internalCreate()

	return condition
end

function UICondition:animateCooldown(duration, finishedCallback)
	local displayedItem = self:child("displayedItem")

	if displayedItem then
		self:cancelTransitions()
		self:child("displayedItem"):off()
	end

	self:setText(gameutil.convertTimeMillis(duration, 10))

	local lastUpdateTime
	local progressRect = self:child("progressRect")

	progressRect:setPercent(0)

	self.transition = progressRect:applyTransition("percent", 100, duration .. "ms")

	self.transition:setValueCallback(function(widget, value)
		local percent = math.floor(value)

		if lastUpdateTime and math.millis() - lastUpdateTime < 50 and widget:getPercent() == percent then
			return
		end

		lastUpdateTime = math.millis()

		widget:setPercent(percent)

		local timeLeft = math.ceil(duration * (1 - value / 100))
		local newText = gameutil.convertTimeMillis(timeLeft, 10)
		local parent = widget:getParent()

		parent:setText(newText)

		parent.cooldownTimeLeft = timeLeft
	end)

	if finishedCallback then
		self.transition:setFinishedCallback(finishedCallback)
	else
		self.transition:setFinishedCallback(function(widget)
			widget:setPercent(100)
			widget:getSiblingWidget("displayedItem"):on()

			local parent = widget:getParent()

			parent:clearText()

			parent.cooldownTimeLeft = nil
		end)
	end
end

function UICondition:getCooldownTimeLeft()
	return self.cooldownTimeLeft or 0
end
