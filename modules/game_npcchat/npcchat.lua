-- chunkname: @/assets/modules/game_npcchat/npcchat.klua

local p_close = false

e_opcode = AdditionalExtendedIds.NpcChat

local p_clearOnOpcode = false
local p_gradualText = ""
local p_gradualTextLen = 0
local p_gradualTextWidget, p_gradualTextEvent
local p_loopSoundPath = "npc/chat_loop"
local p_finalSoundPath = "npc/chat_final"
local p_sound
local p_hideNpcName = {
	["1"] = true
}

function init()
	e_styler = g_styler:fork("npcchat")
	e_balloon = e_styler:createWidget("NpcChatBalloon", g_gameRootPanel)
	e_messages = e_balloon:rchild("messagePanel")
	e_messagesScrollBar = e_balloon:rchild("messageScrollBar")
	e_options = e_balloon:rchild("optionsPanel")
	e_itemsCreatures = e_balloon:rchild("itemsCreaturesPanel")

	e_balloon:bindKeyDown("Escape", function()
		endDialog()

		return true
	end)
	e_balloon:bindKeyDown("Enter", confirmAction)
	e_balloon:bindKeyDown("NumpadEnter", confirmAction)
	connect(e_balloon, "onClick", fastForwardText)
	connect(e_balloon, "onGeometryChange", _recalculateMaximumHeights)

	e_guarder = guarder.new()

	e_guarder:acquire(e_balloon)
	e_guarder:connect(g_game, "onGameEnd", hideBalloons)
	e_guarder:connect(Creature, "onPositionChange", _onPositionChange)
	e_guarder:connect(g_gameRootPanel, "onGeometryChange", _recalculateMaximumHeights)
	e_guarder:connect(g_sounds, "onTerminateDevice", onTerminateSoundDevice)

	e_guarderEvents = guarder.new()

	Smartphone.init()

	if not g_app.isMobile() then
		modules.menu_options.registerOptions(tr("General"), tr("Interface"), e_settings)
	end

	g_game.handleExtended(e_opcode, _parseOpcode)
end

function terminate()
	if not g_app.isMobile() then
		modules.menu_options.unregisterOptions(tr("General"), tr("Interface"), e_settings)
	end

	g_game.unhandleExtended(e_opcode)
	e_guarder:destroy()
	e_guarderEvents:destroy()
end

function showBalloons()
	if e_balloon then
		e_balloon:show()
		e_balloon:raise()

		if e_options.verticalScrollBar then
			e_options.verticalScrollBar:reset()
		end

		e_options:recursiveFocus(FocusReason.Mouse)
	end
end

function hideBalloons()
	if p_sound then
		p_sound:stop()
	end

	if e_balloon then
		e_balloon:hide()
	end

	Smartphone.closeSmartphone()

	p_clearOnOpcode = true
	p_gradualText = ""
	p_gradualTextWidget = nil

	unbindOptionsScrollKeys()
	unbindRequirementsScrollKeys()
	e_guarderEvents:releaseAll()
end

function endDialog()
	if not e_balloon then
		return
	end

	e_guarderEvents:release(p_gradualTextEvent)

	p_gradualText = ""
	p_gradualTextLen = 0
	p_gradualTextWidget = nil
	p_gradualTextEvent = nil

	unbindOptionsScrollKeys()
	unbindRequirementsScrollKeys()

	if p_sound then
		p_sound:stop()
	end

	local optionCount = e_options:getChildCount()

	if p_close or optionCount == 0 then
		_onOptionClick(0)
	else
		_onOptionClick(optionCount, e_options:getLastChild():getText())
	end
end

function confirmAction()
	if table.empty(e_options:getChildren()) then
		endDialog()
	elseif e_options:isVisible() and e_options:getFocusedChild() then
		e_options:getFocusedChild().confirm()
	end

	return true
end

