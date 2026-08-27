-- chunkname: @/assets/modules/game_poll/poll.klua

local p_opCode = AdditionalExtendedIds.Poll
local p_createPollWindow, p_votePollWindow, p_manageStorage, p_pollIcon, p_polls, p_allStorageAndNpcStageWidgets, p_npcStagePanel, p_stringStoragePanel, p_numberStoragePanel
local p_surveyTypes = {
	"single",
	"multiple",
	"all"
}
local p_votePollTable = {}
local p_manageStoragesTypes = {
	"nothing",
	"npcStage",
	"stringStorage",
	"numberStorage"
}

function init()
	e_styler = g_styler:fork("create_poll")

	e_styler:import("vote_poll")

	p_polls = {}
	p_createPollWindow = e_styler:createWidget("CreatePollWindow", g_gameRootPanel)
	p_createPollWindowBody = p_createPollWindow:getChildById("windowBody")

	p_createPollWindowBody:getChildById("days"):setValidCharacters("0123456789")

	p_votePollWindow = e_styler:createWidget("VotePollWindow", g_gameRootPanel)
	p_pollIcon = e_styler:createWidget("VotePollIcon", g_gameRootPanel)
	p_manageStorage = p_createPollWindowBody:getChildById("manageStorage")
	p_npcStagePanel = p_createPollWindowBody:rchild("npcStagePanel")
	p_stringStoragePanel = p_createPollWindowBody:rchild("stringStoragePanel")
	p_numberStoragePanel = p_createPollWindowBody:rchild("numberStoragePanel")
	p_allStorageAndNpcStageWidgets = {
		{
			widget = p_npcStagePanel,
			type = p_manageStoragesTypes[2]
		},
		{
			widget = p_stringStoragePanel,
			type = p_manageStoragesTypes[3]
		},
		{
			widget = p_numberStoragePanel,
			type = p_manageStoragesTypes[4]
		}
	}
	e_guarder = guarder.new(p_createPollWindow, p_votePollWindow, p_pollIcon)

	p_votePollWindow:bindKeyPress("Up", function()
		p_votePollWindow:rchild("options"):focusPreviousChild()
	end)
	p_votePollWindow:bindKeyPress("Down", function()
		p_votePollWindow:rchild("options"):focusNextChild()
	end)
	e_guarder:connect(g_game, "onGameEnd", closeAll)
	e_guarder:connect(modules.game_notification, "onNotificationReceive", onNotificationReceive)
	g_game.handleExtended(p_opCode, onReceiveOpCode)
	connect(p_manageStorage, "onOptionChange", onChangeManageStorage)
end

function terminate()
	g_game.unhandleExtended(p_opCode, onReceiveOpCode)
	closeAll()
	e_guarder:destroy()
end

function onNotificationReceive(params)
	if params.type ~= "poll" then
		return
	end

	showVotePollNotification(params)

	return true
end

function onReceiveOpCode(params)
	if params.action == "create" then
		showCreatePollWindow(params.servers, params.clansDestinataries, params.professionDestinataries)
	elseif params.action == "vote" then
		registerPoll(params.pollId, params.title, params.question, params.options, params.pollType)
	elseif params.action == "cancel-vote" then
		unregisterPoll(params.pollId)
	end
end

function displayErrorBox(error)
	local errorBox = UIMessageBox.displayOkBox("MessageBox", "xf128", error)

	errorBox:setDestroyOnLoseFocus(true)
end

