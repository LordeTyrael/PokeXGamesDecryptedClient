-- chunkname: @/assets/modules/game_profile/profile_manager.klua

local _changeBadgesToRegion, _sortCollection, p_currentRegionIndex
local p_currentProfileBadges = {}
local p_currentItemIndex
local p_isInMyProfile = false
local p_playerBackgroundsParsed = {}
local p_playerBackgrounds, p_currentBackgrounds
local p_currentBackgroundPage = 1
local p_backgroundLastPage
local p_playerAvatarsParsed = {}
local p_playerAvatars, p_currentAvatars
local p_currentAvatarPage = 1
local p_avatarLastPage
local p_playerTitlesParsed = {}
local p_playerTitles, p_allTitles, p_currentTitles
local p_currentTitlePage = 1
local p_titleLastPage

function initProfileManager()
	e_searchEdit:bindKeyDown("Enter", searchPlayerProfile)

	for _, progressInfo in ipairs(ProfileProgressInfo) do
		local widget

		if progressInfo.isMinorProgress then
			widget = e_styler:createWidget("SmallProgressWidget", e_smallProgressPanel, progressInfo.progressName)
		else
			widget = e_styler:createWidget("ProgressWidget", e_mainProgressPanel, progressInfo.progressName)
		end

		widget.progressInfo = progressInfo
	end

	for i = 1, AVATARS_PER_PAGE do
		e_styler:createWidget("AvatarCell", e_editAvatarPanel)
	end

	for i = 1, BACKGROUNDS_PER_PAGE do
		e_styler:createWidget("BackgroundCell", e_editBackgroundPanel)
	end

	for i = 1, TITLES_PER_PAGE do
		e_styler:createWidget("TitleCell", e_editTitlePanel)
	end
end

function hidePublicProfile(offline)
	e_profilePublicWindow:hide()
	e_editItemPanel:hide()
	closeEditWindow()

	if offline then
		hidePrivateProfile()
	end

	local titleWidget = e_profilePublicWindow:rchild("titleWidget")
	local titlePanel = e_editProfileWindow:rchild("titleWidget")

	updateTitle(titleWidget)
	updateTitle(titlePanel)

	p_currentRegionIndex = nil
end

function requestProfile()
	g_game.sendExtended(Opcode, "request-player-profile")
end

function requestEditInfo()
	g_game.sendExtended(Opcode, "edit-profile")
end

function onPublicCharacterInfo(profileInfo, isMyProfile, allCollectionItems)
	p_isInMyProfile = isMyProfile

	e_playerMainInfo:child("name"):setText(profileInfo.playerName)
	e_editMainInfo:child("name"):setText(profileInfo.playerName)
	e_playerMainInfo:child("server"):setText(profileInfo.server)
	e_editMainInfo:child("server"):setText(profileInfo.server)
	updatePlayerProfile(profileInfo.currentBackground, profileInfo.currentAvatar, profileInfo.currentTitle)
	updatePlayerClan(profileInfo.clan, profileInfo.inactiveClan)
	_createPlayerProgresses(profileInfo, e_mainProgressPanel)
	_createPlayerProgresses(profileInfo, e_smallProgressPanel)
	_createPlayerItems(profileInfo.collectionItems, allCollectionItems)

	p_currentProfileBadges = profileInfo.badges
	p_currentRegionIndex = p_currentRegionIndex or g_localPlayer.currentRegion or 0

	local region = RegionConfig[p_currentRegionIndex].region

	_changeBadgesToRegion(region)
	e_searchEdit:clearText()
	e_editProfileIcon:off()
	e_editProfileIcon:setVisible(p_isInMyProfile)
	e_privateProfileIcon:setVisible(p_isInMyProfile)
	e_editItemPanel:hide()
	e_editProfileWindow:hide()
	e_profilePublicWindow:raiseActivate()
	Achievements.onOpenProfile()
	Pokelog.onOpenProfile()
	Bonus.onOpenProfile()

	if isMyProfile then
		g_localPlayer.extraMaxLevel = profileInfo.extraMaxLevel
		g_localPlayer.globalCooldownFactor = profileInfo.globalCooldownFactor
		g_localPlayer.weeklyImprovedExperience = profileInfo.weeklyImprovedExperience
	end
