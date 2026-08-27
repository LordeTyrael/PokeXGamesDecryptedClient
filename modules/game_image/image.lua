-- chunkname: @/assets/modules/game_image/image.klua

local p_timeoutDuration = 5000
local p_mapInfo

function init()
	e_styler = g_styler:fork("image")
	e_imageWindow = e_styler:createWidget("ImageWindow", g_gameRootPanel)

	connect(e_imageWindow, "onFocusChange", function(widget, focused, reason)
		if not focused then
			hide()
		end
	end)
	connect(e_imageView, "onHoverChange", function(widget, hovered)
		if not e_transition then
			return
		end

		if hovered then
			e_timeoutCircle:off()
			e_transition:pause()
		else
			e_timeoutCircle:on()
			e_transition:unpause()
		end
	end)
	e_imageWindow:bindKeyPress("Escape", hide)
	e_imageWindow:bindKeyPress("Enter", hide)
	e_imageWindow:bindKeyPress("NumpadEnter", hide)
	e_mapView:setDrawCreatures(false)
	e_mapView:setDrawEffects(false)
	e_mapView:setDrawMissiles(false)
	e_mapView:setDrawNames(false)
	e_mapView:setDrawHealthBars(false)
	e_mapView:setDrawTexts(false)
	e_mapView:setPlaySounds(false)
	e_mapView:setVisibleDimension({
		width = 13,
		height = 5
	})
	e_mapView:setKeepAspectRatio(true)

	e_guarder = guarder.new(e_imageWindow)

	e_guarder:connect(g_game, "onGameEnd", offline)
	e_guarder:connect(g_game, "onGameImage", displayImageBox)
	e_guarder:connect(g_game, "onMapAreaDescription", onMapAreaDescription)
end

function terminate()
	e_guarder:destroy()
end

function hide()
	e_imageWindow:unfocus()

	e_transition = nil
end

function offline()
	hide()
end

function _clearImage()
	e_imageWindow:setImageSource()
	e_imageText:clearText()
end

function setImageView(image)
	e_imageView:setImage("/assets/images/" .. image)

	if e_imageView:getImageSpriteHeight() > e_imageWindow:getHeight() then
		e_imageView:setImageHeight(e_imageWindow:getHeight())
		e_imageView:setHeight(e_imageWindow:getHeight())
	end
end

function setImageOverlay(image)
	image = image and "/assets/images/" .. image

	e_imageViewOverlay:setImageSource(image)
end

function displayImageBox(info)
	if info.action == "map" then
		p_mapInfo = info

		return
	elseif info.action == "image" then
		_clearImage()
		_setImage(info)
	end
end

function _setImage(info)
	if info.image then
		e_mapImage:hide()
		e_imageView:unchange()
		setImageView(info.image)
		setImageOverlay()
	end

	if info.textConfig then
		_setImageText(info.textConfig)

		e_imageView.scrollable = false
	else
		e_imageText:clearText()
		e_imageText:hide()

		e_imageView.scrollable = true
	end

	e_imageWindow:raiseActivate()
	animateTimeout(p_timeoutDuration)
end

function _setImageText(textConfig)
	e_imageText:setTextOffset(textConfig.offset or {
		x = 0,
		y = 0
	})
	e_imageText:setFontSize(textConfig.fontSize .. "em" or "1em")
	e_imageText:setFontFamily(textConfig.fontFamily or "Lato")
	e_imageText:setFontStyle(textConfig.fontStyle or "rounded")
	e_imageText:setTextAlign(textConfig.textAlign or AlignmentFlag.TopLeft)
	e_imageText:setColor(textConfig.color or "#ffffff")
	e_imageText:setText(textConfig.text)
	e_imageText:setMarginTop(textConfig.marginTop or 0)
	e_imageText:setMarginRight(textConfig.marginRight or 0)
	e_imageText:setMarginBottom(textConfig.marginBottom or 0)
	e_imageText:setMarginLeft(textConfig.marginLeft or 0)
	e_imageText:setSize(e_imageWindow:getSize())
	e_imageText:show()
end

function animateTimeout(duration)
	if not e_imageView:isHovered() then
		e_timeoutCircle:on()
	end

	e_timeoutCircle:setPercent(100)

	e_transition = e_timeoutCircle:applyTransition("percent", 0, duration .. "ms")

	e_transition:setFinishedCallback(hide)
end

function onMapAreaDescription()
	if p_mapInfo then
		e_imageText:clearText()
		e_imageText:hide()

		local info = p_mapInfo

		setImageView(info.bottomName)
		setImageOverlay(info.topName)
		e_mapImage:show()
		e_mapView:setCameraPosition(info.pos)
		e_mapView:renderToWidget(e_mapImage)
		e_imageView:change()
		e_imageWindow:raiseActivate()
		animateTimeout(p_timeoutDuration)

		p_mapInfo = nil
	end
end
