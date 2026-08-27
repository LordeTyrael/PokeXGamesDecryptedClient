-- chunkname: @/assets/modules/game_improvedduel/duel.klua

local p_duelWindow, p_createDuelWindow, p_receivedInvitations, p_sentInvitations, p_invitationsOwnerControls, p_inviteName, p_suggestedInvites, p_firstTeamPlayers, p_secondTeamPlayers, p_pokeballsPanel, p_createDuel, p_leaveDuel, p_startDuel, p_changeTeamArrows, p_optionPokeballsPanel, p_optionClanBonusPanel, p_optionFreezeTime, p_optionLevelCapValue, p_levelCap
local p_opCode = AdditionalExtendedIds.ImprovedDuel
local p_owner = false
local p_started = false
local p_duelModeOptions = {
	[0] = tr("Classic"),
	(tr("Rounds"))
}
local p_teamsIcons = {
	{
		invitee = Shield.WhiteYellow,
		member = Shield.Yellow,
		owner = Shield.YellowSharedExp
	},
	{
		invitee = Shield.WhiteBlue,
		member = Shield.Blue,
		owner = Shield.BlueSharedExp
	}
}
local p_temporaryInvite
local p_receivedInvites = {}
local p_invites = {}
local p_members = {}

function init()
	e_styler = g_styler:fork("duel"):import("create_duel")
	p_duelWindow = e_styler:createWidget("DuelWindow", g_gameRootPanel)
	p_createDuelWindow = e_styler:createWidget("CreateDuelWindow", g_gameRootPanel)

	getTopMenuButton():hide()

	p_joinDuel = p_duelWindow:recursiveGetChildById("joinTeam")
	p_createDuel = p_duelWindow:recursiveGetChildById("createDuel")
	p_leaveDuel = p_duelWindow:recursiveGetChildById("leaveDuel")
	p_startDuel = p_duelWindow:recursiveGetChildById("startDuel")
	p_changeTeamArrows = p_duelWindow:recursiveGetChildById("changeTeamArrows")
	p_inviteName = p_duelWindow:recursiveGetChildById("inviteName")
	p_sentInvitations = p_duelWindow:recursiveGetChildById("sentInvitations")
	p_receivedInvitations = p_duelWindow:recursiveGetChildById("receivedInvitations")
	p_invitationsOwnerControls = p_duelWindow:recursiveGetChildById("invitationsOwnerControls")
	p_firstTeamPlayers = p_duelWindow:recursiveGetChildById("firstTeamPlayers")
	p_secondTeamPlayers = p_duelWindow:recursiveGetChildById("secondTeamPlayers")
	p_duelMode = p_duelWindow:recursiveGetChildById("modes")

	for mode, name in pairs(p_duelModeOptions) do
		p_duelMode:addOption(name, mode)
	end

	p_pokeballsPanel = p_duelWindow:recursiveGetChildById("pokeballsPanel")
	p_clanBonusPanel = p_duelWindow:recursiveGetChildById("clanBonus")
	p_freezeTime = p_duelWindow:recursiveGetChildById("freezeTime")
	p_betValue = p_duelWindow:recursiveGetChildById("betValue")
	p_levelCap = p_duelWindow:recursiveGetChildById("levelCap")
	p_optionDuelMode = p_createDuelWindow:recursiveGetChildById("modes")

	for mode, name in pairs(p_duelModeOptions) do
		p_optionDuelMode:addOption(name, mode)
	end

	p_optionPokeballsPanel = p_createDuelWindow:recursiveGetChildById("pokeballsPanel")
	p_optionClanBonusPanel = p_createDuelWindow:recursiveGetChildById("clanBonus")
	p_optionFreezeTime = p_createDuelWindow:recursiveGetChildById("freezeTime")
	p_optionBetValue = p_createDuelWindow:recursiveGetChildById("betValue")
	p_optionLevelCapValue = p_createDuelWindow:recursiveGetChildById("levelCap")
	e_guarder = guarder.new(p_duelWindow, p_createDuelWindow)

	e_guarder:connect(Creature, "onAppear", onCreatureAppear)
	e_guarder:connect(g_game, "onGameEnd", onGameEnd)
	e_guarder:connect(g_game, "onGameStart", onGameStart)
	g_game.handleExtended(p_opCode, onReceiveOpCode)