end

function updatePlayerProfile(currentBackground, currentAvatar, currentTitle, collectionItem)
	if currentBackground then
		local backgroundWidget = e_profilePublicWindow:rchild("backgroundImage")

		backgroundWidget:setImageSource(gameutil.getProfileBackgroundImage(currentBackground))

		backgroundWidget.identifier = currentBackground
		backgroundWidget.originalIdentifier = currentBackground

		local backgroundPanel = e_editProfileWindow:rchild("backgroundImage")

		backgroundPanel:setImageSource(gameutil.getProfileBackgroundImage(currentBackground))

		backgroundPanel.identifier = currentBackground
		backgroundPanel.originalIdentifier = currentBackground
	end

	if currentAvatar then
		local avatarWidget = e_profilePublicWindow:rchild("avatarImage")

		avatarWidget:setImageSource(gameutil.getAvatarImage(currentAvatar))

		avatarWidget.identifier = currentAvatar
		avatarWidget.originalIdentifier = currentAvatar

		local avatarPanel = e_editProfileWindow:rchild("avatarImage")

		avatarPanel:setImageSource(gameutil.getAvatarImage(currentAvatar))

		avatarPanel.identifier = currentAvatar
		avatarPanel.originalIdentifier = currentAvatar
	end

	if currentTitle or not p_isInMyProfile then
		local titleWidget = e_profilePublicWindow:rchild("titleWidget")
		local titlePanel = e_editProfileWindow:rchild("titleWidget")

		updateTitle(titleWidget, currentTitle)
		updateTitle(titlePanel, currentTitle)
	end

	if collectionItem then
		local itemWidget = e_mainItemsPanel:getChildByIndex(collectionItem.itemIndex)

		itemWidget:child("collectionItem"):setItemId(collectionItem.itemId)
		itemWidget:setChanged(false)
	end
end

function updateTitle(widget, title)
	widget:setVisible(title)

	if title then
		local titleIcon = gameutil.getTitleImage(title.imagePath)

		widget:child("icon"):setIconSource(titleIcon)
		widget:child("title"):setText(title.name)

		widget.identifier = title.identifier
		widget.imagePath = title.imagePath
		widget.originalTitle = title
	else
		widget.identifier = nil
		widget.imagePath = nil
		widget.originalTitle = nil
	end
end

function updatePlayerClan(clan, inactiveClan)
	if clan == "none" then
		clan = "trainer"
	end

	local clanImage = gameutil.getClanImage(clan)
	local inactiveClan = inactiveClan

	e_playerMainInfo:child("clanIcon"):setIconSource(clanImage)
	e_editMainInfo:child("clanIcon"):setIconSource(clanImage)
	e_playerMainInfo:child("inactiveClanIcon"):setVisible(inactiveClan)
	e_editMainInfo:child("inactiveClanIcon"):setVisible(inactiveClan)
	e_switchClanIcon:setVisible(inactiveClan and p_isInMyProfile)

	if inactiveClan then
		local inactiveClanImage = gameutil.getClanImage(inactiveClan)

		e_playerMainInfo:child("inactiveClanIcon"):setIconSource(inactiveClanImage)
		e_editMainInfo:child("inactiveClanIcon"):setIconSource(inactiveClanImage)
		e_playerMainInfo:child("clanIcon"):setTooltip(tr("Active clan"))
		e_editMainInfo:child("clanIcon"):setTooltip(tr("Active clan"))
	else
		e_playerMainInfo:child("clanIcon"):setTooltip("")
		e_editMainInfo:child("clanIcon"):setTooltip("")
	end
end

