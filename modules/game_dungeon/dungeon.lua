-- chunkname: @/assets/modules/game_dungeon/dungeon.klua

local p_opCode = AdditionalExtendedIds.Dungeon
local p_isTrackingMouse
local p_tauntedPlayerNames = {}
local s_favorites = {}

function init()
	e_styler = g_styler:fork("dungeon")

	e_styler:import("ranks"):import("invitePlayer")

	e_dungeonMainWindow = e_styler:createWidget("DungeonWindow", g_gameRootPanel)
	e_ranksMainWindow = e_styler:createWidget("RanksWindow", g_gameRootPanel)
	e_invitePlayerWindow = e_styler:createWidget("InvitePlayerWindow", g_gameRootPanel)
	e_memberPopup = e_styler:createWidget("MemberPopup", g_gameRootPanel)

	e_dungeonMainWindow:bindKeyPress("Ctrl+Shift+Tab", _prevDifficulty)
	e_dungeonMainWindow:bindKeyPress("Ctrl+Tab", _nextDifficulty)
	e_dungeonMainWindow:bindKeyPress("Up", _prevDungeon)
	e_dungeonMainWindow:bindKeyPress("Down", _nextDungeon)
	e_dungeonMainWindow:bindKeyDown("Insert", _onInsert)
	e_dungeonMainWindow:bindKeyDown("Delete", _onDelete)
	e_dungeonMainWindow:bindKeyDown("R", requestRankWindow)
	_setupDificulty(false)
	e_tiersComboBox:addOption(tr("Gold"), "gold")
	e_tiersComboBox:addOption(tr("Silver"), "silver")
	e_tiersComboBox:addOption(tr("Bronze"), "bronze")
	e_tiersComboBox:addOption(tr("Master"), "master")
	e_tiersComboBox:addOption(tr("Crystal"), "crystal")

	e_difficultiesRadioGroup = UIRadioGroup.create()

	e_difficultiesRadioGroup:addWidget(e_beginnerBtn)
	e_difficultiesRadioGroup:addWidget(e_talentedBtn)
	e_difficultiesRadioGroup:addWidget(e_intermediateBtn)
	e_difficultiesRadioGroup:addWidget(e_advancedBtn)
	e_difficultiesRadioGroup:addWidget(e_expertBtn)
	e_difficultiesRadioGroup:addWidget(e_masterBtn)
	e_difficultiesRadioGroup:addWidget(e_eventBtn)

	e_guarderEvents = guarder.new()
	e_guarderTrack = guarder.new()
	e_guarder = guarder.new(e_dungeonMainWindow, e_ranksMainWindow, e_invitePlayerWindow, e_memberPopup, e_guarderEvents, e_guarderTrack)

	e_guarder:connect(g_game, "onGameStart", online)
	e_guarder:connect(g_game, "onGameEnd", closeAll)
	e_guarder:connect(e_difficultiesRadioGroup, "onSelectionChange", onChangeDifficulty)
	e_guarder:connect(e_memberPopup, "onVisibilityChange", function(self, visible)
		if not visible and p_isTrackingMouse then
			p_isTrackingMouse = nil

			e_guarderTrack:releaseAll()
		end
	end)
	g_game.handleExtended(p_opCode, onReceiveOpCode)
end

function terminate()
	g_game.unhandleExtended(p_opCode, onReceiveOpCode)
	restoreStopwatch()
	e_guarder:destroy()
end

function online()
	local favorites = g_settings.getTable("dg-favorites-" .. g_game.getCharacterName())

	favorites = favorites or g_settings.getTable("dg-favorites")
	s_favorites = favorites or {}
end

function getTopMenuButton()
	return modules.game_topmenu.getButton("dungeonButton")
end

function showDungeonMainWindow()
	getTopMenuButton():setOn(true)
	e_dungeonMainWindow:show()
	e_dungeonMainWindow:raise()
	e_dungeonMainWindow:focus()
	e_dungeonQueue:hide()
	e_dungeonTeam:hide()
	e_dungeonInvitations:show()
	e_memberPopup:hide()
end

function closeDungeonMainWindow()
	getTopMenuButton():setOn(false)
	e_dungeonMainWindow:hide()
	e_memberPopup:hide()
	e_findGroupBtn:enable()
