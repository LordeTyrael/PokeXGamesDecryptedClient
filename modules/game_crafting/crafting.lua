-- chunkname: @/assets/modules/game_crafting/crafting.klua

CraftExtended = AdditionalExtendedIds.Crafting
CraftExtended2 = AdditionalExtendedIds.Crafting2
e_skill = 0
e_skillProgress = 0
e_rank = "E"
e_diamondDustTime = 0
e_craftList = {}
e_profressionId = 0
e_craftingName = nil
e_workshopName = nil
e_showTabs = nil
e_forceShowSkill = nil
e_playerItemList = {}
e_currentMaxCraftCount = 0
e_rowsByMaterialId = {}
e_tabNames = GenericRanks
s_favorites = {}

local p_waitingMaterialResponse = false
local s_showOnlyCraftable = false
local p_showOnlyCraftable
local p_isInMinigame = false

function init()
	g_game.handleExtended(CraftExtended, _parseOpcode)
	g_game.handleExtended(CraftExtended2, _parseOpcode)

	e_styler = g_styler:fork("crafting")

	e_styler:import("craftconfirm")

	e_craftConfirmWindow = e_styler:createWidget("CraftConfirmWindow", g_gameRootPanel)
	e_craftWindow = e_styler:createWidget("CraftWindow", g_gameRootPanel)
	e_itemsPanel = e_craftWindow:rchild("itemsPanel")
	e_tabsPanel = e_craftWindow:getChildById("tabs")
	e_takeButton = e_craftWindow:getChildById("takeButton")
	e_craftButton = e_craftWindow:getChildById("craftButton")
	e_accelButton = e_craftWindow:getChildById("accelButton")
	e_professionImage = e_craftWindow:getChildById("professionImage")
	e_tabRadioGroup = UIRadioGroup.create()
	e_tabRadioGroup.onSelectionChange = _updateRankCraftList

	_.each(e_tabsPanel:getChildren(), function(i, w)
		e_tabRadioGroup:addWidget(w)
	end)
	e_craftConfirmWindow:bindKeyDown("Enter", function()
		doCraft()

		return true
	end)
	e_craftConfirmWindow:bindKeyDown("NumpadEnter", function()
		doCraft()

		return true
	end)

	e_itemsPanel.onChildFocusChange = _updateFocusedRow

	e_itemsPanel:bindKeyPress("Up", function()
		e_itemsPanel:focusPreviousChild(FocusReason.Keyboard)
		e_itemsPanel:ensureChildVisible(e_itemsPanel:getFocusedChild())
	end)
	e_itemsPanel:bindKeyPress("Down", function()
		e_itemsPanel:focusNextChild(FocusReason.Keyboard)
		e_itemsPanel:ensureChildVisible(e_itemsPanel:getFocusedChild())
	end)
	e_itemsPanel:bindKeyDown("Enter", doAction)
	e_itemsPanel:bindKeyDown("NumpadEnter", doAction)
	e_itemsPanel:bindKeyPress("Ctrl+Tab", function()
		e_tabRadioGroup:selectNextWidget()

		return true
	end)
	e_itemsPanel:bindKeyPress("Ctrl+Shift+Tab", function()
		e_tabRadioGroup:selectPreviousWidget()

		return true
	end)
	e_itemsPanel:recursiveFocus(FocusReason.Keyboard)

	e_guarder = guarder.new(e_craftWindow, e_craftConfirmWindow, e_tabRadioGroup)

	e_guarder:connect(g_game, "onGameEnd", hide)
	e_guarder:connect(LocalPlayer, "onPositionChange", hide)
	e_guarder:connect(g_game, "onItemCount", _onItemCount)

	s_favorites = g_settings.getTable("crafting-favorites") or {}

	e_craftWindow:bindKeyPress("Tab", function()
		if not e_searchText:isFocused() then
			e_searchText:focus()
		else
			e_searchText:unfocus()
		end
	end)

	if gameutil.isDevServer() then
		e_craftConfirmWindow:rchild("createItems"):show()
	end

	p_showOnlyCraftable = e_craftWindow:rchild("hideCrafts")

	e_guarder:connect(g_game, "onGameStart", loadShowOnlyCraftableSettings)
	e_guarder:connect(g_game, "onGameEnd", saveShowOnlyCraftableSettings)

	if g_game.isOnline() then
		loadShowOnlyCraftableSettings()
	end
end

function terminate()
	g_game.unhandleExtended(CraftExtended)
	g_game.unhandleExtended(CraftExtended2)
	g_settings.set("crafting-favorites", s_favorites)
	e_guarder:destroy()
end

function show()
	e_craftWindow:show()
	e_craftWindow:raise()
	e_craftWindow:focus()
	e_craftConfirmWindow:hide()
	_updateProgresses()
	e_guarder:recycleEvent("update-event", _updateProgresses, 100)

	p_isInMinigame = false
