-- chunkname: @/assets/modules/game_management/animations.klua

local _toggleNavButtons
local p_animationsPerPage = 30
local p_zoomPreview = 1
local p_currentCategory = "creatures"

e_currentPage = 1

function initAnimations()
	connect(e_changePreviewLayerTextEdit, "onValueEdit", changePreviewLayer)
	connect(e_changePreviewDirectionTextEdit, "onValueEdit", changePreviewDirection)
	connect(e_changePreviewYPatternTextEdit, "onValueEdit", changePreviewYPattern)
	connect(e_changePreviewZPatternTextEdit, "onValueEdit", changePreviewZPattern)
	connect(e_changePreviewPhaseTextEdit, "onValueEdit", changePreviewPhase)
	connect(e_changePreviewTicksPerPhaseTextEdit, "onValueEdit", changePreviewTicksPerPhase)
	openAnimations(e_currentPage)
end

function clearAnimationPreview()
	e_creatureViewPanel:hide()
	e_effectViewPanel:hide()
	e_missileViewPanel:hide()
	e_changePreviewLayerPanel:hide()
	e_changePreviewDirectionPanel:hide()
	e_changePreviewYPatternPanel:hide()
	e_changePreviewZPatternPanel:hide()
	e_changePreviewPhasePanel:hide()
	e_changePreviewTicksPerPhasePanel:hide()
	e_totalPhasesLabel:hide()
	e_totalTimeLabel:hide()
	e_ticksPerPhaseToSelected:hide()
	e_animationScrollablePanel:setHeight(0)
	e_animationScrollablePanel:setWidth(0)
end

function setAnimationPreview(resetValues)
	clearAnimationPreview()
	e_totalPhasesLabel:show()
	e_totalTimeLabel:show()
	e_ticksPerPhaseToSelected:show()

	local category = p_currentCategory

	if category == "creatures" then
		e_creatureViewPanel:show()
		e_changePreviewPhasePanel:show()
		e_changePreviewTicksPerPhasePanel:show()

		local availableLayers = e_animationViewCreature:getLayers() - 1

		if availableLayers > 0 then
			e_changePreviewLayerPanel:show()
			e_changePreviewLayerTextEdit:setMaximum(availableLayers)
		end

		local availableDirections = e_animationViewCreature:getNumPatternX() - 1

		if availableDirections > 0 then
			e_changePreviewDirectionPanel:show()
			e_changePreviewDirectionTextEdit:setMaximum(availableDirections)
		end

		local availableYPatterns = e_animationViewCreature:getNumPatternY() - 1

		if availableYPatterns > 0 then
			e_changePreviewYPatternPanel:show()
			e_changePreviewYPatternTextEdit:setMaximum(availableYPatterns)
		end

		local availableZPatterns = e_animationViewCreature:getNumPatternZ() - 1

		if availableZPatterns > 0 then
			e_changePreviewZPatternPanel:show()
			e_changePreviewZPatternTextEdit:setMaximum(availableZPatterns)
		end

		local phases = e_animationViewCreature:getAnimationPhases() - 1

		e_changePreviewPhaseTextEdit:setMaximum(phases)
		setCreaturePreview(resetValues)
	elseif category == "effects" then
		e_effectViewPanel:show()
		e_changePreviewPhasePanel:show()

		local effect = e_animationViewEffect:getEffect()

		phases = effect:getAnimationPhases() - 1

		e_changePreviewPhaseTextEdit:setMaximum(phases)
		setEffectPreview(resetValues)
	elseif category == "missiles" then
		e_missileViewPanel:show()
		e_changePreviewDirectionPanel:show()

		local missile = e_animationViewMissile:getMissile()
		local phases = missile:getAnimationPhases() - 1

		if phases > 0 then
			e_changePreviewPhasePanel:show()
			e_changePreviewPhaseTextEdit:setMaximum(phases)
		end

		e_changePreviewDirectionTextEdit:setMaximum(7)
		setMissilePreview(resetValues)
	end
end

