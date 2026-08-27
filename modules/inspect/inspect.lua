-- chunkname: @/assets/modules/inspect/inspect.klua

local _onBrowseListClick, _getObjectLabel, _setupBrowseList, _updateInspectWindow, _updateWidgets, _getObjectColor, _showCopyContextMenu, _sendStageWindow, _sendCreatureWindow, _openOnObjectEditor, _openOnMapEditor, _openOnTextEditor
local p_itemColorByRarity = {
	"white",
	"#42ff9f",
	"#42b5ff",
	"#bb68ff",
	"#ffd860"
}
local p_itemColorByValue = {
	{
		value = 1000000,
		color = "#42b5ff"
	},
	{
		value = 10000,
		color = "#ffd860"
	},
	{
		value = 100,
		color = "#c9c9c9"
	},
	{
		value = 0,
		color = "#795d43"
	}
}
local p_colors = {
	npc = "#42fff2",
	creature = "#42b5ff",
	self = "#6adb35",
	ground = "#a5a19e",
	hostile = "#ff6b6b"
}
local p_prefixByCreatureType = {
	monster = "[Monster]",
	npc = "[NPC]",
	player = "[Player]"
}
local p_windows = {}

function init()
	e_styler = g_rootStyler:fork("inspect")
	e_guarder = guarder.new()

	e_guarder:connect(g_game, "onGameEnd", destroyWindows)
end

function terminate()
	e_guarder:destroy()
	destroyWindows()
end

function load(window, offsetX, offsetY)
	local settings = g_settings.getTable("text-window")
	local size = settings and settings.size or {
		width = g_window.getWidth() / 2,
		height = g_window.getHeight() / 2
	}

	window:setSize(size)

	local pos = settings and settings.pos or {
		x = (g_window.getWidth() - window:getWidth()) / 2,
		y = (g_window.getHeight() - window:getHeight()) / 2
	}

	pos.x = pos.x + (offsetX or 0)
	pos.y = pos.y + (offsetY or 0)

	window:setPosition(pos)
	window:bindRectToParent()
end

function save(window)
	local settings = {
		size = window:getSize(),
		pos = window:getPosition()
	}

	g_settings.set("text-window", settings)
end

function destroyWindow(okButton, textWindow)
	save(textWindow)
	textWindow:destroy()
	table.removevalue(p_windows, textWindow)

	return true
end

function destroyWindows()
	if table.empty(p_windows) then
		return
	end

	for _, window in pairs(p_windows) do
		save(window)
		window:destroy()
	end

	p_windows = {}
end

local function _internalReverseObjects(objects)
	local reversedObjects = {}

	for i = #objects, 1, -1 do
		table.insert(reversedObjects, objects[i])
	end

	return reversedObjects
end

function displayInspectWindow(position, groundId, objects)
	if table.empty(objects) then
		return
	end

	objects = _internalReverseObjects(objects)

	local inspectWindow = e_styler:createWidget("InspectWindow", g_rootWidget)

	inspectWindow:setOn(true)
	inspectWindow:bindRectToParent()
	inspectWindow:focus()

	inspectWindow.lookPosition = position
	inspectWindow.groundId = groundId

	_setupBrowseList(inspectWindow, objects)
	_updateInspectWindow(inspectWindow, objects[1])
	load(inspectWindow)
	table.insert(p_windows, inspectWindow)
end

function onClickInspectWindow(widget, pos, button)
	if button ~= MouseButton.Right then
		return
	end

	local inspectWindow = widget.inspectWindow

	_showCopyContextMenu(inspectWindow, pos)
end

function _onBrowseListClick(widget)
	local inspectWindow = widget.inspectWindow
	local object = widget.object

	_updateInspectWindow(inspectWindow, object)
	widget:select()
end

function _getObjectLabel(object)
	local data = object.data

	if object.type == "ground" then
		return string.format("[Ground]\n%s", data.itemId)
	elseif object.type == "item" then
		return string.format("[Item]\n%s", data.itemId)
	elseif object.type == "creature" then
		local prefix = p_prefixByCreatureType[data.creatureType]

		return string.format("%s\n%s", prefix, data.name)
	end
end

