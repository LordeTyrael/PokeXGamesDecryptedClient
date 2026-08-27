-- chunkname: @/assets/modules/game_viplist/viplist.klua

local s_hideCategories, s_hideOffline, s_vipInfo, s_vipCategories, p_lastAddedInfo, p_lastUserEdit
local p_iconsInfo = {}

function init()
	e_styler = g_styler:fork("viplist"):import("addwindow"):import("editwindow")
	e_vipWindow = e_styler:createWidget("VipListWindow")

	e_vipWindow:setup(g_gameRootPanel:getChildById("gameRightPanel"))

	e_options = e_vipWindow:rchild("options")

	e_options:show()

	local scrollbar = e_vipWindow:getChildById("contentsScrollBar")

	scrollbar:mergeStyle(OTMLNode.fromValue({
		["$on"] = {
			width = "0"
		}
	}))

	e_vipAddWindow = e_styler:createWidget("VipAddWindow", g_gameRootPanel)
	e_vipEditWindow = e_styler:createWidget("VipEditWindow", g_gameRootPanel)
	e_guarderEvents = guarder.new()
	e_guarder = guarder.new(e_guarderEvents, e_vipWindow, e_vipAddWindow, e_vipEditWindow)

	e_guarder:connect(e_options, "onClick", toggleVipOptions)
	e_guarder:connect(g_game, "onGameStart", online)
	e_guarder:connect(g_game, "onGameEnd", offline)
	e_guarder:connect(g_game, "onWatchStart", onWatchStart)
	e_guarder:connect(g_game, "onWatchEnd", onWatchEnd)
	e_guarder:connect(g_game, "onAddVip", _onAddVip)
	e_guarder:connect(g_game, "onVipStateChange", _onVipStateChange)
	e_guarder:connect(e_vipWindow, "onMouseDown", _onVipListMouseDown)
	e_guarder:connect(e_vipWindow, "onResizeBorderMouseMove", function()
		resetLastEditTime()
		_resizeWindowToFitOnline()
	end)
	e_guarder:connect(e_vipWindow, "onOpen", function()
		getTopMenuButton():setOn(true)
	end)
	e_guarder:connect(e_vipWindow, "onClose", function()
		getTopMenuButton():setOn(false)
	end)
	getTopMenuButton():setOn(e_vipWindow:isOpen())

	s_hideOffline = g_settings.getBoolean("viplist-hide-offline")
	s_hideCategories = g_settings.getBoolean("viplist-hide-categories")

	e_vipListPanel:setCustomState("categoryHidden", s_hideCategories)
	setResizeWindowToFitOnline(g_settings.getBoolean("viplist-resize-to-fit-online", false))

	s_vipCategories = {
		{
			order = 1,
			id = "default",
			name = tr("General")
		}
	}
	s_vipInfo = {}

	local visible = g_settings.getBoolean("viplist-options-visible", true)

	e_vipOptions:setVisible(visible)

	function e_vipOptions:onVisibilityChange(visible)
		e_guarder:addEvent(function()
			local minimumHeight = VIP_CONTENT_MINIMUM_HEIGHT

			minimumHeight = visible and minimumHeight + dpunittopixels("36sp") or minimumHeight

			e_vipWindow:setContentMinimumHeight(minimumHeight)

			if not e_vipWindow.isMinimized and minimumHeight > e_vipWindow:getHeight() then
				e_vipWindow:setContentHeight(minimumHeight)
			end

			_resizeWindowToFitOnline()
		end)
	end

	emit(e_vipOptions, "onVisibilityChange", visible)
	setupEditIcons()

	if g_game.isOnline() then
		online()
	end
end

function terminate()
	e_guarder:destroy()
end

function online()
	refresh(true)
end

function offline()
	if e_dragPreviewLabel then
		e_guarder:release(e_dragPreviewLabel)
	end

	e_vipWindow:saveSettings()
	saveSettings()
	clear()
	e_guarderEvents:releaseAll()
	e_vipAddWindow:hide()
	e_vipEditWindow:hide()
end

