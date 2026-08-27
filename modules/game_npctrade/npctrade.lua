-- chunkname: @/assets/modules/game_npctrade/npctrade.klua

local p_lastSelectedItemId
local p_itemsPerPage = 50
local p_currentPage = 1

BUY = 1
SELL = 2
CURRENCY = "dollars"
CURRENCY_ID = 0
CURRENCY_DECIMAL = true
cancelNextRelease = nil
e_offersTable = nil
e_playerMoney = nil
e_headerTable = nil
e_radioTabs = nil
e_npcBuyTab = nil
e_npcSellTab = nil
e_tradeButton = nil
e_quickSellButton = nil
e_pageNumber = nil
e_npcFinishTradeWindow = nil
e_finishTradeItem = nil
e_quantityScroll = nil
e_totalPrice = nil
e_finishTradeButton = nil
e_npcQuickSellWindow = nil
e_quickSellItemList = nil
e_quickSellBlockedItemList = nil
e_priceMessage = nil
e_blockedMessage = nil
s_favorites = nil
s_quickSellBlockedItemList = nil

function init()
	tradeItems = {}
	tradeItems[BUY] = {}
	tradeItems[SELL] = {}
	e_styler = g_styler:fork("npctrade")

	e_styler:import("finishtrade")
	e_styler:import("quicksell")

	e_npcTradeWindow = e_styler:createWidget("NpcTradeWindow", g_gameRootPanel)
	e_npcFinishTradeWindow = e_styler:createWidget("NpcFinishTradeWindow", g_gameRootPanel)
	e_npcQuickSellWindow = e_styler:createWidget("QuickSellWindow", g_gameRootPanel)
	e_radioTabs = UIRadioGroup.create()
	e_guarder = guarder.new(e_npcTradeWindow, e_npcFinishTradeWindow, e_npcQuickSellWindow, e_radioTabs)

	e_guarder:connect(g_game, "onGameEnd", hide)
	e_guarder:connect(g_game, "onOpenNpcTrade", onOpenNpcTrade)
	e_guarder:connect(g_game, "onCloseNpcTrade", onCloseNpcTrade)
	e_guarder:connect(g_game, "onPlayerGoods", onPlayerGoods)

	s_favorites = g_settings.getTable("npc-trade-favorites") or {}
	s_quickSellBlockedItemList = {}

	local savedList = g_settings.getTable("npc-trade-quick-sell-block") or {}

	for key, v in pairs(savedList) do
		s_quickSellBlockedItemList[tonumber(key)] = true
	end

	e_finishTradeItem = e_npcFinishTradeWindow:getChildById("item")
	e_quantityScroll = e_npcFinishTradeWindow:getChildById("count")
	e_totalPrice = e_npcFinishTradeWindow:getChildById("price")
	e_finishTradeButton = e_npcFinishTradeWindow:getChildById("tradeButton")
	e_quickSellItemList = e_npcQuickSellWindow:getChildById("itemList")
	e_quickSellBlockedItemList = e_npcQuickSellWindow:getChildById("blockedItemList")
	e_priceMessage = e_npcQuickSellWindow:getChildById("priceMessage")
	e_blockedMessage = e_npcQuickSellWindow:getChildById("blockedMessage")
	e_playerMoney = e_npcTradeWindow:recursiveGetChildById("playerMoney")
	e_currencyItem = e_npcTradeWindow:recursiveGetChildById("currencyItem")
	e_npcBuyTab = e_npcTradeWindow:recursiveGetChildById("npcBuyTab")
	e_npcSellTab = e_npcTradeWindow:recursiveGetChildById("npcSellTab")
	e_tradeButton = e_npcTradeWindow:recursiveGetChildById("tradeButton")
	e_quickSellButton = e_npcTradeWindow:recursiveGetChildById("quickSellButton")
	e_offersTable = e_npcTradeWindow:recursiveGetChildById("offersTable")

	e_offersTable:setStyler(e_styler)

	e_pageNumber = e_npcTradeWindow:recursiveGetChildById("pageNavPanel")

	local function onClickHeader(self)
		resort()
	end

	e_buyHeader = {
		{
			name = "item",
			width = "110sp",
			text = "Item",
			onClick = onClickHeader
		},
		{
			name = "name",
			width = "308sp",
			text = tr("Name"),
			onClick = onClickHeader
		},
		{
			name = "price",
			width = "250sp",
			text = tr("Unit Price"),
			onClick = onClickHeader
		}
	}
	e_sellHeader = {
		{
			name = "item",
			width = "100sp",
			text = "Item",
			onClick = onClickHeader
		},
		{
			name = "name",
			width = "207sp",
			text = tr("Name"),
			onClick = onClickHeader
		},
		{
			name = "quantity",
			width = "120sp",
			text = tr("Quantity"),
			onClick = onClickHeader
		},
		{
			name = "price",
			width = "120sp",
			text = tr("Unit Price"),
			onClick = onClickHeader
		},
		{
			name = "totalprice",
			width = "120sp",
			text = tr("Total Price"),
			onClick = onClickHeader
		}
	}

	e_guarder:addEvent(function()
		e_headerTable = e_offersTable:addHeader(e_buyHeader)

		e_offersTable:toggleHeaderSorting(false)
	end)
	e_radioTabs:addWidget(e_npcBuyTab)
	e_radioTabs:addWidget(e_npcSellTab)
	e_radioTabs:selectWidget(e_npcBuyTab)
	e_guarder:connect(e_radioTabs, "onSelectionChange", onTradeTypeChange)
	e_guarder:connect(e_offersTable, "onSelectionChange", onItemSelectionChange)
	e_npcTradeWindow:bindKeyPress("Up", function()
		e_offersTable:getTableData():focusPreviousChild(FocusReason.Keyboard)

		return true
	end)
	e_npcTradeWindow:bindKeyPress("Down", function()
		e_offersTable:getTableData():focusNextChild(FocusReason.Keyboard)

		return true
	end)
	e_npcTradeWindow:bindKeyDown("Ctrl+Tab", function()
		e_radioTabs:selectNextWidget()

		return true
	end)
	e_npcTradeWindow:bindKeyPress("Tab", function()
		if not e_searchText:isFocused() then
			e_searchText:focus()
		else
			e_searchText:unfocus()
		end
	end)