end

function closeAll()
	closeDungeonMainWindow()
	e_queueOverlay:off()
	_clearTauntEvents()
end

function toggle()
	local button = getTopMenuButton()

	if button:isOn() then
		closeDungeonMainWindow()
	elseif button:isExplicitlyVisible() then
		requestDungeonInfos()
	else
		g_game.displayErrorBox(tr("You don't have enough level to enter Dimensional Zones."), true)
	end
end

function onReceiveOpCode(params)
	if params.action == "dungeons-info" then
		updateLevelRadioGroup(params.rangeLevels)
		updateDungeonsList(params.dungeons)
		updateKeysPanel(params.keys)

		if e_dungeonMainWindow:isVisible() then
			closeDungeonMainWindow()
		else
			showDungeonMainWindow()
		end
	elseif params.action == "update-queue" then
		e_dungeonQueue:show()
		e_dungeonTeam:hide()
		e_dungeonInvitations:hide()
		e_invitePlayerBtn:hide()
		e_findGroupBtn:disable()
		e_dungeonMainWindow:rchild("leaveTeam"):hide()
		updateQueueInfo(params.dungeon, params.queueInfo)
	elseif params.action == "clean-queue" then
		e_dungeonQueue:hide()
		e_dungeonTeam:hide()
		e_dungeonInvitations:show()
		e_invitePlayerBtn:hide()
		e_memberPopup:hide()
		e_findGroupBtn:enable()
		e_dungeonMainWindow:rchild("leaveTeam"):hide()
		clearQueueInfo()
		restoreStopwatch()
	elseif params.action == "update-team" then
		e_dungeonMainWindow:recursiveGetChildById("leaveTeam"):show()
		updateTeam(params.team)
	elseif params.action == "leave-team" then
		e_dungeonMainWindow:rchild("leaveTeam"):hide()
		e_invitePlayerBtn:hide()
		e_dungeonTeam:hide()
		e_dungeonInvitations:show()
	elseif params.action == "invitations" then
		updateInvitations(params.invitations)
	elseif params.action == "close" then
		closeAll()
	elseif params.action == "start-stopwatch" then
		updateStopwatch(os.time())
	elseif params.action == "rank-window" then
		e_rankDungeons = params.dungeons

		updateRanksComboBox()
		openRankWindow()
	elseif params.action == "dungeon-reward" then
		showDungeonRewards(params.name, params.difficulty, params.reward)
	elseif params.action == "manage-dungeons" then
		parseManageCommand(params)
	else
		lWarning("unhandled opcode %s", params.action)
	end
end

function requestDungeonInfos()
	g_game.sendExtended(p_opCode, "request-dungeons-info")
end

function requestDungeonRewards(dungeonWidget)
	local dungeon = dungeonWidget.dungeon
	local selectedDifficulty = e_difficultiesRadioGroup:getSelectedWidget()

	if selectedDifficulty then
		g_game.sendExtended(p_opCode, "request-dungeon-rewards", dungeon.name, selectedDifficulty.difficulty)
	end
end

function requestRank(dungeonWidget)
	local dungeon = dungeonWidget.dungeon
	local selectedDifficulty = e_difficultiesRadioGroup:getSelectedWidget()

	if selectedDifficulty then
		g_game.sendExtended(p_opCode, "rank", dungeon.name, selectedDifficulty.difficulty)
	end
end

function requestRankWindow()
	g_game.sendExtended(p_opCode, "rank-window")
end

function requestRankByWindow()
	local name = e_dungeonsComboBox:getCurrentOption().data
	local difficulty = e_difficultyComboBox:getCurrentOption().data

	g_game.sendExtended(p_opCode, "rank", name, difficulty)
	e_ranksMainWindow:hide()
end

function sendCreateTeam()
	g_game.sendExtended(p_opCode, "create-team")
end

function sendJoinTeam(uid)
	g_game.sendExtended(p_opCode, "join-team", uid)
end

function sendLeaveTeam()
	g_game.sendExtended(p_opCode, "leave-team")
end

function sendInvite(name)
	g_game.sendExtended(p_opCode, "invite-team", name)
end

function sendRemovePlayer(name)
	g_game.sendExtended(p_opCode, "remove-team", name)
end

