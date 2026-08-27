-- chunkname: @/assets/modules/game_brotherhood/brotherhood.klua

local _onReceiveOpCode, _parseGameContracts, _parseJohtoContracts, p_contractsWindow, p_kantoPanel, p_johtoPanel
local p_opcode = AdditionalExtendedIds.Brotherhood
local p_statusCode = {
	Done = 3,
	NoContract = 2,
	NotDone = 1
}
local p_minimapContracts = {}

function init()
	e_styler = g_styler:fork("brotherhood")
	p_contractsWindow = e_styler:createWidget("BrotherhoodWindow", g_gameRootPanel)
	p_contractsWindowBody = p_contractsWindow:getChildById("windowBody")
	p_kantoPanel = p_contractsWindowBody:rchild("kantoContractsPanel")
	p_johtoPanel = p_contractsWindowBody:rchild("johtoContractsPanel")
	e_guarder = guarder.new(p_contractsWindow)

	e_guarder:connect(g_game, "onGameEnd", onGameEnd)
	e_guarder:connect(g_game, "onToggleFullMap", onToggleFullMap)
	g_game.handleExtended(p_opcode, _onReceiveOpCode)
end

function terminate()
	g_game.unhandleExtended(p_opcode, _onReceiveOpCode)
	e_guarder:destroy()

	if modules.game_minimap then
		_removeAllContractsFromMinimap()
	end
end

function _onReceiveOpCode(params)
	if params.action == "game-contracts" then
		_parseGameContracts(params.cities, params.difficulty, params.contractsDone, params.isDailyDone, params.legendariesDone)
		_parseJohtoContracts(params.johtoInfo)
	elseif params.action == "delete-minimap-contracts" then
		for _, pos in pairs(params.positions) do
			_findAndRemoveMinimapContract(pos)
		end
	elseif params.action == "add-minimap-contracts" then
		_parseMinimapContracts(params.npcs)
	end
end

function _parseGameContracts(contracts, difficulty, contractsDone, isDailyDone, legendarisDone)
	p_kantoPanel:destroyChildren()

	for _, contract in pairs(contracts) do
		local widget

		if contract.status == p_statusCode.NotDone then
			widget = e_styler:createWidget("CityWithContract", p_kantoPanel)

			widget:getChildById("npcName"):setText(contract.npc.name)

			if contract.npc.legendary then
				widget:getChildById("npcName"):setColor("#ff7834")
			end

			local max = contract.npc.balls.max
			local ballsLeft = max - contract.npc.balls.cur + 1
			local ballsPanel = widget:getChildById("ballsPanel")

			for i = 1, max do
				local ball = e_styler:createWidget("Miniball", ballsPanel)

				ball:setOn(i <= ballsLeft)
			end

			widget:getChildById("lastSeenTip"):setText(contract.npc.tip)
			widget:getChildById("outfit"):setOutfit({
				type = contract.npc.outfit.lookType,
				body = contract.npc.outfit.lookBody,
				feet = contract.npc.outfit.lookFeet,
				head = contract.npc.outfit.lookHead,
				legs = contract.npc.outfit.lookLegs,
				addons = contract.npc.outfit.lookAddons
			})
		elseif contract.status == p_statusCode.Done or contract.status == p_statusCode.NoContract then
			widget = e_styler:createWidget("CityNoContract", p_kantoPanel)

			local icon = widget:getChildById("icon")
			local status = widget:getChildById("status")

			if contract.status == p_statusCode.Done then
				icon:check()
				status:setText(status.doneContract)
			elseif isDailyDone then
				icon:change()
				status:setText(status.dailyDone)
			end
		end

		local cityLabel = widget:recursiveGetChildById("cityName")
		local cityName = cityLabel.baseText:format(contract.city:capitalize())

		cityLabel:setText(cityName)

		widget.cityName = contract.city
	end

	local labelDone = p_contractsWindowBody:rchild("labelContractsDone")
	local labelDifficulty = p_contractsWindowBody:rchild("labelDifficulty")
	local labelLegendaries = p_contractsWindowBody:rchild("labelLegendariesDone")

	labelDone:setText(contractsDone)
	labelDifficulty:setText(difficulty)
	labelLegendaries:setText(legendarisDone)
	show()
