-- chunkname: @/assets/modules/uilib/uimdidock.klua

UIMDIDock = extends(UIWidget, "UIMDIDock")

function UIMDIDock.create()
	local mdiDock = UIMDIDock.internalCreate()

	mdiDock:setPhantom(true)

	return mdiDock
end

function UIMDIDock:fitAllHorizontal(noRemoveChild)
	local sumWidth = 0
	local children = self:getChildren()

	for i = 1, #children do
		if children[i]:isVisible() then
			sumWidth = sumWidth + children[i]:getWidth()
		end
	end

	local selfWidth = self:getWidth() - (self:getPaddingLeft() + self:getPaddingRight())

	if sumWidth <= selfWidth then
		return
	end

	local widgetsToBeResized = {}
	local neededSpace = sumWidth - selfWidth
	local canResize = false

	for i = #children, 1, -1 do
		local child = children[i]

		if child ~= noRemoveChild and child:isVisible() and child:isResizeable() then
			local childWidth = child:getWidth()
			local availableSpace = childWidth - child:getResizeMinimumWidth()

			if availableSpace > 0 then
				local removedSpace = math.min(neededSpace, availableSpace)

				neededSpace = neededSpace - removedSpace

				table.insert(widgetsToBeResized, {
					widget = child,
					newWidth = childWidth - removedSpace
				})

				if neededSpace <= 0 then
					canResize = true

					break
				end
			end
		end
	end

	if canResize then
		for _, child in ipairs(widgetsToBeResized) do
			child.widget:setWidth(child.newWidth, true)
		end

		sumWidth = selfWidth
	else
		local maximumWidth = selfWidth - (sumWidth - noRemoveChild:getWidth())

		if noRemoveChild:isResizeable() and maximumWidth >= noRemoveChild:getResizeMinimumWidth() then
			sumWidth = sumWidth - noRemoveChild:getWidth() + maximumWidth

			local guarder = self:createOrGetGuarder()

			guarder:addEvent(function()
				noRemoveChild:setWidth(maximumWidth)
			end)
		end
	end

	local removeChildren = {}

	for i = #children, 1, -1 do
		if sumWidth <= selfWidth then
			break
		end

		local child = children[i]

		if child ~= noRemoveChild and child:isVisible() and not child.save then
			local childWidth = child:getWidth()

			sumWidth = sumWidth - childWidth

			table.insert(removeChildren, child)
		end
	end

	for i = #children, 1, -1 do
		if sumWidth <= selfWidth then
			break
		end

		local child = children[i]

		if child ~= noRemoveChild and child:isVisible() and child.save then
			local childWidth = child:getWidth()

			sumWidth = sumWidth - childWidth

			table.insert(removeChildren, child)
		end
	end

	return removeChildren
end

function UIMDIDock:fitAllVertical(noRemoveChild)
	local sumHeight = 0
	local children = self:getChildren()

	for i = 1, #children do
		if children[i]:isVisible() then
			sumHeight = sumHeight + children[i]:getHeight()
		end
	end

	local selfHeight = self:getHeight() - (self:getPaddingTop() + self:getPaddingBottom())

	if sumHeight <= selfHeight then
		return
	end

	local widgetsToBeResized = {}
	local neededSpace = sumHeight - selfHeight
	local canResize = false

	for i = #children, 1, -1 do
		local child = children[i]

		if child ~= noRemoveChild and child:isVisible() and child:isResizeable() then
			local childHeight = child:getHeight()
			local availableSpace = childHeight - child:getResizeMinimumHeight()

			if availableSpace > 0 then
				local removedSpace = math.min(neededSpace, availableSpace)

				neededSpace = neededSpace - removedSpace

				table.insert(widgetsToBeResized, {
					widget = child,
					newHeight = childHeight - removedSpace
				})

				if neededSpace <= 0 then
					canResize = true

					break
				end
			end
		end
	end

	if canResize then
		for _, child in ipairs(widgetsToBeResized) do
			child.widget:setHeight(child.newHeight, true)
		end

		sumHeight = selfHeight
	else
		local maximumHeight = selfHeight - (sumHeight - noRemoveChild:getHeight())

		if noRemoveChild:isResizeable() and maximumHeight >= noRemoveChild:getResizeMinimumHeight() then
			sumHeight = sumHeight - noRemoveChild:getHeight() + maximumHeight

			local guarder = self:createOrGetGuarder()

			guarder:addEvent(function()
				noRemoveChild:setHeight(maximumHeight)
			end)
		end
	end

	local removeChildren = {}

	for i = #children, 1, -1 do
		if sumHeight <= selfHeight then
			break
		end

		local child = children[i]

		if child ~= noRemoveChild and child:isVisible() and not child.save then
			local childHeight = child:getHeight()

			sumHeight = sumHeight - childHeight

			table.insert(removeChildren, child)
		end
	end

	for i = #children, 1, -1 do
		if sumHeight <= selfHeight then
			break
		end

		local child = children[i]

		if child ~= noRemoveChild and child:isVisible() and child.save then
			local childHeight = child:getHeight()

			sumHeight = sumHeight - childHeight

			table.insert(removeChildren, child)
		end
	end

	return removeChildren
end

function UIMDIDock:fitAll(noRemoveChild)
	if not self:isVisible() then
		return
	end

	if not noRemoveChild then
		local children = self:getChildren()

		if #children > 0 then
			noRemoveChild = children[#children]
		else
			return
		end
	end

	local removeChildren
	local layoutType = self:getLayoutType()

	if layoutType == "verticalBox" then
		removeChildren = self:fitAllVertical(noRemoveChild)
	elseif layoutType == "horizontalBox" then
		removeChildren = self:fitAllHorizontal(noRemoveChild)
	end

	if removeChildren then
		for i = 1, #removeChildren do
			removeChildren[i]:close(true)
		end
	end
end

function UIMDIDock:onDrop(widget, mousePos)
	if widget:getClassName() == "UIMDIWindow" then
		local oldParent = widget:getParent()

		if oldParent == self then
			return true
		end

		if oldParent then
			oldParent:removeChild(widget)
		end

		if widget.movedWidget then
			local index = self:getChildIndex(widget.movedWidget)

			self:insertChild(index + widget.movedIndex, widget)
		else
			self:addChild(widget)
		end

		self:fitAll(widget)

		return true
	end
end

function UIMDIDock:order()
	local children = self:getChildren()

	for i = 1, #children do
		if not children[i].loaded then
			return
		end
	end

	for i, child in ipairs(children) do
		local index = children[i].mdiDockIndex

		if index then
			local index = math.min(self:getChildCount(), index)

			self:moveChildToIndex(children[i], index)
		end
	end
end

function UIMDIDock:saveChildren()
	local children = self:getChildren()
	local ignoreIndex = 0

	for i = 1, #children do
		if children[i].save then
			children[i]:saveParentIndex(self:getId(), i - ignoreIndex)
		else
			ignoreIndex = ignoreIndex + 1
		end
	end
end

function UIMDIDock:onGeometryChange(oldRect, newRect)
	self:fitAll()
end