function _createPlayerProgresses(profileInfo, panel)
	for _, progressWidget in ipairs(panel:getChildren()) do
		local progressInfo = progressWidget.progressInfo
		local value = profileInfo[progressInfo.info]

		progressWidget:setVisible(value and true)

		if value then
			local progressName, imageSource

			if progressInfo.getCurrentProfessionName then
				progressName = profileInfo.currentProfessionVisualName:ucnonspaces()
				imageSource = string.format(progressInfo.imageSource, profileInfo.currentProfessionName)
			else
				progressName = progressInfo.progressName:ucnonspaces()
				imageSource = progressInfo.imageSource
			end

			progressWidget:child("progressNameLabel"):setText(progressName)
			progressWidget:child("progressImage"):setImageSource(string.format("images/%s", imageSource))
			progressWidget:child("progressValueLabel"):setText(value)
			progressWidget:setTooltip(progressName)
		end
	end
end

function _createPlayerItems(collectionItems, allCollectionItems)
	for i, itemWidget in ipairs(e_mainItemsPanel:getChildren()) do
		local playerItem = collectionItems[i]

		if playerItem then
			itemWidget:child("collectionItem"):setItemId(playerItem)
			itemWidget:setChanged(false)
		else
			itemWidget:child("collectionItem"):setItemId(0)
			itemWidget:setChanged(true)
		end

		if p_isInMyProfile then
			itemWidget:setTooltip(tr("Click to change item"))
		else
			itemWidget:setTooltip()
		end

		itemWidget:setCustomState("isOnMainProfile", p_isInMyProfile)
	end

	if p_isInMyProfile then
		local editItemsPanel = e_editItemPanel:rchild("itemsPanel")

		editItemsPanel:destroyChildren()

		for _, item in ipairs(allCollectionItems) do
			local itemWidget = e_styler:createWidget("ProfileItemWidget", editItemsPanel)

			itemWidget:child("collectionItem"):setItemId(item.visualId)
			itemWidget:setTooltip(tr("Click to change to this item"))
			itemWidget:setEnabled(item.canUse)
		end
	end
end

function _sortCollection(targetList, referenceList)
	table.sort(targetList, function(a, b)
		local aIndex = referenceList[a] and referenceList[a].index
		local bIndex = referenceList[b] and referenceList[b].index

		if not aIndex and not bIndex then
			return false
		end

		if not aIndex then
			return false
		end

		if not bIndex then
			return true
		end

		return aIndex < bIndex
	end)
end

function startEditProfile(backgrounds, avatars, titles)
	e_editProfileIcon:on()

	p_playerBackgroundsParsed = {}

	local backgroundsReference = modules.menu_characters.BACKGROUNDS_MAPPING

	if backgrounds then
		for _, background in ipairs(backgrounds) do
			p_playerBackgroundsParsed[background] = true

			if not table.findbyfield(backgroundsReference, "imagePath", background) then
				lWarning("Background \"%s\" is not registered in the client const", background)
			end
		end

		p_playerBackgrounds = backgrounds

		_sortCollection(p_playerBackgrounds, backgroundsReference)
	end

	p_playerAvatarsParsed = {}

	local avatarsReference = modules.menu_characters.AVATARS_MAPPING

	if avatars then
		for _, avatar in ipairs(avatars) do
			p_playerAvatarsParsed[avatar] = true

			if not table.findbyfield(avatarsReference, "imagePath", avatar) then
				lWarning("Avatar \"%s\" is not registered in the client const", avatar)
			end
		end

		p_playerAvatars = avatars

		_sortCollection(p_playerAvatars, avatarsReference)
	end

	p_playerTitlesParsed = {}
	p_playerTitles = {}

	if titles then
		for _, title in ipairs(titles) do
			if title.unlocked then
				p_playerTitlesParsed[title.identifier] = title

				table.insert(p_playerTitles, title)
			end
		end

		p_allTitles = titles
	end

	refreshShowOnEditWindow()
	e_editProfileWindow:raiseActivate()
