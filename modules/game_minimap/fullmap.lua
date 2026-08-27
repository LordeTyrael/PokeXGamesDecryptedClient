-- chunkname: @/assets/modules/game_minimap/fullmap.klua

FullMap = {}

local p_opCode = AdditionalExtendedIds.Pokemon
local p_currentRegion, p_hasHouseLocation, p_showTeleportable, s_favorites, s_createFlagInSearch, p_createFlagInSearch

function FullMap.init()
	e_styler:import("fullmap")

	e_fullMapWindow = e_styler:createWidget("FullMapWindow", g_gameRootPanel)

	e_fullMapWindow:bindKeyDown("Escape", toggleFullMap)

	e_searchCoordinateDialog = e_styler:createWidget("SearchCoordinateDialog", g_gameRootPanel)
	e_inputSearchCoordinate = e_searchCoordinateDialog:rchild("coordinateInput")
	p_createFlagInSearch = e_searchCoordinateDialog:rchild("createFlag")
	s_favorites = g_settings.getTable("map-locations-favorites") or {}

	createLocations()
	e_guarder:acquire(e_fullMapWindow)
	e_guarder:connect(LocalPlayer, "onPositionChange", updateMembersDistance)
	g_game.handleExtended(p_opCode, onReceiveOpCode)
end

function FullMap.terminate()
	g_game.unhandleExtended(p_opCode, onReceiveOpCode)
end

function FullMap.online()
	s_favorites = g_settings.getTable("map-locations-favorites-" .. g_account:getSettingsHash()) or s_favorites
	s_createFlagInSearch = g_settings.getBoolean("map-search-coord-flag-" .. g_account:getSettingsHash(), false)

	p_createFlagInSearch:setChecked(s_createFlagInSearch)
	refreshLocationsFavorites()
end

function FullMap.offline()
	e_locationsTabContent:setLayoutUpdatesEnabled(false)

	for child in ivalues(e_locationsTabContent:getChildren()) do
		if child.region and child.region == "house" or child.isCustomLocation then
			child:destroy()
		else
			disableLocationTeleport(child)
		end
	end

	e_locationsTabContent:setLayoutUpdatesEnabled(true)

	p_hasHouseLocation = nil

	g_settings.set("map-locations-favorites-" .. g_account:getSettingsHash(), s_favorites)
	g_settings.set("map-search-coord-flag-" .. g_account:getSettingsHash(), s_createFlagInSearch)
end

function FullMap.show()
	e_fullMapWindow:show()
	e_fullMapWindow:raise()
	e_fullMapWindow:focus()
	e_minimapWidget:setParent(e_fullMapBody, true)
	e_mapCoordinates:setParent(e_fullMapBody, true)
	e_minimapWidget:lower()
	e_minimapWidget:setAlternativeWidgetsVisible(true)
	e_minimapWidget:setZoomToCursor(true)
	_setupMinimapButtons("isFullMap", true)
	e_minimapButtons:setParent(e_fullMapWindow, true)

	p_currentRegion = nil
	p_showTeleportable = false

	refreshLocations(true)
	sortLocations()

	local focusedNavOption = e_navOptions:getFocusedChild()

	if focusedNavOption and focusedNavOption:getId() == "discover" then
		e_discoverTabContent:show()
	else
		e_minimapWidget:setAlternativeWidgetsVisible(false, "discover")
	end
end

function FullMap.hide()
	e_fullMapWindow:hide()
	_closeSearchCoordinate()
	e_minimapWidget:setParent(e_minimapPanel, true)
	e_mapCoordinates:setParent(e_minimapPanel, true)
	e_minimapWidget:lower()
	e_minimapWidget:setAlternativeWidgetsVisible(false)
	e_minimapWidget:limitMarks(200)
	e_minimapWidget:setZoomToCursor(false)
	_setupMinimapButtons("isFullMap", false)
	e_minimapButtons:setParent(e_minimapWindow, true)
	e_minimapButtons:forwardTransitions()
end

function onReceiveOpCode(params)
	if params.action == "teleport" then
		parseTeleports(params.places, params.positions)
	elseif params.action == "custom-locations" then
		createCustomLocations(params.places)
	elseif params.action == "remove-custom-locations" then
		removeCustomLocations(params.places)
	end
end

