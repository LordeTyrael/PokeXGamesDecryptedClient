-- chunkname: @/assets/modules/menu_characters/menu_characters.klua

local MAX_LOAD_TRIES = 3
local LOAD_REQUEST_INTERVAL = 500
local LOAD_REFRESH_REQUEST_INTERVAL = 10
local p_autoLogin, p_blockScrollToFocus, p_loadAsync, p_loadTries
local p_lastRefreshEndTime = 0
local p_updateOnEnter = false
local p_blockLoginReasons = {}
local p_fastEnter = false
local p_fastLeave = false
local s_favorites = {}

function init()
	if g_app.isMobile() then
		e_styler = g_styler:fork("menu_characters_me"):import("menu_characters")
		e_menu = e_styler:createRootWidget("MenuCharactersME")
	else
		e_styler = g_styler:fork("menu_characters"):import("avatar_chooser")
		e_menu = e_styler:createRootWidget("MenuCharacters")
	end

	e_selectPanel = e_menu:child("selectPanel")
	e_avatarImage = e_selectPanel:rchild("avatar")
	e_pokesPanel = e_selectPanel:rchild("pokesPanel")
	e_charactersPanel = e_selectPanel:rchild("charactersPanel")
	e_charactersPanelScroll = e_selectPanel:rchild("charactersPanelScroll")
	e_buttonGo = e_selectPanel:rchild("buttonGo")
	e_tgButton = e_selectPanel:rchild("tgButton")
	e_preregisterButton = e_selectPanel:rchild("preregisterButton")
	e_selectedCharacter = nil

	if not g_app.isMobile() then
		e_avatarChooserPanel = e_styler:createRootWidget("AvatarChooser")
		e_commentEdit = e_avatarChooserPanel:rchild("commentEdit")

		e_avatarChooserPanel:bindKeyDown("Escape", function()
			closeAvatarChooser()

			return true
		end)
		e_menu:bindKeyDown("Enter", openGame)
		e_menu:bindKeyDown("NumpadEnter", openGame)
		e_charactersPanel:bindKeyPress("Right", function(self)
			self:focusNextChild(FocusReason.Keyboard)
		end)
		e_charactersPanel:bindKeyPress("Left", function(self)
			self:focusPreviousChild(FocusReason.Keyboard)
		end)
		e_charactersPanel:bindKeyPress("Home", function(self)
			local firstChild = self:getFirstChild()

			if not firstChild then
				return
			end

			self:focusChild(firstChild)
		end)
		e_charactersPanel:bindKeyPress("End", function(self)
			local lastChild = _getLastCharacterCell(self)

			if not lastChild then
				return
			end

			self:focusChild(lastChild)
		end)
	end

	e_stateGuard = guarder.new()
	e_moduleGuard = guarder.new(e_menu, e_stateGuard)

	if e_avatarChooserPanel then
		e_moduleGuard:acquire(e_avatarChooserPanel)
	end

	e_moduleGuard:connect(g_game, "onGameStart", online)
	e_moduleGuard:connect(g_game, "onGameEnd", offline)
	e_moduleGuard:connect(g_game, "onFastReconnect", onFastReconnect)

	s_favorites = g_settings.getTable("characters-favorites") or {}
	e_web = g_gameWeb:newSession(e_stateGuard)

	g_states:refreshState("menu_characters")

	if _G.characterList then
		setCharacters(_G.characterList)
	end

	initTGMenu()
	initJohtoPreregister()
end

function terminate()
	terminateTGMenu()
	terminateJohtoPreregister()
	e_moduleGuard:destroy()
end

