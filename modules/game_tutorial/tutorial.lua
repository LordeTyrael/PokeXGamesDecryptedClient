-- chunkname: @/assets/modules/game_tutorial/tutorial.klua

tutorialOpen = false
currentIndex = 0
loginCountExtended = AdditionalExtendedIds.LoginCount
showGuideExtended = AdditionalExtendedIds.Guide
currentLabel = false
currentCategorie = false
maxCategories = 0

function init()
	maxCategories = #tutorialsIndex
	e_styler = g_styler:fork("tutorial")
	e_tutorialWindow = e_styler:createWidget("TutorialWindow", g_gameRootPanel)
	e_tutorialWindowBody = e_tutorialWindow:getChildById("windowBody")
	gameGuideButton = e_styler:createWidget("GuideGameButton", g_gameMapPanel)
	arrowImg = e_styler:createWidget("ArrowButton", g_gameRootPanel)
	tutorialButton = modules.game_topmenu.getButton("tutorialButton")
	e_guarder = guarder.new(e_tutorialWindow, gameGuideButton, arrowImg)
	assignWindow = e_tutorialWindowBody:getChildById("tutorialImg")
	oakImg = e_tutorialWindowBody:getChildById("oak")
	indexList = e_tutorialWindowBody:getChildById("indexList")
	playButton = assignWindow:getChildById("playButton")
	playingIcon = assignWindow:getChildById("playingIcon")

	for x = 1, #tutorialsIndex do
		local label = e_styler:createWidget("CategoryButton", indexList)

		label:setId("index" .. x)

		label.index = x

		label:setText(tutorialsIndex[x])

		for y = 1, #tutorialsInfo[x] do
			local currentTutorial = tutorialsInfo[x][y]
			local labelTree = e_styler:createWidget("TutorialLabel", indexList)

			labelTree.img = currentTutorial.img
			labelTree.id = currentTutorial.id
			labelTree.sound = currentTutorial.sound

			labelTree:setId("index" .. x .. "labelTree" .. y)

			labelTree.description = currentTutorial.text

			local labelText = "    " .. currentTutorial.name

			if currentTutorial.subcategory then
				labelText = "    " .. labelText
			end

			labelTree:setText(labelText)
			labelTree:setVisible(false)

			labelTree.index = x
			labelTree.label = y
			labelTree.isTutorial = true
		end
	end

	e_guarder:connect(indexList, "onChildFocusChange", changeFocusIndexList)
	g_game.handleExtended(loginCountExtended, function(canShow)
		return
	end)
	g_game.handleExtended(showGuideExtended, function(guideId, subId)
		setFocusChild(guideId, subId)
	end)
	e_guarder:connect(g_game, "onGameEnd", hideAll)
	e_tutorialWindow:bindKeyPress("Up", nextTutorial)
	e_tutorialWindow:bindKeyPress("Down", priorTutorial)
end

function terminate()
	stopSound()
	g_game.unhandleExtended(loginCountExtended)
	g_game.unhandleExtended(showGuideExtended)
	e_guarder:destroy()
end

function hideAll()
	stopSound()
	e_tutorialWindow:hide()
	arrowImg:hide()
end

function onClickBackButton()
	indexList:setVisible(true)

	for y = 1, #tutorialsIndex do
		for x = 1, #tutorialsInfo[y] do
			local label = tutorialTextPanel:getChildById(y .. x)

			label:setVisible(false)
		end
	end

	indexList:focusChild(nil)
	backButton:setVisible(false)

	local tutorialText = e_tutorialWindowBody:getChildById("tutorialTextPanel"):getChildById("tutorialText")

	tutorialText:setText()
	assignWindow:setImageSource("imgs/default")
end

function setToDefault(state)
	if state then
		e_tutorialWindowBody:getChildById("tutorialTextPanel"):setVisible(false)
		e_tutorialWindowBody:getChildById("textScroll"):setVisible(false)
		assignWindow:setHeight("528sp")
		assignWindow:setImageSource("imgs/default")
		oakImg:setVisible(true)
	else
		assignWindow:setHeight("290sp")
		e_tutorialWindowBody:getChildById("tutorialTextPanel"):setVisible(true)
		e_tutorialWindowBody:getChildById("textScroll"):setVisible(true)
		oakImg:setVisible(false)
	end
end

