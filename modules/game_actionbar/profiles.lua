-- chunkname: @/assets/modules/game_actionbar/profiles.klua

ActionbarProfiles = {}
ActiveProfileActions = {}

local p_renameActive
local p_activeProfileName = ""
local p_setupDone
local s_actionSlotsInfo = {}

s_activeProfile = 1

local p_hasNWLevel = false
local s_lastActiveProfile, s_activeNWProfile

function ActionbarProfiles.init()
	e_styler:import("addprofile")

	e_profilesWindow = e_styler:createWidget("ProfilesWindow", g_gameRootPanel)
	e_profilesAddWindow = e_styler:createWidget("ProfilesAddWindow", g_gameRootPanel)

	e_guarder:acquireMany(e_profilesWindow, e_profilesAddWindow)

	s_actionSlotsInfo = g_settings.getTable("actions-slots-info") or {}

	if not table.empty(s_actionSlotsInfo) then
		clearProfileSettings()
	end
end

function ActionbarProfiles.terminate()
	return
end

function ActionbarProfiles.refresh()
	e_profileList:destroyChildren()
	table.sort(s_actionSlotsInfo, function(a, b)
		return a.profileIndex and b.profileIndex and a.profileIndex < b.profileIndex
	end)

	local lastProfile = 0

	for index, profileInfo in pairs(s_actionSlotsInfo) do
		if profileInfo.profileName ~= nil then
			profileInfo.profileName = tostring(profileInfo.profileName)
		end

		addProfile(profileInfo.profileName or string.format("Profile %.2d", index), index)

		profileInfo.profileIndex = index
		lastProfile = index
	end

	local char = g_game.getCharacterName()

	if g_settings.get("actions-active-profile") then
		local activeProfile = tonumber(g_settings.get("actions-active-profile"))
		local lastActiveProfile = tonumber(g_settings.get("actions-last-active-profile"))
		local activeNWProfile = tonumber(g_settings.get("actions-nw-profile"))

		if activeProfile then
			g_settings.remove("actions-active-profile")
			g_settings.set("actions-active-profile-" .. char, activeProfile)
		end

		if lastActiveProfile then
			g_settings.remove("actions-last-active-profile")
			g_settings.set("actions-last-active-profile-" .. char, lastActiveProfile)
		end

		if activeNWProfile then
			g_settings.remove("actions-nw-profile")
			g_settings.set("actions-nw-profile-" .. char, activeNWProfile)
		end

		g_settings.save()
	end

	s_activeProfile = g_settings.getInteger("actions-active-profile-" .. char, 1)
	s_lastActiveProfile = tonumber(g_settings.get("actions-last-active-profile-" .. char))
	s_activeNWProfile = tonumber(g_settings.get("actions-nw-profile-" .. char))

	if lastProfile == 0 then
		addProfile(tr("Default"), 1)

		s_activeProfile = 1
	else
		s_activeProfile = math.min(s_activeProfile, lastProfile)
	end

	changeProfile(s_activeProfile, true)

	if s_activeNWProfile then
		changeNightmareProfile(s_activeNWProfile)
	end
end

function ActionbarProfiles.onGameEnd()
	if p_setupDone then
		saveProfileActions()
		g_settings.set("actions-slots-info", s_actionSlotsInfo)
	end

	if not modules.game_nightmare or not modules.game_nightmare.isInNightmareWorld() then
		s_lastActiveProfile = nil
	end

	local char = g_game.getCharacterName()

	s_activeProfile = s_lastActiveProfile or s_activeProfile

	g_settings.set("actions-active-profile-" .. char, s_activeProfile)

	if s_lastActiveProfile then
		g_settings.set("actions-last-active-profile-" .. char, s_lastActiveProfile)
	else
		g_settings.remove("actions-last-active-profile-" .. char)
	end

	if s_activeNWProfile then
		g_settings.set("actions-nw-profile-" .. char, s_activeNWProfile)
	else
		g_settings.remove("actions-nw-profile-" .. char)
	end
end

function ActionbarProfiles.onLevelChange(level)
	local canEnterNW = g_localPlayer:canEnterNightmare()

	if canEnterNW ~= p_hasNWLevel then
		p_hasNWLevel = canEnterNW

		for _, profile in ipairs(e_profileList:getChildren()) do
			profile:child("nightmareButton"):setEnabled(p_hasNWLevel)
		end
	end
end

function showProfiles()
	e_profilesAddWindow:hide()
	e_profilesWindow:show()
	e_profilesWindow:raise()
	e_profilesWindow:focus()
end

