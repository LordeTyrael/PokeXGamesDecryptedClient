-- chunkname: @/assets/modules/game_house/house_interface.klua

local _prepareLoading, _internalSetupHouses, _internalSetupInfo, _setupHouseButtons, _setupHouseContent, _setupAccessList, _setupInviteList, _updateMinimapWidget, _clearMinimap, _onCameraFloorChange, p_houseInfo, p_houseWindow, p_changeAccessWindow, p_newInviteInputBox, p_editPlayerAccessBox
local p_minimapIcons = {}
local p_houses

function initHouseInterface()
	e_styler:import("house_interface"):import("house_invite_logs"):import("house_item_logs"):import("house_filters")

	p_houseWindow = e_styler:createWidget("HouseWindow", g_gameRootPanel)
	p_changeAccessWindow = e_styler:createWidget("ChangeAccessWindow", g_gameRootPanel)

	e_guarder:acquireMany(p_houseWindow, p_changeAccessWindow)

	if modules.game_minimap then
		e_guarder:connect(modules.game_minimap.getMinimapWidget(), "onCameraFloorChange", _onCameraFloorChange)
	end
end

function terminateHouseInterface()
	cleanHouseInfo()
end

function cleanHouseInfo()
	p_houseInfo = nil

	closeNewInvite()
	hideChangeAccess()
	_clearMinimap()

	if p_editPlayerAccessBox and not p_editPlayerAccessBox:isDestroyed() then
		e_guarder:release(p_editPlayerAccessBox)
	end
end

function toggle()
	if p_houseWindow:isVisible() then
		closeHouseWindow()
	else
		showHouseWindow()
	end
end

function getHouseInfo()
	return p_houseInfo
end

function showHouseWindow()
	_prepareLoading()
	p_houseWindow:raiseActivate()
	getTopMenuButton():on()
	g_game.sendExtended(opCode, {
		action = "open"
	})
end

function _prepareLoading()
	e_housePendingPanel:hide()
	e_houseInfoPanel:disable()
	e_houseButtonsPanel:disable()
	e_houseContentPanel:disable()
	e_houseButtonsPanel:recursiveForwardTransitions()
end

function closeHouseWindow(changingWindow)
	p_houseWindow:hide()
	closeNewInvite()
	closeHouseFilters()
	_clearMinimap()

	if not changingWindow then
		getTopMenuButton():off()
	end
end

function backToHouseInterface(currentInterface)
	currentInterface:hide()
	p_houseWindow:raiseActivate()
	closeHouseFilters()
end

function setupHouses(houses, first, last)
	p_houses = _.append(first and {} or p_houses or {}, houses)

	if not last then
		return
	end

	_internalSetupHouses()
end

function _internalSetupHouses()
	if not p_houses then
		return
	end

	e_housesComboBox:clearOptions()

	if table.empty(p_houses) then
		e_infoLabel:show()
		e_housesComboBox:hide()
		e_houseInfoPanel:hide()
		e_houseButtonsPanel:hide()
		e_houseContentPanel:hide()
		e_housePendingPanel:hide()

		return
	end

	e_infoLabel:hide()
	e_housesComboBox:show()
	e_houseInfoPanel:show()
	e_houseButtonsPanel:show()
	e_houseContentPanel:show()

	local housesAux = {}

	for house in ivalues(p_houses) do
		if not housesAux[house.id] then
			local houseName = house.name

			if house.owner then
				houseName = string.format("%s - %s", house.owner, house.name)
			end

			e_housesComboBox:addOption(houseName, house.id)

			housesAux[house.id] = true
		end
	end
end

function onHouseComboBoxOptionEdit(data)
	_prepareLoading()
	e_guarder:rescheduleEvent("combobox-edit", function()
		requestHouseInfo(data)
	end, 200)
end

function answerInvite(answer)
	local houseId = p_houseInfo.id

	local function yesCallback()
		g_game.sendExtended(opCode, {
			action = "answerInvite",
			houseId = houseId,
			answer = answer
		})

		if answer then
			requestHouseInfo(houseId)
		else
			showHouseWindow()
		end
	end

	g_game.displayYesNoBox(tr("Are you sure you want to %s the %s invite?", answer and tr("accept") or tr("decline"), p_houseInfo.name), yesCallback, nil, true)