function doTalkAction()
	if not e_balloon:isVisible() then
		g_game.talkToNearestNpc()
	elseif p_gradualTextEvent then
		fastForwardText()
	else
		confirmAction()
	end
end

function fastForwardText()
	if not p_gradualText or not p_gradualTextWidget or not p_gradualTextEvent then
		return
	end

	e_guarderEvents:release(p_gradualTextEvent)
	p_gradualTextWidget:setHTML(gameutil.convertToHyperlinks(p_gradualText, NPC_HYPERLINK_URLS, true))
	e_options.verticalScrollBar:show()
	e_options:applyTransition("opacity", 1, "200ms")

	local firstOption = e_options:getFirstChild()

	if firstOption then
		firstOption:recursiveFocus(FocusReason.Keyboard)
	end

	e_itemsCreatures:applyTransition("opacity", 1, "200ms")

	if p_sound then
		p_sound:stop()
	end

	e_confirmBlocked = true

	e_guarderEvents:scheduleEvent(function()
		e_confirmBlocked = false
	end, 200)

	p_gradualText = ""
	p_gradualTextLen = 0
	p_gradualTextWidget = nil
	p_gradualTextEvent = nil
end

function scrollOptionsUp()
	if e_options:isVisible() then
		e_options:focusPreviousChild(FocusReason.Keyboard)
	end

	return true
end

function scrollOptionsDown()
	if e_options:isVisible() then
		e_options:focusNextChild(FocusReason.Keyboard)
	end

	return true
end

function scrollRequirementsLeft()
	if e_itemsCreatures.horizontalScrollBar:isOn() then
		e_itemsCreatures.horizontalScrollBar:decrement()
	end

	return true
end

function scrollRequirementsRight()
	if e_itemsCreatures.horizontalScrollBar:isOn() then
		e_itemsCreatures.horizontalScrollBar:increment()
	end

	return true
end

function bindOptionsScrollKeys()
	e_balloon:bindKeyPress("Up", scrollOptionsUp)
	e_balloon:bindKeyPress("Down", scrollOptionsDown)
end

function unbindOptionsScrollKeys()
	e_balloon:unbindKeyPress("Up", scrollOptionsUp)
	e_balloon:unbindKeyPress("Down", scrollOptionsDown)
end

function bindRequirementsScrollKeys()
	e_balloon:bindKeyPress("Left", scrollRequirementsLeft)
	e_balloon:bindKeyPress("Right", scrollRequirementsRight)
end

function unbindRequirementsScrollKeys()
	e_balloon:unbindKeyPress("Left", scrollRequirementsLeft)
	e_balloon:unbindKeyPress("Right", scrollRequirementsRight)
end

function _parseOpcode(params)
	if p_clearOnOpcode then
		fastForwardText()
		e_messages:destroyChildren()
		e_itemsCreatures:destroyChildren()
		e_itemsCreatures:off()
		unbindRequirementsScrollKeys()

		p_clearOnOpcode = false
	end

	if params.action == "show" then
		local cid = params.cid
		local npcName = params.name
		local customBalloonImage = params.customImage

		_showNew(cid, npcName, customBalloonImage)
	elseif params.action == "text" then
		if p_close then
			fastForwardText()
			e_messages:destroyChildren()
			e_messages:destroyChildren()
			e_itemsCreatures:destroyChildren()
			e_itemsCreatures:off()
			unbindRequirementsScrollKeys()
		end

		local text = params.text

		_addText(text)
		showBalloons()

		p_close = false
	elseif params.action == "items" then
		local items = params.items

		_addItems(items)
		showBalloons()
	elseif params.action == "creatures" then
		local creatures = params.creatures

		_addCreatures(creatures, params.type, params.mixedTaskAmount, params.leftToKillInMixedTask, params.leftCaptureAmount)
		showBalloons()
	elseif params.action == "options" then
		local options = params.options

		_addOptions(options)
		showBalloons()
	elseif params.action == "restore" then
		_restore()
	elseif params.action == "hide" then
		hideBalloons()
	elseif params.action == "close" then
		_addOptions()
		showBalloons()
	elseif params.action == "show-smartphone" then
		Smartphone.showSmartphone(params.npcs, params.tune, params.energy)
	elseif params.action == "smartphone-tune-result" then
		Smartphone.setTuneMessage(params.tuneMessage, params.tuneSuccess)
	end
