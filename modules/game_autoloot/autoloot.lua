-- chunkname: @/assets/modules/game_autoloot/autoloot.klua

local p_items = {}
local p_itemsFade = {}
local p_specialLoots = {}

function init()
	e_styler = g_styler:fork("autoloot")

	e_styler:import("special_loot")

	e_autolootPanel = e_styler:createWidget("AutolootPanel", g_gameMapPanel)
	e_specialLootPanel = e_styler:createWidget("BackgroundPanel", g_gameRootPanel)
	e_specialLootState = SpecialLootState.None
	e_guarderEvents = guarder.new()
	e_guarderSpecialLoots = guarder.new()
	e_guarder = guarder.new(e_autolootPanel, e_specialLootPanel)

	e_guarder:connect(g_game, "onGameStart", _onGameStart)
	e_guarder:connect(g_game, "onAutoLoot", _onAutoLoot)
	e_guarder:connect(g_game, "onGameEnd", cleanItems)
	e_guarder:connect(g_game, "onGameEnd", hideSpecialLoot)

	if not g_app.isMobile() then
		modules.menu_options.registerOptions(tr("Gameplay"), tr("Game"), e_settings)
	end
end

function terminate()
	if not g_app.isMobile() then
		modules.menu_options.unregisterOptions(tr("Gameplay"), tr("Game"), e_settings)
	end

	e_guarderEvents:destroy()
	e_guarderSpecialLoots:destroy()
	e_guarder:destroy()
end

function cleanItems()
	e_guarderEvents:releaseAll()
	e_autolootPanel:destroyChildren()

	p_items = {}
	p_itemsFade = {}
end

function hideSpecialLoot()
	e_specialLootPanel:hide()
	e_guarderSpecialLoots:releaseAll()
	_resetSpecialLootsWidgets()
	e_specialLootPanel:recursiveCancelTransitions()
end

function showItems()
	if table.empty(p_items) then
		return
	end

	for item in values(p_items) do
		showItem(item.id, item.count)
	end

	p_items = {}

	g_game.playInterfaceSound("loot_01")
end

function showItem(id, count)
	local widgetId = "loot-" .. id
	local item = e_autolootPanel:child(widgetId)

	if not item then
		item = e_styler:createWidget("AutoLootItem", e_autolootPanel)

		item:setId(widgetId)
		item:setItemId(id)
		item:setText(count > 1 and count or "")
	else
		local itemCount = tonumber(item:getText()) or 1

		count = count + itemCount

		item:setText(count)

		if item.fadeOut then
			item.fadeOut:cancel()
		end

		local sourceFontSize = dpunittopixels(item.fontSize)

		item:applyAnimation("font-size", "100ms 2 alternate", OTMLNode.fromTable({
			sourceFontSize,
			sourceFontSize * 1.2
		}))
	end

	item:setItemCount(count)

	if item:getOpacity() ~= 1 then
		item:applyTransition("opacity", 1, string.format("%ss cubic", ItemPreviewTimes.fade / 1000))
	end

	e_guarderEvents:rescheduleEvent(widgetId, function()
		local transition = item:applyTransition("opacity", 0, string.format("%ss cubic", ItemPreviewTimes.fade / 1000))

		transition:setFinishedCallback(function(self, skipped)
			if not skipped then
				self:destroy()
			end
		end)

		item.fadeOut = transition
	end, ItemPreviewTimes.display)
end