function vote()
	local optionsPanel = p_votePollWindow:getChildById("options")

	if p_votePollWindow.pollType == "single" then
		local focused = optionsPanel:getFocusedChild()

		if focused then
			local function yes()
				if focused.type == "slider" then
					confirmVote(p_votePollWindow.pollId, {
						{
							value = tostring(focused.widget:getValue()),
							optionId = focused.messageId
						}
					})
				elseif focused.type == "lineedit" then
					confirmVote(p_votePollWindow.pollId, {
						{
							value = focused.widget:getText(),
							optionId = focused.messageId
						}
					})
				elseif focused.type == "checkbox" then
					confirmVote(p_votePollWindow.pollId, {
						{
							value = "true",
							optionId = focused.messageId
						}
					})
				end
			end

			if focused.type == "lineedit" and #focused.widget:getText():gsub("%s+", "") == 0 then
				displayErrorBox(tr("If you choose %s, then you must type something.", focused.widget.message))
			else
				g_game.displayYesNoBox(tr("You chose option %s, do you want to confirm your vote?", focused.message), yes, nil, true)
			end
		else
			displayErrorBox(tr("You must select an option to vote."))
		end
	elseif p_votePollWindow.pollType == "multiple" then
		local options = {}

		for i, widget in ipairs(p_votePollTable) do
			if widget.type == "lineedit" and widget:getText() ~= "" then
				table.insert(options, {
					value = widget:getText(),
					optionId = widget.messageId
				})
			elseif widget.type == "checkbox" and widget:isChecked() then
				table.insert(options, {
					value = "true",
					optionId = widget.messageId
				})
			elseif widget.type == "slider" then
				table.insert(options, {
					value = tostring(widget:getValue()),
					optionId = widget.messageId
				})
			end
		end

		confirmVote(p_votePollWindow.pollId, options)
	else
		local options = {}

		for i, widget in ipairs(p_votePollTable) do
			if widget.type == "lineedit" then
				table.insert(options, {
					value = widget:getText(),
					optionId = widget.messageId
				})
			elseif widget.type == "checkbox" then
				table.insert(options, {
					value = tostring(widget:isChecked()),
					optionId = widget.messageId
				})
			elseif widget.type == "slider" then
				table.insert(options, {
					value = tostring(widget:getValue()),
					optionId = widget.messageId
				})
			end
		end

		confirmVote(p_votePollWindow.pollId, options)
	end
end

function confirmVote(pollId, options)
	g_game.sendExtended(p_opCode, "vote", pollId, options)
	unregisterPoll(pollId)

	if table.empty(p_polls) then
		closeVotePollWindow()
	else
		requestVote()
	end

	processPollChange()
end

function skipVote()
	local function yesFunc()
		for poll in ivalues(p_polls) do
			for option in values(poll.options) do
				g_game.sendExtended(p_opCode, "vote", poll.pollId, {
					{
						value = "internal-skip",
						optionId = option.id
					}
				})

				break
			end
		end

		p_polls = {}

		closeVotePollWindow()
		processPollChange()
	end

	g_game.displayYesNoBox(tr("Are you sure you want to skip voting in this poll? You will skip ALL remaining questions and won't be able to vote later."), yesFunc, nil, true)
end

function later()
	closeVotePollWindow()
	processPollChange()
end

function registerPoll(pollId, title, question, options, pollType)
	local poll = {}

	poll.pollId = pollId
	poll.title = title
	poll.question = question
	poll.options = options
	poll.pollType = pollType

	table.insert(p_polls, poll)
	processPollChange()
end

function unregisterPoll(pollId)
	for i = 1, #p_polls do
		if p_polls[i].pollId == pollId then
			table.remove(p_polls, i)

			break
		end
	end

	processPollChange()
end

function processPollChange()
	if #p_polls > 0 then
		if not p_votePollWindow:isVisible() then
			showVotePollNotification()
		end
	else
		closePollIcon()
	end

	if p_votePollWindow.pollId then
		for i = 1, #p_polls do
			if p_polls[i].pollId == p_votePollWindow.pollId then
				return
			end
		end

		closeVotePollWindow()
	end
end

