-- chunkname: @/assets/modules/uilib/uiprogressbar.klua

UIProgressBar = extends(UIWidget, "UIProgressBar")

function UIProgressBar.create()
	local progressbar = UIProgressBar.internalCreate()

	progressbar:setFocusable(false)

	progressbar.minimum = 0
	progressbar.maximum = 100
	progressbar.value = 0
	progressbar.bgBorderLeft = 0
	progressbar.bgBorderRight = 0
	progressbar.bgBorderTop = 0
	progressbar.bgBorderBottom = 0
	progressbar.inverted = false
	progressbar.olClipping = true
	progressbar.olBorderFill = false

	return progressbar
end

function UIProgressBar:setMinimum(minimum)
	self.minimum = minimum

	if minimum > self.value then
		self:setValue(minimum)
	end
end

function UIProgressBar:setMaximum(maximum)
	self.maximum = maximum

	if maximum < self.value then
		self:setValue(maximum)
	end
end

function UIProgressBar:setValue(value, minimum, maximum)
	if minimum then
		self:setMinimum(minimum)
	end

	if maximum then
		self:setMaximum(maximum)
	end

	value = math.clamp(value, self.minimum, self.maximum)

	if self.value == value then
		return
	end

	self.value = value

	self:updateImage()
	emit(self, "onValueChange", self.value)
end

function UIProgressBar:setPercent(percent)
	self:setValue(percent, 0, 100)
end

function UIProgressBar:setOverlayWidget(overlay)
	self.overlay = overlay

	if overlay then
		self:setImageClip(nil)
		self:setImageRect(nil)
		self:setBackgroundRect(nil)
		overlay:setText(self:getText())
	end

	self:updateImage()
end

function UIProgressBar:setBackgroundBorderTop(value)
	self.bgBorderTop = value
end

function UIProgressBar:setBackgroundBorderBottom(value)
	self.bgBorderBottom = value
end

function UIProgressBar:setBackgroundBorderLeft(value)
	self.bgBorderLeft = value
end

function UIProgressBar:setBackgroundBorderRight(value)
	self.bgBorderRight = value
end

function UIProgressBar:setBackgroundBorder(top, right, bottom, left)
	self:setBackgroundBorderTop(top)
	self:setBackgroundBorderRight(right)
	self:setBackgroundBorderBottom(bottom)
	self:setBackgroundBorderLeft(left)
end

function UIProgressBar:setOverlayBorderLeft(value)
	self.olBorderLeft = value
end

function UIProgressBar:setOverlayBorderRight(value)
	self.olBorderRight = value
end

function UIProgressBar:setInverted(inverted)
	self.inverted = inverted

	self:updateImage()
end

function UIProgressBar:setOverlayClipping(clipping)
	self.olClipping = clipping
end

function UIProgressBar:setOverlayBorderFill(fill)
	self.olBorderFill = fill
end

function UIProgressBar:getBackgroundBorderTop()
	return self.bgBorderTop
end

function UIProgressBar:getBackgroundBorderBottom()
	return self.bgBorderBottom
end

function UIProgressBar:getBackgroundBorderLeft()
	return self.bgBorderLeft
end

function UIProgressBar:getBackgroundBorderRight()
	return self.bgBorderRight
end

function UIProgressBar:getOverlayBorderLeft()
	return self.olBorderLeft
end

function UIProgressBar:getOverlayBorderRight()
	return self.olBorderRight
end

function UIProgressBar:getOverlayWidget()
	return self.overlay
end

function UIProgressBar:getPercent()
	return self.value
end

function UIProgressBar:getPercentPixels()
	return (self.maximum - self.minimum) / self:getWidth()
end

function UIProgressBar:getProgress()
	if self.minimum == self.maximum then
		return 1
	end

	return (self.value - self.minimum) / (self.maximum - self.minimum)
end

