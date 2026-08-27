-- chunkname: @/assets/modules/game_duel/duel.klua

e_opcode = AdditionalExtendedIds.Duel
e_duelState = DuelState.Queue
s_pokemonSelectLegacyMode = false

local p_currentQueue, p_currentRankingTiers, p_currentRankingTier, p_currentRankingMode, p_currentRankingPlayerCount, p_currentRankingVisiblePlayersFrom, p_currentRankingVisiblePlayersTo, p_requestedRankingPlayers, p_possibleClanMembers

function init()
	e_styler = g_styler:fork("duel"):import("ranking"):import("confirmation"):import("filters")
	e_guarder = guarder.new()
	e_guarderEvents = guarder.new()

	initTournament()
	initManagement()

	e_duelManagement = e_styler:createWidget("DuelManagement", getManagementContentPanel("duel"))
	e_findDuelPanel = e_duelManagement:rchild("findDuel")
	e_currentDuelPanel = e_duelManagement:rchild("currentDuel")
	e_queuesPanel = e_duelManagement:rchild("queues")
	e_seasonInfoPanel = e_duelManagement:rchild("seasonInfo")
	e_weeklyLimitsPanel = e_duelManagement:rchild("weeklyLimits")
	e_dailyRewardsPanel = e_duelManagement:rchild("dailyRewards")
	e_rankingManagement = e_styler:createWidget("RankingManagement", getManagementContentPanel("ranking"))
	e_rankingSeasonInfoPanel = e_rankingManagement:rchild("rankingInfo")
	e_rankingRewardsPanel = e_rankingSeasonInfoPanel:rchild("rewards")
	e_rankingContentPanel = e_rankingManagement:rchild("rankingContentPanel")
	e_rankingScroll = e_rankingManagement:rchild("rankingScroll")
	e_rankingQueuesPanel = e_rankingManagement:rchild("queuesPanel")
	e_duelConfirmationWindow = e_styler:createWidget("DuelConfirmationWindow", g_gameRootPanel)
	e_confirmationLeftTeamPanel = e_duelConfirmationWindow:rchild("leftTeam")
	e_confirmationRightTeamPanel = e_duelConfirmationWindow:rchild("rightTeam")
	e_confirmationProgress = e_duelConfirmationWindow:rchild("confirmationProgress")
	e_confirmDuelButton = e_duelConfirmationWindow:rchild("confirmDuelButton")
	e_duelFiltersWindow = e_styler:createWidget("DuelPokemonSelectFilterWindow", g_gameRootPanel)

	e_guarder:acquireMany(e_duelConfirmationWindow, e_duelFiltersWindow, e_guarderEvents)

	local clanFilterPanel = e_currentDuelPanel:rchild("clanFilter")

	for clan in ivalues(Clans) do
		local infos = ClanInfos[clan]

		if infos then
			local clanWidget = e_styler:createWidget("DuelClanFilter", clanFilterPanel, string.format("%s-filter", clan))

			clanWidget:setImageSource(gameutil.getClanImage(clan))
			clanWidget:setTooltip(clan:ucnonspaces())

			clanWidget.clan = clan
			clanWidget.elements = infos.elements
		end
	end

	p_possibleClanMembers = {}

	for _, clan in ipairs(AvailableTgClans) do
		if clan ~= "volcanic" and clan ~= "seavell" then
			table.insert(p_possibleClanMembers, string.format("/assets/images/clans/characters/%s_male", clan))
		end

		table.insert(p_possibleClanMembers, string.format("/assets/images/clans/characters/%s_female", clan))
	end

	g_game.handleExtended(e_opcode, onReceiveOpcode)
	e_guarder:connect(g_game, "onGameEnd", offline)

	s_pokemonSelectLegacyMode = g_settings.getBoolean("duel-pokemon-select-legacy", false)
end

function terminate()
	terminateTournament()
	g_game.unhandleExtended(e_opcode, onReceiveOpcode)
	e_guarder:destroy()
	g_settings.set("duel-pokemon-select-legacy", s_pokemonSelectLegacyMode)
end