end

function refreshShowOnEditWindow()
	local isChecked = e_showAllCheckBox:isChecked()
	local backgrounds = modules.menu_characters.BACKGROUNDS
	local avatars = modules.menu_characters.AVATARS
	local titles = p_allTitles

	if not isChecked then
		backgrounds = p_playerBackgrounds
		avatars = p_playerAvatars
		titles = p_playerTitles
	end

	p_currentBackgrounds = backgrounds
	p_currentAvatars = avatars
	p_currentTitles = titles

	_updatePages(1, math.ceil(table.size(backgrounds) / BACKGROUNDS_PER_PAGE), "backgrounds", true)
	_updatePages(1, math.ceil(table.size(avatars) / AVATARS_PER_PAGE), "avatars", true)
	_updatePages(1, math.ceil(table.size(titles) / TITLES_PER_PAGE), "titles", true)
end

function closeEditWindow()
	e_editProfileIcon:off()
	e_editProfileWindow:hide()

	local originalBackground = e_editProfileWindow:rchild("backgroundImage").originalIdentifier
	local originalAvatar = e_editProfileWindow:rchild("avatarImage").originalIdentifier
	local originalTitle = e_editProfileWindow:rchild("titleWidget").originalTitle

	updatePlayerProfile(originalBackground, originalAvatar, originalTitle)
end

function changeBadges(value)
	local regions = RegionConfig
	local regionsSize = table.size(regions)

	p_currentRegionIndex = (p_currentRegionIndex + value) % regionsSize

	local region = regions[p_currentRegionIndex].region

	_changeBadgesToRegion(region)
end

function _changeBadgesToRegion(region)
	region = region:lower()

	local regionBadges = p_currentProfileBadges[region]
	local tooltips = BadgesTooltipByRegion[region]

	for i, child in ipairs(e_profilePublicWindow:rchild("badges"):getChildren()) do
		child:setItemId(regionBadges[i])
		child:setTooltip(tooltips[i])
	end

	local badgesLabel = e_profilePublicWindow:rchild("badgesPanel"):child("badgesLabel")

	badgesLabel:setText(string.format(badgesLabel.baseText, region:ucwords()))
end

function onClickCollectionItem(self)
	if not p_isInMyProfile then
		return
	end

	if self:hasCustomState("isOnMainProfile") then
		p_currentItemIndex = self:getIndex()

		e_editItemPanel:raiseActivate()
	else
		e_editItemPanel:hide()

		local itemId = self:child("collectionItem"):getItemId()

		g_game.sendExtended(Opcode, "save-collection-item", p_currentItemIndex, itemId)
	end
end

function toggleEditProfile()
	if e_editProfileWindow:isVisible() then
		closeEditWindow()
	else
		e_editProfileIcon:on()
		requestEditInfo()
	end
end

function sendSaveProfile()
	g_game.sendExtended(Opcode, "save-profile", {
		backgroundName = e_editProfileWindow:rchild("backgroundImage").identifier,
		avatarName = e_editProfileWindow:rchild("avatarImage").identifier,
		title = e_editProfileWindow:rchild("titleWidget").identifier
	})
	e_editProfileIcon:off()
	e_editProfileWindow:hide()
end

function searchPlayerProfile()
	local text = e_searchEdit:getText()

	if text ~= "" then
		requestPlayerProfile(text)
	end

	return true
end

function requestPlayerProfile(name)
	e_tabBar:selectTab(e_profileTabBar)
	g_game.sendExtended(Opcode, "request-profile", name)
end

function onEditFocusChange()
	if not e_editBackgroundPanel:isVisible() then
		return
	end

	local focusedChild = e_editBackgroundPanel:getFocusedChild()

	if focusedChild then
		local backgroundName = focusedChild.identifier
		local backgroundWidget = e_editProfileWindow:rchild("backgroundImage")

		backgroundWidget:setImageSource(gameutil.getProfileBackgroundImage(backgroundName))

		backgroundWidget.identifier = backgroundName
	end