end

function terminate()
	e_guarder:destroy()
	g_settings.set("npc-trade-quick-sell-block", s_quickSellBlockedItemList)
end

function display(keepTab)
	if not keepTab then
		e_npcFinishTradeWindow:hide()
		e_radioTabs:selectWidget(not table.empty(tradeItems[BUY]) and e_npcBuyTab or e_npcSellTab)

		p_lastSelectedItemId = nil

		sortOffersTable(true)
		changePage("first", true)
	end

	updateQuickSellButton()
	e_npcTradeWindow:show()
	e_npcTradeWindow:raise()
	e_npcTradeWindow:focus()
end

function displayFinishTradeWindow()
	e_npcFinishTradeWindow:show()
	e_npcFinishTradeWindow:raise()
	e_npcFinishTradeWindow:focus()
end

function displayQuickSellWindow()
	e_npcQuickSellWindow:show()
	e_npcQuickSellWindow:raise()
	e_npcQuickSellWindow:focus()
end

function hide(keepSearch)
	if not keepSearch then
		e_searchText:unfocus()
		e_searchText:clearText()
	end

	e_npcTradeWindow:hide()
	e_npcFinishTradeWindow:hide()
	e_npcQuickSellWindow:hide()
	emit(modules.game_npctrade, "onHide")
end

function backToTradeWindow(self)
	if self then
		self:hide()
	else
		hide(true)
	end

	display(true)
end

function closeNpcTrade()
	g_game.closeNpcTrade()
	hide()
end