function refreshAnimationPreview()
	local category = p_currentCategory

	if category == "creatures" then
		refeshPreviewCreature()
	elseif category == "effects" then
		refeshPreviewEffect()
	elseif category == "missiles" then
		refeshPreviewMissile()
	end
end

function increasePreviewZoom()
	p_zoomPreview = p_zoomPreview + 0.1

	setAnimationPreview()
end

function decreasePreviewZoom()
	p_zoomPreview = p_zoomPreview - 0.1

	setAnimationPreview()
end

function resetPreviewZoom()
	p_zoomPreview = 1

	setAnimationPreview()
end

function resetPreviewLayer(ignoreRefresh)
	local category = p_currentCategory

	if category == "creatures" then
		e_changePreviewLayerTextEdit:setValue(0, true)
	end

	if not ignoreRefresh then
		refreshAnimationPreview()
	end
end

function changePreviewLayer()
	e_eventGuarder:readdEvent("change-layer", function()
		local category = p_currentCategory
		local layers

		if category == "creatures" then
			layers = e_animationViewCreature:getLayers() - 1
		end

		local layer = tonumber(e_changePreviewLayerTextEdit:getValue())

		if not layer then
			return
		end

		if layer < 0 then
			e_changePreviewLayerTextEdit:setValue(0, true)

			return
		elseif layers < layer then
			e_changePreviewLayerTextEdit:setValue(layers, true)

			return
		end

		if category == "creatures" then
			e_animationViewCreature:setLayer(layer)
		end

		refreshAnimationPreview()
	end)
end

function resetPreviewDirection(ignoreRefresh)
	local category = p_currentCategory

	if category == "creatures" then
		local directions = e_animationViewCreature:getNumPatternX() - 1

		e_changePreviewDirectionTextEdit:setValue(math.min(2, directions), true)
	elseif category == "missiles" then
		e_changePreviewDirectionTextEdit:setValue(0, true)
	end

	if not ignoreRefresh then
		refreshAnimationPreview()
	end
end

function changePreviewDirection()
	e_eventGuarder:readdEvent("change-direction", function()
		local category = p_currentCategory
		local directions

		if category == "creatures" then
			directions = e_animationViewCreature:getNumPatternX() - 1
		elseif category == "missiles" then
			directions = 7
		else
			return
		end

		local direction = tonumber(e_changePreviewDirectionTextEdit:getValue())

		if not direction then
			return
		end

		if direction < 0 then
			e_changePreviewDirectionTextEdit:setValue(0, true)

			return
		elseif directions < direction then
			e_changePreviewDirectionTextEdit:setValue(directions, true)

			return
		end

		if category == "creatures" then
			e_animationViewCreature:setDirection(direction)
		elseif category == "missiles" then
			e_animationViewMissile:setDirection(direction)
		end
	end)
end

function resetPreviewYPattern(ignoreRefresh)
	local category = p_currentCategory

	if category == "creatures" then
		e_changePreviewYPatternTextEdit:setValue(0, true)
	end

	if not ignoreRefresh then
		refreshAnimationPreview()
	end
end

function changePreviewYPattern()
	e_eventGuarder:readdEvent("change-ypattern", function()
		local category = p_currentCategory
		local yPatterns

		if category == "creatures" then
			yPatterns = e_animationViewCreature:getNumPatternY() - 1
		else
			return
		end

		local yPattern = tonumber(e_changePreviewYPatternTextEdit:getValue())

		if not yPattern then
			return
		end

		if yPattern < 0 then
			e_changePreviewYPatternTextEdit:setValue(0, true)

			return
		elseif yPatterns < yPattern then
			e_changePreviewYPatternTextEdit:setValue(yPatterns, true)

			return
		end

		if category == "creatures" then
			e_animationViewCreature:setYPattern(yPattern)
		end
	end)
end

function resetPreviewZPattern(ignoreRefresh)
	local category = p_currentCategory

	if category == "creatures" then
		e_changePreviewZPatternTextEdit:setValue(0, true)
	end

	if not ignoreRefresh then
		refreshAnimationPreview()
	end
end

