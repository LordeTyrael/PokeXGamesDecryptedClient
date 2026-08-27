-- chunkname: @/assets/modules/game_customization/customization.klua

local p_currentCapsule, p_currentBall, p_colorRadioGroup, p_categoryRadioGroup, p_addonsColorRadioGroup, p_addonsCategoryRadioGroup
local p_opcode = AdditionalExtendedIds.Customization
local p_currentAuraPage = 0
local p_currentCapsulePage = 0
local p_currentColorPage = 0
local p_currentAddonsPage = 0
local p_lastAuraPage, p_lastCapsulePage, p_lastColorPage, p_lastAddonsPage, p_currentPokeballId
local p_currentAuraId = 0
local p_currentAuraIndex = 1
local p_currentEffectId = 0
local p_currentCapsuleIndex = 1
local p_currentColor = 0
local p_currentColorIndex = 1
local p_currentOutfitIndex = 1
local p_currentCustomParticleColors = {}
local p_colors = {}
local p_capsules = {}
local p_effectAuras = {}
local p_particleAuras = {}
local p_addons = {}
local p_validFavoriteOutfits = {}
local p_hasUnlockedParticles = false
local p_hasUnlockedPokeballBoostAuras = false
local p_showFavoriteOutfits = false
local p_currentHideMegaEvolutionEffect = false
local p_changeNameCost = 0
local particleEffectByName = {
	["nova3-effect"] = "nova-effect",
	["nova2-effect"] = "nova-effect",
	["premier-effect"] = "aura-effect",
	["heart2-effect"] = "heart-effect"
}

function init()
	e_styler = g_styler:fork("customization"):import("auras"):import("capsules"):import("colors"):import("addons")
	e_customizationWindow = e_styler:createWidget("CustomizationWindow", g_gameRootPanel)
	e_guarder = guarder.new(e_customizationWindow)
	e_aurasPanel = e_tabContent:rchild(AURAS_TAB_BAR_NAME)
	e_particlesContentPanel = e_aurasPanel:rchild("particlePanel")
	e_particleComboBox = e_aurasPanel:rchild("particleAuraName")
	e_customPremierPanel = e_aurasPanel:rchild("premierUpgradePanel")

	_setupPremierColors()

	for i = 1, AURAS_PER_PAGE do
		e_styler:createWidget("AuraEffect", e_aurasPanel:rchild("effectAurasPanel"), "auraEffect" .. i)
	end

	e_capsulesPanel = e_tabContent:rchild(CAPSULES_TAB_BAR_NAME)
	e_capsulesContentPanel = e_capsulesPanel:rchild("ballPanel")

	for i = 1, CAPSULES_PER_PAGE do
		e_styler:createWidget("CapsuleWidget", e_capsulesContentPanel:rchild("capsuleBallPanel"), "capsuleEffect" .. i)
	end

	e_colorsPanel = e_tabContent:rchild(COLORS_TAB_BAR_NAME)
	e_colorsContentPanel = e_colorsPanel:rchild("ballsColorPanel")

	for i = 1, COLORS_PER_PAGE do
		e_styler:createWidget("ColorsWidget", e_colorsContentPanel:rchild("colorsBallPanel"), "colorWidget" .. i)
	end

	e_addonsPanel = e_tabContent:rchild(ADDONS_TAB_BAR_NAME)
	e_addonsContentPanel = e_addonsPanel:rchild("addonPanel")

	for i = 1, ADDONS_PER_PAGE do
		e_styler:createWidget("AddonWidget", e_addonsContentPanel:rchild("addonsPanel"), "addonWidget" .. i)
	end

	p_addonsColorRadioGroup = UIRadioGroup.create()
	p_addonsCategoryRadioGroup = UIRadioGroup.create()

	e_copyButton:setVisible(gameutil.isDevServer())
	e_guarder:acquireMany(p_addonsColorRadioGroup, p_addonsCategoryRadioGroup)

	for line = 0, 6 do
		for column = 0, 18 do
			local colorBox = e_styler:createWidget("SelectorColorBox", e_addonsColorBoxPanel)
			local outfitColor = getOufitColor(line * 19 + column)

			colorBox:setBackgroundColor(outfitColor)
			colorBox:setId("colorBox" .. line * 19 + column)

			colorBox.colorId = line * 19 + column

			p_addonsColorRadioGroup:addWidget(colorBox)
		end
	end

	e_guarder:connect(p_addonsColorRadioGroup, "onSelectionChange", onAddonsColorChange)

	for _, child in ipairs(e_addonsColorCategoryPanel:getChildren()) do
		p_addonsCategoryRadioGroup:addWidget(child)
	end

	e_guarder:connect(p_addonsCategoryRadioGroup, "onSelectionChange", onAddonsCategoryChange)
	e_guarder:connect(e_tabBar, "onChildFocusChange", function(self, focusedChild)
		if not focusedChild then
			return
		end

		e_favoriteButton:setVisible(focusedChild:getId() == ADDONS_TAB_BAR_NAME)
	end)
	e_guarder:connect(g_game, "onGameEnd", close)
	g_game.handleExtended(p_opcode, onOpcode)
end

function terminate()
	g_game.unhandleExtended(p_opcode, onOpcode)
	e_guarder:destroy()
end

function close()
	e_customizationWindow:hide()

	if g_game.isOnline() then
		g_game.sendExtended(p_opcode, {
			action = "close"
		})
	end
end

function requestWindow()
	g_game.sendExtended(p_opcode, {
		action = "request"
	})
end

function _setupPremierColors()
	p_colorRadioGroup = UIRadioGroup.create()

	e_guarder:connect(p_colorRadioGroup, "onSelectionChange", _onColorChange)

	p_categoryRadioGroup = UIRadioGroup.create()

	e_guarder:acquireMany(p_colorRadioGroup, p_categoryRadioGroup)

	for line = 0, 6 do
		for column = 0, 18 do
			local colorBox = e_styler:createWidget("SelectorColorBox", e_colorBoxPanel)
			local outfitColor = getOufitColor(line * 19 + column)

			colorBox:setBackgroundColor(outfitColor)
			colorBox:setId("colorBox" .. line * 19 + column)

			colorBox.colorId = line * 19 + column

			p_colorRadioGroup:addWidget(colorBox)
		end
	end

	for _, child in ipairs(e_colorCategoryPanel:getChildren()) do
		p_categoryRadioGroup:addWidget(child)
	end

	e_guarder:connect(p_categoryRadioGroup, "onSelectionChange", _onCategoryColorChange)