end

function hide()
	e_searchText:unfocus()
	e_searchText:clearText()
	e_craftWindow:hide()
	e_craftConfirmWindow:hide()
	e_guarder:release("update-event")

	p_isInMinigame = false
end

function _onItemCount(itemId, count)
	if not e_rowsByMaterialId[itemId] or not e_craftWindow:isVisible() and not p_isInMinigame then
		return
	end

	for row in ivalues(e_rowsByMaterialId[itemId]) do
		local playerAmount = count
		local materialsPanel = row:getChildById("materials")

		if materialsPanel then
			for material in ivalues(materialsPanel:getChildren()) do
				if material:getItemId() == itemId then
					local materialCount = material:getOwnCount()

					if playerAmount < materialCount then
						material:setColor("pallet-red-idle")
					else
						material:setColor("white")
					end

					playerAmount = playerAmount - materialCount
				end
			end
		end
	end

	if count > 65000 and e_craftConfirmWindow.craft then
		local opcode = e_craftingName and CraftExtended2 or CraftExtended

		g_game.sendExtended(opcode, "request-materials", e_craftConfirmWindow.craft.itemId)

		return
	end

	if not e_craftConfirmWindow:isVisible() or not e_craftConfirmWindow.craft then
		return
	end

	if e_playerItemList[itemId] then
		e_playerItemList[itemId] = count
	end

	local craft = e_craftConfirmWindow.craft

	_calculateMaxCraft(craft)

	local materialsPanel = e_craftConfirmWindow:getChildById("materials")

	for _, materialItem in pairs(materialsPanel:getChildren()) do
		if materialItem:getItemId() == itemId then
			local materialCount = materialItem:getOwnCount()

			if count < materialCount then
				materialItem:setColor("pallet-red-idle")
			else
				materialItem:setColor("white")
			end

			count = count - materialCount
		end
	end
end

function _updateFocusedRow()
	local row = e_itemsPanel:getFocusedChild()

	if not row or row.completed then
		e_takeButton:hide()
		e_craftButton:hide()
		e_accelButton:hide()
	else
		e_takeButton:setVisible(row.ready and row.ready > 0)

		local showCraftButton
		local unfinishedByTime = row.elapsed and row.elapsed < row.totalTime

		showCraftButton = (not row.craft or not row.craft.blocked or false) and (not unfinishedByTime or false) and true

		e_craftButton:setVisible(showCraftButton)
		e_accelButton:setVisible(unfinishedByTime)
	end
end

local function _formatTime(secs)
	local t = ""
	local d, h, m, s = math.floor(secs / 86400), math.floor(secs % 86400 / 3600), math.floor(secs % 86400 % 3600 / 60), math.floor(secs % 86400 % 3600 % 60)

	if secs >= 86400 then
		t = string.format("%dd", d)

		if h > 0 then
			t = t .. string.format(" %dh", h)
		end
	elseif secs >= 3600 then
		t = string.format("%dh", h)

		if m > 0 then
			t = t .. string.format(" %dm", m)
		end
	elseif secs >= 60 then
		t = string.format("%dm", m)

		if s > 0 then
			t = t .. string.format(" %ds", s)
		end
	else
		t = string.format("%ds", s)
	end

	return t
end

function _updateCraftList()
	e_itemsPanel:setLayoutUpdatesEnabled(false)
	e_itemsPanel:destroyChildren()
	_.each(e_craftList, function(rank, rankCrafts)
		_.each(rankCrafts, function(i, craft)
			local row = e_styler:createWidget("ProfessionItemRowPlaceholder", e_itemsPanel)

			row.craft = craft
			row.rank = rank
			row.specialization = craft.specialization
			row.totalTime = 0
			row.started = 0
			row.elapsed = 0
			row.taken = 0
			row.total = 0
			row.ready = 0
			row.time = 0
			row.searchText = string.format("%s-%s", craft.name:utf8lower(), string.utf8lower(craft.desc or ""))
			row.priority = _getItemPriority(row)

			if craft.desc then
				row:setTooltip(craft.desc)
			end

			row:setId(craft.name)

			local materialCount = #craft.materials

			if materialCount > MATERIAL_PANEL_DEFAULT_ITEMS then
				local additionalRows = math.ceil((materialCount - MATERIAL_PANEL_DEFAULT_ITEMS) / MATERIAL_PANEL_DEFAULT_COLUMNS)

				row:setHeight(row:getHeight() + MATERIAL_ITEM_SIZE * additionalRows)
			end

			row:setCustomState("favorited", _isFavorited(craft.itemId))

			row.craftIndex = row:getIndex()
		end)
	end)
	_.each(e_tabsPanel:getChildren(), function(i, w)
		w:setVisible(e_showTabs)
	end)

	if e_showTabs then
		local rankIndex = _.find(RankNames, e_rank)

		_.each(e_tabsPanel:getChildren(), function(i, w)
			local tabText = e_tabNames[w:getId()]

			if not e_craftingName then
				w:setEnabled(i <= rankIndex)
				w:setText(tabText)

				return
			end

			if not tabText then
				w:setVisible(false)

				return
			end

			w:setText(tabText)
			w:setEnabled(true)
		end)
	end

	e_tabRadioGroup:selectWidget(e_tabsPanel:getChildById(e_rank))
	e_searchText:setChecked(not e_showTabs)
	_sortItems()
	e_itemsPanel:setLayoutUpdatesEnabled(true)
	_updateRankCraftList()
	_updateFocusedRow()