end

function setupHouseInfo(houseInfo)
	p_houseInfo = houseInfo
	p_houseInfo.isOwner = p_houseInfo.accessLevel >= FixedAccessLevel.Owner

	e_housesComboBox:setCurrentOptionByData(houseInfo.id)
	_internalSetupInfo()
	_setupHouseButtons()

	if houseInfo.invitePending then
		e_houseContentPanel:hide()
		e_housePendingPanel:show()
		e_housePendingPanel:rchild("confirmCheckBox"):uncheck()
	else
		e_houseContentPanel:show()
		e_housePendingPanel:hide()
		_setupHouseContent()
	end
end

function _internalSetupInfo()
	local isOwner = p_houseInfo.isOwner
	local ownerValue = e_houseInfoPanel:rchild("ownerValue")

	if p_houseInfo.owner == "" then
		ownerValue:setText(tr("This house is empty"))
		ownerValue:check()
	else
		ownerValue:setText(p_houseInfo.owner)
		ownerValue:uncheck()
	end

	local sizeValue = e_houseInfoPanel:rchild("sizeValue")

	sizeValue:setText(sizeValue.baseText:format(p_houseInfo.size))

	local rentDueValue = e_houseInfoPanel:rchild("rentDueValue")

	rentDueValue:setVisible(isOwner)

	local rentWarning = e_houseInfoPanel:rchild("rentWarning")

	rentWarning:setVisible(isOwner)
	rentWarning:setChanged(p_houseInfo.hasMoneyRent)
	e_houseInfoPanel:rchild("rentDueText"):setVisible(isOwner)
	e_houseInfoPanel:rchild("rentValue"):setText(string.format("%s %s", tr(p_houseInfo.price / 100), tr("dollars")))

	if p_houseInfo.paidUntil then
		local date = gameutil.getFormatedDateByTime(p_houseInfo.paidUntil)

		rentDueValue:setText(date.stringDate)
	end

	e_houseInfoPanel:enable()
end

function _setupHouseButtons()
	local isOwner = p_houseInfo.isOwner
	local canViewHouseLogs = p_houseInfo.canViewHouseLogs
	local isInsideHouse = p_houseInfo.isInsideHouse

	e_houseButtonsPanel:rchild("sellHouseButton"):setVisible(isOwner)
	e_houseButtonsPanel:rchild("removeInviteButton"):setVisible(not isOwner)
	e_houseButtonsPanel:rchild("leaveHouseButton"):setEnabled(isOwner)
	e_houseButtonsPanel:rchild("openItemLogsButton"):setEnabled(isOwner or canViewHouseLogs)
	e_houseButtonsPanel:rchild("openInviteLogsButton"):setEnabled(isOwner or canViewHouseLogs)

	local teleportButton = e_houseButtonsPanel:rchild("teleportPlayer")

	teleportButton:setChanged(not isInsideHouse)

	teleportButton.owner = p_houseInfo.owner
	teleportButton.isOwner = isOwner

	local housePos = p_houseInfo.housePos

	e_houseButtonsPanel:rchild("housePosition").copyPos = string.format("%s, %s, %s", housePos.x, housePos.y, housePos.z)

	e_houseButtonsPanel:enable()
	e_houseButtonsPanel:recursiveForwardTransitions()
end

function _setupHouseContent()
	p_changeAccessWindow.houseInfo = p_houseInfo

	if p_houseInfo.accessLists then
		p_houseInfo.accessByIdMapping = {}

		for access in ivalues(p_houseInfo.accessLists) do
			local accessId = access.id

			if not FixedAccessTypeConfig[accessId] then
				p_houseInfo.accessByIdMapping[accessId] = access
			end
		end
	end

	_setupAccessList()
	_setupInviteList()
	e_houseContentPanel:enable()
end

function _setupAccessList()
	local accessLevel = p_houseInfo.accessLevel
	local isOwner = p_houseInfo.isOwner
	local content = e_houseContentPanel:rchild("accessContent")

	content:destroyChildren()

	if isOwner then
		local widget = e_styler:createWidget("TableActionButton", content)

		widget:check()
	end

	if p_houseInfo.accessLists then
		content:clearText()

		for access in ivalues(p_houseInfo.accessLists) do
			if not FixedAccessTypeConfig[access.id] then
				local widget = e_styler:createWidget("AccessTableRow", content)

				widget:rchild("name"):setText(access.name)
				widget:setChecked(isOwner)

				widget.accessInfo = access
				widget.houseInfo = p_houseInfo
			end
		end
	else
		content:setText(tr("No access to see"))
	end