end

function _onColorChange(radioGroup, currentColorBox, previousColorBox)
	if not currentColorBox then
		return
	end

	local categoryWidget = p_categoryRadioGroup:getSelectedWidget()

	p_currentCustomParticleColors[categoryWidget.categoryId] = currentColorBox.colorId

	local color = getOufitColor(currentColorBox.colorId)

	categoryWidget:setIconColor(color)
	onChangeParticleAura()
end

function _onCategoryColorChange(radioGroup, currentCategory, previousCategory)
	if not currentCategory then
		return
	end

	local color = p_currentCustomParticleColors[currentCategory.categoryId]

	if color then
		local colorBox = e_colorBoxPanel:getChildById("colorBox" .. color)

		p_colorRadioGroup:selectWidget(colorBox)
	end
end

function onOpcode(params)
	local action = params.action

	if action == "show-addons" then
		local pokemon = g_map.getCreatureById(g_localSummonId)

		if not pokemon then
			return
		end

		local pokemonName = pokemon:getName()

		e_creatureName:setFocusable(false)
		e_creatureName:setText(pokemonName)

		e_creatureName.pokemonName = pokemonName

		updateRenameWidgets(false)
		e_showFavoritesButton:uncheck()

		p_showFavoriteOutfits = false
		p_addons = params.addons

		e_creatureBox:setOutfit(params.outfit)
		e_creatureBox:setDirection(2)
		e_creatureBox:getCreature():setForceAnimateWalkAlways(false, 400)
		_refreshCategoryOutfitsColors()

		if params.tryOn then
			e_tabBar:focusChild(e_tabBar:rchild(ADDONS_TAB_BAR_NAME))
		end

		_populateAddons()
		e_customizationWindow:raiseActivate()
	elseif action == "show-capsules" then
		p_currentCapsule = params.currentCapsuleItemId
		p_currentPokeballId = params.pokeballId
		p_changeNameCost = params.cost

		_populateCapsules(params.ballEffect, params.capsules)
	elseif action == "show-auras" then
		p_hasUnlockedParticles = params.hasUnlockedParticles
		p_hasUnlockedPokeballBoostAuras = params.hasBoostRequirement
		p_currentAuraId = params.currentAuraId
		p_currentEffectId = params.currentEffectId

		_populateParticleAuras(params.particleAuras, params.currentAuraId)
		_populateEffectAuras(params.effectAuras)

		if params.currentCustomizationColors then
			p_currentCustomParticleColors = params.currentCustomizationColors

			for child in ivalues(e_colorCategoryPanel:getChildren()) do
				p_categoryRadioGroup:selectWidget(child)
			end
		end

		e_particlesContentPanel:setEnabled(p_hasUnlockedParticles)

		if p_currentAuraId > 0 then
			e_particlesContentPanel:focus()
		elseif p_currentEffectId > 0 then
			e_aurasPanel:rchild("effectAurasPanel"):focus()
		end
	elseif action == "show-helds" then
		_populateHelds(params.helds, params.device, params.currentDeviceMode)
	elseif action == "show-colors" then
		p_colors = params.colors
		p_currentColor = params.currentColor

		_populateColors()
	elseif action == "update-name" then
		_updateCreatureName(params.name, params.pokeballId)

		p_changeNameCost = params.cost
	elseif action == "mega-evolution-effect" then
		p_currentHideMegaEvolutionEffect = params.hide

		_setMegaEvolutionEffect(params.isMegaEvolved, params.hide)
	end

	p_categoryRadioGroup:selectWidget(p_categoryRadioGroup:getFirstWidget())
end

function _populateAddons()
	table.bubblesort(p_addons, function(a, b)
		return b.unlocked ~= false and a.unlocked == false
	end)

	p_validFavoriteOutfits = {}
	p_currentOutfitIndex = 1

	local unlockedCount = 0
	local creatureOutfitLookType = _getCreatureOutfit().type

	for i, addonConfig in ipairs(p_addons) do
		local lookType = addonConfig.outfit.type

		if lookType == creatureOutfitLookType then
			p_currentOutfitIndex = i
		end

		for _, favoriteOutfit in ipairs(g_localPlayer.favoriteOutfitList) do
			local outfit = favoriteOutfit.outfit

			if outfit.type == lookType then
				local tempOutfit = table.copy(addonConfig)

				tempOutfit.outfit = outfit

				table.insert(p_validFavoriteOutfits, tempOutfit)
			end
		end

		if addonConfig.unlocked then
			unlockedCount = unlockedCount + 1
		end
	end

	_setupAddonsProgressBar(unlockedCount)
	e_showFavoritesButton:setEnabled(not table.empty(p_validFavoriteOutfits))

	local page = math.floor((p_currentOutfitIndex - 1) / ADDONS_PER_PAGE + 1)

	_updatePages(page, math.ceil(table.size(p_addons) / ADDONS_PER_PAGE), ADDONS_IDENTIFIER)
	_populateCustomizations(page, ADDONS_TAB_BAR_NAME)
end

function _populateColors()
	table.sort(p_colors, function(a, b)
		if a.hasColor ~= b.hasColor then
			return a.hasColor and not b.hasColor
		else
			return a.index < b.index
		end
	end)

	local currentColorIndex = 1

	for i, colorConfig in ipairs(p_colors) do
		if colorConfig.itemId == p_currentColor then
			currentColorIndex = i

			break
		end
	end

	local page = math.floor((currentColorIndex - 1) / COLORS_PER_PAGE + 1)

	p_currentColorIndex = currentColorIndex

	_updatePages(page, math.ceil(table.size(p_colors) / COLORS_PER_PAGE), COLORS_IDENTIFIER)
	_populateCustomizations(page, COLORS_TAB_BAR_NAME)