function sortOffersTable(focusFirst)
	resort()
	e_guarder:readdEvent("sortFocusFirst", function()
		if focusFirst then
			local firstRow = e_offersTable.rows[1]

			if firstRow and firstRow:isEnabled() then
				firstRow:focus()
			end

			local tableData = e_offersTable:getTableData()

			if tableData then
				tableData.verticalScrollBar:reset()
			end
		end
	end)
end

function formatCurrency(cents)
	if not CURRENCY_DECIMAL then
		return cents
	end

	local dollars = string.format("%.02f", cents / 100)
	local i, j, minus, int, fraction = dollars:find("([-]?)(%d+)([.]?%d*)")

	int = int:reverse():gsub("(%d%d%d)", "%1,")

	return minus .. int:reverse():gsub("^,", "") .. fraction
end

function getCurrentTradeType()
	if e_tradeButton:getText() == tr("Buy") then
		return BUY
	else
		return SELL
	end
end

function getTradeItemData(id, tradeType)
	if table.empty(tradeItems[tradeType]) then
		return false
	end

	if tradeType then
		for key, item in pairs(tradeItems[tradeType]) do
			if item.ptr and item.ptr:getId() == id then
				return item
			end
		end
	else
		for _, items in pairs(tradeItems) do
			for key, item in pairs(items) do
				if item.ptr and item.ptr:getId() == id then
					return item
				end
			end
		end
	end

	return false
end

function getMaxAmount(item)
	if getCurrentTradeType() == SELL then
		return 10000
	end

	local maxTransactionPrice = 100000000
	local maxCount = 1000

	if item and maxTransactionPrice > item.price and maxCount * item.price > 2 * maxTransactionPrice then
		maxCount = math.floor(maxTransactionPrice / item.price)
	end

	return math.clamp(maxCount, 1, 1000)
end

function getSellQuantity(item)
	if not item or not g_localPlayer.items or not g_localPlayer.items[item:getId()] then
		return 0
	end

	return g_localPlayer.items[item:getId()]
end

function canTradeItem(item)
	if getCurrentTradeType() == BUY then
		return g_localPlayer.money >= item.price
	else
		return getSellQuantity(item.ptr) > 0
	end
end

function updateQuickSellButton()
	local hasItem = false

	for key, amount in pairs(g_localPlayer.items) do
		local data = getTradeItemData(key, SELL)

		if data then
			amount = getSellQuantity(data.ptr)

			if amount > 0 then
				hasItem = true

				break
			end
		end
	end

	e_quickSellButton:setEnabled(hasItem)
end

function updateQuickSellMessage()
	if CURRENCY == "dollars" then
		e_priceMessage:setText(tr("Are you sure you want to sell all those items for %s dollars?", formatCurrency(g_localPlayer.quickSellTotalPrice)))
	else
		e_priceMessage:setText(tr("Are you sure you want to sell all those items for %s %s?", formatCurrency(g_localPlayer.quickSellTotalPrice), CURRENCY))
	end
end

function updateOffersTable(skipSort, keepHeader)
	e_offersTable:clearData()

	if not keepHeader then
		e_offersTable:removeHeader()

		local currentTradeType = getCurrentTradeType()

		if currentTradeType == BUY then
			e_headerTable = e_offersTable:addHeader(e_buyHeader)

			e_headerTable:getChildByIndex(1):setTextPaddingLeft(dpunittopixels("40sp"))
			e_offersTable:setSorting(3, TABLE_SORTING_ASC)
		else
			e_headerTable = e_offersTable:addHeader(e_sellHeader)

			e_offersTable:setSorting(3, TABLE_SORTING_DESC)
		end

		_sortItems()
	elseif not skipSort then
		_sortItems()
	end

	e_guarder:release("refreshSortEvent")
	e_guarder:release("searchTextChange")

	local items = p_filteredItems

	items = items or _getCurrentItems()

	local first = (p_currentPage - 1) * p_itemsPerPage + 1
	local last = first + p_itemsPerPage - 1

	for i = first, last do
		local item = items[i]

		if not item then
			break
		end

		_fillRow(i, item)
	end

	if p_lastSelectedItemId then
		for row in ivalues(e_offersTable.rows) do
			if row.data.ptr:getId() == p_lastSelectedItemId then
				if row:isEnabled() then
					row:focus()
				end

				break
			end
		end
	end