end

function _setupInviteList()
	local accessLevel = p_houseInfo.accessLevel
	local isOwner = p_houseInfo.isOwner
	local content = e_houseContentPanel:rchild("invitesContent")

	content:destroyChildren()

	if isOwner then
		local widget = e_styler:createWidget("TableActionButton", content)

		widget.order = -1
	end

	if p_houseInfo.playersAccess then
		content:clearText()

		for invite in ivalues(p_houseInfo.playersAccess) do
			local widget = e_styler:createWidget("InvitesTableRow", content)
			local fixedAccessTypeConfig = FixedAccessTypeConfig[invite.access]

			widget:rchild("name"):setText(invite.name)
			widget:rchild("access"):setText(fixedAccessTypeConfig and fixedAccessTypeConfig.name or invite.accessName)

			local acceptedInvite = invite.access ~= FixedAccessType.Migrated and invite.access ~= FixedAccessType.Pending

			widget:setChanged(invite.access == FixedAccessType.Migrated)
			widget:setChecked(acceptedInvite)

			widget.invite = invite
			widget.houseId = p_houseInfo.id
			widget.order = fixedAccessTypeConfig and fixedAccessTypeConfig.order or 0
		end

		content:sort(SortOrder.Ascending, function(a, b)
			return a.order < b.order
		end)
	else
		content:setText(tr("No access to see"))
	end
end

function requestHouseInfo(id)
	g_game.sendExtended(opCode, {
		action = "houseInfo",
		houseId = id
	})
end

function editAccess(accessWidget)
	local accessInfo = accessWidget.accessInfo
	local houseInfo = accessWidget.houseInfo

	p_changeAccessWindow:raiseActivate()
	p_changeAccessWindow:uncheck()
	p_changeAccessWindow:rchild("name"):setText(accessInfo.name)

	p_changeAccessWindow.houseInfo = houseInfo
	p_changeAccessWindow.accessInfo = accessInfo

	local doorsContent = p_changeAccessWindow:rchild("doorsContent")

	doorsContent:destroyChildren()

	local permissionsMapping = {}

	for permission in ivalues(accessInfo.permissions:explode("\n")) do
		if permission:trim() ~= "" then
			permissionsMapping[tonumber(permission)] = true
		end
	end

	p_changeAccessWindow:rchild("viewLogsPermission"):setChecked(permissionsMapping[FixedPermissionsType.ViewLogsPermission])

	for door in ivalues(houseInfo.doors) do
		local widget = e_styler:createWidget("DoorWidget", doorsContent)
		local id = door.id

		widget:rchild("name"):setText(tr("Door %s", id))
		widget:setId(id)
		widget:setChecked(permissionsMapping[id])

		local pos = door.pos

		widget.copyPos = string.format("%s, %s, %s", pos.x, pos.y, pos.z)
		widget.doorId = id
	end

	doorsContent:sort(SortOrder.Ascending, function(a, b)
		return a.doorId < b.doorId
	end)
end

function newAccess()
	p_changeAccessWindow:check()
	p_changeAccessWindow:raiseActivate()
	p_changeAccessWindow:rchild("name"):clearText()

	local doorsContent = p_changeAccessWindow:rchild("doorsContent")

	doorsContent:destroyChildren()
	p_changeAccessWindow:rchild("viewLogsPermission"):uncheck()

	for door in ivalues(p_changeAccessWindow.houseInfo.doors) do
		local widget = e_styler:createWidget("DoorWidget", doorsContent)

		widget:rchild("name"):setText(tr("Door %s", door.id))
		widget:setId(door.id)

		widget.doorId = door.id

		local pos = door.pos

		widget.copyPos = string.format("%s, %s, %s", pos.x, pos.y, pos.z)
	end

	doorsContent:sort(SortOrder.Ascending, function(a, b)
		return a.doorId < b.doorId
	end)
end