end

function _populateCapsules(ballEffect, capsules)
	p_capsules = capsules
	p_currentBall = ballEffect

	table.sort(p_capsules, function(a, b)
		if a.hasCapsule ~= b.hasCapsule then
			return a.hasCapsule and not b.hasCapsule
		else
			return a.index < b.index
		end
	end)

	local currentCapsuleIndex = 1

	for i, capsuleConfig in ipairs(p_capsules) do
		if capsuleConfig.itemId == p_currentCapsule then
			currentCapsuleIndex = i

			break
		end
	end

	local page = math.floor((currentCapsuleIndex - 1) / CAPSULES_PER_PAGE + 1)

	p_currentCapsuleIndex = currentCapsuleIndex

	_updatePages(page, math.ceil(table.size(p_capsules) / CAPSULES_PER_PAGE), CAPSULES_IDENTIFIER)
	_populateCustomizations(page, CAPSULES_TAB_BAR_NAME)
end

function _populateParticleAuras(particleAuras, currentAuraId)
	e_particleComboBox:clearOptions()

	local toSelectIndex = 1

	for i, auraConfig in ipairs(particleAuras) do
		e_particleComboBox:addOption(auraConfig.name, i)

		if particleEffectByName[auraConfig.effect] then
			auraConfig.effect = particleEffectByName[auraConfig.effect]
		end

		for colInfo in values(auraConfig.colors) do
			if colInfo.colorId then
				local outfitColor = getOufitColor(colInfo.colorId)

				colInfo.color = colortostring(outfitColor)
				colInfo.colorId = nil
			else
				if colInfo.t > 0.3 then
					colInfo.t = math.clamp(colInfo.t - 0.4, 0.3, 1)
				end

				if colInfo.t == 1 then
					local color = stringtocolor(colInfo.color)

					color.a = 0
					colInfo.color = colortostring(color)
				end
			end
		end

		if auraConfig.itemId == currentAuraId then
			toSelectIndex = i
		end
	end

	e_particleLocked:setVisible(not p_hasUnlockedParticles)

	p_particleAuras = particleAuras

	local selectedAura = particleAuras[toSelectIndex]

	e_customPremierPanel:setVisible(selectedAura.enableCustomization)
	e_particleComboBox:setCurrentOptionByData(toSelectIndex)
	onChangeParticleAura()
end

function _populateEffectAuras(effectAuras)
	p_effectAuras = effectAuras

	table.sort(p_effectAuras, function(a, b)
		if a.hasAura ~= b.hasAura then
			return a.hasAura and not b.hasAura
		else
			return a.itemId < b.itemId
		end
	end)

	local currentIndexEffect = 1

	if p_currentEffectId > 0 then
		for i, auraConfig in ipairs(p_effectAuras) do
			if auraConfig.effectId == p_currentEffectId then
				currentIndexEffect = i

				break
			end
		end
	end

	local page = math.floor((currentIndexEffect - 1) / AURAS_PER_PAGE + 1)

	p_currentAuraIndex = currentIndexEffect

	_updatePages(page, math.ceil(table.size(p_effectAuras) / AURAS_PER_PAGE), AURAS_IDENTIFIER)
	_populateCustomizations(page, AURAS_TAB_BAR_NAME)
end

function _populateCustomizations(page, tabId)
	if tabId == AURAS_TAB_BAR_NAME then
		local first = page > 1 and (page - 1) * AURAS_PER_PAGE or 0

		for i = 1, AURAS_PER_PAGE do
			_setupEffectAurasWidget(first, i)
		end
	elseif tabId == CAPSULES_TAB_BAR_NAME then
		local first = page > 1 and (page - 1) * CAPSULES_PER_PAGE or 0

		for i = 1, CAPSULES_PER_PAGE do
			_setupCapsuleWidget(first, i)
		end
	elseif tabId == COLORS_TAB_BAR_NAME then
		local first = page > 1 and (page - 1) * COLORS_PER_PAGE or 0

		for i = 1, COLORS_PER_PAGE do
			_setupColorWidget(first, i)
		end
	elseif tabId == ADDONS_TAB_BAR_NAME then
		local first = page > 1 and (page - 1) * ADDONS_PER_PAGE or 0

		for i = 1, ADDONS_PER_PAGE do
			_setupAddonWidget(first, i)
		end
	end
end