end

function refreshOffersCount()
	e_guarder:rescheduleEvent("refreshSortEvent", function()
		resort()
	end, 200)
end

function resort()
	_sortItems()
	updateOffersTable(true, true)
end

function startFinishTrade()
	local selectedRow = e_offersTable:getSelectedRow()

	if not selectedRow then
		return false
	end

	local item = selectedRow:getChildByIndex(1).item
	local itemId = item.ptr:getId()
	local itemPtr = Item.create(itemId)

	if getCurrentTradeType() == BUY then
		local maxCount = math.floor(g_localPlayer.money / item.price)

		if item.maxAmount > 0 then
			maxCount = math.min(maxCount, item.maxAmount)
		end

		local finalCount = not itemPtr:isStackable() and 1 or math.max(0, math.min(getMaxAmount(item), maxCount))

		if finalCount == 1 then
			g_game.buyItem(itemPtr, finalCount, false, false)

			return true
		end

		e_quantityScroll:setMinimum(1)
		e_quantityScroll:setMaximum(finalCount)
	else
		local maximum = math.max(0, math.min(getMaxAmount(item), getSellQuantity(item.ptr)))

		if maximum == 1 then
			g_game.sellItem(itemPtr, 1, false)

			return true
		end

		e_quantityScroll:setMinimum(1)
		e_quantityScroll:setMaximum(maximum)
	end

	e_npcTradeWindow:hide()
	e_finishTradeItem:setItem(itemPtr)
	e_finishTradeButton:setText(e_radioTabs:getSelectedWidget():getText())

	local startValue = 1

	e_quantityScroll:setValue(startValue)
	e_quantityScroll:rchild("spinBox"):clearText()
	e_totalPrice:setText(tr("Total Price:") .. " " .. formatCurrency(item.price * startValue))
	displayFinishTradeWindow()

	return true
end

function finishTrade()
	if not e_finishTradeItem then
		return
	end

	e_quantityScroll:forwardTransitions()

	local itemPtr = e_finishTradeItem:getItem()
	local itemCount = e_finishTradeItem:getItemCount()
	local valueLabel = e_quantityScroll:child("valueLabel")

	if valueLabel then
		itemCount = tonumber(valueLabel:getText())
	end

	if getCurrentTradeType() == BUY then
		g_game.buyItem(itemPtr, itemCount, false, false)
	else
		g_game.sellItem(itemPtr, itemCount, false)
	end

	backToTradeWindow()
end

function isQuickSellBlocked(itemId)
	return s_quickSellBlockedItemList[itemId] or e_quickSellBlockedItems[itemId]
end

function startQuickSell()
	g_localPlayer.quickSellTotalPrice = 0

	e_quickSellItemList:destroyChildren()
	e_quickSellBlockedItemList:destroyChildren()

	local hasItem = false

	for itemid, itemdata in pairs(g_localPlayer.items) do
		local item = Item.create(itemid)
		local amount = getSellQuantity(item)

		if amount > 0 then
			local quickSellBlocked = isQuickSellBlocked(itemid)
			local quickSellCustomBlocked = s_quickSellBlockedItemList[itemid]
			local widget = e_styler:createWidget("SellItem", quickSellBlocked and e_quickSellBlockedItemList or e_quickSellItemList)
			local data = getTradeItemData(itemid, SELL)

			widget:setItemId(itemid)
			widget:setOwnCount(amount)
			widget:setVirtual(true)

			local tooltip = amount .. " " .. data.name .. "\n" .. formatCurrency(data.price * amount)

			if quickSellCustomBlocked then
				tooltip = string.format("%s\n%s", tooltip, tr("This item is pinned to your block list"))
			end

			widget:setTooltip(tooltip)
			widget:bindMouseUp(MouseButton.Left, toggleQuickSellItem)
			widget:bindMouseUp(MouseButton.Right, toggleFixedQuickSellItem)

			widget.data = data

			widget:setOn(quickSellBlocked)
			widget:setChecked(quickSellCustomBlocked)

			if not quickSellBlocked then
				g_localPlayer.quickSellTotalPrice = g_localPlayer.quickSellTotalPrice + data.price * amount
			end

			hasItem = true
		end
	end

	local quickSellVisible = e_quickSellItemList:hasChildren()

	e_quickSellItemList:setVisible(quickSellVisible)
	e_priceMessage:setVisible(quickSellVisible)

	local blockedVisible = e_quickSellBlockedItemList:hasChildren()

	e_quickSellBlockedItemList:setVisible(blockedVisible)
	e_blockedMessage:setVisible(blockedVisible)

	if hasItem then
		e_priceMessage:clearText()
		e_guarder:addEvent(function()
			updateQuickSellMessage()
		end)
		e_npcTradeWindow:hide()
		displayQuickSellWindow()
	end
