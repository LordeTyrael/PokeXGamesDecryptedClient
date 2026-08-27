-- chunkname: @/assets/modules/game_playertrade/playertrade.klua

local p_counterName

function init()
	e_styler = g_styler:fork("tradewindow")
	e_tradeWindow = e_styler:createWidget("TradeWindow", g_gameRootPanel)
	e_guarder = guarder.new(e_tradeWindow)
	e_counterTradeContainer = e_tradeWindow:recursiveGetChildById("counterTradeContainer")
	e_counterlabel = e_tradeWindow:recursiveGetChildById("counterTradeLabel")
	e_ownTradeContainer = e_tradeWindow:recursiveGetChildById("ownTradeContainer")
	e_ownlabel = e_tradeWindow:recursiveGetChildById("ownTradeLabel")

	e_guarder:connect(g_game, "onOwnTrade", onGameOwnTrade)
	e_guarder:connect(g_game, "onCounterTrade", onGameCounterTrade)
	e_guarder:connect(g_game, "onCloseTrade", onGameCloseTrade)
	e_guarder:connect(g_game, "onGameEnd", onGameCloseTrade)
end

function terminate()
	e_guarder:destroy()
end

function cleanTrade()
	e_counterTradeContainer:destroyChildren()
	e_counterlabel:uncheck()

	p_counterName = nil

	e_waitingLabel:forwardTransitions()
	e_waitingLabel:off()
	e_ownTradeContainer:destroyChildren()
	e_acceptButton:disable()
end

function fillTrade(name, items, counter)
	if e_tradeWindow and not e_tradeWindow:isVisible() then
		cleanTrade()
		e_tradeWindow:show()
		e_tradeWindow:raise()
		e_tradeWindow:focus()
	end

	local tradeContainer, label

	if counter then
		tradeContainer = e_counterTradeContainer
		label = e_counterlabel

		label:check()
		label:setText(string.format(label.baseText, name))
		e_acceptButton:enable()

		p_counterName = name

		g_game.playInterfaceSound(#items == 1 and "drop_01" or "drop_04")
	else
		tradeContainer = e_ownTradeContainer
		label = e_ownlabel
	end

	tradeContainer:applyAnimation("border-color", "1s 1", OTMLNode.fromTable({
		colortostring(Color.fromAlias("pallet-blue-idle")),
		"alpha"
	}))

	for index, item in ipairs(items) do
		local itemWidget = e_styler:createWidget("TradeItem", tradeContainer)

		itemWidget:setItem(item)
		itemWidget:setVirtual(true)

		itemWidget.lookInfos = {
			counter = counter,
			index = index
		}

		function itemWidget.onClick()
			g_game.inspectTrade(counter, index - 1)
		end
	end
end

function acceptTrade()
	g_game.acceptTrade()
	e_acceptButton:disable()

	if p_counterName then
		e_waitingLabel:on()
		e_waitingLabel:applyTransition("text", string.format(e_waitingLabel.baseText, p_counterName), "1s,1ms")
	end
end

function onGameOwnTrade(name, items)
	fillTrade(name, items, false)
end

function onGameCounterTrade(name, items)
	fillTrade(name, items, true)
end

function onGameCloseTrade()
	e_tradeWindow:hide()
end