function onWatchStart()
	refresh(true)
	e_options:hide()
	e_vipOptions:hide()
end

function onWatchEnd()
	saveSettings()
	clear()
	e_guarderEvents:releaseAll()
	e_options:show()

	if g_settings.getBoolean("viplist-options-visible", true) then
		e_vipOptions:show()
	end
end

function saveSettings()
	g_settings.set("viplist-categories-" .. g_account:getSettingsHash(), s_vipCategories)
	g_settings.set("viplist-info-" .. g_account:getSettingsHash(), s_vipInfo)
	g_settings.set("viplist-resize-to-fit-online", s_resizeToFitOnline)
end

function toggle()
	local isOpen = e_vipWindow:isOpen()

	if isOpen then
		e_vipWindow:close()
	else
		e_vipWindow:open()
	end
end

function getTopMenuButton()
	return modules.game_topmenu.getButton("viplistButton")
end

function refresh(load)
	if load then
		s_vipCategories = g_settings.getTable("viplist-categories-" .. g_account:getSettingsHash()) or s_vipCategories
		s_vipInfo = g_settings.getTable("viplist-info-" .. g_account:getSettingsHash()) or s_vipInfo
	end

	clear()

	if not isHidingCategories() then
		table.sort(s_vipCategories, function(a, b)
			return a.order < b.order
		end)

		for i, category in ipairs(s_vipCategories) do
			category.order = i
			category.id = tostring(category.id)
			category.name = tostring(category.name)

			addCategory(category.id, category.name, true, category.minimized)
		end
	end

	for id, vip in pairs(g_game.getVips()) do
		_onAddVip(id, unpack(vip))
	end

	e_addGroupButton:setVisible(not isHidingCategories())
	_resizeWindowToFitOnline()
end

function clear()
	e_vipAddWindow.categoryWidget = nil

	e_vipListPanel:destroyChildren()
end

function setupEditIcons()
	e_iconsPanel:destroyChildren()
	e_styler:createWidget("IconSquare", e_iconsPanel):setId("icon-none")

	for _, icon in ipairs(VipIcons) do
		p_iconsInfo[icon.id] = icon

		local iconWidget = e_styler:createWidget("IconSquare", e_iconsPanel)

		iconWidget:setId("icon-" .. icon.id)

		if icon.source:find("@Font") or g_resources.guessFileExists(icon.source, "png") then
			iconWidget:setIconSource(icon.source)
		end

		iconWidget:setIconColor(icon.defaultColor or "white")
		iconWidget:setCustomState("isFont", icon.source:find("@Font"))
	end

	e_colorsPanel:destroyChildren()

	for _, color in ipairs(VipIconsColor) do
		local iconWidget = e_styler:createWidget("ColorSquare", e_colorsPanel)

		iconWidget:setId("color-" .. color)
		iconWidget:setBackgroundColor(color)

		iconWidget.colorId = color
	end
end

function showAddWindow(isCategory, categoryWidget)
	if isCategory and #s_vipCategories >= CATEGORIES_LIMIT then
		local errorBox = UIMessageBox.displayOkBox("MessageBox", "xf128", tr("You have reached the limit amount of groups."))

		errorBox:setDestroyOnLoseFocus(true)

		return
	end

	if isCategory and categoryWidget then
		e_vipAddWindow:change()
		e_vipAddWindow:setText(tr("Rename %s", categoryWidget:getText()))
	else
		e_vipAddWindow:unchange()
	end

	e_vipAddWindow:child("name"):clearText()
	e_vipAddWindow:setChecked(isCategory)

	e_vipAddWindow.categoryWidget = categoryWidget

	e_vipAddWindow:centerIn("parent")
	e_vipAddWindow:show()
	e_vipAddWindow:raise()
	e_vipAddWindow:focus()
end

