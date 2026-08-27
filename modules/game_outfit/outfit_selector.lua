-- chunkname: @/assets/modules/game_outfit/outfit_selector.klua

Outfit = {}
e_opcode = AdditionalExtendedIds.Outfit

local p_currentOutfitIndex, p_currentSelectedType, p_outfitList, p_validFavoriteOutfits, p_currentOutfitColors, p_outfitPanelCount, p_currentPage, p_currentItemType, p_tauntEvent, p_currentCategoryType
local p_currentOutfitList = {}
local s_showFavorites = false
local p_baseOutfit, p_groups

function Outfit.init()
	e_outfitMainWindow = e_styler:createWidget("OutfitMainWindow", g_gameRootPanel)
	p_outfitRadioGroup = UIRadioGroup.create()

	e_guarder:acquire(e_outfitMainWindow)

	p_outfitPanelCount = e_outfitPanel:getChildCount()
	p_colorRadioGroup = UIRadioGroup.create()

	for line = 0, 6 do
		for column = 0, 18 do
			local colorBox = e_styler:createWidget("OutfitColorBox", e_colorBoxPanel)
			local outfitColor = getOufitColor(line * 19 + column)

			colorBox:setBackgroundColor(outfitColor)
			colorBox:setId("colorBox" .. line * 19 + column)

			colorBox.colorId = line * 19 + column

			p_colorRadioGroup:addWidget(colorBox)
		end
	end

	for _, child in ipairs(e_outfitPanel:getChildren()) do
		p_outfitRadioGroup:addWidget(child)
	end

	p_categoryRadioGroup = UIRadioGroup.create()

	for _, child in ipairs(e_categoriesPanel:getChildren()) do
		p_categoryRadioGroup:addWidget(child)
	end

	p_addonRadioGroup = UIRadioGroup.create()

	e_guarder:connect(p_categoryRadioGroup, "onSelectionChange", Outfit.onCategoryChange)
	e_guarder:connect(p_outfitRadioGroup, "onSelectionChange", Outfit.onOutfitChange)
	e_guarder:connect(p_colorRadioGroup, "onSelectionChange", Outfit.onColorChange)
	e_guarder:connect(p_addonRadioGroup, "onSelectionChange", Outfit.onAddonChange)
	e_copyTableButton:setVisible(gameutil.isDevServer())

	s_showFavorites = g_settings.getBoolean("outfits-show-favorites", s_showFavorites)

	if g_localPlayer.favoriteOutfitList then
		Outfit.loadFavorites()
	end
end

function Outfit.terminate()
	g_settings.set("outfits-show-favorites", s_showFavorites)
end

function Outfit.onEscape()
	Outfit.resetTauntEvent()
	e_outfitMainWindow:hide()
end

function Outfit.findOutfitGroupVisual(groupId)
	local groupLooktype = p_groups[groupId].groupLooktype
	local possibleType

	for _, outfit in ipairs(p_outfitList) do
		if outfit.groupId and outfit.groupId == groupId then
			if groupLooktype and outfit.outfit.type == groupLooktype and outfit.unlocked then
				return groupLooktype
			elseif outfit.unlocked then
				return outfit.outfit.type
			else
				possibleType = possibleType or outfit.outfit.type
			end
		end
	end

	return possibleType or groupLooktype
end