function removeAccess(accessWidget)
	local accessInfo = accessWidget.accessInfo
	local houseInfo = accessWidget.houseInfo

	local function yesCallback()
		g_game.sendExtended(opCode, {
			action = "removeAccess",
			houseId = houseInfo.id,
			listId = accessInfo.id
		})
		requestHouseInfo(houseInfo.id)
	end

	g_game.displayYesNoBox(tr("Are you sure you want to remove access %s? Remember, to remove an access, you cannot have any house members with it.", accessInfo.name), yesCallback, nil, true)
end

function hideChangeAccess()
	p_changeAccessWindow:hide()
end

function confirmAccess()
	local name = p_changeAccessWindow:rchild("name"):getText()

	if name:trim() == "" then
		g_game.displayErrorBox(tr("You need to choose a name for the access."))

		return
	end

	local permissions = ""
	local doorsContent = p_changeAccessWindow:rchild("doorsContent")

	for door in ivalues(doorsContent:getChildren()) do
		if door:isChecked() then
			permissions = string.format("%s%s\n", permissions, door:getId())
		end
	end

	if p_changeAccessWindow:rchild("viewLogsPermission"):isChecked() then
		permissions = string.format("%s%s\n", permissions, FixedPermissionsType.ViewLogsPermission)
	end

	local houseId = p_changeAccessWindow.houseInfo.id
	local data = {
		houseId = houseId,
		listName = name,
		listPermissions = permissions
	}

	if p_changeAccessWindow:isChecked() then
		data.action = "createAccess"
	else
		data.action = "updateAccess"
		data.listId = p_changeAccessWindow.accessInfo.id
	end

	g_game.sendExtended(opCode, data)
	requestHouseInfo(houseId)
	hideChangeAccess()
end

function editPlayerAccess(inviteWidget)
	if p_editPlayerAccessBox and not p_editPlayerAccessBox:isDestroyed() then
		e_guarder:release(p_editPlayerAccessBox)
	end

	local playerName = inviteWidget.invite.name

	p_editPlayerAccessBox = e_styler:createRootWidget("InputBox")

	p_editPlayerAccessBox:setCallbacks(confirmPlayerAccess)
	p_editPlayerAccessBox:setText(tr("Edit player access"))

	local options = {
		{
			FixedAccessTypeConfig[FixedAccessType.Guest].name,
			{
				id = FixedAccessType.Guest,
				playerName = playerName,
				houseId = p_houseInfo.id
			}
		}
	}
	local accessByIdMapping = p_houseInfo.accessByIdMapping
	local currentAccessName

	for access in ivalues(p_houseInfo.accessLists) do
		if accessByIdMapping and accessByIdMapping[access.id] then
			table.insert(options, {
				access.name,
				{
					id = access.id,
					playerName = playerName,
					houseId = p_houseInfo.id
				}
			})

			if access.id == inviteWidget.invite.access then
				currentAccessName = access.name
			end
		end
	end

	local comboBox = p_editPlayerAccessBox:addComboBox(tr("Access"), options)

	comboBox:setCurrentOption(currentAccessName)
	p_editPlayerAccessBox:display()
	e_guarder:acquire(p_editPlayerAccessBox)
end

function confirmPlayerAccess(data)
	local internalData = data.data
	local houseId = internalData.houseId

	g_game.sendExtended(opCode, {
		action = "changeAccess",
		houseId = houseId,
		listId = internalData.id,
		playerName = internalData.playerName
	})
	requestHouseInfo(internalData.houseId)
end

function newInvite(name)
	if p_newInviteInputBox and not p_newInviteInputBox:isDestroyed() then
		e_guarder:release(p_newInviteInputBox)
	end

	p_newInviteInputBox = e_styler:createRootWidget("NewInvite")
	p_newInviteInputBox.houseId = p_houseInfo.id

	if name then
		p_newInviteInputBox:rchild("name"):setText(name)
	end

	e_guarder:acquire(p_newInviteInputBox)
end

function closeNewInvite()
	if p_newInviteInputBox and not p_newInviteInputBox:isDestroyed() then
		e_guarder:release(p_newInviteInputBox)
	end
end

function confirmInvite()
	local houseId = p_houseInfo and p_houseInfo.id

	if not houseId or p_newInviteInputBox.houseId ~= houseId then
		closeNewInvite()

		return
	end

	local playerName = p_newInviteInputBox:rchild("name"):getText()

	g_game.sendExtended(opCode, {
		action = "invitePlayer",
		houseId = houseId,
		playerName = playerName
	})
	requestHouseInfo(houseId)
	closeNewInvite()