end

function onAvatarEditFocusChange()
	if not e_editAvatarPanel:isVisible() then
		return
	end

	local focusedChild = e_editAvatarPanel:getFocusedChild()

	if focusedChild then
		local avatarName = focusedChild.identifier
		local avatarWidget = e_editProfileWindow:rchild("avatarImage")

		avatarWidget:setImageSource(gameutil.getAvatarImage(avatarName))

		avatarWidget.identifier = avatarName
	end
end

function onTitleEditFocusChange()
	if not e_editTitlePanel:isVisible() then
		return
	end

	local focusedChild = e_editTitlePanel:getFocusedChild()

	if focusedChild then
		local imagePath = focusedChild.imagePath
		local titleWidget = e_editProfileWindow:rchild("titleWidget")

		titleWidget:setVisible(true)
		titleWidget:child("icon"):setIconSource(gameutil.getTitleImage(imagePath))
		titleWidget:child("title"):setText(focusedChild.name)

		titleWidget.identifier = focusedChild.identifier
		titleWidget.imagePath = focusedChild.imagePath
	end
end

function _updatePages(currentPage, lastPage, identifier, focusChild)
	if lastPage == 0 then
		lastPage = 1
	end

	local currentTabId

	if identifier == "backgrounds" then
		local currentBackground = e_editProfileWindow:rchild("backgroundImage").identifier

		e_editProfileWindow:rchild("backgroundImage"):setImageSource(gameutil.getProfileBackgroundImage(currentBackground))

		local backgroundStartIndex = (currentPage - 1) * BACKGROUNDS_PER_PAGE

		if focusChild then
			for i, background in ipairs(p_currentBackgrounds) do
				if background == currentBackground or background.imagePath == currentBackground then
					currentPage = math.floor((i - 1) / BACKGROUNDS_PER_PAGE) + 1
					backgroundStartIndex = (currentPage - 1) * BACKGROUNDS_PER_PAGE

					break
				end
			end
		end

		refreshEditPanel(e_editBackgroundPanel, p_currentBackgrounds, backgroundStartIndex, currentBackground)

		p_currentBackgroundPage = currentPage
		p_backgroundLastPage = lastPage
		currentTabId = e_editBackgroundPanel
	elseif identifier == "avatars" then
		local currentAvatar = e_editProfileWindow:rchild("avatarImage").identifier

		e_editProfileWindow:rchild("avatarImage"):setImageSource(gameutil.getAvatarImage(currentAvatar))

		local avatarStartIndex = (currentPage - 1) * AVATARS_PER_PAGE

		if focusChild then
			for i, avatar in ipairs(p_currentAvatars) do
				if avatar == currentAvatar or avatar.imagePath == currentAvatar then
					currentPage = math.floor((i - 1) / AVATARS_PER_PAGE) + 1
					avatarStartIndex = (currentPage - 1) * AVATARS_PER_PAGE

					break
				end
			end
		end

		refreshEditPanel(e_editAvatarPanel, p_currentAvatars, avatarStartIndex, currentAvatar)

		p_currentAvatarPage = currentPage
		p_avatarLastPage = lastPage
		currentTabId = e_editAvatarPanel
	elseif identifier == "titles" then
		local titleWidget = e_editProfileWindow:rchild("titleWidget")
		local currentTitle = titleWidget.identifier
		local imagePath = titleWidget.imagePath

		e_editProfileWindow:rchild("titleWidget"):setVisible(imagePath and true)

		if imagePath then
			e_editProfileWindow:rchild("titleWidget"):child("icon"):setIconSource(gameutil.getTitleImage(imagePath))
		end

		local titleStartIndex = (currentPage - 1) * TITLES_PER_PAGE

		if focusChild then
			for i, title in ipairs(p_currentTitles) do
				if title.identifier == currentTitle then
					currentPage = math.floor((i - 1) / TITLES_PER_PAGE) + 1
					titleStartIndex = (currentPage - 1) * TITLES_PER_PAGE

					break
				end
			end
		end

		refreshEditPanel(e_editTitlePanel, p_currentTitles, titleStartIndex, currentTitle)

		p_currentTitlePage = currentPage
		p_titleLastPage = lastPage
		currentTabId = e_editTitlePanel
	end

	local pageWidget = currentTabId:getParent():rchild("page")

	pageWidget:setText(string.format(pageWidget.baseText, currentPage, lastPage))
	pageWidget:getSiblingWidget("firstPage"):setEnabled(currentPage > 1)
	pageWidget:getSiblingWidget("prevPage"):setEnabled(currentPage > 1)
	pageWidget:getSiblingWidget("nextPage"):setEnabled(lastPage > 1 and currentPage < lastPage)
	pageWidget:getSiblingWidget("lastPage"):setEnabled(lastPage > 1 and currentPage < lastPage)