function _setupBrowseList(inspectWindow, objects)
	local objectsPanel = inspectWindow:getChildById("objectsPanel")
	local browseList = objectsPanel:getChildById("browseList")

	for _, object in ipairs(objects) do
		local browseObject = e_styler:createWidget("InspectBrowseObjectButton", browseList)

		browseObject.inspectWindow = inspectWindow
		browseObject.object = object

		connect(browseObject, "onClick", _onBrowseListClick)
		browseObject:setText(_getObjectLabel(object))

		local iconBase = browseObject:getChildById("icon")
		local icon
		local objectData = object.data

		if object.type == "creature" then
			icon = browseObject:rchild("comboBoxCreatureIcon")

			local lookType = objectData.lookType

			if lookType then
				icon:setOutfit({
					type = lookType
				})
			else
				local outfit = objectData.outfit

				if outfit then
					icon:setOutfit({
						type = outfit.lookType,
						head = outfit.lookHead,
						body = outfit.lookBody,
						legs = outfit.lookLegs,
						feet = outfit.lookFeet,
						addons = outfit.lookAddons,
						auxType = outfit.lookTypeEx
					})
				end
			end

			local cid = objectData.cid
			local creature = g_map.getCreatureById(cid)

			if creature then
				icon:setColorMap(creature:getColorMap())
			end

			local color = _getObjectColor(object)

			iconBase:setBorderColor(color)
		else
			icon = browseObject:rchild("comboBoxItemIcon")

			local itemId = objectData.itemId

			icon:setItemId(itemId)
		end

		local color = _getObjectColor(object)

		browseObject:setImageColor(color)
		browseObject:mergeStyle(OTMLNode.fromTable({
			color = color,
			["$selected"] = {
				color = color
			}
		}))
	end
end

function _updateInspectWindow(inspectWindow, object)
	local text = object.description

	inspectWindow.inspectWindowText = text
	inspectWindow.inspectWindowObject = object

	_updateWidgets(inspectWindow, object)
end

function _updateWidgets(inspectWindow, object)
	local data = object.data
	local thingName = data.name or data.itemName
	local color = _getObjectColor(object)
	local labelText = ""

	if thingName then
		labelText = thingName
	elseif object.type == "ground" then
		labelText = "Ground " .. data.itemId
	elseif object.type == "item" then
		labelText = "Item " .. data.itemId
	end

	local playerPos = g_localPlayer:getPosition()

	if playerPos.z ~= inspectWindow.lookPosition.z and inspectWindow.lookPosition.x ~= 65535 then
		local warnButton = inspectWindow:rchild("warnButton")

		warnButton:setIconColor(color)
		warnButton:show()
	end

	local objectPanel = inspectWindow:getChildById("objectPanel")
	local objectName = objectPanel:getChildById("objectName")

	objectName:setBorderColor(color)
	objectName:setColor(color)
	objectName:setText(labelText)

	local objectText = objectPanel:getChildById("objectText")
	local text = object.description

	objectText:setText(text)

	objectText.inspectWindow = inspectWindow

	local itemId = data.itemId or inspectWindow.groundId
	local objectItem = objectPanel:getChildById("objectItem")

	objectItem:setBorderColor(color)
	objectItem:setItemId(itemId)

	local objectOutfit = objectPanel:getChildById("objectOutfit")

	if object.type == "creature" then
		local cid = data.cid
		local creature = g_map.getCreatureById(cid)

		if creature then
			objectOutfit:setBorderColor(color)

			if data.lookType then
				objectOutfit:setOutfit({
					type = data.lookType
				})
			elseif data.outfit then
				objectOutfit:setOutfit({
					type = data.outfit.lookType,
					head = data.outfit.lookHead,
					body = data.outfit.lookBody,
					legs = data.outfit.lookLegs,
					feet = data.outfit.lookFeet,
					addons = data.outfit.lookAddons,
					auxType = data.outfit.lookTypeEx
				})
			end

			objectOutfit:setColorMap(creature:getColorMap())
			objectOutfit:show()
		end
	else
		objectOutfit:hide()
	end
end