function _populateHelds(helds, device, currentDeviceMode)
	local heldXButton = e_creatureInfo:rchild("heldXButton")
	local heldYButton = e_creatureInfo:rchild("heldYButton")
	local inactiveHeldXButton = e_creatureInfo:rchild("inactiveHeldXButton")
	local inactiveHeldYButton = e_creatureInfo:rchild("inactiveHeldYButton")

	for slot, heldsConfig in ipairs(helds) do
		local heldPanel = slot == 1 and e_heldXPanel or e_heldYPanel
		local heldWidget = slot == 1 and heldXButton or heldYButton
		local inactiveHeldWidget = slot == 1 and inactiveHeldXButton or inactiveHeldYButton
		local heldStateStr, inactiveHeldStateStr
		local heldItemEmptyState = false
		local inactiveHeldItemEmptyState = false
		local inactiveHeldItemLockedState = false

		heldWidget:setFocusable(true)

		if heldsConfig.active then
			heldWidget:focus()
			heldWidget:rchild("heldItem"):setItemId(heldsConfig.active)
		else
			heldWidget:unfocus()

			heldItemEmptyState = true
			heldStateStr = tr("empty")
		end

		if heldsConfig.inactive then
			if heldsConfig.inactive == -1 then
				inactiveHeldItemEmptyState = true
				inactiveHeldStateStr = tr("empty")
			else
				inactiveHeldWidget:rchild("heldItem"):setItemId(heldsConfig.inactive)
			end
		else
			inactiveHeldItemLockedState = true
			inactiveHeldStateStr = tr("locked")
		end

		heldWidget:setTooltip(heldWidget.baseText .. (heldStateStr and string.format(" (%s)", heldStateStr) or ""))
		inactiveHeldWidget:setTooltip(inactiveHeldWidget.baseText .. (inactiveHeldStateStr and string.format(" (%s)", inactiveHeldStateStr) or ""))
		heldWidget:setCustomState("empty", heldItemEmptyState)
		heldWidget:setCustomState("locked", false)
		inactiveHeldWidget:setCustomState("empty", inactiveHeldItemEmptyState)
		inactiveHeldWidget:setCustomState("locked", inactiveHeldItemLockedState)
	end

	local devicesLabel = e_creatureInfo:rchild("devicesLabel")
	local devicesPanel = e_creatureInfo:rchild("devicesPanel")

	devicesLabel:setVisible(device)
	devicesPanel:setVisible(device)
	devicesPanel:destroyChildren()

	if device and not table.empty(device) then
		table.sort(device, function(a, b)
			return a.index < b.index
		end)

		for _, deviceConfig in ipairs(device) do
			local deviceWidget = e_styler:createWidget("DeviceHeldButton", devicesPanel)
			local deviceHeld = deviceWidget:rchild("heldItem")
			local deviceIcon = deviceWidget:rchild("deviceIcon")

			if deviceConfig.mode == currentDeviceMode then
				deviceWidget:check()
			end

			deviceHeld:setItemId(deviceConfig.itemId)
			deviceIcon:setItemId(deviceConfig.deviceItemId)
			deviceWidget:setTooltip(tr("%s Mode", deviceConfig.translatedModeName))
		end

		e_styler:createWidget("RemoveDeviceButton", devicesPanel)
	end
end

function _setupEffectAurasWidget(startIndex, widgetIndex, indexToFocus)
	local index = startIndex + widgetIndex
	local auraConfig = p_effectAuras[index]
	local widget = e_aurasPanel:rchild("effectAurasPanel"):child("auraEffect" .. widgetIndex)

	if not widget then
		return
	end

	local isCleanAura = auraConfig and auraConfig.itemId == 0

	widget:setVisible(auraConfig)
	widget:unfocus()
	widget:setCustomState("clean", isCleanAura)

	local lockedWidget = widget:child("locked")

	if auraConfig then
		widget:child("auraEffect"):setEffectId(isCleanAura and 0 or auraConfig.effectId + 1)
		widget:child("auraEffect"):getEffect():pauseAnimation()

		widget.effectId = auraConfig.effectId + 1
		widget.itemId = auraConfig.itemId
		widget.index = index

		local hasAura = auraConfig.hasAura
		local tooltipText

		if isCleanAura then
			tooltipText = tr("Disable aura")
		elseif hasAura then
			tooltipText = auraConfig.name
		elseif auraConfig.auraType == "Lightning Aura" then
			tooltipText = string.format(lockedWidget.baseLightningAuraText, auraConfig.name)
		else
			tooltipText = string.format(lockedWidget.baseText, auraConfig.name)
		end

		widget:setOn(not hasAura)
		lockedWidget:setVisible(not hasAura)
		widget:setTooltip(tooltipText)
	else
		lockedWidget:setVisible(false)
		widget:uncheck()
	end

	if p_currentEffectId > 0 and index == p_currentAuraIndex then
		widget:focus()
	end
end

function _setupCapsuleWidget(startIndex, widgetIndex, indexToFocus)
	local index = startIndex + widgetIndex
	local capsule = p_capsules[index]
	local widget = e_capsulesContentPanel:rchild("capsuleBallPanel"):child("capsuleEffect" .. widgetIndex)

	if not widget then
		return
	end

	widget:setVisible(capsule)
	widget:unfocus()

	local lockedWidget = widget:child("locked")

	if capsule then
		widget.capsuleId = capsule.itemId
		widget.capsuleEffect = capsule.effect
		widget.index = index

		widget:setTooltip(capsule.name)
		widget:child("capsuleEffect"):setEffectId(capsule.effect)
		widget:child("pokeballEffect"):setEffectId(p_currentBall)

		local tooltipText
		local hasCapsule = capsule.hasCapsule

		if hasCapsule then
			tooltipText = capsule.name
		elseif capsule.unlockMessage then
			tooltipText = capsule.unlockMessage
		elseif capsule.colorMessage then
			tooltipText = string.format(lockedWidget.baseColorText, capsule.colorMessage)
		else
			tooltipText = string.format(lockedWidget.baseText, capsule.name)
		end

		lockedWidget:setVisible(not hasCapsule)
		widget:setOn(not hasCapsule)
		widget:setTooltip(tooltipText)
	else
		lockedWidget:setVisible(false)
		widget:uncheck()
	end

	if index == p_currentCapsuleIndex then
		widget:focus()
	end
end

function _setupColorWidget(startIndex, widgetIndex)
	local index = startIndex + widgetIndex
	local color = p_colors[index]
	local widget = e_colorsContentPanel:rchild("colorsBallPanel"):rchild("colorWidget" .. widgetIndex)

	if not widget then
		return
	end

	widget:setVisible(color)
	widget:unfocus()

	local lockedWidget = widget:rchild("locked")

	if color then
		local hasColor = color.hasColor
		local name = color.name:ucnonspaces()

		widget.index = index

		widget:rchild("ballWidget"):setItemId(color.itemId)
		widget:setOn(not hasColor)
		widget:setTooltip(hasColor and name or string.format(lockedWidget.baseText, name))
		lockedWidget:setVisible(not hasColor)
	else
		lockedWidget:setVisible(false)
		widget:uncheck()
	end

	if p_currentColor > 0 and index == p_currentColorIndex then
		widget:focus()
	end
end