end

function _onPositionChange(creature, pos)
	local controllingCreature = g_game.getControllingCreature()

	if creature:isLocalPlayer() or controllingCreature and controllingCreature:getId() == creature:getId() then
		Smartphone.closeSmartphone()
		hideBalloons()
	end
end

function _showNew(cid, npcName, customBalloonImage)
	local npc = g_map.getCreatureById(cid)
	local name = npc and npc:getName() or npcName

	if not name then
		return
	end

	e_balloon:child("npcName"):setText(p_hideNpcName[name] and "" or name)

	local balloonWidget = e_balloon:child("npcIcon")

	balloonWidget:setImageSource(customBalloonImage or balloonWidget.baseImage)
	showBalloons()
	_addOptions()
end

function _restore()
	showBalloons()
end

function _addText(text)
	e_confirmBlocked = false

	_gradualText(text)
end

function _addItems(items)
	e_itemsCreatures:destroyChildren()
	e_itemsCreatures:off()
	e_itemsCreatures:setOpacity(0)

	for _, item in ipairs(items) do
		local itemWidget = e_styler:createWidget("NpcChatItem", e_itemsCreatures)

		itemWidget:setItemId(item.id)

		if item.count then
			item.playerCount = item.playerCount or 0

			if item.count > 1 then
				local itemPtr = itemWidget:getItem()

				if itemPtr:isStackable() then
					itemWidget:setItemCount(item.count)
				else
					itemWidget:setOwnCount(item.count)
				end
			end

			local itemDescription = item.name

			if item.description and #item.description > 0 then
				itemDescription = string.format("%s (%s)", item.name, item.description)
			end

			itemWidget:setTooltip(tr("You have %d out of %d %s", item.playerCount, item.count, itemDescription))
			itemWidget:setOn(item.playerCount >= item.count)

			itemWidget.name = item.name
		end
	end

	e_itemsCreatures:on()
	e_itemsCreatures:sort(SortOrder.Ascending, function(a, b)
		if a:isOn() and not b:isOn() then
			return false
		elseif not a:isOn() and b:isOn() then
			return true
		else
			return a.name < b.name
		end
	end)
	bindRequirementsScrollKeys()
end