function getPollInformation()
	local pollInformation = {}

	pollInformation.days = tonumber(p_createPollWindowBody:getChildById("days"):getText()) or 0
	pollInformation.servers = {}

	for k, v in pairs(p_createPollWindow.servers) do
		if v.checked then
			table.insert(pollInformation.servers, v.name)
		end
	end

	pollInformation.clansDestinataries = {}

	for k, v in pairs(p_createPollWindow.clans) do
		if v.checked then
			table.insert(pollInformation.clansDestinataries, v.name:utf8lower())
		end
	end

	pollInformation.professionsDestinataries = {}

	for k, v in pairs(p_createPollWindow.professions) do
		if v.checked then
			table.insert(pollInformation.professionsDestinataries, v.name:utf8lower())
		end
	end

	pollInformation.languages = {}

	local titlePt = p_createPollWindowBody:getChildById("textTitlePt"):getText()
	local messagePt = p_createPollWindowBody:getChildById("textMessagePt"):getText()

	pollInformation.languages.pt = {
		title = titlePt,
		question = messagePt,
		options = {}
	}

	local titleEn = p_createPollWindowBody:getChildById("textTitleEn"):getText()
	local messageEn = p_createPollWindowBody:getChildById("textMessageEn"):getText()

	pollInformation.languages.en = {
		title = titleEn,
		question = messageEn,
		options = {}
	}

	local titleEs = p_createPollWindowBody:getChildById("textTitleEs"):getText()
	local messageEs = p_createPollWindowBody:getChildById("textMessageEs"):getText()

	pollInformation.languages.es = {
		title = titleEs,
		question = messageEs,
		options = {}
	}

	local options = p_createPollWindowBody:getChildById("options"):getChildren()

	for k, v in pairs(pollInformation.languages) do
		for ko, vo in pairs(options) do
			table.insert(pollInformation.languages[k].options, {
				vo[k],
				vo.type,
				vo.minValue,
				vo.maxValue,
				vo.defaultValue
			})
		end
	end

	pollInformation.minLevel = p_createPollWindowBody:getChildById("minLevel"):getValue()
	pollInformation.maxLevel = p_createPollWindowBody:getChildById("maxLevel"):getValue()
	pollInformation.minProfLevel = p_createPollWindowBody:getChildById("minProfLevel"):getValue()
	pollInformation.maxProfLevel = p_createPollWindowBody:getChildById("maxProfLevel"):getValue()
	pollInformation.surveyType = p_createPollWindowBody:getChildById("surveyType"):getCurrentOption().text

	local currentOption = p_manageStorage:getCurrentOption().text

	pollInformation.playerStoragesInformation = {}
	pollInformation.storageType = 0

	if currentOption == p_manageStoragesTypes[2] then
		local spawnName = p_npcStagePanel:rchild("npcStageSpawnName"):getText()
		local stageValue = p_npcStagePanel:rchild("npcStageValue"):getText()

		if #spawnName:gsub("%s+", "") == 0 or #stageValue:gsub("%s+", "") == 0 then
			displayErrorBox(tr("If you choose %s, then you must type a spawn name and a minimum value.", currentOption))

			return
		end

		pollInformation.playerStoragesInformation = {
			spawnName,
			stageValue
		}
		pollInformation.storageType = 1
	elseif currentOption == p_manageStoragesTypes[3] then
		local questValue = p_stringStoragePanel:rchild("questValue"):getText()
		local actionValue = p_stringStoragePanel:rchild("actionValue"):getText()
		local stageValue = p_stringStoragePanel:rchild("stageValue"):getText()
		local playerStorage = p_stringStoragePanel:rchild("playerStorageValue"):getText()

		if #questValue:gsub("%s+", "") == 0 or #actionValue:gsub("%s+", "") == 0 or #stageValue:gsub("%s+", "") == 0 or #playerStorage:gsub("%s+", "") == 0 then
			displayErrorBox(tr("If you choose %s, then you must type the quest, action, stage and a minimum value.", currentOption))

			return
		end

		pollInformation.playerStoragesInformation = {
			questValue,
			actionValue,
			stageValue,
			playerStorage
		}
		pollInformation.storageType = 2
	elseif currentOption == p_manageStoragesTypes[4] then
		local storageId = p_numberStoragePanel:rchild("numberStorageId"):getText()
		local storageIdValue = p_numberStoragePanel:rchild("numberStorageIdValue"):getText()

		if #storageId:gsub("%s+", "") == 0 or #storageIdValue:gsub("%s+", "") == 0 then
			displayErrorBox(tr("If you choose %s, then you must type a storage number and a minimum value.", currentOption))

			return
		end

		if not tonumber(storageId) then
			displayErrorBox(tr("If you choose %s, then the storage number must be a number.", currentOption))

			return
		end

		pollInformation.playerStoragesInformation = {
			storageId,
			storageIdValue
		}
		pollInformation.storageType = 3
	end

	return pollInformation
end

