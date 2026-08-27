-- chunkname: @/assets/modules/uilib/uioverlay.klua

UIOverlay = extends(UIWidget, "UIOverlay")

function UIOverlay.create()
	local overlay = UIOverlay.internalCreate()

	return overlay
end

function UIOverlay:lock(cb)
	if self:isOn() then
		return false
	end

	self:on()

	self.unlockCallback = cb

	return true
end

function UIOverlay:unlock(callcb, destroy)
	if not self:isOn() and not destroy then
		return false
	end

	local guarder = self:createOrGetGuarder()

	if guarder:isAcquired("lazy-destroy") then
		return false
	end

	self:off()

	if not destroy and self.unlockCallback and callcb == true then
		self.unlockCallback()
	end

	self.unlockCallback = nil

	guarder:rescheduleEvent("lazy-destroy", function()
		self:destroy()
	end, 500)

	return true
end

function UIOverlay:onMouseDown()
	return self:unlock(true)
end

function UIOverlay.display(style, cb)
	local overlay = g_styler:createWidget(style, g_rootWidget)

	overlay:lock(cb)

	return overlay
end
