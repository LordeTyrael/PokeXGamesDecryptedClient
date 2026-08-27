-- chunkname: @/assets/modules/gameui/uiminimap.klua

local MOVE_TRANSITION_TIME = 500

function UIMinimap:onSetup()
	self:createOrGetGuarder()

	self.flagWindow = nil
	self.floorUpWidget = self:getChildById("floorUp")
	self.floorDownWidget = self:getChildById("floorDown")
	self.zoomInWidget = self:getChildById("zoomIn")
	self.zoomOutWidget = self:getChildById("zoomOut")
	self.flags = {}
	self.flagsByFloor = {}
	self.flagsByPositionHash = {}
	self.hiddenIcons = {}
	self.showMinimapFlags = true
	self.alternatives = {}
	self.autowalk = true

	function self.onAddAutomapFlag(pos, icon, description, color, savable)
		self:addFlag(pos, icon, description, not savable, color, true)
	end

	function self.onRemoveAutomapFlag(pos, icon, description)
		self:removeFlag(pos, icon, description, true)
	end

	function self.onGameEnd()
		self.guarder:release("update-marks")
		self.guarder:release("force-update-marks")
		self:removeAutomapFlags()

		for i = #self.alternatives, 1, -1 do
			local widget = self.alternatives[i]

			if widget.clearOnGameEnd then
				table.remove(self.alternatives, i)
				widget:destroy()
			end
		end
	end

	connect(g_game, "onAddAutomapFlag", self.onAddAutomapFlag)
	connect(g_game, "onRemoveAutomapFlag", self.onRemoveAutomapFlag)
	connect(g_game, "onGameEnd", self.onGameEnd)
	connect(g_game, "onWatchEnd", self.onGameEnd)
end

function UIMinimap:onDestroy()
	if self.guarder then
		self.guarder:releaseAll()
	end

	self:removeAlternativeFlags()
	self:destroyFlagWindow()
	self:removeAutomapFlags()
	self:removeFlags()

	self.flags = {}
	self.flagsByFloor = {}
	self.flagsByPositionHash = {}

	disconnect(g_game, "onAddAutomapFlag", self.onAddAutomapFlag)
	disconnect(g_game, "onRemoveAutomapFlag", self.onRemoveAutomapFlag)
	disconnect(g_game, "onGameEnd", self.onGameEnd)
	disconnect(g_game, "onWatchEnd", self.onGameEnd)
end

function UIMinimap:onVisibilityChange()
	if not self:isVisible() then
		self:destroyFlagWindow()
	end
end

function UIMinimap:onCameraPositionChange(cameraPos, oldCameraPos)
	if self.cross then
		self:setCrossPosition(self.cross.pos)
	end

	if cameraPos.z ~= oldCameraPos.z then
		self.guarder:readdEvent("force-update-marks", function()
			self:updateMarks(true)
		end)
	end
end

function UIMinimap:hideFloor()
	self.floorUpWidget:hide()
	self.floorDownWidget:hide()
end

function UIMinimap:hideZoom()
	self.zoomInWidget:hide()
	self.zoomOutWidget:hide()
end

function UIMinimap:disableAutoWalk()
	self.autowalk = false
end

function UIMinimap:load()
	local settings = g_settings.get("Minimap")

	if settings then
		if settings.flags then
			for flag in values(settings.flags) do
				self:addFlag(flag.position, flag.icon, flag.description and tostring(flag.description), nil, flag.color)
			end
		end

		self:setZoom(settings.zoom)
	end
end

function UIMinimap:save()
	local settings = {
		flags = {}
	}

	for _, flag in pairs(self.flags) do
		if flag.save then
			table.insert(settings.flags, {
				position = flag.pos,
				icon = flag.icon,
				color = flag.color,
				description = flag.description
			})
		end
	end

	settings.zoom = self:getZoom()

	g_settings.setNode("Minimap", OTMLNode.fromValue(settings))
end