function showEditWindow(vipId)
	local vipLabel

	if type(vipId) == "userdata" then
		vipLabel = vipId
		vipId = vipLabel:getId()
	else
		vipLabel = e_vipListPanel:child(vipId)
	end

	if not vipLabel then
		return
	end

	local vipInfo = s_vipInfo[vipId] or {}

	e_vipEditWindow.vipId = vipId

	e_vipEditWindow:setText(tr("Edit %s", vipLabel:getText()))

	local descEdit = e_vipEditWindow:child("desc")

	descEdit:setText(vipInfo.desc or "")
	descEdit:unfocus()

	if vipInfo.iconId then
		local iconWidget = e_iconsPanel:child("icon-" .. vipInfo.iconId)

		if iconWidget then
			e_iconsPanel:focusChild(iconWidget)
		end

		if vipInfo.iconColor then
			e_colorsPanel:focusChild(e_colorsPanel:child("color-" .. vipInfo.iconColor))
		else
			e_colorsPanel:focusChild(e_colorsPanel:getChildByIndex(1))
		end
	end

	e_vipEditWindow:centerIn("parent")
	e_vipEditWindow:show()
	e_vipEditWindow:raise()
	e_vipEditWindow:focus()
end

function resetLastEditTime()
	p_lastUserEdit = os.time()
end

function setResizeWindowToFitOnline(on)
	s_resizeToFitOnline = on

	if on then
		_resizeWindowToFitOnline()
	end

	e_autoResizeButton:setOn(on)
end

function toggleVipOptions()
	local visible = not e_vipOptions:isVisible()

	e_vipOptions:setVisible(visible)
	g_settings.set("viplist-options-visible", visible)
end

function onConfirmAdd(self)
	local addName = self:child("name"):getText():trim()

	if addName ~= "" then
		if self:isChecked() then
			if self.categoryWidget then
				renameCategory(self.categoryWidget, addName)
			else
				addCategory(addName:lower(), addName)

				if isHidingCategories() then
					hideCategories(false)
				end
			end
		else
			if self.categoryWidget then
				p_lastAddedInfo = {
					name = addName:lower(),
					category = self.categoryWidget.tableId
				}
			else
				p_lastAddedInfo = nil
			end

			g_game.addVip(addName)
		end
	end

	self:hide()
end

function onConfirmVipEdit(self)
	local vipLabel = e_vipListPanel:child(self.vipId)

	if not vipLabel then
		return
	end

	local icon = e_iconsPanel:getFocusedChild()
	local color = e_colorsPanel:getFocusedChild()

	editVip(vipLabel, self:child("desc"):getText(), icon and icon:getId():sub(6), color and color:getId():sub(7))
	self:hide()
end

function editVip(label, desc, icon, iconColor, load)
	local iconWidget = label:child("vipIcon")

	if icon and icon ~= "none" and p_iconsInfo[icon] then
		local iconInfo = p_iconsInfo[icon]

		iconWidget:setIconSource(iconInfo.source)
		iconWidget:setIconColor(iconColor or iconInfo.defaultColor or "white")
		iconWidget:setCustomState("isFont", iconInfo.source:find("@Font"))
		iconWidget:enable()
	else
		iconWidget:disable()

		icon = nil
	end

	if desc then
		label:setTooltip(desc)
		label:setTooltipDelay(VIP_TOOLTIP_DELAY_WITH_DESC)
	else
		_resetVipTooltip(label, label:getText())
	end

	if not load then
		local vipId = label:getId()
		local vipInfo = s_vipInfo[vipId] or {}

		vipInfo.desc = desc ~= "" and desc or nil
		vipInfo.iconId = icon
		vipInfo.iconColor = iconColor
		s_vipInfo[vipId] = vipInfo
	end
end

function addCategory(id, categoryName, load)
	local categoryId = "vipCategory-" .. id

	if e_vipListPanel:child(categoryId) then
		return
	end

	if not load then
		table.insert(s_vipCategories, {
			id = id,
			name = categoryName,
			order = #s_vipCategories + 1
		})
	end

	local category = e_styler:createWidget("VipListCategory")

	category:setId(categoryId)
	category:setText(categoryName)
	category:child("count"):setText("(0/0)")

	category.tableId = id
	category.children = {}
	category.onClick = _onCategoryButtonClick
	category.onMouseDown = _onCategoryButtonMouseDown
	category.onDragEnter = _onVipListLabelDragEnter
	category.onDragMove = _onVipListLabelDragMove
	category.onDragLeave = _onVipListLabelDragLeave

	e_vipListPanel:insertChild(1, category)