end

function terminate()
	g_game.unhandleExtended(p_opCode, onReceiveOpCode)
	sendLeaveDuel()

	if p_suggestedInvites then
		p_suggestedInvites:destroy()

		p_suggestedInvites = nil
	end

	p_duelWindow = nil
	p_createDuelWindow = nil

	e_guarder:destroy()
end

function toggle(params)
	if getTopMenuButton():isOn() then
		closeDuelsWindow()
	else
		showDuelsWindow(true)
	end
end

function getTopMenuButton()
	return modules.game_topmenu.getButton("duelButton")
end

function onGameStart()
	local player = g_game.getLocalPlayer()

	if player then
		player.duelSuggestInvite = {}
		player.lastInvites = {}
	end
end

function onGameEnd()
	p_receivedInvitations:getChildById("receivedInvitationsList"):destroyChildren()
	resetToDefault()
	closeAll()
	deactivateDuelButton()

	p_owner = false
	p_receivedInvites = {}
	p_invites = {}
	p_members = {}
end

function onCreatureAppear(creature)
	local player = g_game.getLocalPlayer()

	if player and player == creature and (isMember(player) or isInvitee(player) or hasReceivedInvitations()) then
		local creatures = g_map.getSpectators(player:getPosition(), false)

		for _, seeing in ipairs(creatures) do
			if seeing:isPlayer() then
				updateCreatureIcon(seeing:getId())
			end
		end
	end

	if creature:isPlayer() then
		updateCreatureIcon(creature:getId())
	end
end

function onReceiveOpCode(params)
	local params = params or {}

	if params.action == "invite-received" then
		activateDuelButton()
		addReceivedInvitations({
			params.invite
		})
	elseif params.action == "invite-received-removed" then
		removeReceivedInvitations({
			params.invite
		})
	elseif params.action == "invite-add" then
		addMembersInvitation({
			params.invite
		})
	elseif params.action == "invite-remove" then
		removeMembersInvitation({
			params.invite
		})
	elseif params.action == "invite-update" then
		addMembersInvitation(params.invites)
	elseif params.action == "member-join" then
		addMembers({
			params.member
		})
	elseif params.action == "members" then
		updateDuelMembers(params.members)
	elseif params.action == "member-leave" then
		removeMembers({
			params.member
		})
	elseif params.action == "member-team" then
		local teamId = params.member.teamId

		params.member.teamId = params.member.oldTeamId

		removeMembers({
			params.member
		}, true)

		params.member.teamId = teamId

		addMembers({
			params.member
		})
	elseif params.action == "members-update" then
		addMembers(params.members)
	elseif params.action == "duel-owner" then
		updateDuelOwner()
	elseif params.action == "duel-info" then
		updateDuelInfo(params)
	elseif params.action == "success-create" then
		onDuelCreate()
	elseif params.action == "success-start" then
		onDuelStart()
	end
end

function isMember(creature)
	return p_members[creature:getId()]
end

function isInvitee(creature)
	return p_invites[creature:getId()]
end

function isInviter(creature)
	return p_receivedInvites[creature:getId()]
end

function isOwner(creature)
	if not creature then
		return p_owner
	end

	local member = p_members[creature:getId()]

	return member and member.owner
end

function isDuelStarted()
	return p_started
end

function hasReceivedInvitations()
	return not table.empty(p_receivedInvites)
end

function getDuelTeamId(creature)
	local cid = creature:getId()

	if isMember(creature) then
		return p_members[cid].teamId
	elseif isInvitee(creature) then
		return p_invites[cid].teamId
	elseif isInviter(creature) then
		return p_receivedInvites[cid].teamId
	end

	return 0
end

function getCreatureDuelIcon(creature)
	local icon = p_teamsIcons[getDuelTeamId(creature)]
	local player = g_game.getLocalPlayer()

	if isMember(creature) then
		if isOwner(creature) then
			return icon.owner
		end

		return icon.member
	elseif isInvitee(creature) then
		return icon.invitee
	elseif isInviter(creature) then
		return icon.owner
	elseif player and hasReceivedInvitations() and creature:getId() == player:getId() then
		return Shield.WhiteBlue
	end

	return Shield.None
end