function Outfit.addGroupOutfit(outfit, outfitList)
	local groupId = outfit.groupId

	if not p_groups[groupId] then
		p_groups[groupId] = {}
	end

	if not p_groups[groupId].outfits then
		p_groups[groupId].outfits = {}

		local firstOutfit = {
			outfit = {
				type = Outfit.findOutfitGroupVisual(groupId)
			},
			name = outfit.name,
			groupId = groupId,
			unlocked = outfit.unlocked,
			shopInfo = outfit.shopInfo
		}

		table.insert(outfitList, firstOutfit)

		p_groups[groupId].firstOutfitIndex = #outfitList
	end

	table.insert(p_groups[groupId].outfits, outfit)

	if outfit.tauntLooktype then
		local tauntOutfit = table.recursivecopy(outfit)

		tauntOutfit.outfit.type = outfit.tauntLooktype
		tauntOutfit.originalLooktype = outfit.outfit.type
		tauntOutfit.tauntInfo = outfit.tauntFrames

		if outfit.tauntUnlocked ~= nil then
			tauntOutfit.unlocked = outfit.tauntUnlocked
		end

		table.insert(p_groups[groupId].outfits, tauntOutfit)
		Outfit.addOutfitToFavoriteList(tauntOutfit.outfit.type, tauntOutfit.unlocked)
	end

	Outfit.addOutfitToFavoriteList(outfit.outfit.type, outfit.unlocked)
end

function Outfit.parseOutfitList(params)
	local first = params.first

	if first then
		p_groups = {}
		p_outfitList = {}
		p_baseOutfit = params.outfit
		p_currentCategoryType = params.category
		p_currentItemType = params.itemType
	end

	local outfitList = params.outfitList

	for _, outfit in ipairs(outfitList) do
		outfit.outfit = {
			type = outfit.outfit
		}

		table.insert(p_outfitList, outfit)
	end

	local last = params.last

	if last then
		Outfit.show()
	end
end

function Outfit.show()
	e_searchWidget:clearText()

	local frames = {}
	local outfitName = "Unknown"
	local info = {}

	p_currentSelectedType = nil
	p_currentOutfitIndex = 1
	e_selectedSkinsByCategory = {}

	table.bubblesort(p_outfitList, function(a, b)
		if not a.unlocked and not b.unlocked and a.shopInfo and b.shopInfo then
			return not a.shopInfo.available and b.shopInfo.available
		end

		return b.unlocked and a.unlocked == false
	end)

	p_validFavoriteOutfits = {}

	local newOutfitList = {}

	for _, outfit in ipairs(p_outfitList) do
		local groupId = outfit.groupId

		if groupId then
			Outfit.addGroupOutfit(outfit, newOutfitList)
		else
			local outfitType = outfit.outfit.type

			outfit.search = outfit.name

			table.insert(newOutfitList, outfit)

			if outfitType == p_baseOutfit.type then
				outfitName = outfit.name
				frames = outfit.tauntInfo
				info = outfit
				p_currentOutfitIndex = #newOutfitList
			end

			Outfit.addOutfitToFavoriteList(outfitType, outfit.unlocked)
		end
	end

	p_outfitList = newOutfitList

	for _, config in pairs(p_groups) do
		if config.outfits then
			for _, outfit in ipairs(config.outfits) do
				if outfit.outfit.type == p_baseOutfit.type then
					outfitName = outfit.name
					frames = outfit.tauntInfo
					info = outfit
					p_currentOutfitIndex = config.firstOutfitIndex
				end

				local outfitRef = p_outfitList[config.firstOutfitIndex]

				outfitRef.search = string.format("%s-%s", outfitRef.search or "", outfit.name)
			end
		end
	end

	p_currentOutfitColors = {
		p_baseOutfit.head,
		p_baseOutfit.body,
		p_baseOutfit.legs,
		p_baseOutfit.feet
	}

	for i = 1, #p_currentOutfitColors do
		local categoryWidget = e_categoriesPanel:getChildByIndex(i)

		categoryWidget:setIconColor(getOufitColor(p_currentOutfitColors[i]))
	end

	Outfit.refreshOutfit(info, outfitName, p_baseOutfit, frames)
	e_addonsContentPanel:setVisible(false)

	local outfitPage = math.floor((p_currentOutfitIndex - 1) / p_outfitPanelCount)

	Outfit.updateOutfitList(false, outfitPage)
	p_categoryRadioGroup:selectWidget(p_categoryRadioGroup:getFirstWidget())

	local colorBox = e_colorBoxPanel:getChildByIndex(p_baseOutfit.head + 1)

	p_colorRadioGroup:selectWidget(colorBox)
	Outfit.toggleFavorites(e_toggleFavorites, s_showFavorites, true)
	e_searchWidget:unfocus()
	e_tabBar:selectTab(e_tabBar:getFirstChild())
	e_outfitMainWindow:raiseActivate()