function _setupAddonWidget(startIndex, widgetIndex)
	local index = startIndex + widgetIndex
	local addon

	if p_showFavoriteOutfits then
		addon = p_validFavoriteOutfits[index]
	else
		addon = p_addons[index]
	end

	local widget = e_addonsContentPanel:rchild("addonsPanel"):rchild("addonWidget" .. widgetIndex)

	if not widget then
		return
	end

	widget:setVisible(addon)
	widget:unfocus()

	if addon then
		local lockedWidget = widget:rchild("locked")
		local buyWidget = widget:rchild("buyButton")
		local hasAddon = addon.unlocked or addon.name == "default"
		local name = addon.name:ucnonspaces()

		widget.index = index

		if p_showFavoriteOutfits then
			widget:rchild("outfit"):setOutfit(addon.outfit)
		else
			local tempOutfit = _getCreatureOutfit()

			tempOutfit.type = addon.outfit.type

			widget:rchild("outfit"):setOutfit(tempOutfit)
		end

		widget:setOn(not hasAddon)
		lockedWidget:setVisible(not hasAddon and not addon.shopInfo)
		buyWidget:setVisible(not hasAddon and addon.shopInfo)
		buyWidget:unchange()

		if not hasAddon and addon.shopInfo then
			if addon.shopInfo.available then
				buyWidget:setTooltip(tr("Available now in the Diamond Shop!"))
			else
				buyWidget:setTooltip(string.format(buyWidget.baseText, addon.shopInfo.name))
				buyWidget:change()
			end
		end

		widget:setTooltip(hasAddon and name or string.format(lockedWidget.baseText, name))
	else
		widget:uncheck()
	end

	if index == p_currentOutfitIndex and not p_showFavoriteOutfits then
		widget:focus()
	end
end

function _onChangeAddonFocus(self, focusedChild, oldFocusedChild)
	if oldFocusedChild then
		oldFocusedChild:uncheck()
	end

	if not focusedChild then
		return
	end

	if focusedChild.index then
		local index = focusedChild.index
		local tempOutfit = _getCreatureOutfit()

		p_currentOutfitIndex = index

		if p_showFavoriteOutfits then
			tempOutfit = p_validFavoriteOutfits[index].outfit

			e_creatureBox:setOutfit(tempOutfit, true)
			_refreshCategoryOutfitsColors()
		else
			tempOutfit.type = p_addons[index].outfit.type

			e_creatureBox:setOutfit(tempOutfit, true)
		end

		e_favoriteButton:setChecked(p_showFavoriteOutfits)
	end

	focusedChild:check()
end

function _onChangeColorFocus(self, focusedChild, oldFocusedChild)
	if oldFocusedChild then
		oldFocusedChild:uncheck()
	end

	if not focusedChild then
		setupUnlockColorPanel(true)

		return
	end

	if focusedChild.index then
		p_currentColorIndex = focusedChild.index
		p_currentBall = p_colors[focusedChild.index].ballEffect

		setupUnlockColorPanel()
		setupCapsuleBallEffect()
	end

	focusedChild:check()
end

function onChangeParticleAura(self)
	local auraId = e_particleComboBox:getCurrentOption().data
	local auraConfig = auraId and p_particleAuras[auraId]
	local creature = e_creatureBox

	if not e_particlesContentPanel:isFocused() then
		return
	end

	if auraConfig then
		e_customPremierPanel:setVisible(auraConfig.enableCustomization)

		local colors = auraConfig.colors

		if auraConfig.enableCustomization then
			for index, colorConfig in ipairs(auraConfig.colors) do
				local colorId = p_currentCustomParticleColors[index] or 1
				local outfitColor = getOufitColor(colorId)

				colorConfig.color = colortostring(outfitColor)
			end
		end
	end
end

function _onChangeHeldFocus(self, focusedChild, oldFocusedChild)
	if focusedChild then
		focusedChild:check()
	end

	if oldFocusedChild then
		oldFocusedChild:uncheck()
	end
end

function _onChangeEffectPanelFocus(self, focused)
	local focusedWidget = self:child("effectAurasPanel"):getFocusedChild()

	if not focusedWidget then
		return
	end

	if focused then
		focusedWidget:child("auraEffect"):getEffect():unpauseAnimation()
		focusedWidget:check()

		return
	end

	focusedWidget:uncheck()
	focusedWidget:child("auraEffect"):getEffect():pauseAnimation()
end

function _onChangeEffectFocus(self, focusedChild, oldFocusedChild)
	if oldFocusedChild then
		oldFocusedChild:uncheck()
		oldFocusedChild:child("auraEffect"):getEffect():pauseAnimation()
	end

	if not focusedChild then
		return
	end

	if focusedChild.index then
		p_currentAuraIndex = focusedChild.index
	end

	if focusedChild:child("auraEffect") then
		focusedChild:child("auraEffect"):getEffect():unpauseAnimation()
	end

	focusedChild:check()
end

function _onChangeCapsuleFocus(self, focusedChild, oldFocusedChild)
	if oldFocusedChild then
		oldFocusedChild:uncheck()
	end

	if not focusedChild then
		return
	end

	if focusedChild.capsuleEffect then
		p_currentCapsule = focusedChild.capsuleId
		p_currentCapsuleIndex = focusedChild.index
	end

	focusedChild:check()
end

function _updatePages(currentPage, lastPage, identifier)
	if lastPage == 0 then
		lastPage = 1
	end

	local currentTabId

	if identifier == AURAS_IDENTIFIER then
		p_currentAuraPage = currentPage
		p_lastAuraPage = lastPage
		currentTabId = AURAS_TAB_BAR_NAME
	elseif identifier == CAPSULES_IDENTIFIER then
		p_currentCapsulePage = currentPage
		p_lastCapsulePage = lastPage
		currentTabId = CAPSULES_TAB_BAR_NAME
	elseif identifier == COLORS_IDENTIFIER then
		p_currentColorPage = currentPage
		p_lastColorPage = lastPage
		currentTabId = COLORS_TAB_BAR_NAME
	elseif identifier == ADDONS_IDENTIFIER then
		p_currentAddonsPage = currentPage
		p_lastAddonsPage = lastPage
		currentTabId = ADDONS_TAB_BAR_NAME
	end

	local pageWidget = e_tabContent:child(currentTabId):rchild("page")

	pageWidget:setText(string.format(pageWidget.baseText, currentPage, lastPage))
	pageWidget:getSiblingWidget("firstPage"):setEnabled(currentPage > 1)
	pageWidget:getSiblingWidget("prevPage"):setEnabled(currentPage > 1)
	pageWidget:getSiblingWidget("nextPage"):setEnabled(lastPage > 1 and currentPage < lastPage)
	pageWidget:getSiblingWidget("lastPage"):setEnabled(lastPage > 1 and currentPage < lastPage)
