-- chunkname: @/assets/modules/game_talents/talents.klua

e_opcode = 62

local p_currentTreeIdentifier = ""
local p_currentPoints = 0
local p_specialPoints = 0
local p_currentFocusedTree = 0
local p_unlockedTalents = {}
local p_newTalents = {}
local p_treesPanel = {}
local p_allTreesDescriptions = {}
local p_pointsToGainSpecialPoint
local p_isAnimating = false
local p_currentPreset = 1
local p_originalPresetId = 1

function init()
	e_styler = g_styler:fork("talents_management")

	e_styler:import("talents")

	e_talentManagementPanel = e_styler:createWidget("TalentManagementPanel", g_gameRootPanel)
	e_guarderPromises = guarder.new()

	e_guarder:acquireMany(e_talentManagementPanel, e_guarderPromises)
	e_guarder:connect(g_game, "onGameEnd", offlineManagement)
	g_game.handleExtended(e_opcode, _onReceiveOpCode)
end

function terminate()
	e_guarder:destroy()
	g_game.unhandleExtended(e_opcode, _onReceiveOpCode)
end

function offlineManagement()
	_resetConfigs()

	p_isAnimating = false

	e_guarderPromises:releaseAll()
	getTopMenuButton():off()
	e_talentManagementPanel:unchange()
	e_talentManagementPanel:off()
	e_talentManagementPanel:hide()
end

function _resetConfigs()
	p_newTalents = {}
	p_unlockedTalents = {}
	p_allTreesDescriptions = {}
	p_currentPreset = 1
	p_originalPresetId = 1
end

function onKeyDown(self, key)
	if not e_talentManagementPanel:isOn() then
		return false
	end

	local keyCombo = g_keyboard.getKeyCombo(key)

	if keyCombo == "Escape" then
		hideTalentManagement()

		return true
	end
end

function showManagement(treeConfigs)
	_setDefaultManagement()

	p_treesPanel = treeConfigs
	p_currentFocusedTree = 2

	updateTrees()

	local treeConfig = treeConfigs[p_currentFocusedTree]

	p_currentTreeIdentifier = treeConfig.identifier

	e_transitionBackground:setImageColor(treeConfig.backgroundColor)
	e_talentManagementPanel:setImageColor(treeConfig.backgroundColor)
	e_talentTreeEffects:removeEffects()
	e_talentTreeEffects:addEffect(treeConfig.backgroundEffect)
	getTopMenuButton():on()
	e_talentManagementPanel:unchange()
	e_talentManagementPanel:uncheck()
	e_talentManagementPanel:on()
	e_talentManagementPanel:raiseActivate()
	e_talentTree:hide()
	e_fakeLegendaryImage:hide()
end

function hideTalentManagement()
	if p_isAnimating then
		return
	end

	getTopMenuButton():off()

	if not e_talentManagementPanel:isOn() or e_talentManagementPanel:isChanged() then
		return
	end

	if e_talentManagementPanel:isChecked() then
		local function backToMainWindowFunc()
			g_game.sendExtended(e_opcode, "request-tree-configs", p_currentPreset)
			e_talentTree:hide()
			e_talentManagementPanel:uncheck()
		end

		if not table.empty(p_newTalents) then
			local msgBox = UIMessageBox.displayYesNoBox("MessageBox", "xf128", tr("Are you sure you want to exit without saving the constellation?"), backToMainWindowFunc)

			msgBox:setDestroyOnLoseFocus(true)

			return
		end

		backToMainWindowFunc()
	else
		local transition = e_talentManagementPanel:applyTransition("opacity", 1e-12, "750ms cubic")

		transition:setFinishedCallback(function(self)
			e_talentManagementPanel:unchange()
			e_talentManagementPanel:off()
		end)
		e_talentManagementPanel:change()
		g_game.playInterfaceSound("transition_01", 1, 250)
	end
end

function updateTrees()
	local total = #p_treesPanel
	local i = p_currentFocusedTree

	setTreeInfo(p_treesPanel[(i - 1) % total + 1], 2)
	setTreeInfo(p_treesPanel[(i - 2) % total + 1], 1)
	setTreeInfo(p_treesPanel[i % total + 1], 3)
	setTreeInfo(p_treesPanel[(i - 3) % total + 1], 5)
	setTreeInfo(p_treesPanel[(i + 1) % total + 1], 4)
