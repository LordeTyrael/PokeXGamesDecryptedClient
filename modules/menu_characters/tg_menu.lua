-- chunkname: @/assets/modules/menu_characters/tg_menu.klua

TGMenuState = {
	ConfirmTicket = 2,
	SelectTicket = 1,
	Advertising = 0,
	Finished = 3
}
TG_EDITION = 29

local p_tickets = {
	{
		internalId = 15,
		price = 20,
		warnBenefits = true,
		id = "rookieTicket",
		name = "Rookie Ticket",
		selectButtonImage = "/assets/images_ui/button_purple",
		image = "images/rookie",
		benefits = {
			{
				checked = true,
				text = tr("Character on TG %s server", TG_EDITION)
			},
			{
				checked = true,
				text = tr("Tournament %s outfit for your account", TG_EDITION)
			},
			{
				on = true,
				checked = true,
				text = tr("Segway (exclusive to TG server)")
			},
			{
				on = true,
				checked = true,
				text = tr("1 Single use reset")
			},
			{
				checked = false,
				text = tr("Pokémon available in Premier Ball")
			},
			{
				checked = false,
				text = tr("Global Tournament %s TV Camera", TG_EDITION)
			}
		}
	},
	{
		internalId = 30,
		price = 40,
		warnBenefits = true,
		id = "trainerTicket",
		name = "Trainer Ticket",
		selectButtonImage = "/assets/images_ui/button_pink",
		image = "images/trainer",
		benefits = {
			{
				checked = true,
				text = tr("Character on TG %s server", TG_EDITION)
			},
			{
				checked = true,
				text = tr("Tournament %s outfit for your account", TG_EDITION)
			},
			{
				on = true,
				checked = true,
				text = tr("Segway (exclusive to TG server)")
			},
			{
				on = true,
				checked = true,
				text = tr("6 Single use reset")
			},
			{
				checked = false,
				text = tr("Pokémon available in Premier Ball")
			},
			{
				checked = false,
				text = tr("Global Tournament %s TV Camera", TG_EDITION)
			}
		}
	},
	{
		internalId = 50,
		price = 60,
		selectButtonImage = "/assets/images_ui/button_orange",
		id = "premiumTicket",
		name = "Premium Ticket",
		image = "images/premium",
		benefits = {
			{
				checked = true,
				text = tr("Character on TG %s server", TG_EDITION)
			},
			{
				checked = true,
				text = tr("Tournament %s outfit for your account", TG_EDITION)
			},
			{
				checked = true,
				text = tr("Technological Segway (faster version of the Segway and exclusive to TG server)")
			},
			{
				checked = true,
				text = tr("Infinite resets")
			},
			{
				checked = true,
				text = tr("Pokémon available in Premier Ball")
			},
			{
				checked = true,
				text = tr("Global Tournament %s TV Camera", TG_EDITION)
			}
		}
	}
}

function initTGMenu()
	e_styler:import("tg_menu")

	e_tgMenu = e_styler:createRootWidget("TGMenu")
	e_explainTGPanel = e_tgMenu:rchild("explainTGPanel")
	e_selectTGTicketPanel = e_tgMenu:rchild("selectTicketPanel")
	e_confirmTicketPanel = e_tgMenu:rchild("confirmTicketPanel")
	e_finishedTicketPanel = e_tgMenu:rchild("finishedPanel")
	e_ticketRowsPanel = e_tgMenu:rchild("ticketRowsPanel")

	setupCompareTickets()
	e_moduleGuard:acquire(e_tgMenu)
end

function terminateTGMenu()
	return
end