end

function finishQuickSell()
	for _, widget in pairs(e_quickSellItemList:getChildren()) do
		local item = Item.create(widget:getItemId())
		local amount = widget:getOwnCount()

		g_game.sellItem(item, amount, true)
	end

	backToTradeWindow()
	emit(modules.game_npctrade, "onFinishQuickSell")
end

function toggleFavorite(self, favorite, item, name)
	if not g_account then
		return
	end

	local settingsHash = g_account:getSettingsHash()

	if not s_favorites[settingsHash] then
		s_favorites[settingsHash] = {}
	end

	self:setChecked(favorite)

	item.favorite = favorite

	if favorite and _.contains(s_favorites[settingsHash], name) then
		return
	end

	local func = favorite and _.push or _.pull

	func(s_favorites[settingsHash], name)
	g_settings.set("npc-trade-favorites", s_favorites)
	resort()

	local tableData = e_offersTable:getTableData()

	if tableData then
		tableData:ensureChildVisible(tableData:getFocusedChild())
	end
end

function isFavorited(name)
	if not g_account then
		return false
	end

	local settingsHash = g_account:getSettingsHash()

	if not s_favorites[settingsHash] then
		return false
	end

	return _.contains(s_favorites[settingsHash], name)
end

function onClickSort()
	resort()
end

function updateFilteredItems()
	p_filteredItems = nil

	local items = _getCurrentItems()
	local searchFilter = e_searchText:getText():utf8lower()

	if searchFilter ~= "" then
		p_filteredItems = {}

		for item in ivalues(items) do
			if string.find(item.name:utf8lower(), searchFilter, 1, true) ~= nil then
				table.insert(p_filteredItems, item)
			end
		end
	end

	e_guarder:rescheduleEvent("searchTextChange", function()
		changePage("first", true)
	end, 100)
end

function onItemQuantityChange(self, value)
	if not e_offersTable then
		return
	end

	local selectedRow = e_offersTable:getSelectedRow()

	if not selectedRow then
		return
	end

	e_finishTradeItem:setItemCount(value)

	local item = selectedRow:getChildByIndex(1).item
	local totalPrice = item.price * value

	e_totalPrice:setText(tr("Total Price:") .. " " .. formatCurrency(totalPrice))
end

function onTradeTypeChange(radioTabs, selected, deselected)
	e_tradeButton:setText(selected:getText())
	selected:setOn(true)
	deselected:setOn(false)
	sortOffersTable(true)
	changePage("first", true)
	e_quickSellButton:setVisible(getCurrentTradeType() == SELL)
end

function onItemSelectionChange(self, selectedRow, previousSelectedRow)
	if (not selectedRow or not selectedRow:isEnabled()) and e_tradeButton:isEnabled() then
		e_tradeButton:setEnabled(false)
	else
		e_tradeButton:setEnabled(true)
	end

	local tableData = e_offersTable:getTableData()

	if tableData then
		if selectedRow then
			tableData:ensureChildVisible(selectedRow)
		else
			tableData.verticalScrollBar:reset()
		end
	end

	if selectedRow and selectedRow:isEnabled() then
		local item = selectedRow:getChildByIndex(1).item

		if item then
			p_lastSelectedItemId = item.ptr:getId()
		end
	end