function sendLeaveQueue()
	g_game.sendExtended(p_opCode, "leave-queue")
end

function findGroup()
	if not e_findGroupBtn:isEnabled() then
		return
	end

	local selectedDungeon = e_dungeonsPanel:getFocusedChild()
	local selectedDifficulty = e_difficultiesRadioGroup:getSelectedWidget()

	if selectedDungeon and selectedDifficulty then
		local dungeon = selectedDungeon.dungeon

		g_game.sendExtended(p_opCode, "find-group", dungeon.name, selectedDifficulty.difficulty)
		g_settings.set("dg-last-played-" .. g_game.getCharacterName(), dungeon.name)
	end
end

function updateTeam(team)
	e_dungeonTeam:show()
	e_dungeonInvitations:hide()

	local playersList = e_dungeonMainWindow:recursiveGetChildById("teamPlayers")

	playersList:destroyChildren()

	local ownerPanel = e_styler:createWidget("TeamMemberPanel", playersList)
	local ownerName = ownerPanel:child("name")

	ownerName:setText(team.owner)
	ownerName:check()
	ownerPanel:child("remove"):hide()
	ownerPanel:child("clan"):setImageSource(gameutil.getClanImage(team.ownerClan))

	if team.ownerLevel then
		local ownerLevel = ownerPanel:child("level")

		ownerLevel:setText(string.format(ownerLevel.baseText, team.ownerLevel))
		ownerLevel:show()
	end

	for member in ivalues(team.members) do
		local memberPanel = e_styler:createWidget("TeamMemberPanel", playersList)
		local memberName = memberPanel:child("name")

		memberName:setText(member.name)

		memberPanel.playerName = member.name

		memberPanel:child("remove"):setVisible(team.isOwner)
		memberPanel:child("clan"):setImageSource(gameutil.getClanImage(member.clan))

		if member.level then
			local memberLevel = memberPanel:child("level")

			memberLevel:setText(string.format(memberLevel.baseText, member.level))
			memberLevel:show()
		end
	end

	for invited in ivalues(team.invitations) do
		local invitedPanel = e_styler:createWidget("TeamMemberPanel", playersList)
		local invitedName = invitedPanel:child("name")

		invitedName:setText(invited)
		invitedName:change()
		invitedPanel:child("clan"):change()
		invitedPanel:child("remove"):hide()

		invitedPanel.playerName = invited
	end

	e_invitePlayerBtn:setVisible(team.isOwner)
end

function updateInvitations(invitations)
	e_dungeonTeam:hide()
	e_dungeonInvitations:show()

	local playersList = e_dungeonMainWindow:recursiveGetChildById("invitations")

	playersList:destroyChildren()

	for team in ivalues(invitations) do
		local invitedPanel = e_styler:createWidget("TeamInvitationPanel", playersList)

		invitedPanel.teamUid = team.uid

		invitedPanel:child("name"):setText(team.owner)

		local invitedLevel = invitedPanel:child("level")

		invitedLevel:setText(string.format(invitedLevel.baseText, team.ownerLevel))
		invitedLevel:show()
		invitedPanel:child("clan"):setImageSource(gameutil.getClanImage(team.ownerClan))
	end

	local hasInvites = not table.empty(invitations)

	e_dungeonInvitations:setChanged(hasInvites)
	e_dungeonInvitationsPlaceholder:setVisible(not hasInvites)
end

