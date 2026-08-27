-- chunkname: @/assets/modules/uilib/uiwindow.klua

UIWindow = extends(UIWidget, "UIWindow")

function UIWindow.create()
	local window = UIWindow.internalCreate()

	window:setTextAlign(AlignmentFlag.Top)
	window:setDraggable(true)
	window:setAutoFocusPolicy(AutoFocusPolicy.First)

	return window
end

function UIWindow:onKeyDown(keyCode)
	if not g_keyboard.isAnyModifierPressed() then
		if keyCode == Key.Enter or keyCode == Key.NumpadEnter or keyCode == Key.ControllerButtonA then
			return emit(self, "onEnter")
		elseif (keyCode == Key.Escape or keyCode == Key.ControllerButtonB) and is_connected(self, "onEscape") then
			emit(self, "onEscape")

			return true
		end
	end
end

function UIWindow:onFocusChange(focused)
	if focused then
		self:raise()
	end
end

function UIWindow:onDragEnter(mousePos)
	self:breakAnchors()

	self.movingReference = {
		x = mousePos.x - self:getX(),
		y = mousePos.y - self:getY()
	}

	return true
end

function UIWindow:onDragLeave(droppedWidget, mousePos)
	return
end

function UIWindow:onDragMove(mousePos, mouseMoved)
	local pos = {
		x = mousePos.x - self.movingReference.x,
		y = mousePos.y - self.movingReference.y
	}

	self:setPosition(pos)
	self:bindRectToParent()
end
