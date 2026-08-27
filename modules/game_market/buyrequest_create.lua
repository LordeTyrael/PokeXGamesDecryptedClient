-- chunkname: @/assets/modules/game_market/buyrequest_create.klua

local p_confirmBuyRequestWindow, p_createBuyRequestWindow, p_currentPage, p_lastPage, p_currentItems
local p_waitingValidItems = false
local p_buyRequestItems = {}
local p_itemAmountInPanel = 30

function initBuyRequestCreation()
	e_styler:import("buyrequest_create")
	e_styler:import("buyrequest_confirm")

	p_confirmBuyRequestWindow = e_styler:createWidget("ConfirmBuyRequestWindow", g_gameRootPanel)
	p_createBuyRequestWindow = e_styler:createWidget("CreateBuyRequestWindow", g_gameRootPanel)

	p_createBuyRequestWindow:recursiveGetChildById("price"):setValidCharacters("0123456789")
	e_guarder:acquireMany(p_confirmBuyRequestWindow, p_createBuyRequestWindow)

	local scrollbar = e_itemSearchPanel:getChildById("vScrollBar")

	e_itemSearchPanel:bindKeyPress("Up", function()
		updateItemIndexOnKeyPress(scrollbar, -6)
	end)
	e_itemSearchPanel:bindKeyPress("Down", function()
		updateItemIndexOnKeyPress(scrollbar, 6)
	end)
	e_itemSearchPanel:bindKeyPress("Left", function()
		updateItemIndexOnKeyPress(scrollbar, -1)
	end)
	e_itemSearchPanel:bindKeyPress("Right", function()
		updateItemIndexOnKeyPress(scrollbar, 1)
	end)
end

function updateItemIndexOnKeyPress(scrollbar, value)
	local originalIndex = (p_createBuyRequestWindow.currentItemIndex or 1) % p_itemAmountInPanel

	if originalIndex == 0 then
		originalIndex = p_itemAmountInPanel
	end

	local nextIndex = originalIndex + value

	if p_currentPage < p_lastPage and nextIndex > p_itemAmountInPanel then
		changePage("next")

		nextIndex = 1
	elseif p_currentPage > 1 and nextIndex <= 0 then
		changePage("prev")

		nextIndex = p_itemAmountInPanel
	end

	local item = e_itemsCategory:getChildByIndex(nextIndex)

	if nextIndex > 0 and item and item:isVisible() then
		item:recursiveFocus(FocusReason.Keyboard)
	end
end

function showCreateBuyRequestWindow()
	p_createBuyRequestWindow:raiseActivate()
end

function closeCreateBuyRequestWindow()
	p_createBuyRequestWindow:hide()
end

function onEscapeBuyRequestWindow()
	if e_searchPageLabel:isVisible() then
		e_searchPageLabel:setVisible(false)
	else
		closeCreateBuyRequestWindow()
		showMarketWindow()
	end
end

function closeConfirmBuyRequestWindow()
	p_confirmBuyRequestWindow:hide()
end

function toggleLoading(show)
	e_itemSearchPanel:setVisible(not show)
	e_itemInfoPanel:setVisible(not show)
	e_loadingLabel:setOn(show)
end

function clearBuyRequestItems()
	p_buyRequestItems = {}
end

function showConfirmBuyRequestWindow(item, price, shopPrice, count)
	local itemWidget = p_confirmBuyRequestWindow:getChildById("item")

	itemWidget:setItemId(item.itemId)
	itemWidget:setItemCount(count)

	local ownCount = count > 1 and count or 0

	itemWidget:setOwnCount(ownCount)
	itemWidget:setTooltip(item.description)
	p_confirmBuyRequestWindow:recursiveGetChildById("itemName"):setText(item.name)

	local priceWidget = p_confirmBuyRequestWindow:rchild("price")
	local totalPriceWidget = p_confirmBuyRequestWindow:rchild("totalPrice")
	local feeWidget = p_confirmBuyRequestWindow:rchild("fee")

	priceWidget:child("value"):setText(marketFormatMoney(price * 100) .. " " .. tr("dollars"))
	priceWidget:child("exactValue"):setTooltip("$" .. tr(price))
	priceWidget:child("exactValue"):show()
	totalPriceWidget:child("value"):setText(marketFormatMoney(price * count * 100) .. " " .. tr("dollars"))
	totalPriceWidget:child("exactValue"):setTooltip("$" .. tr(price * count))
	totalPriceWidget:child("exactValue"):show()

	local durationWidget = p_confirmBuyRequestWindow:rchild("duration")
	local currentDuration = e_requestDurationComboBox:getCurrentOption().text

	durationWidget:child("value"):setText(currentDuration)

	local fee = math.min(price * count * 2 / 100, 1000000)

	feeWidget:child("value"):setText(marketFormatMoney(math.floor(fee * 100)) .. " " .. (fee < 1 and tr("cents") or tr("dollars")))

	if fee > 0 then
		feeWidget:child("exactValue"):setTooltip("$" .. tr(math.floor(fee * 100) / 100))
		feeWidget:child("exactValue"):show()
	else
		feeWidget:child("exactValue"):hide()
	end

	p_confirmBuyRequestWindow.itemId = item.itemId
	p_confirmBuyRequestWindow.price = price
	p_confirmBuyRequestWindow.count = count

	p_confirmBuyRequestWindow:raiseActivate()
