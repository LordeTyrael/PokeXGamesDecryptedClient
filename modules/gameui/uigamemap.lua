-- chunkname: @/assets/modules/gameui/uigamemap.klua

UIGameMap = extends(UIMap, "UIGameMap")
DefaultGameMapDimension = {
	width = 24,
	height = 14
}
DefaultGameMapVisibleDimension = {
	width = 21,
	height = 11
}

function UIGameMap.create()
	local gameMap = UIGameMap.internalCreate()

	gameMap:setDraggable(true)
	gameMap:setKeepAspectRatio(true)
	gameMap:setDrawLights(false)
	gameMap:setPlaySounds(true)
	gameMap:setLimitVisibleRange(true)
	gameMap:setMaxZoomOut(DefaultGameMapVisibleDimension.height)
	gameMap:setZoom(DefaultGameMapVisibleDimension.height)
	gameMap:setVisibleDimension(DefaultGameMapVisibleDimension)
	gameMap:enableCameraTransition(0.1, EaseEquation.Cubic, EaseFunction.Out, false, true, 0.4, 0.8)

	return gameMap
end

function UIGameMap:onDragEnter(mousePos)
	local tile = self:getTile(mousePos)

	if not tile then
		return false
	end

	local thing = tile:getTopMoveThing()

	if not thing then
		return false
	end

	if thing:isCreature() and thing:isFakeInvisible() then
		return false
	end

	if self.dragPreviewItem then
		self.dragPreviewItem:destroy()

		self.dragPreviewItem = nil
	end

	self.currentDragThing = thing

	if g_settings.getBoolean("showDragPreviewItem") and thing:isItem() and thing:isMoveable() then
		self.dragPreviewItem = self:getStyler():createWidget("PreviewItem", g_gameRootPanel)

		self.dragPreviewItem:setItemId(thing:getId())
		self.dragPreviewItem:setItemCount(thing:getCount())

		if thing:hasVisual() then
			self.dragPreviewItem:setVisualItemId(thing:getVisual())
		end

		self.dragPreviewItem:setOn(true)
	end

	g_mouse.pushCursor("sizeall")

	self.allowNextRelease = false

	return true
end

function UIGameMap:onDragLeave(droppedWidget, mousePos)
	self.currentDragThing = nil

	if self.dragPreviewItem then
		self.dragPreviewItem:destroy()

		self.dragPreviewItem = nil
	end

	self.hoveredWho = nil

	g_mouse.popCursor("sizeall")

	return true
end

function UIGameMap:onDragMove(mousePos, mouseMoved)
	local previewItem = self.dragPreviewItem

	if previewItem then
		local x = mousePos.x - previewItem:getWidth()
		local y = mousePos.y - previewItem:getHeight()

		previewItem:setPosition({
			x = x,
			y = y
		})
	end
end

function UIGameMap:onDrop(widget, mousePos)
	if not self:canAcceptDrop(widget, mousePos) then
		return false
	end

	local tile = self:getTile(mousePos)

	if not tile then
		return false
	end

	local thing = widget.currentDragThing

	if not thing then
		return false
	end

	local toPos = tile:getPosition()
	local thingPos = thing:getPosition()

	if not thingPos then
		return false
	end

	if thingPos.x == toPos.x and thingPos.y == toPos.y and thingPos.z == toPos.z then
		return false
	end

	local modifier = gameutil.getKeyboardModifier()

	local function moveFunc()
		if thing:isItem() and thing:getCount() > 1 then
			g_countWindow.moveStackableItem(thing, toPos, nil, modifier)
		else
			g_game.move(thing, toPos, 1)
		end
	end

	local askMove
	local fromContainer = thing:isItem() and thing:isInInterface()
	local fromLockedContainer = fromContainer and (widget.parentContainerWindow and widget.parentContainerWindow.isLocked or widget.isPokemonSlot)

	if fromContainer and (thing:isAskMove() or thing:isContainer()) then
		if not g_localPlayer:isInHouse() and fromLockedContainer then
			if widget.isPokemonSlot then
				displayFadeMessage(tr("You can't throw this item from the Pokémon window to the ground."), mousePos)
			else
				displayFadeMessage(tr("You can't throw this item from a locked container to the ground."), mousePos)
				widget.parentContainerWindow:animateLockWidget()
			end

			return false
		end

		askMove = true
	end

	if tile:hasTrashholder() and thing:isItem() and not thing:isNotMoveable() then
		UIMessageBox.displayYesNoBox("MessageBox", "xf128", tr("Are you sure you want to discard this item? You will NOT be able to recover it."), moveFunc)
	elseif askMove or fromLockedContainer then
		UIMessageBox.displayYesNoBox("MessageBox", "xf128", tr("Are you sure you want to drop this item?"), moveFunc)
	else
		moveFunc()
	end

	return true
end

function UIGameMap:onMouseDown()
	if not self:isDragging() then
		self.allowNextRelease = true
	end
end

function UIGameMap:onMouseUp(mousePosition, mouseButton)
	if not self.allowNextRelease then
		return true
	end

	local autoWalkPos = self:getPosition(mousePosition)

	if not autoWalkPos then
		return false
	end

	local localPlayerPos = g_localPlayer:getPosition()

	if not localPlayerPos then
		return false
	end

	if autoWalkPos.z ~= localPlayerPos.z then
		local dz = autoWalkPos.z - localPlayerPos.z

		autoWalkPos.x = autoWalkPos.x + dz
		autoWalkPos.y = autoWalkPos.y + dz
		autoWalkPos.z = localPlayerPos.z
	end

	local lookThing, useThing, creatureThing, multiUseThing
	local tile = self:getTile(mousePosition)

	if tile then
		lookThing = tile:getTopLookThing()
		useThing = tile:getTopUseThing()
		creatureThing = tile:getTopCreature()
	end

	local ret = g_gameActions.processMouseAction(mousePosition, mouseButton, autoWalkPos, lookThing, useThing, creatureThing)

	if ret then
		self.allowNextRelease = false
	end

	return ret
end

function UIGameMap:canAcceptDrop(widget, mousePos)
	if not widget or not widget.currentDragThing then
		return false
	end

	local children = g_rootWidget:recursiveGetChildrenByPos(mousePos)

	for i = 1, #children do
		local child = children[i]

		if child == self then
			return true
		elseif not child:isPhantom() then
			return false
		end
	end

	error("Widget " .. self:getId() .. " not in drop list.")

	return false
end
