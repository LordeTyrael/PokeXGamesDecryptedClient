-- chunkname: @/assets/modules/gameui/uiitem.klua

function UIItem:onDragEnter(mousePos)
	if self:isVirtual() and not self.showDrag then
		return false
	end

	local item = self:getItem()

	if not item then
		return false
	end

	if self.dragPreviewItem then
		self.dragPreviewItem:destroy()

		self.dragPreviewItem = nil
	end

	self.currentDragThing = item

	if g_settings.getBoolean("showDragPreviewItem") then
		self.dragPreviewItem = self:getStyler():createWidget("PreviewItem", g_gameRootPanel)

		self.dragPreviewItem:raise()
		self.dragPreviewItem:setItemId(self:getItemId())
		self.dragPreviewItem:setItemCount(self:getItemCount())

		local visualId = self:getVisualItemId()

		if visualId > 0 then
			self.dragPreviewItem:setVisualItemId(visualId)
		end

		self.dragPreviewItem:setOn(true)

		local displacementRatio = {}

		displacementRatio.x = (mousePos.x - self:getX()) / self:getWidth()
		displacementRatio.y = (mousePos.y - self:getY()) / self:getHeight()
		self.dragPreviewItem.displacementRatio = displacementRatio

		local function destroyDragPreview()
			if self.dragPreviewItem then
				self.dragPreviewItem:destroy()

				self.dragPreviewItem = nil
			end
		end

		connect(self, "onDestroy", destroyDragPreview)
		connect(self.dragPreviewItem, "onDestroy", function()
			disconnect(self, "onDestroy", destroyDragPreview)
		end)
	end

	g_mouse.pushCursor("sizeall")

	return true
end

function UIItem:onDragLeave(droppedWidget, mousePos)
	if self:isVirtual() and not self.showDrag then
		return false
	end

	self.currentDragThing = nil

	if self.dragPreviewItem then
		self.dragPreviewItem:destroy()

		self.dragPreviewItem = nil
	end

	g_mouse.popCursor("sizeall")

	self.hoveredWho = nil

	return true
end

function UIItem:onDragMove(mousePos, mouseMoved)
	local previewItem = self.dragPreviewItem

	if previewItem then
		local x = mousePos.x - previewItem:getWidth() * previewItem.displacementRatio.x
		local y = mousePos.y - previewItem:getHeight() * previewItem.displacementRatio.y

		previewItem:setPosition({
			x = x,
			y = y
		})
	end
end

function UIItem:onDrop(widget, mousePos)
	if not self:canAcceptDrop(widget, mousePos) then
		return false
	end

	local item = widget.currentDragThing

	if not item:isItem() or widget:getClassName() == "UIItem" and widget:isVirtual() then
		return false
	end

	local toPos = self.position
	local question

	if self.isinventory and item:isLockable() then
		question = tr("This item will be LOCKED in your account,\nthus you will be unable to trade or sell it once equipped,\nare you sure you want to equip this item?")
	end

	local itemPos = item:getPosition()

	if itemPos and toPos and itemPos.x == toPos.x and itemPos.y == toPos.y and itemPos.z == toPos.z then
		return false
	end

	local function moveFunc()
		if item:getCount() > 1 then
			g_countWindow.moveStackableItem(item, toPos)
		else
			g_game.move(item, toPos, 1)
		end
	end

	local fromContainer = item:isInInterface()
	local replacedItem = self:getItem()

	if not fromContainer and replacedItem and self.isPokemonSlot and item:isMoveable() and not g_localPlayer:isInHouse() then
		if replacedItem:isAskMove() then
			displayFadeMessage(tr("You can't throw this item from the Pokémon window to the ground."), mousePos)

			return
		end

		question = tr("Are you sure you want to replace this item?")
	end

	if question then
		UIMessageBox.displayYesNoBox("MessageBox", "xf128", question, moveFunc, function()
			return
		end)
	else
		moveFunc()
	end

	emit(self, "onDropItem", item)

	return true
end

function UIItem:onDestroy()
	if self.hoveredWho then
		self.hoveredWho = nil
	end
end

function UIItem:onHoverChange(hovered)
	if modules.game_look then
		modules.game_look.onHoverLook(self, hovered)
	end

	if self:isVirtual() or not self:isDraggable() then
		return
	end

	local draggingWidget = g_ui.getDraggingWidget()

	if draggingWidget and self ~= draggingWidget then
		local gotMap = draggingWidget:getClassName() == "UIMap"
		local gotItem = draggingWidget:getClassName() == "UIItem" and not draggingWidget:isVirtual()

		if hovered and (gotItem or gotMap) then
			draggingWidget.hoveredWho = self
		else
			draggingWidget.hoveredWho = nil
		end
	end
end

function UIItem:onItemChange(item)
	if modules.game_look then
		modules.game_look.onItemChange(self)
	end

	if item then
		local virtualItem = item:getVisual()

		if item:hasVisual() and virtualItem and self:getVisualItemId() ~= virtualItem then
			self:setVisualItemId(virtualItem)
		end
	end

	if self:isVirtual() then
		return
	end

	if not item then
		local guarder = self:createOrGetGuarder()

		guarder:addEvent(function()
			self:setTooltip(nil)
		end)
	end
end

function UIItem:onMouseDown()
	if not self:isDragging() then
		self.allowNextRelease = true
	end
end

function UIItem:onMouseUp(mousePosition, mouseButton)
	if self.allowNextRelease == false then
		self.allowNextRelease = true

		return true
	end

	if self:isVirtual() then
		return false
	end

	local item = self:getItem()

	if not item or not self:containsPoint(mousePosition) then
		return false
	end

	if g_settings.getBoolean("classicControl") and (g_mouse.isButtonPressed(MouseButton.Left) and mouseButton == MouseButton.Right or g_mouse.isButtonPressed(MouseButton.Right) and mouseButton == MouseButton.Left) then
		g_game.look(item)

		self.allowNextRelease = false

		return true
	end

	return g_gameActions.processMouseAction(mousePosition, mouseButton, nil, item, item, nil)
end

function UIItem:canAcceptDrop(widget, mousePos)
	if self:isVirtual() or not self:isDraggable() then
		return false
	end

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
