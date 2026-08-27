-- chunkname: @/assets/modules/game_duel/tournament.klua

local p_logWindow, p_rankWindow, p_tournamentTable, p_loadingLabel
local p_ranks = {}
local p_teams = {}
local p_tournaments = {}
local p_createDuelEvents = {}

function initTournament()
	e_styler:import("tournament_duel"):import("tournament_log"):import("tournament_rank")

	p_duelWindow = e_styler:createWidget("TournamentDuelWindow", g_gameRootPanel)
	p_logWindow = e_styler:createWidget("TournamentLogWindow", g_gameRootPanel)
	p_rankWindow = e_styler:createWidget("TournamentRankWindow", g_gameRootPanel)
	p_tournamentTable = p_rankWindow:rchild("tournamentTableData")
	p_loadingLabel = p_logWindow:rchild("loadingLabel")

	e_guarder:acquireMany(p_duelWindow, p_logWindow, p_rankWindow)
	e_guarder:connect(modules.game_notification, "onNotificationReceive", onNotificationReceive)

	e_guarderEvents = e_guarder.new()
end

function terminateTournament()
	e_guarderEvents:destroy()
	e_guarder:destroy()
end

function closeAll()
	p_duelWindow:hide()
	p_logWindow:hide()
	p_rankWindow:hide()
	e_guarderEvents:releaseAll()
end

function parseTeam(tournament, teamId, widget)
	local team = tournament.teams[teamId]

	for i, player in ipairs(team.players) do
		if player.clan ~= "none" then
			local clan = e_styler:createWidget("TournamentTreeClan", widget)
			local marginTop = 20 * (i - 1) + 3

			clan:setMarginTop(tostring(marginTop) .. "sp")

			if i == 2 then
				clan:setMarginTop(tostring(marginTop - 2) .. "sp")
			end

			clan:setImageSource(gameutil.getClanImage(player.clan))
		end
	end

	local teamText = parseTeamName(team, "\n")

	widget:setText(teamText)
end