function enter(forceLogin)
	if p_updateOnEnter then
		modules.menu_updater.checkUpdates()

		p_updateOnEnter = false
	end

	if modules.menu_game and modules.menu_game.isInWaitList() then
		g_states:pushState("menu_game")

		return
	end

	if p_autoLogin then
		modules.menu_background.show()
		openGame()

		return
	end

	modules.menu_navbar.show()
	e_menu:on()
	e_menu:focus()
	e_stateGuard:acquire(e_menu, function()
		e_menu:off()
	end)

	if e_avatarChooserPanel then
		e_avatarChooserPanel:raise()
	end

	e_tgButton:setVisible(TG_INFO)
	e_tgButton:enable()
	e_preregisterButton:setVisible(g_account.johto_preregister)
	e_preregisterButton:enable()
	updateJohtoPreregisterIcon()

	if g_account.johto_preregister == 0 and not g_settings.getBoolean("seen-johto-preregister") then
		showJohtoPreregister()
	end

	if forceLogin or not e_selectedCharacter then
		loadCharacters(forceLogin)
	else
		e_charactersPanelScroll:on()
		e_stateGuard:acquire(e_charactersPanelScroll, function()
			e_charactersPanelScroll:off()
		end)

		if not p_blockScrollToFocus then
			_scrollToFocus(e_charactersPanelScroll)
		end

		p_loadAsync = true
	end

	if p_fastEnter then
		p_fastEnter = false

		return 1
	else
		return 500
	end
end

function enterFinish()
	if p_loadAsync then
		p_loadAsync = nil

		loadCharacters()
	end
end

function leave()
	e_stateGuard:releaseAll()
	modules.menu_background.hideMessage()

	if p_autoLogin then
		p_autoLogin = nil

		return
	end

	if p_fastLeave then
		p_fastLeave = false

		return 1
	else
		return 500
	end
end

function leaveFinish()
	e_stateGuard:releaseAll()
end

function online()
	e_selectPanel.relativeMarginBottom = 0

	e_menu:setCustomState("windowed", true)

	if g_clock.seconds() > p_lastRefreshEndTime then
		loadCharacters(nil, true)
	end
end

function offline()
	if e_stateGuard:isAcquired(e_menu) then
		close()
	end

	e_selectPanel.relativeMarginBottom = 0.25

	e_menu:setCustomState("windowed", false)
end

function onFastReconnect()
	p_fastEnter = true
	p_fastLeave = true
end

function open()
	local oldIndex = e_menu:getIndex()

	e_charactersPanelScroll:on()

	if g_account and g_account:isVIP() then
		local vipDays = g_account:getVIPLeft()

		e_vipDays:setText(string.format(e_vipDays.baseText, vipDays))
		e_vipDays:setChanged(vipDays <= 7)
	else
		e_vipDays:setText("")
	end

	e_menu:on()
	e_menu:raise()
	e_menu:focus()
	e_menu:recursiveForwardTransitions()
	e_menu:bindKeyDown("Escape", close)
	g_gameMapPanel:off()
	connect(e_menu, "onFocusChange", function(self, focused)
		if not focused then
			close()
		end
	end)
	e_stateGuard:acquire(e_menu, function()
		g_gameMapPanel:on()
		e_menu:getParent():moveChildToIndex(e_menu, oldIndex)
		e_menu:off()
		e_menu:recursiveForwardTransitions()
		e_menu:unbindKeyDown("Escape", close)
		disconnect(e_menu, "onFocusChange")
		e_charactersPanelScroll:off()
	end)
	e_tgButton:hide()
	e_preregisterButton:hide()
end

function close()
	finishCharacterSearch(true)
	e_stateGuard:release(e_menu)

	return true
end

function toggle()
	if not g_game.isOnline() or g_game.isWatching() then
		return
	end

	if not e_stateGuard:isAcquired(e_menu) then
		open()
	else
		close()
	end
end

function toggleFavorite(characterCell, favorite)
	if not g_account or not characterCell.character or not characterCell.character.name then
		return
	end

	local settingsHash = g_account:getSettingsHash()

	if not s_favorites[settingsHash] then
		s_favorites[settingsHash] = {}
	end

	characterCell:child("favorite"):setChecked(favorite)

	local name = characterCell.character.name

	if favorite and _.contains(s_favorites[settingsHash], name) then
		return
	end

	local func = favorite and _.push or _.pull

	func(s_favorites[settingsHash], name)
	g_settings.set("characters-favorites", s_favorites)
	sortCharacters()

	if characterCell:isFocused() then
		_scrollToFocus(e_charactersPanelScroll, characterCell)
	end
