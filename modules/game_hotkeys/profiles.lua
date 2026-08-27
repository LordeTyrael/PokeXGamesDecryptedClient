-- chunkname: @/assets/modules/game_hotkeys/profiles.klua

HotkeysProfiles = {}

local p_renameActive
local s_activeProfile = 1
local s_profiles = {}

function HotkeysProfiles.init()
	e_styler:import("profiles")
	e_styler:import("addprofile")

	e_profilesWindow = e_styler:createWidget("ProfilesWindow", g_rootWidget)
	e_profilesAddWindow = e_styler:createWidget("ProfilesAddWindow", g_rootWidget)

	e_guarder:acquireMany(e_profilesWindow, e_profilesAddWindow)
	e_guarder:connect(g_game, "onWatchStart", loadActiveProfile)
	e_guarder:connect(g_game, "onWatchEnd", saveActiveProfile)

	s_activeProfile = g_settings.getNumber("hotkeys-active-profile", s_activeProfile)
	s_profiles = g_settings.getTable("hotkeys-profiles") or {}

	table.sort(s_profiles, function(a, b)
		return a.index < b.index
	end)

	local lastProfile = 0

	for index, profileInfo in pairs(s_profiles) do
		if profileInfo.name ~= nil then
			profileInfo.name = tostring(profileInfo.name)
		end

		createProfile(profileInfo.name or string.format("Profile %.2d", index), index)

		profileInfo.index = index
		lastProfile = index
	end

	if lastProfile == 0 then
		createProfile(tr("Default"), 1, HOTKEY_PRESET_DEFAULT)
		createProfile(tr("Legacy"), 2, HOTKEY_PRESET_LEGACY)

		s_activeProfile = 1

		local oldHotkeys, oldCustomHotkeys = g_settings.get("hotkeys"), g_settings.get("hotkeys-custom")

		if oldHotkeys then
			setProfileHotkeys(1, oldHotkeys)
			g_settings.remove("hotkeys")
		end

		if oldCustomHotkeys then
			setProfileCustomHotkeys(1, oldCustomHotkeys)
			g_settings.remove("hotkeys-custom")
		end
	else
		s_activeProfile = math.min(s_activeProfile, lastProfile)
	end

	setActiveProfile(s_activeProfile, true)
end

function HotkeysProfiles.terminate()
	g_settings.set("hotkeys-active-profile", s_activeProfile)
end

function HotkeysProfiles.online()
	g_gameRootPanel:addChild(e_profilesWindow)
	g_gameRootPanel:addChild(e_profilesAddWindow)
	loadActiveProfile()
end

function HotkeysProfiles.offline()
	g_rootWidget:addChild(e_profilesWindow)
	g_rootWidget:addChild(e_profilesAddWindow)
	saveActiveProfile()
end

function loadActiveProfile()
	local oldSettings = "hotkeys-active-profile-" .. g_crypt.encrypt(g_account:getNumber())
	local lastAccountProfile

	if g_settings.get(oldSettings) then
		lastAccountProfile = g_settings.getInteger(oldSettings, 1)

		g_settings.remove(oldSettings)
	else
		lastAccountProfile = g_settings.getInteger("hotkeys-active-profile-" .. g_account:getSettingsHash(), 1)
	end

	if lastAccountProfile ~= s_activeProfile then
		setActiveProfile(lastAccountProfile)
		modules.game_textmessage.displayBlueMessage(tr("You are now using \"%s\" hotkey profile.", getActiveProfileInfo().name or tr("Default")))
	end
end

function saveActiveProfile()
	g_settings.set("hotkeys-active-profile-" .. g_account:getSettingsHash(), s_activeProfile)
end

function showProfiles()
	modules.menu_options.releaseFunctionButtonHideCallback(tr("Hotkeys"))
	hide()
	e_profilesWindow:raiseActivate()
end

function hideProfiles(confirm, isAdd)
	if p_renameActive then
		local profile = e_profileList:getChildByIndex(p_renameActive)

		if profile then
			local profileEdit = profile:child("profileEdit")

			if profileEdit and profileEdit:isFocused() then
				if confirm then
					return _renameProfile(profileEdit, nil, true)
				else
					_resetProfileName(profileEdit)
				end
			end
		end
	end

	e_profilesWindow:hide()

	if not isAdd then
		e_window:raiseActivate()
	end
end

function showAddProfileWindow()
	hideProfiles(nil, true)
	e_addProfileNameEdit:clearText()
	e_profilesAddWindow:raiseActivate()
end

function hideAddProfileWindow()
	e_profilesAddWindow:hide()
	e_profilesWindow:raiseActivate()
end

function saveProfiles(activeHotkeys, activeCustomHotkeys)
	local profile = getActiveProfileInfo()

	profile.hotkeys = _.clone(activeHotkeys)
	profile.customHotkeys = _.clone(activeCustomHotkeys)

	g_settings.set("hotkeys-profiles", s_profiles)
end

function loadLegacyHotkeys()
	for hotkey in values(DefaultHotkeysLegacy) do
		removeHotkeysFromAction(hotkey.action)

		local combos = {
			hotkey.hotkey1,
			hotkey.hotkey2,
			hotkey.hotkey3
		}

		for i = 1, 3 do
			assignHotkey(hotkey, i, combos[i], true, true)
		end
	end
end