local function onFlagMouseRelease(minimap, widget, pos, button)
	if button == MouseButton.Right then
		local menu = widget:getStyler():createWidget("PopupMenu")

		menu:addOption(tr("Edit mark"), function()
			modules.game_minimap.showFlagWindow(minimap, widget.pos, widget)
		end)
		menu:addOption(tr("Delete mark"), function()
			widget:destroy()
		end)

		local mapPos = minimap:getTilePosition(pos)

		if mapPos then
			menu:addOption(tr("Copy coordinates"), function()
				gameutil.copyPosition(mapPos)
			end)
			menu:addOption(tr("Search coordinate"), function()
				modules.game_minimap.onClickSearchCoordinate()
			end)

			if g_game.isGM() or gameutil.isDevServer() then
				menu:addOption(tr("Go to position"), function()
					g_game.talk(string.format("/gotoxy %d %d %d", mapPos.x, mapPos.y, mapPos.z))
				end)
			end
		end

		menu:addSeparator()
		menu:addOption(tr("Copy your coordinates"), function()
			gameutil.copyPosition(g_localPlayer:getPosition())
		end)
		menu:addOption(tr("Map options..."), function()
			modules.menu_options.showIn(tr("Interface"), tr("Minimap"))
		end)
		menu:display(pos)

		return true
	elseif button == MouseButton.Left then
		minimap.allowNextRelease = true

		return minimap:onMouseUp(pos, button)
	end

	return false
end

function UIMinimap:setCrossPosition(pos)
	local cross = self.cross

	if not self.cross then
		cross = self:getStyler():createWidget("MinimapCross", self)

		cross:setImageSource("/assets/images_ui/game/minimap/cross")
		self:setCrossWidget(cross)

		self.cross = cross
	end

	pos.z = self:getCameraPosition().z
	cross.pos = pos

	if pos then
		self:centerInPosition(cross, pos)
	else
		cross:breakAnchors()
	end
end

function UIMinimap:addFlag(pos, icon, description, ignoreSave, color, automap)
	if not gameutil.isValidPosition(pos) or not icon then
		return
	end

	local flag = self:getFlag(pos)

	if flag then
		return
	end

	if type(icon) ~= "table" then
		icon = modules.game_minimap.getFlagInfoById(icon, automap)

		if not icon then
			return
		end
	end

	if icon.isMapIcon then
		local widget = self:getStyler():createWidget("MapIcons")

		widget:setImageSource("/assets/images_ui/game/minimap/" .. icon.source)
		widget:setTooltip(description)
		self:addAlternativeWidget(widget, pos, icon.maxZoom, icon.minZoom, ignoreSave)

		return
	end

	flag = self:getStyler():createWidget("MinimapFlag")
	flag.pos = pos
	flag.description = description
	flag.icon = icon.id
	flag.color = color
	flag.save = not ignoreSave

	if icon.resizeToFit then
		flag.resizeToFit = _.clone(icon.resizeToFit)
		flag.resizeToFit.baseSource = icon.source

		self.guarder:readdEvent("update-flag-sizes", function()
			self:updateFlagSizes()
		end)
	end

	if icon.source and icon.source:find("@Font") then
		flag:setIconSource(icon.source)
		flag:setIconColor(color or icon.defaultColor or "white")

		if icon.size then
			flag:setIconSize(icon.size)
		end

		flag:check()
	else
		flag:setImageSource(icon.source)

		color = color or icon.defaultColor

		if color then
			flag:setImageColor(color)
		end
	end

	flag:setTooltip(description)
	connect(flag, "onMouseUp", function(...)
		return onFlagMouseRelease(self, ...)
	end)
	connect(flag, "onDragEnter", function(flag, ...)
		return emit(self, "onDragEnter", ...)
	end)
	connect(flag, "onDragMove", function(flag, ...)
		return emit(self, "onDragMove", ...)
	end)
	connect(flag, "onDragLeave", function(flag, ...)
		return emit(self, "onDragLeave", ...)
	end)
	connect(flag, "onDestroy", function()
		if modules.game_minimap then
			modules.game_minimap.onDestroyFlag(flag)
		end

		self:unregisterFlag(flag, pos)
	end)
	self:registerFlag(flag, pos)
	self.guarder:rescheduleEvent("force-update-marks", function()
		self:updateMarks(true)
	end, 50)
end