function confirmCreatePoll()
	local poll = getPollInformation()

	if not poll then
		return
	end

	local days = poll.days
	local servers = poll.servers
	local clansDestinataries = poll.clansDestinataries
	local professionsDestinataries = poll.professionsDestinataries
	local languages = poll.languages
	local minLevel = poll.minLevel
	local maxLevel = poll.maxLevel
	local minProfLevel = poll.minProfLevel
	local maxProfLevel = poll.maxProfLevel

	if days < 1 then
		displayErrorBox(tr("A poll must be available for at least 1 day."))

		return
	end

	if #servers < 1 then
		displayErrorBox(tr("You must select at least 1 server."))

		return
	end

	if #clansDestinataries < 1 then
		displayErrorBox(tr("You must select at least 1 clan."))

		return
	end

	if #professionsDestinataries < 1 then
		displayErrorBox(tr("You must select at least 1 profession."))

		return
	end

	if maxLevel < minLevel or maxProfLevel < minProfLevel then
		displayErrorBox(tr("The minimum level can't be higher than the maximum level."))

		return
	end

	for k, v in pairs(languages) do
		if string.len(v.title) == 0 then
			displayErrorBox(tr("You must fill title field in all languages."))

			return
		end

		if string.len(v.question) == 0 then
			displayErrorBox(tr("You must fill question field in all languages."))

			return
		end

		if #v.options < 2 then
			displayErrorBox(tr("There must be at least 2 options."))

			return
		end
	end

	local currentOption = p_manageStorage:getCurrentOption().text
	local playerStoragesInformation = {}
	local storageType = 0

	if currentOption == p_manageStoragesTypes[2] then
		local spawnName = p_npcStagePanel:rchild("npcStageSpawnName"):getText()
		local stageValue = p_npcStagePanel:rchild("npcStageValue"):getText()

		if #spawnName:gsub("%s+", "") == 0 or #stageValue:gsub("%s+", "") == 0 then
			displayErrorBox(tr("If you choose %s, then you must type a spawn name and a minimum value.", currentOption))

			return
		end

		playerStoragesInformation = {
			spawnName,
			stageValue
		}
		storageType = 1
	elseif currentOption == p_manageStoragesTypes[3] then
		local questValue = p_stringStoragePanel:rchild("questValue"):getText()
		local actionValue = p_stringStoragePanel:rchild("actionValue"):getText()
		local stageValue = p_stringStoragePanel:rchild("stageValue"):getText()
		local playerStorage = p_stringStoragePanel:rchild("playerStorageValue"):getText()

		if #questValue:gsub("%s+", "") == 0 or #actionValue:gsub("%s+", "") == 0 or #stageValue:gsub("%s+", "") == 0 or #playerStorage:gsub("%s+", "") == 0 then
			displayErrorBox(tr("If you choose %s, then you must type the quest, action, stage and a minimum value.", currentOption))

			return
		end

		playerStoragesInformation = {
			questValue,
			actionValue,
			stageValue,
			playerStorage
		}
		storageType = 2
	elseif currentOption == p_manageStoragesTypes[4] then
		local storageId = p_numberStoragePanel:rchild("numberStorageId"):getText()
		local storageIdValue = p_numberStoragePanel:rchild("numberStorageIdValue"):getText()

		if #storageId:gsub("%s+", "") == 0 or #storageIdValue:gsub("%s+", "") == 0 then
			displayErrorBox(tr("If you choose %s, then you must type a storage number and a minimum value.", currentOption))

			return
		end

		if not tonumber(storageId) then
			displayErrorBox(tr("If you choose %s, then the storage number must be a number.", currentOption))

			return
		end

		playerStoragesInformation = {
			storageId,
			storageIdValue
		}
		storageType = 3
	end

	local surveyType = p_createPollWindowBody:getChildById("surveyType"):getCurrentOption().text

	local function yes()
		createPoll(days, servers, languages, minLevel, maxLevel, minProfLevel, maxProfLevel, clansDestinataries, professionsDestinataries, surveyType, playerStoragesInformation, storageType)
	end

	g_game.displayYesNoBox(tr("You are going to create a poll, are you sure?"), yes, nil, true)
end

function createPoll(days, servers, languages, minLevel, maxLevel, minProfLevel, maxProfLevel, clans, professions, surveyType, storage, storageType)
	g_game.sendExtended(p_opCode, "create", days, servers, languages, minLevel, maxLevel, minProfLevel, maxProfLevel, clans, professions, surveyType, storage, storageType)
	closeCreatePollWindow()
end

