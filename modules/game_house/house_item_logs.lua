-- chunkname: @/assets/modules/game_house/house_item_logs.klua

local _setupHouseItemLogs, _setupLogRow, _populatePage, _setupItemDescription, _requestLogItems, _setupLogItems, p_itemLogsWindow, p_itemLogsContainer, p_actionLogByIndex
local p_currentPage = 1

function initHouseItemLogs()
	p_itemLogsWindow = e_styler:createWidget("HouseItemLogsWindow", g_gameRootPanel)
	p_itemLogsContainer = p_itemLogsWindow:rchild("itemLogsContainer")

	e_guarder:acquire(p_itemLogsWindow)
end

function showItemLogsWindow()
	closeHouseWindow(true)
	p_itemLogsWindow:raiseActivate()
	requestHouseItemLogs()
end

function closeItemLogsWindow()
	p_itemLogsWindow:hide()

	p_itemLogsContainer.logs = nil
	p_actionLogByIndex = nil

	closeHouseFilters()
	getTopMenuButton():off()
end

function requestHouseItemLogs()
	p_itemLogsContainer:destroyChildren()

	local houseInfo = getHouseInfo()

	if not houseInfo then
		return
	end

	p_itemLogsContainer:setText(tr("Loading logs..."))
	g_game.sendExtended(opCode, {
		action = "houseActionLogs",
		houseId = houseInfo.id
	})
end

function parseActionLogs(logs, first, last)
	if first then
		p_actionLogByIndex = {}
		p_itemLogsContainer.logs = {}
	end

	for _, log in ipairs(logs) do
		p_actionLogByIndex[log.index] = log

		table.insert(p_itemLogsContainer.logs, log)
	end

	if last then
		_setupHouseItemLogs()
	end
end

function parseItemsByActionLog(items, houseId, logIndex, first, last)
	local houseInfo = getHouseInfo()
	local log = p_actionLogByIndex[logIndex]

	if not log or not houseInfo or houseInfo.id ~= houseId then
		return
	end

	if first then
		log.items = {}
	end

	for _, item in ipairs(items) do
		table.insert(log.items, item)
	end

	if last then
		local widget = p_itemLogsContainer:getChildById("log" .. logIndex)

		if widget then
			widget:rchild("info"):destroyChildren()
			_setupLogItems(widget)
		end
	end
end

function _setupHouseItemLogs()
	p_itemLogsContainer.logs = _.reverse(p_itemLogsContainer.logs)
	p_itemLogsContainer.populatePage = _populatePage

	p_itemLogsContainer:clearText()

	for _, log in ipairs(p_itemLogsContainer.logs) do
		log.searchText = log.name:utf8lower()
	end

	p_currentPage = 1

	_populatePage()
end

