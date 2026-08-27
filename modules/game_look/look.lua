-- chunkname: @/assets/modules/game_look/look.klua

local _onPositionChange, _calculatePos, _requestLook, _updatePosition, _organizeWidgets, _animateCooldown, p_isTrackingMouse, p_currentWidget, p_serverLook, p_lookPanelPosition
local p_opCode = AdditionalExtendedIds.Look
local p_inspectMode = false
local p_gmInfosClosed = false

function init()
	e_styler = g_styler:fork("look")
	e_lookPanel = e_styler:createWidget("LookPanel", g_gameRootPanel)
	e_trackingGuarder = guarder.new()
	e_loadGuarder = guarder.new()
	e_guarder = guarder.new(e_lookPanel, e_guarderTrack)

	e_guarder:connect(LocalPlayer, "onPositionChange", _onPositionChange)
	e_guarder:connect(e_lookPanel, "onGeometryChange", function()
		if p_serverLook then
			p_lookPanelPosition = e_lookPanel:getPosition()

			return
		end

		if p_inspectMode then
			return
		end

		_updatePosition()
	end)
	g_game.handleExtended(p_opCode, onReceiveOpcode)

	p_gmInfosClosed = g_settings.getBoolean("gmInfosLook")

	if not g_app.isMobile() then
		modules.menu_options.registerOptions(tr("Gameplay"), tr("Game"), e_options)
	end

	p_lookPanelPosition = g_settings.getTable("game-look-position")

	g_settings.set("lookTime", nil)
end

function terminate()
	close()
	g_game.unhandleExtended(p_opCode, onReceiveOpcode)
	stopTrackingMouse()

	if not g_app.isMobile() then
		modules.menu_options.unregisterOptions(tr("Gameplay"), tr("Game"), e_options)
	end

	e_guarder:destroy()
	e_trackingGuarder:destroy()
	e_loadGuarder:destroy()
	g_settings.setBoolean("gmInfosLook", p_gmInfosClosed)
	g_settings.set("game-look-position", p_lookPanelPosition)
end

function getLookWindow()
	return e_lookPanel
end

function startTrackingMouse()
	if p_serverLook then
		stopTrackingMouse()

		return
	end

	if p_isTrackingMouse then
		return false
	end

	p_isTrackingMouse = true

	e_trackingGuarder:connect(g_mouse, "onMouseMove", onWindowMouseMove)

	return true
end

function stopTrackingMouse()
	p_isTrackingMouse = false
	p_inspectMode = false

	e_trackingGuarder:releaseAll()
end

function onWindowMouseMove()
	if p_currentWidget:isDestroyed() then
		close()

		return
	end

	if isInspecting() then
		p_inspectMode = true

		return
	end

	if not isInspecting() and p_currentWidget and not p_currentWidget:isDestroyed() then
		emit(p_currentWidget, "onHoverChange", p_currentWidget:isHovered())
	end

	_updatePosition()
end

function copy(value)
	g_window.setClipboardText(value)
end

function changeHoverTime(value)
	e_hoverTime = HoverTimes[value]
end

function _createDescription(value, name, parent, canCopy)
	local parent = parent or e_panelAnchor
	local label = e_styler:createWidget("ItemInfos", parent)
	local nameLabel = label:child("infos")

	if not name then
		label:child("name"):destroy()
	else
		label:child("name"):setText(name .. ":")
	end

	nameLabel:setText(value)

	if canCopy then
		local copyButton = label:child("copy")

		copyButton:setVisible(true)

		copyButton.copy = value
	else
		nameLabel:setMarginRight("-11sp")
	end

	return label
end

function _configureImage(imagePath, widgetSize)
	local imageWidget = e_styler:createWidget("LookMainImage", e_panelAnchor)

	imageWidget:setImageSource(imagePath)

	if widgetSize then
		imageWidget:setSize(widgetSize)
		imageWidget:setImageSize(widgetSize)
	end
end

function _configureCheckBox(value, name)
	local label = e_styler:createWidget("LookCheckBox", e_panelAnchor)
	local nameLabel = label:child("name")

	nameLabel:setText(name .. ":")

	local iconWidget = label:child("infos")

	iconWidget:setChecked(value)
end