end

function _updateRankCraftList()
	local rank = e_tabRadioGroup:getSelectedWidget()

	if rank then
		e_itemsPanel:focusChild(nil)
		e_craftWindow:getChildById("scrollBar"):reset()

		local searchFilter = e_searchText:getText():utf8lower()

		_.each(e_itemsPanel:getChildren(), function(i, row)
			local searchCondition = searchFilter == "" or string.find(row.searchText, searchFilter, 1, true)

			row:setVisible(rank and row.rank == rank:getId() and searchCondition)
		end)
		showOnlyCraftable(s_showOnlyCraftable)
	end
end

function _updateSkills(dontShowSkills)
	local professionName = e_craftingName or ProfessionImages[e_profressionId]
	local path = professionName:lower()

	if e_craftingName and e_craftingName:lower() == "lugiaorder" then
		path = "tailoring"
	end

	local imagePath = "/assets/images/professions/" .. path

	if g_resources.guessFileExists(imagePath, "png") then
		e_professionImage:enable()
		e_professionImage:setImageSource("/assets/images/professions/" .. path)
	else
		e_professionImage:disable()
	end

	local skillLabel = e_craftWindow:getChildById("skillLabel")
	local skillValueLabel = e_craftWindow:getChildById("skill")
	local skillProgressBar = e_craftWindow:getChildById("skillProgress")
	local skillProgressLabel = e_craftWindow:getChildById("skillProgressLabel")

	if not e_craftingName or e_forceShowSkill then
		skillValueLabel:setText(e_skill)
		skillProgressBar:setPercent(e_skillProgress)
		skillProgressLabel:setText(string.format("%0.2f%%", e_skillProgress))
	end

	if dontShowSkills then
		skillLabel:setVisible(false)
		skillValueLabel:setVisible(false)
		skillProgressBar:setVisible(false)
		skillProgressLabel:setVisible(false)

		return
	end

	local craftName = e_craftingName

	if e_forceShowSkill then
		craftName = nil
	end

	skillLabel:setVisible(craftName == nil)
	skillValueLabel:setVisible(craftName == nil)
	skillProgressBar:setVisible(craftName == nil)
	skillProgressLabel:setVisible(craftName == nil)
end

function _updateProgresses()
	local rows = _.select(e_itemsPanel:getChildren(), function(i, row)
		return row.crafting and row.elapsed <= row.totalTime
	end)

	_.each(rows, function(i, row)
		_updateProgress(row)
	end)
end