function changePreviewZPattern()
	e_eventGuarder:readdEvent("change-zpattern", function()
		local category = p_currentCategory
		local zPatterns

		if category == "creatures" then
			zPatterns = e_animationViewCreature:getNumPatternZ() - 1
		else
			return
		end

		local zPattern = tonumber(e_changePreviewZPatternTextEdit:getValue())

		if not zPattern then
			return
		end

		if zPattern < 0 then
			e_changePreviewZPatternTextEdit:setValue(0, true)

			return
		elseif zPatterns < zPattern then
			e_changePreviewZPatternTextEdit:setValue(zPatterns, true)

			return
		end

		if category == "creatures" then
			e_animationViewCreature:setZPattern(zPattern)
		end
	end)
end

function resetPreviewPhase(ignoreRefresh)
	e_changePreviewPhaseTextEdit:setValue(-1)
	e_changePreviewPhaseResetButton:hide()

	local category = p_currentCategory

	if category == "creatures" then
		e_animationViewCreature:unlockAnimationFrame()
	elseif category == "effects" then
		local effect = e_animationViewEffect:getEffect()

		effect:unlockAnimationFrame()
	elseif category == "missiles" then
		local missile = e_animationViewMissile:getMissile()

		missile:unlockAnimationFrame()
	end

	if not ignoreRefresh then
		refreshAnimationPreview()
	end
end

function changePreviewPhase()
	e_eventGuarder:readdEvent("change-direction", function()
		local category = p_currentCategory
		local phases

		if category == "creatures" then
			phases = e_animationViewCreature:getAnimationPhases() - 1
		elseif category == "effects" then
			local effect = e_animationViewEffect:getEffect()

			phases = effect:getAnimationPhases() - 1
		elseif category == "missiles" then
			local missile = e_animationViewMissile:getMissile()

			phases = missile:getAnimationPhases() - 1
		end

		local phase = tonumber(e_changePreviewPhaseTextEdit:getValue())

		if not phase then
			return
		end

		if phase < 0 then
			e_changePreviewPhaseTextEdit:setValue(0, true)

			return
		elseif phases < phase then
			e_changePreviewPhaseTextEdit:setValue(phases, true)

			return
		end

		e_changePreviewPhaseResetButton:setVisible(true)

		if category == "creatures" then
			e_animationViewCreature:setAnimationFrameLock(phase)
		elseif category == "effects" then
			local effect = e_animationViewEffect:getEffect()

			effect:setAnimationFrameLock(phase)
		elseif category == "missiles" then
			local missile = e_animationViewMissile:getMissile()

			missile:setAnimationFrameLock(phase)
		end

		refreshAnimationPreview()
	end)
end

function resetPreviewTicksPerPhase(ignoreRefresh)
	local category = p_currentCategory
	local ticksPerPhase

	if category == "creatures" then
		ticksPerPhase = e_animationViewCreature:getAnimationTicksPerFrame()
	else
		return
	end

	e_changePreviewTicksPerPhaseTextEdit:setValue(ticksPerPhase)
	e_changePreviewTicksPerPhaseResetButton:hide()

	if category == "creatures" then
		e_animationViewCreature:setForceTicksPerFrame(0)
	end

	if not ignoreRefresh then
		refreshAnimationPreview()
	end
end

function changePreviewTicksPerPhase()
	e_eventGuarder:readdEvent("change-direction", function()
		local phase = tonumber(e_changePreviewTicksPerPhaseTextEdit:getValue())

		if not phase then
			return
		end

		if phase < 0 then
			e_changePreviewTicksPerPhaseTextEdit:setValue(0, true)

			return
		end

		e_changePreviewTicksPerPhaseResetButton:setVisible(true)

		local category = p_currentCategory

		if category == "creatures" then
			e_animationViewCreature:setForceTicksPerFrame(phase)
		end

		refreshAnimationPreview()
	end)
end