function UIProgressBar:updateImage()
	local width, height, y, horizontal
	local progress = self:getProgress()
	local overlay = self.overlay or self
	local imageWidth, imageHeight, imageY = overlay:getImageSpriteWidth(), overlay:getImageSpriteHeight(), 0
	local maxWidth = overlay:getWidth() - self:getBackgroundBorderLeft() - self:getBackgroundBorderRight()

	if overlay:getHeight() > overlay:getWidth() then
		width = maxWidth

		local minsize = self:getBackgroundBorderTop() + self:getBackgroundBorderBottom()

		height = math.round(math.max(progress * (overlay:getHeight() - self:getBackgroundBorderTop() - self:getBackgroundBorderBottom()), minsize))
		y = overlay:getHeight() - height
		imageHeight = math.round(imageHeight * progress)
		imageY = overlay:getImageSpriteHeight() - imageHeight
	else
		local minsize = self:getBackgroundBorderLeft() + self:getBackgroundBorderRight()

		width = math.round(math.max(progress * maxWidth, minsize))
		height = overlay:getHeight() - self:getBackgroundBorderTop() - self:getBackgroundBorderBottom()
		y = self:getBackgroundBorderTop()
		imageWidth = math.round(imageWidth * progress)
		horizontal = true
	end

	local rect = {
		x = self:getBackgroundBorderLeft(),
		y = y,
		width = width,
		height = height
	}
	local imageClip = {
		x = 0,
		y = imageY,
		width = imageWidth,
		height = imageHeight
	}

	if self.inverted and horizontal then
		rect.x = rect.x + (maxWidth - width)
		imageClip.x = overlay:getImageSpriteWidth() - imageWidth
	end

	local marker = self:child("marker")

	if marker then
		marker:setMarginLeft(math.max(0, width - marker:getWidth() / 2))
	end

	if self.overlay then
		local overlayBorderLeft, overlayBorderRight = self:getOverlayBorderLeft(), self:getOverlayBorderRight()

		if self.olBorderFill then
			local spriteW = overlay:getImageSpriteWidth()
			local leftReveal = math.clamp(width, 0, overlayBorderLeft or 0)
			local rightReveal = math.clamp(width - (maxWidth - (overlayBorderRight or 0)), 0, overlayBorderRight or 0)

			overlay:setImageBorderLeft(leftReveal)
			overlay:setImageBorderRight(rightReveal)

			if self.olClipping then
				imageClip.width = math.min(spriteW, spriteW - (overlayBorderRight or 0) + rightReveal)
			end
		else
			if overlayBorderLeft then
				local newBorderLeft = overlayBorderLeft

				if width <= overlayBorderLeft then
					imageClip.width = width
					newBorderLeft = width
				elseif imageWidth <= overlayBorderLeft + 1 then
					imageClip.width = overlayBorderLeft + 1
				end

				overlay:setImageBorderLeft(newBorderLeft)
			end

			if overlayBorderRight then
				local needBorderRight = (not overlayBorderLeft or overlayBorderLeft < imageWidth) and width > maxWidth - overlayBorderRight

				overlay:setImageBorderRight(needBorderRight and overlayBorderRight or 0)
			end
		end
	end

	if self.olClipping then
		overlay:setImageClip(imageClip)
	end

	overlay:setImageRect(rect)
	overlay:setBackgroundRect(rect)
end

function UIProgressBar:onSetup()
	self:updateImage()
end

function UIProgressBar:onStyleApply(styleName, styleNode)
	UIWidget.onStyleApply(self, styleName, styleNode)

	for id, node in pairs(styleNode:children()) do
		local parsed = true

		if node:tag() == "percent" then
			self:setPercent(node:valueNumber())
		elseif node:tag() == "progress-overlay" then
			local guarder = self:createOrGetGuarder()

			guarder:addEvent(function()
				self:setOverlayWidget(self:child(node:valueString()))
			end)
		elseif node:tag() == "background-border-left" then
			self:setBackgroundBorderLeft(node:valueDPUnit())
		elseif node:tag() == "background-border-right" then
			self:setBackgroundBorderRight(node:valueDPUnit())
		elseif node:tag() == "background-border-top" then
			self:setBackgroundBorderTop(node:valueDPUnit())
		elseif node:tag() == "background-border-bottom" then
			self:setBackgroundBorderBottom(node:valueDPUnit())
		elseif node:tag() == "background-border" then
			self:setBackgroundBorder(node:valueDPUnit(), node:valueDPUnit(), node:valueDPUnit(), node:valueDPUnit())
		elseif node:tag() == "overlay-border-left" then
			self:setOverlayBorderLeft(node:valueDPUnit())
		elseif node:tag() == "overlay-border-right" then
			self:setOverlayBorderRight(node:valueDPUnit())
		elseif node:tag() == "overlay-border-fill" then
			self:setOverlayBorderFill(node:valueBoolean())
		elseif node:tag() == "overlay-clipping" then
			self:setOverlayClipping(node:valueBoolean())
		elseif node:tag() == "inverted-progress" then
			self:setInverted(node:valueBoolean())
		else
			parsed = false
		end

		if parsed then
			node:justParsed()
		end
	end
end

function UIProgressBar:onGeometryChange(oldRect, newRect)
	if oldRect.width == newRect.width and oldRect.height == newRect.height then
		return
	end

	self:updateImage()
end

function UIProgressBar:onVisibilityChange()
	if self:isVisible() then
		self:updateImage()
	end
end

function UIProgressBar:onTextChange(text)
	if self.overlay then
		self.overlay:setText(text)
	end
end