function _updateProgress(row)
	local progressBar = row:getChildById("progress")
	local progressLabel = row:getChildById("progressLabel")
	local craftAnim = row:getChildById("craftAnim")
	local elapsed = math.min(row.elapsed + (g_clock.millis() - row.started), row.totalTime)

	row.crafted = math.floor(elapsed / row.time)

	local text = ""

	if elapsed < row.totalTime then
		local percent = math.min(elapsed * 100 / row.totalTime, 100)
		local s = (row.totalTime - elapsed) / 1000

		row.ready = row.crafted - row.taken
		row.finished = false
		text = string.format("%.01f%%  ETA %s", percent, _formatTime(s))

		if progressBar then
			progressBar:setPercent(percent)
		end
	else
		if progressBar then
			progressBar:setPercent(100)
		end

		text = "100%"
		row.ready = row.total - row.taken
		row.elapsed = row.totalTime
		row.finished = row.totalTime > 0
	end

	if row.ready > 0 then
		text = row.crafted .. " (" .. row.ready .. ") / " .. row.total .. " - " .. text
	else
		text = row.crafted .. " / " .. row.total .. " - " .. text
	end

	if progressLabel then
		progressLabel:setText(text)
	end

	if elapsed < row.totalTime then
		row:setChanged(true)

		if progressBar then
			progressBar:show()
		end

		if craftAnim then
			craftAnim:setChanged(false)
			craftAnim:show()
		end

		if progressLabel then
			progressLabel:show()
		end
	elseif row.taken < row.total then
		row:setChanged(true)

		if progressBar then
			progressBar:show()
		end

		if craftAnim then
			craftAnim:setChanged(true)
			craftAnim:show()
		end

		if progressLabel then
			progressLabel:show()
		end

		row.elapsed = row.totalTime
	else
		row:setChanged(false)

		if progressBar then
			progressBar:hide()
		end

		if craftAnim then
			craftAnim:hide()
		end

		if progressLabel then
			progressLabel:hide()
		end
	end

	if row.craft.canCraftCount then
		local hasCompletedCraft = row.craft.canCraftCount == 0

		if hasCompletedCraft and not row.crafting then
			row.completed = hasCompletedCraft

			local completedOverlay = row:child("completedOverlay")

			if completedOverlay then
				completedOverlay:setVisible(hasCompletedCraft)
			end

			if hasCompletedCraft then
				local maxCraftCount = row.craft.maxCraftCount
				local nameLabel = row:getChildById("itemName")

				if nameLabel then
					nameLabel:setText(string.format("%s (%s/%s)", row.craft.name, maxCraftCount, maxCraftCount))
				end

				row:setFocusable(false)
				row:check()
				e_itemsPanel:focusChild(nil)
			end
		else
			local craft = row.craft
			local nameLabel = row:getChildById("itemName")

			if nameLabel then
				nameLabel:setText(string.format("%s (%s/%s)", craft.name, craft.maxCraftCount - craft.canCraftCount, craft.maxCraftCount))
			end
		end

		local limitType = row.craft.maxCraftCountType
		local limitTypeIcon = row:child("limitIcon")

		if limitType and limitTypeIcon then
			local tooltip = TooltipByLimitType[limitType] and string.format(TooltipByLimitType[limitType], row.craft.maxCraftCount)

			limitTypeIcon:setTooltip(tooltip)
		end
	end

	if row == e_itemsPanel:getFocusedChild() then
		_updateFocusedRow()
	end
end

function refresh(itemId, taken, crafted, total, elapsed, totalTime, time, rank, canCraftCount, isCrafting)
	local rows = _.select(e_itemsPanel:getChildren(), function(i, row)
		return row.craft.itemId == itemId
	end)

	if not rows then
		return
	end

	local needSortItems = false

	for _, row in ipairs(rows) do
		if not rank or row.rank == rank then
			local craft = row.craft
			local progressBar = row:getChildById("progress")
			local craftAnim = row:getChildById("craftAnim")

			row.elapsed = elapsed
			row.totalTime = totalTime
			row.time = time
			row.started = g_clock.millis()
			row.taken = taken
			row.crafted = crafted
			row.total = total
			row.crafting = isCrafting

			if canCraftCount then
				craft.canCraftCount = canCraftCount
			end

			local wasCompleted = row.completed

			_updateProgress(row)

			if row.completed and not wasCompleted then
				needSortItems = true
			end

			row.priority = _getItemPriority(row)

			if row.crafted - row.taken ~= 0 then
				needSortItems = true
			end
		end
	end

	if needSortItems then
		_sortItems()
	end
end

function doAction()
	if e_takeButton:isVisible() then
		doTake()
	elseif e_accelButton:isVisible() then
		doAccel()
	else
		doConfirmCraft()
	end

	return true
end

function doConfirmCraft()
	if p_waitingMaterialResponse then
		return
	end

	e_craftConfirmWindow:hide()

	local row = e_itemsPanel:getFocusedChild()

	if not row then
		return
	end

	local craft = row.craft

	if string.find(craft.name, "Workshop") then
		local function yesFunc()
			sendCraft(craft.itemId, 1)
		end

		local msgBox = UIMessageBox.displayYesNoBox("MessageBox", "xf128", tr("Are you sure you want to craft %s?", craft.name), yesFunc)

		msgBox:setDestroyOnLoseFocus(true)

		return
	end

	e_craftConfirmWindow.craft = nil

	e_craftConfirmWindow:getChildById("item"):setItemId(craft.itemId)
	e_craftConfirmWindow:getChildById("desc"):setText(craft.name)
	e_craftConfirmWindow:getChildById("item"):setOwnCount(craft.units)
	e_craftConfirmWindow:getChildById("count"):setValue(1)
	e_craftConfirmWindow:getChildById("count"):child("spinBox"):clearText()

	e_craftConfirmWindow.craft = craft

	local opcode = e_craftingName and CraftExtended2 or CraftExtended

	g_game.sendExtended(opcode, "request-materials", craft.itemId)

	p_waitingMaterialResponse = true
end