end

function isFavorited(name)
	if not g_account then
		return false
	end

	local settingsHash = g_account:getSettingsHash()

	if not s_favorites[settingsHash] then
		return false
	end

	return _.contains(s_favorites[settingsHash], name)
end

function updatePlayEnabled()
	e_buttonGo:setEnabled(table.empty(p_blockLoginReasons))
end

function setUpdateOnEnter(update)
	p_updateOnEnter = update
end

function isPlayEnabled()
	return e_buttonGo:isEnabled()
end

function addLoginBlock(reason)
	p_blockLoginReasons[reason] = (p_blockLoginReasons[reason] or 0) + 1

	updatePlayEnabled()
end

function removeLoginBlock(reason)
	p_blockLoginReasons[reason] = (p_blockLoginReasons[reason] or 0) - 1

	if p_blockLoginReasons[reason] <= 0 then
		p_blockLoginReasons[reason] = nil
	end

	updatePlayEnabled()
end

function loadCharacters(forceLogin, retry)
	if not retry then
		p_loadTries = 1

		e_stateGuard:release("load-characters")

		if e_selectedCharacter then
			retry = true
		else
			e_stateGuard:release(e_charactersPanelScroll)
		end
	end

	local hideMessage = not e_selectedCharacter

	coroutine.try(function()
		if not retry then
			modules.menu_background.displayLoadMessage(tr("Loading characters"))
		end

		p_lastRefreshEndTime = g_clock.seconds() + LOAD_REFRESH_REQUEST_INTERVAL

		local body, header = e_web:asyncGet("/api/account/characters_detailed", true)

		setCharacters(cjson.decode(body))

		if forceLogin or g_app.hasStartupOption("-game-auto-login") and not e_autoLogged then
			openGame()

			e_autoLogged = true
		end
	end, function(e)
		if e:isError("HttpError", 403) then
			modules.menu_login.login(true)
		elseif p_loadTries < MAX_LOAD_TRIES then
			p_loadTries = p_loadTries + 1
			hideMessage = false

			e_stateGuard:rescheduleEvent("load-characters", function()
				loadCharacters(forceLogin, true)
			end, LOAD_REQUEST_INTERVAL)
		elseif not e_selectedCharacter then
			modules.menu_background.handleException(e, function()
				if g_states:isState("menu_characters") then
					loadCharacters(forceLogin)
				end
			end)
		end
	end, function()
		if hideMessage then
			modules.menu_background.hideMessage()
		end
	end)
end