function showTGMenu(state)
	if not TG_INFO then
		return
	end

	if not state then
		if TG_INFO.character then
			if TG_INFO.open then
				local thanksWidget = e_finishedTicketPanel:rchild("thanks")

				showPurchaseFinished(thanksWidget.baseTextOpen, TG_INFO.character)

				state = TGMenuState.Finished
			else
				local thanksWidget = e_finishedTicketPanel:rchild("thanks")

				showPurchaseFinished(thanksWidget.baseTextClosed, TG_INFO.character)

				state = TGMenuState.Finished
			end
		else
			state = TGMenuState.Advertising
		end
	end

	e_explainTGPanel:setVisible(state == TGMenuState.Advertising)
	e_selectTGTicketPanel:setVisible(state == TGMenuState.SelectTicket)
	e_confirmTicketPanel:setVisible(state == TGMenuState.ConfirmTicket)
	e_finishedTicketPanel:setVisible(state == TGMenuState.Finished)

	if state == TGMenuState.Advertising then
		e_explainTGPanel:rchild("advertisingTextScroll"):reset()
		e_explainTGPanel:rchild("advertisingTextScroll2"):reset()
	elseif state == TGMenuState.SelectTicket then
		local buttonsRow = e_ticketRowsPanel:rchild("ticketButtonRow")
		local warningRow = e_ticketRowsPanel:rchild("ticketWarningRow")

		for buttonCell in ivalues(buttonsRow:getChildren()) do
			local canPurchaseTicket = g_account:getDiamonds() >= buttonCell.ticket.price

			buttonCell:setEnabled(canPurchaseTicket)

			local warningLabel = warningRow:getChildByIndex(buttonCell:getIndex())

			warningLabel:setEnabled(not canPurchaseTicket)
		end
	end

	e_menu:setPostEffect(BlurPostEffect.create())
	e_menu:setPostEffectLevel(1)

	local navbar = modules.menu_navbar.getNavBar()

	navbar:setPostEffect(BlurPostEffect.create())
	navbar:setPostEffectLevel(1)
	e_tgMenu:raiseActivate()
end

function closeTGMenu()
	e_tgMenu:hide()
	e_menu:setPostEffect()
	e_menu:setPostEffectLevel(0)

	local navbar = modules.menu_navbar.getNavBar()

	navbar:setPostEffect()
	navbar:setPostEffectLevel(0)
end