function updateConfirmCraftDesc()
	local craft = e_craftConfirmWindow.craft

	if not craft then
		return
	end

	local countWidget = e_craftConfirmWindow:getChildById("count")
	local count = countWidget:getValue()
	local totalUnits = craft.units * count
	local totalTime = _formatTime(craft.time * count / 1000)
	local text = tr("Total units: %d\nTotal craft time: %s", totalUnits, totalTime)

	e_craftConfirmWindow:getChildById("craftDesc"):setText(text)

	local item = e_craftConfirmWindow:getChildById("item"):getItem()
	local maximum = item:isStackable() and 1000 or 100

	if craft.canCraftCount then
		maximum = math.min(craft.canCraftCount, maximum)
	end

	countWidget:setMaximum(maximum)

	local luckyBonusItem = e_craftConfirmWindow:getChildById("luckyBonusItem")
	local craftDescLabel = e_craftConfirmWindow:getChildById("craftDesc")

	if craft.luckyBonusItem then
		luckyBonusItem:setItemId(craft.luckyBonusItem)
		luckyBonusItem:show()
		e_craftConfirmWindow:getChildById("luckyItemSwitch"):show()
		craftDescLabel:unchange()
	else
		luckyBonusItem:hide()
		e_craftConfirmWindow:getChildById("luckyItemSwitch"):hide()
		craftDescLabel:change()
	end

	local materials = table.recursivecopy(craft.materials)

	for _, material in ipairs(materials) do
		material.count = material.count * count
	end

	local materialsPanel = e_craftConfirmWindow:getChildById("materials")

	for _, materialItem in pairs(materialsPanel:getChildren()) do
		materialItem:clearItem()
		materialItem:clearText()
		materialItem:setOwnCount(0)
	end

	local playerMaterialsCount = table.recursivecopy(e_playerItemList)

	for i, material in ipairs(materials) do
		local materialItem = materialsPanel:getChildByIndex(i)
		local materialItemId = material.itemId

		materialItem:setItemId(materialItemId)
		materialItem:setOwnCount(material.count)

		if material.count >= 10000 then
			local text = gameutil.formatThousands(material.count)

			materialItem:setShowCount(false)
			materialItem:setText(text)
		else
			materialItem:setShowCount(true)
		end

		materialItem.name = material.name

		if playerMaterialsCount[materialItemId] < material.count then
			materialItem:setColor("pallet-red-idle")
		else
			materialItem:setColor("white")
		end

		playerMaterialsCount[materialItemId] = playerMaterialsCount[materialItemId] - material.count
	end
end

function doCraft()
	if not e_craftConfirmWindow.craft then
		return
	end

	local itemId = e_craftConfirmWindow.craft.itemId
	local count = e_craftConfirmWindow:getChildById("count"):getValue()

	sendCraft(e_craftConfirmWindow.craft.itemId, count)
	e_craftConfirmWindow:hide()
end

function doCraftMax()
	if not e_craftConfirmWindow.craft then
		return
	end

	local craft = e_craftConfirmWindow.craft
	local itemId = e_craftConfirmWindow.craft.itemId
	local message = tr("Are you sure you want to craft %dx of this item?", e_currentMaxCraftCount)

	local function yes()
		sendCraft(e_craftConfirmWindow.craft.itemId, e_currentMaxCraftCount)
	end

	local e_msgBox = UIMessageBox.displayYesNoBox("MessageBox", "xf128", message, yes)

	e_msgBox:setDestroyOnLoseFocus(true)
	e_craftConfirmWindow:hide()
end

function doAccel()
	local row = e_itemsPanel:getFocusedChild()

	if not row then
		return
	end

	local craft = row.craft
	local elapsed = math.min(row.elapsed + (g_clock.millis() - row.started), row.totalTime)
	local remaining = row.totalTime - elapsed
	local price = math.ceil(remaining / e_diamondDustTime)
	local message = tr("This will cost %d diamond dusts, are you sure that you want to accelerate the crafting of '%s'?", price, craft.name)

	local function yes()
		sendAccelerate(craft.itemId)
	end

	local e_msgBox = UIMessageBox.displayYesNoBox("MessageBox", "xf128", message, yes)

	e_msgBox:setDestroyOnLoseFocus(true)
end

function doTake()
	local row = e_itemsPanel:getFocusedChild()

	if not row then
		return
	end

	local craft = row.craft

	local function yes()
		sendTake(craft.itemId)

		row.ready = 0
		row.priority = _getItemPriority(row)

		_sortItems()
	end

	if e_canCollectHere == false then
		g_game.displayYesNoBox(tr("You are not in an area where you can collect your craft. Your item will be sent to your depot. Are you sure you want to collect it right now?"), yes, nil, true)
	else
		sendTake(craft.itemId)

		row.ready = 0
		row.priority = _getItemPriority(row)

		_sortItems()
	end
end

