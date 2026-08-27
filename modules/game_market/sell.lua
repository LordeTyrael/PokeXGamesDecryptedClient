-- chunkname: @/assets/modules/game_market/sell.klua

local p_sellPanel, p_confirmSellWindow, p_createSellWindow, p_sellingTable, p_noItemsLabel

function initSellPanel(tabBar)
	e_styler:import("sell")
	e_styler:import("create_sell")
	e_styler:import("confirm_sell")

	p_sellPanel = e_styler:createWidget("SellPanel", tabBar:getContentWidget())
	p_sellingTable = p_sellPanel:recursiveGetChildById("sellingTable")

	e_guarder:addEvent(function()
		p_sellingTable:addHeader({
			{
				width = "8%",
				text = "#"
			},
			{
				width = "35%",
				text = tr("Item")
			},
			{
				width = "20%",
				text = tr("Time")
			},
			{
				width = "17%",
				text = tr("Amount")
			},
			{
				width = "20%",
				text = tr("Unit Price")
			}
		})
		p_sellingTable:setSorting(3, TABLE_SORTING_ASC)
	end)

	p_noItemsLabel = p_sellPanel:rchild("noItemsLabel")

	p_sellPanel:bindKeyPress("Up", function()
		p_sellingTable:getTableData():focusPreviousChild(FocusReason.Keyboard)
	end)
	p_sellPanel:bindKeyPress("Down", function()
		p_sellingTable:getTableData():focusNextChild(FocusReason.Keyboard)
	end)

	p_confirmSellWindow = e_styler:createWidget("ConfirmSellWindow", g_gameRootPanel)
	p_createSellWindow = e_styler:createWidget("CreateSellWindow", g_gameRootPanel)

	p_createSellWindow:recursiveGetChildById("price"):setValidCharacters("0123456789")
	e_guarder:acquireMany(p_confirmSellWindow, p_createSellWindow)
	e_guarder:connect(e_marketWindow, "onVisibilityChange", function(widget, visible)
		if not isOnMarketSellTabPanel(tabBar) then
			return
		end

		e_marketWindow:rchild("draggingPanel"):off()
	end)
	e_guarder:connect(g_ui, "onDraggingWidgetChange", function(widget, old)
		if not e_marketWindow:isVisible() then
			return
		end

		if not isOnMarketSellTabPanel(tabBar) then
			return
		end

		if widget and widget:getClassName() == "UIItem" and not widget:isVirtual() then
			e_marketWindow:rchild("draggingPanel"):on()
		else
			e_marketWindow:rchild("draggingPanel"):off()
		end
	end)
	connect(e_marketWindow:rchild("draggingPanel"), "onDrop", function(self, widget)
		if not isOnMarketSellTabPanel(tabBar) then
			return
		end

		if widget and widget:getClassName() == "UIItem" and not widget:isVirtual() then
			onChooseSellItem(widget:getItem())
			g_sounds.asyncPlaySoundEffectEx("ui/drop_01", g_sounds.getInterfaceVolume())
		end
	end)
end

function terminateSellPanel()
	e_guarder:release(p_confirmSellWindow)
	e_guarder:release(p_createSellWindow)
end

function cleanSellTables()
	p_sellingTable:clearData()
end

function showCreateSellWindow()
	p_createSellWindow:raiseActivate()
end

function showConfirmSellWindow(item, price, shopPrice, onlyOffers, count, message)
	local itemWidget = p_confirmSellWindow:getChildById("item")

	itemWidget:setItemId(item.id)
	itemWidget:setItemCount(count)
	itemWidget:setTooltip(item.description)
	p_confirmSellWindow:recursiveGetChildById("itemName"):setText(item.name)

	local priceWidget = p_confirmSellWindow:rchild("price")
	local totalPriceWidget = p_confirmSellWindow:rchild("totalPrice")
	local feeWidget = p_confirmSellWindow:rchild("fee")
	local profitWidget = p_confirmSellWindow:rchild("profit")

	if not onlyOffers then
		priceWidget:child("value"):setText(marketFormatMoney(price * 100) .. " " .. tr("dollars"))
		priceWidget:child("exactValue"):setTooltip("$" .. tr(price))
		priceWidget:child("exactValue"):show()
		totalPriceWidget:child("value"):setText(marketFormatMoney(price * count * 100) .. " " .. tr("dollars"))
		totalPriceWidget:child("exactValue"):setTooltip("$" .. tr(price * count))
		totalPriceWidget:child("exactValue"):show()
	else
		priceWidget:child("value"):setText("-")
		priceWidget:child("exactValue"):hide()
		totalPriceWidget:child("value"):setText("-")
		totalPriceWidget:child("exactValue"):hide()
	end

	local durationWidget = p_confirmSellWindow:rchild("duration")
	local currentDuration = e_sellDurationComboBox:getCurrentOption().text

	durationWidget:child("value"):setText(currentDuration)

	local fee = 0

	if item.id ~= 2145 and item.id ~= 16863 then
		if not onlyOffers then
			fee = math.min(price * count * 2 / 100, 1000000)
		else
			fee = math.min(shopPrice * count * 2 / 100, 1000000)
		end
	end

	feeWidget:child("value"):setText(marketFormatMoney(math.floor(fee * 100)) .. " " .. (fee < 1 and tr("cents") or tr("dollars")))

	if fee > 0 then
		feeWidget:child("exactValue"):setTooltip("$" .. tr(math.floor(fee * 100) / 100))
		feeWidget:child("exactValue"):show()
	else
		feeWidget:child("exactValue"):hide()
	end

	local exactValue = price * count - math.floor(fee * 100) / 100

	profitWidget:child("value"):setText(marketFormatMoney((price * count - fee) * 100) .. " " .. (exactValue < 1 and tr("cents") or tr("dollars")))

	if price > 0 then
		profitWidget:child("exactValue"):setTooltip("$" .. tr(exactValue))
		profitWidget:child("exactValue"):show()
	else
		profitWidget:child("exactValue"):hide()
	end

	p_confirmSellWindow.price = price
	p_confirmSellWindow.onlyOffers = onlyOffers
	p_confirmSellWindow.count = count
	p_confirmSellWindow.message = message

	p_confirmSellWindow:show()
	p_confirmSellWindow:raise()
	p_confirmSellWindow:focus()