end

function createPresets(maxPresetAmount, playerPresetAmount)
	e_presetPanel:destroyChildren()

	for i = 1, maxPresetAmount do
		local presetWidget = e_styler:createWidget("PresetWidget", e_presetPanel, i)

		presetWidget:child("name"):setText(tr("Star Path %s", i))

		presetWidget.presetId = i

		presetWidget:setCustomState("activePreset", p_currentPreset and i == p_currentPreset)
		presetWidget:setEnabled(i <= playerPresetAmount)
	end
end

function updateTalentPoints(points, specialPoints)
	if points then
		e_talentPointsLabel:setText(points)

		p_currentPoints = points
	end

	if specialPoints then
		e_specialPointsLabel:setText(specialPoints)

		p_specialPoints = specialPoints
	end
end

function setTalentTree(treeIdentifier, skipAnimation)
	if not treeIdentifier then
		return
	end

	requestTalents()
end

function setImageSource(widget, path)
	local newPath = string.format("images/tree_%s/%s", p_currentTreeIdentifier, path)

	widget:setImageSource(newPath)
end

function toggle()
	if e_talentManagementPanel:isChanged() then
		return
	end

	if e_talentManagementPanel:isVisible() then
		hideTalentManagement()
	else
		g_game.sendExtended(e_opcode, "request-tree-configs")
	end
end

function _onReceiveOpCode(params)
	if params.action == "show-tree-window" then
		p_pointsToGainSpecialPoint = params.pointsToGainSpecialPoint

		_resetConfigs()
		showManagement(params.treeConfigs)
		e_talentTreeInformation:setTooltip(string.format(e_talentTreeInformation.baseText, p_pointsToGainSpecialPoint, gameutil.formatThousands(params.resetCost), gameutil.formatThousands(params.changePresetCost)))
		updateTalentPoints(params.currentPoints, params.specialPoints)

		p_currentPreset = params.currentPreset

		e_noPresetWarning:setVisible(not p_currentPreset)

		p_originalPresetId = p_currentPreset

		createPresets(params.maxPresetAmount, params.presetAmount)
		e_presetPanel:focusChild(e_presetPanel:child(p_currentPreset or 1))
		_setupBonusDescriptions(params.descriptions, true)
	elseif params.action == "show-talents" then
		showTalents(params.parsedTalents, params.descriptions)
		updateTalentPoints(params.currentPoints, params.specialPoints)
	elseif params.action == "update-tree-window" then
		updateTalentPoints(params.currentPoints, params.specialPoints)

		if params.descriptions then
			_setupBonusDescriptions(params.descriptions, true)
		end

		if params.currentPreset then
			p_currentPreset = params.currentPreset
			p_originalPresetId = p_currentPreset

			e_changePresetButton:setEnabled(false)

			for _, child in ipairs(e_presetPanel:getChildren()) do
				child:setCustomState("activePreset", child.presetId == p_currentPreset)
			end

			if e_presetPanel:getFocusedChild().presetId ~= p_currentPreset then
				e_presetPanel:focusChild(e_presetPanel:child(p_currentPreset))
			end
		end
	end
end

function setTreeInfo(treeConfig, index)
	local treeIdentifier = treeConfig.identifier
	local imageSource = string.format("images/tree_%s/legendary", treeIdentifier)
	local widget = e_treePanel:child("treeImage" .. index)

	if widget then
		widget.treeIdentifier = treeIdentifier
		widget.treeIndex = treeConfig.treeIndex

		widget:setImageSource(imageSource)
		widget:show()
	end

	local fakeWidget = e_fakeTreePanel:child("treeImage" .. index)

	if fakeWidget then
		fakeWidget.treeIndex = treeConfig.treeIndex

		fakeWidget:setImageSource(imageSource)
		fakeWidget:show()
	end
end

