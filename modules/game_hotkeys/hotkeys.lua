-- chunkname: @/assets/modules/game_hotkeys/hotkeys.klua

local p_hotkeys = {}
local p_hotkeysSave, p_customHotkeys, p_assignCombo, p_assignHotkey, p_assignIndex, p_assignHotkeysCombo, p_assignSave, p_assignAllIndexAssign, p_hideCallback, p_lastSendAnalytics

function init()
	e_styler = g_styler:fork("hotkeys")

	e_styler:import("assignwindow")

	e_window = e_styler:createWidget("HotkeysWindow", g_rootWidget)
	e_assignWindow = e_styler:createWidget("AssignWindow", g_rootWidget)
	e_comboPreview = e_assignWindow:getChildById("comboPreview")
	e_assignWindow.onKeyDown = assignCapture

	e_assignText:bindKeyDown("Enter", function()
		assignConfirm()

		return true
	end)
	e_assignText:bindKeyDown("NumpadEnter", function()
		assignConfirm()

		return true
	end)
	e_window:bindKeyPress("Tab", function()
		if not e_searchEdit:isFocused() then
			e_searchEdit:focus()
		else
			e_searchEdit:unfocus()
		end
	end)
	e_table:setStyler(e_styler)
	e_table:setTableContainer(e_window:rchild("tableContainer"))
	e_table:addHeader({
		{
			width = "337sp",
			name = "action",
			text = tr("Action")
		},
		{
			width = "180sp",
			name = "hotkey1",
			text = tr("Primary")
		},
		{
			width = "180sp",
			name = "hotkey2",
			text = tr("Secondary")
		},
		{
			width = "180sp",
			name = "hotkey3",
			text = tr("Tertiary")
		}
	})

	e_guarder = guarder.new(e_window, e_assignWindow)

	e_guarder:connect(g_game, "onGameStart", online)
	e_guarder:connect(g_game, "onGameEnd", offline)
	e_guarder:connect(g_keyboard, "onKeyDown", onKeyDown)
	e_guarder:connect(g_keyboard, "onKeyUp", onKeyUp)
	HotkeysProfiles.init()
	addDefaultHotkeys()
	loadHotkeys()

	if not g_app.isMobile() then
		modules.menu_options.addFunctionButton(tr("Hotkeys"), show, e_window)
		modules.menu_options.registerOptions(tr("Gameplay"), tr("Game"), e_settings)
		modules.menu_options.registerOptions(tr("Chat"), tr("Game"), e_chatSettings)
	end

	if g_game.isOnline() then
		online()
	end
end

function terminate()
	HotkeysProfiles.terminate()
	save()
	removeAllHotkeys()

	if not g_app.isMobile() then
		modules.menu_options.removeFunctionButton(tr("Hotkeys"))
		modules.menu_options.unregisterOptions(tr("Gameplay"), tr("Game"), e_settings)
		modules.menu_options.unregisterOptions(tr("Chat"), tr("Game"), e_chatSettings)
	end

	e_guarder:destroy()
end

function online()
	g_gameRootPanel:addChild(e_window)
	g_gameRootPanel:addChild(e_assignWindow)
	HotkeysProfiles.online()
end

function offline()
	g_rootWidget:addChild(e_window)
	g_rootWidget:addChild(e_assignWindow)
	HotkeysProfiles.offline()
end

function show()
	e_searchEdit:clearText()
	e_searchEdit:unfocus()
	e_window:centerIn("parent")
	e_window:raiseActivate()
end

function hide()
	e_window:hide()
end

function toggle()
	if not e_window:isVisible() then
		show()
	else
		hide()
	end
end

function save()
	saveProfiles(p_hotkeysSave, p_customHotkeys)
end

function removeAllHotkeys()
	e_assignWindow.oldInfo = nil

	e_table:removeRows()

	for combo, hotkey in pairs(p_hotkeys) do
		removeHotkey(combo)
	end
end

function reloadHotkeys()
	removeAllHotkeys()
	addDefaultHotkeys()
	loadHotkeys()
end

function addDefaultHotkeys()
	for index, category in pairs(DefaultHotkeys) do
		if not category.testServer or gameutil.isDevServer() then
			addCategoryHotkeys(category)
		end
	end
end

function addCategoryHotkeys(category, parent)
	local id = string.format("category-%s", category.id)
	local categoryWidget = addCategory(category.name, id)

	categoryWidget.rows = {}

	if parent then
		categoryWidget:setTextPaddingLeft(parent:getTextPaddingLeft() + dpunittopixels("10sp"))
		categoryWidget:child("icon"):setMarginLeft(parent:child("icon"):getMarginLeft() + dpunittopixels("10sp"))
	end

	for i, hotkey in pairs(category.actions) do
		local row

		if hotkey.actions then
			row = addCategoryHotkeys(hotkey, categoryWidget)

			row:setVisible(categoryWidget:isOn())
		else
			row = addHotkeyPair(hotkey)

			row:getChildByIndex(1):setTextPaddingLeft(categoryWidget:getTextPaddingLeft())
		end

		table.insert(categoryWidget.rows, row)
	end

	return categoryWidget
end

