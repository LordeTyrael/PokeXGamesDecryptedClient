-- chunkname: @/assets/modules/uilib/uimdiwindow.klua

UIMDIWindow = extends(UIWindow, "UIMDIWindow")

function UIMDIWindow.create()
	local mdiWindow = UIMDIWindow.internalCreate()

	mdiWindow.savable = false
	mdiWindow.isClosed = false
	mdiWindow.isMinimized = false
	mdiWindow.isLocked = false
	mdiWindow.closeLocked = true
	mdiWindow.resizeEnabled = true

	return mdiWindow
end

function UIMDIWindow:open()
	self:setVisible(true)

	local parent = self:getParent()

	if not parent or not parent:isVisible() and self.baseParent ~= parent and self.baseParent:isVisible() then
		self.headerWidget:setVisible(true)
		self:setParent(self.baseParent)
		self:raise()
	end

	self.isClosed = false

	emit(self, "onOpen")
end

function UIMDIWindow:close(force)
	if not force and self.isLocked and not self.closeLocked then
		self:animateLockWidget()

		return
	end

	self:setVisible(false)

	self.isClosed = true

	emit(self, "onClose")
end

function UIMDIWindow:toggle()
	if self.isClosed or not self:getParent() or not self:getParent():isVisible() then
		self:open()
	else
		self:close()
	end
end

function UIMDIWindow:minimize(skipTransition)
	if not self.minimizeWidget then
		return
	end

	if self.maximizeTransition then
		self.maximizeTransition:forward()
	end

	self.isMinimized = true

	self.minimizeWidget:setOn(true)
	self:updateResizeBorders()

	if not self.maximizedHeight then
		self.maximizedHeight = self:getHeight()
	end

	local minimizedHeight = self:getHeaderHeight()

	if skipTransition then
		self:setHeight(minimizedHeight)
	else
		self:applyTransition("height", minimizedHeight, MDIWINDOW_MINIMIZE_TIME .. "ms")
	end

	emit(self, "onMinimize")
end

function UIMDIWindow:maximize(skipTransition)
	if not self.minimizeWidget then
		return
	end

	self.isMinimized = false

	self.minimizeWidget:setOn(false)

	local toHeight = math.min(self.maximizedHeight or self:getHeight(), self:getResizeMaximumHeight())

	if skipTransition then
		self:setHeight(toHeight)
		self:updateResizeBorders()
	else
		self.maximizeTransition = self:applyTransition("height", toHeight, MDIWINDOW_MINIMIZE_TIME .. "ms")

		self.maximizeTransition:setFinishedCallback(self.updateResizeBorders)
	end

	self.maximizedHeight = nil

	emit(self, "onMaximize")
end

function UIMDIWindow:lock()
	self.lockWidget:setOn(true)
	self:setDraggable(false)

	self.isLocked = true

	self:updateResizeBorders()
	emit(self, "onLock")
end

function UIMDIWindow:unlock()
	self.lockWidget:setOn(false)
	self:setDraggable(true)

	self.isLocked = false

	self:updateResizeBorders()
	emit(self, "onUnlock")
end

function UIMDIWindow:toggleMinimize()
	if self.isMinimized then
		self:maximize()
	else
		self:minimize()
	end
end

function UIMDIWindow:toggleLock()
	if self.isLocked then
		self:unlock()
	else
		self:lock()
	end
end

function UIMDIWindow:onDestroy()
	if self.movedWidget then
		self.setMovedChildMargin(self.movedOldMargin or 0)

		self.movedWidget = nil
		self.setMovedChildMargin = nil
		self.movedOldMargin = nil
		self.movedIndex = nil
	end

	if self.baseParent then
		self.baseParent = nil
	end
end

function UIMDIWindow:onSetup()
	self.headerWidget = self:getChildById("header")
	self.closeWidget = self.headerWidget:getChildById("close")
	self.minimizeWidget = self.headerWidget:getChildById("minimize")
	self.lockWidget = self.headerWidget:getChildById("lock")
	self.contentsPanel = self:getChildById("contentsPanel")
	self.contentsScrollBar = self:getChildById("contentsScrollBar")
	self.bottomResizeBorder = self:getChildById("bottomResizeBorder")
	self.rightResizeBorder = self:getChildById("rightResizeBorder")
	self.topResizeBorder = self:getChildById("topResizeBorder")
	self.leftResizeBorder = self:getChildById("leftResizeBorder")
	self.bottomRightResizeBorder = self:getChildById("bottomRightResizeBorder")
	self.topRightResizeBorder = self:getChildById("topRightResizeBorder")
	self.bottomLeftResizeBorder = self:getChildById("bottomLeftResizeBorder")
	self.topLeftResizeBorder = self:getChildById("topLeftResizeBorder")
	self.contentsPanel.defaultLayoutType = self.contentsPanel:getLayoutType()

	connect(self.closeWidget, "onClick", function()
		self:close()
	end)

	if self.minimizeWidget then
		connect(self.minimizeWidget, "onClick", function()
			self:toggleMinimize()
		end)
	end

	connect(self.lockWidget, "onClick", function()
		self:toggleLock()
	end)

	local baseParent = self.baseParent or self:getParent()

	self:setup(baseParent, true)