end

function changePage(str, identifier)
	local currentPage, lastPage

	if identifier == "backgrounds" then
		currentPage = p_currentBackgroundPage
		lastPage = p_backgroundLastPage
	elseif identifier == "avatars" then
		currentPage = p_currentAvatarPage
		lastPage = p_avatarLastPage
	else
		currentPage = p_currentTitlePage
		lastPage = p_titleLastPage
	end

	local page = 1

	if str == "next" then
		page = currentPage + 1
	elseif str == "prev" then
		page = currentPage - 1
	elseif str == "last" then
		page = lastPage
	end

	_updatePages(page, lastPage, identifier)
end

function refreshEditPanel(panel, collection, startIndex, currentIdentifier)
	local checkTable
	local isAvatarPanel = panel:getParent():getId() == "editAvatarButton"
	local isBackgroundPanel = panel:getParent():getId() == "editBackgroundButton"
	local isTitlePanel = panel:getParent():getId() == "editTitleButton"

	if isAvatarPanel then
		checkTable = p_playerAvatarsParsed
	elseif isBackgroundPanel then
		checkTable = p_playerBackgroundsParsed
	else
		checkTable = p_playerTitlesParsed
	end

	local isChecked = e_showAllCheckBox:isChecked()
	local widgetToFocus

	for i, widget in ipairs(panel:getChildren()) do
		local collectible = collection[startIndex + i]
		local identifier

		if collectible then
			if isAvatarPanel then
				identifier = collectible.imagePath or collectible

				widget:setImageSource(gameutil.getAvatarImage(identifier))
				widget:setImageClip(modules.menu_characters._getAvatarClip(identifier))
			elseif isBackgroundPanel then
				identifier = collectible.imagePath or collectible

				widget:setImageSource(gameutil.getProfileBackgroundImage(identifier))
			elseif isTitlePanel then
				identifier = collectible.identifier

				widget:child("icon"):setIconSource(gameutil.getTitleImage(collectible.imagePath))
				widget:child("title"):setText(collectible.name)

				widget.imagePath = collectible.imagePath
				widget.name = collectible.name
			end

			widget.identifier = identifier

			local hasCollectible = checkTable[identifier]

			widget:setEnabled(checkTable[identifier])
			widget:setVisible(hasCollectible or isChecked and not collectible.hideInProfile)
		else
			widget:disable()
			widget:hide()
		end

		if widget.identifier == currentIdentifier and widget:isEnabled() then
			widgetToFocus = widget
		end
	end

	e_guarder:scheduleEvent(function()
		panel:focusChild(nil)

		if widgetToFocus then
			panel:focusChild(widgetToFocus, FocusReason.Other)
		end
	end, 10)
end

function switchActiveClan()
	local function yesFunc()
		g_game.sendExtended(Opcode, "switch-clan")
	end

	UIMessageBox.displayYesNoBox("MessageBox", "xf128", tr("Are you sure that you want to switch your current clan?"), yesFunc)
end