function changeFocusIndexList(self, focusedChild)
	stopSound()
	playButton:hide()

	if focusedChild == nil then
		return
	end

	for x = 1, #tutorialsIndex do
		if x == focusedChild.index then
			for y = 1, #tutorialsInfo[x] do
				if focusedChild.isOpen then
					indexList:getChildById("index" .. x .. "labelTree" .. y):setVisible(false)
				else
					indexList:getChildById("index" .. x .. "labelTree" .. y):setVisible(true)
				end

				focusedChild:setOn(not focusedChild.isOpen)
			end

			break
		end
	end

	if focusedChild.isTutorial then
		setToDefault(false)

		local tutorialText = e_tutorialWindowBody:getChildById("tutorialTextPanel"):getChildById("tutorialText")

		tutorialText:setText(focusedChild.description)
		assignWindow:setImageSource(focusedChild.img)

		currentLabel = focusedChild.label
		currentCategorie = focusedChild.index

		if focusedChild.sound then
			playButton:show()
			startSound(focusedChild.sound)
		end
	else
		if focusedChild.isOpen then
			focusedChild.isOpen = false
		else
			focusedChild.isOpen = true
		end

		setToDefault(true)

		currentLabelIndex = false
		currentCategorie = false

		if focusedChild.isOpen then
			indexList:focusChild(indexList:getChildById("index" .. focusedChild.index .. "labelTree1"))

			setLastDefault = false
		else
			indexList:focusChild(nil)
		end
	end
end

function nextTutorial()
	if currentLabel and currentCategorie then
		local child = indexList:getChildById("index" .. currentCategorie .. "labelTree" .. currentLabel - 1)

		if child then
			indexList:focusChild(child)
		elseif currentCategorie - 1 >= 1 then
			setLastDefault = #tutorialsInfo[currentCategorie - 1]
			indexList:getChildById("index" .. currentCategorie - 1).isOpen = true

			indexList:focusChild(indexList:getChildById("index" .. currentCategorie - 1 .. "labelTree" .. #tutorialsInfo[currentCategorie - 1]))
		end
	end
end

function priorTutorial()
	if currentLabel and currentCategorie then
		local child = indexList:getChildById("index" .. currentCategorie .. "labelTree" .. currentLabel + 1)

		if child then
			indexList:focusChild(child)
		elseif currentCategorie + 1 <= maxCategories then
			indexList:getChildById("index" .. currentCategorie + 1).isOpen = true

			indexList:focusChild(indexList:getChildById("index" .. currentCategorie + 1 .. "labelTree1"))
		end
	else
		indexList:getChildById("index1").isOpen = true

		indexList:focusChild(indexList:getChildById("index1labelTree1"))
	end
end

function onOpenTutorial()
	indexList:focusChild(nil)

	tutorialOpen = true

	e_tutorialWindow:show()
	e_tutorialWindow:raise()
	e_tutorialWindow:focus()

	currentIndex = 0

	setToDefault(true)
	tutorialButton:setImageSource(defaultButton)
	arrowImg:hide()

	currentLabel = false
	currentCategorie = false
end

function onClickTutorial()
	if not tutorialOpen then
		onOpenTutorial()
	else
		tutorialOpen = false

		e_tutorialWindow:hide()
		stopSound()
		emit(g_game, "onCloseTutorial", tutorialWindow)
	end
end

function onClickPlayButton()
	if playingSound then
		stopSound()
	else
		startSound(currentSoundPath)
	end
end

function startSound(path)
	currentSoundPath = path

	stopSound()

	playingSound = g_sounds.playMusic(path)

	playButton:setChecked(true)
	playingIcon:show()

	checkPlayEvent = cycleEvent(function()
		if playingSound and not playingSound:isPlaying() then
			stopSound()
		end
	end, 100)
end

function stopSound()
	playButton:setChecked(false)
	playingIcon:hide()

	if playingSound then
		playingSound:stopMusic()

		playingSound = nil
	end

	if checkPlayEvent then
		checkPlayEvent:cancel()

		checkPlayEvent = nil
	end
end

function onClickGameGuide()
	gameGuideButton:hide()
	onOpenTutorial()

	for i, v in pairs(indexList:getChildren()) do
		if v:getId() == toShowGuide then
			indexList:focusChild(v)

			break
		end
	end
end

function setFocusChild(id, subId)
	local guideId = "index" .. id

	if subId then
		guideId = guideId .. "labelTree" .. subId
	end

	local child = indexList:rchild(guideId)

	if child then
		onOpenTutorial()
		indexList:focusChild(child)
	end
end

function getTutorialWindow()
	return tutorialWindow
end