end

function Outfit.refreshOutfit(outfitInfo, name, outfit, frames, direction)
	e_currentOutfit:setOutfit(outfit)

	e_currentOutfit.info = outfitInfo

	if outfit.head then
		p_currentOutfitColors = {
			outfit.head,
			outfit.body,
			outfit.legs,
			outfit.feet
		}

		for i = 1, #p_currentOutfitColors do
			local categoryWidget = e_categoriesPanel:getChildByIndex(i)

			categoryWidget:setIconColor(getOufitColor(p_currentOutfitColors[i]))
		end

		local children = e_categoriesPanel:getChildren()

		for i = 1, #children do
			if children[i]:isChecked() then
				local colorBox = e_colorBoxPanel:getChildByIndex(p_currentOutfitColors[i] + 1)

				p_colorRadioGroup:selectWidget(colorBox)
			end
		end
	end

	if direction then
		e_currentOutfit:setDirection(direction)
	end

	e_currentOutfitName:setText(name:ucnonspaces())
	e_tauntButton:uncheck()

	if not table.empty(frames) then
		e_tauntButton:setVisible(true)

		e_tauntButton.lookType = outfit.type
		e_tauntButton.frames = frames

		e_randomTauntInfo:setVisible(table.findbyfield(frames, "finishRandomFrame", true) ~= nil)
	else
		e_tauntButton:setVisible(false)
		e_randomTauntInfo:setVisible(false)
	end
end

function Outfit.refreshPageButtons(pageNumber, totalPages)
	local pageWidget = e_pageNavPanel:rchild("page")

	pageWidget:setText(string.format(pageWidget.baseText, pageNumber + 1, totalPages + 1))
	pageWidget:getSiblingWidget("firstPage"):setEnabled(pageNumber > 0)
	pageWidget:getSiblingWidget("prevPage"):setEnabled(pageNumber > 0)
	pageWidget:getSiblingWidget("nextPage"):setEnabled(totalPages > 0 and pageNumber < totalPages)
	pageWidget:getSiblingWidget("lastPage"):setEnabled(totalPages > 0 and pageNumber < totalPages)

	p_currentPage = pageNumber
end

function Outfit.loadPage(pageNumber, totalPages)
	Outfit.refreshPageButtons(pageNumber, totalPages)
	p_outfitRadioGroup:selectWidget()

	local childToSelect
	local startOutfitIndex = p_outfitPanelCount * pageNumber

	for i, child in ipairs(e_outfitPanel:getChildren()) do
		local outfitIndex = startOutfitIndex + i
		local outfitInfo = p_currentOutfitList[outfitIndex]

		if outfitInfo then
			local outfit = table.copy(outfitInfo.outfit)

			if not s_showFavorites then
				Outfit.copyOutfitColors(outfit)
				child:unchange()

				child.originalIndex = nil
			else
				child:change()

				child.originalIndex = outfitInfo.index
			end

			child.isGroup = outfitInfo.groupId ~= nil
			child.groupId = outfitInfo.groupId

			child:setTooltip(outfitInfo.name:ucnonspaces())
			child:getChildById("outfit"):setOutfit(outfit)

			child.outfitInfo = outfitInfo

			child:setVisible(true)
			child:setOn(outfitInfo.unlocked == false)

			local padlock = child:rchild("locked")
			local available = outfitInfo.shopInfo and outfitInfo.shopInfo.available

			padlock:setTooltip(available and tr("Available now in the Diamond Shop!") or string.format(padlock.baseText, p_currentItemType))
			padlock:setChanged(available)

			padlock.shopName = nil

			if available then
				local name = outfitInfo.name

				if outfitInfo.shopInfo and outfitInfo.shopInfo.name then
					name = outfitInfo.shopInfo.name
				end

				padlock.shopName = name
			end

			if outfitIndex == p_currentOutfitIndex and not childToSelect or p_currentSelectedType and outfitInfo.outfit.type == p_currentSelectedType then
				childToSelect = child
			end
		else
			child:setVisible(false)
		end
	end

	if childToSelect then
		p_outfitRadioGroup:selectWidget(childToSelect)
	end