function UIMinimap:addAlternativeWidget(widget, pos, maxZoom, minZoom, clearOnGameEnd, tag, multifloor)
	if self:hasChild(widget) then
		return
	end

	widget.pos = pos
	widget.maxZoom = maxZoom or 0
	widget.minZoom = minZoom
	widget.clearOnGameEnd = clearOnGameEnd
	widget.tag = tag
	widget.multifloor = multifloor

	if not widget:hasCustomStateRegistered("alternativeOn") then
		widget:registerCustomState("alternativeOn", self.alternativesVisible)
	end

	if not widget:hasCustomStateRegistered("drawable") then
		local zoom = self:getZoom()
		local drawable = false

		if (not widget.minZoom or zoom <= widget.minZoom) and zoom >= widget.maxZoom then
			drawable = true
		end

		widget:registerCustomState("drawable", drawable)

		local style = {
			visible = false,
			["$drawable alternativeOn"] = {
				visible = true
			}
		}

		widget:mergeStyle(OTMLNode.fromValue(style))
	end

	table.insert(self.alternatives, widget)
	self:addChild(widget)

	if self.alternativesVisible then
		self:centerInPosition(widget, widget.pos)
	end
end

function UIMinimap:removeAlternativeWidget(pos)
	for index, widget in ipairs(self.alternatives) do
		local p = widget.pos

		if p.x == pos.x and p.y == pos.y and p.z == pos.z then
			table.remove(self.alternatives, index)
			widget:destroy()

			break
		end
	end
end

function UIMinimap:removeAlternativeWidgetsByTag(tag)
	for i = #self.alternatives, 1, -1 do
		local widget = self.alternatives[i]

		if widget.tag == tag then
			table.remove(self.alternatives, i)
			widget:destroy()
		end
	end
end

function UIMinimap:getAlternativeWidgetsByTag(tag)
	local widgets = {}

	for i = #self.alternatives, 1, -1 do
		local widget = self.alternatives[i]

		if widget.tag == tag then
			table.insert(widgets, widget)
		end
	end

	return widgets
end

function UIMinimap:setAlternativeWidgetsVisible(show, tag)
	if not tag then
		self.alternativesVisible = show
	elseif show == self.alternativesVisible then
		return
	end

	self:setLayoutUpdatesEnabled(false)

	local widgets = tag and self:getAlternativeWidgetsByTag(tag) or self.alternatives

	for widget in values(widgets) do
		if show then
			if not self:hasChild(widget) then
				self:addChild(widget)
			end

			widget:setCustomState("alternativeOn", true)
			self:centerInPosition(widget, widget.pos)
		elseif self:hasChild(widget) then
			widget:setCustomState("alternativeOn", false)
		end
	end

	self:setLayoutUpdatesEnabled(true)
end

function UIMinimap:getAlternativeWidget(id)
	for widget in values(self.alternatives) do
		if widget:getId() == id then
			return widget
		end
	end
end

function UIMinimap:setZoomToCursor(zoomToCursor)
	self.zoomToCursor = zoomToCursor
end

function UIMinimap:onZoomChange(zoom)
	for widget in values(self.alternatives) do
		if (not widget.minZoom or zoom <= widget.minZoom) and (not widget.maxZoom or zoom >= widget.maxZoom) then
			widget:setCustomState("drawable", true)
		else
			widget:setCustomState("drawable", false)
		end
	end
end

function UIMinimap:setShowingIcon(icon, show)
	local isHidden = _.contains(self.hiddenIcons, icon)

	if show ~= isHidden then
		return
	end

	local func = show and _.pull or _.push

	func(self.hiddenIcons, icon)
	self:updateMarks()
end

function UIMinimap:isShowingIcon(icon)
	return not _.contains(self.hiddenIcons, icon)
end

function UIMinimap:getFlag(pos)
	return self.flagsByPositionHash[math.hashposition(pos)]
end

function UIMinimap:removeFlag(pos)
	local flag = self:getFlag(pos)

	if flag then
		flag:destroy()
	end
end

function UIMinimap:toggleFlags(enabled)
	self.showMinimapFlags = enabled
end