function updateQueueInfo(dungeon, queueInfo)
	local reqPlayers = dungeon.reqPlayers

	e_dungeonQueue:destroyChildren()

	if table.empty(queueInfo) then
		_clearTauntEvents()
		e_queueMembersPanel:destroyChildren()
		e_queueOverlay:off()
		e_dungeonMainWindowBody:setCustomState("queueHidden", false)

		return
	end

	if dungeon.title then
		e_queueOverlay:child("dungeonName"):setText(dungeon.title)
		e_sideQueuePanel:child("dungeonName"):setText(dungeon.title)
	end

	local teamSizePanels = {
		e_queueOverlay:child("teamSize"),
		e_sideQueuePanel:child("teamSize")
	}

	for i = 1, 2 do
		local teamSizePanel = teamSizePanels[i]

		teamSizePanel:destroyChildren()

		for j = 1, reqPlayers do
			local memberIcon = e_styler:createWidget(i == 1 and "QueueTeamSizeIcon" or "SideQueueTeamSizeIcon", teamSizePanel)

			if j <= #queueInfo then
				memberIcon:on()
			end
		end
	end

	for player in values(queueInfo) do
		local sideMemberPanel = e_styler:createWidget("SideTeamMemberPanel", e_dungeonQueue)
		local memberName = sideMemberPanel:child("name")

		memberName:setText(player.name)
		sideMemberPanel:child("clan"):setImageSource(gameutil.getClanImage(player.voc))

		if player.level then
			local memberLevel = sideMemberPanel:child("level")

			memberLevel:setText(string.format(memberLevel.baseText, player.level))
			memberLevel:show()
		end

		local memberId = "member-" .. player.name
		local memberWidget = e_queueMembersPanel:child(memberId)

		if not memberWidget then
			local widget = e_styler:createWidget("MemberOutfit", e_queueMembersPanel)

			widget:setId(memberId)
			widget:setOutfit(player.outfit)

			widget.listed = true
			player.voc = player.voc and player.voc:lower() or "none"
			widget.memberData = {
				name = player.name,
				level = player.level,
				clan = player.voc
			}

			if not _.contains(p_tauntedPlayerNames, player.name) then
				_.push(p_tauntedPlayerNames, player.name)

				if player.taunt and #player.taunt > 1 then
					local tauntIndex = 1
					local eventId = "taunt-" .. player.name

					e_guarderEvents:recycleEvent(eventId, function()
						local memberWidget = e_queueMembersPanel:child(memberId)

						if not memberWidget then
							e_guarderEvents:release(eventId)

							return
						end

						local tauntInfo = player.taunt[tauntIndex]

						if not tauntInfo then
							memberWidget:setOutfit(player.outfit)
							e_guarderEvents:release(eventId)

							return
						end

						local lookInfo = _.clone(player.outfit)

						lookInfo.type = tauntInfo.lookType

						memberWidget:setOutfit(lookInfo)

						tauntIndex = tauntIndex + 1
					end, 200)
				end
			end
		else
			memberWidget.listed = true
		end
	end

	for member in ivalues(e_queueMembersPanel:getChildren()) do
		if not member.listed then
			member:destroy()
		else
			member.listed = nil
		end
	end

	if dungeon.reward then
		local rewardExp = dungeon.reward.exp and tr(tonumber(dungeon.reward.exp)) or "0"

		e_queueRewardExp:setMarkdown(string.format(e_queueRewardExp.baseText, rewardExp))
		table.bubblesort(dungeon.reward.items, function(a, b)
			if a.rarity and b.rarity then
				return a.rarity > b.rarity
			else
				return a.rarity and not b.rarity
			end
		end)
		e_queueRewardsPanel:destroyChildren()

		for item in values(dungeon.reward.items) do
			local widget = e_styler:createWidget("RewardItem", e_queueRewardsPanel)
			local rarity = 0

			if item.rarity then
				rarity = math.clamp(item.rarity, 1, 3)

				local rarityParticles = {
					"blue",
					"purple",
					"orange"
				}
				local particlesWidget = e_styler:createWidget("RewardItemParticles", widget)

				particlesWidget:applyStyle(OTMLNode.fromTable({
					effect = string.format("sparkles_%s_effect", rarityParticles[rarity])
				}))
			end

			widget:setChanged(rarity == 3)
			widget:setItemId(item.id)
			widget:setTooltip(string.format(widget.baseTooltip, gameutil.formatItemName(item.name), RewardRarityNames[rarity + 1]))
		end
	end

	if not e_dungeonMainWindowBody:hasCustomState("queueHidden") then
		e_queueOverlay:on()
	end
end

function clearQueueInfo()
	_clearTauntEvents()
	e_dungeonQueue:destroyChildren()
	e_queueMembersPanel:destroyChildren()
	e_queueOverlay:off()
	e_dungeonMainWindowBody:setCustomState("queueHidden", false)
end