end

function onOpenNpcTrade(currency, isCurrencyDecimal, items)
	tradeItems[BUY] = {}
	tradeItems[SELL] = {}

	local currencyDetails = currency:explode(";")
	local currencyName = currencyDetails[1]
	local currencyId = tonumber(currencyDetails[2])

	CURRENCY = currencyName

	if currencyId and currencyId > 100 then
		CURRENCY_ID = currencyId
	else
		CURRENCY_ID = 0
	end

	CURRENCY_DECIMAL = isCurrencyDecimal

	for key, item in pairs(items) do
		if item[4] > 0 or item[4] == 0 and item[5] == 0 then
			local newItem = {}

			newItem.ptr = item[1]
			newItem.name = item[2]:gsub("\n", " ")
			newItem.maxAmount = item[3]
			newItem.price = item[4]
			newItem.canTradeMany = item[6]
			newItem.favorite = isFavorited(newItem.name:utf8lower())

			table.insert(tradeItems[BUY], newItem)
		end

		if item[5] > 0 then
			local newItem = {}

			newItem.ptr = item[1]
			newItem.name = item[2]:gsub("\n", " ")
			newItem.maxAmount = item[3]
			newItem.price = item[5]
			newItem.canTradeMany = item[6]
			newItem.favorite = isFavorited(newItem.name:utf8lower())

			table.insert(tradeItems[SELL], newItem)
		end
	end

	e_currencyItem:setOn(CURRENCY_ID == 0)

	if CURRENCY_ID > 0 then
		e_currencyItem:setItemId(CURRENCY_ID)
	end

	e_playerMoney:setTooltip(CURRENCY)
	e_guarder:addEvent(display)
end

function onCloseNpcTrade()
	hide()
end

function onPlayerGoods(money, items)
	g_localPlayer.money = money
	g_localPlayer.items = {}

	for key, item in pairs(items) do
		local id = item[1]:getId()

		if not g_localPlayer.items[id] then
			g_localPlayer.items[id] = item[2]
		else
			g_localPlayer.items[id] = g_localPlayer.items[id] + item[2]
		end
	end

	updateQuickSellButton()
	e_playerMoney:setText(formatCurrency(money))
	refreshOffersCount()
end

function _onEscape(isClick)
	if not isClick and e_searchText:isFocused() then
		e_searchText:clearText()
		e_searchText:unfocus()
	else
		hide()
		e_windowBody:focusChild()
	end

	return true
end

function toggleQuickSellItem(self)
	if self:isChecked() then
		displayFadeMessage(tr("You if you wish to sell this item, use your right-click to unpin it from your block list."), g_mouse.getCursorPosition())

		return
	end

	local data = self.data
	local amount = getSellQuantity(self:getItem())

	if self:getParent() == e_quickSellItemList then
		g_localPlayer.quickSellTotalPrice = g_localPlayer.quickSellTotalPrice - data.price * amount

		e_quickSellBlockedItemList:addChild(self)
	else
		g_localPlayer.quickSellTotalPrice = g_localPlayer.quickSellTotalPrice + data.price * amount

		e_quickSellItemList:addChild(self)
	end

	local quickSellVisible = e_quickSellItemList:hasChildren()

	e_quickSellItemList:setVisible(quickSellVisible)
	e_priceMessage:setVisible(quickSellVisible)

	local blockedVisible = e_quickSellBlockedItemList:hasChildren()

	e_quickSellBlockedItemList:setVisible(blockedVisible)
	e_blockedMessage:setVisible(blockedVisible)
	self:setOn(self:getParent() == e_quickSellBlockedItemList)

	local guarder = self:createOrGetGuarder()

	guarder:addEvent(function()
		self:forwardTransitions()
	end)
	updateQuickSellMessage()