function setCharacters(characters)
	g_account:setCharacters(characters)

	if #characters == 0 then
		if not g_game.isOnline() then
			g_states:setState("menu_createcharacter")
			modules.menu_navbar.setProfile({
				avatar = "common112",
				name = g_account:getEmail()
			})
		end

		return
	end

	local oldScroll

	if e_charactersPanelScroll:isOn() then
		oldScroll = e_charactersPanelScroll.horizontalScrollBar:getValue()
		p_blockScrollToFocus = true
	end

	e_charactersPanel:destroyChildren()

	if not oldScroll and g_states:isState("menu_characters") then
		e_charactersPanelScroll:on()
		e_stateGuard:acquire(e_charactersPanelScroll, function()
			e_charactersPanelScroll:off()
		end)
	end

	local lastCharacter = getLastCharacter()
	local toFocus
	local lastScrollOrder = 0

	if TG_INFO then
		TG_INFO.character = nil
	end

	for character in ivalues(characters) do
		if not character.hidden then
			if not character.avatar or character.avatar == "" then
				character.avatar = "common112"
			end

			if TG_INFO and (character.world == "tg" or string.find(character.name, "[TG]", nil, true)) then
				TG_INFO.character = character.name
			end

			local characterCell = e_styler:createWidget("CharacterCell", e_charactersPanel)

			characterCell:child("name"):setText(character.name)
			characterCell:child("world"):setText(string.capitalize(character.world))
			characterCell:child("level"):setText(character.level)
			characterCell:rchild("avatar"):setImageSource("/assets/images/avatars/" .. character.avatar)
			characterCell:rchild("avatar"):setImageClip(_getAvatarClip(character.avatar))
			characterCell:child("clan"):setImageSource("/assets/images/clans/" .. (character.clan and character.clan.name or "trainer"))
			characterCell:child("favorite"):setChecked(isFavorited(character.name))
			characterCell:child("transfer"):setVisible(character.canTransfer)

			characterCell.character = character
			character.searchName = character.name:utf8lower()
			character.searchWorld = character.world:utf8lower()
			character.scrollOrder = lastScrollOrder
			lastScrollOrder = lastScrollOrder + 1

			if not toFocus or lastCharacter and character.name:lower() == lastCharacter.name:lower() and character.world == lastCharacter.world then
				toFocus = characterCell
			end
		end
	end

	if TG_INFO then
		TG_INFO.open = os.time() >= TG_INFO.created_at

		e_tgButton:setChecked(TG_INFO.character)
		e_tgButton:setOn(TG_INFO.character and TG_INFO.open)
	end

	local characterCell = e_styler:createWidget("CharacterCell", e_charactersPanel)

	characterCell:child("name"):setText(tr("Empty"))
	characterCell:rchild("avatar"):setImageSource("/assets/images/avatars/common112")
	characterCell:rchild("avatar"):setImageClip(_getAvatarClip("common112"))
	characterCell:change()
	e_charactersPanelScroll:setChecked(lastScrollOrder < 3)

	if lastScrollOrder < 2 then
		local characterCell = e_styler:createWidget("CharacterCell", e_charactersPanel)

		characterCell:child("name"):setText(tr("Empty"))
		characterCell:rchild("avatar"):setImageSource("/assets/images/avatars/common112")
		characterCell:rchild("avatar"):setImageClip(_getAvatarClip("common112"))
		characterCell:change()
	end

	if e_beforeSearchFocusedCharacter then
		e_beforeSearchFocusedCharacter = toFocus
	end

	filterCharacters()
	sortCharacters()

	if toFocus then
		e_charactersPanel:focusChild(toFocus)
		setLastCharacter(toFocus.character)

		if not oldScroll then
			local ensureVisible

			function ensureVisible(self)
				disconnect(e_charactersPanelScroll, "onLayoutUpdate", ensureVisible)
				_scrollToFocus(e_charactersPanelScroll, toFocus, true)
			end

			connect(e_charactersPanelScroll, "onLayoutUpdate", ensureVisible)
		end
	end

	if oldScroll then
		local ensureVisible

		function ensureVisible(self)
			disconnect(e_charactersPanelScroll, "onLayoutUpdate", ensureVisible)
			e_charactersPanelScroll.horizontalScrollBar:setValue(oldScroll)
			e_charactersPanel:recursiveForwardTransitions()

			p_blockScrollToFocus = nil
		end

		connect(e_charactersPanelScroll, "onLayoutUpdate", ensureVisible)
	end
end

function sortCharacters()
	local isDev = gameutil.isDevServer()

	e_charactersPanel:sort(SortOrder.Ascending, function(a, b)
		local aChar = a.character
		local bChar = b.character

		if not bChar then
			return true
		elseif not aChar then
			return false
		end

		local aFav, bFav = isFavorited(aChar.name), isFavorited(bChar.name)

		if aFav ~= bFav then
			return aFav and not bFav
		end

		if not isDev then
			return aChar.level == bChar.level and aChar.name < bChar.name or aChar.level > bChar.level
		end

		return aChar.scrollOrder < bChar.scrollOrder
	end)
