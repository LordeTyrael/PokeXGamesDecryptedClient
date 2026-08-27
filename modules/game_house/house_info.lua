-- chunkname: @/assets/modules/game_house/house_info.klua

local p_infoWindow, p_houseName, p_owner, p_size, p_price, _refreshInformationWindowText

function initInfoWindow()
	e_styler:import("house_info")

	p_infoWindow = e_styler:createWidget("InfoWindow", g_gameRootPanel)
	p_infoWindowBody = p_infoWindow:getChildById("windowBody")

	e_iconExplanation:setTooltip(HouseExplanation)
	e_guarder:acquire(p_infoWindow)
end

function terminateInfoWindow()
	e_guarder:release(p_infoWindow)
end

function showInfoWindow()
	p_infoWindow:show()
	p_infoWindow:raise()
	p_infoWindow:focus()
end

function hideInfoWindow()
	p_infoWindow:hide()

	local auctionStatusWidget = p_infoWindow:rchild("auctionStatus"):child("value")

	if not auctionStatusWidget.event then
		return
	end

	e_guarder:release(auctionStatusWidget.event)

	auctionStatusWidget.event = nil
	auctionStatusWidget.time = nil
end

function getInfoWindow()
	return p_infoWindow
end

function displayYesNoBox(message, yesCallback, noCallback)
	local p_errorBox = UIMessageBox.displayYesNoBox("MessageBox", "xf128", message, yesCallback, noCallback, 5)

	p_errorBox:setDestroyOnLoseFocus(true)
end

function bidHouse(houseId)
	local function ok(bidValue)
		g_game.sendExtended(opCode, {
			action = "bidHouse",
			id = houseId,
			bidValue = bidValue
		})
	end

	local inputBox = UIInputBox.displayTextInputBox("InputBox", tr("Bid House"), tr("Your bid limit") .. "...", ok, nil, nil, 12)

	inputBox:setDestroyOnLoseFocus(true)
end

function leaveHouse()
	displayYesNoBox(tr("If you leave this house, all your stuff will be moved to your locker and this house will be auctioned.\nYou will NOT be able to buy this house again right away.\nAre you sure you want to abandon this house?"), function()
		g_game.sendExtended(opCode, {
			action = "leaveHouse"
		})
		p_infoWindow:hide()
		showHouseWindow()
	end)
end

function removeOwnInvite()
	local inputBox = e_styler:createRootWidget("InputBox")

	inputBox:setCallbacks(confirmRemoveOwnInvite)
	inputBox:setText(tr("Remove own invite"))
	inputBox:addLabel(tr("To remove your own invite from the current house, please enter the house owner's name below:"))
	inputBox:addLineEdit()
	inputBox:setDestroyOnLoseFocus(true)
	inputBox:display()
end

function confirmRemoveOwnInvite(data)
	local houseInfo = getHouseInfo()

	if not houseInfo then
		return
	end

	if data:lower() ~= houseInfo.owner:lower() then
		g_game.displayErrorBox(tr("Incorrect house owner name."))

		return
	end

	g_game.sendExtended(opCode, {
		action = "removeOwnInvite",
		houseId = houseInfo.id
	})
	showHouseWindow()
end

function sellHouseToPlayer()
	local function ok(playerName)
		g_game.sendExtended(opCode, {
			action = "houseSell",
			playerName = playerName
		})
	end

	local inputBox = UIInputBox.displayTextInputBox("InputBox", tr("Selling your house to"), tr("Player name") .. "...", ok)

	inputBox:setDestroyOnLoseFocus(true)
end

function onShowHouseInformation(houseName, owner, town, size, price, houseStats, houseId, paidUntil, currentBid, bidLimit, bidTimeLeft, nextAuctionSecs)
	local alternativeButton = p_infoWindow:recursiveGetChildById("alternativeButton")
	local sellButton = p_infoWindow:recursiveGetChildById("sellButton")

	alternativeButton.onClick = nil
	sellButton.onClick = nil

	if houseStats == HouseAccess.Owner then
		_refreshInformationWindowText(houseName, owner, town, size, price, "house_blue", paidUntil)
		alternativeButton:setText(tr("Leave house"))
		alternativeButton:setVisible(true)
		e_guarder:reconnect("alternativeButtonClick", alternativeButton, "onClick", function()
			leaveHouse()
		end)
		sellButton:setText(tr("Sell house"))
		sellButton:setVisible(true)
		alternativeButton:enable()
		e_guarder:reconnect("sellButtonClick", sellButton, "onClick", function()
			sellHouseToPlayer()
			p_infoWindow:hide()
		end)
	elseif houseStats == HouseAccess.SubOwner then
		_refreshInformationWindowText(houseName, owner, town, size, price, "house_red", paidUntil)
		alternativeButton:setVisible(false)
	elseif houseStats == HouseAccess.Guest then
		_refreshInformationWindowText(houseName, owner, town, size, price, "house_green", paidUntil, currentBid, bidLimit, bidTimeLeft, nextAuctionSecs)
		alternativeButton:setText(tr("Bid"))
		alternativeButton:setVisible(true)
		e_guarder:reconnect("alternativeButtonClick", alternativeButton, "onClick", function()
			bidHouse(houseId)
		end)
	end

	if modules.game_textmessage then
		e_guarder:addEvent(function()
			modules.game_textmessage.clearLabel("highCenterLabel")
		end)
	end