function _parseOpcode(args)
	if args.action == "show" then
		e_rank = args.rank
		e_diamondDustTime = args.diamondDust * 1000
		e_craftingName = args.craftingName
		e_forceShowSkill = args.forceShowSkill
		e_tabNames = args.tabNames or GenericRanks
		e_showTabs = args.tabNames and true or not args.craftingName

		_updateSkills(args.e_craftingName and true)

		e_canCollectHere = args.canCollect

		_updateCraftList()
		e_hideCraftsSkill:setVisible(e_craftingName == nil or e_forceShowSkill)
		e_hideCraftsSkillIcon:setVisible(e_craftingName == nil or e_forceShowSkill)

		p_waitingMaterialResponse = false

		show()
	elseif args.action == "items" then
		local rank = args.rank

		if args.craftingName and (not e_workshopName or e_workshopName ~= args.craftingName) then
			e_workshopName = args.craftingName
			e_craftList = {}
			e_rowsByMaterialId = {}
		end

		e_craftList[rank] = _.map(args.craftList, function(i, c)
			local units = tonumber(c[2]:match("%s*%((%d+)x%)%s*$"))

			if units == nil or units == 0 then
				units = 1
			end

			return {
				itemId = c[1],
				name = c[2],
				desc = c[3],
				skill = c[4],
				time = c[5],
				units = units,
				materials = _.map(c[6], function(j, m)
					return {
						name = m[1],
						itemId = m[2],
						count = m[3],
						unitPrice = m[4]
					}
				end),
				serverItemId = c[7],
				unique = c[8],
				expIcon = c[9],
				luckyBonusItem = c[10],
				specialization = c[11],
				hasDiamondAsRecipe = c[12],
				blocked = c[13],
				maxCraftCount = c[14],
				maxCraftCountType = c[15]
			}
		end)
	elseif args.action == "skills" then
		e_skill = args.skill
		e_skillProgress = args.skillProgress
		e_profressionId = args.professionId
		g_localPlayer.professionSkill = e_skill
		g_localPlayer.professionPercent = args.skillProgress
		g_localPlayer.professionName = ProfessionNames[e_profressionId]
		g_localPlayer.originalProfessionName = OriginalProfessionNames[e_profressionId]

		if args.specializationId ~= 0 then
			g_localPlayer.specializationName = SpecializationNames[args.specializationId]
			g_localPlayer.originalSpecializationName = OriginalSpecializationNames[args.specializationId]
		else
			g_localPlayer.specializationName = nil
			g_localPlayer.originalSpecializationName = nil
		end

		emit(LocalPlayer, "onProfessionInfo", g_localPlayer)
		_updateSkills()
		_updateSkillColor()
	elseif args.action == "hide" then
		hide()

		if args.isInMinigame then
			p_isInMinigame = args.isInMinigame
		end
	elseif args.action == "open" then
		show()
	elseif args.action == "refresh" then
		refresh(args.itemId, args.taken, args.crafted, args.total, args.elapsed, args.totalTime, args.time, args.rank, args.canCraftCount, args.isCrafting)
	elseif args.action == "show-confirm-craft" then
		p_waitingMaterialResponse = false

		_showConfirmCraft(args)
	end
end

function sendTake(itemId)
	local opcode = e_craftingName and CraftExtended2 or CraftExtended

	g_game.sendExtended(opcode, "take", itemId)
end

function sendCraft(itemid, count)
	e_craftConfirmWindow.craft = nil

	local opcode = e_craftingName and CraftExtended2 or CraftExtended

	g_game.sendExtended(opcode, "craft", itemid, count, e_luckyItemSwitch:isChecked())
end

function sendAccelerate(itemId)
	local opcode = e_craftingName and CraftExtended2 or CraftExtended

	g_game.sendExtended(opcode, "accelerate", itemId)
end