end

function selectCharacter(characterCell)
	if not characterCell or not characterCell.character then
		return
	end

	e_stateGuard:release("change-world-input")

	character = characterCell.character

	setLastCharacter(character)

	e_selectedCharacter = character

	if e_pokesPanel then
		for i = 1, 6 do
			local pokeId = character["poke" .. i] or 0
			local pokeImage = pokeId ~= 0 and gameutil.getPokeImage(pokeId) or ""
			local pokePanel = e_pokesPanel:getChildByIndex(i)

			pokePanel:getChildById("pokeImage"):setImageSource(pokeImage)
			pokePanel:setChecked(pokeImage ~= "")
		end
	end

	if not p_blockScrollToFocus then
		_scrollToFocus(e_charactersPanelScroll, characterCell)
	else
		p_blockScrollToFocus = nil
	end
end

function resetSelectedCharacter()
	e_selectedCharacter = nil
end

function openGame()
	if g_app.isMobile() or not e_selectedCharacter or not isPlayEnabled() and not p_updateOnEnter then
		return
	end

	finishCharacterSearch()

	if not g_game.isOnline() then
		addLoginBlock("logging-in")
		e_tgButton:disable()
		e_preregisterButton:disable()

		_G.g_loginCharacter = e_selectedCharacter
		g_loginCharacter.world_host = g_loginCharacter.world_host

		if not g_loginCharacter.world_host then
			g_loginCharacter.world_host = WEBSITE_HOST
		end

		g_states:pushState("menu_game", false, p_autoLogin)
	else
		close()
		g_game.safeLogout()

		p_autoLogin = true

		e_stateGuard:rescheduleEvent("cancel-auto-login", function()
			if p_autoLogin and g_game.isOnline() then
				p_autoLogin = nil
			end
		end, 5000)
	end
end

function setLastCharacter(character)
	saveLastCharacter(character)
	modules.menu_navbar.setProfile(character)
end

function saveLastCharacter(character)
	g_settings.set("last-character-" .. g_account:getSettingsHash(), {
		name = character.name,
		world = character.world,
		avatar = character.avatar or ""
	})
end

function getLastCharacter()
	local oldSettings = "last-character-" .. g_crypt.encrypt(g_account:getNumber())
	local character = g_settings.getTable(oldSettings)

	if character then
		g_settings.remove(oldSettings)

		if not table.empty(character) then
			character.name = g_crypt.decrypt(character.name)
			character.world = g_crypt.decrypt(character.world)
			character.avatar = g_crypt.decrypt(character.avatar)

			saveLastCharacter(character)
		end
	else
		character = g_settings.getTable("last-character-" .. g_account:getSettingsHash())
	end

	if not character or table.empty(character) then
		return
	end

	return character
end

function onCharacterClick(self)
	if self:isChanged() then
		g_states:setState("menu_createcharacter")
	end
end

function onCharacterDoubleClick(self)
	if not self:isChanged() then
		openGame()
	end
end

function _scrollToFocus(self, focus, postUpdate)
	focus = focus or e_charactersPanel:getFocusedChild()

	local function func()
		if not focus or not focus.character then
			return
		end

		local scrollValue = dpunittopixels(string.format("%dsp", (focus:getIndex() - 1) * 200 - 250))

		if postUpdate then
			self.horizontalScrollBar:setValue(scrollValue)
		else
			self.horizontalScrollBar:applyTransition("value", scrollValue, "0.2s cubic ease-out")
		end
	end

	if not postUpdate then
		return func()
	end

	local ensureVisible

	function ensureVisible(self)
		disconnect(self, "onLayoutUpdate", ensureVisible)
		func()
	end

	connect(self, "onLayoutUpdate", ensureVisible)
end

function _getLastCharacterCell(self)
	if self:getChildCount() == 0 then
		return
	end

	for child in ivalues(_.reverse(self:getChildren())) do
		if not child:isChanged() then
			return child
		end
	end
