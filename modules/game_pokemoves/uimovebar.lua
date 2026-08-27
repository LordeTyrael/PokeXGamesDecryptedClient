-- chunkname: @/assets/modules/game_pokemoves/uimovebar.klua

UIMoveBar = extends(UIWidget, "UIMoveBar")

function UIMoveBar.create()
	local moveBar = UIMoveBar.internalCreate()

	moveBar.hotkeys = {}

	return moveBar
end

function UIMoveBar:resetOrder()
	for child in ivalues(self:getChildren()) do
		child:resetIndex()
	end

	self:resort()
end

function UIMoveBar:resort()
	self:sort(SortOrder.Ascending, function(a, b)
		local aVisible, bVisible = a:isExplicitlyVisible(), b:isExplicitlyVisible()

		if aVisible ~= bVisible then
			return aVisible and not bVisible
		end

		return a:getOrderIndex() < b:getOrderIndex()
	end)
	self:refreshMovesText()
end

function UIMoveBar:refreshMovesText()
	for child in ivalues(self:getChildren()) do
		child:refreshHotkeyText()
	end
end

function UIMoveBar:lock()
	self.locked = true
end

function UIMoveBar:unlock()
	self.locked = false
end

function UIMoveBar:setLocked(locked)
	self.locked = locked
end

function UIMoveBar:setLabelType(labelType)
	self.labelType = labelType

	self:refreshMovesText()
end

function UIMoveBar:setMoveHotkey(index, hotkey)
	self.hotkeys[tostring(index)] = hotkey

	local move = self:getChildByIndex(index)

	if not move then
		return
	end

	move:refreshHotkeyText()
end

function UIMoveBar:isLocked()
	return self.locked == true
end

function UIMoveBar:getCurrentMoves()
	local moves = {}

	for move in ivalues(self:getChildren()) do
		if move:isExplicitlyVisible() then
			_.push(moves, move)
		end
	end

	return moves
end

function UIMoveBar:getLabelType(labelType)
	return self.labelType
end

function UIMoveBar:getMoveHotkey(index)
	return self.hotkeys[tostring(index)] or ""
end

function UIMoveBar:getMoveByCastIndex(index)
	for child in ivalues(self:getChildren()) do
		if child:getCastIndex() == index then
			return child
		end
	end
end