end

function _parseJohtoContracts(johtoInfo)
	p_johtoPanel:destroyChildren()
	e_johtoTabButton:setVisible(johtoInfo)

	if not johtoInfo then
		return
	end

	local allNpcs = {}

	for _, city in pairs(johtoInfo.citiesInfo) do
		local npc = city.npc

		if npc then
			local priority = npc.done and 1 or 3

			table.insert(allNpcs, {
				priority = priority,
				done = npc.done,
				cityName = city.name,
				npcName = npc.name,
				description = npc.description,
				outfit = npc.outfit,
				pos = npc.pos
			})
		else
			table.insert(allNpcs, {
				priority = 2,
				cityName = city.name
			})
		end
	end

	for _, npc in pairs(johtoInfo.temporaryNpcs) do
		local priority = npc.done and 4 or 5

		table.insert(allNpcs, {
			temporary = true,
			priority = priority,
			done = npc.done,
			npcName = npc.name,
			description = npc.description,
			outfit = npc.outfit,
			cityName = npc.cityName,
			pos = npc.pos
		})
	end

	table.sort(allNpcs, function(a, b)
		return a.priority > b.priority
	end)

	local hasActiveNpc = false

	for _, npc in pairs(allNpcs) do
		local cityName = npc.cityName
		local widget

		if npc.npcName then
			if npc.done then
				widget = e_styler:createWidget("JohtoNoContract", p_johtoPanel)
				widget.addColon = true

				widget:getChildById("npcName"):setText(npc.npcName)

				local icon = widget:getChildById("icon")
				local status = widget:getChildById("status")

				widget:child("acceptContract"):hide()
				icon:check()
				status:setText(status.doneContract)
			else
				widget = e_styler:createWidget("JohtoContract", p_johtoPanel)

				widget:getChildById("npcName"):setText(npc.npcName)
				widget:getChildById("lastSeenTip"):setText(npc.description)
				widget:getChildById("outfit"):setOutfit(npc.outfit)

				hasActiveNpc = true
			end
		else
			widget = e_styler:createWidget("JohtoNoContract", p_johtoPanel)

			local iconAccept = widget:child("acceptContract")

			iconAccept.name = cityName

			iconAccept:show()
			widget:child("icon"):hide()
		end

		widget:child("temporary"):setVisible(npc.temporary)
		_formatCityName(widget, cityName)
	end

	local labelDone = p_contractsWindowBody:rchild("johtoContractsDone")
	local labelDoneWeekly = p_contractsWindowBody:rchild("johtoWeeklyDone")

	labelDone:setText(johtoInfo.totalDefeated)
	labelDoneWeekly:setText(johtoInfo.weeklyDefeated)

	local infoIconWeekly = p_contractsWindowBody:rchild("johtoWeeklyInfoIcon")

	infoIconWeekly:setTooltip(string.format(infoIconWeekly.baseTooltip, johtoInfo.weeklyExtraAmount))
	p_contractsWindowBody:rchild("minimapContractsButton"):setVisible(johtoInfo.hasRadar and hasActiveNpc)

	local cooldownWidget = p_contractsWindowBody:rchild("timeToNextReset")

	if johtoInfo.secondsLeftToReset > 0 then
		_animateCooldown(cooldownWidget, johtoInfo.secondsLeftToReset)
	else
		cooldownWidget:setText("--")
	end
end

function onClickAcceptContract(self)
	local cityName = self.name

	g_game.sendExtended(p_opcode, "accept-contract", cityName)
end