end

function Outfit.onColorChange(radioGroup, currentColorBox, previousColorBox)
	if not currentColorBox then
		return
	end

	local categoryWidget = p_categoryRadioGroup:getSelectedWidget()

	p_currentOutfitColors[categoryWidget.categoryId] = currentColorBox.colorId

	local color = getOufitColor(currentColorBox.colorId)

	categoryWidget:setIconColor(color)

	local mainOutfit = e_currentOutfit:getOutfit()

	Outfit.copyOutfitColors(mainOutfit)
	e_currentOutfit:setOutfit(mainOutfit, true)

	if not s_showFavorites then
		for _, child in ipairs(e_outfitPanel:getChildren()) do
			local creatureBox = child:getChildById("outfit")
			local otherOutfit = creatureBox:getOutfit()

			Outfit.copyOutfitColors(otherOutfit)
			child:getChildById("outfit"):setOutfit(otherOutfit)
		end

		for _, child in ipairs(e_addonsPanel:getChildren()) do
			local creatureBox = child:getChildById("outfit")
			local otherOutfit = creatureBox:getOutfit()

			Outfit.copyOutfitColors(otherOutfit)
			child:getChildById("outfit"):setOutfit(otherOutfit)
		end
	end
end

function Outfit.onCategoryChange(radioGroup, currentCategory, previousCategory)
	if not currentCategory then
		return
	end

	local color = p_currentOutfitColors[currentCategory.categoryId]
	local colorBox = e_colorBoxPanel:getChildById("colorBox" .. color)

	p_colorRadioGroup:selectWidget(colorBox)
end

function Outfit.copyOutfitColors(outfit)
	outfit.head = p_currentOutfitColors[1]
	outfit.body = p_currentOutfitColors[2]
	outfit.legs = p_currentOutfitColors[3]
	outfit.feet = p_currentOutfitColors[4]
end