end

function toggleFixedQuickSellItem(self)
	local data = self.data
	local amount = getSellQuantity(self:getItem())
	local movingToBlockList = self:getParent() == e_quickSellItemList
	local tooltip

	if movingToBlockList then
		g_localPlayer.quickSellTotalPrice = g_localPlayer.quickSellTotalPrice - data.price * amount

		e_quickSellBlockedItemList:addChild(self)

		s_quickSellBlockedItemList[self:getItemId()] = true
		tooltip = amount .. " " .. data.name .. "\n" .. formatCurrency(data.price * amount) .. "\n" .. tr("This item is pinned to your block list")
	else
		g_localPlayer.quickSellTotalPrice = g_localPlayer.quickSellTotalPrice + data.price * amount

		e_quickSellItemList:addChild(self)

		s_quickSellBlockedItemList[self:getItemId()] = nil
		tooltip = amount .. " " .. data.name .. "\n" .. formatCurrency(data.price * amount)
	end

	self:setTooltip(tooltip)

	local quickSellVisible = e_quickSellItemList:hasChildren()

	e_quickSellItemList:setVisible(quickSellVisible)
	e_priceMessage:setVisible(quickSellVisible)

	local blockedVisible = e_quickSellBlockedItemList:hasChildren()

	e_quickSellBlockedItemList:setVisible(blockedVisible)
	e_blockedMessage:setVisible(blockedVisible)
	self:setOn(movingToBlockList)
	self:setChecked(movingToBlockList)

	local guarder = self:createOrGetGuarder()

	guarder:addEvent(function()
		self:forwardTransitions()
	end)
	updateQuickSellMessage()
end

function _fillRow(index, item)
	local canTrade = canTradeItem(item)
	local sortTradable = canTrade and 1 or 0
	local itemQuantity = getSellQuantity(item.ptr)
	local totalPrice = itemQuantity * item.price
	local data = {
		{
			text = "",
			sortvalue = sortTradable
		},
		{
			text = gameutil.formatItemName(item.name),
			sortvalue = item.name:lower()
		}
	}
	local currentTradeType = getCurrentTradeType()

	if currentTradeType == SELL then
		table.insert(data, {
			text = itemQuantity,
			sortvalue = itemQuantity - item.name:lower():sub(1, 1):byte() * 0.001
		})
		table.insert(data, {
			text = formatCurrency(item.price),
			sortvalue = item.price
		})
		table.insert(data, {
			text = formatCurrency(totalPrice),
			sortvalue = totalPrice
		})
	else
		table.insert(data, {
			text = formatCurrency(item.price),
			sortvalue = item.price + item.name:lower():sub(1, 1):byte() * 0.001
		})
	end

	local row = e_offersTable:addRow(data, 34)

	row.data = item

	local nameRow = row:getChildByIndex(2)

	nameRow:setTextAlign(AlignmentFlag.LeftCenter)
	nameRow:setTextWrap(false)
	nameRow:setResizeFontToFit(true)

	local priceOrQuantityRow = row:getChildByIndex(3)

	priceOrQuantityRow:setTextAlign(AlignmentFlag.Center)
	priceOrQuantityRow:setTextWrap(false)
	priceOrQuantityRow:setResizeFontToFit(true)

	if currentTradeType == SELL then
		local unitPriceRow = row:getChildByIndex(4)

		unitPriceRow:setTextAlign(AlignmentFlag.Center)
		unitPriceRow:setTextWrap(false)
		unitPriceRow:setResizeFontToFit(true)

		local totalPriceRow = row:getChildByIndex(5)

		totalPriceRow:setTextAlign(AlignmentFlag.Center)
		totalPriceRow:setTextWrap(false)
		totalPriceRow:setResizeFontToFit(true)
	end

	local itemColumn = row:getChildByIndex(1)
	local offerItem

	if currentTradeType == BUY then
		local offerColumn = e_styler:createWidget("NpcTradeItemBuy", itemColumn)

		offerItem = offerColumn:child("item")

		local itemName = item.name:lower()
		local offerFavorite = offerColumn:child("favorite")

		function offerFavorite:onClick()
			local favorite = not self:isChecked()

			row.favorite = favorite

			toggleFavorite(self, favorite, item, itemName)
		end

		function offerFavorite:onHoverChange(hovered)
			row:setOn(hovered)
		end

		local favorite = isFavorited(itemName)

		offerFavorite:setChecked(favorite)

		row.favorite = favorite
	else
		offerItem = e_styler:createWidget("NpcTradeItem", itemColumn)
	end

	offerItem:setItem(item.ptr)

	itemColumn.item = item

	row:setEnabled(canTrade)