function UIMinimap:updateFlagSizes()
	local flagCounts, flagsToResize = {}, {}

	for flag in ivalues(self.flags) do
		if flag.resizeToFit then
			flagCounts[flag.icon] = (flagCounts[flag.icon] or 0) + 1

			_.push(flagsToResize, flag)
		end
	end

	for flag in ivalues(flagsToResize) do
		if flagCounts[flag.icon] < flag.resizeToFit.count then
			flag:setIconSource(flag.resizeToFit.baseSource)
		else
			flag:setIconSource(flag.resizeToFit.baseSource:gsub("%d+", flag.resizeToFit.size, 1))
		end
	end
end

function UIMinimap:updateMarks(now)
	if not now then
		if self.guarder:isAcquired("update-marks") then
			return
		else
			self.guarder:rescheduleEvent("update-marks", function()
				self:updateMarks(true)
			end, 500)

			return
		end
	end

	self.guarder:release("update-marks")
	self.guarder:release("force-update-marks")
	self:setLayoutUpdatesEnabled(false)

	local cameraPos = self:getCameraPosition()
	local cameraOffset = self:getCameraOffset()

	cameraPos.x = cameraPos.x + cameraOffset.x
	cameraPos.y = cameraPos.y + cameraOffset.y

	local floor = cameraPos.z
	local lastFloor = self.lastFlagsUpdatedFloor

	if lastFloor and lastFloor ~= floor and self.flagsByFloor[lastFloor] then
		for flag in ivalues(self.flagsByFloor[lastFloor]) do
			if flag.showing and (not flag.save or not self.showMinimapFlags) then
				flag:hide()

				flag.showing = false
			end
		end
	end

	if self.flagsByFloor[floor] then
		local isOnline = g_game.isOnline()
		local loadByDistance = #self.flags >= 300
		local limit = self.marksLimit or 0
		local flagsAdded = 0

		for flag in ivalues(self.flagsByFloor[floor]) do
			if flagsAdded >= 100 then
				self.guarder:rescheduleEvent("force-update-marks", function()
					self:updateMarks(true)
				end, 200)

				break
			end

			local showFlag = false

			if self.showMinimapFlags and self:isShowingIcon(flag.icon) then
				if not loadByDistance and (limit == 0 or flag.save) then
					showFlag = true
				elseif isOnline then
					local _limit = flag.save and loadByDistance and 1000 or limit

					showFlag = _limit > math.abs(flag.pos.x - cameraPos.x) and _limit > math.abs(flag.pos.y - cameraPos.y)
				end
			end

			if showFlag then
				if not flag.showing then
					if flag:getParent() ~= self then
						self:addChild(flag)

						flagsAdded = flagsAdded + 1
					else
						flag:show()
					end

					self:centerInPosition(flag, flag.pos)

					flag.showing = true
				end
			elseif flag.showing and (not flag.save or not self.showMinimapFlags) then
				flag:hide()

				flag.showing = false
			end
		end
	end

	for widget in ivalues(self.alternatives) do
		if widget.multifloor then
			widget.pos.z = floor

			emit(widget, "onMinimapWidgetFloorChange", floor)
			self:centerInPosition(widget, widget.pos)
		end
	end

	self.lastFlagsUpdatedFloor = floor

	self:setLayoutUpdatesEnabled(true)
end

function UIMinimap:limitMarks(limit)
	self.marksLimit = limit

	self:updateMarks()
end

function UIMinimap:registerFlag(flag, pos)
	table.insert(self.flags, flag)

	if not self.flagsByFloor[pos.z] then
		self.flagsByFloor[pos.z] = {}
	end

	table.insert(self.flagsByFloor[pos.z], flag)

	self.flagsByPositionHash[math.hashposition(pos)] = flag
end

function UIMinimap:unregisterFlag(flag, pos, skipFlags)
	pos = pos or flag.pos

	if gameutil.isValidPosition(pos) then
		self.flagsByPositionHash[math.hashposition(pos)] = nil

		if self.flagsByFloor[pos.z] then
			table.removevalue(self.flagsByFloor[pos.z], flag)
		end
	end

	if not skipFlags then
		table.removevalue(self.flags, flag)
	end