function showItemFade(itemId, count, pos)
	local itemWidget = e_styler:createWidget("AutoLootItemFade", g_gameMapPanel)

	itemWidget:setItemId(itemId)
	itemWidget:setItemCount(count)

	local tileSize = g_gameMapPanel:getVisibleDimension()

	TransitionEffectFloat.spawn(itemWidget, function(w, value)
		local centerPos = g_gameMapPanel:getPoint(pos)
		local tileSize = g_gameMapPanel:getTileSize().width
		local widgetSize = math.max(tileSize / 2, 32)
		local rect = {
			x = centerPos.x + (tileSize - widgetSize) / 2,
			y = centerPos.y + (tileSize - widgetSize) / 2 - value * widgetSize,
			width = widgetSize,
			height = widgetSize
		}

		w:setRect(rect)
	end, 0, 1, ItemPreviewTimes.fadeDuration, EaseEquation.Cubic, EaseFunction.Out)

	local transitionEffect = TransitionEffectFloat.spawn(itemWidget, function(w, value)
		w:setOpacity(value)
	end, 1, 0, ItemPreviewTimes.fadeDuration, EaseEquation.Cubic, EaseFunction.InOut)

	transitionEffect:getFirstTransitionEffect():setFinishedCallback(function()
		itemWidget:destroy()
	end)
end

function updateMarginTop(on)
	e_autolootPanel:setOn(on)
end

function _onGameStart()
	g_game.changeAutoLoot(g_settings.getBoolean("autoLoot"))
end

function _onAutoLoot(items)
	if items.specialLoot then
		p_specialLoots = items.rewards

		e_guarder:readdEvent("show-special-items", showSpecialLoots)

		return
	end

	for item in values(items) do
		if not item.count then
			item.count = 1
		end

		local lootItem
		local itemHashPos = item.hashPos

		if itemHashPos then
			p_itemsFade[itemHashPos] = p_itemsFade[itemHashPos] or {}

			table.insert(p_itemsFade[itemHashPos], item)
		else
			lootItem = _.findWhere(p_items, {
				id = item.id
			})

			if lootItem then
				lootItem.count = lootItem.count + item.count
			else
				_.push(p_items, item)
			end
		end
	end

	e_guarder:readdEvent("show-position-items", showLootFade)
	e_guarder:readdEvent("show-items", showItems)
end

function showLootFade()
	if table.empty(p_itemsFade) then
		return
	end

	for hashPos, items in pairs(p_itemsFade) do
		table.sort(items, function(a, b)
			return a.priority < b.priority
		end)

		local promise = promises.new()

		e_guarderEvents:acquire(promise)
		promise:wait(ItemPreviewTimes.timeToSendFirstFadePositionItem)

		for item in ivalues(items) do
			promise:add(function()
				showItemFade(item.id, item.count or 1, item.pos)

				return ItemPreviewTimes.differenceBetweenFades
			end)
		end

		promise:add(function()
			e_guarderEvents:remove(promise)
		end)
		promise:start()
	end

	p_itemsFade = {}
end

