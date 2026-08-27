-- chunkname: @/assets/modules/game_guild/guild.klua

local p_minLevelToCreate = 80

function init()
	e_styler = g_styler:fork()
	e_guarder = guarder.new()

	e_guarder:connect(g_game, "onGuildRank", onGuildRank)
	e_guarder:connect(g_game, "onGuildViceOptions", onGuildViceOptions)
	e_guarder:connect(g_game, "onGuildCheckShow", checkGuild)
end

function terminate()
	e_guarder:destroy()
end

function getTopMenuButton()
	return modules.game_topmenu.getButton("guildButton")
end

function openGuildMenu()
	local menu = e_styler:createWidget("PopupMenu")

	menu:addOption(tr("Check Guild"), checkGuild)
	menu:addSeparator()

	if g_localPlayer.guildRank ~= GuildRank.None then
		if g_localPlayer.guildRank == GuildRank.Leader or g_localPlayer.guildRank == GuildRank.ViceLeader then
			menu:addOption(tr("Kick Player"), kickPlayer)
			menu:addOption(tr("Invite Player"), invitePlayer)
			menu:addOption(tr("Cancel Invite"), cancelInvite)
			menu:addOption(tr("Show Invites"), g_game.guildShowInvites)
		end

		menu:addOption(tr("Show Members"), g_game.guildShowMembers)
		menu:addSeparator()

		if g_localPlayer.guildRank == GuildRank.Leader then
			menu:addOption(tr("Pass Leadership"), passLeadership)
			menu:addOption(tr("Change Vice Options"), changeViceOptions)
			menu:addOption(tr("Change Player Rank"), changePlayerRank)
			menu:addOption(tr("Create Rank"), createRank)
			menu:addOption(tr("Remove Rank"), removeRank)
			menu:addOption(tr("Show Ranks"), g_game.guildShowRanks)
			menu:addOption(tr("Disband Guild"), g_game.guildDisband)
		else
			menu:addOption(tr("Leave Guild"), g_game.guildLeave)
		end
	else
		menu:addOption(tr("Create Guild"), createGuild)
		menu:addOption(tr("Join Guild"), joinGuild)
		menu:addOption(tr("Check Invites"), g_game.guildCheckInvites)
	end

	local guildButton = getTopMenuButton()

	menu:display({
		x = guildButton:getX(),
		y = guildButton:getY() + guildButton:getHeight()
	})
	guildButton:setOn(true)
	connect(menu, "onDestroy", function()
		getTopMenuButton():setOn(false)
	end)
end

function createGuild()
	if g_localPlayer:getLevel() < p_minLevelToCreate then
		g_game.displayErrorBox(tr("You need level %d to create a guild.", p_minLevelToCreate))

		return
	end

	local inputBox = e_styler:createRootWidget("InputBox")

	inputBox:setText(tr("Create Guild"))
	inputBox:setCallbacks(g_game.guildCreate)
	inputBox:addLineEdit(tr("Guild name"))
	inputBox:addLineEdit(tr("First player"))
	inputBox:addLineEdit(tr("Second player"))
	inputBox:setDestroyOnLoseFocus(true)
	inputBox:display()
end

function changeViceOptions()
	local inputBox = e_styler:createRootWidget("InputBox")

	inputBox:setText(tr("Change Vice Options"))
	inputBox:setCallbacks(g_game.guildChangeViceOptions)
	inputBox:addCheckBox(tr("Can kick players"), g_localPlayer.guildViceCanKick)
	inputBox:addCheckBox(tr("Can invite players"), g_localPlayer.guildViceCanInvite)
	inputBox:addCheckBox(tr("Can see invites"), g_localPlayer.guildViceCanSeeInvites)
	inputBox:addCheckBox(tr("Can cancel invites"), g_localPlayer.guildViceCanCancelInvite)
	inputBox:setDestroyOnLoseFocus(true)
	inputBox:display()
end

function changePlayerRank()
	local inputBox = e_styler:createRootWidget("InputBox")

	inputBox:setText(tr("Change Player Rank"))
	inputBox:setCallbacks(g_game.guildChangeRank)
	inputBox:addLineEdit(tr("Player name"))
	inputBox:addLineEdit(tr("Rank name"))
	inputBox:setDestroyOnLoseFocus(true)
	inputBox:display()
end

function displayTextInputBox(title, message, okCallback, cancelCallback)
	local inputBox = UIInputBox.displayTextInputBox("InputBox", title, message, okCallback, cancelCallback)

	inputBox:setDestroyOnLoseFocus(true)
end

function disbandGuild()
	displayTextInputBox(tr("Pass Guild Leadership"), tr("Member name"), function(text)
		g_game.guildPassLeadership(text)
	end)
end

function passLeadership()
	displayTextInputBox(tr("Pass Guild Leadership"), tr("Member name"), function(text)
		g_game.guildPassLeadership(text)
	end)
end

function createRank()
	displayTextInputBox(tr("Create Rank"), tr("Rank name"), function(text)
		g_game.guildCreateRank(text)
	end)
end

function removeRank()
	displayTextInputBox(tr("Remove Rank"), tr("Rank name"), function(text)
		g_game.guildRemoveRank(text)
	end)
end

function cancelInvite()
	displayTextInputBox(tr("Cancel Player Invite"), tr("Player name"), function(text)
		g_game.guildCancelInvite(text)
	end)
end

function invitePlayer()
	displayTextInputBox(tr("Invite Player to Guild"), tr("Player name"), function(text)
		g_game.guildInvitePlayer(text)
	end)
end

function kickPlayer()
	displayTextInputBox(tr("Kick Player from Guild"), tr("Player name"), function(text)
		g_game.guildKickPlayer(text)
	end)
end

function joinGuild()
	displayTextInputBox(tr("Join Guild"), tr("Guild name"), function(text)
		g_game.guildJoin(text)
	end)
end

function checkGuild()
	displayTextInputBox(tr("Check Guild"), tr("Guild name"), function(text)
		g_game.guildCheck(text)
	end)
end

function onGuildRank(rank)
	g_localPlayer.guildRank = rank
end

function onGuildViceOptions(canKick, canInvite, canSeeInvites, canCancelInvite)
	g_localPlayer.guildViceCanKick = canKick
	g_localPlayer.guildViceCanInvite = canInvite
	g_localPlayer.guildViceCanCancelInvite = canCancelInvite
	g_localPlayer.guildViceCanSeeInvites = canSeeInvites
end