function _getObjectColor(object)
	local data = object.data
	local thingName = data.name or data.itemName
	local creatureType = data.creatureType

	if creatureType then
		if data.cid == g_localPlayer:getId() then
			return p_colors.self
		elseif data.creatureType == "npc" then
			return p_colors.npc
		elseif data.hostile then
			return p_colors.hostile
		else
			return p_colors.creature
		end
	end

	if object.type == "ground" then
		return p_colors.ground
	end

	if thingName then
		local rarity = data.rarity
		local rarityColor = p_itemColorByRarity[rarity]

		if rarity and rarityColor then
			return rarityColor
		end

		local value = data.worth

		if value then
			for _, v in ipairs(p_itemColorByValue) do
				if value >= v.value then
					return v.color
				end
			end
		end
	end

	return "white"
end

local function _internalSelectOption(text, msg)
	g_window.setClipboardText(text)
	displayFadeMessage(msg, g_mouse.getCursorPosition(), 1000, true)
end

local function _internalExecuteCommand(command)
	g_game.talk(command)
	displayFadeMessage(command .. " command executed", g_mouse.getCursorPosition(), 1000, true)
end

function _showCopyContextMenu(inspectWindow, mousePos)
	local menu = e_styler:createWidget("PopupMenu")
	local object = inspectWindow.inspectWindowObject
	local data = object.data
	local positionStr = data.positionStr

	if not positionStr then
		local lookPosition = inspectWindow.lookPosition

		positionStr = string.format("{ x = %.3f, y = %.3f, z = %s }", lookPosition.x, lookPosition.y, lookPosition.z)
	end

	mousePos = mousePos or {
		x = inspectWindow:getX() + inspectWindow:getWidth() * 0.5,
		y = inspectWindow:getY() + inspectWindow:getHeight() * 0.8
	}

	menu:addOption(tr("Copy Position"), function()
		_internalSelectOption(positionStr, tr("Position copied"))
	end)

	if data.relativePosition then
		menu:addOption(tr("Copy Relative Position"), function()
			_internalSelectOption(string.format("{ x = %d, y = %d, z = %d }", data.relativePosition.x, data.relativePosition.y, data.relativePosition.z), tr("Relative Position copied"))
		end)
	end

	local type = object.type

	if modules.diagnostic then
		if type == "creature" and (data.creatureFile or data.creatureFileXML) and g_app.getCompactName() == "pxgme" then
			if data.creatureFile then
				menu:addOption(tr("Copy File"), function()
					_internalSelectOption(data.creatureFile.path, tr("File Copied"))
				end)
			end

			if data.creatureFileXML then
				menu:addOption(tr("Copy XML File"), function()
					_internalSelectOption(data.creatureFileXML.path, tr("XML File Copied"))
				end)
			end
		end

		menu:addOption(tr("Open on Object Editor"), function()
			local categoryId = type == "creature" and 1 or 0
			local thingId = data.itemId or data.lookType

			_openOnObjectEditor(categoryId, thingId)
		end)

		if data.mapPath then
			local position = inspectWindow.lookPosition

			if data.relativePosition then
				position = data.relativePosition
			end

			menu:addOption(tr("Open on Map Editor"), function()
				_openOnMapEditor(data.mapPath, position, data.itemId)
			end)
		end

		if g_app.getCompactName() == "rpgclient" then
			menu:addOption("Get Quick Join", function()
				_internalExecuteCommand("/getQuickJoin")
			end)
			menu:addOption("Get Open Map", function()
				_internalExecuteCommand("/getOpenMap")
			end)
		end

		if type == "creature" and data.creatureFile or data.spellFiles or data.creatureFileXML then
			local files

			if data.creatureFile then
				files = files or {}

				table.insert(files, {
					data.creatureFile.text,
					function()
						_openOnTextEditor(data.creatureFile.path)
					end
				})
			end

			if data.spellFiles then
				files = files or {}

				for _, spellFile in ipairs(data.spellFiles) do
					if spellFile.path then
						table.insert(files, {
							spellFile.text,
							function()
								_openOnTextEditor(spellFile.path)
							end
						})
					elseif spellFile.subSpells then
						if #spellFile.subSpells == 1 then
							table.insert(files, {
								spellFile.text,
								function()
									_openOnTextEditor(spellFile.subSpells[1].path)
								end
							})
						else
							local subSpells = {}

							for _, subSpellFile in ipairs(spellFile.subSpells) do
								table.insert(subSpells, {
									subSpellFile.text,
									function()
										_openOnTextEditor(subSpellFile.path)
									end
								})
							end

							table.insert(files, {
								spellFile.text,
								[4] = subSpells
							})
						end
					end
				end
			end

			if files then
				menu:addOption(tr("Open Script"), nil, nil, files)
			end

			if data.creatureFileXML then
				menu:addOption(tr("Open XML"), nil, nil, {
					{
						data.creatureFileXML.text,
						function()
							_openOnTextEditor(data.creatureFileXML.path)
						end
					}
				})
			end
		end
	end

	if type == "ground" then
		menu:addOption(tr("Copy ItemId"), function()
			_internalSelectOption(data.itemId, tr("ItemId copied"))
		end)
	elseif type == "item" then
		menu:addOption(tr("Copy ItemId"), function()
			_internalSelectOption(data.itemId, tr("ItemId copied"))
		end)

		if data.itemName then
			menu:addOption(tr("Copy ItemName"), function()
				_internalSelectOption(data.itemName, tr("ItemName copied"))
			end)
		end
	elseif type == "creature" then
		local creatureType = data.creatureType

		if creatureType == "player" then
			-- block empty
		elseif creatureType == "monster" then
			if data.spawnName and data.spawnName ~= "" and g_app.getCompactName() == "pxgme" then
				menu:addOption(tr("Copy SpawnName"), function()
					_internalSelectOption(data.spawnName, tr("SpawnName copied"))
				end)
			end
		elseif creatureType == "npc" then
			menu:addOption(tr("Copy SpawnName"), function()
				_internalSelectOption(data.spawnName, tr("SpawnName copied"))
			end)
			menu:addOption(tr("Set Stage"), function()
				_sendStageWindow(inspectWindow, object)
			end)
		end

		if data.lookType and g_app.getCompactName() == "pxgme" then
			menu:addOption(tr("Copy LookType"), function()
				_internalSelectOption(data.lookType, tr("LookType copied"))
			end)
		elseif data.outfit then
			menu:addOption(tr("Copy LookType"), function()
				_internalSelectOption(data.outfit.lookType, tr("LookType copied"))
			end)
			menu:addOption(tr("Copy Outfit"), function()
				local outfit = data.outfit
				local addons = ""

				if outfit.lookAddons ~= 0 then
					addons = string.format(", lookAddons = %d", outfit.lookAddons)
				end

				local typeEx = ""

				if outfit.lookTypeEx ~= 0 then
					typeEx = string.format(", lookTypeEx = %d", outfit.lookTypeEx)
				end

				local outfitColors = string.format("{ lookType = %d, lookHead = %d, lookBody = %d, lookLegs = %d, lookFeet = %d%s%s }", outfit.lookType, outfit.lookHead, outfit.lookBody, outfit.lookLegs, outfit.lookFeet, addons, typeEx)

				_internalSelectOption(outfitColors, tr("Outfit copied"))
			end)
		end

		menu:addOption(tr("Copy Cid"), function()
			_internalSelectOption(data.cid, tr("Cid copied"))
		end)
		menu:addOption(tr("Copy Text"), function()
			_internalSelectOption(object.description, tr("Text copied"))
		end)
		menu:addOption(tr("Edit Outfit"), function()
			_sendCreatureWindow(inspectWindow, object)
		end)
	end

	menu:display(mousePos)