function showSpecialLoots()
	if table.empty(p_specialLoots) then
		return
	end

	e_guarderSpecialLoots:releaseAll()
	_resetSpecialLootsWidgets()
	e_specialLootPanel:recursiveCancelTransitions()

	local items = table.copy(p_specialLoots)

	e_specialLootPanel:raiseActivate()
	e_specialLootPanel:setPhantom(false)

	local promise = promises.new()

	e_guarderSpecialLoots:acquire(promise)

	e_specialLootState = SpecialLootState.Opening

	g_game.playInterfaceSound("special_loot_intro")
	promise:wait(140)

	local pointSizeFirstTransition = SPECIAL_LOOT_POINT_SIZE * 0.65

	promise:add(function()
		local pointSizeTransition = string.format("%s %s", pointSizeFirstTransition, pointSizeFirstTransition)

		e_specialLootPanel:applyTransition("background-color", "#000000cc", "1000ms cubic ease-out")
		e_internalPoint:applyTransition("opacity", "0.5", "300ms cubic ease-out")
		e_internalPoint:applyTransition("size", pointSizeTransition, "300ms cubic ease-out")
		e_receivedLabel:applyTransition("opacity", "1", "300ms cubic ease-out")
		e_receivedLabel:applyTransition("margin-bottom", "40sp", "300ms cubic ease-out")
	end)
	promise:wait(200)
	promise:add(function()
		_populateRewardsPanel(items, promise)
	end)
	promise:wait(100)
	promise:add(function()
		e_externalPokeball:applyTransition("opacity", "0.5", "300ms cubic ease-out")
		e_externalPokeball:applyTransition("rotation", "-45", "500ms cubic ease-out")
	end)
	promise:wait(300)
	promise:add(function()
		local pointSizeTransition = string.format("%s %s", pointSizeFirstTransition * 0.8, pointSizeFirstTransition * 0.8)
		local pokeballSizeTransition = string.format("%s %s", SPECIAL_LOOT_POKEBALL_SIZE * 0.8, SPECIAL_LOOT_POKEBALL_SIZE * 0.8)

		e_internalPoint:applyTransition("size", pointSizeTransition, "900ms cubic ease-out")
		e_externalPokeball:applyTransition("size", pokeballSizeTransition, "900ms cubic ease-out")
		e_externalPokeball:applyTransition("opacity", "0.15", "1400ms cubic ease-out")
		e_internalPoint:applyTransition("opacity", "0.15", "1400ms cubic ease-out")
	end)
	promise:wait(1100)
	promise:add(function()
		e_closeLabel:applyTransition("opacity", "1", "300ms cubic ease-out")
		e_closeLabel:applyTransition("margin-top", "60sp", "300ms cubic ease-out")
	end)
	promise:add(function()
		e_specialLootState = SpecialLootState.Waiting
	end)
	promise:start()

	p_specialLoots = {}
end

function _populateRewardsPanel(rewards, parentPromise)
	local promise = promises.new()

	e_guarderSpecialLoots:acquire(promise)

	local rewardsAmount = 0

	if rewards.experiences then
		rewardsAmount = rewardsAmount + #rewards.experiences

		for experience in ivalues(rewards.experiences) do
			promise:add(function()
				local widget = e_styler:createWidget("AttachmentReward", e_rewardsPanel)

				widget.type = "image"

				widget:check()
				widget:rchild("image"):setImageSource(experience.type == "exp" and "images/exp" or "images/expnw")
				widget:setTooltip(tr(experience.value) .. (experience.type == "exp" and " XP" or " NW XP"))
				_applyItemRewardTransition(widget, parentPromise)

				return SPECIAL_LOOT_DELAY_TO_NEXT_ITEMS
			end)
		end
	end

	if rewards.pokemons then
		rewardsAmount = rewardsAmount + #rewards.pokemons

		for pokemon in ivalues(rewards.pokemons) do
			promise:add(function()
				local widget = e_styler:createWidget("AttachmentReward", e_rewardsPanel)
				local image = widget:rchild("image")

				widget.type = "image"

				widget:check()
				widget:setChanged(pokemon.unique)
				image:setImageSource(gameutil.getPokeImage(pokemon.pokedexId, pokemon.shinyId))
				widget:setTooltip(pokemon.name:ucnonspaces())
				_applyItemRewardTransition(widget, parentPromise)

				return SPECIAL_LOOT_DELAY_TO_NEXT_ITEMS
			end)
		end
	end

	if rewards.items then
		rewardsAmount = rewardsAmount + #rewards.items

		for item in ivalues(rewards.items) do
			promise:add(function()
				local widget = e_styler:createWidget("AttachmentReward", e_rewardsPanel)
				local itemWidget = widget:rchild("item")

				widget.type = "item"

				widget:uncheck()
				itemWidget:setItemId(item.itemId)
				widget:setChanged(item.unique)

				local realItem = itemWidget:getItem()

				if realItem:isStackable() then
					itemWidget:setItemCount(item.amount)
				elseif item.amount > 1 then
					itemWidget:setOwnCount(item.amount)
				end

				widget:setTooltip(string.format("%sx %s", item.amount, item.name))
				_applyItemRewardTransition(widget, parentPromise)

				return SPECIAL_LOOT_DELAY_TO_NEXT_ITEMS
			end)
		end
	end

	if rewards.bonuses then
		rewardsAmount = rewardsAmount + #rewards.bonuses

		for bonus in ivalues(rewards.bonuses) do
			promise:add(function()
				local widget = e_styler:createWidget("AttachmentReward", e_rewardsPanel)
				local itemWidget = widget:rchild("item")

				widget.type = "item"

				widget:uncheck()
				itemWidget:setItemId(bonus.itemId)

				local tooltip

				if bonus.message then
					tooltip = bonus.message
				else
					tooltip = string.format("%s (%s)", bonus.name, gameutil.convertTime(bonus.value))
				end

				widget:setTooltip(tooltip)
				_applyItemRewardTransition(widget, parentPromise)

				return SPECIAL_LOOT_DELAY_TO_NEXT_ITEMS
			end)
		end
	end

	local layout = e_rewardsPanel:getLayout()

	if rewardsAmount > SPECIAL_LOOT_MAX_PANEL_REWARDS then
		layout:setAlign(AlignmentFlag.Left)
	else
		layout:setAlign(AlignmentFlag.Center)
	end

	if parentPromise:isForwarded() then
		promise:forward()
	else
		promise:start()
	end