function Outfit.changeOutfitPage(changeTo)
	local lastPage = math.floor((#p_currentOutfitList - 1) / p_outfitPanelCount)

	if changeTo == "first" then
		Outfit.loadPage(0, lastPage)
	elseif changeTo == "last" then
		local lastPage = math.floor((#p_currentOutfitList - 1) / p_outfitPanelCount)

		Outfit.loadPage(lastPage, lastPage)
	elseif changeTo == "prev" and p_currentPage > 0 then
		Outfit.loadPage(p_currentPage - 1, lastPage)
	elseif changeTo == "next" and lastPage > p_currentPage then
		Outfit.loadPage(p_currentPage + 1, lastPage)
	end
end

function Outfit.onOutfitChange(radioGroup, currentOutfitBox, previousOutfitBox)
	if currentOutfitBox then
		local group = p_groups[currentOutfitBox.groupId]
		local isGroup = currentOutfitBox.isGroup and group and #group.outfits > 1

		e_addonsContentPanel:setVisible(isGroup)
		e_currentOutfitPanel:setChanged(isGroup)

		p_currentSelectedType = currentOutfitBox.outfitInfo.outfit.type

		if isGroup then
			Outfit.setupAddonsVisualization(group.outfits)

			return
		end

		Outfit.resetTauntEvent()
		Outfit.setupOutfitChange(currentOutfitBox)
	end
end

function Outfit.onAddonChange(radioGroup, currentOutfitBox, previousOutfitBox)
	Outfit.resetTauntEvent()

	if currentOutfitBox then
		Outfit.setupOutfitChange(currentOutfitBox)
	end
end

function Outfit.setupOutfitChange(currentOutfitBox)
	local outfitInfo = currentOutfitBox.outfitInfo
	local hideFavoriteButton = outfitInfo.unlocked == false

	e_currentOutfit:setChanged(hideFavoriteButton)
	e_favoriteOutfitButton:setChanged(hideFavoriteButton)

	local outfit = currentOutfitBox:getChildById("outfit"):getOutfit()

	Outfit.refreshOutfit(outfitInfo, outfitInfo.name, outfit, outfitInfo.tauntInfo)
	e_confirmButton:setOn(outfitInfo.shopInfo and outfitInfo.unlocked == false)
	e_confirmButton:setEnabled(outfitInfo.unlocked ~= false or outfitInfo.shopInfo and outfitInfo.shopInfo.available)

	if not outfitInfo.unlocked and outfitInfo.shopInfo then
		if outfitInfo.shopInfo.available then
			e_avaibilityLabel:setText(tr("Available now in the Diamond Shop!"))
		else
			e_avaibilityLabel:setText(string.format(e_avaibilityLabel.baseText, p_currentItemType, outfitInfo.shopInfo.name))
		end
	else
		e_avaibilityLabel:clearText()
	end
end

function Outfit.setupAddonsVisualization(outfits)
	e_addonsPanel:destroyChildren()
	p_addonRadioGroup:removeWidgets()

	for _, outfitInfo in ipairs(outfits) do
		local widget = e_styler:createWidget("AddonSelectorWidget", e_addonsPanel)
		local outfit = table.copy(outfitInfo.outfit)

		Outfit.copyOutfitColors(outfit)
		widget:setTooltip(outfitInfo.name:ucnonspaces())
		widget:getChildById("outfit"):setOutfit(outfit)

		widget.outfitInfo = outfitInfo

		widget:setVisible(true)
		widget:setOn(outfitInfo.unlocked == false)

		local padlock = widget:rchild("locked")
		local available = outfitInfo.shopInfo and outfitInfo.shopInfo.available

		padlock:setTooltip(available and tr("Available now in the Diamond Shop!") or string.format(padlock.baseText, p_currentItemType))
		padlock:setChanged(available)

		padlock.shopName = nil

		if available then
			local name = outfitInfo.name

			if outfitInfo.shopInfo and outfitInfo.shopInfo.name then
				name = outfitInfo.shopInfo.name
			end

			padlock.shopName = name
		end

		p_addonRadioGroup:addWidget(widget)

		if outfitInfo.outfit.type == p_baseOutfit.type then
			p_addonRadioGroup:selectWidget(widget)
		end
	end

	if not p_addonRadioGroup:getSelectedWidget() then
		p_addonRadioGroup:selectFirstWidget()
	end
end

function Outfit.doExecuteOutfitTaunt(lookType, frames)
	g_eventDispatcher.cancel(p_tauntEvent)

	p_tauntEvent = nil

	local tauntFunc
	local outfit = e_currentOutfit:getOutfit()

	e_tauntButton:disable()

	local exactSize = e_currentOutfit:getExactSize()

	for i = 1, #frames do
		outfit.type = frames[i].lookType

		e_currentOutfit:setOutfit(outfit)

		exactSize = math.max(exactSize, e_currentOutfit:getExactSize())
	end

	outfit.type = lookType

	e_currentOutfit:setOutfit(outfit)
	e_currentOutfit:setExactSize(exactSize)

	local currentFrame = 0

	function tauntFunc()
		outfit = e_currentOutfit:getOutfit()
		currentFrame = currentFrame + 1

		if currentFrame > #frames then
			outfit.type = lookType

			e_currentOutfit:setOutfit(outfit)
			Outfit.resetTauntEvent()
		else
			outfit.type = frames[currentFrame].lookType

			e_currentOutfit:setOutfit(outfit)
			e_currentOutfit:setExactSize(exactSize)
			e_currentOutfit:uncheck()

			local during = frames[currentFrame].during

			if frames[currentFrame].finishRandomFrame then
				e_currentOutfit:check()

				during = 1000
			end

			p_tauntEvent = g_eventDispatcher.schedule(tauntFunc, frames[currentFrame].during)
		end
	end

	tauntFunc()
end

function Outfit.resetTauntEvent()
	e_tauntButton:setEnabled(true)

	if p_tauntEvent then
		g_eventDispatcher.cancel(p_tauntEvent)

		p_tauntEvent = nil
	end
end

function Outfit.changeDirection()
	local direction = e_currentOutfit:getDirection()
	local nextDirection = direction + 1

	if nextDirection > 3 then
		nextDirection = 0
	end

	e_currentOutfit:setDirection(nextDirection)
end

function Outfit.toggleWalk()
	if not e_currentOutfit.isWalking then
		e_currentOutfit:setForceAnimateWalkAlways(true, 400)

		e_currentOutfit.isWalking = true
	else
		e_currentOutfit:setForceAnimateWalkAlways(false, 400)

		e_currentOutfit.isWalking = false
	end
end

function Outfit.randomizeMainOutfitClothColors()
	for i = 1, #p_currentOutfitColors do
		local colorRandom = math.random(1, 132)

		p_currentOutfitColors[i] = colorRandom

		local categoryWidget = e_categoriesPanel:getChildByIndex(i)

		categoryWidget:setIconColor(getOufitColor(colorRandom))
	end

	for i, child in ipairs(e_categoriesPanel:getChildren()) do
		if child:isChecked() then
			local colorBox = e_colorBoxPanel:getChildByIndex(p_currentOutfitColors[i])

			p_colorRadioGroup:selectWidget(colorBox)
		end
	end
end

function Outfit.confirmButton(ignoreShop)
	if e_confirmButton:isOn() and not ignoreShop then
		if modules.game_shop and p_currentCategoryType then
			local name = e_currentOutfit.info.name

			if e_currentOutfit.info.shopInfo and e_currentOutfit.info.shopInfo.name then
				name = e_currentOutfit.info.shopInfo.name
			end

			modules.game_shop.openInItem(name, p_currentCategoryType)
		end
	else
		local outfit = e_currentOutfit:getOutfit()

		if not e_tauntButton:isEnabled() then
			outfit.type = e_tauntButton.lookType
		end

		g_game.changeOutfit(outfit)
	end

	g_game.sendExtended(e_opcode, "changeSkin", e_selectedSkinsByCategory)
	Outfit.onEscape()
end

function Outfit:toggleFavorites(showFavorites, isOpen)
	if showFavorites == nil and not isOpen then
		showFavorites = not self:isOn()
	end

	s_showFavorites = showFavorites

	self:setOn(showFavorites)

	if not isOpen or showFavorites then
		Outfit.updateOutfitList(true)
	end
end

function Outfit.loadFavorites()
	if not g_account then
		return
	end

	local list = g_settings.getTable("outfits-saved-" .. g_account:getSettingsHash())

	list = list or g_settings.getTable("outfits-saved")
	g_localPlayer.favoriteOutfitList = list or {}
end

function Outfit.updateOutfitList(forceFirstPage, loadPage)
	if s_showFavorites then
		p_currentOutfitList = p_validFavoriteOutfits
	else
		p_currentOutfitList = p_outfitList
	end

	local outfitsToShow = {}
	local searchText = e_searchWidget:getText():utf8lower()

	if searchText ~= "" then
		for _, outfit in ipairs(p_currentOutfitList) do
			local findText = outfit.search or outfit.name
			local searchCondition = string.find(findText:lower(), searchText, 1, true)

			if searchCondition then
				table.insert(outfitsToShow, outfit)
			end
		end

		p_currentOutfitList = outfitsToShow
	end

	local lastPage = math.floor((#p_currentOutfitList - 1) / p_outfitPanelCount)

	Outfit.loadPage(not forceFirstPage and loadPage or 0, lastPage)
end

function Outfit.favoriteOutfit()
	if e_currentOutfit.info.unlocked == false then
		return
	end

	local newInfo = table.copy(e_currentOutfit.info)
	local newOutfit = table.copy(e_currentOutfit.info.outfit)

	Outfit.copyOutfitColors(newOutfit)

	newInfo.outfit = newOutfit
	newInfo.groupId = nil

	for _, info in ipairs(g_localPlayer.favoriteOutfitList) do
		if newInfo.outfit.type == info.outfit.type and newInfo.outfit.head == info.outfit.head and newInfo.outfit.body == info.outfit.body and newInfo.outfit.legs == info.outfit.legs and newInfo.outfit.feet == info.outfit.feet then
			return
		end
	end

	table.insert(g_localPlayer.favoriteOutfitList, newInfo)

	newInfo.index = #g_localPlayer.favoriteOutfitList

	table.insert(p_validFavoriteOutfits, newInfo)
	Outfit.saveFavorites()
	Outfit.updateOutfitList(false, p_currentPage)
end

function Outfit.removeFavorite(widget)
	if not widget then
		return
	end

	local function yesFunc()
		local previousLastPage = math.ceil(#p_currentOutfitList / p_outfitPanelCount)

		table.remove(g_localPlayer.favoriteOutfitList, widget.originalIndex)
		Outfit.saveFavorites()
		Outfit.updateValidFavoriteOutfits()

		local lastPage = math.ceil(#p_validFavoriteOutfits / p_outfitPanelCount)

		if lastPage < previousLastPage then
			Outfit.updateOutfitList(false, p_currentPage - 1)
		else
			Outfit.updateOutfitList(false, p_currentPage)
		end
	end

	local msgBox = UIMessageBox.displayYesNoBox("MessageBox", "xf128", tr("Are you sure you want to remove this outfit?"), yesFunc)

	msgBox:setDestroyOnLoseFocus(true)
end

function Outfit.updateValidFavoriteOutfits()
	p_validFavoriteOutfits = {}

	local ignoreOutfitsType = {}

	for outfitIndex, outfitInfo in ipairs(p_outfitList) do
		Outfit.addOutfitToFavoriteList(outfitInfo.outfit.type, outfitInfo.unlocked)

		ignoreOutfitsType[outfitInfo.outfit.type] = true
	end

	for _, config in pairs(p_groups) do
		if config.outfits then
			for _, outfit in ipairs(config.outfits) do
				if not ignoreOutfitsType[outfit.outfit.type] then
					Outfit.addOutfitToFavoriteList(outfit.outfit.type, outfit.unlocked)
				end
			end
		end
	end
end

function Outfit.addOutfitToFavoriteList(outfitType, unlocked)
	if unlocked == false then
		return
	end

	for index, list in ipairs(g_localPlayer.favoriteOutfitList) do
		if list.outfit.type == outfitType then
			local newList = table.copy(list)

			newList.index = index

			table.insert(p_validFavoriteOutfits, newList)
		end
	end
end

function Outfit.saveFavorites()
	g_settings.set("outfits-saved-" .. g_account:getSettingsHash(), g_localPlayer.favoriteOutfitList)
end

function Outfit.copyOutfitTable()
	local outfit = e_currentOutfit:getOutfit()
	local outfitColors = string.format("{ lookType = %d, lookHead = %d, lookBody = %d, lookLegs = %d, lookFeet = %d }", outfit.type, outfit.head, outfit.body, outfit.legs, outfit.feet)

	g_window.setClipboardText(outfitColors)
end

function Outfit.onSearchTextChange()
	Outfit.updateOutfitList(true)
end

function Outfit:buyButton()
	if not self.shopName or not modules.game_shop or not p_currentCategoryType then
		return
	end

	modules.game_shop.openInItem(self.shopName, p_currentCategoryType)
	Outfit.onEscape()
end