function changeFocusedTree(widget, marginOrientation, indexToHide)
	if p_isAnimating then
		return
	end

	local index = widget.treeIndex

	e_treePanel:hide()
	e_fakeTreePanel:show()
	e_guarderPromises:releaseAll()

	local promise = promises.new()

	e_guarderPromises:acquire(promise)
	promise:add(function()
		p_isAnimating = true

		local treeConfig = p_treesPanel[index]

		e_talentTreeEffects:removeEffects()
		e_talentTreeEffects:addEffect(treeConfig.backgroundEffect)

		for i, child in ipairs(e_fakeTreePanel:getChildren()) do
			if i ~= indexToHide then
				child:applyTransition(marginOrientation, "650sp", "750ms exponential ease-inout")
				child:setOpacity(0.6)
			else
				child:hide()
			end
		end

		e_fakeTreePanel:getChildByIndex(widget:getIndex()):setOpacity(1)

		local backgroundColor = treeConfig.backgroundColor

		e_transitionBackground:applyTransition("image-color", backgroundColor, "500ms cubic")
		e_talentManagementPanel:applyTransition("image-color", backgroundColor, "500ms cubic")
	end)
	promise:wait(800)
	promise:add(function()
		_setDefaultManagement()

		p_currentFocusedTree = index

		local treeConfig = p_treesPanel[index]

		p_currentTreeIdentifier = treeConfig.identifier

		updateTrees()

		p_isAnimating = false
	end)
	promise:start()
end

function _setDefaultManagement()
	e_treePanel:show()
	e_fakeTreePanel:hide()

	for _, child in ipairs(e_fakeTreePanel:getChildren()) do
		child:setMarginLeft(0)
		child:setMarginRight(0)
		child:setOpacity(0.6)
	end

	e_fakeTreePanel:getChildByIndex(2):setOpacity(1)
end

function showTalents(parsedTalents, descriptions)
	if not e_talentManagementPanel:isVisible() then
		return
	end

	parseTalents(parsedTalents)
	_setupBonusDescriptions(descriptions)
	_updateUsedTalentPoints()
	_changeWindowToTalentTree(parsedTalents)
end

function _changeWindowToTalentTree(parsedTalents)
	if p_isAnimating or e_talentManagementPanel:isChanged() then
		return
	end

	e_saveTalentsButton:disable()

	p_newTalents = {}

	if e_talentManagementPanel:isChecked() then
		return
	end

	e_guarderPromises:releaseAll()

	local promise = promises.new()

	e_guarderPromises:acquire(promise)
	promise:add(function()
		p_isAnimating = true

		setImageSource(e_fakeLegendaryImage, "legendary")
		setImageSource(e_legendaryImage, "legendary")
		e_fakeLegendaryImage:setMarginTop(e_treePanel:getMarginTop())
		e_fakeLegendaryImage:setSize(TRANSITIONS.fakeLegendarySize)
		e_fakeLegendaryImage:show()
		e_talentManagementPanel:check()
		e_talentTree:off()
		e_talentTree:show()
	end)
	promise:wait(150)
	promise:add(function()
		e_fakeLegendaryImage:applyTransition("size", TRANSITIONS.fakeLegendaryFinalSize, "1500ms exponential ease-inout")
		e_fakeLegendaryImage:applyTransition("margin-top", "0", "1500ms exponential ease-inout")
	end)
	promise:wait(1500)
	promise:add(function()
		e_legendaryImage:show()
	end)
	promise:wait(200)
	promise:add(function()
		p_isAnimating = false

		parseTalents(parsedTalents)
		e_talentTree:on()
		e_fakeLegendaryImage:hide()
	end)
	promise:start()
end

function parseTalents(talents)
	p_unlockedTalents = {}

	e_legendaryImage:destroyChildren()
	e_specialTalentPanel:destroyChildren()

	local specialTalents = {}

	for _, talent in ipairs(talents) do
		if talent.size == "special" then
			table.insert(specialTalents, talent)
		else
			_createSmallTalent(talent)
		end
	end

	for _, talent in pairs(specialTalents) do
		_createSpecialTalent(talent)
	end
end