end

function UIMinimap:removeFlags(flagType)
	for index = #self.flags, 1, -1 do
		local flag = self.flags[index]

		if not flagType or flagType == "automap" and not flag.save or flagType == "savable" and flag.save then
			disconnect(flag, "onDestroy")

			if modules.game_minimap then
				modules.game_minimap.onDestroyFlag(flag)
			end

			self:unregisterFlag(flag, nil, true)
			flag:destroy()
			table.remove(self.flags, index)
		end
	end
end

function UIMinimap:removeAutomapFlags()
	return self:removeFlags("automap")
end

function UIMinimap:removeSavableFlags()
	return self:removeFlags("savable")
end

function UIMinimap:removeAlternativeFlags()
	for _, widget in ipairs(self.alternatives) do
		widget:destroy()
	end

	self.alternatives = {}
end

function UIMinimap:reset(smooth, zoom)
	local pos = g_localPlayer:getPosition()

	if zoom and self:getZoom() < 0 then
		self:setZoom(0)
	end

	self:moveToPosition(pos, smooth)
	self:setCrossPosition(_.clone(pos))
	emit(self, "onResetCameraPosition")
end

function UIMinimap:move(x, y)
	local cameraPos = self:getCameraPosition()
	local scale = self:getScale()

	if scale > 1 then
		scale = 1
	end

	local dx = x / scale
	local dy = y / scale
	local pos = {
		x = cameraPos.x - dx,
		y = cameraPos.y - dy,
		z = cameraPos.z
	}

	self:setCameraPosition(pos)
	self:updateMarks()
end

function UIMinimap:moveToPosition(pos, smooth)
	self:cancelTransitions()

	if not smooth then
		self:setCameraPosition(pos, self:getFollowingCreature())
		self:setCameraOffset({
			x = 0,
			y = 0
		})
		self:updateMarks()
	else
		local fromPos = self:getCameraPosition()
		local fromOffset = self:getCameraOffset()
		local toOffset = {
			x = pos.x - fromPos.x,
			y = pos.y - fromPos.y
		}
		local creature = self:getFollowingCreature()

		self:setFollowingCreature(nil)

		self.transitioning = TransitionEffectFloat.spawn(self, function(self, value)
			if value < 1 then
				local offset = {
					x = math.lerp(fromOffset.x, toOffset.x, value),
					y = math.lerp(fromOffset.y, toOffset.y, value)
				}

				self:setCameraOffset(offset)
			else
				self:setFollowingCreature(creature)
				self:moveToPosition(pos)

				self.transitioning = nil
			end
		end, 0, 1, MOVE_TRANSITION_TIME / 1000, EaseEquation.Cubic, EaseFunction.Out)
	end
end

function UIMinimap:onMouseWheel(mousePos, direction)
	local zoomChanged
	local cameraOffset = self:getCameraOffset()
	local cameraPos, mapPos = self:getCameraPosition(), self:getTilePosition(mousePos)

	if direction == MouseWheelDirection.Up and g_keyboard.isNoModifierPressed() then
		if self:getZoom() >= self:getMaxZoom() then
			return
		end

		self:zoomIn()

		zoomChanged = 1
	elseif direction == MouseWheelDirection.Down and g_keyboard.isNoModifierPressed() then
		if self:getZoom() <= self:getMinZoom() then
			return
		end

		self:zoomOut()

		zoomChanged = -1
	elseif direction == MouseWheelDirection.Down and g_keyboard.isCtrlPressed() then
		self:floorUp(1)
	elseif direction == MouseWheelDirection.Up and g_keyboard.isCtrlPressed() then
		self:floorDown(1)
	end

	if self.zoomToCursor and mapPos and zoomChanged then
		local displacement = {
			x = cameraPos.x + cameraOffset.x - mapPos.x,
			y = cameraPos.y + cameraOffset.y - mapPos.y
		}
		local scale = math.min(self:getScale(), 1)

		if zoomChanged == -1 then
			self:move(-(displacement.x / (1 / scale)), -(displacement.y / (1 / scale)))
		else
			self:move(displacement.x / (2 / scale), displacement.y / (2 / scale))
		end
	end