end

function _refreshInformationWindowText(houseName, owner, town, size, price, icon, paidUntil, currentBid, bidLimit, bidTimeLeft, nextAuctionSecs)
	p_infoWindowBody:getChildById("icon"):setImageSource("images/" .. icon)
	p_infoWindow:rchild("windowHeader"):setText(houseName)
	p_infoWindow:recursiveGetChildById("sellButton"):setVisible(false)
	p_infoWindow:recursiveGetChildById("owner"):child("value"):setText(owner)
	p_infoWindow:recursiveGetChildById("town"):child("value"):setText(town)
	p_infoWindow:recursiveGetChildById("size"):child("value"):setText(size .. " " .. tr("tiles"))
	p_infoWindow:recursiveGetChildById("price"):child("value"):setText(tr(price / 100) .. " " .. tr("dollars"))
	e_iconExplanation:setVisible(icon == "house_green")

	if currentBid and currentBid > 0 then
		p_infoWindow:recursiveGetChildById("currentBid"):setVisible(true)
		p_infoWindow:recursiveGetChildById("currentBid"):child("value"):setText(tr(currentBid) .. " " .. tr("dollars"))
	else
		p_infoWindow:recursiveGetChildById("currentBid"):setVisible(false)
	end

	local auctionStatusWidget = p_infoWindow:rchild("auctionStatus"):child("value")

	if bidTimeLeft then
		p_infoWindow:rchild("auctionStatus"):setVisible(true)
		e_guarder:release(auctionStatusWidget.event)

		if bidLimit then
			p_infoWindow:recursiveGetChildById("alternativeButton"):disable()
			p_infoWindow:recursiveGetChildById("bidLimit"):setVisible(true)
			p_infoWindow:recursiveGetChildById("bidLimit"):child("value"):setText(tr(bidLimit) .. " " .. tr("dollars"))
		else
			p_infoWindow:recursiveGetChildById("alternativeButton"):enable()
			p_infoWindow:recursiveGetChildById("bidLimit"):setVisible(false)
		end

		if bidTimeLeft == 0 then
			p_infoWindow:recursiveGetChildById("alternativeButton"):disable()

			if nextAuctionSecs then
				auctionStatusWidget.time = g_clock.seconds()
				auctionStatusWidget.event = e_guarder:cycleEvent(function()
					local value = math.max(0, nextAuctionSecs - (g_clock.seconds() - auctionStatusWidget.time))

					cycleTimer(auctionStatusWidget, value)
				end, 100, true)
				auctionStatusWidget.baseText = tr("Starts in %s")
			else
				auctionStatusWidget:setText(tr("Calculating results"))
			end
		else
			auctionStatusWidget.baseText = tr("Ends in %s")
			auctionStatusWidget.time = g_clock.seconds()
			auctionStatusWidget.event = e_guarder:cycleEvent(function()
				local value = math.max(0, bidTimeLeft - (g_clock.seconds() - auctionStatusWidget.time))

				cycleTimer(auctionStatusWidget, value)
			end, 100, true)
		end
	else
		p_infoWindow:rchild("auctionStatus"):setVisible(false)
	end

	p_houseName = houseName
	p_owner = owner
	p_size = size
	p_price = price

	p_infoWindow:recursiveGetChildById("paidUntil"):setVisible(paidUntil ~= nil)

	if paidUntil then
		local day = os.date("%d", paidUntil)
		local month = os.date("%m", paidUntil)
		local year = os.date("%Y", paidUntil)
		local dateInfo = day .. "/" .. tr(month) .. "/" .. year

		p_infoWindow:recursiveGetChildById("paidUntil"):child("value"):setText(dateInfo)
	end

	showInfoWindow()
end

function _onCopyHouseInformation()
	local text

	text = tr("%s. %s owns this house. It has %s tiles and costs %s dollars.", p_houseName, p_owner, p_size, tr(p_price / 100))

	g_window.setClipboardText(text)
end

function cycleTimer(widget, currentTime)
	formatWidgetTime(widget, currentTime < 0 and 0 or currentTime)

	if currentTime <= 0 then
		e_guarder:release(widget.event)

		widget.event = nil
		widget.time = nil
	end
end

function formatWidgetTime(widget, seconds)
	widget:setText(string.format(widget.baseText, formatTime(seconds)))
end

function formatTime(seconds)
	local hours = math.floor(seconds / 3600)

	seconds = seconds - hours * 3600

	local minutes = math.floor(seconds / 60)

	seconds = seconds - minutes * 60

	return string.format("%02d:%02d:%02d", hours, minutes, seconds)
end