function updateCreatureIcon(creatureId)
	local creature = g_map.getCreatureById(creatureId)

	if creature then
		local icon = getCreatureDuelIcon(creature)
		local imagePath, blink = getShieldImagePathAndBlink(icon)

		creature:setShield(icon)

		if imagePath then
			creature:setShieldTexture(imagePath, blink)
		end
	end
end

function closeAll()
	closeDuelsWindow()
	closeCreateDuelWindow()
end

function closeDuelsWindow()
	getTopMenuButton():setOn(false)
	p_duelWindow:hide()

	if p_suggestedInvites then
		p_suggestedInvites:destroy()
	end
end

function closeCreateDuelWindow()
	p_createDuelWindow:hide()
end

function showDuelsWindow(focusFirst)
	getTopMenuButton():setOn(true)
	p_duelWindow:show()
	p_duelWindow:raise()
	p_duelWindow:focus()

	if focusFirst then
		local receivedInviteList = p_receivedInvitations:getChildById("receivedInvitationsList")
		local receivedInvite = receivedInviteList:getFirstChild()

		if receivedInvite then
			receivedInviteList:focusChild(receivedInvite, MouseFocusReason)
		end
	end
end

function showCreateDuelWindow(invitee)
	p_createDuelWindow:show()
	p_createDuelWindow:raise()
	p_createDuelWindow:focus()

	p_temporaryInvite = invitee
end

function openCreateDuelWindow()
	p_duelWindow:hide()
	showCreateDuelWindow()
end

function backToDuelsWindow()
	closeCreateDuelWindow()

	if getTopMenuButton():isOn() then
		showDuelsWindow(true)
	end
end

function deactivateDuelButton()
	getTopMenuButton():hide()
end

function activateDuelButton()
	getTopMenuButton():show()
end

function activateCreateButton()
	p_leaveDuel:hide()
	p_createDuel:show()
end

function activateLeaveButton()
	p_leaveDuel:show()
	p_createDuel:hide()
end

function onDuelCreate()
	p_joinDuel:hide()
	p_invitationsOwnerControls:show()
	p_changeTeamArrows:show()
	clean()
	closeCreateDuelWindow()
	showDuelsWindow()
	activateLeaveButton()
	activateDuelButton()
	p_startDuel:show()
	p_sentInvitations:show()
	p_receivedInvitations:hide()

	p_owner = true
end

function onDuelJoin()
	p_joinDuel:hide()
	activateLeaveButton()
	showDuelsWindow()
end

function onDuelLeave()
	resetToDefault()

	local receivedInvitations = p_receivedInvitations:getChildById("receivedInvitationsList"):getChildren()

	if #receivedInvitations == 0 then
		closeDuelsWindow()
		deactivateDuelButton()
	end

	p_invites = {}
	p_started = false
	p_owner = false

	local player = g_game.getLocalPlayer()

	if not player then
		return
	end

	for uid, member in pairs(p_members) do
		if not player.duelSuggestInvite[uid] then
			player.duelSuggestInvite[uid] = member.name
		end
	end

	p_members = {}

	local creatures = g_map.getSpectators(player:getPosition(), false)

	for i, creature in ipairs(creatures) do
		updateCreatureIcon(creature:getId())
	end
end

function onDuelStart()
	p_started = true

	p_startDuel:hide()
	closeAll()
end

function updateDuelOwner()
	p_owner = true

	for _, memberLabel in ipairs(p_firstTeamPlayers:getChildren()) do
		memberLabel:getChildById("remove"):setVisible(isOwner())
	end

	for _, memberLabel in ipairs(p_secondTeamPlayers:getChildren()) do
		memberLabel:getChildById("remove"):setVisible(isOwner())
	end

	p_joinDuel:hide()
	p_invitationsOwnerControls:show()

	if not p_started then
		p_startDuel:show()
	end

	p_changeTeamArrows:show()

	local player = g_game.getLocalPlayer()

	p_members[player:getId()].owner = true

	if player then
		updateCreatureIcon(player:getId())
	end
end