end

function changePage(str, identifier)
	local currentPage, lastPage, currentTabId

	if identifier == AURAS_IDENTIFIER then
		currentPage = p_currentAuraPage
		lastPage = p_lastAuraPage
		currentTabId = AURAS_TAB_BAR_NAME
	elseif identifier == CAPSULES_IDENTIFIER then
		currentPage = p_currentCapsulePage
		lastPage = p_lastCapsulePage
		currentTabId = CAPSULES_TAB_BAR_NAME
	elseif identifier == COLORS_IDENTIFIER then
		currentPage = p_currentColorPage
		lastPage = p_lastColorPage
		currentTabId = COLORS_TAB_BAR_NAME
	elseif identifier == ADDONS_IDENTIFIER then
		currentPage = p_currentAddonsPage
		lastPage = p_lastAddonsPage
		currentTabId = ADDONS_TAB_BAR_NAME
	end

	local page = 1

	if str == "next" then
		page = currentPage + 1
	elseif str == "prev" then
		page = currentPage - 1
	elseif str == "last" then
		page = lastPage
	end

	_populateCustomizations(page, currentTabId)
	_updatePages(page, lastPage, identifier)
end

function removeDevice()
	e_customizationWindow:hide()
	g_game.sendExtended(p_opcode, {
		action = "remove-device"
	})
end

function getAuraToChange()
	local auraItemId, customColorsIds

	if e_particlesContentPanel:isFocused() then
		local auraId = e_particleComboBox:getCurrentOption().data
		local auraConfig = auraId and p_particleAuras[auraId]

		auraItemId = auraConfig.itemId
		customColorsIds = getCurrentColorIds()
	else
		local aura = p_effectAuras[p_currentAuraIndex]

		if aura then
			auraItemId = aura.itemId
		end
	end

	return auraItemId, customColorsIds
end

function getCapsuleToChange()
	return p_currentCapsule
end

function getHeldsToChange()
	local mustChangeHeldsX = e_creatureInfo:rchild("inactiveHeldXButton"):isChecked()
	local mustChangeHeldsY = e_creatureInfo:rchild("inactiveHeldYButton"):isChecked()

	return mustChangeHeldsX, mustChangeHeldsY
end

function getBallColorToChange()
	local index = e_colorsContentPanel:rchild("colorsBallPanel"):getFocusedChild().index

	if not index then
		return
	end

	return p_colors[index].itemId
end

function getAddonToChange()
	return e_creatureBox:getCreature():getOutfit()
end

function confirm()
	e_customizationWindow:hide()

	local events = {}
	local auraItemId, customColorsIds = getAuraToChange()

	if auraItemId then
		events.aura = {
			auraItemId = auraItemId,
			customColorsIds = customColorsIds
		}
	end

	local capsuleItemId = getCapsuleToChange()

	if capsuleItemId then
		events.capsule = {
			capsuleItemId = capsuleItemId
		}
	end

	local mustChangeHeldsX, mustChangeHeldsY = getHeldsToChange()

	if mustChangeHeldsX or mustChangeHeldsY then
		events.helds = {
			mustChangeHeldsX = mustChangeHeldsX,
			mustChangeHeldsY = mustChangeHeldsY
		}
	end

	local ballColorItemId = getBallColorToChange()

	if ballColorItemId then
		events.color = {
			ballColorItemId = ballColorItemId
		}
	end

	local hideMegaEvolutionEffect = e_creatureInfo:rchild("hideMegaEvolutionEffectCheckBox"):isChecked()

	if p_currentHideMegaEvolutionEffect ~= hideMegaEvolutionEffect then
		events.hideMegaEvolutionEffect = hideMegaEvolutionEffect
	end

	local outfit = getAddonToChange()

	if outfit then
		events.outfit = {
			lookType = outfit.type,
			lookHead = outfit.head,
			lookBody = outfit.body,
			lookLegs = outfit.legs,
			lookFeet = outfit.feet,
			lookTypeEx = outfit.auxType
		}
	end

	g_game.sendExtended(p_opcode, {
		action = "change-customization",
		events = events,
		pokeballId = p_currentPokeballId
	})
end

function getCurrentColorIds()
	local colorIds = {}

	for category, colorId in ipairs(p_currentCustomParticleColors) do
		local color = getOufitColor(colorId)

		table.insert(colorIds, colorId)
	end

	return colorIds
end

function renamePokemon()
	e_creatureName:setPlaceholder(e_creatureName.pokemonName)
	e_creatureName:clearText()
	e_creatureName:setFocusable(true)
	e_creatureName:focus()
	updateRenameWidgets(true)
end

function confirmRenamePokemon()
	local newPokemonName = e_creatureName:getText():ucnonspaces():trim()

	local function yesFunc()
		g_game.sendExtended(p_opcode, {
			action = "rename-pokemon",
			pokeballId = p_currentPokeballId,
			newPokemonName = newPokemonName
		})
	end

	local function noFunc()
		updateRenameWidgets(false)
	end

	if #newPokemonName < 3 then
		UIMessageBox.displayOkBox("ErrorMessageBox", "xf071", tr("The new name length must have between 3 and 15 characters."))
		updateRenameWidgets(false)
	else
		if tonumber(p_changeNameCost) > 0 then
			g_game.displayYesNoBox(tr("Are you sure you want to rename your Pokémon to \"%s\"? It will cost %s diamond, as this is not the first time it has been changed.", newPokemonName, p_changeNameCost), yesFunc, noFunc, true)
		else
			g_game.displayYesNoBox(tr("Are you sure you want to rename your Pokémon to \"%s\"? Since it is your first time changing its name, there will be no charge.", newPokemonName), yesFunc, noFunc, true)
		end

		updateRenameWidgets(false, newPokemonName)
	end
