-- chunkname: @/assets/modules/uilib/uitabbar.klua

UITabBar = extends(UIWidget, "UITabBar")

function UITabBar.create()
	local tabbar = UITabBar.internalCreate()

	tabbar:setFocusable(false)
	tabbar:setPhantom(true)
	tabbar:setAutoFocusPolicy(AutoFocusPolicy.First)

	return tabbar
end

function UITabBar:onStyleApply(styleName, styleNode)
	UIWidget.onStyleApply(self, styleName, styleNode)

	for id, node in pairs(styleNode:children()) do
		local parsed = true

		if node:tag() == "content-widget" then
			local guarder = self:createOrGetGuarder()

			guarder:addEvent(function()
				local widget = self:getParent():getChildById(node:valueString())

				if widget then
					self:setContentWidget(widget)
				else
					lTraceError("unable to find content widget with id '%s' for tabbar", node:valueString())
				end
			end)
		elseif node:tag() == "moveable" then
			self:setMoveable(node:valueBoolean())
		else
			parsed = false
		end

		if parsed then
			node:justParsed()
		end
	end
end

function UITabBar:setContentWidget(widget)
	self.contentWidget = widget

	local focusedChild = self:getFocusedChild()

	if focusedChild then
		self:setContent(focusedChild.toFocus or focusedChild:getId())
	end
end

function UITabBar:getContentWidget()
	return self.contentWidget
end

local function ensureChildVisible(tabbar, child)
	if not child then
		return
	end

	local paddingRect = tabbar:getPaddingRect()
	local deltaY1 = paddingRect.y - child:getY()
	local deltaY2 = paddingRect.y - child:getY()
	local deltaX1 = paddingRect.x - child:getX()
	local deltaX2 = child:getX() + child:getWidth() - (paddingRect.x + paddingRect.width)
	local virtualOffset = tabbar:getVirtualOffset()

	if deltaX1 > 0 then
		virtualOffset.x = virtualOffset.x - deltaX1
	end

	if deltaX2 > 0 then
		virtualOffset.x = virtualOffset.x + deltaX2
	end

	if deltaY1 > 0 then
		virtualOffset.y = virtualOffset.y - deltaY1
	end

	if deltaY2 > 0 then
		virtualOffset.y = virtualOffset.y + deltaY2
	end

	local childrenRect = tabbar:getChildrenRect()

	if childrenRect.width <= paddingRect.width then
		virtualOffset.x = 0
	end

	if childrenRect.height <= paddingRect.height then
		virtualOffset.y = 0
	end

	tabbar:setVirtualOffset(virtualOffset)
end

function UITabBar:onGeometryChange()
	if self.moveable then
		ensureChildVisible(self, self:getFocusedChild())
	end
end

function UITabBar:onChildFocusChange(focusedChild, unfocusedChild, reason)
	if focusedChild then
		self:setContent(focusedChild.toFocus or focusedChild:getId())
	else
		self:setContent(nil)
	end

	if self.moveable then
		ensureChildVisible(self, focusedChild)
	end

	emit(self, "onSelectionChange", focusedChild, unfocusedChild, reason)
end

function UITabBar:setContent(content)
	if not self.contentWidget then
		return
	end

	local widget

	if content then
		widget = self.contentWidget:getChildById(content)
	end

	self.contentWidget:focusChild(widget)
end

local function findTabByMousePos(tabbar, mousePos, centerWidth)
	if not tabbar:hasChildren() then
		return nil
	end

	local firstChild = tabbar:getFirstChild()
	local y = firstChild:getY() + firstChild:getHeight() / 2
	local otherTab = tabbar:getChildByPos({
		x = mousePos.x,
		y = y
	})

	if otherTab then
		local xcenter = otherTab:getX() + otherTab:getWidth() / 2

		if mousePos.x >= xcenter - centerWidth / 2 and mousePos.x < xcenter + centerWidth / 2 then
			return otherTab
		end
	else
		local lastChild = tabbar:getLastChild()

		if mousePos.x >= lastChild:getX() then
			otherTab = tabbar:getLastChild()
		else
			otherTab = firstChild
		end
	end

	return nil
end