function parseTeleports(locations, positions)
	for location in ivalues(locations) do
		local widget = e_locationsTabContent:child(location)

		if widget then
			enableLocationTeleport(widget)
		elseif location:find("house") and positions[location] then
			local text = location

			if text:find(",") then
				text = text:split(",")
				text = tr("%s's House", text[2])
			else
				text = tr("Your House")
			end

			local info = {
				pos = positions[location],
				teleport = location,
				text = text
			}
			local widget = addLocation(info, "house")

			enableLocationTeleport(widget)

			widget.hidden = true
			p_hasHouseLocation = true
		else
			lWarning("Couldn't add teleport %s", location)
		end
	end

	sortLocations()
end

function createLocations()
	for region, locations in pairs(MapLocations) do
		for location in values(locations) do
			addLocation(location, region)
		end
	end
end

function createCustomLocations(places)
	for location in ivalues(places) do
		local widget = addLocation(location, location.region)

		widget.isCustomLocation = true

		if location.enableTeleport then
			enableLocationTeleport(widget)
		end
	end

	sortLocations()
end

function removeCustomLocations(places)
	for location in ivalues(places) do
		local id = type(location.teleport) == "string" and location.teleport or location.text:lower()
		local child = e_locationsTabContent:child(id)

		if child then
			child:destroy()
		end
	end
end

function addLocation(location, region)
	local id = type(location.teleport) == "string" and location.teleport or location.text:lower()
	local widget = e_styler:createWidget("TabContentLocation", e_locationsTabContent)

	widget:setId(id)

	widget.hidden = location.hidden
	widget.hiddenMinimap = location.hiddenMinimap
	widget.mapPos = location.pos
	widget.mapName = location.text
	widget.mapText = location.text:gsub("(_*)_.*$", "")
	widget.region = region and region:lower() or ""
	widget.teleportable = location.teleport ~= nil

	if widget.teleportable then
		widget:child("teleport"):check()
	end

	local text = widget.mapText
	local nameLabel = widget:child("name")

	nameLabel:setText(text)
	connect(nameLabel, "onGeometryChange", function()
		gameutil.formatWidgetTextWithDots(nameLabel, text, nil, true)
	end)

	local favoriteIcon = widget:rchild("favorite")
	local favorited = _.contains(s_favorites, id)

	favoriteIcon:setChecked(favorited)

	widget.favorited = favorited

	return widget
end

function enableLocationTeleport(widget)
	local teleportBtn = widget:child("teleport")

	teleportBtn:enable()
	teleportBtn:setTooltip(string.format(teleportBtn.baseTooltip, widget.mapText))
end

function disableLocationTeleport(widget)
	local teleportBtn = widget:child("teleport")

	teleportBtn:disable()
end

function showAllLocations()
	p_currentRegion = nil
	p_showTeleportable = false

	refreshLocations()
end

function showAllLocationsFromCurrentRegion()
	p_showTeleportable = false

	refreshLocations()
end

function showLocationsFromAllRegions()
	p_currentRegion = nil

	refreshLocations()
end

function showLocationsFromRegion(region)
	p_currentRegion = region

	refreshLocations()
end

function showLocationsTeleportable()
	p_showTeleportable = true

	refreshLocations()
end

function showTeleports()
	showFullMap()
	showLocationsTeleportable()
	e_fullMapSidePanel:on()
	e_navOptions:child("locations"):focus()
end

function sortLocations()
	local function sortFunction(a, b)
		return a.favorited and not b.favorited or a.favorited == b.favorited and a.mapName < b.mapName
	end

	e_locationsTabContent:sort(SortOrder.Ascending, sortFunction)
end

function refreshLocations(load)
	local hasVisibleChild = false

	for widget in ivalues(e_locationsTabContent:getChildren()) do
		local visible = true

		if load then
			if modules.game_nightmare and modules.game_nightmare.isInNightmareWorld() then
				p_currentRegion = "nightmare"
			else
				visible = widget.region ~= "nightmare"
			end
		elseif widget.region == "nightmare" and not g_localPlayer:canEnterNightmare() then
			visible = false
		end

		visible = visible and (not p_currentRegion or widget.region == p_currentRegion)
		visible = visible and (not p_showTeleportable or widget.teleportable)

		widget:setVisible(toboolean(visible))

		if visible then
			hasVisibleChild = true
		end
	end

	if not hasVisibleChild then
		e_locationsTabContent:setText(p_showTeleportable and tr("No teleportable places found") or tr("No places found"))
	else
		e_locationsTabContent:setText("")
	end

	e_locationsTabContentScrollBar:reset()