function onItemFirstDraw(self)
	self:mergeStyle(e_styler:getStyle("ProfessionItemRow"))
	self:setLayoutUpdatesEnabled(false)

	local dummyRow = e_styler:createWidget("ProfessionItemRow")

	dummyRow:getLayout():disableUpdates()

	for child in ivalues(dummyRow:getChildren()) do
		child:setParent(self, true)
	end

	dummyRow:destroy()
	self:setLayoutUpdatesEnabled(true)

	local craft = self.craft

	self:getChildById("item"):setItemId(craft.itemId)

	if craft.units > 1 then
		self:getChildById("item"):setOwnCount(craft.units)
	end

	local nameLabel = self:getChildById("itemName")

	nameLabel:setText(craft.name)

	local requiredDescLabel = self:getChildById("requiredDesc")

	requiredDescLabel:setTooltip(tr("Skill %d", craft.skill))
	requiredDescLabel:setText(craft.skill)
	requiredDescLabel:setChanged(craft.skill > e_skill)
	requiredDescLabel:setVisible(e_craftingName == nil or e_forceShowSkill)

	local craftDescLabel = self:getChildById("craftDesc")
	local craftTime = _formatTime(craft.time / 1000)

	craftDescLabel:setTooltip(tr("Craft time: %s", craftTime))
	craftDescLabel:setText(craftTime)

	local isUniqueWidget = self:getChildById("uniqueItem")

	isUniqueWidget:setVisible(craft.unique)

	local expIconWidget = self:getChildById("expIcon")

	expIconWidget:setVisible(craft.expIcon)

	local needChangeExpIcon = craft.expIcon and craft.expIcon == "higher"

	expIconWidget:setChanged(needChangeExpIcon)

	local blockedWidget = self:getChildById("blockedIcon")

	blockedWidget:setVisible(craft.blocked)

	local limitWidget = self:getChildById("limitIcon")

	limitWidget:setVisible(craft.maxCraftCountType)

	local totalPrice = 0
	local materialsPanel = self:getChildById("materials")
	local materialCount = #craft.materials

	if materialCount > MATERIAL_PANEL_DEFAULT_ITEMS then
		local additionalRows = math.ceil((materialCount - MATERIAL_PANEL_DEFAULT_ITEMS) / MATERIAL_PANEL_DEFAULT_COLUMNS)
		local additionalHeight = MATERIAL_ITEM_SIZE * additionalRows

		materialsPanel:setHeight(materialsPanel:getHeight() + additionalHeight)
	end

	local playerMaterialsCount = g_game.getItemsCount()

	for _, material in ipairs(craft.materials) do
		local materialItem = e_styler:createWidget("MaterialItem", materialsPanel)

		if e_rowsByMaterialId[material.itemId] then
			table.insert(e_rowsByMaterialId[material.itemId], self)
		else
			e_rowsByMaterialId[material.itemId] = {
				self
			}
		end

		materialItem:setItemId(material.itemId)
		materialItem:setOwnCount(material.count)

		if not playerMaterialsCount[material.itemId] or playerMaterialsCount[material.itemId] < material.count then
			materialItem:setColor("pallet-red-idle")
		else
			materialItem:setColor("white")
		end

		local tooltip = material.count .. " " .. material.name:ucwords()

		if material.unitPrice and material.unitPrice > 0 then
			local price = material.unitPrice * material.count

			tooltip = tooltip .. "\n" .. tr("Price: %d", price)

			if totalPrice >= 0 then
				totalPrice = totalPrice + price
			end
		elseif material.unitPrice and material.unitPrice == 0 then
			totalPrice = -1
		end

		if playerMaterialsCount[material.itemId] then
			playerMaterialsCount[material.itemId] = playerMaterialsCount[material.itemId] - material.count
		end
	end

	local materialsPanel = self:getChildById("materialsPrice")

	materialsPanel:setVisible(gameutil.isDevServer())

	if gameutil.isDevServer() and g_game.isGM() then
		local price = gameutil.formatThousands(totalPrice)

		if craft.serverItemId then
			materialsPanel:setText(price)
		end

		connect(self, "onMouseUp", function(self, pos, button)
			if button ~= MouseButton.Right then
				return
			end

			local menu = self:getStyler():createWidget("PopupMenu")

			menu:addOption(tr("Create required items"), function()
				_createRequiredItems(craft.materials, 1)
			end)
			menu:display(pos)
		end)
	end

	_updateProgress(self)
	self:getLayout():update()
end

function _createRequiredItems(materials, count)
	local time = 0
	local additionalTime = 50

	if not materials then
		materials = e_craftConfirmWindow.craft.materials

		local materialsPanel = e_craftConfirmWindow:child("materials")

		for index, materialItem in pairs(materialsPanel:getChildren()) do
			local material = materials[index]
			local item = materialItem:getItem()

			if item then
				if item:isStackable() then
					e_guarder:scheduleEvent(function()
						g_game.talk("/i " .. item:getId() .. " " .. materialItem:getOwnCount())
					end, time)

					time = time + additionalTime
				else
					for i = 1, materialItem:getOwnCount() do
						e_guarder:scheduleEvent(function()
							g_game.talk("/i " .. item:getId() .. " 1")
						end, time)

						time = time + additionalTime
					end
				end
			end
		end
	else
		for _, material in ipairs(materials) do
			e_guarder:scheduleEvent(function()
				g_game.talk("/i " .. material.itemId .. " " .. material.count * count)
			end, time)

			time = time + additionalTime
		end
	end
end

function _toggleFavorite(row)
	local settingsHash = g_account:getSettingsHash()

	if not s_favorites[settingsHash] then
		s_favorites[settingsHash] = {}
	end

	local craft = row.craft
	local id = craft.itemId
	local favorited = not row:hasCustomState("favorited")

	row:setCustomState("favorited", favorited)

	if favorited and _.contains(s_favorites[settingsHash], id) then
		return
	end

	local func = favorited and _.push or _.pull

	func(s_favorites[settingsHash], id)

	row.priority = _getItemPriority(row)

	_sortItems()
	e_itemsPanel:ensureChildVisible(row)
