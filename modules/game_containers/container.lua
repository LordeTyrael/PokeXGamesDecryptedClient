-- chunkname: @/assets/modules/game_containers/container.klua

function Container:createWindow(containerWindow, previousContainer, shouldLoad)
	local doSetup = false

	if not containerWindow then
		containerWindow = e_styler:createWidget("ContainerWindow")
		doSetup = true
	end

	self.window = containerWindow

	containerWindow:setId("container" .. self:getId() .. "." .. g_game.getCharacterName())

	local containerPanel = containerWindow:getChildById("contentsPanel")
	local containerItemWidget = containerWindow:recursiveGetChildById("containerItemWidget")
	local headerWidget = containerWindow:getChildById("header")

	containerWindow:open()
	connect(containerWindow, "onClose", function()
		self:close()
	end)

	local upButton = containerWindow:recursiveGetChildById("up")

	if upButton then
		disconnect(upButton, "onClick")
		connect(upButton, "onClick", function()
			g_game.openParent(self)
		end)
		upButton:setVisible(self:hasParent())
	end

	local name = self:getName()

	if self:isInventoryBag() then
		containerItemWidget:clearItem()
		containerItemWidget:setImageSource("/assets/images_ui/game/topmenu/inventory")

		containerWindow.isInventory = true
		name = tr("Inventory")
	else
		containerItemWidget:setImageSource("")
		containerItemWidget:setItem(self:getContainerItem())
	end

	if self:hasParent() then
		headerWidget:setTextPaddingRight(dpunittopixels("72sp"))
	end

	containerWindow:setTitle(name)

	local scrollBar = containerWindow:getChildById("contentsScrollBar")

	scrollBar:mergeStyle(OTMLNode.fromTable({
		["$!on"] = {
			width = "10sp",
			opacity = 1
		}
	}))
	scrollBar:setValue(0)

	local layout = containerPanel:getLayout()

	disconnect(layout, "onNumRowsChange")
	containerPanel:destroyChildren()

	for slot = 0, self:getCapacity() - 1 do
		local itemWidget = e_styler:createWidget("ContainerItem", containerPanel, "item" .. slot)

		itemWidget:setItem(self:getItem(slot))
		itemWidget:setMargin(0)

		itemWidget.position = self:getSlotPosition(slot)
		itemWidget.parentContainerWindow = containerWindow
	end

	connect(layout, "onNumRowsChange", function(layout, numRows)
		containerWindow:setContentMaximumHeight(numRows * dpunittopixels("36sp"))
	end)
	containerWindow:setContentMaximumHeight(layout:getNumRows() * dpunittopixels("36sp"))

	local gamePanel = g_gameRootPanel:child("gameRightPanel")

	if shouldLoad then
		containerWindow:setup(gamePanel, true)
	elseif doSetup then
		containerWindow:setBaseParent(gamePanel)

		containerWindow.loaded = true
	end

	if not previousContainer and not shouldLoad then
		local itemsPerRow = math.ceil(self:getCapacity() / layout:getNumRows())
		local lastItemRow = math.ceil(self:getItemsCount() / itemsPerRow)
		local contentHeight = math.max(lastItemRow, 1) * dpunittopixels("36sp") + dpunittopixels("18sp")
		local parent = containerWindow:getParent()

		if parent:getClassName() == "UIMDIDock" then
			contentHeight = math.min(contentHeight, parent:getHeight() - parent:getChildrenRect(true).height)
		end

		containerWindow:setContentHeight(contentHeight)
	end

	containerWindow:setSavable(true)

	if self:isInventoryBag() then
		emit(g_game, "onCreateInventoryBag", self)
	end

	return containerWindow
end

function Container:destroyWindow()
	if not self.window then
		return
	end

	if self.window.isInventory then
		emit(g_game, "onDestroyInventoryBag", self)
	end

	self.window:destroy()

	self.window = nil
end

function Container:getWindow()
	return self.window
end

function Container:onOpen(previousContainer)
	local previousWindow

	if previousContainer then
		previousWindow = previousContainer.window
		previousContainer.window = nil
	end

	if previousWindow and previousWindow.isInventory then
		emit(g_game, "onDestroyInventoryBag", self)

		previousWindow.isInventory = nil
	end

	local shouldLoad = g_localPlayer.loadingContainers

	if not previousContainer and not shouldLoad then
		if not self.guarder then
			self.guarder = guarder.new()
		end

		self.guarder:readdEvent("create-window", function()
			self:createWindow(previousWindow, previousContainer, shouldLoad)
		end)
	else
		self:createWindow(previousWindow, previousContainer, shouldLoad)
	end
end

function Container:onClose()
	if self.guarder then
		self.guarder:destroy()

		self.guarder = nil
	end

	self:destroyWindow()
end

function Container:close()
	self:onClose()
	g_game.close(self)
end

function Container:updateContainerItems()
	if not self.window then
		return
	end

	for slot = 0, self:getCapacity() - 1 do
		local itemWidget = self.window:child("contentsPanel"):getChildById("item" .. slot)
		local item = self:getItem(slot)

		itemWidget:setItem(item)

		itemWidget.currentDragThing = nil
	end
end

function Container:onAddItem(slot, item)
	self:updateContainerItems()
end

function Container:onUpdateItem(slot, item, oldItem)
	if not self.window then
		return
	end

	local itemWidget = self.window:child("contentsPanel"):getChildById("item" .. slot)

	itemWidget:setItem(item)

	itemWidget.currentDragThing = nil
end

function Container:onRemoveItem(slot, item)
	if not self.window then
		return
	end

	self:updateContainerItems()
end

function Container:isInventoryBag()
	return self:getContainerItem():getId() == g_localPlayer:getInventoryItem(Slots.Bag):getId()
end

function Container:onChange()
	if self:isInventoryBag() then
		emit(g_game, "onBagInventoryChange")
	end
end