function _createSmallTalent(talent)
	local talentId = talent.talentId
	local talentWidget = e_styler:createWidget("TalentWidget", e_legendaryImage, "talent" .. talentId)

	talentWidget.talentId = talentId
	talentWidget.size = talent.size
	talentWidget.description = talent.description
	talentWidget.title = talent.title
	talentWidget.titleColor = talent.titleColor
	talentWidget.fromTalents = talent.fromTalents
	talentWidget.toTalents = talent.toTalents

	if gameutil.isDevServer() then
		talentWidget:setTooltip(string.format("%s (TalentId: %s)", talent.title, talentId))
	end

	local state = WIDGET_STATES.Locked

	if talent.hasUnlocked then
		p_unlockedTalents[talentId] = true
		state = WIDGET_STATES.Unlocked
	elseif talent.canUnlock then
		state = WIDGET_STATES.CanUnlock
	end

	talentWidget:child("pointImage"):applyAnimation("opacity", VALID_ALTERNATE_TIMES[math.random(1, #VALID_ALTERNATE_TIMES)], TALENT_OTML_NODE)
	_setTalentInfo(talentWidget, state)
	_setTalentPosition(talentWidget, talent)
end

function _createSpecialTalent(talent)
	local talentId = talent.talentId
	local talentWidget = e_styler:createWidget("SpecialTalentWidget", e_specialTalentPanel, "talent" .. talentId)

	talentWidget.talentId = talentId
	talentWidget.description = talent.description
	talentWidget.size = talent.size
	talentWidget.isSpecial = true

	talentWidget:child("talentImage"):setIconSource(talent.extraImage)

	local state = WIDGET_STATES.Locked

	if talent.hasUnlocked then
		p_unlockedTalents[talentId] = true
		state = WIDGET_STATES.Unlocked
	elseif table.size(p_unlockedTalents) >= p_pointsToGainSpecialPoint then
		state = WIDGET_STATES.CanUnlock
	end

	_setTalentInfo(talentWidget, state)
	_setBonusOnWidget(talentWidget, talent)
end

function _setTalentInfo(talentWidget, state, talentLine)
	talentWidget.state = state

	local stateConfig = WIDGET_SIZES[talentWidget.size][state]

	if talentWidget.isSpecial or talentWidget.fromTalents or not stateConfig.firstTalentImage then
		talentWidget:child("talentImage"):setImageSource(stateConfig.talentImage)
	else
		talentWidget:child("talentImage"):setImageSource(stateConfig.firstTalentImage)
	end

	talentWidget:setOpacity(stateConfig.opacity)

	if stateConfig.pointImage then
		talentWidget:child("pointImage"):setImageSource(stateConfig.pointImage)
	end

	if stateConfig.iconColor then
		talentWidget:child("talentImage"):setIconColor(stateConfig.iconColor)
	end

	if talentLine then
		local lineWidget = e_legendaryImage:child(talentLine.linesWidgets[talentWidget.talentId])

		_updateLine(lineWidget, state)
	end
end

function _setTalentPosition(talentWidget, talent)
	local referenceWidget

	if talent.fromTalents then
		referenceWidget = getTalentWidgetById(talent.fromTalents[1])
	end

	local deltaX, deltaY

	if referenceWidget then
		deltaX = referenceWidget.pos.x
		deltaY = referenceWidget.pos.y
	else
		deltaX = 0
		deltaY = 0
	end

	talentWidget.pos = {
		x = talent.offsetX + deltaX,
		y = talent.offsetY + deltaY
	}

	talentWidget:setMarginTop(talentWidget.pos.y .. "sp")
	talentWidget:setMarginLeft(talentWidget.pos.x .. "sp")

	if talent.fromTalents then
		for _, fromTalentId in ipairs(talent.fromTalents) do
			local fromWidget = getTalentWidgetById(fromTalentId)

			_createLine(fromWidget, talentWidget)
		end
	end
end

function _createLine(fromWidget, toWidget)
	local lineWidget = e_styler:createWidget("HorizontalLine", e_legendaryImage)
	local centerFromX = fromWidget.pos.x
	local centerFromY = fromWidget.pos.y
	local centerToX = toWidget.pos.x
	local centerToY = toWidget.pos.y
	local deltaX = centerToX - centerFromX
	local deltaY = centerToY - centerFromY
	local width = math.sqrt(deltaX^2 + deltaY^2)
	local angleRotation = math.deg(math.atan2(deltaY, deltaX))

	lineWidget:setWidth(math.round(width) .. "sp")
	lineWidget:setImageWidth(lineWidget:getWidth())
	lineWidget:setRotation(math.round(angleRotation))

	local midPointX = (centerFromX + centerToX) / 2
	local midPointY = (centerFromY + centerToY) / 2

	lineWidget:setMarginTop(midPointY .. "sp")
	lineWidget:setMarginLeft(midPointX .. "sp")

	local state = toWidget.state

	if fromWidget.state ~= WIDGET_STATES.Unlocked and state == WIDGET_STATES.Unlocked then
		state = fromWidget.state
	end

	_updateLine(lineWidget, state)

	if not fromWidget.linesWidgets then
		fromWidget.linesWidgets = {}
	end

	fromWidget.linesWidgets[toWidget.talentId] = lineWidget:getId()

	if not toWidget.linesWidgets then
		toWidget.linesWidgets = {}
	end

	toWidget.linesWidgets[fromWidget.talentId] = lineWidget:getId()
end

function onClickTalent(widget)
	if p_isAnimating then
		return
	end

	if widget.state == WIDGET_STATES.Unlocked then
		_lockTalentWidget(widget)
	else
		_unlockTalentWidget(widget)
	end
end

function _unlockTalentWidget(talentWidget)
	local mainTalentId = talentWidget.talentId
	local canUnlockTalent = talentWidget.state == WIDGET_STATES.CanUnlock

	if not canUnlockTalent then
		g_game.displayErrorBox(tr("Cannot unlock this constellation point."))

		return
	end

	if p_unlockedTalents[mainTalentId] then
		return
	end

	if talentWidget.isSpecial then
		if p_specialPoints <= 0 then
			g_game.displayErrorBox(tr("Not enough special points to unlock this."))

			return
		end

		if table.size(p_unlockedTalents) < p_pointsToGainSpecialPoint then
			g_game.displayErrorBox(tr("Minimum points not met to unlock this special point."))

			return
		end

		updateTalentPoints(nil, p_specialPoints - 1)
	else
		if p_currentPoints <= 0 then
			g_game.displayErrorBox(tr("Not enough points to unlock this constellation point."))

			return
		end

		updateTalentPoints(p_currentPoints - 1)

		if table.size(p_unlockedTalents) + 1 == p_pointsToGainSpecialPoint then
			updateTalentPoints(nil, p_specialPoints + 1)
		end
	end

	p_newTalents[mainTalentId] = true
	p_unlockedTalents[mainTalentId] = true

	e_saveTalentsButton:enable()
	e_resetButton:enable()

	local noDescWidget = e_currentTreeBonuses:child("nodesc")

	if noDescWidget then
		noDescWidget:destroy()
	end

	local widget = e_styler:createWidget("BonusDescriptionWidget", e_currentTreeBonuses, mainTalentId)

	widget:setHTML(_formatHtml(talentWidget.description, true))
	widget:change()
	e_guarder:scheduleEvent(function()
		e_talentInfoPanel:rchild("bonusesUnlockedScroll"):setValue(e_talentInfoPanel:rchild("bonusesUnlockedScroll"):getMaximum())
	end, 10)
	_unlockTalent(talentWidget)
	_updateUsedTalentPoints()
end

function _unlockTalent(talentWidget)
	if talentWidget.fromTalents then
		for _, fromTalentId in ipairs(talentWidget.fromTalents) do
			if p_unlockedTalents[fromTalentId] then
				local fromTalentWidget = getTalentWidgetById(fromTalentId)

				_setTalentInfo(fromTalentWidget, WIDGET_STATES.Unlocked, talentWidget)
			end
		end
	end

	if talentWidget.toTalents then
		for _, toTalentId in ipairs(talentWidget.toTalents) do
			if p_unlockedTalents[toTalentId] then
				local toTalentWidget = getTalentWidgetById(toTalentId)

				_setTalentInfo(toTalentWidget, WIDGET_STATES.Unlocked, talentWidget)
			else
				local toTalentWidget = getTalentWidgetById(toTalentId)

				_setTalentInfo(toTalentWidget, WIDGET_STATES.CanUnlock, talentWidget)
			end
		end
	end

	_setTalentInfo(talentWidget, WIDGET_STATES.Unlocked)
end

function _lockTalentWidget(talentWidget)
	local mainTalentId = talentWidget.talentId
	local canLockTalent = talentWidget.state == WIDGET_STATES.Unlocked

	if not canLockTalent then
		return
	end

	if not p_newTalents[mainTalentId] then
		g_game.displayErrorBox(tr("You can only remove newly added constellation points."))

		return
	end

	if talentWidget.toTalents then
		for _, toTalentId in ipairs(talentWidget.toTalents) do
			if p_newTalents[toTalentId] then
				local toTalentWidget = getTalentWidgetById(toTalentId)
				local blockLock = true

				if toTalentWidget.fromTalents then
					for _, fromTalentId in ipairs(toTalentWidget.fromTalents) do
						if fromTalentId ~= mainTalentId and p_unlockedTalents[fromTalentId] then
							blockLock = false

							break
						end
					end
				end

				if blockLock then
					g_game.displayErrorBox(tr("You must remove all dependent constellation points first."))

					return
				end
			end
		end
	end

	if talentWidget.isSpecial then
		updateTalentPoints(nil, p_specialPoints + 1)
	elseif table.size(p_unlockedTalents) == p_pointsToGainSpecialPoint then
		updateTalentPoints(p_currentPoints + 1, p_specialPoints - 1)
	else
		updateTalentPoints(p_currentPoints + 1)
	end

	p_newTalents[mainTalentId] = nil
	p_unlockedTalents[mainTalentId] = nil

	e_currentTreeBonuses:child(mainTalentId):destroy()

	if table.empty(e_currentTreeBonuses:getChildren()) then
		local widget = e_styler:createWidget("BonusDescriptionWidget", e_currentTreeBonuses, "nodesc")

		widget:setHTML(_formatHtml(tr("No active bonuses"), true))
	end

	if table.empty(p_newTalents) then
		e_saveTalentsButton:disable()
	end

	if table.empty(p_unlockedTalents) then
		e_resetButton:disable()
	end

	_lockTalent(talentWidget)
	_updateUsedTalentPoints()
end

function _lockTalent(talentWidget)
	if talentWidget.toTalents then
		for _, toTalentId in ipairs(talentWidget.toTalents) do
			local toTalentWidget = getTalentWidgetById(toTalentId)

			if toTalentWidget.state == WIDGET_STATES.CanUnlock then
				if toTalentWidget.fromTalents then
					local canStillUnlock = false

					for _, fromTalentId in ipairs(toTalentWidget.fromTalents) do
						if p_unlockedTalents[fromTalentId] then
							canStillUnlock = true

							break
						end
					end

					if not canStillUnlock then
						_setTalentInfo(toTalentWidget, WIDGET_STATES.Locked)
					end

					local lineWidget = e_legendaryImage:child(toTalentWidget.linesWidgets[talentWidget.talentId])

					_updateLine(lineWidget, WIDGET_STATES.Locked)
				else
					_setTalentInfo(toTalentWidget, WIDGET_STATES.Locked, talentWidget)
				end
			elseif toTalentWidget.state == WIDGET_STATES.Unlocked then
				local lineWidget = e_legendaryImage:child(toTalentWidget.linesWidgets[talentWidget.talentId])

				_updateLine(lineWidget, WIDGET_STATES.Locked)
			end
		end
	end

	if talentWidget.fromTalents then
		for _, fromTalentId in ipairs(talentWidget.fromTalents) do
			local fromTalentWidget = getTalentWidgetById(fromTalentId)

			if fromTalentWidget.state == WIDGET_STATES.Unlocked then
				local lineWidget = e_legendaryImage:child(fromTalentWidget.linesWidgets[talentWidget.talentId])

				_updateLine(lineWidget, WIDGET_STATES.CanUnlock)
			end
		end
	end

	_setTalentInfo(talentWidget, WIDGET_STATES.CanUnlock)
end

function _updateLine(lineWidget, state, flip)
	lineWidget:setFlipX(flip)

	lineWidget.state = state

	local lineConfig = LINE_CONFIG[state]

	lineWidget:setImageSource(lineConfig.image)
	lineWidget:setOpacity(lineConfig.opacity)
end

function saveTalents()
	g_game.sendExtended(e_opcode, "save-tree", p_currentTreeIdentifier, p_newTalents, p_currentPreset)
end

function resetTalents()
	local function yesFunc()
		g_game.sendExtended(e_opcode, "reset-tree", p_currentPreset)
	end

	if table.empty(p_newTalents) then
		yesFunc()
	else
		local msgBox = UIMessageBox.displayYesNoBox("MessageBox", "xf128", tr("Reset all constellations from Star Path %s? This cannot be undone.", p_currentPreset), yesFunc)

		msgBox:setDestroyOnLoseFocus(true)
	end
end

function requestTalents()
	g_game.sendExtended(e_opcode, "request-tree", p_currentTreeIdentifier, p_currentPreset)
end

function _onChangePresetFocus(self, focused)
	if not focused then
		return
	end

	if self.presetId == p_currentPreset then
		e_changePresetButton:setEnabled(false)

		return
	end

	if not table.empty(p_newTalents) then
		local function yesFunc()
			_changePresetFocus(self)
		end

		UIMessageBox.displayYesNoBox("MessageBox", "xf128", tr("Are you sure you want to change the Star Path? Unsaved changes will be lost."), yesFunc)
		e_presetPanel:focusChild(e_presetPanel:child(p_currentPreset or 1))

		return
	end

	_changePresetFocus(self)
end

function _changePresetFocus(widget)
	if e_talentManagementPanel:isChecked() then
		g_game.sendExtended(e_opcode, "request-tree", p_currentTreeIdentifier, widget.presetId)
	elseif p_currentPreset then
		g_game.sendExtended(e_opcode, "request-tree-configs", widget.presetId)
	end

	p_currentPreset = widget.presetId

	e_changePresetButton:setEnabled(p_currentPreset ~= p_originalPresetId)
	widget:focus()
end

function onClickChangePreset()
	local currentPreset = p_currentPreset

	local function yesFunc()
		g_game.sendExtended(e_opcode, "change-preset", currentPreset)
		e_noPresetWarning:hide()
	end

	if table.empty(p_newTalents) then
		yesFunc()
	else
		local msgBox = UIMessageBox.displayYesNoBox("MessageBox", "xf128", tr("Change to Star Path %s? Unsaved changes will be lost.", currentPreset), yesFunc)

		msgBox:setDestroyOnLoseFocus(true)
	end
end

function toggleBonusList()
	if e_rightPanel:isOn() then
		e_rightPanel:off()
		e_bonusButton:off()
	else
		e_rightPanel:on()
		e_bonusButton:on()
	end
end

function _setupBonusDescriptions(descriptions, allTrees)
	table.sort(descriptions)

	if allTrees then
		p_allTreesDescriptions = descriptions

		local widget = e_contentPanel:child("infoPanel"):child("titleBonus")

		widget:setText(string.format(widget.baseText, p_currentPreset))
		e_resetButton:setEnabled(not table.empty(p_allTreesDescriptions))
	end

	e_bonusListPanel:destroyChildren()
	e_currentTreeBonuses:destroyChildren()

	local parentWidget = allTrees and e_bonusListPanel or e_currentTreeBonuses

	if table.empty(descriptions) then
		local widget = e_styler:createWidget("BonusDescriptionWidget", parentWidget, "nodesc")

		widget:setHTML(_formatHtml(tr("No active bonuses"), true))
	else
		for _, description in ipairs(descriptions) do
			local widget = e_styler:createWidget("BonusDescriptionWidget", parentWidget)

			widget:setHTML(_formatHtml(description, true))
		end
	end
end

function onHoverTalent(self, hovered)
	e_seeTalentBonus:setVisible(hovered)

	if not hovered then
		return
	end

	_setBonusOnWidget(e_seeTalentBonus, self)
end

function _setBonusOnWidget(widget, info)
	widget:child("bonusDesc"):clearText()
	widget:child("bonusDesc"):setHeight(1)
	widget:child("bonusDesc"):setHTML(_formatHtml(info.description, true))
	widget:child("bonusTitle"):setColor(info.titleColor or DEFAULT_TITLE_COLOR)
	widget:child("bonusTitle"):setText(info.title)
end

function _formatHtml(text, center)
	text = text:gsub("&color1&", "color:#45b6fe")
	text = text:gsub("&color2&", "color:#FFEE99")

	if center then
		text = "<center>" .. text .. "</center>"
	end

	return text
end

function getTopMenuButton()
	return modules.game_topmenu.getButton("talentsButton")
end

function getTalentWidgetById(talentId)
	return e_legendaryImage:child("talent" .. talentId)
end

function _updateUsedTalentPoints()
	local usedPoints = table.size(p_unlockedTalents)

	for talentId in pairs(p_unlockedTalents) do
		local widget = e_specialTalentPanel:child("talent" .. talentId)

		if widget and widget.isSpecial then
			usedPoints = usedPoints - 1
		end
	end

	e_bonusesUnlockedLabel:setText(string.format(e_bonusesUnlockedLabel.baseText, usedPoints))
end
