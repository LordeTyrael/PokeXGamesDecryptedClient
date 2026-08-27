-- chunkname: @/assets/modules/game_report/report.klua

local console = modules.game_console
local p_opcode = AdditionalExtendedIds.Report
local p_opcodeEval = AdditionalExtendedIds.ReportEval
local p_categories = {}
local p_lang, p_alertWindow, p_reportWindow, p_categoryWindow, p_reportFeedbackWindow, p_checkBoxesPanel, p_checkBoxesGroup
local p_reportDisabled = false
local p_reportEvalWindow, p_starsPanel
local p_selectedStars = 0
local p_starsToReason = 3
local p_minReasonLength = 10
local p_silenceReasons = {}

function init()
	p_lang = tostring(modules.locales.getName())
	e_styler = g_styler:fork("report")

	e_styler:import("eval")
	e_styler:import("report_feedback")

	p_reportWindow = e_styler:createWidget("ReportWindow", g_gameRootPanel)

	local comboBox = p_reportWindow:rchild("reasonComboBox")

	connect(comboBox, "onOptionEdit", onReasonEdit)

	p_categoryWindow = e_styler:createWidget("ReasonsWindow", g_gameRootPanel)
	p_reportEvalWindow = e_styler:createWidget("ReportEvalWindow", g_gameRootPanel)
	p_starsPanel = p_reportEvalWindow:rchild("starsPanel")
	p_reportFeedbackWindow = e_styler:createWidget("ReportFeedbackWindow", g_gameRootPanel)
	p_checkBoxesPanel = p_reportFeedbackWindow:rchild("feedbackCheckBoxes")
	p_checkBoxesGroup = UIRadioGroup.create()

	for child in ivalues(p_checkBoxesPanel:getChildren()) do
		p_checkBoxesGroup:addWidget(child)
	end

	p_checkBoxesGroup:setCanDeselect(true)

	e_guarder = guarder.new(p_reportWindow, p_categoryWindow, p_reportEvalWindow, p_reportFeedbackWindow)
	e_guarderEvents = guarder.new()

	g_game.handleExtended(p_opcode, onReceiveOpcode)
	g_game.handleExtended(p_opcodeEval, onReceiveOpcodeEval)
	e_guarder:connect(g_game, "onGameEnd", hideAll)
	e_guarder:connect(modules.game_notification, "onNotificationReceive", onNotificationReceive)
end

function terminate()
	removeEvalNotification()
	g_game.unhandleExtended(p_opcode, onReceiveOpcode)
	g_game.unhandleExtended(p_opcodeEval, onReceiveOpcodeEval)
	e_guarder:destroy()
end

function showAlertWindow()
	if p_reportWindow:isVisible() then
		return
	end

	if console.isRuleViolationReportOpen() then
		local messageBox = UIMessageBox.displayOkBox("MessageBox", "xf071", tr("A report is already being processed."))

		messageBox:setDestroyOnLoseFocus(true)

		return
	end

	if p_reportDisabled then
		local messageBox = UIMessageBox.displayOkBox("MessageBox", "xf071", tr("The reporting system is currently unavailable. Please try again later."))

		messageBox:setDestroyOnLoseFocus(true)

		return
	end

	showReportWindow()
end

function hideAlertWindow()
	if p_alertWindow then
		p_alertWindow:hide()
	end
end

function showReportWindow()
	if console.isRuleViolationReportOpen() then
		return
	end

	local comboBox = p_reportWindow:rchild("reasonComboBox")

	onReasonEdit(comboBox)
	p_reportWindow:show()
	p_reportWindow:raise()
	p_reportWindow:focus()
end

function hideReportWindow()
	p_reportWindow:hide()
end

function showCategoriesWindow()
	local textList = p_categoryWindow:rchild("reasonsList")

	textList:destroyChildren()

	local list = {}

	table.insert(list, {
		id = 0,
		text = tr("Root")
	})

	local addChildren

	function addChildren(spaces, id)
		for _, category in ipairs(p_categories) do
			if category.parentId == id then
				table.insert(list, {
					text = spaces .. getLangText(category.title),
					id = category.id,
					data = category
				})
				addChildren(spaces .. "  ", category.id)
			end
		end
	end

	if #list == 0 then
		addChildren("", 0)
	else
		addChildren("  ", 0)
	end

	for _, category in ipairs(list) do
		local label = e_styler:createWidget("ReasonsListLabel", textList)

		label:setText(category.text)

		label.categoryId = category.id
		label.category = category.data

		if category.id == 0 then
			label:child("remove"):disable()
			label:child("edit"):disable()
		end
	end

	hideReportWindow()
	p_categoryWindow:show()
	p_categoryWindow:raise()
	p_categoryWindow:focus()