function openAnimations(page)
	e_eventGuarder:readdEvent("load-animations", function()
		local category = e_animationsCategory:getCurrentOption().data
		local totalAnimations

		if category == "creatures" then
			totalAnimations = table.size(g_things.getThingTypes(ThingCategory.Creature)) - 1
		elseif category == "effects" then
			totalAnimations = table.size(g_things.getThingTypes(ThingCategory.Effect)) - 1
		elseif category == "missiles" then
			totalAnimations = table.size(g_things.getThingTypes(ThingCategory.Missile)) - 2
		end

		local searchId

		if not page then
			searchId = tonumber(e_searchAnimationLabel:getText()) or 0

			if totalAnimations < searchId then
				searchId = totalAnimations

				e_searchAnimationLabel:setText(totalAnimations)
			end
		else
			searchId = page * p_animationsPerPage - p_animationsPerPage
		end

		local fromId = math.ceil((searchId + 1) / p_animationsPerPage) * p_animationsPerPage - p_animationsPerPage + 1
		local toId = math.min(totalAnimations, fromId + (p_animationsPerPage - 1))
		local toPage = math.ceil((fromId + 1) / p_animationsPerPage)
		local totalPages = math.ceil(totalAnimations / p_animationsPerPage)

		_toggleNavButtons(toPage, totalPages)
		loadAnimations(category, fromId, toId)
	end)
end

function loadAnimations(category, fromId, toId)
	e_animationsContent:destroyChildren()

	p_currentCategory = category

	for id = fromId, toId do
		local animationButton

		if category == "creatures" then
			animationButton = e_styler:createWidget("AnimationCreature", e_animationsContent)

			animationButton:setTooltip(tostring(id))

			local animationCreature = animationButton:child("creature")

			animationCreature:setOutfit({
				type = id
			})
			animationCreature:setDirection(2)
			animationCreature:setForceAnimateWalkAlways(true)
		elseif category == "effects" then
			animationButton = e_styler:createWidget("AnimationEffect", e_animationsContent)

			animationButton:setTooltip(tostring(id - 1))

			local animationEffect = animationButton:child("effect")

			animationEffect:setEffectId(id)
		elseif category == "missiles" then
			animationButton = e_styler:createWidget("AnimationMissile", e_animationsContent)

			animationButton:setTooltip(tostring(id - 1))

			local animationMissile = animationButton:child("missile")

			animationMissile:setMissileId(id)
		end

		connect(animationButton, "onClick", function()
			if category == "creatures" then
				e_animationViewCreature:setOutfit({
					type = id
				})

				e_currentId = id
			elseif category == "effects" then
				e_animationViewEffect:setEffectId(id)

				e_currentId = id - 1
			elseif category == "missiles" then
				e_animationViewMissile:setMissileId(id)

				e_currentId = id - 1
			end

			setAnimationPreview(true)
		end)
	end
end

function setCreaturePreview(resetValues)
	e_creatureViewPanel:setHeight(0)
	e_creatureViewPanel:setWidth(0)
	e_animationViewCreature:setForceAnimateWalkAlways(true)

	local tileSize = g_gameMapPanel:getTileSize()
	local exactSize = e_animationViewCreature:getExactSize() * p_zoomPreview

	e_animationCreaturePanel:setWidth((exactSize + 4) * (tileSize.width / 32))
	e_animationCreaturePanel:setHeight((exactSize + 4) * (tileSize.height / 32))
	e_animationViewCreature:setWidth(exactSize * (tileSize.width / 32))
	e_animationViewCreature:setHeight(exactSize * (tileSize.height / 32))

	if resetValues then
		resetPreviewLayer(true)
		resetPreviewDirection(true)
		resetPreviewYPattern(true)
		resetPreviewZPattern(true)
		resetPreviewPhase(true)
		resetPreviewTicksPerPhase(true)
		refeshPreviewCreature()
	end
end

function refeshPreviewCreature()
	local phases = e_animationViewCreature:getAnimationPhases() - 1

	e_totalPhasesLabel:setText(string.format("Phases: %s", phases))

	local ticksPerPhase = tonumber(e_changePreviewTicksPerPhaseTextEdit:getValue()) or 0

	e_totalTimeLabel:setText(string.format("Total Time: %s", ticksPerPhase * (phases + 1)))

	local phase = tonumber(e_changePreviewPhaseTextEdit:getValue())

	if phase and phase >= 0 then
		e_ticksPerPhaseToSelected:show()
		e_ticksPerPhaseToSelected:setText(string.format("Ticks to Selected Phase: %s", ticksPerPhase * phase))
	else
		e_ticksPerPhaseToSelected:hide()
	end