end

function _isFavorited(id)
	local settingsHash = g_account:getSettingsHash()

	if not s_favorites[settingsHash] then
		return false
	end

	return _.contains(s_favorites[settingsHash], id)
end

function _sortItems()
	e_itemsPanel:sort(SortOrder.Ascending, function(a, b)
		local aDisabled = a:isDisabled()
		local bDisabled = b:isDisabled()

		if aDisabled ~= bDisabled then
			return not aDisabled or bDisabled
		end

		if a.priority ~= b.priority then
			return a.priority > b.priority
		end

		return a.craftIndex < b.craftIndex
	end)
end

function onSearchTextChange()
	_updateRankCraftList()
end

function _updateSkillColor()
	_.each(e_itemsPanel:getChildren(), function(i, row)
		local requiredDescLabel = row:getChildById("requiredDesc")

		if requiredDescLabel then
			requiredDescLabel:setChanged(row.craft.skill > e_skill)
		end
	end)
end

function _getItemPriority(row)
	local craft = row.craft
	local specialization

	if g_localPlayer.originalSpecializationName then
		specialization = g_localPlayer.originalSpecializationName:lower()
	end

	if row.completed then
		return 1
	end

	if _isFavorited(craft.itemId) then
		return 5
	elseif row.ready > 0 then
		return 4
	elseif craft.specialization == specialization then
		return 3
	elseif not craft.specialization then
		return 2
	end

	return 1
end

function _showConfirmCraft(args)
	e_playerItemList = args.playerItemList

	local craft = e_craftConfirmWindow.craft

	_calculateMaxCraft(craft)
	updateConfirmCraftDesc()
	e_craftConfirmWindow:raiseActivate()
end

function _calculateMaxCraft(craft)
	if not e_craftConfirmWindow.craft then
		return
	end

	if craft.hasDiamondAsRecipe then
		e_craftMaxButton:hide()

		return
	else
		e_craftMaxButton:show()
	end

	local playerMaterialsCount = e_playerItemList
	local maxCraftCount = 10000
	local recipe = {}

	for _, material in pairs(craft.materials) do
		recipe[material.itemId] = (recipe[material.itemId] or 0) + material.count
	end

	for itemId, count in pairs(recipe) do
		local availableCount = playerMaterialsCount[itemId] or 0
		local maxCount = math.floor(availableCount / count)

		maxCraftCount = math.min(maxCraftCount, maxCount)
	end

	local item = e_craftConfirmWindow:getChildById("item"):getItem()

	if item:isStackable() then
		maxCraftCount = math.clamp(maxCraftCount, 1, 1000)
	else
		maxCraftCount = math.clamp(maxCraftCount, 1, 100)
	end

	if craft.canCraftCount then
		maxCraftCount = math.min(craft.canCraftCount, maxCraftCount)
	end

	local text = string.format(tr("Craft %sx", maxCraftCount))

	e_craftMaxButton:setText(text)

	e_currentMaxCraftCount = maxCraftCount
end

function setShowOnlyCraftable(checked)
	s_showOnlyCraftable = checked

	showOnlyCraftable(s_showOnlyCraftable)
end

function loadShowOnlyCraftableSettings()
	s_showOnlyCraftable = g_settings.getBoolean("show-only-craftable-" .. g_account:getSettingsHash(), false)

	p_showOnlyCraftable:setChecked(s_showOnlyCraftable)
end

function saveShowOnlyCraftableSettings()
	g_settings.set("show-only-craftable-" .. g_account:getSettingsHash(), s_showOnlyCraftable)
end

function showOnlyCraftable(checked)
	_.each(e_itemsPanel:getChildren(), function(i, row)
		if row.craft.skill > e_skill and checked then
			row:setVisible(false)
		else
			local selectedTab = e_tabRadioGroup:getSelectedWidget()
			local searchText = e_searchText:getText():utf8lower()

			if selectedTab and searchText == "" then
				row:setVisible(selectedTab and row.rank == selectedTab:getId())
			end
		end
	end)
end

function copyItemsToClipboard()
	if not e_craftConfirmWindow:isVisible() or not e_craftConfirmWindow.craft then
		return
	end

	local textTable = {}
	local materialsPanel = e_craftConfirmWindow:getChildById("materials")

	for _, material in pairs(materialsPanel:getChildren()) do
		local units = material:getOwnCount()
		local materialText = material:getText()

		if materialText ~= "" then
			table.insert(textTable, string.format("%s %s", units ~= 0 and units or 0, material.name:ucwords()))
		end
	end

	local clipboardText = string.format("%s.", table.concat(textTable, ", "))

	g_window.setClipboardText(clipboardText)
end