function addReceivedInvitations(invitations)
	if not p_sentInvitations:isVisible() then
		p_receivedInvitations:show()
	end

	local playersList = p_receivedInvitations:getChildById("receivedInvitationsList")

	for _, host in ipairs(invitations) do
		local invitedLabel = e_styler:createWidget("DuelInviteLabel", playersList)

		invitedLabel:setText(host.name)

		invitedLabel.hostUid = host.uid

		connect(invitedLabel, "onFocusChange", function(self, focused, reason)
			if focused and (reason == MouseFocusReason or reason == KeyboardFocusReason) then
				requestDuelInfo({
					uid = self.hostUid
				})
			end
		end)
		invitedLabel:getChildById("remove"):setEnabled(false)
		invitedLabel:setId(host.uid)

		p_receivedInvites[host.uid] = host

		updateCreatureIcon(host.uid)
	end

	local player = g_game.getLocalPlayer()

	if player then
		updateCreatureIcon(player:getId())
	end
end

function removeReceivedInvitations(invitations)
	local playersList = p_receivedInvitations:getChildById("receivedInvitationsList")

	for _, host in ipairs(invitations) do
		local invite = playersList:getChildById(host.uid)

		if invite then
			invite:destroy()
		end

		p_receivedInvites[host.uid] = nil

		updateCreatureIcon(host.uid)
	end

	local player = g_game.getLocalPlayer()

	if player then
		updateCreatureIcon(player:getId())
	end

	e_guarder:addEvent(function()
		if #playersList:getChildren() == 0 and not isMember(player) then
			deactivateDuelButton()
			closeAll()
		end
	end)
end

function addMembersInvitation(invitations)
	p_sentInvitations:show()
	p_receivedInvitations:hide()

	local playersList = p_sentInvitations:getChildById("sentInvitationsList")

	for _, invitee in ipairs(invitations) do
		local invitedLabel = e_styler:createWidget("DuelInviteLabel", playersList)

		invitedLabel:setText(invitee.name)

		invitedLabel.playerName = invitee.name
		invitedLabel.uid = invitee.uid

		invitedLabel:setId(invitee.uid)
		invitedLabel:getChildById("remove"):setEnabled(isOwner())

		p_invites[invitee.uid] = invitee

		updateCreatureIcon(invitee.uid)
	end
end

function removeMembersInvitation(invitations)
	local playersList = p_sentInvitations:getChildById("sentInvitationsList")

	for _, invitee in ipairs(invitations) do
		local invite = playersList:getChildById(invitee.uid)

		if invite then
			invite:destroy()
		end

		p_invites[invitee.uid] = nil

		updateCreatureIcon(invitee.uid)
	end
end

function addMembers(members)
	for _, member in ipairs(members) do
		local list = member.teamId == 1 and p_firstTeamPlayers or p_secondTeamPlayers
		local memberLabel = e_styler:createWidget("DuelMemberLabel", list)

		memberLabel.uid = member.uid

		memberLabel:setId(member.uid)
		memberLabel:setText(member.name)
		memberLabel:getChildById("remove"):setEnabled(isOwner())

		local player = g_game.getLocalPlayer()

		if player and player:getId() == member.uid then
			onDuelJoin()
		end

		if isMember(player) or player:getId() == member.uid then
			p_members[member.uid] = member
		end

		updateCreatureIcon(member.uid)
	end
end

function removeMembers(members, changeTeam)
	local selfLeave = false

	for _, member in ipairs(members) do
		local memberInfo = p_members[member.uid]

		if memberInfo then
			local list = memberInfo.teamId == 1 and p_firstTeamPlayers or p_secondTeamPlayers
			local memberWidget = list:getChildById(member.uid)

			if memberWidget then
				local player = g_game.getLocalPlayer()

				if player then
					player.duelSuggestInvite[member.uid] = memberWidget.playerName

					if player:getId() == member.uid then
						selfLeave = true
					end
				end

				memberWidget:destroy()
			end

			p_members[member.uid] = nil
		end

		updateCreatureIcon(member.uid)
	end

	if selfLeave and not changeTeam then
		onDuelLeave()
	end
end

function clean()
	p_firstTeamPlayers:destroyChildren()
	p_secondTeamPlayers:destroyChildren()
	p_sentInvitations:getChildById("sentInvitationsList"):destroyChildren()
end

function resetToDefault()
	clean()
	p_inviteName:setText("")
	p_sentInvitations:hide()
	p_receivedInvitations:show()
	p_invitationsOwnerControls:hide()
	p_joinDuel:show()
	p_createDuel:show()
	p_leaveDuel:hide()
	p_startDuel:hide()
	p_changeTeamArrows:hide()
end