end

function cleanPokemonName()
	local function func()
		g_game.sendExtended(p_opcode, {
			action = "clean-pokemon-name",
			pokeballId = p_currentPokeballId
		})
	end

	g_game.displayYesNoBox(tr("Are you sure you want to clear your Pokémon's name?"), func, nil, true)
end

function updateRenameWidgets(isRenaming, forceName)
	e_renameButton:setVisible(not isRenaming)
	e_cleanNameButton:setVisible(not isRenaming)
	e_confirmNameButton:setVisible(isRenaming)
	e_cancelNameButton:setVisible(isRenaming)
	e_creatureName:setPhantom(not isRenaming)

	if not isRenaming then
		local name = forceName or e_creatureName.pokemonName

		e_creatureName:setFocusable(false)
		e_creatureName:setText(name:ucnonspaces())
	end
end

function _updateCreatureName(name, pokeballId)
	if pokeballId == p_currentPokeballId then
		e_creatureName:setText(name:ucnonspaces())

		e_creatureName.pokemonName = name
	end
end

function unlockColor()
	local color = e_colorsContentPanel:rchild("colorsBallPanel"):getFocusedChild()

	if not color or not color.index or not p_colors[color.index] then
		return
	end

	local colorConfig = p_colors[color.index]

	local function func()
		g_game.sendExtended(p_opcode, {
			action = "unlock-color",
			pokeballId = p_currentPokeballId,
			itemId = colorConfig.itemId
		})
	end

	g_game.displayYesNoBox(tr("Are you sure you want to unlock %s paint to your Poké Ball?", colorConfig.name), func, nil, true)
end

function setupUnlockColorPanel(clean)
	local colorConfig = p_colors[p_currentColorIndex]

	e_unlockDescription:hide()
	e_unlockItemsPanel:hide()
	e_unlockButton:hide()

	if clean or not colorConfig or colorConfig.hasColor then
		return
	end

	e_unlockItemsPanel:destroyChildren()
	e_unlockDescription:show()
	e_unlockDescription:setText(colorConfig.description or e_unlockDescription.baseText)

	if colorConfig.itemsToUnlock then
		e_unlockItemsPanel:show()
		e_unlockButton:show()

		for _, item in ipairs(colorConfig.itemsToUnlock) do
			local itemImage = e_styler:createWidget("UnlockItem", e_unlockItemsPanel)

			itemImage:setItemId(item.itemId)

			local realItem = itemImage:getItem()

			if item.count then
				if realItem:isStackable() then
					itemImage:setItemCount(item.count)
				elseif item.count > 1 then
					itemImage:setOwnCount(item.count)
				end
			end
		end
	end
end

function setupCapsuleBallEffect()
	for i = 1, CAPSULES_PER_PAGE do
		local child = e_capsulesContentPanel:rchild("capsuleBallPanel"):getChildById("capsuleEffect" .. i)

		if child then
			child:child("pokeballEffect"):setEffectId(p_colors[p_currentColorIndex].ballEffect)
		end
	end
end

function changeDirection()
	local creature = e_creatureBox:getCreature()
	local direction = creature:getDirection()
	local nextDirection = direction + 1

	if nextDirection > 3 then
		nextDirection = 0
	end

	creature:setDirection(nextDirection)
	e_creatureBox:setDirection(nextDirection)
end

function toggleWalk()
	local creature = e_creatureBox:getCreature()

	if not e_creatureBox.isWalking then
		creature:setForceAnimateWalkAlways(true, 400)

		e_creatureBox.isWalking = true
	else
		creature:setForceAnimateWalkAlways(false, 400)

		e_creatureBox.isWalking = false
	end
end

function onAddonsColorChange(radioGroup, currentColorBox, previousColorBox)
	if not currentColorBox then
		return
	end

	local categoryWidget = p_addonsCategoryRadioGroup:getSelectedWidget()
	local color = getOufitColor(currentColorBox.colorId)

	categoryWidget:setIconColor(color)
	_setupCurrentOutfitColors(categoryWidget.categoryId, currentColorBox.colorId)

	if p_showFavoriteOutfits then
		e_addonsContentPanel:rchild("addonsPanel"):focusChild()
		e_favoriteButton:uncheck()
	else
		local currentOutfit = _getCreatureOutfit()

		for _, outfitPanel in ipairs(e_addonsContentPanel:rchild("addonsPanel"):getChildren()) do
			local outfitWidget = outfitPanel:getChildById("outfit")
			local outfit = {
				head = currentOutfit.head,
				body = currentOutfit.body,
				legs = currentOutfit.legs,
				feet = currentOutfit.feet,
				type = outfitWidget:getOutfit().type
			}

			outfitWidget:setOutfit(outfit)
		end
	end
end

function onAddonsCategoryChange(radioGroup, currentCategory, previousCategory)
	if not currentCategory then
		return
	end

	local color = _getCreatureOutfit()[currentCategory.categoryId]
	local colorBox = e_addonsColorBoxPanel:getChildById("colorBox" .. color)

	p_addonsColorRadioGroup:selectWidget(colorBox)
end

function _setupCurrentOutfitColors(outfitType, color)
	local tempOutfit = _getCreatureOutfit()

	tempOutfit[outfitType] = color

	e_creatureBox:setOutfit(tempOutfit, true)
end

function buyAddon(self)
	local index = self:getParent().index

	if not index or not p_addons[index] or self:isChanged() then
		return
	end

	local addonConfig = p_addons[index]

	if modules.game_shop then
		local name = addonConfig.name

		if addonConfig and addonConfig.shopInfo and addonConfig.shopInfo.name then
			name = addonConfig.shopInfo.name
		end

		modules.game_shop.openInItem(name, "addons")
	end
end