end

function UIMinimap:onMouseDown(mousePos, mouseButton)
	if not self:isDragging() then
		self.allowNextRelease = true
	end
end

function UIMinimap:onMouseUp(pos, button)
	if not self.allowNextRelease or self.disableMouseClick then
		return true
	end

	self.allowNextRelease = false

	local mapPos = self:getTilePosition(pos)

	if not mapPos then
		return
	end

	if button == MouseButton.Left then
		if self.autowalk then
			emit(g_game, "onMapClick", mapPos, "minimap")
			g_localPlayer:autoWalk(mapPos)
		end

		return true
	elseif button == MouseButton.Right then
		local menu = self:getStyler():createWidget("PopupMenu")

		menu:addOption(tr("Create mark"), function()
			modules.game_minimap.showFlagWindow(self, mapPos)
		end)
		menu:addOption(tr("Copy coordinates"), function()
			gameutil.copyPosition(mapPos)
		end)
		menu:addOption(tr("Search coordinate"), function()
			modules.game_minimap.onClickSearchCoordinate()
		end)

		if g_game.isGM() or gameutil.isDevServer() then
			menu:addOption(tr("Go to position"), function()
				g_game.talk(string.format("/gotoxy %d %d %d", mapPos.x, mapPos.y, mapPos.z))
			end)
		end

		menu:addSeparator()
		menu:addOption(tr("Copy your coordinates"), function()
			gameutil.copyPosition(g_localPlayer:getPosition())
		end)
		menu:addOption(tr("Map options..."), function()
			modules.menu_options.showIn(tr("Interface"), tr("Minimap"))
		end)
		menu:display(pos)

		return true
	end

	return false
end

function UIMinimap:onDragEnter(pos)
	self.dragReference = pos
	self.dragCameraReference = self:getCameraOffset()
	self.allowNextRelease = false

	emit(self, "onMinimapDragEnter")

	return true
end

function UIMinimap:onDragMove(pos, moved)
	if self.transitioning then
		self.transitioning:cancel()
	end

	local scale = self:getScale()
	local dx = (self.dragReference.x - pos.x) / scale
	local dy = (self.dragReference.y - pos.y) / scale
	local pos = {
		x = self.dragCameraReference.x + dx,
		y = self.dragCameraReference.y + dy,
		z = self.dragCameraReference.z
	}

	self:setCameraOffset(pos)
	self.guarder:rescheduleEvent("force-update-marks", function()
		self:updateMarks(true)
	end, 50)

	return true
end

function UIMinimap:onDragLeave(widget, pos)
	return true
end

function UIMinimap:createFlagWindow(pos)
	if self.flagWindow then
		return
	end

	if not pos then
		return
	end

	self.flagWindow = self:getStyler():createWidget("MinimapFlagWindow", g_rootWidget)

	local positionLabel = self.flagWindow:rchild("position")
	local description = self.flagWindow:rchild("description")
	local okButton = self.flagWindow:rchild("okButton")
	local cancelButton = self.flagWindow:rchild("cancelButton")

	positionLabel:setText(string.format("%i, %i, %i", pos.x, pos.y, pos.z))

	local flagRadioGroup = UIRadioGroup.create()

	for i = 0, 19 do
		local checkbox = self.flagWindow:rchild("flag" .. i)

		checkbox.icon = i

		flagRadioGroup:addWidget(checkbox)
	end

	flagRadioGroup:selectWidget(flagRadioGroup:getFirstWidget())
	connect(okButton, "onClick", function()
		self:addFlag(pos, flagRadioGroup:getSelectedWidget().icon, description:getText())
		self:destroyFlagWindow()
	end)
	connect(cancelButton, "onClick", function()
		self:destroyFlagWindow()
	end)
	connect(self.flagWindow, "onDestroy", function()
		flagRadioGroup:destroy()
	end)
	connect(self.flagWindow, "onEscape", function()
		self:destroyFlagWindow()
	end)
end

function UIMinimap:destroyFlagWindow()
	if self.flagWindow then
		self.flagWindow:destroy()

		self.flagWindow = nil
	end
end
