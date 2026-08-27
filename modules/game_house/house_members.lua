-- chunkname: @/assets/modules/game_house/house_members.klua

local p_membersWindow, p_currentInviteType, p_inviteAccessPanel, _sendUpdatedListWith, _refreshInviteInformationAtMembersWindow, _kickPlayerFromHouse, _sellHouseToPlayer

function initMembersWindow()
	e_styler:import("house_members")

	p_membersWindow = e_styler:createWidget("MembersWindow", g_gameRootPanel)
	p_inviteAccessPanel = p_membersWindow:rchild("inviteAccessPanel")

	p_membersWindow:bindKeyPress("Down", function()
		p_inviteAccessPanel:focusNextChild(FocusReason.Keyboard)
	end)
	p_membersWindow:bindKeyPress("Up", function()
		p_inviteAccessPanel:focusPreviousChild(FocusReason.Keyboard)
	end)
	e_guarder:acquire(p_membersWindow)
end

function terminateMembersWindow()
	e_guarder:release(p_membersWindow)
end

function showMembersWindow()
	p_membersWindow:show()
	p_membersWindow:raise()
	p_membersWindow:focus()
end

function hideMembersWindow()
	p_membersWindow:hide()
end

function displayInfoBox(error)
	local p_errorBox = UIMessageBox.displayOkBox("MessageBox", "xf128", error)

	p_errorBox:setDestroyOnLoseFocus(true)
end

function removePlayerFromHouseListButton(index)
	local panel = p_membersWindow:recursiveGetChildById("inviteAccessPanel")
	local widget = index and panel:getChildByIndex(index) or panel:getFocusedChild()

	if not widget then
		return
	end

	local children = panel:getChildren()
	local informationTable = {}

	for _, child in pairs(children) do
		local childName = child:getText()

		if childName ~= widget:getText() then
			table.insert(informationTable, childName)
		end
	end

	g_game.sendExtended(opCode, {
		action = "updateList",
		byPass = true,
		type = p_currentInviteType,
		updatedList = informationTable
	})
end

function addPlayerToHouseListButton()
	local function okCallback(text)
		if text:len() <= 30 then
			_sendUpdatedListWith(text)
		else
			displayInfoBox(tr("You cannot add to your invitation list a character name that exceeds 30 characters."))
		end
	end

	local inputBox = UIInputBox.displayTextInputBox("InputBox", tr("Add player to list"), tr("Player name") .. "...", okCallback)

	inputBox:setDestroyOnLoseFocus(true)
	connect(inputBox, "onDestroy", function()
		e_guarder:remove(inputBox)
	end)
	e_guarder:acquire(inputBox)
end

function onReceiveInviteData(data, door)
	local panel = p_membersWindow:recursiveGetChildById("inviteAccessPanel")

	if door then
		p_currentInviteType = "door"
	end

	panel:destroyChildren()

	if data and #data > 0 then
		for dataIndex = 1, #data do
			if data[dataIndex] ~= "" then
				local invitePanel = e_styler:createWidget("InviteAccess", panel)

				invitePanel:setText(data[dataIndex])
			end
		end
	end

	showMembersWindow()
end

function openWindowToGivePermissions(windowName, inviteType)
	p_membersWindow:recursiveGetChildById("inviteAccessPanel"):destroyChildren()
	p_membersWindow:setText(windowName)

	p_currentInviteType = inviteType

	_refreshInviteInformationAtMembersWindow(p_currentInviteType)
	showMembersWindow()
end

function _refreshInviteInformationAtMembersWindow(type)
	g_game.sendExtended(opCode, {
		action = "refreshInviteAccessList",
		type = type
	})
end

function _sendUpdatedListWith(name)
	local panel = p_membersWindow:recursiveGetChildById("inviteAccessPanel")
	local children = panel:getChildren()
	local informationTable = {}

	for _, child in pairs(children) do
		local childName = child:getText()

		table.insert(informationTable, childName)
	end

	table.insert(informationTable, name)
	g_game.sendExtended(opCode, {
		action = "updateList",
		type = p_currentInviteType,
		updatedList = informationTable
	})
end

function refreshDoorAccessList()
	g_game.sendExtended(opCode, {
		action = "refreshDoorAccessList"
	})
	p_membersWindow:setText(tr("Give this door access to"))
end
