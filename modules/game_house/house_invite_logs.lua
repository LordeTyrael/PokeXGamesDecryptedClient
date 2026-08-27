-- chunkname: @/assets/modules/game_house/house_invite_logs.klua

local _setupLogsContent, _populatePage, _setupLogRow, p_inviteLogsWindow, p_inviteLogsContainer, p_inviteLogs, p_accessLogs
local p_accessLogsLoaded = false
local p_inviteLogsLoaded = false
local p_currentPage = 1

function initHouseInviteLogs()
	p_inviteLogsWindow = e_styler:createWidget("HouseInviteLogsWindow", g_gameRootPanel)
	p_inviteLogsContainer = p_inviteLogsWindow:rchild("inviteLogsContainer")

	e_guarder:acquire(p_inviteLogsWindow)
end

function showInviteLogsWindow()
	closeHouseWindow(true)
	p_inviteLogsWindow:raiseActivate()
	requestHouseInviteLogs()
end

function closeInviteLogsWindow()
	p_inviteLogsWindow:hide()

	p_inviteLogs = nil
	p_accessLogs = nil

	closeHouseFilters()
	getTopMenuButton():off()
end

function requestHouseInviteLogs()
	p_inviteLogsContainer:destroyChildren()

	p_accessLogsLoaded = false
	p_inviteLogsLoaded = false

	local houseInfo = getHouseInfo()

	if not houseInfo then
		return
	end

	p_inviteLogsContainer:setText(tr("Loading logs..."))
	g_game.sendExtended(opCode, {
		action = "houseInviteLogs",
		houseId = houseInfo.id
	})
	g_game.sendExtended(opCode, {
		action = "houseAccessLogs",
		houseId = houseInfo.id
	})
end

function setupHouseInviteLogs(logs, first, last)
	p_inviteLogs = _.append(first and {} or p_inviteLogs or {}, logs)

	if not last then
		return
	end

	p_inviteLogsLoaded = true

	if p_accessLogsLoaded then
		_setupLogsContent()
	end
end

function setupHouseAccessLogs(logs, first, last)
	p_accessLogs = _.append(first and {} or p_accessLogs or {}, logs)

	if not last then
		return
	end

	p_accessLogsLoaded = true

	if p_inviteLogsLoaded then
		_setupLogsContent()
	end
end

function _setupLogsContent()
	local logs = _.append(p_inviteLogs or {}, p_accessLogs or {})

	table.bubblesort(logs, function(a, b)
		return a.date < b.date
	end)

	p_inviteLogsContainer.logs = logs
	p_inviteLogsContainer.populatePage = _populatePage

	p_inviteLogsContainer:clearText()

	p_currentPage = 1

	_populatePage()
end