function abortPoll()
	g_game.sendExtended(p_opCode, "abort")
end

function requestVote()
	local p = p_polls[1]

	if not p then
		return
	end

	showVotePollWindow(p.pollId, p.title, p.question, p.options, p.pollType)
	closePollIcon()
end

function addOption()
	local inputWidget, inputSpinBoxMinValue, inputSpinBoxMaxValue, labelSpinBoxDefaultValue, labelSpinBoxMin, labelSpinBoxMax, labelSpinBoxDefault

	local function callback(pt, en, es, comboBoxValue, minValue, maxValue, defaultValue)
		local optionsPanel = p_createPollWindowBody:getChildById("options")

		if comboBoxValue.data == "slider" and minValue == maxValue then
			displayErrorBox(tr("The minimum and maximum value of a slider can't be the same."))

			return
		end

		if comboBoxValue.data == "slider" and maxValue < minValue then
			displayErrorBox(tr("The minimum value of a slider can't be higher than the maximum."))

			return
		end

		if comboBoxValue.data == "slider" and maxValue < defaultValue or defaultValue < minValue then
			displayErrorBox(tr("The default value of a slider must be between the minimum and maximum values."))

			return
		end

		if en == "" or es == "" or pt == "" then
			displayErrorBox(tr("You must fill option field in all languages."))

			return
		end

		local label = e_styler:createWidget("PollOption", optionsPanel)

		label:setText(en .. " (" .. comboBoxValue.text .. ")")

		label.pt = pt
		label.en = en
		label.es = es
		label.type = comboBoxValue.data
		label.minValue = minValue
		label.maxValue = maxValue
		label.defaultValue = defaultValue

		p_createPollWindowBody:child("emptyOptionsLabel"):setVisible(false)
	end

	local inputBox = e_styler:createRootWidget("InputBox")

	inputBox:setText(tr("Add Option"))
	inputBox:setCallbacks(callback)
	inputBox:addLineEdit("PT", "", 1024)
	inputBox:addLineEdit("EN", "", 1024)
	inputBox:addLineEdit("ES", "", 1024)

	inputWidget = inputBox:addComboBox(tr("Options Type"), {
		{
			"CheckBox",
			"checkbox"
		},
		{
			"Slider",
			"slider"
		},
		{
			"LineEdit",
			"lineedit"
		}
	})
	labelSpinBoxMin = inputBox:addLabel(tr("Minimum"))
	inputSpinBoxMinValue = inputBox:addSpinBox(nil, 0, 100, 0, 1)
	labelSpinBoxMax = inputBox:addLabel(tr("Maximum"))
	inputSpinBoxMaxValue = inputBox:addSpinBox(nil, 0, 100, 0, 1)
	labelSpinBoxDefault = inputBox:addLabel(tr("Default"))
	inputSpinBoxDefaultValue = inputBox:addSpinBox(nil, 0, 100, 0, 1)

	inputBox:display()
end

function editOption(option)
	local inputWidget, inputSpinBoxMinValue, inputSpinBoxMaxValue, labelSpinBoxDefaultValue, labelSpinBoxMin, labelSpinBoxMax, labelSpinBoxDefault

	local function callback(pt, en, es, comboBoxValue, minValue, maxValue, defaultValue)
		if comboBoxValue.data == "slider" and minValue == maxValue then
			displayErrorBox(tr("The minimum and maximum value of a slider can't be the same."))

			return
		end

		if comboBoxValue.data == "slider" and maxValue < minValue then
			displayErrorBox(tr("The minimum value of a slider can't be higher than the maximum."))

			return
		end

		if comboBoxValue.data == "slider" and maxValue < defaultValue or defaultValue < minValue then
			displayErrorBox(tr("The default value of a slider must be between the minimum and maximum values."))

			return
		end

		if en == "" or es == "" or pt == "" then
			displayErrorBox(tr("You must fill option field in all languages."))

			return
		end

		option:setText(en .. " (" .. comboBoxValue.text .. ")")

		option.pt = pt
		option.en = en
		option.es = es
		option.type = comboBoxValue.data
		option.minValue = minValue
		option.maxValue = maxValue
		option.defaultValue = defaultValue
	end

	local inputBox = e_styler:createRootWidget("InputBox")

	inputBox:setText(tr("Edit Option"))
	inputBox:setCallbacks(callback)
	inputBox:addLineEdit("PT", option.pt, 1024)
	inputBox:addLineEdit("EN", option.en, 1024)
	inputBox:addLineEdit("ES", option.es, 1024)

	inputWidget = inputBox:addComboBox(tr("Options Type"), {
		{
			"CheckBox",
			"checkbox"
		},
		{
			"Slider",
			"slider"
		},
		{
			"LineEdit",
			"lineedit"
		}
	})

	inputWidget:setData(option.type)

	labelSpinBoxMin = inputBox:addLabel(tr("Minimum"))
	inputSpinBoxMinValue = inputBox:addSpinBox(nil, 0, 100, option.minValue, 1)
	labelSpinBoxMax = inputBox:addLabel(tr("Maximum"))
	inputSpinBoxMaxValue = inputBox:addSpinBox(nil, 0, 100, option.maxValue, 1)
	labelSpinBoxDefault = inputBox:addLabel(tr("Default"))
	inputSpinBoxDefaultValue = inputBox:addSpinBox(nil, 0, 100, option.defaultValue, 1)

	inputBox:display()