end

function setEffectPreview(resetValues)
	e_effectViewPanel:setHeight(0)
	e_effectViewPanel:setWidth(0)

	local tileSize = g_gameMapPanel:getTileSize()
	local exactSize = e_animationViewEffect:getExactSize() * p_zoomPreview

	e_animationEffectPanel:setWidth((exactSize + 4) * (tileSize.width / 32))
	e_animationEffectPanel:setHeight((exactSize + 4) * (tileSize.height / 32))
	e_animationViewEffect:setWidth(exactSize * (tileSize.width / 32))
	e_animationViewEffect:setHeight(exactSize * (tileSize.height / 32))

	if resetValues then
		resetPreviewPhase(true)
		refeshPreviewEffect()
	end
end

function refeshPreviewEffect()
	local effect = e_animationViewEffect:getEffect()
	local phases = effect:getAnimationPhases() - 1

	e_totalPhasesLabel:setText(string.format("Phases: %s", phases))

	local ticksPerPhase = effect:getAnimationTicksPerFrame()

	e_totalTimeLabel:setText(string.format("Total Time: %s", ticksPerPhase * phases))

	local phase = tonumber(e_changePreviewPhaseTextEdit:getValue())

	if phase >= 0 then
		e_ticksPerPhaseToSelected:show()
		e_ticksPerPhaseToSelected:setText(string.format("Ticks to Selected Phase: %s", ticksPerPhase * phase))
	else
		e_ticksPerPhaseToSelected:hide()
	end
end

function setMissilePreview(resetValues)
	e_missileViewPanel:setHeight(0)
	e_missileViewPanel:setWidth(0)

	local tileSize = g_gameMapPanel:getTileSize()
	local exactSize = e_animationViewMissile:getExactSize() * p_zoomPreview

	e_animationMissilePanel:setWidth((exactSize + 4) * (tileSize.width / 32))
	e_animationMissilePanel:setHeight((exactSize + 4) * (tileSize.height / 32))
	e_animationViewMissile:setWidth(exactSize * (tileSize.width / 32))
	e_animationViewMissile:setHeight(exactSize * (tileSize.height / 32))

	if resetValues then
		resetPreviewDirection(true)
		resetPreviewPhase(true)
		refeshPreviewMissile()
	end
end

function refeshPreviewMissile()
	local missile = e_animationViewMissile:getMissile()
	local phases = missile:getAnimationPhases() - 1

	if phases > 0 then
		e_totalPhasesLabel:show()
		e_totalPhasesLabel:setText(string.format("Phases: %s", phases))
	else
		e_totalPhasesLabel:hide()
	end

	e_totalTimeLabel:hide()
	e_ticksPerPhaseToSelected:hide()
end

function _toggleNavButtons(currentPage, pages)
	e_animationsPagination:child("firstPage"):setEnabled(currentPage > 1)
	e_animationsPagination:child("prevPage"):setEnabled(currentPage > 1)
	e_animationsPagination:child("nextPage"):setEnabled(pages > 1 and currentPage < pages)
	e_animationsPagination:child("lastPage"):setEnabled(pages > 1 and currentPage < pages)

	local pageText = e_animationsPagination:child("page")

	pageText:setText(string.format(pageText.baseText, currentPage, pages))
	e_animationsPagination:setVisible(pages > 1)

	e_currentPage = currentPage
	e_pages = pages
end

function _onChangeAnimationWindowPage(changeTo)
	local page = e_currentPage

	if changeTo == "first" then
		page = 1
	elseif changeTo == "last" then
		page = e_pages
	elseif changeTo == "prev" then
		page = page - 1
	elseif changeTo == "next" then
		page = page + 1
	end

	openAnimations(page)
end

function copyCurrentId()
	g_window.setClipboardText(tostring(e_currentId))
end