end

function refreshLocationsFavorites()
	for widget in ivalues(e_locationsTabContent:getChildren()) do
		local favoriteIcon = widget:rchild("favorite")
		local favorited = _.contains(s_favorites, widget:getId())

		favoriteIcon:setChecked(favorited)

		widget.favorited = favorited
	end
end

function updateMembersDistance()
	if not e_partyTabContent:isVisible() then
		return
	end

	for child in ivalues(e_partyTabContent:getChildren()) do
		if child.memberPos then
			updateMemberPos(child:getId(), child.memberPos, child)
		end
	end
end

function updateMember(memberId, name, pos, outfit)
	local widget = e_partyTabContent:child(memberId)

	if not widget then
		widget = e_styler:createWidget("TabContentPartyMember", e_partyTabContent)

		widget:setId(memberId)
		widget:child("outfit"):setDirection(2)

		function widget.onClick()
			modules.game_party.trackMinimapMemberPos(memberId)
		end
	end

	widget:child("name"):setText(name)
	widget:child("outfit"):setOutfit(outfit)

	widget.memberName = name
	widget.memberPos = pos

	updateMemberPos(memberId, pos)
end

function updateMemberPos(memberId, pos, widget)
	widget = widget or e_partyTabContent:child(memberId)

	if not widget then
		return
	end

	local distance = math.floor(g_localPlayer:getDistance(pos))
	local distanceCol = distance < MAX_MEMBER_DISTANCE and "text-light-inactive" or "pallet-red-idle"
	local distanceText = distance < MAX_MEMBER_DISTANCE and distance .. "m" or tr("very far")
	local distanceLabel = widget:child("distance")

	distanceLabel:setMarkdown(string.format("<b><font color=\"%s\">%s: </font><font color=\"%s\">%s", colortostring(Color.fromAlias("text-light-inactive")):sub(0, -3), tr("Distance"), colortostring(Color.fromAlias(distanceCol)):sub(0, -3), distanceText))
end

function removeMember(memberId)
	local widget = e_partyTabContent:child(memberId)

	if not widget then
		return
	end

	widget:destroy()
end

function removeMembers()
	e_partyTabContent:destroyChildren()
end

function toggleFavorite(self)
	local favorited = not self:isChecked()
	local widget = self:getParent()
	local func = favorited and _.addTop or _.pull

	s_favorites = func(s_favorites, widget:getId())

	self:setChecked(favorited)

	widget.favorited = favorited

	sortLocations()
end

function getFullMapWindow()
	return e_fullMapWindow
end

function onClickFilter(self)
	local menu = e_styler:createWidget("TogglePopupMenu")

	if not p_showTeleportable then
		menu:addOption(tr("Show teleportable places"), showLocationsTeleportable)
	else
		menu:addOption(tr("Show all places"), showAllLocationsFromCurrentRegion)
	end

	menu:addSeparator()
	menu:addOption(tr("Show Kanto"), function()
		showLocationsFromRegion("kanto")
	end)
	menu:addOption(tr("Show Orange Archipelago"), function()
		showLocationsFromRegion("orange archipelago")
	end)
	menu:addOption(tr("Show Johto"), function()
		showLocationsFromRegion("johto")
	end)
	menu:addOption(tr("Show Orre"), function()
		showLocationsFromRegion("orre")
	end)
	menu:addOption(tr("Show Outland"), function()
		showLocationsFromRegion("outland")
	end)

	if g_localPlayer:canEnterNightmare() then
		menu:addOption(tr("Show Nightmare"), function()
			showLocationsFromRegion("nightmare")
		end)
	end

	if p_hasHouseLocation then
		menu:addOption(tr("Show houses"), function()
			showLocationsFromRegion("house")
		end)
	end

	menu:addOption(tr("Show all regions"), showLocationsFromAllRegions)

	local pos = self:getPosition()

	pos.x = pos.x + self:getWidth() / 2 - menu:getWidth() / 2
	pos.y = pos.y + self:getHeight()

	menu:display(pos)
end

function onClickLocation(self)
	local mapLabel = e_minimapWidget:getAlternativeWidget("mapLabel-" .. self.mapName)

	if mapLabel then
		mapLabel:change()

		local guarder = mapLabel:createOrGetGuarder()

		guarder:rescheduleEvent(mapLabel:getId(), function()
			mapLabel:unchange()
		end, 500)
	elseif not self.hidden and not self.hiddenMinimap then
		local pos = self.mapPos

		lError("mapLabel not found for %s, pos %d %d %d", self.mapName, pos.x, pos.y, pos.z)
	end

	e_minimapWidget:moveToPosition(self.mapPos, true)