function _addCreatures(creatures, requirement, mixedTaskAmount, leftToKillInMixedTask, leftCaptureAmount)
	e_itemsCreatures:destroyChildren()
	e_itemsCreatures:off()
	e_itemsCreatures:setOpacity(0)

	local isCompleted = false

	if mixedTaskAmount then
		table.sort(creatures, function(a, b)
			return a.name < b.name
		end)

		local creatureWidget = e_styler:createWidget("NpcChatCreature", e_itemsCreatures)

		creatureWidget:setTextAlign(AlignmentFlag.Center)
		creatureWidget:setText(mixedTaskAmount)

		if leftToKillInMixedTask and leftToKillInMixedTask > 0 then
			local creaturesNames = ""
			local stringConnect = tr("or")

			if table.size(creatures) > 0 then
				for index, creature in ipairs(creatures) do
					if index == #creatures then
						creaturesNames = creaturesNames .. " " .. stringConnect .. " "
					elseif index > 1 then
						creaturesNames = creaturesNames .. ", "
					end

					creaturesNames = creaturesNames .. string.ucwords(creature.name)
				end

				creatureWidget:setTooltip(string.format(tr("You still need to defeat %d among the following Pokémon: %s"), leftToKillInMixedTask, creaturesNames))
			else
				creatureWidget:setTooltip(string.format(tr("You still need to defeat %d Pokémon."), leftToKillInMixedTask))
			end
		else
			creatureWidget:setVisible(false)

			isCompleted = true
		end

		creatureWidget.name = "taskCount"
	end

	local catchCompleted = false

	if leftCaptureAmount then
		local creatureWidget = e_styler:createWidget("NpcChatCreature", e_itemsCreatures)

		creatureWidget:setTextAlign(AlignmentFlag.Center)
		creatureWidget:setText(leftCaptureAmount)

		if leftCaptureAmount > 0 then
			creatureWidget:setTooltip(string.format(tr("You still need to catch %d of the following Pokémon."), leftCaptureAmount))
		else
			creatureWidget:setVisible(false)

			catchCompleted = true
		end

		creatureWidget.name = "catchCount"
	end

	for _, creature in ipairs(creatures) do
		local creatureWidget = e_styler:createWidget("NpcChatCreature", e_itemsCreatures)
		local countLabel = creatureWidget:child("creatureCount")

		if creature.outfit then
			creatureWidget:setOutfit(creature.outfit)
		end

		creature.count = creature.count or 1
		creature.name = creature.name or ""

		if mixedTaskAmount then
			if isCompleted then
				creatureWidget:setOn(true)
				creatureWidget:setTooltip(string.format(tr("You have already defeated all %s"), string.ucwords(creature.name)))
			else
				creatureWidget:setChecked(true)
			end
		elseif requirement == "kill" then
			creature.playerCount = creature.playerCount or creature.count

			if creature.count > 1 then
				countLabel:setText(creature.count)
			end

			creatureWidget:setOn(creature.playerCount <= 0)

			local tooltip = creature.name ~= "" and string.ucwords(creature.name) or creature.description

			if creature.playerCount > 0 then
				creatureWidget:setTooltip(string.format(tr("You still need to defeat %d %s"), creature.playerCount, tooltip))
			else
				creatureWidget:setTooltip(string.format(tr("You have already defeated all %s"), tooltip))
			end
		elseif requirement == "catch" then
			if catchCompleted then
				creatureWidget:setTooltip(string.format(tr("You have already caught the required Pokémon."), string.ucwords(creature.name)))
				creatureWidget:setOn(true)
			elseif creature.playerCount then
				creatureWidget:setTooltip(string.format(tr("You have already caught %s"), string.ucwords(creature.name)))
				creatureWidget:setOn(true)
			else
				creatureWidget:setTooltip(string.format(tr("You still need to catch %s"), string.ucwords(creature.name)))
				creatureWidget:setOn(false)
				creatureWidget:setChecked(true)
			end
		else
			local tooltip = creature.name ~= "" and string.ucwords(creature.name) or creature.description

			creatureWidget:setTooltip(tooltip)

			if creature.count > 1 then
				countLabel:setText(creature.count)
			end
		end

		local elements = creature.elements

		if elements then
			local elementWidget = creatureWidget:getChildById("elementIcon")

			elementWidget:show()
			elementWidget:setIconSource(gameutil.getElementImage(elements[1]))

			if #elements > 1 then
				local currentIndex = 1

				e_guarderEvents:cycleEvent(function()
					currentIndex = currentIndex % #elements + 1

					local transition = elementWidget:applyTransition("opacity", 0.1, "300ms cubic")

					transition:setFinishedCallback(function()
						elementWidget:setIconSource(gameutil.getElementImage(elements[currentIndex]))
						elementWidget:applyTransition("opacity", 1, "300ms cubic")
					end)
				end, 1000)
			end
		end

		creatureWidget.name = creature.name
	end

	e_itemsCreatures:on()
	e_itemsCreatures:sort(SortOrder.Ascending, function(a, b)
		if a:isChecked() and not b:isChecked() then
			return false
		elseif not a:isChecked() and b:isChecked() then
			return true
		elseif a:isOn() and not b:isOn() then
			return false
		elseif not a:isOn() and b:isOn() then
			return true
		else
			return a.name < b.name
		end
	end)
	bindRequirementsScrollKeys()