end

function removeOption(option)
	if option then
		option:destroy()

		local optionsPanel = p_createPollWindowBody:getChildById("options")

		p_createPollWindowBody:child("emptyOptionsLabel"):setVisible(not optionsPanel:hasChildren())
	end
end

function editServers()
	local function callback(...)
		local servers = {
			...
		}

		for i, v in pairs(servers) do
			p_createPollWindow.servers[i].checked = v
		end
	end

	local inputBox = e_styler:createRootWidget("InputBox")

	inputBox:setText(tr("Edit Servers"))
	inputBox:setCallbacks(callback)
	inputBox:addScrollableCheckBoxes(p_createPollWindow.servers)
	inputBox:setDestroyOnLoseFocus(true)
	inputBox:display()
end

function editClans()
	local function callback(...)
		local clans = {
			...
		}

		for i, v in pairs(clans) do
			p_createPollWindow.clans[i].checked = v
		end
	end

	local inputBox = e_styler:createRootWidget("InputBox")

	inputBox:setText(tr("Edit Clans"))
	inputBox:setCallbacks(callback)

	for k, v in pairs(p_createPollWindow.clans) do
		inputBox:addCheckBox(v.name, v.checked)
	end

	inputBox:setDestroyOnLoseFocus(true)
	inputBox:display()
end

function editProfessions()
	local function callback(...)
		local professions = {
			...
		}

		for i, v in pairs(professions) do
			p_createPollWindow.professions[i].checked = v
		end
	end

	local inputBox = e_styler:createRootWidget("InputBox")

	inputBox:setText(tr("Edit Professions"))
	inputBox:setCallbacks(callback)

	for k, v in pairs(p_createPollWindow.professions) do
		inputBox:addCheckBox(v.name, v.checked)
	end

	inputBox:setDestroyOnLoseFocus(true)
	inputBox:display()
end

function showCreatePollWindow(servers, clansDestinataries, professionDestinataries)
	p_createPollWindow.servers = {}
	p_createPollWindow.clans = {}
	p_createPollWindow.professions = {}

	for k, v in pairs(servers) do
		table.insert(p_createPollWindow.servers, {
			name = v.name,
			text = v.name,
			checked = v.checked
		})
	end

	for k, v in pairs(clansDestinataries) do
		table.insert(p_createPollWindow.clans, {
			checked = true,
			name = v:ucnonspaces()
		})
	end

	for k, v in pairs(professionDestinataries) do
		table.insert(p_createPollWindow.professions, {
			checked = true,
			name = v:ucnonspaces()
		})
	end

	local answerCombobox = p_createPollWindowBody:getChildById("surveyType")

	answerCombobox:clearOptions()

	for _, type in ipairs(p_surveyTypes) do
		answerCombobox:addOption(type)
	end

	p_manageStorage:clearOptions()

	for _, type in ipairs(p_manageStoragesTypes) do
		p_manageStorage:addOption(type)
	end

	p_createPollWindow:show()
	p_createPollWindow:raise()
	p_createPollWindow:focus()
end