function createProfile(name, index, preset)
	if preset then
		_.push(s_profiles, {
			name = name,
			index = index,
			preset = preset
		})
		_refreshOptions()
	else
		e_profileCombo:addOption(name, index)
		e_addProfileCombo:addOption(name, index)
	end

	local profile = e_styler:createWidget("ProfilePanel", e_profileList)

	profile.settingsIndex = index

	function profile.onDrop()
		return true
	end

	function profile.onDragEnter()
		e_profileList:check()

		return true
	end

	profile.onDragLeave = _onProfileDragLeave

	local profileEdit = profile:child("profileEdit")

	_renameProfile(profileEdit, name)
end

function addProfile()
	local profileCount = e_profileList:getChildCount()

	if profileCount >= HOTKEY_PROFILE_LIMIT then
		if isUserEdit then
			g_game.displayErrorBox(tr("You have reached the limit amount of profiles."))
		end

		return
	end

	local name = e_addProfileNameEdit:getText()

	if not canAddProfileName(name, true) then
		return
	end

	hideAddProfileWindow()

	local comboPreset = e_addProfileCombo:getCurrentOption().data
	local profileToCopy = _.findWhere(s_profiles, {
		index = comboPreset
	})

	if not profileToCopy then
		lError(tr("Preset %s not found (profile count: %d)", comboPreset, profileCount))

		return
	end

	local index = profileCount + 1

	createProfile(name, index, profileToCopy.preset or HOTKEY_PRESET_DEFAULT)

	local profile = _.findWhere(s_profiles, {
		index = index
	})

	profile.hotkeys = _.clone(profileToCopy.hotkeys)
	profile.customHotkeys = _.clone(profileToCopy.customHotkeys)
end

function deleteProfile(profile)
	if e_profileList:getChildCount() <= 1 then
		g_game.displayErrorBox(tr("You must have at least one profile."))

		return
	elseif profile:getIndex() == getActiveProfile() then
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

function canAddProfileName(name, showError)
	local err

	if name:len() == 0 then
		err = tr("You need to choose a name for your profile.")
	elseif _.findWhere(s_profiles, {
		name = name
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

function setActiveProfile(index, load, userEdit)
	if not load then
		local profile = _.findWhere(s_profiles, {
			index = index
		})

		if not profile then
			return false
		end

		s_activeProfile = index

		reloadHotkeys()
	else
		s_activeProfile = index
	end

	if not userEdit then
		_refreshOptions()
	else
		local searchText = e_searchEdit:getText()

		if searchText ~= "" then
			emit(e_searchEdit, "onTextChange", searchText)
		end
	end

	return true
end

function setProfileHotkeys(index, hotkeys)
	local profile = _.findWhere(s_profiles, {
		index = index
	})

	if profile then
		profile.hotkeys = _.clone(hotkeys)
	end
end

function setProfileCustomHotkeys(index, customHotkeys)
	local profile = _.findWhere(s_profiles, {
		index = index
	})

	if profile then
		profile.customHotkeys = _.clone(customHotkeys)
	end
end

function getActiveProfile()
	return s_activeProfile
end

function getActiveProfileCustomHotkeys()
	local profile = getActiveProfileInfo()

	return profile.customHotkeys or {}
end

function getActiveProfileHotkeys()
	local profile = getActiveProfileInfo()

	return profile.hotkeys or {}
end

function getActiveProfileInfo()
	return getProfile(getActiveProfile())
end

function getActiveProfilePreset()
	local profile = getActiveProfileInfo()

	return profile.preset or HOTKEY_PRESET_DEFAULT
end

function getProfile(index)
	return _.findWhere(s_profiles, {
		index = index
	}) or {}
end

function onOptionEdit(self, text, data)
	if not setActiveProfile(data, nil, true) then
		lError("Could not change profile to %s", data)
	end
end

function _deleteProfile(profile)
	local index = profile:getIndex()

	_.pull(s_profiles, _.findWhere(s_profiles, {
		index = index
	}))
	profile:destroy()

	if index < s_activeProfile then
		s_activeProfile = s_activeProfile - 1
	end

	_reorderProfiles()
end

function _refreshOptions()
	e_profileCombo:clearOptions()
	e_addProfileCombo:clearOptions()

	for profile in values(s_profiles) do
		e_profileCombo:addOption(profile.name, profile.index)
		e_addProfileCombo:addOption(profile.name, profile.index)
	end

	e_profileCombo:setCurrentIndex(s_activeProfile)
end

function _reorderProfiles()
	local activeChanged
	local oldSettings = table.copy(s_profiles)

	for index, child in ipairs(e_profileList:getChildren()) do
		if not activeChanged and child.settingsIndex == s_activeProfile then
			s_activeProfile = index
			activeChanged = true
		end

		local oldInfo = _.findWhere(oldSettings, {
			index = child.settingsIndex
		})

		if oldInfo then
			oldInfo.newIndex = index
			child.settingsIndex = index
		end
	end

	for info in values(oldSettings) do
		if info.newIndex then
			info.index = info.newIndex
			info.newIndex = nil
		end
	end

	s_profiles = oldSettings

	table.sort(s_profiles, function(a, b)
		return a.index < b.index
	end)
	_refreshOptions()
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

function _resetProfileName(profileEdit)
	local newName = profileEdit.oldName and profileEdit.oldName:len() > 0 and profileEdit.oldName or string.format("Profile %.2d", profileEdit:getParent():getIndex())

	profileEdit:setText(newName)
	profileEdit:setFocusable(false)
	_onProfileNameChange(profileEdit, newName)
end

function _onProfileNameChange(self, name)
	local index = self:getParent():getIndex()
	local profile = _.findWhere(s_profiles, {
		index = index
	})

	if profile then
		profile.name = name
	end

	_refreshOptions()
	gameutil.formatWidgetTextWithDots(self, name, dpunittopixels("180sp"))

	p_renameActive = nil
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