end

function UIMDIWindow:setup(baseParent, opened)
	self.baseParent = baseParent or g_rootWidget

	self:loadSettings(self.baseParent, opened)
end

function UIMDIWindow:loadSettings(baseParent, opened)
	local oldParent = self:getParent()
	local hasSettings = false
	local settings = g_settings.getTable("MDIWindows")

	if settings then
		local selfSettings = settings[self:getId()]

		if selfSettings and selfSettings.parentId ~= g_rootWidget:getId() then
			hasSettings = true

			local size = selfSettings.size

			if size then
				size.height = math.clamp(size.height, self:getResizeMinimumHeight(), self:getResizeMaximumHeight())
			end

			local position = selfSettings.position

			if selfSettings.parentId then
				local parent

				if selfSettings.parentId == baseParent:getId() then
					parent = baseParent
				else
					parent = baseParent:recursiveGetChildById(selfSettings.parentId)
					parent = parent or baseParent:backwardsGetWidgetById(selfSettings.parentId)
				end

				if parent then
					if parent:getClassName() == "UIMDIDock" and parent:isExplicitlyVisible() then
						if self.autoHideHeader then
							self.headerWidget:setVisible(false)
						end

						if size then
							self:setSize(size)
						end

						self.mdiDockIndex = selfSettings.mdiDockIndex

						self:setParent(parent)
						self:updateResizeBorders()
					else
						self:setParent(parent)

						if position then
							self:setPosition(position)
						end

						if size then
							self:setSize(size)
						end
					end
				end
			end

			if selfSettings.isLocked then
				self:lock()
			else
				self:unlock()
			end

			if selfSettings.isClosed then
				self:close()
			else
				self:open()
			end

			self.maximizedHeight = selfSettings.maximizedHeight

			if selfSettings.isMinimized then
				self:minimize(true)
			else
				self:maximize(true)
			end
		end
	end

	if not hasSettings then
		self:setParent(baseParent)

		if not baseParent:getClassName() == "UIMDIDock" then
			self:centerIn("parent")
		end

		if not opened then
			self:close()
		end
	end

	local newParent = self:getParent()

	if self.savable then
		if oldParent and oldParent:getClassName() == "UIMDIDock" then
			local guarder = self:createOrGetGuarder()

			guarder:addEvent(function()
				oldParent:order()
			end)
		end

		if newParent and newParent:getClassName() == "UIMDIDock" and newParent ~= oldParent then
			local guarder = self:createOrGetGuarder()

			guarder:addEvent(function()
				newParent:order()
			end)
		end
	end

	self.loaded = true

	self:fitOnParent()
end

function UIMDIWindow:saveSettings()
	if not self.savable then
		return
	end

	local parent = self:getParent()

	if not parent then
		return
	end

	local settings = g_settings.getTable("MDIWindows")

	settings = settings or {}

	local selfSettings = {}

	selfSettings.size = self:getSize()
	selfSettings.isLocked = self.isLocked
	selfSettings.isMinimized = self.isMinimized
	selfSettings.maximizedHeight = self.maximizedHeight
	selfSettings.isClosed = self.isClosed
	selfSettings.parentId = parent:getId()

	if parent:getClassName() == "UIMDIDock" then
		selfSettings.mdiDockIndex = parent:getChildIndex(self)
	end

	selfSettings.position = self:getPosition()
	settings[self:getId()] = selfSettings

	g_settings.set("MDIWindows", settings)
end