function showVotePollWindow(pollId, title, question, options, pollType)
	p_votePollTable = {}
	p_votePollWindow.pollId = pollId
	p_votePollWindow.options = options
	p_votePollWindow.pollType = pollType

	p_votePollWindow:setText(title)

	local questionLabel = p_votePollWindow:getChildById("question")

	questionLabel:setHTML(pollType == "single" and question .. " (" .. tr("Choose only one") .. ")" or question)

	local optionsPanel = p_votePollWindow:getChildById("options")

	optionsPanel:destroyChildren()

	local label, widget

	if pollType == "multiple" or pollType == "all" then
		for k, v in pairs(options) do
			if v.type == "checkbox" then
				label = e_styler:createWidget("OptionsLabel", optionsPanel)

				label:setText(v.message)
				label:setTextPaddingRight(dpunittopixels("40sp"))

				widget = e_styler:createWidget("VoteCheckBox", label)
				widget.messageId = v.id
				widget.type = v.type

				table.insert(p_votePollTable, widget)
			elseif v.type == "slider" then
				label = e_styler:createWidget("OptionsLabel", optionsPanel)

				label:setText(v.message)
				label:setTextPaddingRight(dpunittopixels("140sp"))

				label.messageId = v.id
				widget = e_styler:createWidget("VoteSlider", label)

				widget:setMinimum(v.minValue)
				widget:setMaximum(v.maxValue)
				widget:setValue(v.defaultValue or (v.minValue + v.maxValue) / 2)

				widget.messageId = v.id
				widget.type = v.type

				table.insert(p_votePollTable, widget)
			elseif v.type == "lineedit" then
				label = e_styler:createWidget("OptionsLabel", optionsPanel)

				label:setText(v.message .. " (" .. tr("Type your answer below") .. ")")

				widget = e_styler:createWidget("VoteLineEdit", optionsPanel)
				widget.messageId = v.id
				widget.type = v.type

				table.insert(p_votePollTable, widget)
			end
		end
	elseif pollType == "single" then
		for k, v in pairs(options) do
			if v.type == "checkbox" then
				label = e_styler:createWidget("VotePollTextListLabel", optionsPanel)

				label:setText(v.message)

				label.messageId = v.id
				label.message = v.message
				label.type = v.type
			elseif v.type == "slider" then
				label = e_styler:createWidget("VotePollTextListLabel", optionsPanel)

				label:setText(v.message)
				label:setTextPaddingRight(dpunittopixels("140sp"))

				widget = e_styler:createWidget("VoteSlider", label)

				widget:setMinimum(v.minValue)
				widget:setMaximum(v.maxValue)
				widget:setValue(v.defaultValue or (v.minValue + v.maxValue) / 2)

				label.messageId = v.id
				label.message = v.message
				label.type = v.type
				label.widget = widget
			elseif v.type == "lineedit" then
				label = e_styler:createWidget("VotePollTextListLabel", optionsPanel)

				label:setText(v.message .. " (" .. tr("Type your answer below") .. ")")

				widget = e_styler:createWidget("VoteLineEdit", optionsPanel)
				label.messageId = v.id
				label.message = v.message
				label.type = v.type
				label.widget = widget
				widget.messageId = v.id
				widget.message = v.message
				widget.type = v.type
				widget.widget = widget
			end
		end
	end

	p_votePollWindow:rchild("vote"):setChecked(#p_polls > 1)
	p_votePollWindow:show()
	p_votePollWindow:raise()
	p_votePollWindow:focus()
end

function showVotePollNotification(params)
	params = params or {
		temporary = true,
		type = "poll",
		title = tr("Poll"),
		description = tr("We need your vote!")
	}

	if modules.game_notification.getNotification(params.type) then
		return
	end

	local notification = modules.game_notification.addNotificationId(params.type, tr("Poll"), tr("We need your vote!"), "xf080", false, requestVote)

	notification.params = params
end

function showPollIcon()
	p_pollIcon:show()
	p_pollIcon:raise()
end

function closeCreatePollWindow()
	p_createPollWindow:hide()
end

function closeVotePollWindow()
	p_votePollWindow.pollId = nil

	p_votePollWindow:hide()
end

function closePollIcon()
	p_pollIcon:hide()
end

function closeAll()
	p_polls = {}

	closeCreatePollWindow()
	closeVotePollWindow()
	closePollIcon()
end

function onChangeManageStorage(self, text, data)
	for config in ivalues(p_allStorageAndNpcStageWidgets) do
		config.widget:setVisible(config.type == text)
	end
end

function exportPoll()
	local poll = getPollInformation()

	if not poll then
		return
	end

	g_window.setClipboardText(cjson.encode(poll))
	UIMessageBox.displayOkBox("MessageBox", "xf129", tr("Poll configurations copied to your clipboard."))
end

function importPoll()
	local text = g_window.queryClipboardText()
	local poll = cjson.decode(text)

	p_createPollWindowBody:getChildById("days"):setValue(poll.days)

	for k, v in pairs(p_createPollWindow.servers) do
		v.checked = table.contains(poll.servers, v.name)
	end

	for k, v in pairs(p_createPollWindow.clans) do
		v.checked = table.contains(poll.clansDestinataries, v.name:utf8lower())
	end

	for k, v in pairs(p_createPollWindow.professions) do
		v.checked = table.contains(poll.professionsDestinataries, v.name:utf8lower())
	end

	local ptInfo = poll.languages.pt

	p_createPollWindowBody:getChildById("textTitlePt"):setText(ptInfo.title)
	p_createPollWindowBody:getChildById("textMessagePt"):setText(ptInfo.question)

	local enInfo = poll.languages.en

	p_createPollWindowBody:getChildById("textTitleEn"):setText(enInfo.title)
	p_createPollWindowBody:getChildById("textMessageEn"):setText(enInfo.question)

	local esInfo = poll.languages.es

	p_createPollWindowBody:getChildById("textTitleEs"):setText(esInfo.title)
	p_createPollWindowBody:getChildById("textMessageEs"):setText(esInfo.question)
	p_createPollWindowBody:getChildById("options"):destroyChildren()

	local optionsPanel = p_createPollWindowBody:getChildById("options")

	for k, v in pairs(poll.languages.en.options) do
		local label = e_styler:createWidget("PollOption", optionsPanel)

		label:setText(v[1] .. " (" .. v[2] .. ")")

		label.pt = poll.languages.pt.options[k][1]
		label.en = v[1]
		label.es = poll.languages.es.options[k][1]
		label.type = v[2]
		label.minValue = v[3]
		label.maxValue = v[4]
		label.defaultValue = v[5]
	end

	p_createPollWindowBody:child("emptyOptionsLabel"):setVisible(not optionsPanel:hasChildren())
	p_createPollWindowBody:getChildById("minLevel"):setValue(poll.minLevel)
	p_createPollWindowBody:getChildById("maxLevel"):setValue(poll.maxLevel)
	p_createPollWindowBody:getChildById("minProfLevel"):setValue(poll.minProfLevel)
	p_createPollWindowBody:getChildById("maxProfLevel"):setValue(poll.maxProfLevel)
	p_createPollWindowBody:getChildById("surveyType"):setCurrentOption(poll.surveyType)

	if poll.storageType then
		local storageType = p_manageStoragesTypes[poll.storageType + 1]

		p_manageStorage:setCurrentOption(storageType)

		if storageType == p_manageStoragesTypes[2] then
			p_npcStagePanel:rchild("npcStageSpawnName"):setText(poll.playerStoragesInformation[1])
			p_npcStagePanel:rchild("npcStageValue"):setText(poll.playerStoragesInformation[2])
		elseif storageType == p_manageStoragesTypes[3] then
			p_stringStoragePanel:rchild("questValue"):setText(poll.playerStoragesInformation[1])
			p_stringStoragePanel:rchild("actionValue"):setText(poll.playerStoragesInformation[2])
			p_stringStoragePanel:rchild("stageValue"):setText(poll.playerStoragesInformation[3])
			p_stringStoragePanel:rchild("playerStorageValue"):setText(poll.playerStoragesInformation[4])
		elseif storageType == p_manageStoragesTypes[4] then
			p_numberStoragePanel:rchild("numberStorageId"):setText(poll.playerStoragesInformation[1])
			p_numberStoragePanel:rchild("numberStorageIdValue"):setText(poll.playerStoragesInformation[2])
		end
	end

	UIMessageBox.displayOkBox("MessageBox", "xf129", tr("Poll configurations imported from your clipboard."))
end
