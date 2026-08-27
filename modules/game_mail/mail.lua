-- chunkname: @/assets/modules/game_mail/mail.klua

local _onReceiveOpCode, _populateMails, _parseReceivedData, _createMail, _setupMail, _setupMailInformation, _sendReadMail, _showMailInformation, _setupMailRewards, _updateMail, _updateMailsToClaim, _updateDeletedMails, _getTopMenuButton, _activateTopMenuButton, _deactivateTopMenuButton, p_mainWindow
local p_mails = {}
local p_mailsIdsMapping = {}
local p_mailsToClaim = {}
local p_opCode = AdditionalExtendedIds.Mail

function init()
	e_styler = g_styler:fork("mail")
	p_mainWindow = e_styler:createWidget("MailWindow", g_gameRootPanel)

	g_game.handleExtended(p_opCode, _onReceiveOpCode)

	e_guarder = guarder.new(p_mainWindow)

	e_guarder:connect(g_game, "onGameEnd", onGameEnd)
	e_guarder:connect(modules.game_notification, "onNotificationReceive", onNotificationReceive)
	p_mainWindow:bindKeyPress("Up", function()
		e_mailsPanel:focusPreviousChild(FocusReason.Keyboard)
	end)
	p_mainWindow:bindKeyPress("Down", function()
		e_mailsPanel:focusNextChild(FocusReason.Keyboard)
	end)
end

function terminate()
	g_game.unhandleExtended(p_opCode, _onReceiveOpCode)
	e_guarder:destroy()
end

function open()
	g_game.sendExtended(p_opCode, {
		action = "request-mails"
	})
end

function onGameEnd()
	_deactivateTopMenuButton()
	close()
end

function close()
	_getTopMenuButton():off()
	p_mainWindow:hide()
end

function toggle()
	if p_mainWindow:isVisible() then
		close()
	else
		open()
	end
end

function _onReceiveOpCode(params)
	local action = params.action

	if action == "mails-startdata" then
		p_mails = {}
		p_mailsToClaim = {}
		p_mailsIdsMapping = {}
	elseif action == "mails-data" then
		_parseReceivedData(params.mails)
	elseif action == "mails-finishdata" then
		_parseReceivedData(params.mails)
		table.sort(p_mails, function(a, b)
			return a.publishTime > b.publishTime
		end)
		_populateMails()
	elseif action == "update-mails" then
		for mail in ivalues(params.mails) do
			_updateMail(mail.mailId, mail.mailConfig)
		end

		_updateMailsToClaim(params.mails)
	elseif action == "delete-mails" then
		_updateDeletedMails(params.mails)
	elseif action == "update-unread-mails" then
		if params.hasUnreadMails then
			_activateTopMenuButton()
		else
			_deactivateTopMenuButton()
		end
	elseif action == "reopen" and p_mainWindow:isVisible() then
		open()
	end
end

function _parseReceivedData(mails)
	for mail in ivalues(mails) do
		table.insert(p_mails, mail)

		p_mailsIdsMapping[mail.id] = mail
	end
end

function _populateMails()
	e_mailsPanel:destroyChildren()
	p_mainWindow:raiseActivate()
	_getTopMenuButton():on()
	e_cleanAllButton:enable()

	if table.empty(p_mails) then
		_showMailInformation(false)

		return
	end

	for mail in ivalues(p_mails) do
		_createMail(mail)

		if not mail.hasCollected and mail.rewards then
			p_mailsToClaim[mail.id] = true
		end
	end

	e_claimAllButton:setEnabled(not table.empty(p_mailsToClaim))

	local child = e_lastFocusedMail and e_mailsPanel:getChildById("mail_" .. e_lastFocusedMail) or e_mailsPanel:getFirstChild()

	e_mailsPanel:focusChild(child, FocusReason.Other)
end

function _createMail(mail)
	local panel = e_styler:createWidget("MailPlaceholder", e_mailsPanel, "mail_" .. mail.id)

	panel.mail = mail
end

function _setupMail(panel)
	local mail = panel.mail

	panel:setChanged(not mail.hasRead)

	local formatedDate = gameutil.getFormatedDateByTime(mail.publishTime)

	panel:rchild("dateLabel"):setText(formatedDate.numberDate)
	panel:rchild("senderLabel"):setText(mail.sender)

	local titleLabel = panel:rchild("titleLabel")

	if gameutil.formatWidgetTextWithDots(titleLabel, mail.title) then
		connect(titleLabel, "onGeometryChange", function()
			gameutil.formatWidgetTextWithDots(titleLabel, mail.title)
		end)
	end

	local leftDaysLabel = panel:rchild("leftDaysLabel")
	local text = mail.daysLeft == 0 and leftDaysLabel.baseTextExpiresSoon or string.format(leftDaysLabel.baseText, mail.daysLeft)

	leftDaysLabel:setChecked(mail.daysLeft <= 3)
	leftDaysLabel:setText(text)
	panel:rchild("attachmentsIcon"):setVisible(mail.rewards)
	panel:rchild("exclusiveIcon"):setVisible(mail.isExclusive)