local function updateNavigation(tabbar)
	local enabled = tabbar:getChildCount() >= 2

	if tabbar.prevButton then
		tabbar.prevButton:setEnabled(enabled)
	end

	if tabbar.nextButton then
		tabbar.nextButton:setEnabled(enabled)
	end
end

local function setupDrag(tab)
	tab:setDraggable(true)
	connect(tab, "onDragEnter", function(tab)
		g_mouse.pushCursor("sizewe")

		return true
	end)
	connect(tab, "onDragMove", function(tab, mousePos)
		local tabbar = tab:getParent()
		local otherTab = findTabByMousePos(tabbar, mousePos, tab:getWidth())

		if otherTab then
			tabbar:moveChildToIndex(tab, otherTab:getIndex())
		end
	end)
	connect(tab, "onDragLeave", function(tab)
		g_mouse.popCursor("sizewe")

		return true
	end)
end

function UITabBar:addClearTab(id, panel)
	local styler = self:getStyler()

	if panel == nil then
		panel = styler:createWidget(self:getStyleName() .. "Panel", self.contentWidget, id)
	else
		self.contentWidget:addChild(panel)
	end

	panel:setId(id)

	local tab = styler:createWidget(self:getStyleName() .. "Button", nil, id)

	tab:setId(id)

	tab.tabPanel = panel

	if self.moveable then
		setupDrag(tab)
	end

	self:addChild(tab)
	updateNavigation(self)

	return tab
end

function UITabBar:addTab(text, panel, icon, id)
	local tab = self:addClearTab(id or text, panel)

	panel = panel or tab.tabPanel

	panel:fill("parent")
	tab:setText(text)
	tab:setWidth(tab:getTextSize().width + tab:getPaddingLeft() + tab:getPaddingRight())

	if icon then
		local tabStyle = {}

		tabStyle["icon-source"] = icon

		tab:mergeStyle(OTMLNode.fromTable(tabStyle))
	end

	return tab
end

function UITabBar:getTab(tab)
	if type(tab) == "string" then
		return self:getChildById(tab)
	elseif type(tab) == "userdata" and tab:getClassName():starts("UI") then
		if self:hasChild(tab) then
			return tab
		end
	else
		lTraceError("unknown tab %s for UITabBar", tostring(tab))
	end

	return nil
end

function UITabBar:getTabs()
	return self:getChildren()
end

function UITabBar:getTabPanel(tab)
	tab = self:getTab(tab)

	if tab then
		return tab.tabPanel
	end
end

function UITabBar:removeTab(tab)
	if not tab then
		return false
	end

	tab = self:getTab(tab)

	if tab then
		tab:unfocus()
		tab.tabPanel:destroy()
		tab:destroy()
		updateNavigation(self)

		return true
	end

	return false
end

function UITabBar:getCurrentTab()
	return self:getFocusedChild()
end

function UITabBar:selectNextTab(rotate)
	self:focusNextChild(FocusReason.Active, rotate)
end

function UITabBar:selectPrevTab(rotate)
	self:focusPreviousChild(FocusReason.Active, rotate)
end

function UITabBar:selectTab(tab)
	tab = self:getTab(tab)

	if tab then
		tab:focus()

		return true
	end

	return false
end

function UITabBar:destroyTabs()
	if self.contentWidget then
		self.contentWidget:focusChild(nil)
		self.contentWidget:destroyChildren()
	end

	self:focusChild(nil)
	self:destroyChildren()
	updateNavigation(self)
end

function UITabBar:blinkTab(tab, steps)
	steps = steps or 5

	local tab = self:getTab(tab)

	if tab and tab ~= self:getCurrentTab() then
		TransitionEffectFloat.spawn(tab, function(tab, value)
			local step = math.floor(value)

			tab:setOn(step % 2 == 0)
		end, 0, steps, 2, EaseEquation.Linear, EaseFunction.InOut)
	end
end

function UITabBar:setNavigation(prevButton, nextButton)
	connect(prevButton, "onClick", function()
		self:selectPrevTab(true)
	end)
	connect(nextButton, "onClick", function()
		self:selectNextTab(true)
	end)

	self.prevButton = prevButton
	self.nextButton = nextButton

	updateNavigation(self)
end

function UITabBar:setMoveable(moveable)
	self.moveable = moveable

	for tab in ivalues(self:getTabs()) do
		setupDrag(tab)
	end
end
