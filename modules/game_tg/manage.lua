-- chunkname: @/assets/modules/game_tg/manage.klua

local _getCurrentReset, _internalPublishReset, _internalSaveReset, p_publishInputBox, p_saveInputBox

function onManagementVisibilityChange(visible)
	if visible then
		g_game.sendExtended(e_opcode, "show-first-reset")
		clearManage()
	end
end

function _getCurrentReset()
	local resetsList = e_manageWindow:rchild("savedResetsList")
	local focusedChild = resetsList:getFocusedChild()

	return focusedChild and focusedChild:getText()
end

function populateResetsList(list, keysInfo, currentKey)
	if table.empty(list) then
		return
	end

	e_manageWindow:rchild("leftPanel"):clearText()
	e_manageWindow:rchild("buttonsPanel"):setChecked(false)

	local resetsList = e_manageWindow:rchild("savedResetsList")

	resetsList:destroyChildren()

	for key in ivalues(list) do
		local widget = e_styler:createWidget("SavedReset", resetsList)

		widget:setText(key)
		widget:setImageSource(gameutil.getClanImage(keysInfo[key]:lower()))

		if currentKey == key then
			widget:focus()
		end
	end
end

function populatePokemons(list)
	if not list then
		return
	end

	local panel = e_manageWindow:rchild("infoContent")

	panel:destroyChildren()

	for i, pokemon in ipairs(list.pokemons) do
		local widget = e_styler:createWidget("InfoTableContentRow", panel)
		local image = widget:rchild("image")
		local pokemonName = pokemon.name:ucnonspaces()

		widget.index = i
		widget.name = pokemonName

		image:setImageSource(gameutil.getPokeImage(pokemon.pokeId, pokemon.shinyId))
		image:setTooltip(pokemonName)

		local name = widget:rchild("name")

		name:setText(pokemonName)

		local activeHelds = widget:rchild("activeHelds")

		for _, held in ipairs(pokemon.helds) do
			local heldWidget = e_styler:createWidget("TGHeldItem", activeHelds)

			heldWidget:setItemId(held.itemId)
			heldWidget:setTooltip(held.name)
		end

		local inactiveHelds = widget:rchild("inactiveHelds")

		for _, held in ipairs(pokemon.inactiveHelds) do
			local heldWidget = e_styler:createWidget("TGHeldItem", inactiveHelds)

			heldWidget:setItemId(held.itemId)
			heldWidget:setTooltip(held.name)
		end
	end
end

function clearManage()
	e_manageWindow:rchild("infoContent"):destroyChildren()
	e_manageWindow:rchild("savedResetsList"):destroyChildren()
	e_manageWindow:rchild("leftPanel"):setText(tr("No saved resets"))
	e_manageWindow:rchild("buttonsPanel"):setChecked(true)
end

function onChangeSavedReset(widget, reason)
	if not widget or reason == FocusReason.Active then
		return
	end

	local key = widget:getText()

	g_game.sendExtended(e_opcode, "show-reset", key)
end

function loadReset()
	local key = _getCurrentReset()

	if not key then
		return
	end

	g_game.sendExtended(e_opcode, "load-reset", key)
end

function publishReset()
	if p_publishInputBox and not p_publishInputBox:isDestroyed() then
		p_publishInputBox:destroy()
	end

	local key = _getCurrentReset()

	if not key then
		return
	end

	p_publishInputBox = e_styler:createRootWidget("InputBox")

	p_publishInputBox:setText(tr("Publish Reset"))
	p_publishInputBox:setCallbacks(_internalPublishReset)

	local lineEdit = p_publishInputBox:addLineEdit(tr("Name"))

	lineEdit:setMaxLength(50)

	local comboBox = p_publishInputBox:addComboBox(tr("Category"), {
		{
			"PvE",
			0
		},
		{
			"PvP",
			1
		}
	})

	p_publishInputBox:display()
	connect(p_publishInputBox, "onDestroy", function()
		e_guarder:remove(p_publishInputBox)

		p_publishInputBox = nil
	end)
	e_guarder:acquire(p_publishInputBox)
end

function _internalPublishReset(name, category)
	local key = _getCurrentReset()

	if not name or name == "" or not key then
		return
	end

	g_game.sendExtended(e_opcode, "publish-reset", key, name, category.data)
end

function updateReset()
	local key = _getCurrentReset()

	if not key then
		return
	end

	local message = tr("Are you sure you want to overwrite %s?\nIf you have a public reset with the same name, it won't be affected.", key)
	local msgBox = UIMessageBox.displayYesNoBox("MessageBox", "xf128", message, function()
		g_game.sendExtended(e_opcode, "overwrite-reset", key)
	end)

	msgBox:setDestroyOnLoseFocus(true)
end

function deleteReset()
	local key = _getCurrentReset()

	if not key then
		return
	end

	local message = tr("Are you sure you want to delete %s?", key)
	local msgBox = UIMessageBox.displayYesNoBox("MessageBox", "xf128", message, function()
		g_game.sendExtended(e_opcode, "remove-reset", key)
	end)

	msgBox:setDestroyOnLoseFocus(true)
end

function saveReset()
	if p_saveInputBox and not p_saveInputBox:isDestroyed() then
		p_saveInputBox:destroy()
	end

	p_saveInputBox = e_styler:createRootWidget("InputBox")

	p_saveInputBox:setText(tr("Save Reset"))
	p_saveInputBox:setCallbacks(_internalSaveReset)

	local lineEdit = p_saveInputBox:addLineEdit(tr("Name"))

	lineEdit:setMaxLength(15)

	local checkBox = p_saveInputBox:addCheckBox(tr("Public Reset"), false)
	local comboBox = p_saveInputBox:addComboBox(tr("Category"), {
		{
			"PvE",
			0
		},
		{
			"PvP",
			1
		}
	})
	local comboBoxLabel = p_saveInputBox:getChildByIndex(#p_saveInputBox:getChildren() - 1)

	comboBox:hide()
	comboBoxLabel:hide()
	p_saveInputBox:display()
	connect(checkBox, "onClickCheck", function(self, checked)
		comboBox:setVisible(checked)
		comboBoxLabel:setVisible(checked)
	end)
	connect(p_saveInputBox, "onDestroy", function()
		e_guarder:remove(p_saveInputBox)

		p_saveInputBox = nil
	end)
	e_guarder:acquire(p_saveInputBox)
end

function _internalSaveReset(key, isPublicReset, category)
	if key == "" or not key then
		return
	end

	g_game.sendExtended(e_opcode, "save-reset", key, isPublicReset, isPublicReset and category.data or 0)
end