function UIMDIWindow:onStyleApply(styleName, styleNode)
	UIWidget.onStyleApply(self, styleName, styleNode)

	for id, node in pairs(styleNode:children()) do
		local parsed = true

		if node:tag() == "savable" then
			self:setSavable(node:valueBoolean())
		elseif node:tag() == "autohide-header" then
			self:setAutoHideHeader(node:valueBoolean())
		elseif node:tag() == "content-minimum-height" then
			local guarder = self:createOrGetGuarder()

			guarder:addEvent(function()
				self:setContentMinimumHeight(node:valueDPUnit())
			end)
		elseif node:tag() == "content-maximum-height" then
			local guarder = self:createOrGetGuarder()

			guarder:addEvent(function()
				self:setContentMaximumHeight(node:valueDPUnit())
			end)
		elseif node:tag() == "content-minimum-width" then
			local guarder = self:createOrGetGuarder()

			guarder:addEvent(function()
				self:setContentMinimumWidth(node:valueDPUnit())
			end)
		elseif node:tag() == "content-maximum-width" then
			local guarder = self:createOrGetGuarder()

			guarder:addEvent(function()
				self:setContentMaximumWidth(node:valueDPUnit())
			end)
		elseif node:tag() == "close-locked" then
			self.closeLocked = node:valueBoolean()
		else
			parsed = false
		end

		if parsed then
			node:justParsed()
		end
	end
end

function UIMDIWindow:onGeometryChange(oldRect, newRect)
	self:fitOnParent()
end

function UIMDIWindow:onVisibilityChange(visible)
	self:fitOnParent()

	if visible and not self:isDocked() then
		self:raise()
	end
end

function UIMDIWindow:onDragEnter(mousePos)
	local parent = self:getParent()

	if not parent then
		return false
	end

	if parent:getClassName() == "UIMDIDock" then
		local containerParent = parent:getParent()

		parent:removeChild(self)
		containerParent:addChild(self)
	end

	local oldPos = self:getPosition()

	self.movingReference = {
		x = mousePos.x - oldPos.x,
		y = mousePos.y - oldPos.y
	}

	self:setPosition(oldPos)

	return true
end

function UIMDIWindow:onDragLeave(droppedWidget, mousePos)
	if self.movedWidget then
		self.setMovedChildMargin(self.movedOldMargin or 0)

		self.movedWidget = nil
		self.setMovedChildMargin = nil
		self.movedOldMargin = nil
		self.movedIndex = nil
	end

	if not self:isResizeable() then
		return
	end

	self:updateResizeBorders()

	local parent = self:getParent()

	if parent:getClassName() == "UIMDIDock" then
		if self.autoHideHeader then
			self.headerWidget:setVisible(false)
		end

		if self.contentsPanel.defaultLayoutType == "horizontalBox" or self.contentsPanel.defaultLayoutType == "verticalBox" then
			if self.contentsPanel:getLayoutType() ~= self.contentsPanel.defaultLayoutType then
				self.contentsPanel:setLayoutType(parent:getLayoutType())
				self.contentsPanel:updateLayout()
			end

			local preferredSize = self.contentsPanel:getLayout():getPreferredSize()

			preferredSize.width = preferredSize.width + self:getPaddingLeft() + self:getPaddingRight() + self.contentsPanel:getMarginLeft() + self.contentsPanel:getMarginRight()
			preferredSize.height = preferredSize.height + self:getPaddingTop() + self:getPaddingBottom() + self.contentsPanel:getMarginTop() + self.contentsPanel:getMarginBottom()

			if self.headerWidget:isVisible() then
				preferredSize.height = preferredSize.height + self:getHeaderHeight()
			end

			preferredSize.height = math.min(preferredSize.height, 214)

			self:setSize(preferredSize)
		end
	else
		self.headerWidget:setVisible(true)

		if self.contentsPanel:getLayoutType() ~= self.contentsPanel.defaultLayoutType then
			self.contentsPanel:setLayoutType(self.contentsPanel.defaultLayoutType)
		end
	end
end