function favoriteOutfit(self)
	if p_showFavoriteOutfits and e_favoriteButton:isChecked() then
		_removeFavoriteOutfit()

		return
	end

	local outfit = _getCreatureOutfit()

	for index, info in ipairs(g_localPlayer.favoriteOutfitList) do
		local outfitInfo = info.outfit

		if _isSameOutfit(outfit, outfitInfo) then
			displayFadeMessage(tr("This addon with these colors is already in your favorites."), self:getPosition())

			return
		end
	end

	if not p_addons[p_currentOutfitIndex] then
		return
	end

	local tempOutfitConfig = table.copy(p_addons[p_currentOutfitIndex])

	tempOutfitConfig.outfit = outfit

	table.insert(g_localPlayer.favoriteOutfitList, tempOutfitConfig)
	table.insert(p_validFavoriteOutfits, tempOutfitConfig)
	e_showFavoritesButton:enable()

	if p_showFavoriteOutfits then
		_populateFavoritePanel()
	end

	_startFavoriteAnimation()
end

function _removeFavoriteOutfit()
	local outfit = _getCreatureOutfit()

	local function yesFunc()
		for i = #g_localPlayer.favoriteOutfitList, 1, -1 do
			local outfitInfo = g_localPlayer.favoriteOutfitList[i].outfit

			if _isSameOutfit(outfit, outfitInfo) then
				table.remove(g_localPlayer.favoriteOutfitList, i)

				break
			end
		end

		for i = #p_validFavoriteOutfits, 1, -1 do
			local outfitInfo = p_validFavoriteOutfits[i].outfit

			if _isSameOutfit(outfit, outfitInfo) then
				table.remove(p_validFavoriteOutfits, i)

				break
			end
		end

		for _, info in ipairs(g_localPlayer.favoriteOutfitList) do
			local outfitInfo = info.outfit
		end

		e_favoriteButton:uncheck()

		if #p_validFavoriteOutfits > 0 then
			_populateFavoritePanel()
		else
			p_showFavoriteOutfits = false

			e_showFavoritesButton:uncheck()
			_populateAddons()
		end
	end

	g_game.displayYesNoBox(tr("Are you sure you want to remove this addon from your favorites?"), yesFunc, nil, true)
end

function showFavorites(self)
	local isChecked = self:isChecked()

	self:setChecked(not isChecked)

	if self:isChecked() then
		p_showFavoriteOutfits = true

		_populateFavoritePanel()
		e_addonsProgressBar:hide()
	else
		p_showFavoriteOutfits = false

		_populateAddons()
	end
end

function _getCreatureOutfit()
	return e_creatureBox:getCreature():getOutfit()
end

function _isSameOutfit(outfit1, outfit2)
	return outfit1.type == outfit2.type and outfit1.head == outfit2.head and outfit1.body == outfit2.body and outfit1.legs == outfit2.legs and outfit1.feet == outfit2.feet
end

function _refreshCategoryOutfitsColors()
	local currentOutfit = _getCreatureOutfit()

	for _, child in ipairs(e_addonsColorCategoryPanel:getChildren()) do
		child:setIconColor(getOufitColor(currentOutfit[child.categoryId]))
	end

	p_addonsCategoryRadioGroup:selectWidget(p_addonsCategoryRadioGroup:getFirstWidget())

	local colorBox = e_addonsColorBoxPanel:getChildByIndex(_getCreatureOutfit().head + 1)

	p_addonsColorRadioGroup:selectWidget(colorBox)
end

function _setupAddonsProgressBar(unlockedCount)
	local outfitsSize = #p_addons

	e_addonsProgressBar:show()
	e_addonsProgressBar:setPercent(unlockedCount / (outfitsSize - 1) * 100)

	local text = tr("All addons unlocked!")

	if e_addonsProgressBar:getPercent() < 100 then
		text = tr("%d / %d unlocked", unlockedCount, outfitsSize - 1)
	end

	e_addonsProgressBar:setText(text)
	e_addonsProgressBar:setTooltip(text)
end

function _startFavoriteAnimation()
	g_game.playInterfaceSound("notification_04")

	local fromPos = e_favoriteButton:getPosition()

	e_animationWidget = e_styler:createWidget("AnimationWidget", e_customizationWindow)

	e_animationWidget:raise()
	e_animationWidget:setPosition(fromPos)

	local toPos = e_showFavoritesButton:getPosition()

	toPos.x = toPos.x + e_showFavoritesButton:getWidth() / 2 - e_animationWidget:getWidth() / 2
	toPos.y = toPos.y + e_showFavoritesButton:getHeight() / 2 - e_animationWidget:getHeight() / 2

	local showFavoriteButtonSize = e_showFavoritesButton:getSize()

	e_animationWidget:applyTransition("icon-size", string.format("%ssp %ssp", showFavoriteButtonSize.width, showFavoriteButtonSize.height), "1.8s cubic ease-inout")
	e_animationWidget:applyTransition("y", toPos.y, "1.8s cubic ease-inout")

	local xTransition = e_animationWidget:applyTransition("x", toPos.x, "1.8s cubic ease-inout")

	xTransition:setFinishedCallback(function(self, skipped)
		local opacityTransition = self:applyTransition("opacity", 0, "0.5s")

		opacityTransition:setFinishedCallback(function(self, skipped)
			e_animationWidget = nil

			self:destroy()
		end)
	end)
end

function _populateFavoritePanel()
	e_addonsContentPanel:rchild("addonsPanel"):focusChild()
	_updatePages(1, math.ceil(table.size(p_validFavoriteOutfits) / ADDONS_PER_PAGE), ADDONS_IDENTIFIER)
	_populateCustomizations(1, ADDONS_TAB_BAR_NAME)
end

function copyCurrentOutfitColors()
	local outfit = _getCreatureOutfit()
	local outfitColors = string.format("{ lookType = %d, lookHead = %d, lookBody = %d, lookLegs = %d, lookFeet = %d }", outfit.type, outfit.head, outfit.body, outfit.legs, outfit.feet)

	g_window.setClipboardText(outfitColors)
end

function _setMegaEvolutionEffect(isMegaEvolved, ignore)
	local checkBox = e_creatureInfo:rchild("hideMegaEvolutionEffectCheckBox")

	checkBox:setVisible(isMegaEvolved)
	checkBox:setChecked(ignore)
end