function _formatCityName(widget, cityName)
	local cityLabel = widget:recursiveGetChildById("cityName")
	local cityName = cityLabel.baseText:format(cityName:capitalize())

	if widget.addColon then
		cityName = cityName .. ":"
	end

	cityLabel:setText(cityName)
end

function _animateCooldown(widget, duration)
	local progressRect = widget:child("progressRect")

	progressRect:cancelTransitions()
	progressRect:uncheck()
	progressRect:hide()
	widget:off()

	local timeEnd = duration * 1000 + g_clock.millis()

	progressRect:setPercent(0)

	local transition = progressRect:applyTransition("percent", 100, duration .. "s")

	transition:setValueCallback(function(progress, value)
		if not p_contractsWindow:isVisible() then
			return
		end

		if value >= 100 then
			widget:setText("--")

			return
		end

		value = math.floor(value)

		local milis = timeEnd - g_clock.millis()
		local convertTime = gameutil.convertTimeMillis(milis)

		progress:setText(convertTime)
		progress:setPercent(value)
		widget:setText(gameutil.convertTime(milis / 1000))
	end)
end

function show()
	p_contractsWindow:show()
	p_contractsWindow:raise()
	p_contractsWindow:focus()
end

function onGameEnd()
	close()
	_removeAllContractsFromMinimap()
end

function close()
	p_contractsWindow:hide()
end

function abandonContract(widget)
	local cityName = widget:getParent().cityName

	local function yesFunc()
		g_game.sendExtended(p_opcode, "abandon-contract", cityName)
	end

	local msgBox = UIMessageBox.displayYesNoBox("MessageBox", "xf128", tr("Are you sure you want to abandon %s's contract?", cityName:capitalize()), yesFunc)

	msgBox:setDestroyOnLoseFocus(true)
end

function _addContractToMinimap(npc)
	local pos = npc.pos
	local posHash = string.format("%05d%05d%03d", pos.x, pos.y, pos.z)

	if p_minimapContracts[posHash] then
		return
	end

	local minimap = modules.game_minimap.getMinimapWidget()
	local widget = e_styler:createWidget("JohtoMinimapContract")

	widget.contract = npc
	widget.sourcePos = pos
	widget.isTemporary = true

	widget:child("outfit"):setOutfit(npc.outfit)
	widget:setTooltip(string.format(widget.baseTooltip, npc.cityName, npc.npcName, npc.description))

	p_minimapContracts[posHash] = widget

	local widgetPos = {
		z = 6,
		x = pos.x,
		y = pos.y
	}

	modules.game_minimap.addMultifloorAlternativeWidget(widget, widgetPos, -10)
end

function _findAndRemoveMinimapContract(pos)
	local posHash = string.format("%05d%05d%03d", pos.x, pos.y, pos.z)
	local widget = p_minimapContracts[posHash]

	if widget then
		_removeContractFromMinimap(widget)
	end
end

function _removeAllContractsFromMinimap()
	for _, widget in pairs(p_minimapContracts) do
		_removeContractFromMinimap(widget)
	end
end

function _removeContractFromMinimap(widget)
	local minimap = modules.game_minimap.getMinimapWidget()

	if widget and not widget:isDestroyed() then
		local pos = widget.sourcePos
		local posHash = string.format("%05d%05d%03d", pos.x, pos.y, pos.z)

		widget.pos = {
			x = -1,
			z = -1,
			y = -1
		}

		minimap:removeAlternativeWidget(widget.pos)

		p_minimapContracts[posHash] = nil
	end
end

function _parseMinimapContracts(npcs)
	for _, npc in pairs(npcs) do
		_addContractToMinimap(npc)
	end

	modules.game_minimap.showFullMap(true)
	close()
end

function onClickViewContracts()
	g_game.sendExtended(p_opcode, "minimap-contracts")
end

function onToggleFullMap(visible)
	if not visible then
		_removeAllContractsFromMinimap()
	end
end