function updateDuelMembers(members)
	p_firstTeamPlayers:destroyChildren()
	p_secondTeamPlayers:destroyChildren()
	addMembers(members)
end

function updateDuelInfo(info)
	local count = 0
	local pokeballs = p_pokeballsPanel:getChildren()

	for _, pokeball in pairs(pokeballs) do
		pokeball:setOn(count < info.minPokemon)

		count = count + 1
	end

	p_clanBonusPanel:setChecked(info.clanBonus)
	p_freezeTime:setValue(info.freezeTime)
	p_betValue:setText(info.bet.value / 100)

	if info.levelCap and info.levelCap > 0 then
		p_levelCap:setText(info.levelCap)
	else
		p_levelCap:clearText()
	end

	p_duelMode:setCurrentOption(p_duelModeOptions[info.mode])
end

function createDuel(fastDuel, invites)
	local minPokemon = 0
	local pokeballs = p_optionPokeballsPanel:getChildren()

	for _, pokeball in ipairs(pokeballs) do
		if pokeball:isOn() then
			minPokemon = minPokemon + 1
		end
	end

	local options = {
		mode = p_optionDuelMode:getCurrentOption().data,
		minPokemon = minPokemon,
		freezeTime = p_optionFreezeTime:getValue(),
		clanBonus = p_optionClanBonusPanel:isChecked(),
		bet = {
			value = tonumber(p_optionBetValue:getText())
		},
		levelCap = tonumber(p_optionLevelCapValue:getText()) or 0
	}
	local player = g_game.getLocalPlayer()

	if player then
		if invites then
			for _, invite in ipairs(invites) do
				table.insert(player.lastInvites, invite)
			end
		end

		if p_temporaryInvite then
			invites = invites or {}

			table.insert(player.lastInvites, p_temporaryInvite)
			table.insert(invites, p_temporaryInvite)

			p_temporaryInvite = nil
		end

		if fastDuel then
			invites = player.lastInvites
		end
	end

	sendCreateDuel(options, invites)
end

function joinDuel(ownerId)
	if not ownerId then
		local owner = p_receivedInvitations:getChildById("receivedInvitationsList"):getFocusedChild()

		if not owner then
			return
		end

		ownerId = owner.hostUid
	end

	if p_receivedInvites[ownerId] then
		local bet = p_receivedInvites[ownerId].bet

		if bet > 0 then
			local function callback()
				sendJoinDuel({
					uid = ownerId
				})
			end

			g_game.displayYesNoBox(tr("Are you sure you want to join this duel with a bet of %d dollars?", bet / 100), callback)
		else
			sendJoinDuel({
				uid = ownerId
			})
		end

		return
	end
end

function addInvitation(playerName)
	local teams = {
		{
			id = 1,
			count = 0
		},
		{
			id = 2,
			count = 0
		}
	}

	for _, member in pairs(p_members) do
		local foundTeam = false

		for _, team in pairs(teams) do
			if team.id == member.teamId then
				team.count = team.count + 1
				foundTeam = true

				break
			end
		end

		if not foundTeam then
			table.insert(teams, {
				count = 1,
				id = member.teamId
			})
		end
	end

	for _, invitee in pairs(p_invites) do
		local foundTeam = false

		for _, team in pairs(teams) do
			if team.id == invitee.teamId then
				team.count = team.count + 1
				foundTeam = true

				break
			end
		end

		if not foundTeam then
			table.insert(teams, {
				count = 1,
				id = invitee.teamId
			})
		end
	end

	table.sort(teams, function(a, b)
		return a.count < b.count
	end)

	if teams[1] then
		sendInvite({
			name = playerName,
			teamId = teams[1].id
		})
	end
end

function changeTeam(creature)
	if not isMember(creature) then
		return
	end

	local member = p_members[creature:getId()]
	local newTeamId = member.teamId == 1 and 2 or 1

	sendChangeMemberTeam({
		uid = creature:getId(),
		teamId = newTeamId
	})
end

function changeMemberTeam(newTeamId)
	local list = newTeamId == 2 and p_firstTeamPlayers or p_secondTeamPlayers
	local focused = list:getFocusedChild()

	if not focused then
		return
	end

	sendChangeMemberTeam({
		uid = focused.uid,
		teamId = newTeamId
	})
end