function hideProfiles(isOk)
	if p_renameActive then
		local profile = e_profileList:getChildByIndex(p_renameActive)

		if profile then
			local profileEdit = profile:child("profileEdit")

			if profileEdit and profileEdit:isFocused() then
				if isOk then
					return _renameProfile(profileEdit, nil, true)
				else
					_resetProfileName(profileEdit)
				end
			end
		end
	end

	e_profilesWindow:hide()
end

function showAddProfileWindow()
	hideProfiles()
	e_addProfileNameEdit:clearText()
	e_addProfileCopyCheckbox:uncheck()
	e_profilesAddWindow:show()
	e_profilesAddWindow:raise()
	e_profilesAddWindow:focus()
end

function hideAddProfileWindow()
	showProfiles()
end

function clearProfileSettings()
	local newSettings = {}

	for __, profileInfo in pairs(s_actionSlotsInfo) do
		if profileInfo.profileIndex and not _.include(newSettings, function(value)
			return value.profileIndex == profileInfo.profileIndex
		end) then
			if profileInfo.profileName ~= nil then
				profileInfo.profileName = tostring(profileInfo.profileName)
			end

			table.insert(newSettings, {
				profileIndex = tonumber(profileInfo.profileIndex),
				profileName = profileInfo.profileName or string.format("Profile %.2d", tonumber(profileInfo.profileIndex)),
				actions = type(profileInfo.actions) == "table" and table.copy(profileInfo.actions) or {}
			})
		end
	end

	s_actionSlotsInfo = newSettings
end

function saveProfileActions()
	local activeProfile = getActiveProfile()

	for i, profileInfo in pairs(s_actionSlotsInfo) do
		if profileInfo.profileIndex and profileInfo.profileIndex == activeProfile then
			profileInfo.actions = table.copy(ActiveProfileActions)

			return
		end
	end

	_.push(s_actionSlotsInfo, {
		profileIndex = activeProfile,
		profileName = p_activeProfileName,
		actions = table.copy(ActiveProfileActions)
	})
end

function loadProfileActions()
	onProfileChange()

	local profileInfo
	local profileIndex = s_activeProfile

	for _, _profileInfo in pairs(s_actionSlotsInfo) do
		if _profileInfo.profileIndex and _profileInfo.profileIndex == profileIndex then
			profileInfo = _profileInfo

			break
		end
	end

	resetActions()

	ActiveProfileActions = {}

	if not profileInfo or not profileInfo.actions then
		_.push(s_actionSlotsInfo, {
			profileIndex = s_activeProfile,
			profileName = p_activeProfileName,
			actions = {}
		})

		return
	end

	for slotId, info in pairs(profileInfo.actions) do
		local slot = e_actionBar:getChildByIndex(tonumber(slotId))

		if slot then
			local itemId = tonumber(info.itemId)

			if itemId and itemId > 0 and canAddItem(Item.create(itemId)) then
				setActionItem(slot, itemId)
			end

			setActionUseType(slot, tonumber(info.useType) or ActionUseType.Default)
			slot:forwardTransitions()
		end
	end

	saveProfileActions()
end

function changeProfile(index, load)
	local profile = e_profileList:getChildByIndex(index)

	if not profile then
		return
	end

	local profileEdit = profile:child("profileEdit")

	profileEdit:check()

	if not load then
		if s_activeProfile ~= index then
			local activeProfile = e_profileList:getChildByIndex(s_activeProfile)

			if activeProfile then
				activeProfile:child("profileEdit"):uncheck()
			end
		end

		saveProfileActions()
	end

	s_activeProfile = index
	p_activeProfileName = profileEdit:getText()
	p_setupDone = true

	_renameProfileControl(p_activeProfileName, index)
	loadProfileActions()
end

