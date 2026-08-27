-- chunkname: @/assets/modules/uilib/uiprogresscircle.klua

UIProgressCircle = extends(UIProgressRect, "UIProgressCircle")

function UIProgressCircle.create()
	local progresscircle = UIProgressCircle.internalCreate()

	progresscircle:setFocusable(false)
	progresscircle:setStrokeWidth(20)
	progresscircle:setStrokeBorderWidth(15)

	if g_painter.canUseShaders() then
		progresscircle:setBackgroundColor("#0008")
		progresscircle:setShader("articles/progress-circle")
	else
		progresscircle:setBackgroundColor("#fff")
		progresscircle:setProgressShape(ProgressShape.ProgressShapeEllipse)
	end

	progresscircle:setText("0%")

	progresscircle.showProgress = true
	progresscircle.minimum = 0
	progresscircle.maximum = 100
	progresscircle.value = 0

	return progresscircle
end

function UIProgressCircle:setMinimum(minimum)
	self.minimum = minimum

	if minimum > self.value then
		self:setValue(minimum)
	end
end

function UIProgressCircle:setMaximum(maximum)
	self.maximum = maximum

	if maximum < self.value then
		self:setValue(maximum)
	end
end

function UIProgressCircle:setValue(value, minimum, maximum)
	if minimum then
		self:setMinimum(minimum)
	end

	if maximum then
		self:setMaximum(maximum)
	end

	self.value = math.clamp(value, self.minimum, self.maximum)

	if self.showProgress then
		self:setText(string.format("%.1f%%", self:getProgress() * 100))
	end

	UIProgressRect.setPercent(self, self.value)
end

function UIProgressCircle:getValue()
	return self.value
end

function UIProgressCircle:setShowProgress(showProgress)
	self.showProgress = showProgress

	if self.showProgress then
		self:setText(string.format("%.1f%%", self:getProgress() * 100))
	else
		self:setText("")
	end
end

function UIProgressCircle:setPercent(percent)
	self:setValue(percent, 0, 100)
end

function UIProgressCircle:getPercent()
	return self.value
end

function UIProgressCircle:getPercentPixels()
	return (self.maximum - self.minimum) / self:getWidth()
end

function UIProgressCircle:getProgress()
	if self.minimum == self.maximum then
		return 1
	end

	return (self.value - self.minimum) / (self.maximum - self.minimum)
end

function UIProgressCircle:onStyleApply(styleName, styleNode)
	UIWidget.onStyleApply(self, styleName, styleNode)

	for _, node in pairs(styleNode:children()) do
		local parsed = true

		if node:tag() == "percent" then
			self:setPercent(node:valueNumber())
		elseif node:tag() == "show-progress" then
			self:setShowProgress(node:valueBoolean())
		else
			parsed = false
		end

		if parsed then
			node:justParsed()
		end
	end
end