function sendCreateDuel(params, invites)
	params.action = "create"

	if invites then
		params.invites = invites
	end

	g_game.sendExtended(p_opCode, params)
end

function sendJoinDuel(params)
	params.action = "join"

	g_game.sendExtended(p_opCode, params)
end

function sendLeaveDuel()
	local params = {
		action = "leave"
	}

	g_game.sendExtended(p_opCode, params)

	local host = p_receivedInvitations:getChildById("receivedInvitationsList"):getFocusedChild()

	if host then
		requestDuelInfo({
			uid = host.hostUid
		})
	end
end

function sendInvite(params)
	params.action = "invite"

	local player = g_game.getLocalPlayer()

	if player then
		table.insert(player.lastInvites, params)
	end

	g_game.sendExtended(p_opCode, params)
end

function sendRemoveInvitation(params)
	params.action = "remove-invitation"

	g_game.sendExtended(p_opCode, params)

	local player = g_game.getLocalPlayer()

	if player then
		for index, invite in pairs(player.lastInvites) do
			if invite.name:lower() == params.name:lower() then
				table.remove(player.lastInvites, index)

				break
			end
		end
	end
end

function sendRemoveMember(params)
	params.action = "remove"

	g_game.sendExtended(p_opCode, params)
end

function sendStartDuel()
	local params = {
		action = "start"
	}

	g_game.sendExtended(p_opCode, params)
end

function requestDuelsInvitations()
	local params = {
		action = "duels-invitations"
	}

	g_game.sendExtended(p_opCode, params)
end

function requestDuelInfo(params)
	params.action = "info"

	g_game.sendExtended(p_opCode, params)
end

function sendChangeMemberTeam(params)
	params.action = "team"

	g_game.sendExtended(p_opCode, params)
end

function hoverPokeballs(widget, hovered)
	local pokeballs = p_optionPokeballsPanel:getChildren()

	if not hovered then
		for _, pokeball in ipairs(pokeballs) do
			pokeball:setChecked(pokeball:isOn())
		end

		return
	end

	local on = true

	for _, pokeball in ipairs(pokeballs) do
		pokeball:setChecked(on)

		if pokeball == widget then
			on = false
		end
	end
end

function selectPokemonCount(widget)
	local pokeballs = p_optionPokeballsPanel:getChildren()
	local on = true

	for _, pokeball in ipairs(pokeballs) do
		pokeball:setOn(on)
		pokeball:setChecked(on)

		if pokeball == widget then
			on = false
		end
	end
end

function isValidSuggestion(name)
	local lowerName = name:lower()

	for _, invitee in pairs(p_invites) do
		if lowerName == invitee.name:lower() then
			return false
		end
	end

	for _, member in pairs(p_members) do
		if lowerName == member.name:lower() then
			return false
		end
	end

	return true
end

function onInviteNameChange()
	local player = g_game.getLocalPlayer()

	if not player then
		return
	end

	if p_suggestedInvites then
		p_suggestedInvites:destroy()
	end

	local searchText = p_inviteName:getText():lower()

	if searchText == "" then
		return
	end

	p_suggestedInvites = e_styler:createWidget("ComboBoxPopupMenu")

	p_suggestedInvites:setWidth(p_inviteName:getWidth() + 2)
	connect(p_suggestedInvites, "onDestroy", function()
		p_suggestedInvites = nil
	end)

	local suggestions = {}

	for uid, name in pairs(player.duelSuggestInvite) do
		if isValidSuggestion(name) then
			table.insert(suggestions, name)
		end
	end

	for _, vip in pairs(g_game.getVips()) do
		local name, state = unpack(vip)

		if state == VipState.Online and isValidSuggestion(name) and not table.contains(suggestions, name, true) then
			table.insert(suggestions, name)
		end
	end

	local option = false

	for i, name in ipairs(suggestions) do
		local lowered = name:lower()

		if searchText:lower() ~= lowered and string.find(lowered, searchText, 1, true) ~= nil then
			p_suggestedInvites:addOption(name, function()
				p_inviteName:setText(name)
			end)

			option = true
		end
	end

	if option then
		p_suggestedInvites:display({
			x = p_inviteName:getX() - 1,
			y = p_inviteName:getY() + p_inviteName:getHeight()
		}, nil, true)
	else
		p_suggestedInvites:destroy()
	end
end