function addProfile(name)
	local isUserEdit = not name
	local profileCount = e_profileList:getChildCount()

	if profileCount >= ACTION_PROFILES_LIMIT then
		if isUserEdit then
			g_game.displayErrorBox(tr("You have reached the limit amount of profiles."))
		end

		return
	end

	local copyActiveProfile

	if isUserEdit then
		name = e_addProfileNameEdit:getText()

		if not canAddProfileName(name, true) then
			return
		else
			copyActiveProfile = e_addProfileCopyCheckbox:isChecked()

			hideAddProfileWindow()
		end
	end

	local profile = e_styler:createWidget("ProfileButton", e_profileList)

	profile.settingsIndex = profile:getIndex()

	function profile.onDrop()
		return true
	end

	function profile.onDragEnter()
		e_profileList:check()

		return true
	end

	profile.onDragLeave = _onProfileDragLeave

	profile:child("nightmareButton"):setEnabled(p_hasNWLevel)

	local profileEdit = profile:child("profileEdit")

	_renameProfile(profileEdit, name)

	if isUserEdit then
		local profileIndex = profile:getIndex()
		local profileInfo = _.findWhere(s_actionSlotsInfo, {
			profileIndex = profileIndex
		})

		if not profileInfo or not profileInfo.actions then
			local actions = copyActiveProfile and table.copy(ActiveProfileActions) or {}

			if profileInfo then
				profileInfo.actions = actions
				profileInfo.name = name
			else
				_.push(s_actionSlotsInfo, {
					profileIndex = profileIndex,
					profileName = name,
					actions = actions
				})
			end

			s_activePage[profileIndex] = 1
			s_lastActionsNeeded[profileIndex] = copyActiveProfile and s_lastActionsNeeded[getActiveProfile()] or s_actionsCount
		end
	end

	e_profileControls:setOn(profileCount > 0)
end

function canAddProfileName(name, showError)
	local err

	if name:len() == 0 then
		err = tr("You need to choose a name for your profile.")
	elseif _.findWhere(s_actionSlotsInfo, {
		profileName = name
	}) then
		err = tr("You already have a profile with this name.")
	end

	if err then
		if showError then
			g_game.displayErrorBox(err, true)
		end

		return false
	end

	return true
end

function beginRenameProfile(profile)
	local profileEdit = profile:child("profileEdit")

	if profileEdit:isFocused() then
		_renameProfile(profileEdit, nil, true)

		return
	end

	p_renameActive = profile:getIndex()

	local oldName = profileEdit:getText()

	profileEdit.oldName = oldName ~= "" and oldName or profileEdit.oldName

	profileEdit:setPlaceholder(oldName:len() > 0 and oldName or tr("New profile"))
	profileEdit:clearText()
	profileEdit:setFocusable(true)
	profileEdit:focus()
end

function deleteProfile(profile)
	if e_profileList:getChildCount() <= 1 then
		g_game.displayErrorBox(tr("You must have at least one profile."))

		return
	elseif profile:child("profileEdit"):isChecked() then
		g_game.displayErrorBox(tr("You can't delete the active profile."))

		return
	end

	local function yesCb()
		_deleteProfile(profile)
	end

	local profileEdit = profile:child("profileEdit")
	local profileName = profileEdit:getText()

	profileName = profileName ~= "" and profileName or profileEdit.oldName or tr("New profile")

	local messageBox = UIMessageBox.displayYesNoBox("MessageBox", "xf128", tr("Are you sure you want to delete the profile '%s'?", profileName), yesCb)

	messageBox:setDestroyOnLoseFocus(true)
	messageBox:raise()
	messageBox:focus()
end

function nextProfile()
	local profileCount = e_profileList:getChildCount()

	if profileCount <= 1 then
		return
	end

	local newProfile = s_activeProfile + 1
	local index = newProfile <= profileCount and newProfile or 1

	switchProfile(index)
end

function prevProfile()
	local profileCount = e_profileList:getChildCount()

	if profileCount <= 1 then
		return
	end

	local newProfile = s_activeProfile - 1
	local index = newProfile > 0 and newProfile or profileCount

	switchProfile(index)
end

function switchProfile(index)
	if modules.game_nightmare and modules.game_nightmare.isInNightmareWorld() then
		changeNightmareProfile(index)
	else
		changeProfile(index)
	end
end

function getActiveProfile()
	return s_activeProfile
end

function getProfileCount()
	return #s_actionSlotsInfo
end

function onProfileNavAssignKey(action, key)
	local text = gameutil.formatHotkey(key)

	if text ~= "" then
		text = "\n(" .. text .. ")"
	end

	local button = e_profileControls:child(action)
	local tooltip = string.format(button.baseTooltip, text)

	button:setTooltip(tooltip)
end

function _deleteProfile(profile)
	local profileIndex = profile:getIndex()

	if s_activeNWProfile and profileIndex == s_activeNWProfile then
		s_activeNWProfile = nil
	end

	_.pull(s_actionSlotsInfo, _.findWhere(s_actionSlotsInfo, {
		profileIndex = profileIndex
	}))
	profile:destroy()

	if profileIndex <= s_activeProfile then
		s_activeProfile = s_activeProfile - 1
	end

	_reorderProfiles()
	e_profileControls:setOn(e_profileList:getChildCount() > 1)
end