function _populatePage(resetPage, logs)
	if resetPage then
		p_currentPage = 1
	end

	logs = logs or getFilteredLogs(p_inviteLogsContainer)

	local totalPages = math.ceil(#logs / HouseActionsPerPage)
	local startIndex = (p_currentPage - 1) * HouseActionsPerPage + 1
	local endIndex = math.min(p_currentPage * HouseActionsPerPage, #logs)

	p_inviteLogsContainer:destroyChildren()

	for i = startIndex, endIndex do
		local data = logs[i]

		if data then
			local widget = e_styler:createWidget("InviteLogsTableRow", p_inviteLogsContainer)

			_setupLogRow(data, widget)
		end
	end

	e_pageNavInviteLogsPanel:child("firstPage"):setEnabled(p_currentPage > 1)
	e_pageNavInviteLogsPanel:child("prevPage"):setEnabled(p_currentPage > 1)
	e_pageNavInviteLogsPanel:child("nextPage"):setEnabled(totalPages > 1 and totalPages > p_currentPage)
	e_pageNavInviteLogsPanel:child("lastPage"):setEnabled(totalPages > 1 and totalPages > p_currentPage)

	local pageText = e_pageNavInviteLogsPanel:child("page")

	pageText:setText(string.format(pageText.baseText, p_currentPage, math.max(totalPages, 1)))
end

function _onChangeInviteLogsPage(changeTo)
	local logs = getFilteredLogs(p_inviteLogsContainer)
	local totalPages = math.ceil(#logs / HouseActionsPerPage)

	if changeTo == "first" then
		p_currentPage = 1
	elseif changeTo == "last" then
		p_currentPage = math.ceil(#logs / HouseActionsPerPage)
	elseif changeTo == "prev" then
		p_currentPage = p_currentPage - 1
	elseif changeTo == "next" then
		p_currentPage = p_currentPage + 1
	end

	_populatePage(nil, logs)
end

function _setupLogRow(data, widget)
	widget:rchild("name"):setText(data.player)
	widget:rchild("date"):setText(os.date("%H:%M:%S %d/%m/%Y", data.date))

	local action = data.action

	if not HouseActionsConfig[action] then
		action = HouseActions.Unknown
	end

	local texts = HouseActionsConfig[action].texts
	local actionWidget = widget:rchild("action")

	widget.data = data

	if action == HouseActions.Unknown then
		actionWidget:setHTML(string.format(texts.action, data.action))
		widget:rchild("toggle"):hide()
	elseif action == HouseActions.ChangeInviteAccess then
		actionWidget:setHTML(string.format(texts.action, data.playerInvited))
	elseif action == HouseActions.CreateAccess then
		actionWidget:setHTML(string.format(texts.action, data.newName))
	elseif action == HouseActions.EditAccess then
		actionWidget:setHTML(string.format(texts.action, data.previousName))
	elseif action == HouseActions.RemoveAccess then
		actionWidget:setHTML(string.format(texts.action, data.previousName))
	elseif action == HouseActions.RevokeInvite then
		if data.playerInvited:lower() == data.player:lower() then
			actionWidget:setHTML(string.format(texts.revokeOwnInvite, data.playerInvited))
		else
			actionWidget:setHTML(string.format(texts.action, data.playerInvited))
		end

		widget:rchild("toggle"):hide()
	else
		actionWidget:setHTML(string.format(texts.action, data.playerInvited))
		widget:rchild("toggle"):hide()
	end
end

function toggleInviteLogsInfo(widget)
	local houseInfo = getHouseInfo()

	if not houseInfo then
		return
	end

	widget:setChecked(not widget:isChecked())

	if widget.alreadySetup then
		return
	end

	local data = widget.data
	local action = data.action
	local texts = HouseActionsConfig[action].texts
	local infoContent = widget:rchild("info")

	widget.alreadySetup = true

	if action == HouseActions.ChangeInviteAccess then
		local infoWidget = e_styler:createWidget("InviteLogsInfo", infoContent)

		infoWidget:rchild("action"):setHTML(string.format(texts.change, data.previousListName, data.newListName))
	elseif action == HouseActions.CreateAccess then
		if data.permissionsChanged then
			for change in ivalues(data.permissionsChanged) do
				local infoWidget = e_styler:createWidget("InviteLogsInfo", infoContent)

				if change.permission == FixedPermissionsType.ViewLogsPermission then
					infoWidget:rchild("action"):setHTML(string.format(texts.addPermission, string.format("%s", tr("View Logs"))))
				else
					infoWidget:rchild("action"):setHTML(string.format(texts.addPermission, string.format("%s %s", tr("Door"), change.permission)))
				end
			end
		end
	elseif action == HouseActions.EditAccess then
		if data.newName ~= data.previousName then
			local infoWidget = e_styler:createWidget("InviteLogsInfo", infoContent)

			infoWidget:rchild("action"):setHTML(string.format(texts.changeName, data.previousName, data.newName))
		end

		if data.permissionsChanged then
			for change in ivalues(data.permissionsChanged) do
				local infoWidget = e_styler:createWidget("InviteLogsInfo", infoContent)
				local message = change.removed and texts.removePermission or texts.addPermission

				if change.permission == FixedPermissionsType.ViewLogsPermission then
					infoWidget:rchild("action"):setHTML(string.format(message, string.format("%s", tr("View Logs"))))
				else
					infoWidget:rchild("action"):setHTML(string.format(message, string.format("%s %s", tr("Door"), change.permission)))
				end

				infoWidget:rchild("icon"):setChecked(change.removed)
			end
		end
	elseif action == HouseActions.RemoveAccess and data.permissionsChanged then
		for change in ivalues(data.permissionsChanged) do
			local infoWidget = e_styler:createWidget("InviteLogsInfo", infoContent)

			if change.permission == FixedPermissionsType.ViewLogsPermission then
				infoWidget:rchild("action"):setHTML(string.format(texts.removePermission, string.format("%s", tr("View Logs"))))
			else
				infoWidget:rchild("action"):setHTML(string.format(texts.removePermission, string.format("%s %s", tr("Door"), change.permission)))
			end

			infoWidget:rchild("icon"):setChecked(true)
		end
	end
end