function UIMDIWindow:onDragMove(mousePos, mouseMoved)
	local oldMousePosX = mousePos.x - mouseMoved.x
	local oldMousePosY = mousePos.y - mouseMoved.y
	local children = g_rootWidget:recursiveGetChildrenByMarginPos(mousePos)
	local overAnyWidget = false

	for i = 1, #children do
		local child = children[i]
		local childParent = child:getParent()

		if childParent:getClassName() == "UIMDIDock" then
			overAnyWidget = true

			if childParent:getLayoutType() == "verticalBox" then
				local childCenterY = child:getY() + child:getHeight() / 2

				if child == self.movedWidget and childCenterY > mousePos.y and oldMousePosY < childCenterY then
					break
				end

				if self.movedWidget then
					self.setMovedChildMargin(self.movedOldMargin or 0)

					self.setMovedChildMargin = nil
				end

				if childCenterY > mousePos.y then
					self.movedOldMargin = child:getMarginTop()

					function self.setMovedChildMargin(v)
						child:setMarginTop(v)
					end

					self.movedIndex = 0
				else
					self.movedOldMargin = child:getMarginBottom()

					function self.setMovedChildMargin(v)
						child:setMarginBottom(v)
					end

					self.movedIndex = 1
				end

				self.movedWidget = child

				self.setMovedChildMargin(self:getHeight())

				break
			else
				local childCenterX = child:getX() + child:getWidth() / 2

				if child == self.movedWidget and childCenterX > mousePos.x and oldMousePosX < childCenterX then
					break
				end

				if self.movedWidget then
					self.setMovedChildMargin(self.movedOldMargin or 0)

					self.setMovedChildMargin = nil
				end

				if childCenterX > mousePos.x then
					self.movedOldMargin = child:getMarginLeft()

					function self.setMovedChildMargin(v)
						child:setMarginLeft(v)
					end

					self.movedIndex = 0
				else
					self.movedOldMargin = child:getMarginRight()

					function self.setMovedChildMargin(v)
						child:setMarginRight(v)
					end

					self.movedIndex = 1
				end

				self.movedWidget = child

				self.setMovedChildMargin(self:getWidth())

				break
			end
		end
	end

	if not overAnyWidget and self.movedWidget then
		self.setMovedChildMargin(self.movedOldMargin or 0)

		self.movedWidget = nil
	end

	return UIWindow.onDragMove(self, mousePos, mouseMoved)
end

function UIMDIWindow:onMouseDown()
	local parent = self:getParent()

	if not parent then
		return false
	end

	if parent:getClassName() ~= "UIMDIDock" then
		self:raise()
	end
end

function UIMDIWindow:onFocusChange(focused)
	if not focused then
		return
	end

	if not self:isDocked() then
		self:raise()
	end
end

function UIMDIWindow:onHeightChange(height)
	self:fitOnParent()
end

function UIMDIWindow:disableResize()
	self.resizeEnabled = false

	self:updateResizeBorders()
end

function UIMDIWindow:enableResize()
	self.resizeEnabled = true

	self:updateResizeBorders()
end

function UIMDIWindow:fitOnParent()
	if self:isVisible() and self:isDocked() then
		self:getParent():fitAll(self)
	end
end

function UIMDIWindow:setParent(parent)
	UIWidget.setParent(self, parent)
	self:fitOnParent()
	self:updateResizeBorders()
end

function UIMDIWindow:setHeight(height, blockSignal)
	UIWidget.setHeight(self, height)

	if not blockSignal then
		emit(self, "onHeightChange", height)
	end
end

function UIMDIWindow:getHeaderHeight()
	local header = self.headerWidget

	return header:getHeight() + header:getMarginTop() + header:getMarginBottom() + header:getPaddingTop() + header:getPaddingBottom()
end

function UIMDIWindow:getBaseHeight()
	local contentsPanel = self.contentsPanel
	local baseHeight = contentsPanel:getMarginTop() + contentsPanel:getMarginBottom() + contentsPanel:getPaddingTop() + contentsPanel:getPaddingBottom()

	baseHeight = baseHeight + self:getHeaderHeight()

	return baseHeight
end

function UIMDIWindow:setContentHeight(height)
	self.bottomResizeBorder:setBoundWidgetSize(self:getBaseHeight() + height)

	if self.topResizeBorder then
		self.topResizeBorder:setBoundWidgetSize(self:getBaseHeight() + height)
	end
end

function UIMDIWindow:setContentMinimumHeight(height)
	self.bottomResizeBorder:setMinimum(self:getBaseHeight() + height)

	if self.topResizeBorder then
		self.topResizeBorder:setMinimum(self:getBaseHeight() + height)
	end
end

function UIMDIWindow:setContentMaximumHeight(height)
	self.bottomResizeBorder:setMaximum(self:getBaseHeight() + height)

	if self.topResizeBorder then
		self.topResizeBorder:setMaximum(self:getBaseHeight() + height)
	end
end

function UIMDIWindow:setContentWidth(width)
	local contentsPanel = self.contentsPanel
	local minWidth = contentsPanel:getMarginLeft() + contentsPanel:getMarginRight() + contentsPanel:getPaddingLeft() + contentsPanel:getPaddingRight()

	self.rightResizeBorder:setBoundWidgetSize(minWidth + width)

	if self.leftResizeBorder then
		self.leftResizeBorder:setBoundWidgetSize(minWidth + width)
	end