end

function removeCategory(widget)
	g_game.displayYesNoBox(tr("Are you sure you want to remove this category?"), function()
		g_game.sendExtended(p_opcode, "remove", widget.categoryId)
	end, nil, true)
end

function editCategory(widget, sub)
	hideCategoriesWindow()

	local action = "edit"
	local windowTitle = tr("Edit category")

	if not widget or sub then
		action = "create"
		windowTitle = tr("New category")
	end

	local inputBox = e_styler:createWidget("InputBox", g_gameRootPanel)

	inputBox:setWidth("600sp")
	inputBox:setText(windowTitle)
	inputBox:setCallbacks(function(tPT, mPT, tEN, mEN, tES, mES)
		g_game.sendExtended(p_opcode, action, widget and widget.categoryId or nil, tEN, tPT, tES, mEN, mPT, mES)
	end, showCategoriesWindow)

	local category = not sub and widget and widget.category or nil

	inputBox:addLineEdit(tr("Title PT") .. ":", category and category.title[1] or "", 250)
	inputBox:addTextEdit(tr("Message PT") .. ":", category and category.message[1] or "", 4000, 3)
	inputBox:addLineEdit(tr("Title EN") .. ":", category and category.title[0] or "", 250)
	inputBox:addTextEdit(tr("Message EN") .. ":", category and category.message[0] or "", 4000, 3)
	inputBox:addLineEdit(tr("Title ES") .. ":", category and category.title[2] or "", 250)
	inputBox:addTextEdit(tr("Message ES") .. ":", category and category.message[2] or "", 4000, 3)
	inputBox:display()
end

function hideCategoriesWindow(showReport)
	p_categoryWindow:hide()

	if showReport then
		showReportWindow()
	end
end

function hideAll()
	p_categories = {}
	p_reportDisabled = false

	hideAlertWindow()
	hideReportWindow()
	hideReportEval()
	removeEvalNotification()
end

function onReceiveOpcode(params)
	local action = params.action

	if action == "categories" then
		if params.first then
			p_categories = {}
		end

		for _, category in ipairs(params.data) do
			table.insert(p_categories, category)
		end

		table.sort(p_categories, function(a, b)
			return a.id < b.id
		end)

		if p_categoryWindow:isVisible() then
			showCategoriesWindow()
		end
	elseif action == "isGM" then
		p_reportWindow:rchild("editButton"):setVisible(params.isGM)
	elseif action == "silenceReasons" then
		g_localPlayer:setIsTutor(true)

		p_silenceReasons = {}

		for reason in ivalues(params.reasons) do
			table.insert(p_silenceReasons, {
				reason
			})
		end
	elseif action == "report-disabled" then
		p_reportDisabled = params.disabled
	elseif action == "tutor-alert" then
		tutorAlert(params.channels, params.messages)
	end
end

function onReceiveOpcodeEval(params)
	if params.action == "open" then
		addEvalNotification()
	end
end

function onNotificationReceive(params)
	if params.type ~= "report" then
		return
	end

	addEvalNotification(params)

	return true
end

function onReasonEdit(combobox, text, data)
	local parentId = 0
	local hasChildren = false
	local textEdit = p_reportWindow:rchild("detailsText")

	textEdit:clearText()
	textEdit:setHeight(1)
	textEdit:setHTML(tr("Please select a reason."))

	local contactButton = p_reportWindow:rchild("contactButton")

	contactButton:disable()

	local reportDescription = p_reportWindow:rchild("reportDescription")

	reportDescription:clearText()
	reportDescription:disable()

	if data == "ignore" then
		return
	elseif text == tr("Back") then
		parentId = data.parentId
		hasChildren = true
	elseif data then
		parentId = data.id

		for _, category in ipairs(p_categories) do
			if category.parentId == data.id then
				hasChildren = true

				break
			end
		end

		if not hasChildren then
			contactButton:enable()
			textEdit:setHTML(getLangText(data.message))
			reportDescription:enable()
		end
	else
		hasChildren = true
	end

	if hasChildren then
		combobox:clearOptions()
		combobox:addOption(tr("Select a reason"), "ignore", nil, true)

		local backCategory

		for _, category in ipairs(p_categories) do
			if category.parentId == parentId then
				combobox:addOption(getLangText(category.title), category)
			elseif category.id == parentId then
				backCategory = category
			end
		end

		if backCategory then
			combobox:addOption(tr("Back"), backCategory)
		end

		if data then
			UIComboBox.onMouseDown(combobox, {
				x = 0,
				y = 0
			}, MouseButton.Left)
		end
	end