end

function _sendStageWindow(inspectWindow, object)
	local data = object.data
	local stageWindow = e_styler:createWidget("StageWindow", inspectWindow)

	stageWindow.npcSpawnName = data.spawnName

	stageWindow:setOn(true)
	stageWindow:focus()
	stageWindow:centerIn("parent")

	local spinBox = stageWindow:getChildById("spinBox")

	spinBox:setMinimum(1)
	spinBox:setMaximum(1000)

	local currentStage = data.currentNpcStage

	spinBox:setValue(currentStage)

	local function cancelCallback()
		if not stageWindow:isDestroyed() then
			stageWindow:destroy()

			return true
		end
	end

	local cancelButton = stageWindow:child("cancelButton")

	cancelButton.onClick = cancelCallback

	connect(stageWindow, "onEscape", cancelCallback)
end

function onConfirmStageWindow(stageWindow)
	local inspectWindow = stageWindow:getParent()
	local spinBox = stageWindow:getChildById("spinBox")
	local spawnName = stageWindow.npcSpawnName
	local stage = spinBox:getValue()

	if g_app.getCompactName() == "pxgme" then
		g_game.talk(string.format("/setNpcStage %s,%s", spawnName, stage))
	else
		g_game.talk(string.format("/setNpcStage %s;%s", spawnName, stage))
	end

	displayFadeMessage(string.format("'%s' stage set to %s", spawnName, stage), g_mouse.getCursorPosition(), 1000, true)
	stageWindow:destroy()

	if g_keyboard.isShiftPressed() then
		save(inspectWindow)
		inspectWindow:destroy()
		table.removevalue(p_windows, inspectWindow)
	end