function _populatePage(resetPage, logs)
	if resetPage then
		p_currentPage = 1
	end

	logs = logs or getFilteredLogs(p_itemLogsContainer)

	local totalPages = math.ceil(#logs / HouseActionsPerPage)
	local startIndex = (p_currentPage - 1) * HouseActionsPerPage + 1
	local endIndex = math.min(p_currentPage * HouseActionsPerPage, #logs)

	p_itemLogsContainer:destroyChildren()

	for i = startIndex, endIndex do
		local data = logs[i]

		if data then
			local widget = e_styler:createWidget("ItemLogsTableRow", p_itemLogsContainer)

			_setupLogRow(data, widget, i)
		end
	end

	e_pageNavItemLogsPanel:child("firstPage"):setEnabled(p_currentPage > 1)
	e_pageNavItemLogsPanel:child("prevPage"):setEnabled(p_currentPage > 1)
	e_pageNavItemLogsPanel:child("nextPage"):setEnabled(totalPages > 1 and totalPages > p_currentPage)
	e_pageNavItemLogsPanel:child("lastPage"):setEnabled(totalPages > 1 and totalPages > p_currentPage)

	local pageText = e_pageNavItemLogsPanel:child("page")

	pageText:setText(string.format(pageText.baseText, p_currentPage, math.max(totalPages, 1)))
end

function _onChangeItemLogsPage(changeTo)
	local logs = getFilteredLogs(p_itemLogsContainer)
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
	widget:setId("log" .. data.index)

	widget.data = data

	local action = data.action

	if not HouseActionsConfig[action] then
		action = HouseActions.Unknown
	end

	local actionConfig = HouseActionsConfig[action]
	local iconConfig = actionConfig.icon
	local iconWidget = widget:rchild("icon")

	iconWidget:setTooltip(string.format(iconConfig.tooltip, data.action))
	iconWidget:setIconSource(iconConfig.source)
	iconWidget:setIconColor(iconConfig.color)

	if iconConfig.rotation then
		iconWidget:setRotation(iconConfig.rotation)
	end

	local itemWidget = widget:rchild("item")
	local shouldShowToggle = data.item or data.items or data.hasItems
	local itemName = data.name

	if itemName == "vault" and data.item and data.item.count == 0 then
		itemName = string.format("%s (%s)", itemName, tr("Empty"))
		shouldShowToggle = false
	elseif data.itemId == MoneyItemId then
		itemName = tr("Money")
		data.count = MoneyItemCount

		itemWidget:setShowCount(false)
	end

	widget:rchild("toggle"):setVisible(shouldShowToggle)
	widget:rchild("itemName"):setText(itemName:ucnonspaces())
	itemWidget:setItemId(data.itemId)

	if data.count then
		if itemWidget:getItem():isStackable() then
			itemWidget:setItemCount(data.count)
		else
			itemWidget:setOwnCount(data.count)
		end
	end

	local posMsg, copyPos
	local fromPos = data.fromPos
	local toPos = data.toPos

	if fromPos.x ~= 0 and fromPos.y ~= 0 and fromPos.z ~= 0 then
		posMsg = string.format("%s, %s, %s", fromPos.x, fromPos.y, fromPos.z)
		copyPos = posMsg
	end

	if toPos.x ~= 0 and toPos.y ~= 0 and toPos.z ~= 0 then
		if posMsg then
			posMsg = string.format("%s\n%s, %s, %s", posMsg, toPos.x, toPos.y, toPos.z)
			copyPos = string.format("%s;%s, %s, %s", copyPos, toPos.x, toPos.y, toPos.z)

			widget:rchild("positionIcon"):show()
		else
			posMsg = string.format("%s, %s, %s", toPos.x, toPos.y, toPos.z)
			copyPos = posMsg
		end
	end

	widget:rchild("position"):setText(posMsg)

	widget.copyPos = copyPos
end

function toggleItemLogsInfo(parent)
	if not parent:rchild("toggle"):isVisible() then
		return
	end

	parent:setChecked(not parent:isChecked())

	if parent:isChecked() then
		_setupLogItems(parent)
	end
end

function _setupItemDescription(data, action, widget)
	local nameWidget = widget:rchild("itemName")

	if data.money then
		local formatedMoney = gameutil.formatPreciseMoney(data.money)

		if formatedMoney == "" then
			formatedMoney = tr("Empty")
		end

		nameWidget:setText(string.format("%s (%s)", nameWidget:getText(), formatedMoney))
	elseif action == HouseActions.ConsumeBed then
		nameWidget:setText(tr("The bed was used. Remaining uses: %d", data.description))
	elseif data.description and data.description ~= "" then
		nameWidget:setText(string.format("%s (%s)", nameWidget:getText(), data.description))
	end
end

function _requestLogItems(widget)
	local houseInfo = getHouseInfo()

	if not houseInfo or not widget:isChecked() then
		return
	end

	local data = widget.data
	local infoContent = widget:rchild("info")

	infoContent:destroyChildren()

	local holder = e_styler:createWidget("ItemLogsInfo", infoContent)

	holder:setText(string.format("%s%s", tr("Loading"), "..."))
	g_game.sendExtended(opCode, {
		action = "houseActionLogItems",
		houseId = houseInfo.id,
		logIndex = data.index
	})
end

function _setupLogItems(parent)
	local data = parent.data
	local items = data.items

	if not items then
		if data.item then
			items = {
				data.item
			}
		elseif data.hasItems then
			_requestLogItems(parent)

			return
		end
	end

	if parent.alreadySetup then
		return
	end

	local infoContent = parent:rchild("info")

	infoContent:setLayoutUpdatesEnabled(false)

	parent.alreadySetup = true

	for item in ivalues(items) do
		local widget = e_styler:createWidget("ItemLogsInfo", infoContent)
		local itemWidget = widget:rchild("item")
		local nameWidget = widget:rchild("itemName")

		itemWidget:setItemId(item.itemId)

		if item.pokeballId then
			nameWidget:setText(string.format("%s +%s", item.pokemonName:ucwords(), item.boostLevel))

			local helds = item.helds
			local extraItems = widget:rchild("extraItems")
			local pokeballItemId = tonumber(item.pokeballItemId)

			if pokeballItemId then
				local widget = e_styler:createWidget("ExtraItem", extraItems)

				widget:setItemId(pokeballItemId)
			end

			if helds and not table.empty(helds) then
				for held in ivalues(helds) do
					local heldWidget = e_styler:createWidget("ExtraItem", extraItems)

					heldWidget:setItemId(held)
				end
			end

			extraItems:setVisible(extraItems:hasChildren())
		elseif item.name == "cent" then
			itemWidget:setItemId(MoneyItemId)
			itemWidget:setItemCount(MoneyItemCount)
			itemWidget:setShowCount(false)
			nameWidget:setText(gameutil.formatPreciseMoney(item.count or 1))
		else
			nameWidget:setText(item.name:ucnonspaces())

			if itemWidget:getItem():isStackable() then
				itemWidget:setItemCount(item.count or 1)
			else
				itemWidget:setOwnCount(item.count or 1)
			end
		end

		_setupItemDescription(item, parent.data.action, widget)
	end

	infoContent:setLayoutUpdatesEnabled(true)
end