end

function showMaintenanceAlert()
	modules.menu_background.displayTextWindow(tr("Maintenance Alert"), tr("On Tuesday, May 19, we will perform maintenance on our Data Center. We estimate that the process will take approximately 6 hours, starting at <highlight>7:40 AM (BRT)</highlight> and ending around <highlight>1:40 PM (BRT)</highlight>. All servers will be shut down at 7:40 AM (BRT) and during the maintenance period, it will not be possible to log into the game or access the official website.<br/><br/> We apologize for any inconvenience and appreciate your understanding."))
end

function openChooseComment()
	e_stateGuard:release(e_charactersPanelScroll)
	e_stateGuard:release(e_menu)
	e_stateGuard:release("change-world-input")
	e_avatarChooserPanel:on()
	e_stateGuard:acquire(e_avatarChooserPanel, function()
		e_avatarChooserPanel:off()
	end)

	local character = e_charactersPanel:getFocusedChild().character

	e_commentEdit:setText(character.comment)
end

function chooseComment()
	local comment = e_commentEdit:getText()

	e_stateGuard:release(e_avatarChooserPanel)
	e_menu:on()

	if not e_selectedCharacter then
		return
	end

	local credentials = {
		name = e_selectedCharacter.name,
		world = e_selectedCharacter.world,
		comment = comment
	}

	coroutine.try(function()
		e_web:asyncPost("/api/account/changecharactercomment", cjson.encode(credentials), true)
	end, function(e)
		modules.menu_background.handleException(e)
	end, function()
		local lastCharacter = getLastCharacter()

		if lastCharacter and credentials.name:lower() == lastCharacter.name:lower() then
			setLastCharacter({
				name = lastCharacter.name,
				world = lastCharacter.world,
				avatar = lastCharacter.avatar
			})
		end

		e_selectedCharacter = nil

		loadCharacters()
		e_stateGuard:acquire(e_menu, function()
			e_menu:off()
		end)
	end)
end

function closeAvatarChooser()
	e_stateGuard:release(e_avatarChooserPanel)
	e_charactersPanelScroll:on()
	e_menu:on()
	e_stateGuard:acquire(e_charactersPanelScroll, function()
		e_charactersPanelScroll:off()
	end)
	e_stateGuard:acquire(e_menu, function()
		e_menu:off()
	end)
end

function _getImageClipCenter(size, imageSize)
	return {
		x = math.round((size.w - imageSize.w) / 2),
		y = math.round((size.h - imageSize.h) / 2)
	}
end

function _getAvatarClip(name)
	local size = AVATAR_IMAGE_SIZE
	local imageSize = {
		w = dpunittopixels(AVATAR_IMAGE_CLIPPED_SIZE),
		h = dpunittopixels(AVATAR_IMAGE_CLIPPED_SIZE)
	}
	local clipOff = _getImageClipCenter(size, imageSize)
	local avatar = _.findWhere(AVATARS, {
		imagePath = name
	})

	if avatar then
		if avatar.size then
			imageSize = {
				w = dpunittopixels(avatar.size),
				h = dpunittopixels(avatar.size)
			}
			clipOff = _getImageClipCenter(size, imageSize)
		end

		if avatar.center then
			if avatar.center.x then
				clipOff.x = avatar.center.x - imageSize.w / 2
			end

			if avatar.center.y then
				clipOff.y = avatar.center.y - imageSize.h / 2
			end
		end

		if avatar.offset then
			if avatar.offset.x then
				clipOff.x = clipOff.x + avatar.offset.x
			end

			if avatar.offset.y then
				clipOff.y = clipOff.y + avatar.offset.y
			end
		end

		if (not avatar.offset or not avatar.offset.y) and (not avatar.center or not avatar.center.y) then
			clipOff.y = clipOff.y + math.max(0, (size.h - imageSize.h) / 2)
		end

		clipOff.x = math.clamp(clipOff.x, 0, size.w - imageSize.w)
		clipOff.y = math.clamp(clipOff.y, 0, size.h - imageSize.h)
	end

	return string.format("%d %d %d %d", clipOff.x, clipOff.y, imageSize.w, imageSize.h)