function _renameProfile(profileEdit, text, isUser)
	text = text and tostring(text) or profileEdit:getText()

	if text:len() == 0 or isUser and not canAddProfileName(text) then
		_resetProfileName(profileEdit)
	else
		profileEdit:setFocusable(false)
		_onProfileNameChange(profileEdit, text)
	end
end

function _renameProfileControl(name, index)
	local actionbarName = e_profileControls:child("profileName")

	actionbarName:setText(string.format("%s\n%.2d", name:utf8sub(1, 3), index))
	actionbarName:setTooltip(tr("Current profile: %s", name))
	e_profileControls:setOn(e_profileList:getChildCount() > 1)
end

function _resetProfileName(profileEdit)
	local newName = profileEdit.oldName and profileEdit.oldName:len() > 0 and profileEdit.oldName or string.format("Profile %.2d", profileEdit:getParent():getIndex())

	profileEdit:setText(newName)
	profileEdit:setFocusable(false)
	_onProfileNameChange(profileEdit, newName)
end

function _reorderProfiles()
	local activeChanged
	local oldSettings = table.copy(s_actionSlotsInfo)

	for index, child in ipairs(e_profileList:getChildren()) do
		if not activeChanged and child.settingsIndex == s_activeProfile then
			s_activeProfile = index
			activeChanged = true

			_renameProfileControl(p_activeProfileName, index)
		end

		local oldInfo = _.findWhere(oldSettings, {
			profileIndex = child.settingsIndex
		})

		if oldInfo then
			oldInfo.newIndex = index
			child.settingsIndex = index
		end
	end

	local oldActivePage, oldLastActions = table.copy(s_activePage), table.copy(s_lastActionsNeeded)

	for _, info in pairs(oldSettings) do
		if info.newIndex then
			s_activePage[info.newIndex] = info.profileIndex and oldActivePage[info.profileIndex] or 1
			s_lastActionsNeeded[info.newIndex] = info.profileIndex and oldLastActions[info.profileIndex] or s_actionsCount
			info.profileIndex = info.newIndex
			info.newIndex = nil
		end
	end

	s_actionSlotsInfo = oldSettings
end

function _onClickProfile(self)
	local index = self:getIndex()

	if s_activeProfile ~= index then
		switchProfile(index)
	end
end

function _onProfileDragLeave(self, droppedWidget, mousePos)
	e_profileList:uncheck()

	if not droppedWidget or self == droppedWidget then
		return true
	end

	local index

	if droppedWidget.isProfile then
		index = droppedWidget:getIndex()
	elseif droppedWidget == e_profileList then
		local childCount = droppedWidget:getChildCount()

		if mousePos.y > e_profileList:getChildByIndex(childCount):getY() then
			index = childCount > self:getIndex() and childCount or nil
		end
	end

	if index then
		e_profileList:moveChildToIndex(self, index)
		_reorderProfiles()
	end

	return true
end

function _onProfileFocusChange(self, focused)
	local profileEdit = self:child("profileEdit")

	if not profileEdit then
		return
	end

	if not focused and profileEdit:isFocused() then
		if self:isDestroyed() then
			return
		end

		_resetProfileName(profileEdit)
	end
end

function _onProfileNameChange(self, name)
	local index = self:getParent():getIndex()

	if self:isChecked() then
		p_activeProfileName = name

		_renameProfileControl(name, index)
	end

	local oldInfo = _.findWhere(s_actionSlotsInfo, {
		profileIndex = index
	})

	if oldInfo then
		oldInfo.profileName = name
	end

	gameutil.formatWidgetTextWithDots(self, name, dpunittopixels("180sp"))

	p_renameActive = nil
end

function changeNightmareProfile(index)
	for _, profile in ipairs(e_profileList:getChildren()) do
		local nightmareButton = profile:child("nightmareButton")

		if nightmareButton:isChecked() then
			nightmareButton:uncheck()

			if profile:getIndex() == index then
				s_activeNWProfile = nil

				return
			end
		end
	end

	local profile = e_profileList:getChildByIndex(index)

	if not profile then
		return
	end

	profile:child("nightmareButton"):check()

	s_activeNWProfile = index

	if modules.game_nightmare and modules.game_nightmare.isInNightmareWorld() then
		activeNWProfile()
	end
end

function activeNWProfile()
	if not s_lastActiveProfile then
		s_lastActiveProfile = s_activeProfile
	end

	if s_activeNWProfile then
		changeProfile(s_activeNWProfile)
	end
end

function deactiveNWProfile()
	if s_lastActiveProfile and s_lastActiveProfile ~= s_activeProfile then
		changeProfile(s_lastActiveProfile)
	end

	s_lastActiveProfile = nil
end