end

function openCreateBuyRequestWindow()
	local itemWidget = p_createBuyRequestWindow:rchild("item")
	local count = p_createBuyRequestWindow:rchild("count")

	count:setMinimum(1)
	count:setValue(1)

	local itemNameWidget = p_createBuyRequestWindow:rchild("itemName")
	local price = p_createBuyRequestWindow:rchild("price")

	price:clearText()
	price:setEnabled(true)
	e_priceOverview:clearText()
	toggleLoading(true)
	showCreateBuyRequestWindow()
	requestValidBuyRequestItems()
	closeMarketWindow()
end

function createBuyRequest()
	if e_searchPageLabel:isVisible() then
		return
	end

	local panel = p_createBuyRequestWindow
	local count = panel:recursiveGetChildById("count"):getValue()
	local price = panel:recursiveGetChildById("price"):getText()
	local itemIndex = panel.currentItemIndex
	local itemConfig = p_currentItems[itemIndex]

	if not itemConfig then
		displayErrorBox(tr("You must select an item to create a purchase request."))

		return
	end

	local shopPrice = tonumber(string.match(itemConfig.name, ": $(%d+).") or "0") / count

	if string.len(price) == 0 or tonumber(price) <= 0 then
		displayErrorBox(tr("The item price must be greater than 0."))

		return
	end

	p_createBuyRequestWindow:hide()
	showConfirmBuyRequestWindow(itemConfig, tonumber(price), shopPrice, count)
	closeMarketWindow()
end

function requestCreateBuyRequest()
	local itemId = p_confirmBuyRequestWindow.itemId
	local price = p_confirmBuyRequestWindow.price
	local count = p_confirmBuyRequestWindow.count
	local durationIndex = e_requestDurationComboBox:getCurrentOption().data

	g_game.sendExtended(e_opcode, "createBuyRequest", itemId, price * 100, count, durationIndex)
	requestBuyRequests()
	requestMyBuyRequests()
	closeConfirmBuyRequestWindow()
	showMarketWindow()
end

function onBuyRequestItemsClosed()
	closeCreateBuyRequestWindow()

	p_waitingValidItems = false

	showMarketWindow()
end

function registerValidBuyRequestItems(items, isDone)
	if not p_buyRequestItems.all then
		p_buyRequestItems.all = {}
	end

	for itemInfo in ivalues(items) do
		local category = itemInfo[4]

		if not p_buyRequestItems[category] then
			p_buyRequestItems[category] = {}
		end

		local item = {
			itemId = itemInfo[1],
			name = itemInfo[2],
			isStackable = itemInfo[3],
			description = itemInfo[5]
		}

		table.insert(p_buyRequestItems.all, item)
		table.insert(p_buyRequestItems[category], item)
	end

	if isDone then
		p_currentItems = p_buyRequestItems.all

		updateBuyRequestItems(nil, p_currentPage or 1)
		toggleLoading(false)

		p_waitingValidItems = false
	end
end

function updateBuyRequestItems(items, page)
	local itemsPerPage = table.size(e_itemsCategory:getChildren())
	local currentOption = e_categoryComboBox:getCurrentOption()
	local currentCategory = currentOption and currentOption.text:utf8lower() or "all"

	p_currentItems = items or p_buyRequestItems[currentCategory]

	local currentItems = p_currentItems

	if not currentItems then
		return
	end

	local itemsAmount = table.size(currentItems)
	local lastPage = math.ceil(itemsAmount / itemsPerPage)
	local startIndex = 0

	if page and page > 1 then
		page = math.min(page, lastPage)
		startIndex = (page - 1) * itemsPerPage
	end

	for i, itemPanel in ipairs(e_itemsCategory:getChildren()) do
		local item = currentItems[startIndex + i]

		itemPanel:setVisible(item)

		if item then
			itemPanel.itemIndex = startIndex + i

			itemPanel:child("itemId"):setItemId(item.itemId)
			itemPanel:setTooltip(item.name)
		else
			itemPanel.itemIndex = nil
		end
	end

	local currentItemIndex = p_createBuyRequestWindow.currentItemIndex or 1
	local newIndex = currentItemIndex % p_itemAmountInPanel

	if newIndex == 0 then
		newIndex = p_itemAmountInPanel
	end

	local child = e_itemsCategory:getChildByIndex(newIndex)

	child:unfocus()
	child:focus()
	_updatePages(page or 1, lastPage)
