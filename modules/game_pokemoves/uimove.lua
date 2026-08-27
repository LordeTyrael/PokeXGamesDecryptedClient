-- chunkname: @/assets/modules/game_pokemoves/uimove.klua

UIMove = extends(UIWidget, "UIMove")

function UIMove.create()
	local moveItem = UIMove.internalCreate()

	moveItem:reset()

	return moveItem
end

function UIMove:reset()
	self:uncheck()
	self:cancelTransitions()
	self:setCastIndex()
	self:setIsPassive(false)

	self.cooldownTimeLeft = nil

	local progressRect = self:getChildById("progressRect")

	if progressRect then
		progressRect:cancelTransitions()
		progressRect:setBackgroundColor(progressRect.baseBackgroundColor)
		progressRect:setColor("white")
		progressRect:setPercent(100)
		progressRect:clearText()
	end

	local displayedItem = self:child("displayedItem")

	if displayedItem then
		displayedItem:on()
	end
end

function UIMove:resetIndex()
	self:setOrderIndex()
end

function UIMove:refreshHotkeyText()
	local parent = self:getParent()
	local label = self:child("moveHotkey")
	local labelType = parent:getLabelType()

	if labelType == 0 or self:isPassive() and labelType ~= 2 then
		label:setText("")
	else
		local index = self:getIndex()

		label:setText(labelType ~= 1 and self:getOrderIndex() or parent:getMoveHotkey(index))
	end
end

function UIMove:animateCooldown(duration)
	self:cancelTransitions()
	self:child("displayedItem"):off()

	local lastUpdateTime
	local progressRect = self:child("progressRect")

	progressRect:setPercent(0)

	local transition = progressRect:applyTransition("percent", 100, duration .. "ms")

	transition:setValueCallback(function(widget, value)
		local newPercent = math.floor(value)

		if lastUpdateTime and math.millis() - lastUpdateTime < 100 and widget:getPercent() == newPercent then
			return
		else
			lastUpdateTime = math.millis()
		end

		widget:setText(math.ceil(duration * (1 - value / 100) / 1000))
		widget:setPercent(newPercent)

		widget:getParent().cooldownTimeLeft = duration * (1 - value / 100)
	end)
	transition:setFinishedCallback(function(widget)
		widget:setPercent(100)
		widget:clearText()
		widget:getSiblingWidget("displayedItem"):on()

		widget:getParent().cooldownTimeLeft = nil
	end)
end

function UIMove:blink(bgColor, textColor)
	local guarder = self:createOrGetGuarder()

	if guarder:isAcquired("blink-" .. bgColor) then
		return
	end

	local pRect = self:child("progressRect")
	local bgColors = OTMLNode.fromTable({
		pRect.baseBackgroundColor,
		colortostring(Color.fromAlias(bgColor))
	})
	local textColors = OTMLNode.fromTable({
		"white",
		colortostring(Color.fromAlias(textColor))
	})

	pRect:applyAnimation("background-color", "0.5s 2 alternate", bgColors)
	pRect:applyAnimation("color", "0.5s 2 alternate", textColors)
	guarder:hold("blink-" .. bgColor, 1000)
end

function UIMove:blinkHotkey()
	local guarder = self:createOrGetGuarder()

	if guarder:isAcquired("blink-hotkey") then
		return
	end

	local hotkey = self:child("moveHotkey")

	hotkey:change()
	guarder:rescheduleEvent("blink-hotkey", function()
		hotkey:unchange()
	end, 500)
end

function getPokemonMovesCount()
	local count = 0

	for _, move in ipairs(g_localPlayer.pokemonMoves) do
		if move.word ~= "passive" then
			count = count + 1
		end
	end

	return count
end

function UIMove:cast()
	if g_localPlayer.pokemonMoves and not self:hasCastIndex() and not self:isVisible() then
		modules.game_textmessage.displayFailureMessage(tr("You can't cast move %d because your Pokémon only has %d moves.", self:getCastIndex(), getPokemonMovesCount()))

		return
	elseif self:isLocked() then
		modules.game_textmessage.displayFailureMessage(tr("You can't cast locked moves."))

		return
	elseif self:isVisible() and self:isOnCooldown() then
		self:blink("progress-red", "pallet-red-idle")
	else
		self:blinkHotkey()
	end

	g_game.talk("m" .. self:getCastIndex())

	if not self.castIndex then
		if self:isVisible() then
			lError("trying to cast move without cast index (order index %d, widget index %d)", self:getOrderIndex(), self:getIndex())
		end
	elseif g_localPlayer.pokemonMoves and self.castIndex > #g_localPlayer.pokemonMoves then
		lError("trying to cast move \"%d\" while having only %d moves", self.castIndex, #g_localPlayer.pokemonMoves)
	end

	return true
end

function UIMove:setIsPassive(isPassive)
	self.passive = isPassive
end

function UIMove:setIsLocked(isLocked)
	self.locked = isLocked

	self:setCustomState("locked", isLocked)
end

function UIMove:setCastIndex(index)
	self.castIndex = index
end

function UIMove:setOrderIndex(index)
	self.orderIndex = index
end

function UIMove:setRequiredLevel(requiredLevel)
	self.requiredLevel = requiredLevel
end

function UIMove:isOnCooldown()
	return self:child("progressRect"):getPercent() < 100
end

function UIMove:isPassive()
	return self.passive == true
end

function UIMove:isLocked()
	return self.locked == true
end

function UIMove:getCastIndex()
	return self.castIndex or self:getIndex()
end

function UIMove:getOrderIndex()
	return self.orderIndex or self:getCastIndex()
end

function UIMove:getCooldownTimeLeft()
	return self.cooldownTimeLeft or 0
end

function UIMove:getRequiredLevel()
	return self.requiredLevel or 0
end

function UIMove:hasCastIndex()
	return self.castIndex ~= nil
end

function UIMove:onClick(mousePos, mouseButton)
	if not self:isPassive() and mouseButton == MouseButton.Left then
		return self:cast()
	end
end

function UIMove:onDragEnter()
	local parent = self:getParent()

	if parent and parent:getClassName() == "UIMoveBar" and parent:isLocked() then
		emit(parent, "onMoveDragLocked")

		return false
	elseif not parent or parent:getClassName() ~= "UIMoveBar" or self:isPassive() then
		return false
	end

	return true
end

function UIMove:onDragLeave()
	return true
end

function UIMove:onDrop(widget, mousePos)
	local parent = self:getParent()

	if parent and widget and widget:getClassName() == "UIMove" and widget:isExplicitlyVisible() and not widget:isPassive() and not self:isPassive() then
		local orderIndex = self:getOrderIndex()

		self:setOrderIndex(widget:getOrderIndex())
		widget:setOrderIndex(orderIndex)
		parent:resort()
		emit(parent, "onOrderChange")

		return true
	end
end