end

function _applyItemRewardTransition(widget, parentPromise)
	local promise = promises.new()

	e_guarderSpecialLoots:acquire(promise)
	promise:add(function()
		widget:applyTransition("opacity", "1", "300ms cubic ease-out")

		local sizeTransition = string.format("%s %s", SPECIAL_LOOT_BACKGROUND_ITEM_WIDTH * 0.8, SPECIAL_LOOT_BACKGROUND_ITEM_HEIGHT * 0.8)

		widget:applyTransition("image-size", sizeTransition, "800ms cubic ease-out")
	end)
	promise:wait(700)

	local child, childTransitionType

	if widget.type == "image" then
		child = widget:rchild("image")
		childTransitionType = "image-color"
	else
		child = widget:rchild("item")
		childTransitionType = "item-color"
	end

	promise:add(function()
		child:applyTransition("opacity", "1", "1100ms cubic ease-out")
	end)
	promise:wait(300)
	promise:add(function()
		child:applyTransition(childTransitionType, "#ffffff", "1100ms cubic ease-out")
	end)

	if parentPromise:isForwarded() then
		promise:forward()
	else
		promise:start()
	end
end

function closeSpecialItems()
	e_specialLootState = SpecialLootState.Closing

	local promise = promises.new()

	e_guarderSpecialLoots:acquire(promise)
	e_specialLootPanel:setPhantom(true)
	g_game.playInterfaceSound("special_loot_ending")
	promise:add(function()
		e_closeLabel:applyTransition("opacity", "0", "300ms cubic ease-out")
		e_closeLabel:applyTransition("margin-top", "40sp", "300ms cubic ease-out")
		e_receivedLabel:applyTransition("opacity", "0", "300ms cubic ease-out")
		e_receivedLabel:applyTransition("margin-bottom", "90sp", "300ms cubic ease-out")
	end)
	promise:wait(200)
	promise:add(function()
		_unpopulateRewardsPanel(promise)
	end)
	promise:wait(500)
	promise:add(function()
		local pokeballSizeTransition = string.format("%s %s", SPECIAL_LOOT_POKEBALL_SIZE, SPECIAL_LOOT_POKEBALL_SIZE)
		local pointSizeTransition = string.format("%s %s", SPECIAL_LOOT_POINT_SIZE * 0.65, SPECIAL_LOOT_POINT_SIZE * 0.65)

		e_internalPoint:applyTransition("size", pointSizeTransition, "900ms cubic ease-out")
		e_externalPokeball:applyTransition("size", pokeballSizeTransition, "900ms cubic ease-out")
		e_externalPokeball:applyTransition("opacity", "0.5", "1400ms cubic ease-out")
		e_internalPoint:applyTransition("opacity", "0.5", "1400ms cubic ease-out")
		e_specialLootPanel:applyTransition("background-color", "alpha", "1000ms cubic ease-out")
	end)
	promise:wait(300)
	promise:add(function()
		e_externalPokeball:applyTransition("rotation", "0", "500ms cubic ease-out")
		e_externalPokeball:applyTransition("opacity", "0", "300ms cubic ease-out")
	end)
	promise:wait(300)
	promise:add(function()
		local pointSizeTransition = string.format("%s %s", SPECIAL_LOOT_POINT_SIZE, SPECIAL_LOOT_POINT_SIZE)

		e_internalPoint:applyTransition("opacity", "0", "300ms cubic ease-out")

		local lastTransition = e_internalPoint:applyTransition("size", pointSizeTransition, "300ms cubic ease-out")

		lastTransition:setFinishedCallback(function()
			e_specialLootPanel:hide()
			e_guarderSpecialLoots:releaseAll()
		end)
	end)
	promise:add(function()
		e_specialLootState = SpecialLootState.None
	end)
	promise:start()