end

function _setupMailInformation(mail)
	local panel = e_mailInformationPanel

	e_attachmentsPanel:destroyChildren()
	e_mailDescriptionScrollBar:reset()
	panel:rchild("mailTitleInformationLabel"):setText(mail.title)

	local formatedDate = gameutil.getFormatedDateByTime(mail.publishTime)

	panel:rchild("mailDateInformationLabel"):setText(formatedDate.stringDate)
	panel:rchild("mailSenderInformationLabel"):setText(mail.sender)
	panel:rchild("mailInformationExclusiveIcon"):setVisible(mail.isExclusive)

	local descriptionLabel = panel:rchild("mailDescriptionLabel")

	descriptionLabel:clearText()
	descriptionLabel:setHeight(1)
	descriptionLabel:setHTML(mail.message)

	local claimButton = panel:rchild("claimButton")

	claimButton:setVisible(mail.rewards)
	claimButton:setEnabled(not mail.hasCollected)
	e_attachmentsLabelLabel:setVisible(mail.rewards)
	e_attachmentsPanel:setVisible(mail.rewards)

	if mail.rewards then
		_setupMailRewards(mail.rewards, mail.hasCollected)
	end
end

function _setupMailRewards(rewards, claimed)
	local rewardsPanel = e_attachmentsPanel

	rewardsPanel:setOn(claimed)

	if rewards.pokemons then
		for pokemon in ivalues(rewards.pokemons) do
			local widget = e_styler:createWidget("AttachmentReward", rewardsPanel)
			local isUnique = pokemon.unique

			widget:check()
			widget:rchild("image"):setImageSource(gameutil.getPokeImage(pokemon.pokedexId, pokemon.shinyId))

			local tooltip = pokemon.name:ucnonspaces()

			if isUnique then
				tooltip = string.format("%s (%s)", tooltip, tr("Unique item"))
			end

			widget:setTooltip(tooltip)
			widget:setChanged(isUnique)
		end
	end

	if rewards.items then
		for item in ivalues(rewards.items) do
			local widget = e_styler:createWidget("AttachmentReward", rewardsPanel)
			local itemWidget = widget:rchild("item")
			local isUnique = item.unique

			widget:setChanged(isUnique)
			widget:uncheck()
			itemWidget:setItemId(item.itemId)

			local realItem = itemWidget:getItem()

			if realItem:isStackable() then
				itemWidget:setItemCount(item.amount)
			elseif item.amount > 1 then
				itemWidget:setOwnCount(item.amount)
			end

			local tooltip = string.format("%sx %s", item.amount, item.name)

			if isUnique then
				tooltip = string.format("%s (%s)", tooltip, tr("Unique item"))
			end

			widget:setTooltip(tooltip)
		end
	end

	if rewards.experience then
		for experience in ivalues(rewards.experience) do
			local widget = e_styler:createWidget("AttachmentReward", rewardsPanel)

			widget:check()
			widget:rchild("image"):setImageSource(experience.type == 0 and "/assets/images_ui/game/exp" or "/assets/images_ui/game/expnw")
			widget:setTooltip(tr(experience.value) .. (experience.type == 0 and " XP" or " NW XP"))
		end
	end

	if rewards.bonuses then
		for bonus in ivalues(rewards.bonuses) do
			local widget = e_styler:createWidget("AttachmentReward", rewardsPanel)
			local itemWidget = widget:rchild("item")

			widget:uncheck()
			itemWidget:setItemId(bonus.itemId)

			local tooltip

			if bonus.message then
				tooltip = bonus.message
			else
				tooltip = string.format("%s (%s)", bonus.name, gameutil.convertTime(bonus.value))
			end

			local days, hours, min = gameutil.getTimeSplit(bonus.value)
			local totalDurationInMinutes = days * 24 * 60 + hours * 60 + min
			local bonusDurationWidget = widget:rchild("bonusDuration")

			bonusDurationWidget:setText(string.format("%s%s", totalDurationInMinutes, tr("min___minutes")))
			bonusDurationWidget:change()
			itemWidget:change()
			widget:setTooltip(tooltip)
		end
	end
end

function onMailFirstDraw(self)
	self:setLayoutUpdatesEnabled(false)
	self:mergeStyle(e_styler:getStyle("Mail"))

	local dummy = e_styler:createWidget("Mail")

	dummy:getLayout():disableUpdates()

	for child in ivalues(dummy:getChildren()) do
		child:setParent(self, true)
	end

	dummy:destroy()
	_setupMail(self)

	self.firstDrawDone = true

	self:setLayoutUpdatesEnabled(true)
end

function onChangeMail(focus)
	if not focus or not focus.mail then
		_showMailInformation(false)

		return
	end

	_showMailInformation(true)

	local mail = focus.mail

	e_lastFocusedMail = mail.id

	if not mail.rewards and not mail.hasRead then
		_sendReadMail(mail.id)
	end

	_setupMailInformation(mail)