end

function onClickTeleport(self)
	if modules.game_pokemon.canUseTeleport() then
		local location = self:getParent()

		local function yesCb()
			toggleFullMap(false)
			g_game.talk(string.format("h \"%s", location:getId()))
		end

		g_game.displayYesNoBox(tr("Are you sure you want to teleport to %s?", location.mapText), yesCb, nil, true)
	elseif modules.game_pokemon.hasPokemonWithTeleport() then
		g_game.displayErrorBox(tr("Call your Pokémon that has the teleport ability first."), true)
	else
		g_game.displayErrorBox(tr("You need a Pokémon that has the teleport ability."), true)
	end
end

function onTextChange(text)
	local currentTab, textKey

	if e_locationsTabContent:isVisible() then
		currentTab = e_locationsTabContent
		textKey = "mapText"
	elseif e_partyTabContent:isVisible() then
		currentTab = e_partyTabContent
		textKey = "memberName"
	end

	if not currentTab then
		return
	end

	text = text:utf8lower()

	for child in ivalues(currentTab:getChildren()) do
		child:setVisible(string.find(child[textKey]:utf8lower(), text, 1, true))
	end
end

function onTabChange(self, tab, previousTab)
	if tab and tab.contentWidget then
		local content = e_fullMapSidePanel:child(tab.contentWidget)

		content:show()

		if content.verticalScrollBar then
			content.verticalScrollBar:show()
		end
	end

	if previousTab and previousTab.contentWidget then
		local content = e_fullMapSidePanel:child(previousTab.contentWidget)

		content:hide()

		if content.verticalScrollBar then
			content.verticalScrollBar:hide()
		end
	end
end

function onClickSearchCoordinate()
	e_searchCoordinateDialog:show()
	e_searchCoordinateDialog:raiseActivate()
end

function _closeSearchCoordinate()
	e_searchCoordinateDialog:hide()
	e_inputSearchCoordinate:setText("")
end

function onSearchCoordinate()
	local coordinate = e_inputSearchCoordinate:getText()
	local isValid, coordinate = checkCoordinate(coordinate)

	if not isValid then
		return
	end

	local createFlag = e_searchCoordinateDialog:rchild("createFlag")

	_closeSearchCoordinate()

	if createFlag:isChecked() then
		showFlagWindow(e_minimapWidget, coordinate, nil)
	end

	e_minimapWidget:moveToPosition(coordinate, true)
end

function setCreateFlagInSearch(checked)
	s_createFlagInSearch = checked
end

function onSearchTextChange(self, coordinate)
	local invalidIcon = e_searchCoordinateDialog:rchild("invalidCoordIcon")
	local invalidText = e_searchCoordinateDialog:rchild("invalidCoordText")
	local isValid, coordinate = checkCoordinate(coordinate)

	invalidIcon:setChanged(isValid)
	invalidText:setChanged(isValid)

	if isValid then
		invalidText:setText(string.format(tr("Valid coordinate: %d, %d, %d", coordinate.x, coordinate.y, coordinate.z)))
	end
end

function checkCoordinate(coordinate)
	local _, _, x, y, z = string.find(coordinate, "(%d+)[^%d]+(%d+)[^%d]+(%d+)")

	coordinate = {
		x = tonumber(x),
		y = tonumber(y),
		z = tonumber(z)
	}

	if not gameutil.isValidPosition(coordinate) then
		return false
	end

	if coordinate.x > 65535 or coordinate.y > 65535 or coordinate.z > 15 then
		return false
	end

	return true, coordinate
end

function getDiscoverTabContent()
	return e_discoverTabContent
end

function focusDiscoverTab()
	e_navOptions:rchild("discover"):focus()
end

function toggleDiscover(visible)
	e_fullMapSidePanel:setCustomState("discover", visible)
	e_discoverCategoriesPanel:setVisible(visible)

	if visible then
		e_fullMapSidePanel:on()
		e_discoverCategoriesPanel:show()
		modules.game_questlog.showDiscoverOnMap()
	else
		modules.game_questlog.hideDiscoverOnMap()
	end
end

function showPositionOnFullMap(pos)
	showFullMap()
	e_minimapWidget:moveToPosition(pos)
end
