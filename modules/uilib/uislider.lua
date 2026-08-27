-- chunkname: @/assets/modules/uilib/uislider.klua

UISlider = extends(UIWidget, "UISlider")

function UISlider.create()
	local slider = UISlider.internalCreate()

	slider:setPhantom(true)
	slider:setFocusable(false)

	slider.lastTouchPos = nil

	return slider
end

function UISlider:onMouseGrabMove(mousePos, mouseMoved)
	self:sliderMove(mousePos)
end

function UISlider:onMouseDown(mousePos)
	self:grabMouse()

	self.lastTouchPos = mousePos
end

function UISlider:onMouseUp(mousePos)
	self:ungrabMouse()
	self:sliderRelease(mousePos)
end

function UISlider:onTouchDown(finger, touchPos, pressure)
	self:grabMouse()

	self.lastTouchPos = touchPos
end

function UISlider:onTouchUp(finger, touchPos, pressure)
	self:ungrabMouse()
	self:sliderRelease(touchPos)
end

function UISlider:sliderMove(touchPos)
	if not self.lastTouchPos then
		return
	end

	local xDiff = self.lastTouchPos.x - touchPos.x
	local yDiff = self.lastTouchPos.y - touchPos.y

	emit(self, "onSliderMove", xDiff, yDiff)
end

function UISlider:sliderRelease(touchPos)
	if not self.lastTouchPos then
		return
	end

	local xDiff = self.lastTouchPos.x - touchPos.x
	local yDiff = self.lastTouchPos.y - touchPos.y

	emit(self, "onSliderRelease", xDiff, yDiff)

	self.lastTouchPos = nil
end
