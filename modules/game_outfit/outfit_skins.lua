-- chunkname: @/assets/modules/game_outfit/outfit_skins.klua

Skins = {}

local p_skins = {}
local p_currentCategory, p_skinPanelCount, p_currentPage, p_currentSkinsList

e_selectedSkinsByCategory = {}

function Skins.init()
	p_skinsCategoryRadioGroup = UIRadioGroup.create()
	p_skinPanelCount = e_skinSelectPanel:getChildCount()
	p_skinsSelectRadioGroup = UIRadioGroup.create()

	for _, child in ipairs(e_skinSelectPanel:getChildren()) do
		p_skinsSelectRadioGroup:addWidget(child)
	end

	e_guarder:connect(p_skinsCategoryRadioGroup, "onSelectionChange", Skins.onCategoryChange)
	e_guarder:connect(p_skinsSelectRadioGroup, "onSelectionChange", Skins.onSkinChange)
end

function Skins.requestSkins()
	Skins.toggleLoading(true)
	g_game.sendExtended(e_opcode, "skins")
end

function Skins.toggleLoading(loading)
	e_loadingImage:setVisible(loading)
	e_mainSkinsPanel:setVisible(not loading)
end

function Skins.organizeSkins(categories)
	p_skins = {}

	for _, category in ipairs(categories) do
		local skins = {}

		for i, skin in ipairs(category.skins) do
			table.insert(skins, {
				skin = skin,
				index = i
			})
		end

		table.sort(skins, function(a, b)
			local aSkin = a.skin
			local bSkin = b.skin

			if aSkin.unlocked ~= bSkin.unlocked then
				return aSkin.unlocked
			else
				return a.index < b.index
			end
		end)

		for i, skinConfig in ipairs(skins) do
			category.skins[i] = skinConfig.skin
		end

		p_skins[category.categoryId] = category.skins
	end
end

function Skins.parseSkinsList(params)
	local categories = params.categories

	Skins.organizeSkins(categories)
	p_skinsCategoryRadioGroup:removeWidgets()
	e_skinCategoryPanel:destroyChildren()

	for _, categoryConfig in ipairs(categories) do
		local child = e_styler:createWidget("SkinCategorySelector", e_skinCategoryPanel)
		local skins = categoryConfig.skins
		local skinConfig = Skins.findDefaultSkinCategory(skins)
		local outfit = skinConfig.outfit

		if not outfit.head then
			Outfit.copyOutfitColors(outfit)
		end

		child:getChildById("outfit"):setOutfit(outfit)
		child:setOn(not skinConfig.unlocked)

		child.description = categoryConfig.description

		child:getChildById("categoryLabel"):setText(categoryConfig.name)

		child.category = categoryConfig.categoryId

		p_skinsCategoryRadioGroup:addWidget(child)
	end

	p_skinsCategoryRadioGroup:selectWidget(p_skinsCategoryRadioGroup:getFirstWidget())
	Skins.toggleLoading(false)
end

function Skins.findDefaultSkinCategory(skins)
	local selectedSkin = skins[1]

	for _, skin in ipairs(skins) do
		if skin.equipped then
			return skin
		end
	end

	return selectedSkin
end

function Skins.onCategoryChange(radioGroup, currentCategoryBox, previousCategoryBox)
	if not currentCategoryBox then
		return
	end

	p_currentCategory = currentCategoryBox.category

	local skinsCategory = p_skins[p_currentCategory]

	if not skinsCategory then
		return
	end

	p_currentSkinsList = skinsCategory

	e_skinDescriptionLabel:clearText()
	e_skinDescriptionLabel:setHeight(1)
	e_skinDescriptionLabel:setHTML(currentCategoryBox.description or tr("<center>No description.</center>"))

	local selectedCategorySkin = e_selectedSkinsByCategory[p_currentCategory]
	local selectIndex = 1

	for i, skin in ipairs(skinsCategory) do
		if selectedCategorySkin and selectedCategorySkin == skin.id then
			selectIndex = i

			break
		end

		if skin.equipped then
			selectIndex = i

			break
		end
	end

	local outfitPage = math.floor((selectIndex - 1) / p_skinPanelCount)

	Skins.updateSkinsList(false, outfitPage)