function updateDungeonsList(dungeons)
	local availableDifficulties = {}

	e_dungeonsPanel:destroyChildren()

	for dungeon in values(dungeons) do
		local widget = e_styler:createWidget("DungeonPlaceholder", e_dungeonsPanel)

		widget.dungeon = dungeon
		widget.rootIndex = widget:getIndex()
		widget.favorited = _.contains(s_favorites, dungeon.name)

		if not DungeonBorderColors[dungeon.tier] then
			dungeon.tier = "master"
		end

		availableDifficulties = _.union(availableDifficulties, dungeon.difficulties)
	end

	local isMasterActive = _.contains(availableDifficulties, e_masterBtn.difficulty)
	local isEventActive = _.contains(availableDifficulties, e_eventBtn.difficulty)

	if not isMasterActive and e_masterBtn:isFocused() or not isEventActive and e_eventBtn:isFocused() then
		e_difficultiesRadioGroup:selectWidget(e_beginnerBtn)
	end

	e_masterBtn:setVisible(isMasterActive)
	e_eventBtn:setVisible(isEventActive)
	updateDungeonsVisibility(true)
end

function updateDungeonsVisibility(focusLastPlayed)
	local lastPlayedDungeon = g_settings.get("dg-last-played-" .. g_game.getCharacterName())

	lastPlayedDungeon = lastPlayedDungeon and tostring(lastPlayedDungeon) or g_settings.getString("dg-last-played")

	local selectedDifficulty = e_difficultiesRadioGroup:getSelectedWidget()
	local difficulty = selectedDifficulty and selectedDifficulty.difficulty or 6
	local showPlaceholder, toFocus = true

	for widget in ivalues(e_dungeonsPanel:getChildren()) do
		local dungeon = widget.dungeon
		local visible = true

		if dungeon.difficulties then
			visible = _.contains(dungeon.difficulties, difficulty)
		end

		if visible then
			showPlaceholder = false

			if focusLastPlayed and dungeon.name == lastPlayedDungeon then
				toFocus = widget
			end
		end

		widget:setVisible(visible)

		local rewardsOverlay = widget:child("rewardsOverlay")

		if rewardsOverlay then
			rewardsOverlay:disable()
		end

		local infoPanel = widget:child("infoPanel")

		if infoPanel then
			infoPanel:enable()
		end
	end

	if toFocus then
		toFocus:focus()
		e_guarder:addEvent(function()
			e_dungeonsPanel:ensureChildVisibleOnTop(toFocus)
		end)
	end

	sortFavorites()
	e_dungeonsPanel:setChanged(showPlaceholder)
end

function updateKeysPanel(keys)
	for tier, attr in pairs(keys) do
		local widget = e_dungeonMainWindowBody:getChildById(tier)

		if widget then
			local keyPreview = widget:getChildById("keyPreview")
			local value = widget:getChildById("value")

			keyPreview:setItemId(attr.clientID)
			value:setText("x" .. attr.count)
			value:setOn(attr.count > 0)
		end
	end
end

function updateLevelRadioGroup(rangeLevels)
	local rangeWidgets = {
		e_beginnerBtn,
		e_talentedBtn,
		e_intermediateBtn,
		e_advancedBtn,
		e_expertBtn,
		e_masterBtn,
		e_eventBtn
	}
	local player = g_game.getLocalPlayer()
	local level = player:getLevel()

	for diff = 1, #rangeLevels do
		local widget = rangeWidgets[diff]

		if widget then
			widget:setText(string.format(widget.baseText, rangeLevels[diff].min, rangeLevels[diff].max))

			if level >= rangeLevels[diff].min then
				widget:enable()
			else
				widget:disable()
			end

			widget:forwardTransitions()
		end
	end

	local lastDiff = g_settings.get("dg-last-diff-" .. g_game.getCharacterName())

	lastDiff = lastDiff and tonumber(lastDiff) or tonumber(g_settings.getString("dg-last-diff"))

	if lastDiff and level >= rangeLevels[lastDiff].min then
		e_difficultiesRadioGroup:selectWidget(rangeWidgets[lastDiff])
	else
		for diff = 1, #rangeLevels do
			if level >= rangeLevels[diff].min and rangeWidgets[diff] then
				e_difficultiesRadioGroup:selectWidget(rangeWidgets[diff])

				break
			end
		end
	end
end

function updateStopwatch(entryTime)
	restoreStopwatch()
	e_guarder:recycleEvent("timer-event", function()
		local secs = _formatTime(os.time() - entryTime)

		e_stopwatchPanel:setText(secs)
		e_sideStopwatchPanel:setText(secs)
	end, 500)