end

function UIMDIWindow:setContentMinimumWidth(width)
	local contentsPanel = self.contentsPanel
	local minWidth = contentsPanel:getMarginLeft() + contentsPanel:getMarginRight() + contentsPanel:getPaddingLeft() + contentsPanel:getPaddingRight()

	self.rightResizeBorder:setMinimum(minWidth + width)

	if self.leftResizeBorder then
		self.leftResizeBorder:setMinimum(minWidth + width)
	end
end

function UIMDIWindow:setContentMaximumWidth(width)
	local contentsPanel = self.contentsPanel
	local minWidth = contentsPanel:getMarginLeft() + contentsPanel:getMarginRight() + contentsPanel:getPaddingLeft() + contentsPanel:getPaddingRight()

	self.rightResizeBorder:setMaximum(minWidth + width)

	if self.leftResizeBorder then
		self.leftResizeBorder:setMaximum(minWidth + width)
	end
end

function UIMDIWindow:getContentMinimumHeight()
	return self:getResizeMinimumHeight() - self:getBaseHeight()
end

function UIMDIWindow:getResizeMinimumHeight()
	return self.bottomResizeBorder:getMinimum()
end

function UIMDIWindow:getResizeMaximumHeight()
	return self.bottomResizeBorder:getMaximum()
end

function UIMDIWindow:getResizeMinimumWidth()
	return self.rightResizeBorder:getMinimum()
end

function UIMDIWindow:getResizeMaximumWidth()
	return self.rightResizeBorder:getMaximum()
end

function UIMDIWindow:isResizeable()
	return self.resizeEnabled and not self.isLocked
end

function UIMDIWindow:isOpen()
	return self:isExplicitlyVisible()
end

function UIMDIWindow:isDocked()
	local parent = self:getParent()

	return parent and parent:getClassName() == "UIMDIDock"
end

function UIMDIWindow:setSavable(savable)
	self.savable = savable
end

function UIMDIWindow:setAutoHideHeader(autoHideHeader)
	self.autoHideHeader = autoHideHeader
end

function UIMDIWindow:getTitle()
	return self.headerWidget:getText()
end

function UIMDIWindow:getContentsPanel()
	return self.contentsPanel
end

function UIMDIWindow:updateResizeBorders()
	local topEnabled = true
	local bottomEnabled = true
	local leftEnabled = true
	local rightEnabled = true
	local parent = self:getParent()

	if parent and parent:getClassName() == "UIMDIDock" then
		if parent:getLayoutType() == "horizontalBox" then
			bottomEnabled = false
		elseif parent:getLayoutType() == "verticalBox" then
			rightEnabled = false
		end

		topEnabled = false
		leftEnabled = false
	end

	if self.isMinimized then
		topEnabled = false
		bottomEnabled = false
	end

	if self.isLocked then
		topEnabled = false
		bottomEnabled = false
		leftEnabled = false
		rightEnabled = false
	end

	if self.bottomResizeBorder then
		self.bottomResizeBorder:setEnabled(self.resizeEnabled and bottomEnabled)
	end

	if self.rightResizeBorder then
		self.rightResizeBorder:setEnabled(self.resizeEnabled and rightEnabled)
	end

	if self.topResizeBorder then
		self.topResizeBorder:setEnabled(self.resizeEnabled and topEnabled)
	end

	if self.leftResizeBorder then
		self.leftResizeBorder:setEnabled(self.resizeEnabled and leftEnabled)
	end

	if self.bottomRightResizeBorder then
		self.bottomRightResizeBorder:setEnabled(self.resizeEnabled and bottomEnabled and rightEnabled)
	end

	if self.topRightResizeBorder then
		self.topRightResizeBorder:setEnabled(self.resizeEnabled and topEnabled and rightEnabled)
	end

	if self.bottomLeftResizeBorder then
		self.bottomLeftResizeBorder:setEnabled(self.resizeEnabled and bottomEnabled and leftEnabled)
	end

	if self.topLeftResizeBorder then
		self.topLeftResizeBorder:setEnabled(self.resizeEnabled and topEnabled and leftEnabled)
	end
end

function UIMDIWindow:animateLockWidget()
	if not self.lockWidget then
		return
	end

	self.lockWidget:check()

	local guarder = self:createOrGetGuarder()

	guarder:scheduleEvent(function()
		self.lockWidget:uncheck()
	end, 600)
end