function setupCompareTickets()
	local benefits = 0

	for ticket in ivalues(p_tickets) do
		benefits = math.max(benefits, #ticket.benefits)
	end

	local rows = {}

	table.insert(rows, e_styler:createWidget("TicketRow", e_ticketRowsPanel, "ticketImageRow"))
	table.insert(rows, e_styler:createWidget("TicketRow", e_ticketRowsPanel, "ticketTitleRow"))

	for i = 1, benefits do
		local benefitRow = e_styler:createWidget("TicketRow", e_ticketRowsPanel, string.format("ticketBenefit%sRow", i))

		if i == 1 then
			benefitRow:setMarginTop("15sp")
		else
			benefitRow:setMarginTop("5sp")
		end

		table.insert(rows, benefitRow)
	end

	local buttonRow = e_styler:createWidget("TicketRow", e_ticketRowsPanel, "ticketButtonRow")

	buttonRow:setMarginTop("25sp")
	table.insert(rows, buttonRow)

	local warningRow = e_styler:createWidget("TicketRow", e_ticketRowsPanel, "ticketWarningRow")

	warningRow:setMarginTop("10sp")
	table.insert(rows, warningRow)

	for ticket in ivalues(p_tickets) do
		if ticket.image then
			local cell = e_styler:createWidget("TicketCell", e_ticketRowsPanel:rchild("ticketImageRow"))
			local imageWidget = e_styler:createWidget("SelectTicketImage", cell)

			imageWidget:setImageSource(ticket.image)
		end

		if ticket.name then
			local cell = e_styler:createWidget("TicketCell", e_ticketRowsPanel:rchild("ticketTitleRow"))
			local titlePanel = e_styler:createWidget("SelectTicketTitlePanel", cell)
			local title = titlePanel:rchild("title")

			title:setText(ticket.name)

			local price = titlePanel:rchild("price")

			price:setText(ticket.price)
		end

		if ticket.benefits then
			for index, benefit in ipairs(ticket.benefits) do
				local cell = e_styler:createWidget("TicketCell", e_ticketRowsPanel:rchild(string.format("ticketBenefit%sRow", index)))
				local benefitWidget = e_styler:createWidget("SelectBenefit", cell)

				benefitWidget:rchild("name"):setText(benefit.text)
				benefitWidget:setChecked(benefit.checked)
				benefitWidget:setOn(benefit.on)
			end
		end

		if ticket.selectButtonImage then
			local cell = e_styler:createWidget("TicketCell", e_ticketRowsPanel:rchild("ticketButtonRow"))
			local selectTicketButton = e_styler:createWidget("SelectTicketButton", cell)

			selectTicketButton:setImageSource(ticket.selectButtonImage)

			cell.ticket = ticket
		end

		local cell = e_styler:createWidget("TicketCell", e_ticketRowsPanel:rchild("ticketWarningRow"))
		local warningLabel = e_styler:createWidget("SelectTicketWarningLabel", cell)
	end
end

function setupTicketWidget(widget, ticket)
	local image = widget:rchild("ticketImage")

	image:setImageSource(ticket.image)

	local titlePanel = widget:rchild("titlePanel")
	local title = titlePanel:rchild("title")

	title:setText(ticket.name)

	local price = titlePanel:rchild("price")

	price:setText(ticket.price)

	local benefitsPanel = widget:rchild("benefitsPanel")

	benefitsPanel:destroyChildren()

	for benefit in ivalues(ticket.benefits) do
		local benefitWidget = e_styler:createWidget("Benefit", benefitsPanel)

		benefitWidget:rchild("name"):setText(benefit.text)
		benefitWidget:setChecked(benefit.checked)
		benefitWidget:setOn(benefit.on)
	end
end

function confirmTGTicket(button)
	local chosenTicket = button:getParent()

	if not chosenTicket then
		return
	end

	local characters = {}

	for _, character in ipairs(g_account:getCharacters()) do
		if not character.hidden then
			local name = string.format("[%s] %s (%s)", string.capitalize(character.world), character.name, character.level)

			table.insert(characters, {
				name,
				character
			})
		end
	end

	if table.empty(characters) then
		UIMessageBox.displayOkBox("ErrorMessageBox", "xf071", tr("There are no eligible characters in your account. Please create a new character or unhide an existing one."))

		return
	end

	table.sort(characters, function(a, b)
		return a[2].level > b[2].level
	end)

	e_selectedTGTicket = chosenTicket.ticket

	local confirmTicket = e_confirmTicketPanel:rchild("confirmTicket")

	setupTicketWidget(confirmTicket, e_selectedTGTicket)

	local infoText = e_confirmTicketPanel:rchild("infoText")
	local baseText = infoText.baseText

	if e_selectedTGTicket.warnBenefits then
		baseText = infoText.baseTextWarning
	end

	infoText:clearText()
	infoText:setHeight(1)
	infoText:setHTML(string.format(baseText, e_selectedTGTicket.name, e_selectedTGTicket.price))

	local charactersCombobox = e_confirmTicketPanel:rchild("charactersCombobox")

	charactersCombobox:clearOptions()

	for character in ivalues(characters) do
		charactersCombobox:addOption(character[1], character[2])
	end

	showTGMenu(TGMenuState.ConfirmTicket)
end

function confirmTGCharacter()
	local charactersCombobox = e_confirmTicketPanel:rchild("charactersCombobox")
	local currentOption = charactersCombobox:getCurrentOption()

	if not currentOption then
		return
	end

	e_selectedTGCharacter = currentOption.data

	local messageBox = UIMessageBox.displayYesNoBox("MessageBox", "xf128", tr("Are you sure you want to choose the character '%s' to create a TG character with %s for %s diamonds?\n\nThis action cannot be undone.", e_selectedTGCharacter.name, e_selectedTGTicket.name, e_selectedTGTicket.price), confirmTGPurchase, nil, 5)

	messageBox:setDestroyOnLoseFocus(true)
end

function confirmTGPurchase()
	local character = e_selectedTGCharacter
	local ticket = e_selectedTGTicket
	local credentials = {
		agree = true,
		pack = {
			id = ticket.internalId
		},
		character = {
			name = character.name,
			server = character.world
		}
	}
	local success = true

	coroutine.try(function()
		e_confirmTicketPanel:rchild("infoPanel"):hide()
		e_confirmTicketPanel:rchild("loadingPanel"):show()
		e_web:asyncPost("/api/account/createtournamentcharacter", cjson.encode(credentials), true)
	end, function(e)
		success = false

		UIMessageBox.displayOkBox("ErrorMessageBox", "xf071", tr("%s purchase failed: %s", ticket.name, e:getMessage()))
	end, function()
		e_confirmTicketPanel:rchild("infoPanel"):show()
		e_confirmTicketPanel:rchild("loadingPanel"):hide()

		if success then
			local thanksWidget = e_finishedTicketPanel:rchild("thanks")

			showPurchaseFinished(thanksWidget.baseText, "[TG] " .. character.name, ticket.name)
			g_game.playInterfaceSound("success_02")
			showTGMenu(TGMenuState.Finished)
			refreshDiamonds()
			loadCharacters()
		end
	end)
end

function showPurchaseFinished(text, character, ticketName)
	local thanksWidget = e_finishedTicketPanel:rchild("thanks")
	local highlightBase = "<highlight>%s</highlight>"
	local openDate = tr("&month&/&day&")

	openDate = openDate:gsub("&day&", "%%d")
	openDate = openDate:gsub("&month&", "%%m")
	openDate = os.date(openDate, TG_INFO.created_at)

	local openTime = os.date("%H:%M", TG_INFO.created_at)

	if ticketName then
		ticketName = ticketName:gsub(" ", "&nbsp;")
		text = text:gsub("&ticket&", string.format(highlightBase, ticketName))
	end

	openDate = openDate:gsub(" ", "&nbsp;")
	text = text:gsub("&openDate&", string.format(highlightBase, openDate))
	text = text:gsub("&openTime&", string.format(highlightBase, openTime))
	character = character:gsub(" ", "&nbsp;")
	text = text:gsub("&characterName&", string.format(highlightBase, character))
	text = text:gsub("&tgEdition&", TG_EDITION)

	thanksWidget:clearText()
	thanksWidget:setHeight(1)
	thanksWidget:setHTML(text)
end

function refreshDiamonds()
	coroutine.try(function()
		local body, header = e_web:asyncGet("/api/account/diamonds/", true)
		local res = cjson.decode(body)
		local diamonds = res.diamonds

		g_account.diamonds = diamonds

		modules.menu_navbar.updateAccountDiamonds()
	end, function(e)
		UIMessageBox.displayOkBox("ErrorMessageBox", "xf071", tr("Failed updating account diamonds: %s", e:getMessage()))
	end)
end

function onChangeTGSelectedCharacter(combobox, text, data)
	local tgCharacterPreview = e_confirmTicketPanel:rchild("tgCharacterPreview")

	tgCharacterPreview:clearText()
	tgCharacterPreview:setHeight(1)
	tgCharacterPreview:setHTML(string.format(tgCharacterPreview.baseText, data.name))
end

function onElementClickCharacterPreview(widget, tag, id, url)
	if url == "tournamentTerms" then
		modules.menu_background.displayTextWindow(tr("Tournament Character Terms"), tr("I authorize PokeXGames to withdraw Diamonds from my account through the official website or game client so that I may participate in the Global Tournament.<br/>I acknowledge that once the purchase is confirmed, no refunds will be issued, as the system performs automatic and irreversible technical processes, including character creation and internal account bindings, making it technically impossible to remove, reverse, or refund the registration.<br/>By registering, I also agree to comply with all established rules and with any decisions made by the administration team.<br/><br/>1. The Global Tournament entry fee is charged exclusively through the official website and costs 20, 40, or 60 Diamonds per player, depending on the selected package.<br/>2. The registered character cannot be changed after registration.<br/>3. Participants will receive an exclusive outfit from the corresponding Global Tournament edition on the registered account, regardless of participation in official duels.<br/>4. Winner prizes will be granted exclusively to the character registered in the Global Tournament and cannot be transferred. Additionally, the Pokémon reward will be bound to that character and cannot be sold until the lock period expires. The lock period begins upon delivery of the Pokémon. If the winners are from a new server, prize delivery may be delayed by several months.<br/>5. All game rules apply to the Global Tournament, including prohibitions against harassment, bug abuse, fraud attempts, and other violations. Any form of cheating or unsportsmanlike conduct will result in disqualification and account penalties, and the participant will forfeit all rights to prizes.<br/>6. Players with illegal character names will be disqualified.<br/>7. In the event of a tie, a playoff match will be held to determine the winner.<br/>8. Winners of official duels must submit an in-game report (CTRL + R) using the character that won the Global Tournament, specifying their Pokémon and item choices. <br/>9. By participating in the Global Tournament, you authorize your character to be recorded or photographed and allow these images to be used for promotional or other purposes.<br/>10. If the number of registered participants exceeds server capacity, the tournament may be held across multiple servers. In this case, server allocation will follow registration order. Duo registrations should be completed on the same day.<br/>11. The Global Tournament is a time-limited event. Testing with various items that are otherwise inaccessible in the game may occur. Under no circumstances will refunds be issued.<br/>12. The tournament date may be changed due to unforeseen issues, force majeure, or technical problems. If a reset is applied, no refund will be issued. On the scheduled date, the tournament may take place at any time after the announced start, especially within the following 12 hours, and may be restarted from scratch for bug fixes. Participants should reserve the entire day. If a player purchases multiple tickets, no refund will be issued in the event of date or time changes. Refund requests may be granted at the administration’s discretion. If approved, the account will be permanently barred from future tournaments, and both the account and hardware will be blocked from logging into the Global Tournament and game servers for an indefinite period.<br/>13. The Global Tournament Ticket grants access to the entire month-long event, not only the final matches. Therefore, no refunds will be issued in cases of postponement or date changes. In the event of disputes, the game account will be permanently banned. Player identification may be performed via hardware, not solely by account, and all associated logins will be banned.<br/>14. On official duel days, login restrictions and queues will apply, with reserved slots for registered participants and spectators, and a queue for all users. If a duo is unable to log into the same server, they must log into another one, if available. Individual matches may take place on any server, while the finals will be held on a single server.<br/>15. If the Global Tournament is split across multiple servers, participation in more than one server is prohibited. Violations will result in disqualification on all servers and permanent bans on the involved accounts, including main accounts, not only the tournament accounts.<br/>16. Registrations may be closed at any time without prior notice.<br/>17. After the conclusion of the Global Tournament, the event server will be deleted along with all items and characters. If any items such as backpacks or TV cameras need to be manually transferred to your character, make sure to do so in advance.<br/>18. PokeXGames is not responsible for any technical difficulties or issues that may occur during the tournament.<br/>19. Prizes may be changed at any time without prior notice.<br/>20. The Global Tournament may be canceled at any time without prior notice.<br/>21. The rules may be changed at any time without prior notice.<br/>22. The administration team reserves the right to disqualify and penalize participants for justified reasons related to integrity, security, fairness, competitive balance, or the proper functioning of the Global Tournament, even if not expressly stated in these rules, based on internal criteria and technical analysis."))

		return true
	end
end