end

function removeInvite(inviteWidget)
	local playerName = inviteWidget.invite.name
	local houseId = inviteWidget.houseId

	local function yesCallback()
		g_game.sendExtended(opCode, {
			action = "removeInvite",
			houseId = houseId,
			playerName = playerName
		})
		requestHouseInfo(houseId)
	end

	g_game.displayYesNoBox(tr("Are you sure you want to remove the invite from %s?", playerName), yesCallback, nil, true)
end

function copyPosition(self)
	if not self.copyPos then
		return
	end

	g_window.setClipboardText(self.copyPos)
end

function kickPlayer(inviteWidget)
	local playerName = inviteWidget.invite.name
	local houseId = inviteWidget.houseId

	local function yesCallback()
		g_game.sendExtended(opCode, {
			action = "kickPlayer",
			playerName = playerName
		})
		requestHouseInfo(houseId)
	end

	g_game.displayYesNoBox(tr("Are you sure you want to kick %s out of the house? Remember, this action will not remove his invite from the house.", playerName), yesCallback, nil, true)
end

function teleportPlayer(self)
	if self:isChanged() then
		local function yesCb()
			g_game.talk(string.format("h \"house,%s", self.owner))
		end

		local msg = tr("Are you sure you want to teleport to %s's house?", self.owner)

		if self.isOwner then
			msg = tr("Are you sure you want to teleport to your house?")
		end

		g_game.displayYesNoBox(msg, yesCb, nil, true)
	else
		g_game.sendExtended(opCode, {
			action = "selfKick"
		})
	end
end

function showPositionOnMap(self)
	_clearMinimap()

	if not self.copyPos then
		return
	end

	local poses = {}

	for part in string.gmatch(self.copyPos, "[^;]+") do
		local x, y, z = part:match("%s*(%d+)%s*,%s*(%d+)%s*,%s*(%d+)%s*")

		if x and y and z then
			table.insert(poses, {
				x = tonumber(x),
				y = tonumber(y),
				z = tonumber(z)
			})
		end
	end

	local minimap = modules.game_minimap.getMinimapWidget()
	local firstWidget

	for pos in ivalues(poses) do
		local widget = e_styler:createWidget("LocationMark")
		local cameraPos = minimap:getCameraPosition()

		widget.sourcePos = _.clone(pos)
		pos.z = cameraPos.z

		minimap:addAlternativeWidget(widget, pos, -10)
		_updateMinimapWidget(minimap, widget, cameraPos)
		_.push(p_minimapIcons, widget)

		firstWidget = firstWidget or widget
	end

	if not firstWidget then
		return
	end

	modules.game_minimap.showFullMap()
	e_guarder:scheduleEvent(function()
		minimap:moveToPosition(firstWidget.sourcePos)
	end, 100)
end

function _onCameraFloorChange(minimap, cameraPos)
	if table.empty(p_minimapIcons) then
		return
	end

	for widget in ivalues(p_minimapIcons) do
		_updateMinimapWidget(minimap, widget, cameraPos)
	end
end

function _updateMinimapWidget(minimap, widget, cameraPos)
	local pos = widget.sourcePos
	local floorDistance = pos.z - cameraPos.z

	if floorDistance == 0 then
		widget:check()
		widget:setOpacity(1)
	else
		widget:uncheck()
		widget:setChanged(floorDistance > 0)

		floorDistance = math.abs(floorDistance)

		widget:setOpacity(math.clamp(0.55 - floorDistance * 0.05, 0.25, 0.5))
	end

	minimap:centerInPosition(widget, {
		x = pos.x,
		y = pos.y,
		z = cameraPos.z
	})
end

function _clearMinimap()
	local minimap = modules.game_minimap.getMinimapWidget()

	for i, widget in ipairs(p_minimapIcons) do
		if not widget:isDestroyed() then
			widget.pos = {
				z = -1,
				y = -1,
				x = -1
			}

			minimap:removeAlternativeWidget(widget.pos)
		end
	end

	p_minimapIcons = {}
end

function getTopMenuButton()
	return modules.game_topmenu.getButton("houseButton")
end