function offline()
	offlineDuel()
	setTopMenuButtonVisible(false)
	e_guarderEvents:releaseAll()
end

function getTopMenuButton()
	return modules.game_topmenu.getButton("duelArenaButton")
end

function setTopMenuButtonVisible(visible)
	local button = getTopMenuButton()

	button:setVisible(visible)
end

function showRankedDuelConfirmation(teamSize, duration, confirmAutomatically)
	e_confirmationLeftTeamPanel:destroyChildren()
	e_confirmationRightTeamPanel:destroyChildren()

	local clanMembers = table.copy(p_possibleClanMembers)

	for i = 1, teamSize do
		local leftTeamMember = e_styler:createWidget("ConfirmationDuelTeamMember", e_confirmationLeftTeamPanel)
		local leftClanMemberIndex = math.random(1, #clanMembers)
		local leftClanMember = clanMembers[leftClanMemberIndex]

		leftTeamMember:setImageSource(leftClanMember)
		table.remove(clanMembers, leftClanMemberIndex)

		local rightTeamMember = e_styler:createWidget("ConfirmationDuelTeamMember", e_confirmationRightTeamPanel)
		local rightClanMemberIndex = math.random(1, #clanMembers)
		local rightClanMember = clanMembers[rightClanMemberIndex]

		rightTeamMember:check()
		rightTeamMember:setImageSource(rightClanMember)
		table.remove(clanMembers, rightClanMemberIndex)
	end

	local promise = promises.new()

	e_guarderEvents:acquire(promise)

	for i = teamSize, 1, -1 do
		local leftTeamMember = e_confirmationLeftTeamPanel:getChildByIndex(i)
		local marginLeftMember = leftTeamMember:getMarginRight()

		leftTeamMember:setOpacity(1e-12)
		leftTeamMember:setMarginRight(marginLeftMember + 60)

		local rightTeamMember = e_confirmationRightTeamPanel:getChildByIndex(i)
		local marginRightMember = rightTeamMember:getMarginLeft()

		rightTeamMember:setOpacity(1e-12)
		rightTeamMember:setMarginLeft(marginRightMember + 60)
		promise:add(function()
			leftTeamMember:applyTransition("margin-right", marginLeftMember, "500ms")
			leftTeamMember:applyTransition("opacity", 1, "500ms")
			rightTeamMember:applyTransition("margin-left", marginRightMember, "500ms")
			rightTeamMember:applyTransition("opacity", 1, "500ms")
		end)
		promise:wait(500)
	end

	if confirmAutomatically then
		promise:wait(1000)
		promise:add(function()
			if not s_pokemonSelectLegacyMode then
				showManagement()
			end

			hideRankedDuelConfirmation()

			e_confirmedAutomatically = nil
		end)
	end

	promise:add(function()
		e_guarderEvents:remove(promise)
	end)
	promise:start()
	e_confirmationProgress:setPercent(100)
	e_confirmationProgress:applyTransition("percent", 1, string.format("%sms", duration))
	e_confirmDuelButton:enable()

	local confirmationInfo = e_duelConfirmationWindow:rchild("confirmationInfo")

	confirmationInfo:setVisible(not confirmAutomatically)
	e_duelConfirmationWindow:raiseActivate()
	g_game.playInterfaceSound("duel_found", 0.4)
	g_window.raise()

	e_confirmedAutomatically = confirmAutomatically

	if confirmAutomatically then
		confirmRankedDuel()
	end
end

function confirmRankedDuel()
	sendRankedDuelConfirmation(true)
	e_confirmDuelButton:disable()
end

function cancelRankedDuel()
	sendRankedDuelConfirmation(false)
	hideRankedDuelConfirmation()
end

function hideRankedDuelConfirmation()
	e_duelConfirmationWindow:hide()
end

function onReceiveOpcode(params)
	local action = params.action

	if onReceiveTournamentOpcode(params) then
		-- block empty
	elseif action == "show-button" then
		setTopMenuButtonVisible(true)
	elseif action == "queue-confirmation" then
		showRankedDuelConfirmation(params.teamSize, params.confirmationDuration, params.confirmAutomatically)
	elseif action == "queue-confirmation-canceled" then
		hideRankedDuelConfirmation()
	elseif action == "queues" then
		p_currentQueue = params.currentQueue

		parseQueues(params.queues)
		parseDailyRewards(params.dailyRewards)
		parseSeason(params.season, e_seasonInfoPanel)
	elseif action == "queue-joined" then
		p_currentQueue = params.queue

		refreshQueueButtons()
	elseif action == "queue-left" then
		p_currentQueue = nil

		refreshQueueButtons()
	elseif action == "close" then
		hideManagement()
	elseif action == "ranking" then
		parseRankingQueues(params.queues)
	elseif action == "ranking-mode" then
		if params.mode ~= p_currentRankingMode then
			return
		end

		parseRankingTiers(params.tiers, params.playerCount)
		parseRankingRewards(params.rewards)
		parseSeason(params.season, e_rankingSeasonInfoPanel)
	elseif action == "ranking-players" then
		parseRanking(params.mode, params.ranking, params.from, params.to)
	elseif action == "pokemon-select-start" then
		startPokemonSelect(params.duel, params.team, params.legacy)
	elseif action == "pokemon-select-finish" then
		finishPokemonSelect()
	elseif action == "pokemon-select-list" then
		loadPokemonSelectList(params.pokemons, params.first, params.last, params.limits)
	elseif action == "pokemon-select-current-pokemon-team" then
		updatePokemonSelectionCurrentTeam(params.pokemons)
	elseif action == "pokemon-select-update" then
		updatePokemonSelectPokemon(params.pokemon)
	elseif action == "pokemon-select-ally-add-pokemon" then
		addPokemonSelectAllyPokemon(params.ally, params.pokemon)
	elseif action == "pokemon-select-ally-remove-pokemon" then
		removePokemonSelectAllyPokemon(params.ally, params.pokeballId)
	elseif action == "duel-finished" then
		changeDuelState(DuelState.Queue)
	end
end

function offlineDuel()
	p_currentQueue = nil
	p_currentRankingTiers = nil
	p_currentRankingTier = nil
	p_currentRankingMode = nil
	p_currentRankingPlayerCount = nil
	p_currentRankingVisiblePlayersFrom = nil
	p_currentRankingVisiblePlayersTo = nil
	p_requestedRankingPlayers = nil
	e_confirmedAutomatically = nil

	changeDuelState(DuelState.Queue)
	hideRankedDuelConfirmation()
	cleanPokemonSelect()
end

function openDuel()
	g_game.sendExtended(e_opcode, "open-duel")
end

function parseQueues(queues)
	e_queuesPanel:destroyChildren()

	for _, queue in ipairs(queues) do
		local queuePanel = e_styler:createWidget("QueuePanel", e_queuesPanel, string.format("queuePanel%s", queue.title))

		queuePanel.queue = queue

		local titleWidget = queuePanel:rchild("title")

		titleWidget:setText(queue.title)

		local tier = queue.tier
		local rankingImageWidget = queuePanel:rchild("rankingImage")

		rankingImageWidget:setImageSource(tier.image)

		local rankingNameWidget = queuePanel:rchild("rankingName")

		rankingNameWidget:setText(string.format(rankingNameWidget.baseText, tier.name, queue.rating))

		local winsWidget = queuePanel:rchild("wins")

		winsWidget:setText(queue.wins)

		local lossesWidget = queuePanel:rchild("losses")

		lossesWidget:setText(queue.losses)

		local currentRankingWidget = queuePanel:rchild("currentRanking")

		currentRankingWidget:setChanged(not queue.place)

		if queue.finishedPlacements then
			if queue.place then
				currentRankingWidget:setText(string.format(currentRankingWidget.baseText, queue.place))
			else
				currentRankingWidget:setText(currentRankingWidget.baseTextCalculating)
			end
		end

		local rewardsTextWidget = queuePanel:rchild("rewardsText")

		rewardsTextWidget:setVisible(not queue.finishedPlacements or not queue.currentRewards)

		if not queue.finishedPlacements then
			rewardsTextWidget:setText(string.format(rewardsTextWidget.baseTextPlacements, queue.placementsParticipations))
		elseif not queue.currentRewards then
			rewardsTextWidget:setText(rewardsTextWidget.baseText)
		end

		local showRewards = queue.finishedPlacements and queue.currentRewards
		local rewardsPanel = queuePanel:rchild("currentRewardPanel")

		rewardsPanel:setVisible(showRewards)

		if showRewards then
			for reward in ivalues(queue.currentRewards.items) do
				local rewardWidget = e_styler:createWidget("PlainItem", rewardsPanel, string.format("rankedReward%s", reward.visualId or reward.itemId))

				rewardWidget:setItemId(reward.visualId or reward.itemId)

				local realItem = rewardWidget:getItem()

				if realItem:isStackable() then
					rewardWidget:setItemCount(reward.amount)
				elseif reward.amount > 1 then
					rewardWidget:setOwnCount(reward.amount)
				end
			end
		end

		if queue.teamMembers then
			local partnerPanel = queuePanel:rchild("partnerPanel")

			partnerPanel:show()

			local partnerName = queuePanel:rchild("partnerName")

			partnerName:setText(queue.teamMembers)
		end

		local ratingEnabledWidget = queuePanel:rchild("ratingEnabled")

		ratingEnabledWidget:setOn(queue.ratingEnabled)

		local canJoinQueue = true
		local cantJoinReason
		local joinQueueButton = queuePanel:rchild("joinQueueButton")
		local leaveQueueButton = queuePanel:rchild("leaveQueueButton")

		if p_currentQueue then
			if p_currentQueue == queue.mode then
				joinQueueButton:hide()
				leaveQueueButton:show()
			else
				canJoinQueue = false
			end
		elseif not queue.enabled then
			canJoinQueue = false
			cantJoinReason = tr("This queue is closed")
		elseif queue.requiresTeam and not queue.teamMembers then
			canJoinQueue = false
			cantJoinReason = tr("You need a party to join this queue")
		end

		joinQueueButton:setEnabled(canJoinQueue)

		local cantJoinReasonWidget = queuePanel:rchild("cantJoinReason")

		cantJoinReasonWidget:setVisible(cantJoinReason)
		cantJoinReasonWidget:setText(cantJoinReason)

		local id = string.format("weeklyLimit%s", queue.title)
		local weeklyLimitPanel = e_weeklyLimitsPanel:rchild(id)

		if queue.weeklyTokens then
			weeklyLimitPanel = weeklyLimitPanel or e_styler:createWidget("WeeklyLimit", e_weeklyLimitsPanel, id)

			local nameWidget = weeklyLimitPanel:rchild("name")

			nameWidget:setText(string.format(nameWidget.baseText, queue.title))

			local progressBar = weeklyLimitPanel:rchild("progress")
			local consumed = queue.weeklyTokens.consumed
			local limit = math.max(queue.weeklyTokens.limit or 0, consumed)

			progressBar:setMaximum(limit)
			progressBar:setValue(consumed)
			progressBar:setTooltip(string.format(progressBar.baseTooltip, consumed, limit))
		elseif weeklyLimitPanel then
			weeklyLimitPanel:destroy()
		end
	end

	e_queuesPanel:recursiveForwardTransitions()
end

function parseDailyRewards(dailyRewards)
	e_dailyRewardsPanel:setVisible(dailyRewards)

	if not dailyRewards then
		return
	end

	local win = dailyRewards.win

	if win then
		local id = string.format("dailyRewardsWin")
		local winPanel = e_dailyRewardsPanel:rchild(id)

		winPanel = winPanel or e_styler:createWidget("DailyReward", e_dailyRewardsPanel, id)

		winPanel:setTooltip(string.format(winPanel.baseWinTooltip, win.required))
		winPanel:on()

		local textWidget = winPanel:rchild("text")

		textWidget:setText(string.format("%s/%s", math.min(win.progress, win.required), win.required))
	end

	local participation = dailyRewards.participation

	if participation then
		local id = string.format("dailyRewardsParticipation")
		local participationPanel = e_dailyRewardsPanel:rchild(id)

		participationPanel = participationPanel or e_styler:createWidget("DailyReward", e_dailyRewardsPanel, id)

		participationPanel:setTooltip(string.format(participationPanel.baseParticipationTooltip, participation.required))

		local textWidget = participationPanel:rchild("text")

		textWidget:setText(string.format("%s/%s", math.min(participation.progress, participation.required), participation.required))
	end
end

function parseSeason(season, panel)
	local seasonEnd = panel:rchild("seasonEnd")

	if seasonEnd then
		local finishTime, seasonEndText

		if season.finishTime then
			finishTime = gameutil.convertTime(season.finishTime)

			if season.finishTime <= 0 then
				seasonEndText = seasonEnd.baseTextFinished
			else
				seasonEndText = seasonEnd.baseText
			end

			seasonEndText = seasonEndText:gsub("&time&", "<highlight>%%s</highlight>")
		end

		local intervals

		if season.ratingActiveIntervals then
			local parsedIntervals = {}

			for interval in ivalues(season.ratingActiveIntervals) do
				table.insert(parsedIntervals, string.format("%s - %s", interval.from, interval.to))
			end

			intervals = table.concat(parsedIntervals, "<br/>")
		elseif season.ratingInactiveReason then
			intervals = season.ratingInactiveReason
		end

		if intervals then
			seasonEndText = seasonEndText:gsub("&intervals&", "<highlight>%%s</highlight>")
		end

		seasonEnd:setHTML(string.format(seasonEndText, finishTime, intervals))
	end

	local lastUpdate = panel:rchild("lastUpdate")

	if lastUpdate then
		local updateTime = gameutil.convertTime(season.lastUpdate)
		local lastUpdateText = lastUpdate.baseText

		lastUpdateText = lastUpdateText:gsub("&time&", updateTime)

		lastUpdate:setHTML(lastUpdateText)
	end
end

function refreshQueueButtons()
	for queuePanel in ivalues(e_queuesPanel:getChildren()) do
		local queue = queuePanel.queue
		local joinQueueButton = queuePanel:rchild("joinQueueButton")
		local leaveQueueButton = queuePanel:rchild("leaveQueueButton")
		local canJoinQueue = true

		if p_currentQueue then
			if p_currentQueue == queue.mode then
				joinQueueButton:hide()
				leaveQueueButton:show()
			else
				canJoinQueue = false
			end
		elseif queue.enabled then
			joinQueueButton:show()
			leaveQueueButton:hide()
		end

		if queue.requiresTeam and not queue.teamMembers then
			canJoinQueue = false
		end

		joinQueueButton:setEnabled(canJoinQueue)
	end
end

function joinQueue(queuePanel)
	local mode = queuePanel.queue.mode

	g_game.sendExtended(e_opcode, "join-queue", mode)
end

function leaveQueue()
	g_game.sendExtended(e_opcode, "leave-queue")
end

function openRanking()
	g_game.sendExtended(e_opcode, "open-ranking")
end

function requestRanking(mode)
	p_currentRankingMode = mode

	g_game.sendExtended(e_opcode, "ranking", mode)
end

function requestMoreRankingPlayers(mode, from, to)
	p_requestedRankingPlayers = true

	g_game.sendExtended(e_opcode, "ranking-players", mode, from, to)
end

function sendRankedDuelConfirmation(answer)
	g_game.sendExtended(e_opcode, "queue-confirmation", answer, s_pokemonSelectLegacyMode)
end

function parseRankingQueues(queues)
	table.sort(queues, function(a, b)
		return a.mode < b.mode
	end)
	e_rankingQueuesPanel:destroyChildren()

	for queue in ivalues(queues) do
		local queueButton = e_styler:createWidget("RankingTabButton", e_rankingQueuesPanel)

		queueButton:setText(queue.title)

		queueButton.queue = queue
	end

	e_rankingQueuesPanel:focusChild(e_rankingQueuesPanel:getFirstChild())
end

function parseRankingTiers(tiers, playerCount)
	p_currentRankingTiers = tiers
	p_currentRankingPlayerCount = playerCount
end

function parseRanking(mode, ranking, from, to)
	if mode ~= p_currentRankingMode then
		return
	end

	if from == 1 then
		e_rankingContentPanel:destroyChildren()
		e_rankingScroll:reset()

		p_currentRankingTier = nil
		p_currentRankingVisiblePlayersFrom = from
		p_currentRankingVisiblePlayersTo = to
	else
		p_currentRankingVisiblePlayersFrom = math.min(p_currentRankingVisiblePlayersFrom, from)
		p_currentRankingVisiblePlayersTo = math.max(p_currentRankingVisiblePlayersTo, to)
	end

	p_requestedRankingPlayers = nil

	for player in ivalues(ranking) do
		if not p_currentRankingTier or p_currentRankingTier.fromRating and player.points < p_currentRankingTier.fromRating then
			for tier in ivalues(p_currentRankingTiers) do
				if (not tier.fromRating or player.points >= tier.fromRating) and (not tier.toRating or player.points <= tier.toRating) then
					p_currentRankingTier = tier

					break
				end
			end

			local tierRow = e_styler:createWidget("RankingTier", e_rankingContentPanel)

			tierRow:setImageColor(p_currentRankingTier.color)

			local tierImage = tierRow:rchild("image")

			tierImage:setImageSource(p_currentRankingTier.image)

			local tierText = tierRow:rchild("text")

			tierText:setText(p_currentRankingTier.name)
		end

		local row = e_styler:createWidget("RankingTableContentRow", e_rankingContentPanel)

		row.playerInfo = player

		row:child("name"):setText(player.name)
		row:child("points"):setText(player.points)

		local place = player.place
		local position = row:child("position")

		position:setText(place <= 3 and "" or place)

		if place == 1 then
			position:setImageColor("rank-gold")
		elseif place == 2 then
			position:setImageColor("rank-silver")
		elseif place == 3 then
			position:setImageColor("rank-bronze")
		end

		local clan = row:child("clan")

		clan:setIconSource("/assets/images/clans/" .. (player.clan and player.clan:utf8lower() or "trainer"))
		clan:setTooltip(player.clan or tr("Trainer"))
	end
end

function parseRankingRewards(rewards)
	e_rankingRewardsPanel:destroyChildren()
	e_rankingRewardsPanel:setChanged(not rewards)

	if not rewards then
		return
	end

	for reward in ivalues(rewards) do
		local rewardWidget = e_styler:createWidget("RankingReward", e_rankingRewardsPanel)
		local textWidget = rewardWidget:rchild("text")

		if reward.place.from == reward.place.to then
			textWidget:setText(tr("#%s Place", reward.place.from))
		else
			textWidget:setText(tr("#%s to #%s Places", reward.place.from, reward.place.to))
		end

		local rewardsPanel = rewardWidget:rchild("rewardsPanel")

		for item in ivalues(reward.items) do
			local itemWidget = e_styler:createWidget("PlainItem", rewardsPanel)

			itemWidget:setItemId(item.visualId or item.itemId)

			local realItem = itemWidget:getItem()

			if realItem:isStackable() then
				itemWidget:setItemCount(item.amount)
			elseif item.amount > 1 then
				itemWidget:setOwnCount(item.amount)
			end
		end

		if reward.diamonds then
			local itemWidget = e_styler:createWidget("PlainItem", rewardsPanel)

			itemWidget:setItemId(2145)
			itemWidget:setItemCount(reward.diamonds)
		end
	end
end

function changeSelectedRanking(widget, focused, oldFocused)
	if not focused then
		return
	end

	requestRanking(focused.queue.mode)
end

function onScrollRanking(widget, value, delta, userEdit)
	if not userEdit then
		return
	end

	if not p_currentRankingPlayerCount then
		return
	end

	if p_requestedRankingPlayers then
		return
	end

	local percent = value / widget:getMaximum()

	if percent > 0.9 and p_currentRankingVisiblePlayersTo < p_currentRankingPlayerCount then
		local from = p_currentRankingVisiblePlayersTo + 1
		local to = math.min(p_currentRankingVisiblePlayersTo + 100, p_currentRankingPlayerCount)

		requestMoreRankingPlayers(p_currentRankingMode, from, to)
	end
end