end

function sendReport()
	local reasonData = p_reportWindow:rchild("reasonComboBox"):getCurrentOption().data
	local reason = p_reportWindow:rchild("reasonComboBox"):getText()
	local reportDescription = p_reportWindow:rchild("reportDescription"):getText()

	if reportDescription == "" or reason == tr("Select a reason") then
		g_game.displayErrorBox(tr("You need to select a reason and write a description in the report."))

		return
	end

	reportDescription = reportDescription:gsub("\n\n+", "\n")

	if p_reportDisabled then
		local messageBox = UIMessageBox.displayOkBox("MessageBox", "xf071", tr("The reporting system is currently unavailable. Please try again later."))

		messageBox:setDestroyOnLoseFocus(true)

		return
	end

	local messageBox = UIMessageBox.displayYesNoBox("MessageBox", "xf128", tr("Are you sure you want to submit your report?"), function()
		console.openPlayerReportRuleViolationChannel(reason, reportDescription, reasonData.id)
		hideReportWindow()
	end)

	messageBox:setDestroyOnLoseFocus(true)
end

function getLangText(t)
	if p_lang == "en-US" then
		return t[0]
	elseif p_lang == "pt-BR" then
		return t[1]
	elseif p_lang == "es-419" then
		return t[2]
	elseif p_lang == "pl-PL" then
		return t[0]
	else
		return t[0]
	end
end

function addEvalNotification(params)
	params = params or {
		type = "report",
		temporary = true,
		title = tr("Report"),
		description = tr("Evaluate our service!")
	}

	local notification = modules.game_notification.getNotification(params.type)

	if notification then
		notification:dismiss(true)
	end

	notification = modules.game_notification.addNotificationId(params.type, params.title, params.description, "xf005", false, showReportEval)
	notification.params = params
end

function removeEvalNotification()
	local notification = modules.game_notification.getNotification("report")

	if notification then
		notification:dismiss(true)
	end
end

function hideReportEval(fromUser)
	p_reportEvalWindow:hide()

	if fromUser then
		g_game.sendExtended(p_opcodeEval, "cancel")
	end
end

function showReportEval()
	selectStars()
	p_reportEvalWindow:raiseActivate()
end

function sendReportEval()
	if p_selectedStars < 1 or p_selectedStars > 5 then
		g_game.displayErrorBox(tr("Please select a rating from 1 to 5 stars."))

		return
	end

	local function yes()
		if p_selectedStars <= p_starsToReason then
			showReportFeedbackWindow()
		else
			g_game.sendExtended(p_opcodeEval, "evaluate", "", p_selectedStars)
		end

		hideReportEval()
	end

	g_game.displayYesNoBox(tr("You have selected a %s-star rating. Do you intend to keep it?", p_selectedStars), yes, nil, true)
end

function showReportFeedbackWindow()
	p_checkBoxesGroup:clearSelected()
	p_reportFeedbackWindow:rchild("feedbackText"):clearText()
	p_reportFeedbackWindow:raiseActivate()
end

function submitFeedback()
	local text = string.trim(p_reportFeedbackWindow:rchild("feedbackText"):getText())
	local selectedWidget = p_checkBoxesGroup:getSelectedWidget()
	local feedbackString = ""

	if text ~= "" or selectedWidget then
		feedbackString = string.format("Reason: %s - Feedback: %s", selectedWidget and selectedWidget.originalText or "", text)
	end

	local function yes()
		g_game.sendExtended(p_opcodeEval, "evaluate", feedbackString, p_selectedStars)
		p_reportFeedbackWindow:hide()
		UIMessageBox.displayOkBox("MessageBox", "xf00c", tr("Your feedback has been submitted. Thank you for your support!"))
	end

	g_game.displayYesNoBox(tr("Are you sure you want to submit your feedback?"), yes, nil, true)