end

function restoreStopwatch()
	e_guarder:release("timer-event")
	e_stopwatchPanel:setText("00:00")
	e_sideStopwatchPanel:setText("00:00")
end

function openRankWindow()
	e_ranksMainWindow:centerIn("dungeonMainWindow")
	e_ranksMainWindow:show()
	e_ranksMainWindow:raise()
	e_ranksMainWindow:focus()
	closeDungeonMainWindow()

	local selectedDungeon = e_dungeonsPanel:getFocusedChild()

	if selectedDungeon then
		e_tiersComboBox:setCurrentOptionByData(selectedDungeon.dungeon.tier)
		updateRanksComboBox()
		e_dungeonsComboBox:setCurrentOptionByData(selectedDungeon.dungeon.name)
	end

	local selectedDifficulty = e_difficultiesRadioGroup:getSelectedWidget()

	if selectedDifficulty then
		e_difficultyComboBox:setCurrentOptionByData(selectedDifficulty.difficulty)
	end

	return true
end

function closeRankWindow()
	e_ranksMainWindow:hide()
	showDungeonMainWindow()
end

function openInviteWindow()
	e_inviteEdit:clearText()
	e_invitePlayerWindow:show()
	e_invitePlayerWindow:raise()
	e_invitePlayerWindow:focus()
end

function closeInviteWindow()
	e_invitePlayerWindow:hide()
end

function updateRanksComboBox()
	e_dungeonsComboBox:clearOptions()

	for _, v in ipairs(e_rankDungeons) do
		if e_tiersComboBox:getCurrentOption().data == v.tier then
			e_dungeonsComboBox:addOption(v.title, v.name)
		end
	end

	_setupDificulty(e_tiersComboBox:getCurrentOption().data == "master")
end

function showDungeonRewards(name, difficulty, rewards)
	local selectedDifficulty = e_difficultiesRadioGroup:getSelectedWidget()

	if not selectedDifficulty or selectedDifficulty.difficulty ~= difficulty then
		return
	end

	local dungeon = _getDungeonByName(name)

	if not dungeon then
		return
	end

	local overlay = dungeon:child("rewardsOverlay")
	local rewardsItemPanel = overlay:child("rewardsItemPanel")

	overlay:enable()
	dungeon:child("infoPanel"):disable()

	local rewardExp = rewards.exp and tr(tonumber(rewards.exp)) or "0"
	local rewardLabel = overlay:child("rewardExp")

	rewardLabel:setMarkdown(string.format(rewardLabel.baseText, rewardExp))
	table.bubblesort(rewards.items, function(a, b)
		if a.rarity and b.rarity then
			return a.rarity > b.rarity
		else
			return a.rarity and not b.rarity
		end
	end)
	rewardsItemPanel:destroyChildren()

	for item in values(rewards.items) do
		local widget = e_styler:createWidget("ListRewardItem", rewardsItemPanel)
		local rarity = 0

		if item.rarity then
			rarity = math.clamp(item.rarity, 1, 3)

			local rarityParticles = {
				"blue",
				"purple",
				"orange"
			}
			local particlesWidget = e_styler:createWidget("RewardItemParticles", widget)

			particlesWidget:applyStyle(OTMLNode.fromTable({
				effect = string.format("sparkles_%s_effect", rarityParticles[rarity])
			}))
		end

		widget:setChanged(rarity == 3)
		widget:setItemId(item.id)
		widget:setTooltip(string.format(widget.baseTooltip, gameutil.formatItemName(item.name), RewardRarityNames[rarity + 1]))
	end
end

function toggleFavorite(self)
	local favorited = not self:isChecked()
	local widget = self:getParent():getParent()
	local name = widget.dungeon.name
	local func = favorited and _.addTop or _.pull

	s_favorites = func(s_favorites, name)

	g_settings.set("dg-favorites-" .. g_game.getCharacterName(), s_favorites)
	self:setChecked(favorited)

	widget.favorited = favorited

	sortFavorites()
end