end

function closeConfirmSellWindow()
	p_confirmSellWindow:hide()
end

function closeCreateSellWindow()
	p_createSellWindow:hide()
end

function updateMySellPanel(item, statistics, position)
	if not item.id then
		showMarketWindow()
		displayErrorBox(tr("You cannot sell this item."))

		return
	end

	p_createSellWindow.item = item

	local itemWidget = p_createSellWindow:child("item")

	itemWidget:setItemCount(item.count)

	local count = p_createSellWindow:child("count")

	count:setMinimum(1)
	count:setMaximum(item.count)
	count:setValue(item.count)

	local statisticsWidget = p_createSellWindow:child("statistics")

	if not statistics or item.isPokeball then
		statisticsWidget:setVisible(false)
	else
		statisticsWidget:setVisible(true)
		statisticsWidget:setTooltip(tr("Last week prices\nLowest: %s dollars \nHighest: %s dollars \nAverage: %s dollars", marketFormatMoney(statistics.minimumPriceWeek), marketFormatMoney(statistics.maximumPriceWeek), marketFormatMoney(statistics.averagePriceWeek)))
	end

	local itemNameWidget = p_createSellWindow:child("itemName")

	if item.id ~= itemWidget:getItemId() or item.name ~= itemNameWidget:getText() then
		local price = p_createSellWindow:child("price")

		price:setText("")
		price:setEnabled(true)

		local onlyOffers = p_createSellWindow:child("onlyOffers")

		onlyOffers:setChecked(false)
	end

	itemWidget:setItemId(item.id)
	itemWidget:getItem():setPosition(position)
	itemNameWidget:setText(item.name)
	p_createSellWindow:raiseActivate()
	closeMarketWindow()
end

function updateSellPanel(items)
	local expectedProfit = 0

	p_sellingTable:clearData()
	p_noItemsLabel:setVisible(table.empty(items))
	table.sort(items, function(a, b)
		return a.time > b.time
	end)
	_.each(items, function(i, o)
		o.price = o.price / 100
		expectedProfit = expectedProfit + o.price * o.item.count

		local data = {
			{
				text = i,
				sortvalue = o.time
			},
			{
				text = o.item.name
			},
			{
				text = marketFormatTime(o.remaining),
				sortvalue = o.remaining
			},
			{
				text = o.item.count
			},
			{
				text = o.offerOnly and "-" or marketFormatMoney(o.price * 100),
				sortvalue = o.price
			}
		}
		local row = p_sellingTable:addRow(data, "36sp")

		row.data = o

		local itemColumn = row:getChildByIndex(2)
		local item = e_styler:createWidget("MarketItem", itemColumn)

		item:setItemId(o.item.id)
		item:setItemCount(o.item.count)
		item:setVirtual(true)
		itemColumn:setPhantom(false)
		itemColumn:setTextWrap(false)
		connect(itemColumn, "onGeometryChange", function()
			local shortened = gameutil.formatWidgetTextWithDots(itemColumn, o.item.name, nil, true)

			itemColumn:setPhantom(not shortened)
		end)
		row:getChildByIndex(1):setTextAlign(AlignmentFlag.Center)
		row:getChildByIndex(2):setTextAlign(AlignmentFlag.LeftCenter)
		row:getChildByIndex(2):setTextPaddingLeft(dpunittopixels("38sp"))
		row:getChildByIndex(3):setTextAlign(AlignmentFlag.Center)
		row:getChildByIndex(4):setTextAlign(AlignmentFlag.Center)
		row:getChildByIndex(5):setTextAlign(AlignmentFlag.RightCenter)
		row:getChildByIndex(5):setTextPaddingRight(dpunittopixels("2sp"))

		item.sellId = o.id

		local timeCell = row:getChildByIndex(3)

		timeCell:setTextAlign(AlignmentFlag.Center)

		local endTime = g_clock.seconds() + o.remaining
		local timerEvent

		timerEvent = e_guarder:cycleEvent(function()
			local t = endTime - g_clock.seconds()

			if t > 0 then
				timeCell:setText(marketFormatTime(t))
			else
				p_sellingTable:removeRow(row)
				e_guarder:release(timerEvent)

				timerEvent = nil
			end
		end, 500)

		connect(row, "onMouseUp", function(self, mousePos, mouseButton)
			if mouseButton == MouseButton.Right then
				local menu = e_styler:createWidget("PopupMenu")

				menu:addOption(tr("Cancel"), function()
					confirmCancelMySell(o)
				end)
				menu:display(mousePos)
			end
		end)
		connect(row, "onDestroy", function(self)
			e_guarder:release(timerEvent)

			timerEvent = nil
		end)
	end)
	p_sellingTable:sort()

	local expectedProfitLabel = p_sellPanel:rchild("expectedProfit")

	expectedProfitLabel:setText(string.format(expectedProfitLabel.baseText, marketFormatMoney(expectedProfit * 100)))
	expectedProfitLabel:setVisible(expectedProfit > 0)