end

function _sendReadMail(mailId)
	g_game.sendExtended(p_opCode, {
		action = "read-mail",
		mailId = mailId
	})
end

function _showMailInformation(show)
	e_mailInformationPanel:setVisible(show)
	e_mailClearInformationPanel:setVisible(not show)

	if not show then
		e_cleanAllButton:disable()
		e_claimAllButton:disable()
	else
		e_claimAllButton:setEnabled(not table.empty(p_mailsToClaim))
		e_cleanAllButton:enable()
	end
end

function claimRewards(allMails)
	local yesCallback, hasBonusAsReward

	if allMails then
		local mails = {}

		for mailId in pairs(p_mailsToClaim) do
			table.insert(mails, mailId)
		end

		function yesCallback()
			g_game.sendExtended(p_opCode, {
				action = "claim-mails",
				claimAll = true,
				mails = mails
			})
		end
	elseif e_lastFocusedMail then
		function yesCallback()
			g_game.sendExtended(p_opCode, {
				action = "claim-mails",
				mails = {
					e_lastFocusedMail
				}
			})
		end

		local mail = p_mailsIdsMapping[e_lastFocusedMail]

		hasBonusAsReward = mail and mail.rewards and mail.rewards.bonuses
	end

	if yesCallback then
		if hasBonusAsReward then
			g_game.displayYesNoBox(tr("This mail includes a bonus that will be instantly activated when you claim it. Are you sure you want to collect the attachments for this character?"), yesCallback, nil, true, nil, nil, nil, 5)
		else
			g_game.displayYesNoBox(tr("Are you sure you want to collect attachments on this character?"), yesCallback, nil, true)
		end
	end
end

function _updateMail(mailId, mail)
	if e_lastFocusedMail == mailId and e_mailInformationPanel:isVisible() then
		_setupMailInformation(mail)
	end

	local mailWidget = e_mailsPanel:getChildById("mail_" .. mailId)

	if mailWidget then
		mailWidget.mail = mail

		if mailWidget.firstDrawDone then
			_setupMail(mailWidget)
		end
	end

	p_mailsIdsMapping[mailId] = mail

	for i, internalMail in ipairs(p_mails) do
		if internalMail.id == mailId then
			p_mails[i] = mail

			break
		end
	end
end

function _updateMailsToClaim(mails)
	for mail in ivalues(mails) do
		p_mailsToClaim[mail.mailId] = nil
	end

	e_claimAllButton:setEnabled(not table.empty(p_mailsToClaim))
end

function _updateDeletedMails(mails)
	for mailId in ivalues(mails) do
		local child = e_mailsPanel:getChildById("mail_" .. mailId)

		if child then
			local index = child:getIndex()
			local isCurrentFocusedChild = e_mailsPanel:getFocusedChild() == child

			child:destroy()

			if isCurrentFocusedChild then
				local nextChildToFocus = e_mailsPanel:getChildByIndex(index) or e_mailsPanel:getChildByIndex(index - 1)

				if nextChildToFocus then
					e_mailsPanel:focusChild(nextChildToFocus)
				end
			end

			p_mailsIdsMapping[mailId] = nil

			for i = #p_mails, 1, -1 do
				if p_mails[i].id == mailId then
					table.remove(p_mails, i)

					break
				end
			end
		end
	end
end

function deleteMails(readMails)
	local message, yesCallback

	if readMails then
		local readMails = {}

		for mail in ivalues(p_mails) do
			if mail.hasRead then
				table.insert(readMails, mail.id)
			end
		end

		message = tr("Are you sure you want to delete all read mails?")

		function yesCallback()
			g_game.sendExtended(p_opCode, {
				action = "delete-mails",
				mails = readMails
			})
		end
	else
		message = tr("Are you sure you want to delete mail: \"%s\"?", p_mailsIdsMapping[e_lastFocusedMail].title)

		function yesCallback()
			g_game.sendExtended(p_opCode, {
				action = "delete-mails",
				mails = {
					e_lastFocusedMail
				}
			})
		end
	end

	if yesCallback and message then
		g_game.displayYesNoBox(message, yesCallback, nil, true)
	end
end

function _getTopMenuButton()
	return modules.game_topmenu.getButton("mailButton")
end

function _activateTopMenuButton()
	modules.game_topmenu.activateIcon("mailButton")
end

function _deactivateTopMenuButton()
	modules.game_topmenu.deactivateIcon("mailButton")
end

function onNotificationReceive(params)
	if params.type ~= "new-mail" then
		return
	end

	addMailNotification(params)

	return true
end

function addMailNotification(params)
	local widget = modules.game_notification.getNotification(params.type)

	if widget then
		widget:dismiss(true)
	end

	widget = modules.game_notification.addNotificationId(params.type, params.title, params.description, params.icon, params.duration, function()
		e_lastFocusedMail = params.mailId

		open()
	end)

	_activateTopMenuButton()

	widget.params = params
end