end

function _getCurrentItems()
	return tradeItems[getCurrentTradeType()]
end

function _getSortValueFunction(columnName)
	local sortValueFunction

	if columnName == "item" then
		function sortValueFunction(item)
			return (canTradeItem(item) and 1 or 0) + item.name:utf8lower():sub(1, 1):byte() * 0.001
		end
	elseif columnName == "name" then
		function sortValueFunction(item)
			return item.name:utf8lower()
		end
	elseif columnName == "price" then
		function sortValueFunction(item)
			return item.price + item.name:utf8lower():sub(1, 1):byte() * 0.001
		end
	elseif columnName == "quantity" then
		function sortValueFunction(item)
			return getSellQuantity(item.ptr) - item.name:utf8lower():sub(1, 1):byte() * 0.001
		end
	elseif columnName == "totalprice" then
		function sortValueFunction(item)
			return getSellQuantity(item.ptr) * item.price
		end
	end

	return sortValueFunction
end

function _setupSortValue(t, valueFunc)
	for item in ivalues(t) do
		item.sortValue = valueFunc(item)
	end
end

function _sortItems()
	if e_offersTable:getSortColumn() <= 0 then
		return
	end

	local currentTradeType = getCurrentTradeType()
	local items = tradeItems[currentTradeType]

	if not items then
		return
	end

	local sortType = e_offersTable:getSortType()
	local columnName = e_offersTable:getSortColumnName()

	_setupSortValue(items, _getSortValueFunction(columnName))

	local sortFunc

	if sortType == TABLE_SORTING_ASC then
		function sortFunc(a, b)
			if a.favorite ~= b.favorite then
				return a.favorite and not b.favorite
			end

			return a.sortValue < b.sortValue
		end
	else
		function sortFunc(a, b)
			if a.favorite ~= b.favorite then
				return not a.favorite or not not b.favorite
			end

			return a.sortValue > b.sortValue
		end
	end

	table.sort(items, sortFunc)
	updateFilteredItems()
end

function changePage(changeTo, clearHeader)
	local items = p_filteredItems

	if not p_filteredItems then
		items = _getCurrentItems()
	end

	local totalPages = math.max(math.ceil(#items / p_itemsPerPage), 1)

	p_currentPage = math.clamp(p_currentPage, 1, totalPages)

	if changeTo == "first" then
		p_currentPage = 1
	elseif changeTo == "last" then
		p_currentPage = totalPages
	elseif changeTo == "next" then
		p_currentPage = p_currentPage + 1
	elseif changeTo == "prev" then
		p_currentPage = p_currentPage - 1
	end

	local pageWidget = e_pageNumber:rchild("page")

	pageWidget:setText(string.format(pageWidget.baseText, p_currentPage, totalPages))
	pageWidget:getSiblingWidget("firstPage"):setEnabled(p_currentPage > 1)
	pageWidget:getSiblingWidget("prevPage"):setEnabled(p_currentPage > 1)
	pageWidget:getSiblingWidget("nextPage"):setEnabled(totalPages > 1 and totalPages > p_currentPage)
	pageWidget:getSiblingWidget("lastPage"):setEnabled(totalPages > 1 and totalPages > p_currentPage)

	e_pageNumber.page = p_currentPage

	updateOffersTable(true, not clearHeader)
end