end

function _sendCreatureWindow(inspectWindow, object)
	local data = object.data
	local creature = g_map.getCreatureById(data.cid)

	if not creature then
		return
	end

	local currentDisp = creature:getJumpOffset()
	local currentDispY = currentDisp.x
	local currentDispX = currentDisp.y
	local currentJumpSink = creature:getJumpSink()
	local currentDirection = creature:getDirection()
	local creatureWindow = e_styler:createWidget("CreatureWindow", inspectWindow)

	creatureWindow:setOn(true)
	creatureWindow:focus()
	creatureWindow:centerIn("parent")

	local frame = creatureWindow:rchild("spinBoxFrame")

	frame:setMinimum(1)
	frame:setMaximum(creature:getAnimationPhases())

	function frame:onValueChange(value)
		creature:addCustomAnimationPhase(value - 1)
	end

	local direction = creatureWindow:rchild("spinBoxDirection")

	direction:setMinimum(0)
	direction:setMaximum(3)
	direction:setValue(currentDirection)

	function direction:onValueChange(value)
		creature:setDirection(value)
	end

	local x = creatureWindow:rchild("spinBoxDispX")
	local y = creatureWindow:rchild("spinBoxDispY")

	x:setMinimum(-32)
	y:setMinimum(-32)
	x:setMaximum(32)
	y:setMaximum(32)
	x:setValue(currentDisp.x)
	y:setValue(currentDisp.y)

	function x:onValueChange(value)
		local xDisp = value
		local yDisp = y:getValue()

		creature:setJumpSink(false)
		creature:setJumpOffset(xDisp, yDisp)
	end

	function y:onValueChange(value)
		local xDisp = x:getValue()
		local yDisp = value

		creature:setJumpSink(false)
		creature:setJumpOffset(xDisp, yDisp)
	end

	local okButton = creatureWindow:rchild("okButton")

	function okButton.onClick()
		creatureWindow:destroy()
	end

	local function cancelCallback()
		creature:setJumpSink(currentJumpSink)
		creature:setJumpOffset(currentDispY, currentDispX)
		creature:setDirection(currentDirection)
		creature:clearCustomAnimationPhases()

		if not creatureWindow:isDestroyed() then
			creatureWindow:destroy()

			return true
		end
	end

	local cancelButton = creatureWindow:rchild("cancelButton")

	cancelButton.onClick = cancelCallback

	connect(creatureWindow, "onEscape", cancelCallback)
end

function _openOnObjectEditor(categoryId, thingId)
	if not modules.diagnostic then
		lError("\"%s\" failed because \"diagnostic\" module is not loaded. Make sure you have the \"-dh\" parameter on your client.", tr("Open on Object Editor"))

		return
	end

	modules.diagnostic.openObjectEditor(categoryId, thingId)
end

function _openOnMapEditor(map, position, itemId)
	if not modules.diagnostic then
		lError("\"%s\" failed because \"diagnostic\" module is not loaded. Make sure you have the \"-dh\" parameter on your client.", tr("Open on Map Editor"))

		return
	end

	modules.diagnostic.openMapEditor(map, position, itemId)
end

function _openOnTextEditor(file)
	if not modules.diagnostic then
		lError("\"%s\" failed because \"diagnostic\" module is not loaded. Make sure you have the \"-dh\" parameter on your client.", tr("Open on Text Editor"))

		return
	end

	local paths = modules.diagnostic.getServerProjectFiles()

	modules.diagnostic.openTextEditor(paths, file)
end
