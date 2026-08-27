-- chunkname: @/assets/modules/game_market/history.klua

local _formatWidgetText, _updateHistoryPanel, p_historyPanel, p_historyTabBar, p_historyData, p_requestHistoryData

function initHistoryPanel(tabBar)
	e_styler:import("history")

	p_historyPanel = e_styler:createWidget("HistoryPanel", tabBar:getContentWidget())
	p_historyTabBar = p_historyPanel:rchild("historyTabBar")
end

function cleanHistoryPanel()
	p_historyData = nil
	p_requestHistoryData = nil

	local contentPanel = p_historyPanel:recursiveGetChildById("content")

	contentPanel:destroyChildren()
	contentPanel:setText(tr("No transactions registered"))
end

function setupHistoryData(history, requestHistory)
	p_historyData = history
	p_requestHistoryData = requestHistory

	local focusedChild = p_historyTabBar:getFocusedChild()

	_updateHistoryPanel(focusedChild)
end

function _updateHistoryPanel(focusedTab)
	if not p_historyPanel or not focusedTab then
		return
	end

	local tabId = focusedTab:getId()
	local contentPanel = p_historyPanel:rchild("content")

	contentPanel:destroyChildren()

	local currentData

	if tabId == "requests" then
		currentData = p_requestHistoryData
	else
		currentData = p_historyData
	end

	contentPanel:clearText()

	if not currentData or table.empty(currentData) then
		contentPanel:setText(tr("No transactions registered"))

		return
	end

	table.sort(currentData, function(a, b)
		return a.date > b.date
	end)

	for data in ivalues(currentData) do
		local thingName = string.len(data.pokemonName or "") == 0 and data.itemName or data.pokemonName

		if thingName then
			local label = e_styler:createWidget("Label", contentPanel)
			local text = _formatWidgetText(data, thingName)

			label:setText(text)
		end
	end
end

function _formatWidgetText(data, name)
	local text = os.date("%d/%m/%Y - ", data.date)

	if data.bought then
		text = text .. tr("You bought")
	else
		text = text .. tr("You sold")
	end

	text = text .. string.format(" %d %s ", data.amount, name)

	if data.price then
		text = text .. tr("for %s dollars each.", tr(data.price))
	elseif data.offer then
		text = text .. tr("on an offer.")
	end

	return text
end

function onChildFocusChange(self, focusedChild, oldFocusedChild)
	if not focusedChild then
		return
	end

	_updateHistoryPanel(focusedChild)
end