function addHotkeyToCategory(hotkey, categoryId, func, assigncb, hotkeysCombo, hotkeysSave, allIndexAssign)
	if DefaultActions[hotkey.action] then
		return
	end

	local category = getCategoryById(categoryId)

	if not category then
		lError("add hotkey to category: category \"%s\" not found", categoryId)

		return
	elseif getCategoryHotkeyPairByAction(category, hotkey.action) then
		return
	end

	local categoryWidget = getCategoryWidgetById(categoryId)

	if not categoryWidget then
		lError("add hotkey to category: category widget \"%s\" not found", categoryId)

		return
	end

	table.insert(category.actions, hotkey)

	DefaultActions[hotkey.action] = func

	if assigncb then
		DefaultAssignCallbacks[hotkey.action] = assigncb
	end

	local row = addHotkeyPair(hotkey, nil, hotkeysCombo, hotkeysSave, allIndexAssign)
	local lastRow = categoryWidget.rows[#categoryWidget.rows]
	local index

	if lastRow then
		index = lastRow:getIndex() + 1
	else
		index = categoryWidget:getIndex() + 1
	end

	row:getParent():moveChildToIndex(row, index)
	row:getChildByIndex(1):setTextPaddingLeft(categoryWidget:getTextPaddingLeft())
	table.insert(categoryWidget.rows, row)

	local hotkeys = hotkeysCombo or p_hotkeys
	local hotkeysSaved = hotkeysSave or p_hotkeysSave

	for index = 1, 3 do
		local hotconf = _.findWhere(hotkeysSaved, {
			action = hotkey.action,
			index = index
		})

		if hotconf and hotconf.combo and not hotkeys[hotconf.combo] then
			assignHotkey(hotkey, index, hotconf.combo, true, nil, hotkeysCombo, hotkeysSave, allIndexAssign)
		end
	end
end

function getCategoryById(id, actions)
	for category in values(actions or DefaultHotkeys) do
		if not category.id then
			break
		end

		if category.id and category.id == id then
			return category
		elseif category.actions then
			local category = getCategoryById(id, category.actions)

			if category then
				return category
			end
		end
	end
end

function getCategoryWidgetById(id)
	return e_table.tableContainer:child("category-" .. id)
end

function getCategoryHotkeyPairByAction(category, action)
	local hotkeyPair

	for i, value in pairs(category) do
		if type(value) == "table" then
			if value.action and value.action == action then
				hotkeyPair = value
			else
				hotkeyPair = getCategoryHotkeyPairByAction(value, action)
			end

			if hotkeyPair then
				break
			end
		end
	end

	return hotkeyPair
end

function getCategoryHotkeyNameByAction(category, action, oldCategory)
	local hotkeyName

	for i, value in pairs(category) do
		if type(value) == "table" then
			if value.action and value.action == action then
				hotkeyName = string.format("%s - %s", oldCategory and oldCategory.name or "Action", value.text)
			else
				hotkeyName = getCategoryHotkeyNameByAction(value, action, category)
			end

			if hotkeyName then
				break
			end
		end
	end

	return hotkeyName
end

function getDefaultHotkeyByAction(action)
	if getActiveProfilePreset() == HOTKEY_PRESET_LEGACY then
		for hotkey in values(DefaultHotkeysLegacy) do
			if hotkey.action == action then
				return hotkey
			end
		end
	end

	for category in values(DefaultHotkeys) do
		local hotkey = getCategoryHotkeyPairByAction(category, action)

		if hotkey then
			return hotkey
		end
	end
end

function loadHotkeys()
	if getActiveProfilePreset() == HOTKEY_PRESET_LEGACY then
		loadLegacyHotkeys()
	end

	p_hotkeysSave = getActiveProfileHotkeys()

	if p_hotkeysSave then
		for i, hotconf in pairs(p_hotkeysSave) do
			local hotkeyPair

			for i, category in pairs(DefaultHotkeys) do
				hotkeyPair = getCategoryHotkeyPairByAction(category, hotconf.action)

				if hotkeyPair then
					break
				end
			end

			if hotkeyPair then
				local hotkey = {
					action = hotconf.action,
					press = hotkeyPair.press,
					bits = hotkeyPair.bits,
					bindWidgets = hotkeyPair.bindWidgets
				}

				hotconf.combo = hotconf.combo and tostring(hotconf.combo)

				assignHotkey(hotkey, hotconf.index, hotconf.combo, true)
			end
		end
	else
		p_hotkeysSave = {}
	end

	loadCustomHotkeys()
end

function loadCustomHotkeys()
	local categoryWidget = e_table.tableContainer:child("category-custom")

	p_customHotkeys = getActiveProfileCustomHotkeys()

	if p_customHotkeys then
		for i, hotconf in pairs(p_customHotkeys) do
			if (not hotconf.testServer or gameutil.isDevServer()) and hotconf.text then
				hotconf.keyOne = hotconf.keyOne and tostring(hotconf.keyOne)
				hotconf.keyTwo = hotconf.keyTwo and tostring(hotconf.keyTwo)
				hotconf.keyThree = hotconf.keyThree and tostring(hotconf.keyThree)

				addCustomHotkey(tostring(hotconf.text), hotconf.autoSend, hotconf.testServer, hotconf.keyOne, hotconf.keyTwo, hotconf.keyThree)
			end
		end
	else
		p_customHotkeys = {}
	end
end

function resetAll()
	local function yesFunc()
		removeAllHotkeys()
		addDefaultHotkeys()

		p_hotkeysSave = {}
		p_customHotkeys = {}

		local activeProfile = getActiveProfileInfo()

		activeProfile.hotkeys = {}
		activeProfile.customHotkeys = {}
	end

	local messagebox = UIMessageBox.displayYesNoBox("MessageBox", "xf128", tr("Are you sure you want to reset all hotkeys?"), yesFunc)

	messagebox:setDestroyOnLoseFocus(true)
end

function addCategory(name, categoryId)
	local rowId = #e_table.rows + 1
	local category = e_styler:createWidget("CategoryButton")

	category:setText(name)

	category.table = e_table
	category.rowId = rowId

	category:setId(categoryId)

	category.onClick = onClickCategory

	e_table.tableContainer:addChild(category)
	table.insert(e_table.rows, category)

	return category
end

function addHotkeyPair(hotkeyPair, isCustom, hotkeyCombo, hotkeySave, allIndexAssign)
	if not hotkeyPair.action or not DefaultActions[hotkeyPair.action] and not hotkeyPair.func then
		return
	end

	local hotkey = {
		action = hotkeyPair.action,
		press = hotkeyPair.press,
		talkText = hotkeyPair.talkText,
		autoSend = hotkeyPair.autoSend,
		testServer = hotkeyPair.testServer,
		func = hotkeyPair.func,
		bits = hotkeyPair.bits,
		bindWidgets = hotkeyPair.bindWidgets,
		checkPressDelay = hotkeyPair.checkPressDelay
	}
	local nameStyle = isCustom and "CustomNameTableColumn" or "NameTableColumn"
	local row = e_table:addRow({
		{
			style = nameStyle,
			text = hotkeyPair.text
		},
		{
			singleClick = true,
			text = hotkeyPair.hotkey1,
			click = function(row, col)
				beginReassign(row.hotkey, 1, hotkeyPair.text, hotkeyCombo, hotkeySave, allIndexAssign)
			end
		},
		{
			singleClick = true,
			text = hotkeyPair.hotkey2,
			click = function(row, col)
				beginReassign(row.hotkey, 2, hotkeyPair.text, hotkeyCombo, hotkeySave, allIndexAssign)
			end
		},
		{
			singleClick = true,
			text = hotkeyPair.hotkey3,
			click = function(row, col)
				beginReassign(row.hotkey, 3, hotkeyPair.text, hotkeyCombo, hotkeySave, allIndexAssign)
			end
		}
	})

	row:setId(hotkey.action)

	row.hotkey = hotkey

	local nameColumn = row:getChildByIndex(1)

	if hotkeyPair.tooltip then
		nameColumn:setTooltip(hotkeyPair.tooltip)
	end

	if isCustom then
		gameutil.formatWidgetTextWithDots(nameColumn, nameColumn:getText())

		local deleteButton = nameColumn:child("deleteButton")

		function deleteButton:onClick()
			removeCustomHotkey(self:getParent():getParent())
		end

		local editButton = nameColumn:child("editButton")

		function editButton:onClick()
			beginAssignCustom(self:getParent():getParent())
		end
	end

	if hotkeyPair.hotkey1 then
		addHotkey(tostring(hotkeyPair.hotkey1), table.copy(hotkey), 1, hotkeyCombo)
	end

	if hotkeyPair.hotkey2 then
		addHotkey(tostring(hotkeyPair.hotkey2), table.copy(hotkey), 2, hotkeyCombo)
	end

	if hotkeyPair.hotkey3 then
		addHotkey(tostring(hotkeyPair.hotkey3), table.copy(hotkey), 3, hotkeyCombo)
	end

	return row
end

function canAddHotkey(combo, hotkey, index, hotkeysCombo)
	if not combo or combo == "" then
		return true
	end

	local hotkeysComboToCheckOverride = hotkeysCombo or p_hotkeys

	if hotkeysComboToCheckOverride[combo] then
		return false
	end

	local actioncb = hotkey.func or DefaultActions[hotkey.action]

	if not actioncb then
		return false
	end

	return actioncb
end

function addHotkey(combo, hotkey, index, hotkeyCombo, allIndexAssign)
	local actioncb = canAddHotkey(combo, hotkey, index, hotkeyCombo)

	if not actioncb then
		return false
	end

	local action = hotkey.action

	if not hotkeyCombo then
		function hotkey.bindFunc(...)
			return _processHotkey(actioncb, hotkey.bits, combo, hotkey.bindWidgets, action, ...)
		end

		if hotkey.press then
			_bindKeyPress(combo, hotkey.bindFunc, hotkey.bindWidgets, hotkey.checkPressDelay, action)
		else
			_bindKeyDown(combo, hotkey.bindFunc, hotkey.bindWidgets, action)
		end
	end

	local hotkeysToCheck = hotkeyCombo or p_hotkeys

	hotkeysToCheck[combo] = hotkey

	_checkForAssignCb(hotkey.action, index, combo, allIndexAssign)

	return true
end

function addCustomHotkey(text, autoSend, testServer, key1, key2, key3)
	local categoryWidget = e_table.tableContainer:child("category-custom")

	local function autoSendFunc()
		modules.game_console.sendMessage(text)
	end

	local function typeFunc()
		e_guarder:addEvent(function()
			modules.game_console.setActive(true)
			modules.game_console.setTextEditText(text)
		end)
	end

	local hotkey = {
		press = true,
		action = string.format("%s-%s", autoSend and "say" or "type", text),
		func = autoSend and autoSendFunc or typeFunc,
		text = string.format("%s%s - \"%s\"", testServer and "(TS) " or "", autoSend and tr("Say") or tr("Type"), text),
		hotkey1 = key1,
		hotkey2 = key2,
		hotkey3 = key3,
		autoSend = autoSend,
		testServer = testServer,
		talkText = text,
		bits = HOTKEY_BIT_GAME,
		bindWidgets = {
			g_gameRootPanel,
			g_gameWatchRootPanel
		}
	}
	local row = addHotkeyPair(hotkey, true)

	row:setVisible(categoryWidget:isOn())
	table.insert(categoryWidget.rows, row)

	local assignKey = {
		action = hotkey.action,
		talkText = hotkey.talkText,
		autoSend = hotkey.autoSend,
		func = hotkey.func,
		bits = hotkey.bits,
		press = hotkey.press,
		bindWidgets = hotkey.bindWidgets
	}

	if key1 then
		assignHotkey(assignKey, 1, key1, true)
	end

	if key2 then
		assignHotkey(assignKey, 2, key2, true)
	end

	if key3 then
		assignHotkey(assignKey, 3, key3, true)
	end

	return hotkey
end

function removeHotkey(combo, isReassign, index, hotkeysCombo)
	if not combo or combo == "" then
		return true
	end

	local hotkeysToCheck = hotkeysCombo or p_hotkeys
	local hotkey = hotkeysToCheck[combo]

	if not hotkey then
		lError("unable to remove hotkey combo " .. combo)

		return false
	end

	if not hotkeysCombo then
		if hotkey.bindFunc then
			if hotkey.press then
				_unbindKeyPress(combo, hotkey.bindFunc, hotkey.bindWidgets)
			else
				_unbindKeyDown(combo, hotkey.bindFunc, hotkey.bindWidgets)
			end
		else
			lError("unable to unbind hotkey for action " .. hotkey.action)
		end
	end

	hotkeysToCheck[combo] = nil

	local assigncb = hotkey.action and DefaultAssignCallbacks[hotkey.action]

	if not isReassign and assigncb then
		e_guarder:addEvent(function()
			local row = e_table:getTableContainer():child(hotkey.action)

			if not row then
				return true
			end

			for i = 2, row:getChildCount() do
				local column = row:getChildByIndex(i)

				if column and column:getText() ~= "" then
					assigncb(column:getText(), i - 1)

					return true
				end
			end

			assigncb()
		end)
	end

	return true
end

function removeCustomHotkey(row)
	local function yesCb()
		local oldHotkey = _.findWhere(p_customHotkeys, {
			text = row.hotkey.talkText,
			autoSend = row.hotkey.autoSend
		})

		if oldHotkey then
			local categoryWidget = e_table.tableContainer:child("category-custom")

			for index, widget in pairs(categoryWidget.rows) do
				if widget == row then
					table.remove(categoryWidget.rows, index)

					break
				end
			end

			if oldHotkey.keyOne and p_hotkeys[oldHotkey.keyOne] then
				removeHotkey(oldHotkey.keyOne, true, 1)
			end

			if oldHotkey.keyTwo and p_hotkeys[oldHotkey.keyTwo] then
				removeHotkey(oldHotkey.keyTwo, true, 2)
			end

			if oldHotkey.keyThree and p_hotkeys[oldHotkey.keyThree] then
				removeHotkey(oldHotkey.keyThree, true, 3)
			end

			if e_assignWindow.oldInfo and e_assignWindow.oldInfo.widget == row then
				e_assignWindow.oldInfo = nil
			end

			row.table = nil

			table.remove(e_table.columns, row.rowId)
			table.remove(e_table.rows, row.rowId)
			row:destroyChildren()
			e_table:removeRow(row)
			row:destroy()
			_.pull(p_customHotkeys, oldHotkey)
			save()
		end
	end

	if e_assignWindow:hasCustomState("isCustom") and e_assignWindow:isExplicitlyVisible() then
		e_assignWindow:hide()

		e_assignWindow.oldInfo = nil
	end

	local messageBox = UIMessageBox.displayYesNoBox("MessageBox", "xf128", tr("Are you sure you want to delete the message '%s'?", row.hotkey.talkText), yesCb)

	messageBox:setDestroyOnLoseFocus(true)
	messageBox:raise()
	messageBox:focus()
end

function removeHotkeysFromAction(action)
	for i = 1, 3 do
		local overrideRow = e_table:getTableContainer():getChildById(action)
		local overrideColumn = _.select(overrideRow:getChildren(), function(_i, col)
			return _i - 1 == i
		end)[1]
		local currentCombo = overrideColumn:getText()

		overrideColumn:setText("")
		overrideColumn:uncheck()
		removeHotkey(currentCombo, nil, i)
	end
end

function beginReassign(hotkey, index, hotkeyName, hotkeysCombo, hotkeysSave, allIndexAssign)
	e_assignWindow:setCustomState("isCustom", false)

	if hotkey.talkText then
		local message = hotkey.talkText

		if message:utf8len() > 24 then
			message = message:utf8sub(1, 22) .. "..."
		end

		e_assignWindow:setText(tr("Hotkey Assign") .. ": " .. message)
	else
		e_assignWindow:setText(tr("Hotkey Assign") .. ": " .. hotkeyName)
	end

	gameutil.formatWidgetTextWithDots(e_assignWindow, e_assignWindow:getText())
	e_assignWindow:activate()
	e_assignWindow:grabKeyboard()
	e_assignWindow:grabMouse()
	e_assignWindow:raise()
	disconnect(g_mouse, "onMouseDown", onMouseDown)
	connect(g_mouse, "onMouseDown", onMouseDown)
	e_comboPreview:setText(tr("<none>"))
	e_comboPreview:uncheck()
	emit(e_comboWarning, "onChangeChange", false)

	local saveToFind = hotkeysSave or p_hotkeysSave
	local oldCombo
	local currentHotkey = _.findWhere(saveToFind, {
		action = hotkey.action,
		index = index
	})

	if currentHotkey then
		local defaultHotkey = getDefaultHotkeyByAction(hotkey.action)

		if defaultHotkey then
			local combos = {
				defaultHotkey.hotkey1,
				defaultHotkey.hotkey2,
				defaultHotkey.hotkey3
			}

			oldCombo = combos[index]

			if oldCombo and oldCombo == currentHotkey.combo then
				oldCombo = nil
			end
		end
	end

	if oldCombo then
		function e_comboRestore:onClick()
			assignRestore(oldCombo)
			self:hide()
		end

		e_comboRestore:show()
	else
		e_comboRestore:hide()
	end

	p_assignHotkey = hotkey
	p_assignIndex = index
	p_assignHotkeysCombo = hotkeysCombo
	p_assignSave = hotkeysSave
	p_assignCombo = nil
	p_assignAllIndexAssign = allIndexAssign
end

function beginAssignCustom(row)
	e_assignWindow:setCustomState("isCustom", true)

	if row then
		e_assignWindow.oldInfo = {
			widget = row,
			text = row.hotkey.talkText,
			autoSend = row.hotkey.autoSend
		}

		e_assignWindow:setText(tr("Edit Message"))
		e_autoSendBox:setChecked(row.hotkey.autoSend)

		if row.hotkey.testServer ~= nil then
			e_testServerBox:setChecked(row.hotkey.testServer)
		end

		e_assignText:setPlaceholder(row.hotkey.talkText)
		e_assignText:setText(row.hotkey.talkText)
		e_assignText:moveCursorTextEnd()
	else
		e_assignWindow:setText(tr("Add Message"))
		e_assignText:setPlaceholder(tr("Message") .. "...")
		e_assignText:clearText()
	end

	e_testServerBox:setVisible(gameutil.isDevServer())
	e_assignText:focus()
	e_assignWindow:activate()
	e_assignWindow:raise()
end

function beginReassignByAction(action, index, hotkeysCombo, hotkeysSave, allIndexAssign)
	for category in values(DefaultHotkeys) do
		local hotkey = getCategoryHotkeyPairByAction(category, action)

		if hotkey then
			return beginReassign(hotkey, index, hotkey.text, hotkeysCombo, hotkeysSave, allIndexAssign)
		end
	end
end

function assignCapture(w, keyCode)
	if w:hasCustomState("isCustom") then
		return
	end

	local combo = g_keyboard.getKeyCombo(keyCode)

	e_comboPreview:setText(combo)
	e_comboPreview:check()

	p_assignCombo = combo

	checkAssignForWarnings(combo)
end

function assignRestore(combo)
	e_comboPreview:setText(combo)
	e_comboPreview:uncheck()

	p_assignCombo = combo

	checkAssignForWarnings(combo)
end

function checkAssignForWarnings(combo)
	local hotkeysComboToCheckOverride = p_assignHotkeysCombo or p_hotkeys
	local overrideHotkey = hotkeysComboToCheckOverride[combo]

	if overrideHotkey and overrideHotkey.action then
		local hotkeyName

		if not overrideHotkey.func then
			hotkeyName = getCategoryHotkeyNameByAction(DefaultHotkeys, overrideHotkey.action)
		else
			local talkText = overrideHotkey.talkText:utf8len() <= 24 and overrideHotkey.talkText or overrideHotkey.talkText:utf8sub(1, 22) .. "..."

			hotkeyName = string.format("%s Message - \"%s\"", overrideHotkey.autoSend and "Say" or "Type", talkText)
		end

		local warningText = tr("%s is already being used for %s. If you replace this hotkey, be sure to add a new one for it.")

		warningText = gameutil.formatHtml(warningText, {
			"<highlight>%s</highlight>",
			"<highlight>%s</highlight>"
		}, {
			combo,
			hotkeyName
		})

		e_comboWarning:setMarkdown("<center>" .. warningText .. "</center>")
		e_comboWarning:change()
	else
		e_comboWarning:setMarkdown("")
		e_comboWarning:unchange()
	end
end

function assignHotkey(hotkey, index, newCombo, load, isPreset, hotkeysCombo, hotkeysSave, allIndexAssign)
	newCombo = newCombo and tostring(newCombo)

	local changed = false
	local isCustom = hotkey.func ~= nil
	local row = e_table:getTableContainer():getChildById(hotkey.action)

	if not row then
		return
	end

	local column = row:getChildByIndex(index + 1)

	if not column then
		lError("invalid hotkey column for combo " .. newCombo)

		return
	end

	local currentCombo = column:getText()

	if (not isCustom or not load) and newCombo == currentCombo then
		return
	end

	local hotkeysComboToAssign = hotkeysCombo or p_hotkeys
	local hotkeysToSaveToAssign = hotkeysSave or p_hotkeysSave

	if newCombo and newCombo ~= "" then
		local overrideHotkey = hotkeysComboToAssign[newCombo]

		if overrideHotkey then
			local overrideRow = e_table:getTableContainer():getChildById(overrideHotkey.action)
			local overrideColumn = _.select(overrideRow:getChildren(), function(i, col)
				return col:getText() == newCombo
			end)

			if table.empty(overrideColumn) then
				lWarning("Could not find column to override for action %s", overrideHotkey.action)

				return
			else
				overrideColumn = overrideColumn[1]
			end

			local index = overrideRow:getChildIndex(overrideColumn) - 1

			overrideColumn:setText("")

			if not load then
				if overrideHotkey.func ~= nil then
					local oldHotkeys = {
						_.findWhere(p_customHotkeys, {
							keyOne = newCombo
						}),
						_.findWhere(p_customHotkeys, {
							keyTwo = newCombo
						}),
						_.findWhere(p_customHotkeys, {
							keyThree = newCombo
						})
					}

					if oldHotkeys[1] then
						oldHotkeys[1].keyOne = nil
					end

					if oldHotkeys[2] then
						oldHotkeys[2].keyTwo = nil
					end

					if oldHotkeys[3] then
						oldHotkeys[3].keyThree = nil
					end
				else
					_.pull(hotkeysToSaveToAssign, _.findWhere(hotkeysToSaveToAssign, {
						action = overrideHotkey.action,
						index = index
					}))
					_.pull(hotkeysToSaveToAssign, _.findWhere(hotkeysToSaveToAssign, {
						combo = newCombo
					}))
					table.insert(hotkeysToSaveToAssign, {
						action = overrideHotkey.action,
						index = index
					})
				end
			end

			removeHotkey(newCombo, false, index, hotkeysCombo)

			changed = true
		end
	end

	if not newCombo or newCombo == "" then
		removeHotkey(currentCombo, false, index, hotkeysCombo)
		column:setText("")

		changed = true
	elseif canAddHotkey(newCombo, hotkey, index, hotkeysCombo) then
		if hotkeysComboToAssign[currentCombo] then
			removeHotkey(currentCombo, true, index, hotkeysCombo)
		end

		addHotkey(newCombo, table.copy(hotkey), index, hotkeysCombo, allIndexAssign)

		local isDefault = isPreset

		if not isDefault then
			local defaultHotkey = getDefaultHotkeyByAction(hotkey.action)

			if defaultHotkey then
				local combos = {
					defaultHotkey.hotkey1,
					defaultHotkey.hotkey2,
					defaultHotkey.hotkey3
				}

				isDefault = combos[index] and combos[index] == newCombo
			end
		end

		column:setText(newCombo)
		column:setChecked(not isDefault)

		changed = true
	else
		lError("failed to assign a hotkey for action " .. hotkey.action)
	end

	if changed and not load then
		if not isCustom then
			_.pull(hotkeysToSaveToAssign, _.findWhere(hotkeysToSaveToAssign, {
				action = hotkey.action,
				index = index
			}))
			table.insert(hotkeysToSaveToAssign, {
				action = hotkey.action,
				index = index,
				combo = newCombo
			})
		else
			local oldHotkey = _.findWhere(p_customHotkeys, {
				text = hotkey.talkText,
				autoSend = hotkey.autoSend
			})

			if oldHotkey then
				if index == 1 then
					oldHotkey.keyOne = newCombo
				elseif index == 2 then
					oldHotkey.keyTwo = newCombo
				else
					oldHotkey.keyThree = newCombo
				end
			end
		end

		save()
	end
end

function assignConfirm()
	if e_assignWindow:hasCustomState("isCustom") then
		return customAssignConfirm()
	end

	e_assignWindow:ungrabKeyboard()
	e_assignWindow:ungrabMouse()
	e_assignWindow:hide()
	e_comboPreview:uncheck()
	disconnect(g_mouse, "onMouseDown", onMouseDown)
	assignHotkey(p_assignHotkey, p_assignIndex, p_assignCombo, nil, nil, p_assignHotkeysCombo, p_assignSave, p_assignAllIndexAssign)

	p_assignHotkey = nil
	p_assignIndex = nil
	p_assignHotkeysCombo = nil
	p_assignSave = nil
	p_assignCombo = nil
	p_assignAllIndexAssign = nil
end

function customAssignConfirm()
	local assignText = e_assignText:getText()
	local autoSend = e_autoSendBox:isChecked()
	local testServer

	if gameutil.isDevServer() then
		testServer = e_testServerBox:isChecked()
	end

	local function includeFunc(v)
		return v.text == assignText and v.autoSend == autoSend and toboolean(v.testServer) == toboolean(testServer)
	end

	if assignText == "" then
		return assignCancel()
	elseif _.include(p_customHotkeys, includeFunc) then
		g_game.displayErrorBox(tr("You already added this message."))

		return assignCancel()
	end

	local oldCommand = _.findWhere(OldCommands, {
		text = assignText:gsub("#s ", "")
	})

	if oldCommand then
		local category = oldCommand.category or tr("Gameplay")
		local hotkeyPath = string.format("%s - %s", category, getCategoryHotkeyNameByAction(DefaultHotkeys, oldCommand.action))

		g_game.displayErrorBox(tr("This command already exists! You can change it at:\n%s.", hotkeyPath))

		return assignCancel()
	end

	if e_assignWindow.oldInfo then
		local oldInfo = e_assignWindow.oldInfo
		local action = string.format("%s-%s", autoSend and "say" or "type", assignText)

		local function autoSendFunc()
			modules.game_console.sendMessage(assignText)
		end

		local function typeFunc()
			e_guarder:addEvent(function()
				modules.game_console.setActive(true)
				modules.game_console.setTextEditText(assignText)
			end)
		end

		local newFunc = autoSend and autoSendFunc or typeFunc

		for combo, hotkey in pairs(p_hotkeys) do
			if hotkey.talkText == oldInfo.text and hotkey.autoSend == oldInfo.autoSend or hotkey.talkText == assignText and hotkey.autoSend == autoSend then
				hotkey.action = action
				hotkey.autoSend = autoSend
				hotkey.testServer = testServer
				hotkey.talkText = assignText
				hotkey.func = newFunc

				_unbindKeyPress(combo, hotkey.bindFunc, hotkey.bindWidgets)

				function hotkey.bindFunc(...)
					return _processHotkey(hotkey.func, hotkey.bits, combo, hotkey.bindWidgets, action, ...)
				end

				_bindKeyPress(combo, hotkey.bindFunc, hotkey.bindWidgets, hotkey.checkPressDelay, action)
			end
		end

		local hotkeyInfo = _.findWhere(p_customHotkeys, {
			text = oldInfo.text,
			autoSend = oldInfo.autoSend
		})

		if hotkeyInfo then
			hotkeyInfo.text = assignText
			hotkeyInfo.autoSend = autoSend
			hotkeyInfo.testServer = testServer

			if oldInfo.widget and not oldInfo.widget:isDestroyed() then
				oldInfo.widget:getChildByIndex(1):setText(string.format("%s%s - \"%s\"", testServer and "(TS) " or "", autoSend and tr("Say") or tr("Type"), assignText))
				oldInfo.widget:setId(action)

				oldInfo.widget.hotkey.action = action
				oldInfo.widget.hotkey.autoSend = autoSend
				oldInfo.widget.hotkey.testServer = testServer
				oldInfo.widget.hotkey.talkText = assignText
				oldInfo.widget.hotkey.func = newFunc
			end

			save()
		end

		return assignCancel()
	end

	table.insert(p_customHotkeys, {
		keyTwo = nil,
		keyOne = nil,
		keyThree = nil,
		text = assignText,
		autoSend = autoSend,
		testServer = testServer
	})

	local hotkey = addCustomHotkey(assignText, autoSend, testServer)

	beginReassign(hotkey, 1, assignText)
end

function assignCancel()
	e_assignWindow:ungrabKeyboard()
	e_assignWindow:ungrabMouse()
	e_assignWindow:hide()
	e_comboPreview:uncheck()
	disconnect(g_mouse, "onMouseDown", onMouseDown)

	p_assignHotkey = nil
	p_assignIndex = nil
	p_assignHotkeysCombo = nil
	p_assignSave = nil
	p_assignCombo = nil
	p_assignAllIndexAssign = nil
end

function hasHotkeyBetween(action, fromIndex, toIndex)
	local row = e_table:getTableContainer():child(action)

	if not row then
		return false
	end

	for i = fromIndex, toIndex do
		local column = row:getChildByIndex(i + 1)

		if column and column:getText() ~= "" then
			return true
		end
	end

	return false
end

function onClickCategory(self)
	local isActive = not self:isOn()

	_toggleCategory(self, isActive)
	self:setOn(isActive)
end

function onMouseDown(button, pos)
	if button < MouseButton.Mid and not e_assignWindow:containsPoint(pos) then
		assignCancel()
	end
end

function onKeyDown(key)
	if key ~= Key.Escape or not g_game.isOnline() then
		return
	end

	_cancelAttackAndFollow()
	e_guarder:release("on-key-press")
	connect(g_keyboard, "onKeyPress", onKeyPress)
	e_guarder:acquire("on-key-press", function()
		disconnect(g_keyboard, "onKeyPress", onKeyPress)
	end)
end

function onKeyPress(key, ticks)
	if ticks <= 500 or key ~= Key.Escape or not g_game.isOnline() then
		return
	end

	_cancelAttackAndFollow()
end

function onKeyUp(key)
	if key == Key.Escape then
		e_guarder:release("on-key-press")
	end
end

function onSearchTextChange(self, text)
	text = text:utf8lower()

	local childs = {}

	for child in ivalues(_.reverse(e_table.tableContainer:getChildren())) do
		local visible

		if not child.rows then
			visible = text ~= "" and string.find(child:getChildByIndex(1):getText():utf8lower(), text, nil, true)
		else
			visible = text == ""

			if not visible then
				for _child in ivalues(child.rows) do
					if _.contains(childs, _child) then
						visible = true

						child:setOn(true)
						child:setPhantom(true)

						break
					end
				end
			else
				_toggleCategory(child, false)
				child:off()
				child:setPhantom(false)
			end
		end

		child:setVisible(visible)

		if visible then
			_.push(childs, child)
		end
	end

	e_table.tableContainer:recursiveForwardTransitions()
end

function _cancelAttackAndFollow()
	local focusedWidget, hasKeyBind = _recursiveGetFocusedChild(g_gameRootPanel, "Escape")

	if not hasKeyBind then
		g_game.cancelAttackAndFollow()
	end
end

function _toggleCategory(self, visible)
	for _, row in pairs(self.rows) do
		if row.rows then
			_toggleCategory(row, visible and row:isOn() or false)
		end

		row:setVisible(visible)
	end
end

function _checkForAssignCb(action, index, combo, allIndexAssign)
	local assigncb = action and DefaultAssignCallbacks[action]

	if assigncb then
		e_guarder:addEvent(function()
			if allIndexAssign or index == 1 or not hasHotkeyBetween(action, 1, index - 1) then
				assigncb(combo, index)
			end
		end)
	end
end

function _hasKeyBind(widget, combo)
	if widget.keyboardPress and widget.keyboardPress[combo] then
		return true
	elseif widget.keyboardDown and widget.keyboardDown[combo] then
		return true
	elseif widget.keyboardUp and widget.keyboardUp[combo] then
		return true
	elseif combo == "Escape" and widget:getClassName() == "UIWindow" and widget:getId() ~= "consoleWindow" then
		return true
	end

	return false
end

function _recursiveGetFocusedChild(widget, combo, bindWidgets)
	bindWidgets = _getBindWidgets(bindWidgets)

	local focusedChild
	local count = 0

	while count < 100 and widget do
		focusedChild = widget
		widget = widget:getFocusedChild()

		if widget and not _.contains(bindWidgets, widget) and _hasKeyBind(widget, combo) then
			return nil, true
		end

		count = count + 1
	end

	return focusedChild
end

function _processHotkey(func, bits, combo, bindWidgets, action, ...)
	local focusedWidget, hasKeyBind = _recursiveGetFocusedChild(g_rootWidget, combo, bindWidgets)

	if hasKeyBind then
		return false
	end

	bits = bits or HOTKEY_BIT_GAME

	if not focusedWidget then
		if bit32.band(bits, HOTKEY_BIT_GAME) ~= 0 then
			_checkHotkeyWhileWindowHidden(action)

			return func(...)
		end

		return false
	elseif e_activateHotkeysTyping and focusedWidget:getId() == "consoleTextEdit" then
		_checkHotkeyWhileWindowHidden(action)

		return func(...)
	end

	local isNumpadKey = combo:find("Numpad") ~= nil
	local cleanKey

	if g_app.getOsCompactName() == "windows" then
		cleanKey = combo:gsub("Shift(+)", ""):gsub("Numpad", "")
	else
		cleanKey = combo:gsub("Alt(+)", ""):gsub("Shift(+)", ""):gsub("Numpad", "")
	end

	local isTypable = cleanKey:utf8len() == 1 and (not isNumpadKey or g_keyboard.isNumLockOn()) or g_keyboard.isNumLockOn() and table.contains(NumLockTypableKeys, cleanKey) or table.contains(TypableKeys, cleanKey)

	if isTypable and modules.game_console.isAlwaysActive() and not e_activateHotkeysTyping then
		return false
	end

	if focusedWidget:getClassName() == "UITextEdit" then
		if isTypable then
			return false
		elseif table.contains(TextEditKeys, combo) or table.contains(BypassableTextEditKeys, combo) and not modules.game_console.isAlwaysActive() then
			return false
		end

		if bit32.band(bits, HOTKEY_BIT_TEXTEDIT) ~= 0 or bit32.band(bits, HOTKEY_BIT_CONSOLE) ~= 0 and focusedWidget:getId() == "consoleTextEdit" then
			_checkHotkeyWhileWindowHidden(action)

			return func(...)
		end
	elseif isTypable and focusedWidget.onTextEdit then
		return false
	end

	if bit32.band(bits, HOTKEY_BIT_GAME) ~= 0 then
		_checkHotkeyWhileWindowHidden(action)

		return func(...)
	end

	return false
end

function _checkHotkeyWhileWindowHidden(action)
	if not g_game.isOnline() then
		return
	end

	if not g_window.isVisible() and (not p_lastSendAnalytics or p_lastSendAnalytics < g_clock.millis()) then
		local info = {
			hotkeyAction = action
		}

		if action:starts("action") then
			local index = action:gsub("action", "", 1)
			local itemId = modules.game_actionbar.getActionItemId(index)

			if itemId then
				info.itemId = itemId
			end
		end

		modules.stats.sendAnalytics("ClientUsage", "Report", info)

		p_lastSendAnalytics = g_clock.millis() + 1000
	end
end

function _bindKeyPress(combo, func, widgets, bindPressDelays, action)
	widgets = _getBindWidgets(widgets)

	for widget in values(widgets) do
		if _hasTemporaryKeyPressBind(combo, widget) then
			bindTemporaryKeyPress(combo, func, widget, true, action)
		else
			local data = widget:bindKeyPress(combo, func)

			if bindPressDelays then
				widget.hotkeyDataFunctions = widget.hotkeyDataFunctions or {}
				widget.hotkeyDataFunctions[combo] = {
					up = function()
						data.lastPressUpTicks = g_clock.ticks()
					end,
					down = function()
						data.lastPressDownTicks = g_clock.ticks()
					end
				}

				_bindKeyDown(combo, widget.hotkeyDataFunctions[combo].down, widget)
				widget:bindKeyUp(combo, widget.hotkeyDataFunctions[combo].up)
			end
		end
	end
end

function _bindKeyDown(combo, func, widgets, action)
	widgets = _getBindWidgets(widgets)

	for widget in values(widgets) do
		if _hasTemporaryKeyDownBind(combo, widget) then
			bindTemporaryKeyDown(combo, func, widget, true, action)
		else
			widget:bindKeyDown(combo, func)
		end
	end
end

function _unbindKeyPress(combo, func, widgets)
	widgets = _getBindWidgets(widgets)

	for widget in values(widgets) do
		if _isBoundAsTemporaryKeyPress(combo, func, widget) then
			unbindTemporaryKeyPress(combo, func, widget)
		else
			widget:unbindKeyPress(combo, func)

			if widget.hotkeyDataFunctions and widget.hotkeyDataFunctions[combo] then
				_unbindKeyDown(combo, widget.hotkeyDataFunctions[combo].down, widget)
				widget:unbindKeyUp(combo, widget.hotkeyDataFunctions[combo].up)
			end
		end
	end
end

function _unbindKeyDown(combo, func, widgets)
	widgets = _getBindWidgets(widgets)

	for widget in values(widgets) do
		if _isBoundAsTemporaryKeyDown(combo, func, widget) then
			unbindTemporaryKeyDown(combo, func, widget)
		else
			widget:unbindKeyDown(combo, func)
		end
	end
end

function _getBindWidgets(widgets)
	if not widgets then
		widgets = {
			g_gameRootPanel
		}
	elseif type(widgets) ~= "table" then
		widgets = {
			widgets
		}
	end

	return widgets
end

function _hasTemporaryKeyBind(type, combo, widget)
	type = type:capitalize()

	local restoreTable = "restoreKeyboard" .. type

	if widget[restoreTable] and widget[restoreTable][combo] and not table.empty(widget[restoreTable][combo]) then
		return true
	end

	local bindTable = "keyboard" .. type

	if not p_hotkeys[combo] and widget[bindTable] and widget[bindTable][combo] then
		return true
	end

	return false
end

function _isBoundAsTemporaryKey(bindType, combo, func, widget)
	local restoreTable = "restoreKeyboard" .. bindType:capitalize()

	if not widget[restoreTable] or not widget[restoreTable][combo] then
		return false
	end

	local processFunc = widget[restoreTable][combo][func] or func

	for data in values(widget[restoreTable][combo]) do
		if type(data) == "function" and data == processFunc or type(data) == "table" and data.callback == processFunc then
			return true
		end
	end

	return false
end

function _hasTemporaryKeyPressBind(combo, widget)
	return _hasTemporaryKeyBind("press", combo, widget)
end

function _hasTemporaryKeyDownBind(combo, widget)
	return _hasTemporaryKeyBind("down", combo, widget)
end

function _isBoundAsTemporaryKeyPress(combo, func, widget)
	return _isBoundAsTemporaryKey("press", combo, func, widget)
end

function _isBoundAsTemporaryKeyDown(combo, func, widget)
	return _isBoundAsTemporaryKey("down", combo, func, widget)
end

function bindTemporaryKey(type, combo, func, widgets, last, action)
	type = type:capitalize()

	local bindFunction = "bindKey" .. type
	local bindTable = "keyboard" .. type
	local restoreTable = "restoreKeyboard" .. type

	widgets = _getBindWidgets(widgets)

	for widget in values(widgets) do
		if not widget[restoreTable] then
			widget[restoreTable] = {}
		end

		if not widget[restoreTable][combo] then
			widget[restoreTable][combo] = {}
		end

		if widget[restoreTable][combo][func] then
			lError("trying to bind temporary function to combo %s in widget but this function was already bound to this combo in this widget", combo, widget:getId())
		else
			local function processFunc(...)
				return _processHotkey(func, nil, combo, widget, action, ...)
			end

			widget[restoreTable][combo][func] = processFunc

			if last then
				table.insert(widget[restoreTable][combo], 1, {
					callback = processFunc
				})
			else
				local currentBind = widget[bindTable] and widget[bindTable][combo]

				if currentBind then
					local currentBindData

					if type == "Press" and widget.hotkeyDataFunctions and widget.hotkeyDataFunctions[combo] then
						currentBindData = widget.hotkeyDataFunctions[combo]

						widget:unbindKeyUp(combo, currentBindData.up)
						widget:unbindKeyDown(combo, currentBindData.down)
					end

					table.insert(widget[restoreTable][combo], {
						callback = currentBind.callback,
						dataFunctions = currentBindData
					})
				end

				widget[bindFunction](widget, combo, processFunc)
			end
		end
	end
end

function unbindTemporaryKey(type, combo, func, widgets)
	type = type:capitalize()

	local bindFunction = "bindKey" .. type
	local unbindFunction = "unbindKey" .. type
	local bindTable = "keyboard" .. type
	local restoreTable = "restoreKeyboard" .. type

	widgets = _getBindWidgets(widgets)

	for widget in values(widgets) do
		local currentBind = widget[bindTable] and widget[bindTable][combo]

		if currentBind then
			if widget[restoreTable] and widget[restoreTable][combo] then
				local processFunc = widget[restoreTable][combo][func] or func

				if currentBind.callback ~= processFunc then
					local index

					for i, data in ipairs(widget[restoreTable][combo]) do
						if data.callback == processFunc then
							index = i

							break
						end
					end

					if index then
						table.remove(widget[restoreTable][combo], index)

						widget[restoreTable][combo][func] = nil
					else
						lError("trying to unbind temporary key %s combo %s from widget %s but could not find function", type, combo, widget:getId())
					end
				else
					widget[unbindFunction](widget, combo, processFunc)

					local index = #widget[restoreTable][combo]
					local restoreData = widget[restoreTable][combo][index]

					if restoreData then
						widget[bindFunction](widget, combo, restoreData.callback)

						if type == "Press" and restoreData.dataFunctions then
							widget:bindKeyUp(combo, restoreData.dataFunctions.up)
							widget:bindKeyDown(combo, restoreData.dataFunctions.down)
						end
					end

					table.remove(widget[restoreTable][combo], index)

					widget[restoreTable][combo][func] = nil
				end
			else
				lError("trying to unbind temporary key but widget does not have restoreTables. combo %s, widget %s", combo, widget:getId())
			end
		else
			lError("trying to unbind temporary key %s combo %s from widget %s but widget does not have any bind in this key", type, combo, widget:getId())
		end
	end
end

function bindTemporaryKeyPress(combo, func, widgets, last, action)
	bindTemporaryKey("press", combo, func, widgets, last, action)
end

function bindTemporaryKeyDown(combo, func, widgets, last, action)
	bindTemporaryKey("down", combo, func, widgets, last, action)
end

function unbindTemporaryKeyPress(combo, func, widgets)
	unbindTemporaryKey("press", combo, func, widgets)
end

function unbindTemporaryKeyDown(combo, func, widgets)
	unbindTemporaryKey("down", combo, func, widgets)
end