end

function _updatePages(currentPage, lastPage)
	p_currentPage = currentPage

	if lastPage == 0 then
		lastPage = 1
	end

	p_lastPage = lastPage

	local pageWidget = e_pageNavPanel:rchild("page")

	pageWidget:setText(string.format(pageWidget.baseText, currentPage, lastPage))
	pageWidget:getSiblingWidget("firstPage"):setEnabled(currentPage > 1)
	pageWidget:getSiblingWidget("prevPage"):setEnabled(currentPage > 1)
	pageWidget:getSiblingWidget("nextPage"):setEnabled(lastPage > 1 and currentPage < lastPage)
	pageWidget:getSiblingWidget("lastPage"):setEnabled(lastPage > 1 and currentPage < lastPage)
end

function changePage(str)
	local page = 1

	if str == "next" then
		page = p_currentPage + 1
	elseif str == "prev" then
		page = p_currentPage - 1
	elseif str == "last" then
		page = p_lastPage
	end

	updateBuyRequestItems(p_currentItems, page)
end

function _onBuyRequestChange(itemIndex, focused)
	local itemConfig = p_currentItems[itemIndex]

	if not focused or not itemConfig then
		e_itemInfoPanel:child("item"):setItemId(0)
		e_itemInfoPanel:child("itemName"):clearText()

		return
	end

	e_itemInfoPanel:child("item"):setItemId(itemConfig.itemId)
	e_itemInfoPanel:child("itemName"):setText(itemConfig.name)

	local maxCount = 10000

	if not itemConfig.isStackable then
		maxCount = 10
	end

	e_itemInfoPanel:child("count"):setMaximum(maxCount)
	e_itemInfoPanel:child("count"):setValue(1)

	p_createBuyRequestWindow.currentItemIndex = itemIndex

	return true
end

function requestValidBuyRequestItems()
	if p_waitingValidItems then
		return
	end

	e_createSearch:clearText()

	p_currentItems = {}
	p_buyRequestItems = {}
	p_waitingValidItems = true

	g_game.sendExtended(e_opcode, "getValidBuyRequestItems")
end

function updateBuyRequestCreateCategories(createCategories)
	e_categoryComboBox:clearOptions()

	for i, category in ipairs(createCategories) do
		e_categoryComboBox:addOption(category, category)
	end
end

function onSearchBuyRequestTextChange(text, page)
	text = string.utf8lower(text)

	if text == "" then
		updateBuyRequestItems(nil, page or p_currentPage)

		return
	end

	local category = e_categoryComboBox:getCurrentOption().text:utf8lower()
	local p_itemsSearched = {}

	for item in ivalues(p_buyRequestItems[category]) do
		local itemSearchText = item.name and item.name:utf8lower() or ""
		local descriptionSearchText = item.description and item.description:utf8lower() or ""

		if string.find(itemSearchText, text, 1, true) or string.find(descriptionSearchText, text, 1, true) then
			table.insert(p_itemsSearched, item)
		end
	end

	updateBuyRequestItems(p_itemsSearched, page)
end

function searchBuyRequestPage(searchPageLabel)
	local page = tonumber(searchPageLabel:getText())

	if not page then
		return
	end

	page = math.max(page, 1)

	updateBuyRequestItems(nil, page)
	searchPageLabel:clearText()
	searchPageLabel:setVisible(false)
	e_pageNavPanel:child("page"):setVisible(true)
end

function onChangeFocusOnSearchPage(self, focused)
	if not focused then
		self:setVisible(false)
		e_pageNavPanel:child("page"):setVisible(true)
		self:clearText()
	end
end

function onBuyRequestPriceChange(self, text)
	local value = tonumber(text)

	if not value then
		e_priceOverview:clearText()

		return
	end

	local money = marketFormatMoney(value * 100) .. " " .. tr("dollars")

	e_priceOverview:setText(money)
end