end

function Skins.updateSkinsList(forceFirstPage, loadPage)
	local lastPage = math.floor((#p_currentSkinsList - 1) / p_skinPanelCount)

	Skins.loadPage(not forceFirstPage and loadPage or 0, lastPage)
end

function Skins.loadPage(pageNumber, totalPages)
	Skins.refreshPageButtons(pageNumber, totalPages)
	p_skinsSelectRadioGroup:selectWidget()

	local childToSelect
	local selectedSkinId = e_selectedSkinsByCategory[p_currentCategory]
	local startSkinIndex = p_skinPanelCount * pageNumber

	for i, child in ipairs(e_skinSelectPanel:getChildren()) do
		local outfitIndex = startSkinIndex + i
		local skinInfo = p_currentSkinsList[outfitIndex]

		child:getChildById("outfit"):setVisible(skinInfo)
		child:getChildById("noSkinIcon"):setVisible(not skinInfo)
		child:setOn(skinInfo)
		child:setEnabled(skinInfo)

		child.skinId = skinInfo and skinInfo.id
		child.skinInfo = skinInfo

		if skinInfo then
			local outfit = table.copy(skinInfo.outfit)

			if not outfit.head then
				Outfit.copyOutfitColors(outfit)
			end

			child:getChildById("outfit"):setOutfit(outfit)
			child:setOn(not skinInfo.unlocked)
			child:setChanged(skinInfo.hasSkin)

			local tooltip = skinInfo.name:ucnonspaces()

			if skinInfo.unlocked then
				if selectedSkinId and selectedSkinId == skinInfo.id then
					childToSelect = child
				end

				if not childToSelect and skinInfo.equipped then
					childToSelect = child
				end
			else
				if skinInfo.hasSkin then
					tooltip = string.format("%s\n%s", tooltip, tr("You have this skin, but it is locked."))
				end

				if skinInfo.requirementsMessage then
					tooltip = string.format("%s\n%s", tooltip, skinInfo.requirementsMessage)
				end
			end

			child:setTooltip(tooltip)
		end
	end

	if childToSelect then
		p_skinsSelectRadioGroup:selectWidget(childToSelect)
	elseif pageNumber == 0 then
		local firstWidget = e_skinSelectPanel:getFirstChild()

		if firstWidget.skinInfo.unlocked then
			p_skinsSelectRadioGroup:selectWidget(firstWidget)
		end
	end
end

function Skins.refreshPageButtons(pageNumber, totalPages)
	local pageWidget = e_skinPageNavPanel:rchild("page")

	pageWidget:setText(string.format(pageWidget.baseText, pageNumber + 1, totalPages + 1))
	pageWidget:getSiblingWidget("firstPage"):setEnabled(pageNumber > 0)
	pageWidget:getSiblingWidget("prevPage"):setEnabled(pageNumber > 0)
	pageWidget:getSiblingWidget("nextPage"):setEnabled(totalPages > 0 and pageNumber < totalPages)
	pageWidget:getSiblingWidget("lastPage"):setEnabled(totalPages > 0 and pageNumber < totalPages)

	p_currentPage = pageNumber
end

function Skins.changeSkinsPage(changeTo)
	local lastPage = math.floor((#p_currentSkinsList - 1) / p_skinPanelCount)

	if changeTo == "first" then
		Skins.loadPage(0, lastPage)
	elseif changeTo == "last" then
		local lastPage = math.floor((#p_currentSkinsList - 1) / p_skinPanelCount)

		Skins.loadPage(lastPage, lastPage)
	elseif changeTo == "prev" and p_currentPage > 0 then
		Skins.loadPage(p_currentPage - 1, lastPage)
	elseif changeTo == "next" and lastPage > p_currentPage then
		Skins.loadPage(p_currentPage + 1, lastPage)
	end
end

function Skins.onSkinChange(radioGroup, currentCategoryBox, previousCategoryBox)
	if not currentCategoryBox then
		return
	end

	if not currentCategoryBox.skinInfo.unlocked then
		currentCategoryBox:uncheck()

		if previousCategoryBox then
			previousCategoryBox:check()
		end

		return
	end

	e_selectedSkinsByCategory[p_currentCategory] = currentCategoryBox.skinId
end