end

function openTransferCharacter()
	if modules.menu_createcharacter.updateWorldInfos() then
		e_stateGuard:reconnect("wait-world-info", g_game, "onUpdateWorldInfos", function(success)
			if success then
				openTransferCharacter()
			end

			modules.menu_background.hideMessage()
			e_stateGuard:release("wait-world-info")
		end)
		modules.menu_background.displayLoadMessage(tr("Updating worlds"))

		return
	end

	modules.menu_background.hideMessage()

	if not e_selectedCharacter then
		return
	end

	if not e_selectedCharacter.canTransfer then
		return
	end

	e_stateGuard:release("change-world-input")

	local worlds = {}
	local currentWorld

	for world in ivalues(WORLD_INFOS) do
		if not world.launched then
			local population = world.population or "low"
			local color = POPULATION_STYLES[population].color
			local shortcutText = POPULATION_STYLES[population].text

			table.insert(worlds, {
				string.capitalize(world.name),
				world,
				{
					text = shortcutText,
					color = color
				}
			})

			if world.name == e_selectedCharacter.world then
				currentWorld = world
			end
		end
	end

	if table.empty(worlds) then
		UIMessageBox.displayOkBox("ErrorMessageBox", "xf071", tr("There are no servers available for you to transfer this character."))

		return
	end

	table.sort(worlds, function(a, b)
		return a[1] < b[1]
	end)

	local inputBox = e_styler:createRootWidget("InputBox")

	e_stateGuard:acquire("change-world-input", inputBox)
	inputBox:setText(tr("World Transfer"))
	inputBox:setCallbacks(confirmTransferCharacter, cancelTransferCharacter)
	inputBox:addLabel(tr("You can transfer your character to another world before the server launches. This can only be done while there's more than 30 minutes left for its launch, so be careful."))

	local transferLabel, worldsCombobox, townsCombobox

	local function worldsCallback(combobox, text, data)
		if data.region ~= townsCombobox.currentRegion then
			local towns = getAvailableTowns(data.region)

			townsCombobox:clearOptions()

			for town in ivalues(towns) do
				townsCombobox:addOption(unpack(town))
			end

			townsCombobox.currentRegion = data.region
		end

		updateTransferLabel(transferLabel, e_selectedCharacter.name, text, townsCombobox:getCurrentOption().text)
	end

	local function townCallback(combobox, text, data)
		updateTransferLabel(transferLabel, e_selectedCharacter.name, worldsCombobox:getCurrentOption().text, text)
	end

	worldsCombobox = inputBox:addComboBox(tr("World"), worlds, worldsCallback)

	local towns = getAvailableTowns(currentWorld.region)

	townsCombobox = inputBox:addComboBox(tr("Town"), towns, townCallback)
	townsCombobox.currentRegion = currentWorld.region
	transferLabel = inputBox:addHtmlLabel("")

	updateTransferLabel(transferLabel, e_selectedCharacter.name, worlds[1][1], towns[1][1])
	worldsCombobox:setCurrentOption(e_selectedCharacter.world:capitalize(), true)
	townsCombobox:setCurrentOption(e_selectedCharacter.town:capitalize(), true)
	inputBox:display()
end

