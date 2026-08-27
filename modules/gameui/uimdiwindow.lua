-- chunkname: @/assets/modules/gameui/uimdiwindow.klua

local function getActivePanel()
	local gameRightPanel = g_gameRootPanel:child("gameRightPanel")
	local gameLeftPanel = g_gameRootPanel:child("gameLeftPanel")

	if gameRightPanel:isExplicitlyVisible() then
		return gameRightPanel
	elseif gameLeftPanel:isExplicitlyVisible() then
		return gameLeftPanel
	else
		return g_gameRootPanel
	end
end

function UIMDIWindow:setup(baseParent, opened)
	self:setBaseParent(baseParent)
	self:loadSettings(self.baseParent, opened)
end

function UIMDIWindow:setBaseParent(baseParent)
	if not baseParent or not baseParent:isExplicitlyVisible() then
		self.baseParent = getActivePanel()
	else
		self.baseParent = baseParent
	end

	self:setParent(self.baseParent)
end

function UIMDIWindow:onGeometryChange(oldRect, newRect)
	self:fitOnParent()

	if self.isContainer and self:isVisible() then
		if not string.find(self.headerWidget:getText(), "...", 1, true) then
			self:setTitle(self.headerWidget:getText())
		end

		self:adjustTitle()
	end
end

function UIMDIWindow:setTitle(title)
	self.title = title

	self:adjustTitle()
end

function UIMDIWindow:getTitle()
	return self.title or self.headerWidget:getText()
end

function UIMDIWindow:adjustTitle()
	gameutil.formatWidgetTextWithDots(self.headerWidget, self:getTitle(), self.headerWidget:getWidth() - self.headerWidget:getTextPaddingLeft() - self.headerWidget:getTextPaddingRight())

	if self:getTitle() ~= self.headerWidget:getText() then
		self:setTooltip(self:getTitle())
	else
		self:setTooltip("")
	end
end