end

function cancelFeedback()
	local function yes()
		g_game.sendExtended(p_opcodeEval, "evaluate", "", p_selectedStars)
		p_reportFeedbackWindow:hide()
	end

	g_game.displayYesNoBox(tr("Are you sure you do not want to share any comments, suggestions, or concerns?"), yes, nil, true)
end

function updateStars(star, count, hovered)
	if not hovered then
		count = p_selectedStars
	else
		e_guarderEvents:releaseAll()
	end

	local stars = star:getParent():getChildren()

	for i, istar in ipairs(stars) do
		if hovered then
			istar:setOn(i <= count)
		else
			e_guarderEvents:scheduleEvent(function()
				istar:setOn(i <= count)
			end, 10)
		end
	end
end

function selectStars(count)
	p_selectedStars = count or 0
end

function tutorBan(player, reason, message, channel)
	local inputBox = e_styler:createWidget("InputBox", g_gameRootPanel)

	inputBox:setText(tr("Tutor Ban"))
	inputBox:setWidth("500sp")

	local detailsLineEdit

	local function onReasonChange(combobox, text, data)
		if detailsLineEdit then
			detailsLineEdit:setEnabled(text == p_silenceReasons[#p_silenceReasons][1])
		end
	end

	local namesLineEdit = inputBox:addLineEdit(tr("Names"), player)

	namesLineEdit:setPlaceholder("Player 1;Player 2;Player 3...")

	if player then
		namesLineEdit:disable()
	end

	local reasonComboBox = inputBox:addComboBox(tr("Reason"), p_silenceReasons, onReasonChange)

	detailsLineEdit = inputBox:addLineEdit(tr("Details"))

	detailsLineEdit:setPlaceholder(tr("Reason in English"))

	local messageLineEdit = inputBox:addLineEdit(tr("Message"), message)

	messageLineEdit:disable()

	if reason then
		reasonComboBox:setCurrentOption(p_silenceReasons[#p_silenceReasons][1])
		detailsLineEdit:setText(reason)
	else
		detailsLineEdit:disable()
	end

	local function okCallback()
		local names = namesLineEdit:getText():explode(";")
		local currentIndex = reasonComboBox:getCurrentIndex()
		local reason = currentIndex
		local details

		if currentIndex == #p_silenceReasons then
			details = detailsLineEdit:getText()
		end

		for name in ivalues(names) do
			g_game.sendExtended(p_opcode, "silence", {
				player = name,
				reason = reason,
				message = message,
				details = details,
				channel = channel
			})
		end

		e_guarder:remove(inputBox)
	end

	local function cancelCallback()
		e_guarder:remove(inputBox)
	end

	inputBox:setCallbacks(okCallback, cancelCallback)
	inputBox:display()
	e_guarder:acquire(inputBox)
end

function tutorAlert(channels, messages)
	local inputBox = e_styler:createWidget("InputBox", g_gameRootPanel)

	inputBox:setText(tr("Send Alert Message"))
	inputBox:setWidth("500sp")

	local messagePreviewLabel

	local function onMessageChange(combobox, text, data)
		messagePreviewLabel:setText(data)
	end

	local channelComboBox = inputBox:addComboBox(tr("Channel"), channels)
	local messageComboBox = inputBox:addComboBox(tr("Alert Message"), messages, onMessageChange)

	messagePreviewLabel = inputBox:addLabel(messages[1][2])

	messagePreviewLabel:setMinimumHeight("60sp")

	local function okCallback()
		local channel = channelComboBox:getCurrentIndex()
		local message = messageComboBox:getCurrentIndex()

		g_game.sendExtended(p_opcode, "alert", channel, message)
		e_guarder:remove(inputBox)
	end

	local function cancelCallback()
		e_guarder:remove(inputBox)
	end

	inputBox:setCallbacks(okCallback, cancelCallback)
	inputBox:display()
	e_guarder:acquire(inputBox)
end

function openReport(text, categoryId)
	g_game.sendExtended(p_opcode, "open", text, categoryId)
end