function sortFavorites()
	e_dungeonsPanel:sort(SortOrder.Ascending, function(a, b)
		if a.favorited ~= b.favorited then
			return a.favorited and not b.favorited
		else
			return a.rootIndex < b.rootIndex
		end
	end)
	e_guarder:addEvent(function()
		e_dungeonsPanel:ensureChildVisible(e_dungeonsPanel:getFocusedChild())
	end)
end

function isInQueue()
	return e_queueOverlay:isVisible() or e_cancelQueueBtn:isVisible()
end

function onChangeDifficulty(radioGroup, widget)
	if widget then
		local lastDungeon = e_dungeonsPanel:getFocusedChild()

		g_settings.set("dg-last-diff-" .. g_game.getCharacterName(), widget.difficulty)
		widget:focus()
		updateDungeonsVisibility()

		if lastDungeon and lastDungeon:isVisible() then
			lastDungeon:focus()
		end

		emit(e_dungeonsPanel, "onChildFocusChange", e_dungeonsPanel:getFocusedChild())
	end
end

function onChangeDungeon(panel, widget)
	if not widget or not widget.dungeon then
		e_rankBtn:hide()

		return
	else
		e_rankBtn:show()
	end

	local tier = widget.dungeon.tier
	local hoverCol = DungeonBorderColors[tier] or DungeonBorderColors.general
	local idleCol = {
		r = math.max(0, hoverCol.r * 0.8),
		g = math.max(0, hoverCol.g * 0.8),
		b = math.max(0, hoverCol.b * 0.8)
	}
	local pressedCol = {
		r = math.max(0, hoverCol.r * 0.6),
		g = math.max(0, hoverCol.g * 0.6),
		b = math.max(0, hoverCol.b * 0.6)
	}
	local style = {}

	style["icon-color"] = colortostring(idleCol)
	style["$hover !pressed"] = {
		["icon-color"] = colortostring(hoverCol)
	}
	style["$pressed"] = {
		["icon-color"] = colortostring(pressedCol)
	}

	e_rankBtn:mergeStyle(OTMLNode.fromTable(style))
end

function onDungeonFirstDraw(self)
	self:mergeStyle(e_styler:getStyle("Dungeon"))
	self:setLayoutUpdatesEnabled(false)

	local dummyDungeon = e_styler:createWidget("Dungeon")

	dummyDungeon:getLayout():disableUpdates()

	for child in ivalues(dummyDungeon:getChildren()) do
		child:setParent(self, true)
	end

	dummyDungeon:destroy()
	_setupDungeon(self)
	self:setLayoutUpdatesEnabled(true)
end

function _setupDungeon(widget)
	local dungeon = widget.dungeon

	widget:setIconSource("images/tiers/" .. dungeon.tier)
	widget:setBorderColor(DungeonBorderColors[dungeon.tier])

	local dungeonImage = string.format("images/dungeons/%s", dungeon.name)

	if g_resources.guessFileExists(dungeonImage, "png") then
		widget:setImageSource(dungeonImage)
	else
		lWarning("missing dungeon image %s", dungeonImage)
	end

	local title = widget:rchild("title")

	title:setText(dungeon.title)

	local favoriteIcon = widget:rchild("favorite")

	favoriteIcon:setChecked(widget.favorited)

	local teamSize = widget:rchild("teamSize")
	local teamSizeLabel = widget:rchild("teamSizeLabel")

	teamSize:destroyChildren()

	for i = 1, dungeon.requiredPlayers do
		e_styler:createWidget("DungeonTeamSizeIcon", teamSize)
	end

	local requiredPlayersText

	if dungeon.requiredPlayers ~= 1 then
		requiredPlayersText = tr("%d players")
	else
		requiredPlayersText = tr("%d player")
	end

	teamSizeLabel:setText(string.format(requiredPlayersText, dungeon.requiredPlayers))

	local freeRoom = widget:rchild("freeRoom")
	local freeRoomLabel = widget:rchild("freeRoomLabel")
	local percent = dungeon.instacesFullCount / dungeon.instancesCount

	percent = percent > 0 and math.clamp(percent * 100, 14, 100) or 0

	freeRoom:setPercent(percent)

	local color = "pallet-blue-hover"

	if percent == 100 then
		color = Color.fromAlias("pallet-red-idle")
	elseif percent >= 75 then
		color = "pallet-orange-idle"
	end

	if percent == 0 then
		freeRoom:child("overlay"):hide()
	else
		freeRoom:child("overlay"):setBackgroundColor(color)
	end

	freeRoomLabel:setText(string.format(freeRoomLabel.baseText, dungeon.instacesFullCount, dungeon.instancesCount))
	freeRoomLabel:setChanged(percent == 100)