end

function removeCategory(widget)
	for _, child in ipairs(widget.children) do
		local vipId = child:getId()
		local vipInfo = s_vipInfo[vipId]

		if vipInfo then
			vipInfo.category = nil
		end
	end

	_.pull(s_vipCategories, _.findWhere(s_vipCategories, {
		id = widget.tableId
	}))
	refresh()
end

function renameCategory(widget, newName)
	local categoryInfo = _.findWhere(s_vipCategories, {
		id = widget.tableId
	})

	categoryInfo.name = newName

	local newId = newName:lower()

	if categoryInfo.id ~= "default" and not e_vipListPanel:child("vipCategory-" .. newId) then
		local oldId = categoryInfo.id

		categoryInfo.id = newId

		widget:setId("vipCategory-" .. newId)

		widget.tableId = newId

		for vip in values(s_vipInfo) do
			if vip.category == oldId then
				vip.category = newId
			end
		end
	end

	widget:setText(newName)
end

function insertVipInCategory(vipLabel, categoryId, isHidden)
	local categoryWidget

	if not isHidingCategories() then
		categoryWidget = categoryId and e_vipListPanel:child("vipCategory-" .. categoryId)
		categoryWidget = categoryWidget or e_vipListPanel:child("vipCategory-default")
	end

	local shouldReplace
	local nameLower = vipLabel:getText():lower()
	local state = vipLabel.vipState
	local lastChild = categoryWidget
	local children = categoryWidget and categoryWidget.children or e_vipListPanel:getChildren()

	local function isStateHigher(a, b)
		a = a == VipState.Online and VipState.Spectating + 1 or a
		b = b == VipState.Online and VipState.Spectating + 1 or b

		return b < a
	end

	for _, child in ipairs(children) do
		lastChild = child

		if child.vipState and isStateHigher(state, child.vipState) or state == child.vipState and nameLower < child:getText():lower() then
			shouldReplace = true

			break
		end
	end

	if shouldReplace then
		e_vipListPanel:insertChild(lastChild:getIndex(), vipLabel)
	else
		e_vipListPanel:insertChild(lastChild and lastChild:getIndex() + 1 or #children + 1, vipLabel)
	end

	if categoryWidget then
		local categoryInfo = _.findWhere(s_vipCategories, {
			id = categoryWidget.tableId
		})
		local minimized = categoryInfo and categoryInfo.minimized

		if not minimized and #categoryWidget.children == 0 then
			categoryWidget:setOn(true)
			categoryWidget:child("icon"):forwardTransitions()
		end

		table.insert(categoryWidget.children, vipLabel)
		table.sort(categoryWidget.children, function(a, b)
			return a:getIndex() < b:getIndex()
		end)
		vipLabel:setChecked(true)
		vipLabel:setVisible(not isHidden and categoryWidget:isOn())

		vipLabel.categoryWidget = categoryWidget

		updateCategoryCount(categoryWidget)
	else
		vipLabel:setChecked(false)
	end

	_resizeWindowToFitOnline()
end

function updateCategoryCount(category)
	local onlineCount, totalCount = 0, 0

	for _, child in ipairs(category.children) do
		onlineCount = onlineCount + (child.vipState ~= VipState.Offline and 1 or 0)
		totalCount = totalCount + 1
	end

	category:child("count"):setText(string.format("(%d/%d)", onlineCount, totalCount))

	if totalCount == 0 then
		category:setOn(false)
	end

	category.onlineCount = onlineCount
end

function toggleCategory(category, expanded)
	expanded = expanded ~= nil and expanded or not category:isOn()

	if category.children then
		category:setOn(expanded)

		for _, child in ipairs(category.children) do
			child:setVisible(expanded and (child.vipState ~= VipState.Offline or not isHidingOffline()))
		end
	end

	local categoryInfo = _.findWhere(s_vipCategories, {
		id = category.tableId
	})

	if categoryInfo then
		categoryInfo.minimized = not expanded
	end

	_resizeWindowToFitOnline()
end

function hideCategories(state)
	s_hideCategories = state

	g_settings.set("viplist-hide-categories", state)
	e_vipListPanel:setCustomState("categoryHidden", state)
	refresh()
end

function hideOffline(state)
	s_hideOffline = state

	g_settings.set("viplist-hide-offline", state)
	refresh()
end

function isHidingCategories()
	return s_hideCategories
end

function isHidingOffline()
	return s_hideOffline
end

function getVipWidgets()
	return {
		e_vipWindow,
		e_vipAddWindow,
		e_vipEditWindow
	}
end

function showContextMenu(mousePos)
	local menu = e_styler:createWidget("PopupMenu", _getGameParent())
	local addSeparator

	if not g_game.isWatching() then
		menu:addOption(tr("Add new Friend"), function()
			showAddWindow()
		end)

		addSeparator = true
	end

	if not isHidingCategories() then
		menu:addOption(tr("Add new Group"), function()
			showAddWindow(true)
		end)

		addSeparator = true
	end

	if addSeparator then
		menu:addSeparator()
	end

	if not isHidingCategories() then
		menu:addOption(tr("Hide Groups"), function()
			hideCategories(true)
		end)
	else
		menu:addOption(tr("Show Groups"), function()
			hideCategories(false)
		end)
	end

	if not isHidingOffline() then
		menu:addOption(tr("Hide Offline"), function()
			hideOffline(true)
		end)
	else
		menu:addOption(tr("Show Offline"), function()
			hideOffline(false)
		end)
	end

	menu:display(mousePos)
end

function _moveVipToCategory(self, categoryId)
	if self.categoryWidget and self.categoryWidget.tableId == categoryId then
		return
	end

	local hidden = self.vipState == VipState.Offline and isHidingOffline()

	_onRemoveVip(self)
	self:setParent(_getGameParent())
	insertVipInCategory(self, categoryId, hidden)

	local vipId = self:getId()
	local vipInfo = s_vipInfo[vipId] or {}

	vipInfo.category = categoryId ~= "default" and categoryId or nil
	s_vipInfo[vipId] = vipInfo
end

function _resetVipTooltip(label, name)
	label:setTooltip(string.format(label.baseTooltip, name))
	label:setTooltipDelay(VIP_TOOLTIP_DELAY_WITHOUT_DESC)
end

function _resizeWindowToFitOnline()
	if not s_resizeToFitOnline or e_vipWindow.isMinimized then
		return
	end

	if p_lastUserEdit and p_lastUserEdit + USER_EDIT_RESIZE_COOLDOWN > os.time() then
		e_guarderEvents:rescheduleEvent("resize-to-fit-online", function()
			_resizeWindowToFitOnline()
		end, 1000)

		return
	end

	local height = 0

	for child in ivalues(e_vipListPanel:getChildren()) do
		if child:isExplicitlyVisible() and _shouldShowVip(child) then
			height = height + child:getHeight()
		end
	end

	if height == 0 and not isHidingCategories() then
		local firstCategory = e_vipListPanel:getChildByIndex(1)

		if firstCategory then
			height = firstCategory:getHeight()
		end
	end

	if e_vipOptions:isVisible() then
		height = height + e_vipOptions:getHeight()
	end

	height = math.max(height, VIP_CONTENT_MINIMUM_HEIGHT)

	if height ~= e_vipWindow.bottomResizeBorder:getBoundWidgetSize() - e_vipWindow:getBaseHeight() then
		e_vipWindow:setContentHeight(height)
		e_contentsScrollBar:reset()
		e_autoResizeButton:setCustomState("animated", true)
		e_guarder:rescheduleEvent("resize-finish-animation", function()
			e_autoResizeButton:setCustomState("animated", false)
		end, 400)
	end
end

function _shouldShowCategory(categoryWidget)
	if isHidingCategories() then
		return false
	end

	local lastCategory, lastCategoryWidget

	for category in ivalues(s_vipCategories) do
		local _categoryWidget = e_vipListPanel:child("vipCategory-" .. category.id)

		if _categoryWidget and _hasVipOnline(_categoryWidget) and _categoryWidget:isOn() then
			if not lastCategory then
				lastCategory = category
				lastCategoryWidget = _categoryWidget
			elseif category.order < lastCategory.order then
				lastCategory = category
				lastCategoryWidget = _categoryWidget
			end
		end
	end

	local categoryInfo = _.findWhere(s_vipCategories, {
		id = categoryWidget.tableId
	})

	if not lastCategory or not categoryInfo then
		return false
	end

	local shouldShow = lastCategoryWidget == categoryWidget or categoryInfo.order >= lastCategory.order

	return shouldShow, lastCategoryWidget
end

function _shouldShowVip(vip)
	if vip.children then
		return _shouldShowCategory(vip)
	end

	if isHidingCategories() or not vip.categoryWidget then
		return _isVipOnline(vip)
	end

	local shouldShow, lastCategory = _shouldShowCategory(vip.categoryWidget)

	if shouldShow then
		return not lastCategory or lastCategory ~= vip.categoryWidget or _isVipOnline(vip)
	else
		return false
	end
end

function _hasVipOnline(categoryWidget)
	return categoryWidget.onlineCount and categoryWidget.onlineCount > 0
end

function _isVipOnline(vip)
	return vip.vipState and vip.vipState ~= VipState.Offline
end

function _getGameParent()
	return g_game.isWatching() and g_gameWatchRootPanel or g_gameRootPanel
end

function _onAddVip(id, name, state)
	local vipId = "vip" .. id

	if e_vipListPanel:child(vipId) then
		return
	end

	local label = e_styler:createWidget("VipListLabel")

	label:setId(vipId)
	label:setText(name)
	label:child("editButton"):setTooltip(tr("Edit %s", name))

	label.vipState = state

	_resetVipTooltip(label, name)

	local color

	if state == VipState.Online then
		color = Color.fromAlias("pallet-green-idle")
	elseif state == VipState.Spectating then
		color = Color.fromAlias("pallet-orange-idle")
	else
		color = Color.fromAlias("pallet-red-idle")
	end

	label:setColor(color)
	label:setIconColor(color)

	local isHidden = false

	if state == VipState.Offline and isHidingOffline() then
		isHidden = true

		label:setVisible(false)
	end

	label.onClick = _onVipListLabelClick
	label.onMouseDown = _onVipListLabelMouseDown
	label.onDragEnter = _onVipListLabelDragEnter
	label.onDragMove = _onVipListLabelDragMove
	label.onDragLeave = _onVipListLabelDragLeave

	local vipInfo = s_vipInfo[vipId]

	if vipInfo then
		editVip(label, vipInfo.desc, vipInfo.iconId, vipInfo.iconColor, true)
	else
		vipInfo = {}
	end

	if p_lastAddedInfo then
		vipInfo.category = p_lastAddedInfo.category
		s_vipInfo[vipId] = vipInfo
		p_lastAddedInfo = nil
	end

	insertVipInCategory(label, tostring(vipInfo.category), isHidden)
end

function _onRemoveVip(label, destroy)
	if label.categoryWidget then
		table.removevalue(label.categoryWidget.children, label)
		updateCategoryCount(label.categoryWidget)
	end

	if destroy then
		e_guarderEvents:release("vip-state-change-" .. label:getId())
		label:destroy()
	end

	_resizeWindowToFitOnline()
end

function _onVipStateChange(id, state)
	local childId = "vip" .. id
	local label = e_vipListPanel:rchild(childId)

	if not label then
		lWarning("vip not found for vip state change")

		return
	end

	local function func()
		if e_dragPreviewLabel and label:isDragging() then
			e_guarder:release(e_dragPreviewLabel)
		end

		local text = label:getText()

		_onRemoveVip(label, true)
		_onAddVip(id, text, state)
	end

	if state == VipState.Offline and label.vipState == VipState.Spectating then
		e_guarderEvents:rescheduleEvent("vip-state-change-" .. childId, func, VIP_SPECTATING_CHANGE_DELAY)
	else
		e_guarderEvents:release("vip-state-change-" .. childId)

		if state ~= label.vipState then
			func()
		end
	end
end

function _onVipListMouseDown(widget, mousePos, mouseButton)
	if mouseButton ~= MouseButton.Right then
		return
	end

	showContextMenu(mousePos)

	return true
end

function _onVipListLabelMouseDown(widget, mousePos, mouseButton)
	if mouseButton ~= MouseButton.Right then
		return
	end

	local name = widget:getText()
	local menu = e_styler:createWidget("PopupMenu", _getGameParent())
	local vipId = widget:getId()

	menu:addOption(tr("Message to %s", name), function()
		g_game.openPrivateChannel(name)
	end)
	menu:addOption(tr("Edit %s", name), function()
		showEditWindow(vipId)
	end)

	if not g_game.isWatching() then
		menu:addOption(tr("Remove %s", name), function()
			local _widget = e_vipListPanel:child(vipId)

			if _widget then
				g_game.removeVip(vipId:sub(4))
				_onRemoveVip(_widget, true)
			end
		end)
	end

	menu:addOption(tr("Copy Name"), function()
		g_window.setClipboardText(name)
	end)

	if not gameutil.isDevServer() and modules.game_community then
		menu:addOption(tr("View profile"), function()
			modules.game_community.viewProfile(name)
		end)
	end

	if not isHidingCategories() and _.count(s_vipCategories) > 1 then
		local data = {}
		local categories = _.reverse(_.clone(s_vipCategories))

		for category in ivalues(categories) do
			_.push(data, {
				category.name,
				function()
					local vipLabel = e_vipListPanel:child(vipId)

					if vipLabel then
						_moveVipToCategory(vipLabel, category.id)
					end
				end
			})
		end

		menu:addOption(tr("Move to group"), nil, nil, data)
	end

	if g_game.isGM() or gameutil.isDevServer() then
		menu:addOption(tr("Go to %s", name), function()
			g_game.talk(string.format("/goto %s", name))
		end)
	end

	menu:addSeparator()

	if modules.game_party and modules.game_party.localPlayerIsLeader() and not modules.game_party.isPlayerMember(name) and not modules.game_party.isPlayerInvited(name) then
		menu:addOption(tr("Invite to Party"), function()
			modules.game_party.invitePlayerByName(name)
		end)
	end

	if not isHidingCategories() then
		menu:addOption(tr("Hide Groups"), function()
			hideCategories(true)
		end)
	else
		menu:addOption(tr("Show Groups"), function()
			hideCategories(false)
		end)
	end

	if not isHidingOffline() then
		menu:addOption(tr("Hide Offline"), function()
			hideOffline(true)
		end)
	else
		menu:addOption(tr("Show Offline"), function()
			hideOffline(false)
		end)
	end

	if modules.game_console and modules.game_console.getOwnPrivateTab() then
		menu:addSeparator()
		menu:addOption(tr("Invite to private chat"), function()
			g_game.inviteToOwnChannel(name)
		end)
		menu:addOption(tr("Exclude from private chat"), function()
			g_game.excludeFromOwnChannel(name)
		end)
	end

	menu:addSeparator()

	if not g_game.isWatching() then
		menu:addOption(tr("Add new Friend"), function()
			showAddWindow()
		end)
	end

	if not isHidingCategories() then
		menu:addOption(tr("Add new Group"), function()
			showAddWindow(true)
		end)
	end

	if modules.game_console then
		menu:addOption(tr("Ignore List"), modules.game_console.onClickIgnoreButton)
	end

	menu:display(mousePos)

	return true
end

function _onVipListLabelClick(self, mousePos, mouseButton)
	if mouseButton ~= MouseButton.Left then
		return false
	end

	g_game.openPrivateChannel(self:getText())

	return true
end

function _onVipListLabelDragEnter(self, mousePos)
	if e_dragPreviewLabel then
		e_guarder:release(e_dragPreviewLabel)
	end

	e_dragPreviewLabel = self:getStyler():createWidget("ResizableLabel")

	e_dragPreviewLabel:breakAnchors()
	_getGameParent():addChild(e_dragPreviewLabel)
	e_dragPreviewLabel:setText(self:getText())
	e_dragPreviewLabel:setColor(self:getColor())
	e_dragPreviewLabel:setOpacity(0.9)
	e_guarder:acquire(e_dragPreviewLabel, function()
		e_dragPreviewLabel:destroy()

		e_dragPreviewLabel = nil
	end)

	return true
end

function _onVipListLabelDragMove(self, mousePos)
	if e_dragPreviewLabel then
		local x = mousePos.x - e_dragPreviewLabel:getWidth() / 2
		local y = mousePos.y - e_dragPreviewLabel:getHeight() / 2

		e_dragPreviewLabel:setPosition({
			x = x,
			y = y
		})
	end

	resetLastEditTime()
end

function _onVipListLabelDragLeave(self, droppedWidget, mousePos)
	if e_dragPreviewLabel then
		e_guarder:release(e_dragPreviewLabel)
	end

	if not droppedWidget then
		return true
	end

	local category

	if droppedWidget.children then
		category = droppedWidget
	elseif droppedWidget.categoryWidget then
		category = droppedWidget.categoryWidget
	elseif droppedWidget == e_vipListPanel then
		for _, child in ipairs(e_vipListPanel:getChildren()) do
			if mousePos.y > child:getY() then
				if child.children then
					category = child
				elseif child.categoryWidget then
					category = child.categoryWidget
				end
			end
		end
	end

	if category then
		if self.children then
			if self ~= category then
				local categoryInfo = _.findWhere(s_vipCategories, {
					id = self.tableId
				})
				local droppedCategoryInfo = _.findWhere(s_vipCategories, {
					id = category.tableId
				})

				if categoryInfo and droppedCategoryInfo then
					categoryInfo.order = categoryInfo.order < droppedCategoryInfo.order and droppedCategoryInfo.order + 0.1 or droppedCategoryInfo.order - 0.1

					table.sort(s_vipCategories, function(a, b)
						return a.order < b.order
					end)

					for i, _category in ipairs(s_vipCategories) do
						_category.order = i
					end

					refresh()
				end
			end
		else
			_moveVipToCategory(self, category.tableId)
		end
	end

	return true
end

function _onCategoryButtonClick(self, mousePos, mouseButton)
	if mouseButton ~= MouseButton.Left then
		return false
	end

	toggleCategory(self)

	return true
end

function _onCategoryButtonMouseDown(self, mousePos, mouseButton)
	if mouseButton ~= MouseButton.Right then
		return false
	end

	local name = self:getText()
	local menu = e_styler:createWidget("PopupMenu", _getGameParent())

	if not g_game.isWatching() then
		menu:addOption(tr("Add new Friend to %s", name), function()
			showAddWindow(false, self)
		end)
		menu:addSeparator()
	end

	menu:addOption(tr("Rename %s", name), function()
		showAddWindow(true, self)
	end)

	if self.tableId ~= "default" then
		menu:addOption(tr("Delete %s", name), function()
			removeCategory(self)
		end)
	end

	menu:display(mousePos)

	return true
end

function _onChangeIcon(self, focused)
	if not focused then
		return
	end

	local iconInfo = p_iconsInfo[focused:getId():sub(6)]

	if iconInfo and iconInfo.defaultColor then
		local color = focused.customColor or iconInfo.defaultColor

		e_colorsPanel:focusChild(e_colorsPanel:child("color-" .. color))
		e_colorsPanel:enable()
	else
		e_colorsPanel:focusChild(e_colorsPanel:child("color-white"))
		e_colorsPanel:disable()
	end
end

function _onChangeIconColor(self, focused)
	if not focused then
		return
	end

	local focusedIcon = e_iconsPanel:getFocusedChild()

	focusedIcon:setIconColor(focused:getBackgroundColor())

	focusedIcon.customColor = focused.colorId
end