end

function _unpopulateRewardsPanel(parentPromise)
	for child in ivalues(e_rewardsPanel:getChildren()) do
		_unapplyItemRewardTransition(child, parentPromise)
	end
end

function _unapplyItemRewardTransition(widget, parentPromise)
	local promise = promises.new()

	e_guarderSpecialLoots:acquire(promise)

	local child, childTransitionType

	if widget.type == "image" then
		child = widget:rchild("image")
		childTransitionType = "image-color"
	else
		child = widget:rchild("item")
		childTransitionType = "item-color"
	end

	promise:add(function()
		child:applyTransition(childTransitionType, "#000000", "500ms cubic ease-out")
	end)
	promise:wait(300)
	promise:add(function()
		child:applyTransition("opacity", "0", "200ms cubic ease-out")
	end)
	promise:wait(200)
	promise:add(function()
		local sizeTransition = string.format("%s %s", SPECIAL_LOOT_BACKGROUND_ITEM_WIDTH, SPECIAL_LOOT_BACKGROUND_ITEM_HEIGHT)

		widget:applyTransition("image-size", sizeTransition, "800ms cubic ease-out")
		widget:applyTransition("opacity", "0", "300ms cubic ease-out")
	end)

	if parentPromise:isForwarded() then
		promise:forward()
	else
		promise:start()
	end
end

function _resetSpecialLootsWidgets()
	e_specialLootPanel:setPhantom(true)
	e_specialLootPanel:setBackgroundColor("alpha")
	e_closeLabel:setOpacity(0)
	e_closeLabel:setMarginTop("40sp")
	e_rewardsPanel:destroyChildren()
	e_receivedLabel:setOpacity(0)
	e_receivedLabel:setMarginBottom("90sp")
	e_internalPoint:setOpacity(0)
	e_internalPoint:setSize(string.format("%d %d", SPECIAL_LOOT_POINT_SIZE, SPECIAL_LOOT_POINT_SIZE))
	e_externalPokeball:setOpacity(0)
	e_externalPokeball:setMarginTop("-40sp")
	e_externalPokeball:setRotation(0)
	e_externalPokeball:setSize(string.format("%d %d", SPECIAL_LOOT_POKEBALL_SIZE, SPECIAL_LOOT_POKEBALL_SIZE))
end

function onEscapeSpecialLoot()
	if e_specialLootState == SpecialLootState.Opening then
		for promise in pairs(e_guarderSpecialLoots:getObjects()) do
			promise:forward()
		end

		e_specialLootPanel:recursiveForwardTransitions()
	elseif e_specialLootState == SpecialLootState.Waiting then
		closeSpecialItems()
	end
end