end

function onSellPriceChange(self, text)
	local value = tonumber(text)

	if not value then
		e_sellPriceOverview:clearText()

		return
	end

	local money = marketFormatMoney(value * 100) .. " " .. tr("dollars")

	e_sellPriceOverview:setText(money)
end

function sellItem()
	local panel = p_createSellWindow
	local count = panel:recursiveGetChildById("count"):getValue()
	local price = panel:recursiveGetChildById("price"):getText()
	local onlyOffers = panel:recursiveGetChildById("onlyOffers"):isChecked()
	local shopPrice = tonumber(string.match(panel.item.description, ": $(%d+).") or "0") / panel.item.count

	if onlyOffers then
		price = shopPrice
	elseif string.len(price) == 0 or tonumber(price) <= 0 then
		displayErrorBox(tr("The item price must be greater than 0."))

		return
	end

	local message = panel:recursiveGetChildById("message"):getText()

	p_createSellWindow:hide()
	showConfirmSellWindow(panel.item, tonumber(price), shopPrice, onlyOffers, count, message)
	closeMarketWindow()
end

function requestSellItem()
	local price = p_confirmSellWindow.price
	local onlyOffers = p_confirmSellWindow.onlyOffers
	local count = p_confirmSellWindow.count
	local message = p_confirmSellWindow.message
	local durationIndex = e_sellDurationComboBox:getCurrentOption().data

	g_game.sendExtended(e_opcode, "sell", price * 100, onlyOffers, count, message, durationIndex)
	requestBuyOffers()
	requestMySells()
	closeConfirmSellWindow()
	showMarketWindow()
end

function requestMySells()
	g_game.sendExtended(e_opcode, "getMySells")
end

function requestCancelMySell(sellId)
	g_game.sendExtended(e_opcode, "cancelMySell", sellId)
	requestBuyOffers()
	requestMySells()
end

function requestResetPokeballName(sellId)
	g_game.sendExtended(e_opcode, "resetPokeballName", sellId)
end

function onChooseSellItem(item)
	if item then
		g_game.sendExtended(e_opcode, "requestSell", item:getPosition(), item:getStackPos())
	else
		showMarketWindow()
		displayErrorBox(tr("You must select an object to sell."))
	end
end

function confirmCancelMySell(sell)
	local fee = 0

	if sell.item.id ~= 2145 and sell.item.id ~= 16863 then
		local price = sell.price

		if sell.offerOnly then
			local description = sell.item.description or ""

			price = tonumber(string.match(description, ": $(%d+).") or "0") / sell.item.count
		end

		fee = math.min(price * sell.item.count * 2 / 100, 1000000)
	end

	if fee <= 0 then
		requestCancelMySell(sell.id)

		return
	end

	local feeText = marketFormatMoney(math.floor(fee * 100)) .. " " .. (fee < 1 and tr("cents") or tr("dollars"))

	local function yesFunc()
		requestCancelMySell(sell.id)
	end

	local message = tr("You will lose your fee of %s if you cancel this listing. Do you want to cancel it?", feeText)
	local msgBox = UIMessageBox.displayYesNoBox("MessageBox", "xf071", message, yesFunc)

	msgBox:setDestroyOnLoseFocus(true)
end