function fillRounds(tournament, startRound)
	local winnersByRound = {}
	local rounds = tournament.rounds
	local maxPlayers = tournament.mode
	local logTree = p_logWindow:rchild("logTree")

	logTree:destroyChildren()
	e_guarderEvents:releaseAll()
	table.clear(p_createDuelEvents)

	local vMargin = dpunittopixels("10sp")
	local headerMargin = dpunittopixels("60sp")
	local baseWidth = dpunittopixels("60sp")
	local baseHeight = maxPlayers * dpunittopixels("20sp")

	for _, team in pairs(tournament.teams) do
		for _, player in ipairs(team.players) do
			baseWidth = math.max(baseWidth, 10 * #player.name)
		end
	end

	local labels = {}

	for roundNumber = startRound, #rounds do
		local duels = rounds[roundNumber]
		local duelCount = #duels
		local marginTop = 0
		local marginLeft = (roundNumber - startRound) * (baseWidth + 10)
		local labelCount = e_styler:createWidget("TournamentTreeHeader", logTree)

		labelCount:setWidth(baseWidth)
		labelCount:setMarginLeft(marginLeft)
		labelCount:setOn(roundNumber % 2 == 0)
		table.insert(labels, labelCount)

		local roundWinners = {
			round = roundNumber,
			winners = {}
		}

		table.insert(winnersByRound, roundWinners)

		local teamCount = 0
		local trackedTeams = {}
		local i = 1
		local createDuelsEvent = e_guarderEvents:cycleEvent(function()
			local duel = duels[i]
			local isHidden = true
			local toCheck = {
				duel
			}

			while #toCheck > 0 do
				local check = toCheck[1]

				table.remove(toCheck, 1)

				if check.team1Id ~= check.team2Id or not trackedTeams[check.team1Id] then
					isHidden = false

					break
				end

				if check.prev1 then
					table.insert(toCheck, check.prev1)
				end

				if check.prev2 then
					table.insert(toCheck, check.prev2)
				end
			end

			if i == 1 then
				marginTop = headerMargin + (math.pow(2, roundNumber - startRound) - 1) * (vMargin / 2 + baseHeight / 2)
			end

			if not isHidden then
				local label1 = e_styler:createWidget("TournamentTreeElement", logTree)

				parseTeam(tournament, duel.team1Id, label1)
				label1:setSize({
					width = baseWidth,
					height = baseHeight
				})
				label1:setMarginTop(marginTop)
				label1:setMarginLeft(marginLeft)

				if duel.team1Id == tournament.winner then
					label1:change()
				elseif duel.team1Id == duel.winner then
					label1:on()
				else
					local color = label1:getColor()

					color.a = color.a * 0.5

					label1:setColor(color)
				end

				if duel.team1Id ~= duel.team2Id then
					connect(label1, "onClick", function()
						g_game.sendExtended(e_opcode, "pokemons-round", tournament.id, roundNumber, duel.team1Id, duel.team2Id)
					end)
				end

				duel.label1 = label1

				local border1Top = e_styler:createWidget("TournamentTreeBorder1Top", logTree)

				border1Top:setMarginLeft(marginLeft + baseWidth)
				border1Top:setMarginTop(marginTop + baseHeight / 2)
				border1Top:setHeight((baseHeight + vMargin) * math.pow(2, roundNumber - startRound) / 2 + 1)

				if duel.team1Id == tournament.winner then
					border1Top:setBorderColor(Color.fromAlias("pallet-yellow-idle"))

					roundWinners.winners[duel.team1Id] = true
				elseif duel.team1Id == duel.winner then
					border1Top:setBorderColor(Color.fromAlias("success"))

					roundWinners.winners[duel.team1Id] = true
				end

				duel.border1Top = border1Top

				if duel.team1Id ~= duel.team2Id then
					local border1Bottom = e_styler:createWidget("TournamentTreeBorder1Bottom", logTree)

					border1Bottom:setMarginLeft(marginLeft + baseWidth)
					border1Bottom:setHeight((baseHeight + vMargin) * math.pow(2, roundNumber - startRound) / 2)
					border1Bottom:setMarginTop(marginTop + baseHeight / 2 + border1Bottom:getHeight())

					if duel.team2Id == tournament.winner then
						border1Bottom:setBorderColor(Color.fromAlias("pallet-yellow-idle"))

						roundWinners.winners[duel.team2Id] = true
					elseif duel.team2Id == duel.winner then
						border1Bottom:setBorderColor(Color.fromAlias("success"))

						roundWinners.winners[duel.team2Id] = true
					end

					duel.border1Bottom = border1Bottom
				end

				local border2 = e_styler:createWidget("TournamentTreeBorder2", logTree)

				border2:setMarginLeft(marginLeft + baseWidth + 5)
				border2:setMarginTop(marginTop + baseHeight / 2 + (baseHeight / 2 + vMargin / 2) * math.pow(2, roundNumber - startRound))

				if duel.winner == tournament.winner then
					border2:setBorderColor(Color.fromAlias("pallet-yellow-idle"))
				elseif duel.winner == 0 then
					border2:setBorderColor("red")
				end

				duel.border2 = border2
			end

			marginTop = marginTop + (baseHeight + vMargin) * math.pow(2, roundNumber - startRound)

			if not isHidden and duel.team1Id ~= duel.team2Id then
				local label2 = e_styler:createWidget("TournamentTreeElement", logTree)

				parseTeam(tournament, duel.team2Id, label2)
				label2:setMarginTop(marginTop)
				label2:setMarginLeft(marginLeft)
				label2:setSize({
					width = baseWidth,
					height = baseHeight
				})

				if duel.team2Id == tournament.winner then
					label2:change()
				elseif duel.team2Id == duel.winner then
					label2:on()
				else
					local color = label2:getColor()

					color.a = color.a * 0.5

					label2:setColor(color)
				end

				if duel.team1Id ~= duel.team2Id then
					connect(label2, "onClick", function()
						g_game.sendExtended(e_opcode, "pokemons-round", tournament.id, roundNumber, duel.team1Id, duel.team2Id)
					end)
				end

				if duel.prev2 and duel.prev2.team1Id == duel.prev2.team2Id and duel.prev2.label1 then
					local oldY = label2:getY()

					label2:setMarginTop(duel.prev2.label1:getMarginTop())

					local prev2Border1Top = duel.prev2.border1Top

					if prev2Border1Top then
						duel.prev2.border1Top = nil

						prev2Border1Top:destroy()
					end

					if duel.prev2.border2 then
						duel.prev2.border2:setMarginTop(label2:getMarginTop() + label2:getHeight() / 2)
						duel.prev2.border2:setMarginLeft(duel.prev2.border2:getMarginLeft() - 5)
						duel.prev2.border2:setWidth(duel.prev2.border2:getWidth() * 2)
					end

					if duel.border1Bottom then
						duel.border1Bottom:setHeight(duel.border1Bottom:getHeight() - (oldY - label2:getY()))
					end
				end
			end

			marginTop = marginTop + (baseHeight + vMargin) * math.pow(2, roundNumber - startRound)

			if duel.team1Id ~= duel.team2Id then
				teamCount = teamCount + 2
				trackedTeams[duel.team1Id] = true
				trackedTeams[duel.team2Id] = true
			elseif not trackedTeams[duel.team1Id] then
				trackedTeams[duel.team1Id] = true
				teamCount = teamCount + 1
			end

			i = i + 1
		end, 10, true)

		createDuelsEvent:setCondition(function()
			local continue = i <= duelCount

			if not continue then
				p_createDuelEvents[createDuelsEvent] = nil

				labelCount:setText(string.format("Round %d\nTeams: %d", roundNumber, teamCount))

				if table.empty(p_createDuelEvents) then
					p_loadingLabel:hide()

					local scrollHeight = logTree:getChildrenRect().height + 10

					for _, label in ipairs(labels) do
						label:setHeight(scrollHeight)
					end
				end
			end

			return continue
		end)

		p_createDuelEvents[createDuelsEvent] = true
	end

	if tournament.winner ~= 0 then
		local winnerMarginLeft = (#rounds - startRound + 1) * (baseWidth + 10)
		local labelCountWinner = e_styler:createWidget("TournamentTreeHeader", logTree)

		labelCountWinner:setText(tr("Winner"))
		labelCountWinner:setWidth(baseWidth)
		labelCountWinner:setMarginLeft(winnerMarginLeft)
		labelCountWinner:setOn((#rounds + 1) % 2 == 0)
		table.insert(labels, labelCountWinner)

		local winnerLabel = e_styler:createWidget("TournamentTreeElement", logTree)

		winnerLabel:setSize({
			width = baseWidth,
			height = baseHeight
		})
		parseTeam(tournament, tournament.winner, winnerLabel)

		marginTop = 60 + (math.pow(2, #rounds - startRound + 1) - 1) * (vMargin / 2 + winnerLabel:getHeight() / 2)

		winnerLabel:setMarginTop(marginTop .. "sp")
		winnerLabel:setMarginLeft(winnerMarginLeft)
		winnerLabel:change()
	end

	p_loadingLabel:show()

	tournament.winnersByRound = winnersByRound

	cleanTournamentWidgets(tournament)
end

function _transformTeamsPacket(teams)
	local t = {}

	for teamId, players in pairs(teams) do
		t[teamId] = {
			players = {}
		}

		for index, player in pairs(players) do
			t[teamId].players[index] = {
				name = player[1],
				clan = player[2]
			}
		end
	end

	return t
end

function _transformRoundsPacket(rounds)
	local r = {}

	for roundId, duels in ipairs(rounds) do
		r[roundId] = {}

		for index, duel in ipairs(duels) do
			r[roundId][index] = {
				team1Id = duel[1],
				team2Id = duel[2],
				winner = duel[3],
				winType = duel[4]
			}
		end
	end

	return r
end

function sortRounds(tournament)
	local rounds = tournament.rounds

	for i = #rounds - 1, 1, -1 do
		local duels = rounds[i + 1]
		local prevDuels = rounds[i]
		local newPrevDuels = {}

		for _, duel in ipairs(duels) do
			local found1, found2

			for j, prevDuel in ipairs(prevDuels) do
				if prevDuel.team1Id == duel.team1Id or prevDuel.team2Id == duel.team1Id then
					found1 = true
					prevDuel.next = duel
					duel.prev1 = prevDuel

					table.insert(newPrevDuels, prevDuel)
					table.remove(prevDuels, j)

					break
				end
			end

			for j, prevDuel in ipairs(prevDuels) do
				if prevDuel.team1Id == duel.team2Id or prevDuel.team2Id == duel.team2Id then
					prevDuel.next = duel

					table.insert(newPrevDuels, prevDuel)
					table.remove(prevDuels, j)

					if not found1 then
						found1 = true

						do
							local tmp = duel.team1Id

							duel.team1Id = duel.team2Id
							duel.team2Id = tmp
							duel.prev1 = prevDuel

							table.insert(newPrevDuels, {
								team1Id = duel.team2Id,
								team2Id = duel.team2Id,
								winner = duel.team2Id,
								next = duel
							})

							duel.prev2 = newPrevDuels[#newPrevDuels]
							found2 = true
						end

						break
					end

					found2 = true
					duel.prev2 = prevDuel

					break
				end
			end

			if found1 and found2 then
				duel.parsed = true
			end

			if not found1 then
				duel.skip = duel.team1Id

				table.insert(newPrevDuels, {
					team1Id = duel.skip,
					team2Id = duel.skip,
					winner = duel.skip,
					next = duel
				})

				duel.prev1 = newPrevDuels[#newPrevDuels]
			end

			if not found2 then
				duel.skip = duel.team2Id

				table.insert(newPrevDuels, {
					team1Id = duel.skip,
					team2Id = duel.skip,
					winner = duel.skip,
					next = duel
				})

				duel.prev2 = newPrevDuels[#newPrevDuels]
			end
		end

		for _, duel in ipairs(prevDuels) do
			table.insert(newPrevDuels, duel)
		end

		rounds[i] = newPrevDuels
	end
end

function onReceiveTournamentOpcode(params)
	if params.action == "rank" then
		showRanks(params.modes, params.names, params.ranksNames, params.ranks)
	elseif params.action == "rank-update" then
		p_ranks[params.rankId] = p_ranks[params.rankId] or {}
		p_ranks[params.rankId][params.optionId] = params.rank
	elseif params.action == "tournaments" then
		updateTournaments(params.tournaments)
		p_logWindow:setVisible(true)
		p_logWindow:raise()
		p_logWindow:focus()
	elseif params.action == "tournament" then
		local tournament = getTournament(params.id)

		tournament.teams = {}
		tournament.rounds = {}
	elseif params.action == "tournament-round" then
		local tournament = getTournament(params.id)

		tournament.rounds[params.round] = params.matches
	elseif params.action == "tournament-teams" then
		local tournament = getTournament(params.id)

		for k, v in pairs(params.teams) do
			tournament.teams[k] = v
		end
	elseif params.action == "tournament-pokemons" then
		local tournament = getTournament(params.id)
		local team1Rounds = params.team1 or {
			players = {}
		}
		local team2Rounds = params.team2 or {
			players = {}
		}

		parsePokemons(tournament, team1Rounds, team2Rounds, params.team1Id, params.team2Id, params.roundId)
	elseif params.action == "tournament-ready" then
		local tournament = getTournament(params.id)

		tournament.teams = _transformTeamsPacket(tournament.teams)
		tournament.rounds = _transformRoundsPacket(tournament.rounds)

		sortRounds(tournament)
		setupTournament(params.id)
	else
		return false
	end

	return true
end

function parseTeamName(team, separator)
	local teamName

	for i, player in ipairs(team.players) do
		if i == 1 then
			teamName = player.name
		else
			teamName = teamName .. separator .. player.name
		end
	end

	return teamName
end

function parseTeamPokemon(teamRound, teamPanel)
	teamPanel:destroyChildren()

	for playerId, pokemons in pairs(teamRound.players) do
		local pokemonPanel = e_styler:createWidget("TournamentDuelPokemon", teamPanel)

		for i = 1, 6 do
			local pokemon = pokemons[i]
			local panel = e_styler:createWidget("PokePanel", pokemonPanel)

			if not pokemon then
				panel:child("pokeImage"):setImageSource("/assets/images_ui/pokeball_empty")
				panel:check()
			else
				panel:child("pokeImage"):setImageSource(gameutil.getPokeImage(pokemon.pokemonId, pokemon.shinyId))
				panel:setTooltip(pokemon.name)
			end
		end
	end
end

function parsePokemons(tournament, team1Round, team2Round, team1Id, team2Id, roundNumber)
	local duel

	for _, checkDuel in ipairs(tournament.rounds[roundNumber]) do
		if checkDuel.team1Id == team1Id and checkDuel.team2Id == team2Id then
			duel = checkDuel
		end
	end

	local team1 = tournament.teams[team1Id]
	local team1Name = parseTeamName(team1, " " .. tr("and") .. " ")

	p_duelWindow:child("team1"):setText(team1Name)

	local team1Panel = p_duelWindow:child("team1Pokemon")

	parseTeamPokemon(team1Round, team1Panel)

	local team1Status = p_duelWindow:child("team1Status")

	team1Status:setOn(duel.winner == team1Id)

	local team2 = tournament.teams[team2Id]
	local team2Name = parseTeamName(team2, " " .. tr("and") .. " ")

	p_duelWindow:child("team2"):setText(team2Name)

	local team2Panel = p_duelWindow:child("team2Pokemon")

	parseTeamPokemon(team2Round, team2Panel)

	local team2Status = p_duelWindow:child("team2Status")

	team2Status:setOn(duel.winner == team2Id)
	p_duelWindow:setVisible(true)
	p_duelWindow:raise()
	p_duelWindow:focus()
end

function updateTournaments(tournaments, nextTournament)
	p_tournaments = tournaments

	local nextTournamentLabel = p_logWindow:rchild("nextTournamentLabel")

	if nextTournament and nextTournament ~= 0 then
		local date = os.date("%H:%M", nextTournament)

		nextTournamentLabel:setText(tr("Next tournament at %s", date))
	else
		nextTournamentLabel:clearText()
	end

	local tournamentsCombo = p_logWindow:rchild("tournaments")

	tournamentsCombo:clearOptions()

	for i, tournament in ipairs(tournaments) do
		local name

		if tournament.name and tournament.name ~= "" then
			name = string.format("%s %sv%s - %s", tournament.name, tournament.mode, tournament.mode, os.date("%d/%m/%Y - %H:%M", tournament.startTime))
		else
			name = os.date("%d/%m/%Y - %H:%M", tournament.startTime)
		end

		tournamentsCombo:addOption(name, tournament.id)
	end
end

function cleanTournamentWidgets(tournament)
	for _, duels in ipairs(tournament.rounds) do
		for _, duel in ipairs(duels) do
			duel.label1 = nil
			duel.label2 = nil
			duel.border1Top = nil
			duel.border1Bottom = nil
			duel.border2 = nil
		end
	end
end

function getTournament(tournamentId)
	for _, tournament in ipairs(p_tournaments) do
		if tournament.id == tournamentId then
			return tournament
		end
	end
end

function setupTournament(tournamentId)
	local tournamentsCombo = p_logWindow:rchild("tournaments")
	local currentTournamentId = tournamentsCombo:getCurrentOption().data

	if currentTournamentId ~= tournamentId then
		return
	end

	local tournament = getTournament(tournamentId)
	local clans = {}

	for teamId, team in pairs(tournament.teams) do
		for i, player in ipairs(team.players) do
			if player.name == "" then
				player.name = tostring(teamId) .. "_" .. i
			end

			clans[player.clan] = (clans[player.clan] or 0) + 1
		end
	end

	local clansText = {}

	for clanName, count in pairs(clans) do
		table.insert(clansText, string.format("%s: %d", clanName, count))
	end

	table.sort(clansText)

	local startRound = math.max(1, #tournament.rounds - 4)

	fillRounds(tournament, startRound)

	local roundsCombo = p_logWindow:rchild("rounds")

	roundsCombo:clearOptions()

	for i = startRound, 1, -1 do
		local text = string.format("%d - %d", i, #tournament.rounds)

		roundsCombo:addOption(text, i)
	end

	local players = 0

	for _, team in pairs(tournament.teams) do
		players = players + #team.players
	end

	local duelTeams = {}

	for roundNumber, round in ipairs(tournament.rounds) do
		for _, duel in ipairs(round) do
			if duel.team1Id ~= duel.team2Id and duel.winner ~= 0 then
				duelTeams[duel.team1Id] = true
				duelTeams[duel.team2Id] = true
			end
		end
	end

	local participatedPlayers = 0

	for teamId, _ in pairs(duelTeams) do
		local team = tournament.teams[teamId]

		participatedPlayers = participatedPlayers + #team.players
	end

	local tournamentInfo = p_logWindow:rchild("tournamentInfo")

	tournamentInfo:setText(tr("Subscriptions: %d Disqualified: %d", players, players - participatedPlayers))
	tournamentInfo:setTooltip(table.concat(clansText, "\n"))

	p_logWindow.tournamentId = tournamentId

	p_logWindow:rchild("copyResults"):setVisible(g_game.isGM())
end

function onTournamentChange()
	local tournamentsCombo = p_logWindow:rchild("tournaments")
	local tournamentId = tournamentsCombo:getCurrentOption().data

	p_logWindow.tournamentId = nil

	g_game.sendExtended(e_opcode, "tournament", tournamentId)
end

function onRoundsChange()
	local tournamentsCombo = p_logWindow:rchild("tournaments")
	local tournamentId = tournamentsCombo:getCurrentOption().data
	local roundsCombo = p_logWindow:rchild("rounds")
	local startRound = roundsCombo:getCurrentOption().data
	local tournament = getTournament(tournamentId)

	fillRounds(tournament, startRound)
end

function showRanks(modes, names, ranksNames, ranks)
	local ranksCombo = p_rankWindow:rchild("ranks")

	ranksCombo:clearOptions()

	for i, name in ipairs(ranksNames) do
		ranksCombo:addOption(name, i)
	end

	local modesCombo = p_rankWindow:rchild("modes")

	modesCombo:clearOptions()

	for i, name in ipairs(modes) do
		modesCombo:addOption(name, i)
	end

	local namesCombo = p_rankWindow:rchild("names")

	namesCombo:clearOptions()

	for i, name in ipairs(names) do
		namesCombo:addOption(name, i)
	end

	updateRanksComboBox()
	p_rankWindow:show()
	p_rankWindow:raise()
	p_rankWindow:focus()
end

function updateRanksComboBox()
	local ranksCombo = p_rankWindow:rchild("ranks")
	local rankId = ranksCombo:getCurrentOption().data
	local rank = p_ranks[rankId]

	if not rank then
		return
	end

	local modesCombo = p_rankWindow:rchild("modes")
	local modeId = modesCombo:getCurrentOption().text
	local namesCombo = p_rankWindow:rchild("names")
	local nameId = namesCombo:getCurrentOption().text
	local optionId = modeId .. " " .. nameId
	local rankList = rank[optionId]

	if rankList then
		p_tournamentTable:destroyChildren()

		for id, item in ipairs(rankList) do
			local player = e_styler:createWidget("TournamentRow", p_tournamentTable)

			player.id = item.id or id
			player.value = item

			local valueId = player:rchild("rankId")

			valueId:setText(id)

			local valueText = player:rchild("rankName")

			if item.text == "none" then
				valueText:setText(tr("No clan"))
			else
				valueText:setText(item.text)
			end

			local valueCount = player:rchild("rankCount")

			valueCount:setText(item.count)

			if id >= 1 and id <= 3 then
				valueText:setIconSource("@FontAwesome-flat-16sp-xf5a2")
			end

			if id == 1 then
				valueText:setIconColor("#FFD700")
			elseif id == 2 then
				valueText:setIconColor("#C0C0C0")
			elseif id == 3 then
				valueText:setIconColor("#9C5221")
			end

			if g_game.getLocalPlayer():getName():lower() == item.text:lower() then
				valueId:setOn(true)
				valueText:setOn(true)
				valueCount:setOn(true)
				p_tournamentTable:moveChildToIndex(player, 1)
			end
		end
	end
end

function onNotificationReceive(params)
	if params.type ~= "tournament" then
		return
	end

	addTournamentNotification(params)

	return true
end

function addTournamentNotification(params)
	local minLevel = params.level[1]
	local maxLevel = params.level[2]
	local startTime = os.date("%H:%M", os.time() + params.startsIn)
	local notificationId = string.format("tournament-%s-%s-%s", startTime, minLevel, maxLevel)
	local notification = modules.game_notification.getNotification(notificationId)

	if notification then
		modules.game_notification.markUnreadNotification(notification)
	else
		local levelRange = string.format("%s-%s", minLevel, maxLevel)

		if maxLevel >= 900 then
			levelRange = string.format("%s+", minLevel)
		end

		local mode = string.format("%s vs %s", params.mode, params.mode)
		local title = tr("Tournament %s", levelRange)
		local description = tr("%s starts at %s!", mode, startTime)
		local message = tr("The %s tournament for level %s starts at %s.", mode, levelRange, startTime)

		if params.rules then
			message = message .. "\n" .. tr("Rules: %s", params.rules)
		end

		local function callback()
			local msgBox = UIMessageBox.displayOkBox("MessageBox", "xf091", message)

			msgBox:setDestroyOnLoseFocus(true)
		end

		local notification = modules.game_notification.addNotificationId(notificationId, title, description, "xf091", nil, callback)

		notification.params = params
	end
end

function getRoundStage(round, maxRound)
	local diff = maxRound - round

	if diff == 0 then
		return tr("Champion")
	elseif diff == 1 then
		return string.format("%s (%s)", tr("Runner-up"), tr("Lost in round %s", round + 1))
	elseif diff == 2 then
		return string.format("%s (%s)", tr("Semifinals"), tr("Lost in round %s", round + 1))
	elseif diff == 3 then
		return string.format("%s (%s)", tr("Quarterfinals"), tr("Lost in round %s", round + 1))
	elseif diff == 4 then
		return string.format("%s (%s)", tr("Round of 16"), tr("Lost in round %s", round + 1))
	elseif diff == 5 then
		return string.format("%s (%s)", tr("Round of 32"), tr("Lost in round %s", round + 1))
	else
		return tr("Lost in round %s", round + 1)
	end
end

function copyTournamentResults()
	local tournamentId = p_logWindow.tournamentId

	if not tournamentId then
		return
	end

	local winnersMapped = {}
	local tournament = getTournament(tournamentId)
	local winnersByRound = tournament.winnersByRound

	for i = #winnersByRound, 1, -1 do
		local roundConfig = winnersByRound[i]
		local round = roundConfig.round
		local winners = roundConfig.winners

		roundConfig.parsedWinners = {}

		for winner in pairs(winners) do
			if not winnersMapped[winner] then
				local team = tournament.teams[winner]
				local teamName = parseTeamName(team, " " .. tr("and") .. " ")

				table.insert(roundConfig.parsedWinners, teamName)

				winnersMapped[winner] = true
			end
		end
	end

	local str = ""
	local maxRound = winnersByRound[#winnersByRound].round

	for i = #winnersByRound, 1, -1 do
		local roundConfig = winnersByRound[i]

		str = string.format("%s%s\n", str, getRoundStage(roundConfig.round, maxRound))

		for winner in ivalues(roundConfig.parsedWinners) do
			str = string.format("%s%s\n", str, winner)
		end

		str = str .. "\n"
	end

	str = str:gsub("\n+$", "")

	g_window.setClipboardText(str)
end