function confirmTransferCharacter(newWorld, newTown)
	e_stateGuard:remove("change-world-input")

	if not e_selectedCharacter then
		return
	end

	if not e_selectedCharacter.canTransfer then
		return
	end

	local credentials = {
		name = e_selectedCharacter.name,
		world = e_selectedCharacter.world,
		toWorld = newWorld.data.name,
		toTown = newTown.data.name
	}

	coroutine.try(function()
		e_web:asyncPost("/api/account/transfercharacter", cjson.encode(credentials), true)

		e_selectedCharacter.world = newWorld.data.name
		e_selectedCharacter.town = newTown.data.name

		setLastCharacter(e_selectedCharacter)
		setCharacters(g_account:getCharacters())
		e_stateGuard:rescheduleEvent("reload-transferred-characters", loadCharacters, 5000)
	end, function(e)
		modules.menu_background.handleException(e)
		e_stateGuard:readdEvent("reload-transferred-characters", loadCharacters)
	end, function()
		return
	end)
end

function cancelTransferCharacter()
	e_stateGuard:remove("change-world-input")
end

function getAvailableTowns(region)
	local towns = {}

	for town in ivalues(STARTER_TOWNS) do
		if town.region == region then
			table.insert(towns, {
				string.capitalize(town.name),
				town,
				town.shortcut
			})
		end
	end

	return towns
end

function updateTransferLabel(label, character, world, town)
	label:clearText()
	label:setHeight(1)
	label:setHTML(gameutil.formatHtml(tr("%s will be transferred to %s and their starter town will be %s."), {
		"<highlight>%s</highlight>",
		"<highlight>%s</highlight>",
		"<highlight>%s</highlight>"
	}, {
		character,
		world,
		town
	}))
end

function filterCharacters(searchText, updateFocus)
	if not searchText then
		local searchEdit = e_selectPanel:rchild("charactersSearch")

		searchText = searchEdit:getText()
	end

	searchText = searchText:utf8lower()

	local currentFocus = e_charactersPanel:getFocusedChild()
	local firstVisibleChild

	for child in ivalues(e_charactersPanel:getChildren()) do
		local character = child.character

		if character then
			local visible = true
			local textFound = character.searchName:sequentialFind(searchText) or character.searchWorld:sequentialFind(searchText)

			if not textFound then
				visible = false
			end

			child:setVisible(visible)

			if visible then
				firstVisibleChild = firstVisibleChild or child
			end
		end
	end

	if updateFocus and firstVisibleChild and (not currentFocus or not currentFocus:isVisible()) then
		e_charactersPanel:focusChild(firstVisibleChild, FocusReason.Active)
	end
end

function showCharacterSearchEdit()
	local searchEdit = e_selectPanel:rchild("charactersSearch")

	searchEdit:on()
	searchEdit:activate()

	local guarder = searchEdit:createOrGetGuarder()

	guarder:release("hide-search")
end

function hideCharacterSearchEdit()
	local searchEdit = e_selectPanel:rchild("charactersSearch")

	searchEdit:off()
	searchEdit:unfocus()

	local guarder = searchEdit:createOrGetGuarder()

	guarder:rescheduleEvent("hide-search", function()
		searchEdit:clearText()
	end, 200)
end

function startCharacterSearch(text)
	local searchEdit = e_selectPanel:rchild("charactersSearch")

	if not searchEdit:isOn() then
		searchEdit:clearText()

		e_beforeSearchFocusedCharacter = e_charactersPanel:getFocusedChild()
	end

	showCharacterSearchEdit()
	searchEdit:addText(text)
end

function finishCharacterSearch(revertFocus)
	local searchEdit = e_selectPanel:rchild("charactersSearch")

	if not searchEdit:isOn() then
		return
	end

	if e_beforeSearchFocusedCharacter and revertFocus then
		e_charactersPanel:focusChild(e_beforeSearchFocusedCharacter)
	end

	e_beforeSearchFocusedCharacter = nil

	hideCharacterSearchEdit()
end

function onCharacterListKeyText(self, key)
	startCharacterSearch(key)

	return true
end

function onCharacterSearchKeyDown(self, key)
	if key == Key.Escape then
		finishCharacterSearch(true)

		return true
	end
end

function onCharacterSearchTextChange(self, text, userEdit)
	filterCharacters(text, true)

	if text == "" then
		finishCharacterSearch(true)
	end
end
