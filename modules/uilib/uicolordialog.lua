-- chunkname: @/assets/modules/uilib/uicolordialog.klua

UIColorDialog = extends(UIWindow, "UIColorDialog")

function UIColorDialog.create()
	local widget = UIColorDialog.internalCreate()

	return widget
end

function UIColorDialog:open(startColor, okCallback, colorChangeCallback, cancelCallback)
	local widget = self:getStyler():createWidget("ColorDialog", g_rootWidget)

	widget.okCallback = okCallback
	widget.colorChangeCallback = colorChangeCallback
	widget.cancelCallback = cancelCallback

	if startColor then
		widget.sv:setColor(startColor)
		widget.h:setColor(startColor)
		widget.previewStart:setBackgroundColor(startColor)
	end

	return widget
end

function UIColorDialog:onSetup()
	self.sv = self:getChildById("sv")
	self.h = self:getChildById("h")
	self.hue = self:recursiveGetChildById("hue")
	self.saturation = self:recursiveGetChildById("saturation")
	self.value = self:recursiveGetChildById("value")
	self.red = self:recursiveGetChildById("red")
	self.green = self:recursiveGetChildById("green")
	self.blue = self:recursiveGetChildById("blue")
	self.preview = self:recursiveGetChildById("preview")
	self.previewStart = self:recursiveGetChildById("previewStart")
	self.code = self:recursiveGetChildById("code")
	self.okButton = self:recursiveGetChildById("okButton")
	self.cancelButton = self:recursiveGetChildById("cancelButton")

	connect(self.h, "onHueChange", function(h, hue)
		self:onHueChange(hue)
	end)
	connect(self.sv, "onSaturationChange", function(sv, saturation)
		self:onSaturationChange(saturation)
	end)
	connect(self.sv, "onValueChange", function(sv, value)
		self:onValueChange(value)
	end)
	connect(self.sv, "onColorChange", function(sv, color)
		self:onColorChange(color)
	end)
	connect(self.hue, "onValueEdit", function(widget, value)
		self:onHueValueChange(value)
	end)
	connect(self.saturation, "onValueEdit", function(widget, value)
		self:onSaturationValueChange(value)
	end)
	connect(self.value, "onValueEdit", function(widget, value)
		self:onValueValueChange(value)
	end)
	connect(self.red, "onValueEdit", function(widget, value)
		self:onRedValueChange(value)
	end)
	connect(self.green, "onValueEdit", function(widget, value)
		self:onGreenValueChange(value)
	end)
	connect(self.blue, "onValueEdit", function(widget, value)
		self:onBlueValueChange(value)
	end)
	connect(self.code, "onFocusChange", function(widget, focused, reason)
		self:onCodeFocusChange(widget, focused, reason)
	end)

	local function internalOk(okButton)
		if self.okCallback then
			self.okCallback(self.sv:getColor())
		end

		self:destroy()

		return true
	end

	local function internalCancel(cancelButton)
		if self.cancelCallback then
			self.cancelCallback()
		end

		self:destroy()

		return true
	end

	connect(self, "onEnter", internalOk)
	connect(self, "onEscape", internalCancel)
	connect(self.okButton, "onClick", internalOk)
	connect(self.cancelButton, "onClick", internalCancel)
	self:onHueChange(self.h:getHue())
	self:onSaturationChange(self.sv:getSaturation())
	self:onValueChange(self.sv:getValue())
	self:onColorChange(self.sv:getColor())
end

function UIColorDialog:onHueChange(hue)
	self.sv:setDefaultHue(hue)
	self.hue:setValue(math.round(hue))
end

function UIColorDialog:onSaturationChange(saturation)
	self.saturation:setValue(math.round(saturation * 100))
end

function UIColorDialog:onValueChange(value)
	self.value:setValue(math.round(value * 100))
end

function UIColorDialog:onColorChange(color)
	self.red:setValue(color.r)
	self.green:setValue(color.g)
	self.blue:setValue(color.b)
	self.code:setText(colortostring(color))
	self.preview:setBackgroundColor(color)

	if self.colorChangeCallback then
		self.colorChangeCallback(color)
	end
end

function UIColorDialog:onHueValueChange(value)
	return
end

function UIColorDialog:onSaturationValueChange(value)
	return
end

function UIColorDialog:onValueValueChange(value)
	return
end

function UIColorDialog:onRedValueChange(value)
	local color = self.sv:getColor()

	color.r = value

	self.sv:setColor(color)
	self.h:setColor(color)
end

function UIColorDialog:onGreenValueChange(value)
	local color = self.sv:getColor()

	color.g = value

	self.sv:setColor(color)
	self.h:setColor(color)
end

function UIColorDialog:onBlueValueChange(value)
	local color = self.sv:getColor()

	color.b = value

	self.sv:setColor(color)
	self.h:setColor(color)
end

function UIColorDialog:onCodeFocusChange(widget, focused, reason)
	if not focused then
		local text = widget:getText()

		self.sv:setColor(text)
		self.h:setColor(text)
	end
end