end

function _addOptions(options)
	e_options:destroyChildren()
	e_options:setOpacity(0)

	if not options then
		p_close = true

		unbindOptionsScrollKeys()

		return
	end

	p_close = false

	for index, option in ipairs(options) do
		local optionButton = e_styler:createWidget("NpcChatButton", e_options)
		local countdownLabel = optionButton:getChildById("countdownLabel")
		local confirm

		if option.blockTime then
			countdownLabel.time = option.blockTime

			countdownLabel:setText(string.format("%d", countdownLabel.time))
			optionButton:setTooltip(string.format(tr("This is an important action, wait %d more second(s) to confirm it"), countdownLabel.time))

			local countdownGuarder = countdownLabel:createOrGetGuarder()

			countdownLabel.event = countdownGuarder:cycleEvent(function()
				countdownLabel.time = countdownLabel.time - 1

				if countdownLabel.time <= 0 then
					countdownGuarder:release(countdownLabel.event)

					countdownLabel.event = nil

					countdownLabel:setVisible(false)
					optionButton:unchange()
					optionButton:setTooltip("")
				else
					countdownLabel:setText(string.format("%d", countdownLabel.time))
					optionButton:setTooltip(string.format(tr("This is an important action, wait %d more second(s) to confirm it"), countdownLabel.time))
				end
			end, 1000, false, option.blockTime)

			countdownLabel:setVisible(true)
			optionButton:change()
		end

		if option.itemIds then
			local offset = dpunittopixels("4sp")
			local itemsPanel = optionButton:rchild("items")

			itemsPanel:setVisible(true)

			for _, itemId in ipairs(option.itemIds) do
				local item = e_styler:createWidget("PlainItem", itemsPanel)

				item:setItemId(itemId)

				offset = offset + item:getWidth()
			end

			optionButton:setHeight("34sp")
			optionButton:setTextOffsetX(optionButton:getTextOffsetX() + offset)
		end

		if option.creatures then
			local offset = dpunittopixels("4sp")
			local creaturesPanel = optionButton:rchild("creatures")

			creaturesPanel:setVisible(true)

			for _, outfit in ipairs(option.creatures) do
				local creature = e_styler:createWidget("NpcOptionCreature", creaturesPanel)

				creature:setOutfit({
					type = outfit
				})

				offset = offset + creature:getWidth()
			end

			optionButton:setHeight("34sp")
			optionButton:setTextOffsetX(optionButton:getTextOffsetX() + offset)
		end

		if option.custom then
			local textEdit = optionButton:getChildById("textEdit")

			textEdit:setVisible(true)
			textEdit:setText(option.text)
			optionButton:setOn(true)

			function optionButton.confirm()
				if e_confirmBlocked then
					return
				end

				if countdownLabel.event then
					_shakeButton(optionButton)
				else
					_onOptionClick(index, textEdit:getText(), option.confirm)
				end
			end
		else
			optionButton:setText(option.text)

			function optionButton.confirm()
				if e_confirmBlocked then
					return
				end

				if countdownLabel.event then
					_shakeButton(optionButton)
				else
					_onOptionClick(index, option.text, option.confirm)
				end
			end
		end

		connect(optionButton, "onClick", optionButton.confirm)
	end

	bindOptionsScrollKeys()

	if s_dialogSpeed == DialogSpeed.Instant then
		local firstOption = e_options:getFirstChild()

		if firstOption then
			firstOption:recursiveFocus(FocusReason.Keyboard)
		end
	end
end

function _onOptionClick(index, option, confirm)
	local function action()
		if index > 0 then
			g_game.sendExtended(e_opcode, "option", index, option)
		else
			hideBalloons()
		end

		p_clearOnOpcode = true
	end

	if confirm then
		local msgBox = UIMessageBox.displayYesNoBox("MessageBox", "xf128", tr("Are you sure you want to choose \"%s\"?", option), action)

		msgBox:setDestroyOnLoseFocus(true)
	else
		action()
	end