function onClickExtraInfo(self)
	if self.loading then
		return
	end

	local isOn = self:isOn()

	if self:getId() == "GMInfos" then
		p_gmInfosClosed = isOn
	end

	self:setOn(not isOn)
end

function _configureExtraInfos(infos, title, alwaysOn, widgetToCreate, hideAmount)
	local label = e_styler:createWidget("ExtraInfosWindow", e_panelAnchor)

	label.baseText = hideAmount and title or title .. ": %d"

	label:child("title"):setText(label.baseText:format(#infos))

	if alwaysOn then
		label:on()
	end

	local content = label:rchild("content")

	if widgetToCreate == "LookItem" then
		label:setMaximumHeight("80sp")
		content:setHeight("32sp")
	elseif widgetToCreate == "LookOutfit" then
		label:setMaximumHeight("130sp")
	else
		label:setMaximumHeight("120sp")
	end

	if widgetToCreate == "LookItem" or widgetToCreate == "LookImage" then
		local layout = content:getLayout()
		local infosSize = #infos

		if widgetToCreate == "LookItem" and infosSize > 8 or widgetToCreate == "LookImage" and infosSize > 4 then
			layout:setAlign(AlignmentFlag.Left)
		else
			layout:setAlign(AlignmentFlag.Center)
		end
	end

	local load = label:child("load")

	load:show()

	label.loading = true

	label:setTooltip(tr("Loading..."))

	local maxSize
	local widgetCount = #infos

	for i, cfg in ipairs(infos) do
		e_loadGuarder:scheduleEvent(function()
			local widget = e_styler:createWidget(widgetToCreate, content)

			if cfg.name then
				local tooltip = cfg.name

				if cfg.rarity then
					local rarity = RewardRarityNames[cfg.rarity + 1]

					if rarity then
						tooltip = tooltip .. "\n" .. rarity
					else
						lError("Missing rarity name for rarity: " .. cfg.rarity)
					end
				end

				widget:setTooltip(tooltip)

				widget.baseText = tooltip
			end

			if widgetToCreate == "LookItem" then
				widget:setItemId(cfg.id)

				if cfg.count then
					widget:setOwnCount(cfg.count)
				end

				if cfg.cooldown then
					_animateCooldown(widget, cfg.cooldown, cfg.totalDuration, label, cfg.ignoreTransition)
				end
			elseif widgetToCreate == "LookOutfit" then
				widget:setOutfit(cfg.outfit)

				local size = widget:getExactSize()

				if not maxSize or size > maxSize then
					maxSize = size
				end

				widget:setSize(string.format("%dsp %dsp", size, size))
			elseif widgetToCreate == "LookImage" and cfg.pokedexId then
				local image = gameutil.getPokeImage(cfg.pokedexId, cfg.shinyId)

				widget:setImageSource(image)
				widget:setPhantom(false)
			end

			if maxSize then
				if maxSize < 130 then
					content:setHeight(maxSize .. "sp")
				end

				label:setMaximumHeight(maxSize + 47 .. "sp")
			end

			if i == widgetCount then
				load:hide()

				label.loading = false

				label:setTooltip("")
			end
		end, i * 3)
	end
end

function _createListInfos(title, value, isGMInfos)
	local label = e_styler:createWidget("ExtraInfosWindow", e_panelAnchor)

	label:child("title"):setText(title)

	if isGMInfos then
		label:setOn(not p_gmInfosClosed)
		label:setId("GMInfos")
	end

	local content = label:rchild("content")

	content:setLayoutType("anchor")

	for _, info in ipairs(value) do
		local widget = _createDescription(info.value, info.title, content, info.canCopy)

		widget:setMarginTop("5sp")
	end

	local height = (#content:getChildren() + 2) * 22

	content:setHeight(height .. "sp")
	label:setMaximumHeight(height .. "sp")
end

function _configurePokemon(params)
	local image = gameutil.getPokeImage(params.pokedexId, params.shinyId)

	e_pokeImage:setImageSource(image)
	e_pokeImage:show()
	e_pokeImage:on()
	e_infosPanel:on()

	if params.nick then
		e_pokeNick:show()
		e_pokeNick:setText(params.nick)
	end
end

function _createWidget(widget)
	local type = widget.type

	if type == "generic-description" then
		_createDescription(widget.value, widget.title)
	elseif type == "gm-infos" then
		_createListInfos(widget.title, widget.value, true)
	elseif type == "items" then
		_configureExtraInfos(widget.value, widget.title, widget.alwaysOn, "LookItem", widget.hideAmount)
	elseif type == "outfits" then
		_configureExtraInfos(widget.value, widget.title, widget.alwaysOn, "LookOutfit", widget.hideAmount)
	elseif type == "pokemon" then
		_configureExtraInfos(widget.value, widget.title, widget.alwaysOn, "LookImage", widget.hideAmount)
	elseif type == "image" then
		_configureImage(widget.imagePath, widget.widgetSize)
	elseif type == "checkbox" then
		_configureCheckBox(widget.value, widget.title)
	elseif type == "item-lock" then
		e_lockIcon:show()
		e_lockIcon:setOpacity(1)
		_animateCooldown(e_lockIcon, widget.value)
	elseif type == "description" then
		local currentDesc = e_desc:getText()
		local desc = widget.value

		if currentDesc ~= "" then
			local separator = widget.descriptionSeparator or " "

			e_desc:setText(currentDesc .. separator .. desc)
		else
			e_desc:setText(desc)
		end

		e_desc:show()
	elseif type == "generic-list" then
		_createListInfos(widget.title, widget.value)
	end
end

function onReceiveOpcode(params)
	if params.action == "inspect" then
		if modules.inspect then
			modules.inspect.displayInspectWindow(params.position, params.groundId, params.objects)
		else
			lError("\"inspect\" module is not loaded.")
		end
	else
		showLook(params)
	end
end

function showLook(params)
	e_loadGuarder:releaseAll()

	local isServerLook = params.server

	if p_serverLook and not isServerLook then
		return
	end

	p_serverLook = isServerLook

	if not p_serverLook then
		if not p_currentWidget or not p_currentWidget:isHovered() then
			return
		end
	else
		e_guarder:release("request-look")
	end

	e_lookPanel:setPhantom(not p_serverLook)
	e_lockIcon:hide()
	e_inspectLabel:setVisible(not p_serverLook)
	e_itemName:setText(params.itemName)
	e_pokeNick:hide()
	e_pokeNick:setText("")

	local itemId = params.itemId

	e_item:setVisible(itemId)

	if itemId then
		local count = params.count or 1

		e_item:setItemId(params.itemId)
		e_item:setItemCount(count)
		e_item:setItemSubType(params.type)

		if count > 1 then
			e_item:setOwnCount(count)
		else
			e_item:setOwnCount(0)
		end
	end

	e_itemName:breakAnchors()
	e_item:breakAnchors()

	local isPokeball = params.isPokeball

	if isPokeball or not itemId then
		e_itemName:addAnchor(AnchorEdge.HorizontalCenter, "parent", AnchorEdge.HorizontalCenter)
		e_itemName:addAnchor(AnchorEdge.Top, "parent", AnchorEdge.Top)
		e_itemName:setResizeFontToFit(false)
		e_itemName:setTextAutoResize(true)
		e_pokeNick:setResizeFontToFit(false)
		e_pokeNick:setTextAutoResize(true)
		e_item:addAnchor(AnchorEdge.Right, "itemName", AnchorEdge.Left)
		e_item:addAnchor(AnchorEdge.VerticalCenter, "itemName", AnchorEdge.VerticalCenter)
		e_pokeImage:setOn(isPokeball)
		e_infosPanel:setOn(isPokeball)
	else
		e_itemName:setTextAutoResize(false)
		e_itemName:setFontSize("1.1em")
		e_itemName:setResizeFontToFit(true)
		e_pokeNick:setTextAutoResize(false)
		e_pokeNick:setFontSize("1.1em")
		e_pokeNick:setResizeFontToFit(true)
		e_itemName:addAnchor(AnchorEdge.Left, "parent", AnchorEdge.Left)
		e_itemName:addAnchor(AnchorEdge.Right, "parent", AnchorEdge.Right)
		e_itemName:addAnchor(AnchorEdge.Top, "item", AnchorEdge.Bottom)
		e_item:addAnchor(AnchorEdge.Top, "parent", AnchorEdge.Top)
		e_item:addAnchor(AnchorEdge.HorizontalCenter, "parent", AnchorEdge.HorizontalCenter)
		e_pokeImage:off()
		e_infosPanel:off()
	end

	if isPokeball then
		_configurePokemon(params)
	end

	e_desc:setText("")
	e_desc:hide()
	e_panelAnchor:destroyChildren()

	local widgets = params.widgets

	_organizeWidgets(widgets)

	for _, widget in ipairs(widgets) do
		_createWidget(widget)
	end

	e_panelAnchor:setVisible(e_panelAnchor:hasChildren())
	e_lookSeparator:setVisible(e_panelAnchor:hasChildren())

	if params.description then
		e_lookPanel.description = params.description
	end

	e_lookPanel:child("copy"):setVisible(params.description and true or false)
	e_lookPanel:breakAnchors()

	if p_serverLook then
		stopTrackingMouse()
		e_lookPanel:on()
		e_lookPanel:focus()

		if p_lookPanelPosition then
			e_lookPanel:move(p_lookPanelPosition.x, p_lookPanelPosition.y)
		else
			e_lookPanel:centerIn("parent")
		end
	else
		startTrackingMouse()
		_updatePosition()
		e_lookPanel:off()
	end

	e_lookPanel:show()
	e_lookPanel:raise()

	if params.description and p_serverLook then
		modules.game_textmessage.displayMessage(MessageModes.ItemDescription, params.description)
	end
end

function _requestLook(infos)
	g_game.sendExtended(p_opCode, infos)
	e_lookPanel:hide()
end

function requestInspect(thing)
	g_game.sendExtended(p_opCode, {
		action = "inspect",
		position = thing:getPosition(),
		id = thing:getId(),
		stackpos = thing:getStackPos()
	})
	e_lookPanel:hide()
end

function onEscape()
	if not p_serverLook then
		return
	end

	close()
end

function onDragLeave(self)
	self.isDragging = true
end

function onClickLookPanel(self)
	if self.isDragging then
		self.isDragging = false
	else
		close()
	end
end

function close(onlyServer)
	if onlyServer and not p_serverLook then
		return
	end

	stopTrackingMouse()
	e_lookPanel:hide()

	p_serverLook = false

	e_loadGuarder:releaseAll()
end

function _onPositionChange()
	if g_game.isWatching() or modules.game_tv and modules.game_tv.isWatching() then
		return
	end

	if not p_serverLook then
		return
	end

	close()
end

function isInspecting()
	return g_keyboard.isShiftPressed() and not p_serverLook
end

function _updatePosition()
	local mousePos = g_mouse.getCursorPosition()
	local width, height = e_lookPanel:getWidth(), e_lookPanel:getHeight()
	local invertX = mousePos.x + 2 + width > g_window:getWidth()
	local invertY = mousePos.y + 2 + height > g_window:getHeight()
	local x = invertX and mousePos.x - width or mousePos.x + 2
	local y = invertY and mousePos.y - height or mousePos.y + 2

	if x + width > g_window:getWidth() then
		x = x - (x + width - g_window:getWidth())
	elseif x < 0 then
		x = 0
	end

	if y + height > g_window:getHeight() then
		y = y - (y + height - g_window:getHeight())
	elseif y < 0 then
		y = 0
	end

	e_lookPanel:move(x, y)
end

function getWidgetLookInfo(widget)
	local infos = {}

	if widget.sellId then
		infos.sellId = widget.sellId

		if widget.offer then
			infos.offer = widget.offer
			infos.action = "market-offer"
		else
			infos.action = "market"
		end
	elseif widget.lookInfos then
		infos.itemId = widget:getItemId()
		infos.count = widget:getItemCount()

		local lookInfos = widget.lookInfos

		infos.counter = lookInfos.counter
		infos.index = lookInfos.index
		infos.action = "trade"
	elseif slot then
		infos.action = "slot-item"
		infos.slot = slot
	elseif widget:getItem() and widget:getItem():getPosition() then
		infos.action = "hover"
		infos.pos = widget:getItem():getPosition()
	else
		infos.action = "generic-item"
		infos.itemId = widget:getItemId()
		infos.count = widget:getOwnCount()

		if infos.count == 0 then
			infos.count = 1
		end
	end

	return infos
end

function onHoverLook(widget, hovered, slot)
	if widget.hideLook then
		return
	end

	if p_serverLook then
		return
	end

	local itemId = widget:getItemId()

	if itemId == 0 then
		return
	end

	if isInspecting() and p_isTrackingMouse then
		return
	end

	if not hovered then
		close()

		p_currentWidget = nil

		return
	end

	if widget == p_currentWidget then
		return
	end

	e_guarder:release("request-look")

	local delay = e_hoverTime

	if widget.sellId or widget.buyRequestId or widget.lookInfos or widget.forceLook then
		delay = 500
	end

	if delay == -1 then
		return
	end

	p_currentWidget = widget

	if widget.lookDescription then
		showLook(widget.lookDescription)
	else
		local infos = getWidgetLookInfo(widget)

		e_guarder:rescheduleEvent("request-look", function()
			_requestLook(infos)
			e_trackingGuarder:reconnect("look-destroy", widget, "onDestroy", close)
		end, delay)
	end
end

function onItemChange(item)
	if p_serverLook then
		return
	end

	if not p_currentWidget or item:getId() ~= p_currentWidget:getId() then
		return
	end

	close()
end

function _organizeWidgets(widgets)
	for _, widget in ipairs(widgets) do
		if not widget.priority then
			widget.priority = 999
		end
	end

	table.sort(widgets, function(a, b)
		local firstWidgetType = type(a.value)
		local secondWidgetType = type(b.value)
		local firstWidgetPriority = a.priority
		local secondWidgetPriority = b.priority

		if firstWidgetType == "table" and secondWidgetType == "table" then
			return firstWidgetPriority < secondWidgetPriority
		elseif firstWidgetType == "table" then
			return false
		elseif secondWidgetType == "table" then
			return true
		end

		if firstWidgetType == "boolean" and secondWidgetType == "boolean" then
			if a.forcePriority or b.forcePriority then
				return firstWidgetPriority < secondWidgetPriority
			else
				return a.value and not b.value
			end
		elseif firstWidgetType == "boolean" then
			return false
		elseif secondWidgetType == "boolean" then
			return true
		end

		return firstWidgetPriority < secondWidgetPriority
	end)
end

function _onCooldownEnd(widget, progress, destroyOnComplete)
	local transition = widget:applyTransition("opacity", 0, "500ms")

	if destroyOnComplete then
		local parent = widget:getParent()

		transition:setFinishedCallback(function()
			widget:destroy()

			local children = #parent:getChildren()
			local title = destroyOnComplete:child("title")

			if children == 0 and not destroyOnComplete:isDestroyed() then
				destroyOnComplete:off()
				destroyOnComplete:applyTransition("opacity", 0, "200ms")

				local heightTransition = destroyOnComplete:applyTransition("height", 0, "500ms")

				heightTransition:setFinishedCallback(function()
					if not destroyOnComplete:isDestroyed() then
						destroyOnComplete:destroy()
					end
				end)
			elseif title then
				title:setText(destroyOnComplete.baseText:format(children))
			end
		end)
	end

	progress:setPercent(100)
	progress:clearText()
end

function _animateCooldown(widget, duration, totalDuration, destroyOnComplete, ignoreTransition)
	widget:off()

	local progressRect = widget:child("progressRect")

	progressRect:cancelTransitions()
	progressRect:uncheck()
	progressRect:setVisible(true)

	local timeEnd = duration * 1000 + g_clock.millis()

	progressRect:setPercent(0)

	if totalDuration then
		local percent = duration / totalDuration * 100

		percent = 100 - percent

		if percent > 0 then
			progressRect:setPercent(percent)
		end
	end

	if ignoreTransition then
		local milis = timeEnd - g_clock.millis()

		progressRect:setText(gameutil.convertTimeMillis(milis))
		widget:setTooltip(string.format("%s (%s)", widget.baseText, gameutil.convertTime(milis / 1000)))
	else
		local transition = progressRect:applyTransition("percent", 100, duration .. "s")

		transition:setValueCallback(function(progress, value)
			value = math.floor(value)

			if value >= 100 then
				_onCooldownEnd(widget, progress, destroyOnComplete)

				return
			end

			local milis = timeEnd - g_clock.millis()

			progress:setText(gameutil.convertTimeMillis(milis))
			progress:setPercent(value)
			widget:setTooltip(string.format("%s (%s)", widget.baseText, gameutil.convertTime(milis / 1000)))
		end)
	end
end