end

function _clearTauntEvents()
	for member in values(p_tauntedPlayerNames) do
		e_guarderEvents:release("taunt-" .. member)
	end

	p_tauntedPlayerNames = {}
end

function _setupDificulty(isMaster)
	if isMaster then
		e_difficultyComboBox:setEnabled(false)

		if not e_difficultyComboBox:getOption(tr("Master")) then
			e_difficultyComboBox:addOption(tr("Master"), 6)
		end

		e_difficultyComboBox:setCurrentOptionByData(6)
	else
		e_difficultyComboBox:setEnabled(true)
		e_difficultyComboBox:clearOptions()
		e_difficultyComboBox:addOption(tr("Beginner"), 1)
		e_difficultyComboBox:addOption(tr("Talented"), 2)
		e_difficultyComboBox:addOption(tr("Intermediate"), 3)
		e_difficultyComboBox:addOption(tr("Advanced"), 4)
		e_difficultyComboBox:addOption(tr("Expert"), 5)
	end
end

function _formatTime(secs)
	local hours = math.floor(secs / 3600)

	secs = secs - hours * 3600

	local minutes = math.floor(secs / 60)

	secs = secs - minutes * 60

	return string.format("%02d:%02d", minutes, secs)
end

function _updatePopupMemberInfo(data)
	e_memberPopup:rchild("clanIcon"):setImageSource(gameutil.getClanImage(data.clan))
	e_memberPopup:rchild("name"):setText(data.name)

	local level = e_memberPopup:rchild("level")

	level:setText(string.format(level.baseText, data.level))
	e_memberPopup:show()
end

function _getDungeonByName(name)
	for widget in ivalues(e_dungeonsPanel:getChildren()) do
		local dungeon = widget.dungeon

		if dungeon.name == name then
			return widget
		end
	end

	return nil
end

function _onOutfitHoverChange(self, hovered)
	if hovered then
		if not self.memberData then
			return true
		end

		if not p_isTrackingMouse then
			p_isTrackingMouse = true

			e_guarderTrack:connect(g_mouse, "onMouseMove", _onWindowMouseMove)
		end

		_updatePopupMemberInfo(self.memberData)

		local mousePos = g_mouse.getCursorPosition()

		e_memberPopup:move(mousePos.x + 2, mousePos.y + 2)
		e_memberPopup:show()
		e_memberPopup:raise()
	else
		e_memberPopup:hide()
	end

	return true
end

function _onWindowMouseMove(mousePos)
	e_memberPopup:move(mousePos.x + 2, mousePos.y + 2)
end

function _prevDifficulty()
	e_difficultiesRadioGroup:selectPreviousWidget()

	return true
end

function _nextDifficulty()
	e_difficultiesRadioGroup:selectNextWidget()

	return true
end

function _prevDungeon()
	e_dungeonsPanel:focusPreviousChild()
end

function _nextDungeon()
	e_dungeonsPanel:focusNextChild()
end

function _onEnter()
	if isInQueue() then
		return false
	else
		local dungeonName = e_dungeonsPanel:getFocusedChild().dungeon.title
		local messageBox = UIMessageBox.displayYesNoBox("MessageBox", "xf128", tr("Are you sure you want to start the dungeon %s?", dungeonName), findGroup)

		messageBox:setDestroyOnLoseFocus(true)
		messageBox:raise()
		messageBox:focus()
	end

	return true
end

function _onEscape()
	if isInQueue() then
		sendLeaveQueue()
	else
		closeDungeonMainWindow()
	end

	return true
end

function _onInsert()
	if e_invitePlayerBtn:isVisible() then
		openInviteWindow()
	elseif e_dungeonInvitations:isVisible() then
		sendCreateTeam()
	end

	return true
end

function _onDelete()
	if isInQueue() then
		sendLeaveQueue()
	elseif e_dungeonTeam:isVisible() then
		sendLeaveTeam()
	end

	return true
end