end

function _shakeButton(button)
	if button.isShaking then
		return
	end

	e_guarderEvents:scheduleEvent(function()
		button:setMarginLeft(0)

		button.isShaking = false
	end, 500)

	local margins = {
		0,
		1,
		2,
		3,
		2,
		1,
		0
	}

	TransitionEffectFloat.spawn(button, function(button, value)
		if not button:isChanged() or button:isDestroyed() then
			return
		end

		button:setMarginLeft(margins[math.round(value) % 7 + 1])
	end, 1, 20, 0.5)

	button.isShaking = true
end

function _gradualText(text)
	if not p_gradualTextWidget then
		p_gradualTextWidget = e_styler:createWidget("NpcChatLabel", e_messages)

		connect(p_gradualTextWidget, "onClick", fastForwardText)
		e_itemsCreatures:off()
		e_itemsCreatures:setOpacity(0)
		e_options.verticalScrollBar:hide()
		e_options:setOpacity(0)
	end

	text = text:gsub("\n", "<br/>")

	if p_gradualText == "" then
		p_gradualText = text
		p_gradualTextLen = p_gradualText:utf8len()
	else
		p_gradualText = p_gradualText .. " " .. text
		p_gradualTextLen = p_gradualText:utf8len()

		return
	end

	if not p_sound then
		p_sound = g_sounds.prepareSoundEffect(p_loopSoundPath)

		if p_sound then
			p_sound:setLooping(true)
			connect(p_sound, "onPlayEnd", onFinishPlayingTalkSound)
		end
	end

	if p_sound then
		p_sound:setVolume(g_sounds.getInterfaceVolume())
		p_sound:play()
	end

	p_gradualTextWidget:setHTML("")

	p_gradualTextEvent = e_guarderEvents:cycleEvent(function()
		local oldlen = #p_gradualTextWidget:getHTML()

		if p_gradualText:sub(oldlen + 1, oldlen + 1) == "<" then
			while p_gradualText:sub(oldlen + 1, oldlen + 1) ~= ">" and oldlen < p_gradualTextLen do
				oldlen = oldlen + 1
			end
		end

		p_gradualTextWidget:setHTML(p_gradualText:sub(1, oldlen + p_gradualText:utf8charbytes(oldlen + 1)))
	end, DialogSpeed[s_dialogSpeed] or DialogSpeed[DialogSpeed.Medium], true)

	p_gradualTextEvent:setCondition(function()
		if p_gradualTextWidget:getHTML() ~= p_gradualText then
			return true
		else
			fastForwardText()

			return false
		end
	end)

	if s_dialogSpeed == DialogSpeed.Instant then
		fastForwardText()
	end
end

function _recalculateMaximumHeights()
	if not e_balloon:isVisible() then
		return
	end

	local rect = e_balloon:getRect()
	local bottom = rect.y + rect.height
	local heightOutsideScreen = bottom - g_gameRootPanel:getHeight()

	if heightOutsideScreen > 0 or e_messagesScrollBar:isVisible() then
		local newHeight = math.max(e_messages:getHeight(), e_messagesScrollBar:getHeight()) - heightOutsideScreen

		e_messages:setMaximumHeight(newHeight)
		e_messages:setHeight(newHeight)
		e_messagesScrollBar:setHeight(newHeight)
	end
end

function getDialogSpeed()
	return DialogSpeed[s_dialogSpeed] or DialogSpeed[DialogSpeed.Medium]
end

function isInstantDialogEnabled()
	return s_dialogSpeed == DialogSpeed.Instant
end

function onFinishPlayingTalkSound()
	if p_sound:getPlayingTime() > 0 then
		g_sounds.asyncPlaySoundEffectEx(p_finalSoundPath, g_sounds.getInterfaceVolume())
	end
end

function onTerminateSoundDevice()
	p_sound = nil
end
