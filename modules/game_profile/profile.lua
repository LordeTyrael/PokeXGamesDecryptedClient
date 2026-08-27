-- chunkname: @/assets/modules/game_profile/profile.klua

local p_opCode = AdditionalExtendedIds.Profile

function init()
	e_styler = g_styler:fork("profile")

	e_styler:import("general")
	e_styler:import("nightmare")
	e_styler:import("manager")
	e_styler:import("profile_edit")
	e_styler:import("profile_new")
	e_styler:import("achievements")
	e_styler:import("pokelog")
	e_styler:import("pokelog_widgets")
	e_styler:import("bonus")

	e_profileMainWindow = e_styler:createWidget("ProfileMainWindow", g_gameRootPanel)
	e_profileAvatar = e_profileMainWindow:rchild("profileAvatar"):child("avatar")
	e_headerProfessionName = e_profileMainWindow:rchild("headerProfessionName")
	e_mainProfession = e_profileMainWindow:rchild("profession")
	e_mainProfessionName = e_mainProfession:child("name")
	e_weeklyImprovedExperience = e_profileMainWindow:rchild("weeklyImprovedExperience")
	e_switchProfileButton = e_profileMainWindow:rchild("switchProfileButton")
	e_profilePublicWindow = e_styler:createWidget("ProfilePublicWindow", g_gameRootPanel)

	connect(e_profilePublicWindow, "onVisibilityChange", function(self, visible)
		getTopMenuButton():setOn(visible)
	end)

	e_playerMainInfo = e_profilePublicWindow:rchild("playerInfo")
	e_editProfileWindow = e_styler:createWidget("EditProfileWindow", g_gameRootPanel)
	e_editMainInfo = e_editProfileWindow:rchild("playerInfo")

	local tabBarContent = e_editProfileWindow:child("tabBarContent")

	e_editAvatarPanel = tabBarContent:child("editAvatarButton"):child("editPanel")
	e_editBackgroundPanel = tabBarContent:child("editBackgroundButton"):child("editPanel")
	e_editTitlePanel = tabBarContent:child("editTitleButton"):child("editPanel")
	e_editItemPanel = e_styler:createWidget("EditProfileItemPanel", g_gameRootPanel)
	e_generalRewardsWindow = e_styler:createWidget("GeneralRewardsMainWindow", g_gameRootPanel)
	e_guarder = guarder.new(e_profileMainWindow, e_profilePublicWindow, e_editProfileWindow, e_editItemPanel, e_generalRewardsWindow)

	e_guarder:connect(Creature, "onInfoUpdate", onInfoUpdate)
	e_guarder:connect(LocalPlayer, "onHealthChange", onHealthChange)
	e_guarder:connect(LocalPlayer, "onExperienceChange", onExperienceChange)
	e_guarder:connect(LocalPlayer, "onExperienceSpeed", onExperienceSpeed)
	e_guarder:connect(LocalPlayer, "onLevelChange", onLevelChange)
	e_guarder:connect(LocalPlayer, "onStaminaChange", onStaminaChange)
	e_guarder:connect(LocalPlayer, "onSkillChange", onProfileInfoChange)
	e_guarder:connect(LocalPlayer, "onProfileInfo", onProfileInfo)
	e_guarder:connect(LocalPlayer, "onProfessionInfo", onProfessionInfo)
	e_guarder:connect(LocalPlayer, "onSpeedChange", onSpeedChange)
	e_guarder:connect(LocalPlayer, "onRegionChange", onRegionChange)
	e_guarder:connect(g_game, "onGameStart", online)
	e_guarder:connect(g_game, "onGameEnd", offline)
	e_guarder:connect(g_game, "onDistinctItemsCount", onDistinctItemsCount)
	e_guarder:connect(g_game, "onControlCreatureChange", onControlCreatureChange)
	e_guarder:connect(modules.game_notification, "onNotificationReceive", onReceiveNotification)
	g_game.handleExtended(p_opCode, _onReceiveOpCode)
	initProfileManager()
	Achievements.init()
	Pokelog.init()
	Bonus.init()

	if g_game.isOnline() then
		refresh()
	end
end

function terminate()
	Achievements.terminate()
	Bonus.terminate()
	g_game.unhandleExtended(p_opCode, _onReceiveOpCode)
	e_guarder:destroy()
end

function toggle()
	local isOpen = e_profilePublicWindow:isVisible()

	if isOpen then
		hidePublicProfile()
	else
		requestProfile()
	end
end

function hidePrivateProfile()
	e_privateProfileIcon:off()
	e_profileMainWindow:hide()
end

function privateToggle()
	local isOpen = e_profileMainWindow:isVisible()

	if isOpen then
		hidePrivateProfile()
	else
		refresh()
		e_privateProfileIcon:on()
		e_profileMainWindow:raiseActivate()
	end
end

function showCompact()
	e_profileMainWindow:hide()
end

function getTopMenuButton()
	return modules.game_topmenu.getButton("profileButton")
end

function setProfileInfoValue(id, value)
	local info = e_profileMainWindow:rchild(id)

	if info then
		local widget = info:child("value")

		widget:setText(value)
	end
end

function setProfileInfoPercent(id, percent, tooltip)
	local widget = e_profileMainWindow:rchild(id)

	if widget then
		local progress = widget:rchild("progress")

		if progress then
			progress:setPercent(math.floor(percent))

			if tooltip then
				progress:setTooltip(tooltip)
			end
		end
	end
end

function checkExpSpeed()
	local currentExp = g_localPlayer:getExperience()
	local currentTime = g_clock.seconds()

	if g_localPlayer.lastExps ~= nil then
		g_localPlayer.expSpeed = (currentExp - g_localPlayer.lastExps[1][1]) / (currentTime - g_localPlayer.lastExps[1][2])

		emit(g_localPlayer, "onExperienceSpeed", g_localPlayer.expSpeed)
	else
		g_localPlayer.lastExps = {}
	end

	table.insert(g_localPlayer.lastExps, {
		currentExp,
		currentTime
	})

	if #g_localPlayer.lastExps > 30 then
		table.remove(g_localPlayer.lastExps, 1)
	end
end

function refresh()
	onHealthChange(g_localPlayer, g_localPlayer:getHealth(), g_localPlayer:getMaxHealth())
	onExperienceChange(g_localPlayer, g_localPlayer:getExperience())
	onLevelChange(g_localPlayer, g_localPlayer:getLevel(), g_localPlayer:getLevelPercent())
	onStaminaChange(g_localPlayer, g_localPlayer:getStamina())
	onProfileInfo(g_localPlayer)
	onProfessionInfo(g_localPlayer)
	onSpeedChange(g_localPlayer, g_localPlayer:getSpeed())
	onInfoUpdate(g_localPlayer, g_localPlayer.bless or {})
	onCooldownReductionChange(g_localPlayer, g_localPlayer.globalCooldownFactor or "-")
	onExtraMaxLevelChange(g_localPlayer, g_localPlayer.extraMaxLevel or 0)
	onWeeklyImprovedExperienceChange(g_localPlayer, g_localPlayer.weeklyImprovedExperience)

	for i = 0, 6 do
		onProfileInfoChange(g_localPlayer, i, g_localPlayer:getSkillLevel(i), g_localPlayer:getSkillLevelPercent(i))
	end

	e_profileAvatar:setImageSource(gameutil.getRoundedAvatarImage(g_loginCharacter.avatar))
end

function online()
	e_guarder:recycleEvent("exp-speed-event", checkExpSpeed, 30000)
	refresh()
end

function offline()
	e_guarder:release("exp-speed-event")
	Pokelog.offline()
	Achievements.offline()
	hidePublicProfile(true)
	e_profileMainWindow:hide()
end

function onHealthChange(localPlayer, health, maxHealth)
	setProfileInfoValue("maxHealth", tr(maxHealth))
end

function onExperienceChange(localPlayer, value)
	setProfileInfoValue("experience", tr(value))
end

function onExperienceSpeed(localPlayer, expSpeed)
	onLevelChange(localPlayer, localPlayer:getLevel(), localPlayer:getLevelPercent())
end

function onLevelChange(localPlayer, value, percent)
	e_profileMainWindow:rchild("level"):rchild("value"):setText(value)

	local text = tr("You have %s%% to go", 100 - percent) .. "\n" .. tr("%s of experience left", tr(gameutil.getExpToAdvance(localPlayer:getLevel(), localPlayer:getExperience())))

	if localPlayer.expSpeed ~= nil then
		local expPerHour = math.floor(localPlayer.expSpeed * 3600)

		if expPerHour > 0 then
			local nextLevelExp = gameutil.getExpForLevel(localPlayer:getLevel() + 1)
			local hoursLeft = (nextLevelExp - localPlayer:getExperience()) / expPerHour
			local minutesLeft = math.floor((hoursLeft - math.floor(hoursLeft)) * 60)

			hoursLeft = math.floor(hoursLeft)
			text = text .. "\n" .. tr("%s of experience per hour", tr(expPerHour))
			text = text .. "\n" .. tr("Next level in %d hours and %d minutes", hoursLeft, minutesLeft)
		end
	end

	setProfileInfoPercent("experiencePercent", percent, text)
	setProfileInfoPercent("experience", percent, text)
end

function onStaminaChange(localPlayer, stamina)
	local hours = math.floor(stamina / 60)
	local minutes = stamina % 60

	if minutes < 10 then
		minutes = "0" .. minutes
	end

	local percent = math.floor(100 * stamina / 3360)

	setProfileInfoValue("stamina", hours .. ":" .. minutes)
end

function onProfileInfoChange(localPlayer, id, level, percent)
	setProfileInfoValue("infoId" .. id, level)
	setProfileInfoPercent("infoId" .. id .. "Percent", percent, tr("You have %s percent to go", 100 - percent))
	setProfileInfoPercent("infoId" .. id, percent, tr("You have %s percent to go", 100 - percent))

	if id == ProfileInformation.OfficialWins or id == ProfileInformation.OfficialLosses then
		setProfileInfoValue("officialDuels", g_localPlayer:getSkillLevel(ProfileInformation.OfficialWins) + g_localPlayer:getSkillLevel(ProfileInformation.OfficialLosses))
	end
end

function onProfileInfo(localPlayer)
	setProfileInfoValue("coins", localPlayer.coins)
	setProfileInfoValue("catches", localPlayer.catches)
	setProfileInfoValue("catchesKanto", localPlayer.catchesKanto or 0)
	setProfileInfoValue("catchesJohto", localPlayer.catchesJohto or 0)
	setProfileInfoValue("catchesSinnoh", localPlayer.catchesSinnoh or 0)
	setProfileInfoValue("catchesHoenn", localPlayer.catchesHoenn or 0)
	setProfileInfoValue("catchesUnova", localPlayer.catchesUnova or 0)
	setProfileInfoValue("catchesKalos", localPlayer.catchesKalos or 0)
	setProfileInfoValue("catchesAlola", localPlayer.catchesAlola or 0)
	setProfileInfoValue("catchesGalar", localPlayer.catchesGalar or 0)
	setProfileInfoValue("catchesPaldea", localPlayer.catchesPaldea or 0)

	local clanid = localPlayer.clan or 11
	local clanIcon = e_profileMainWindow:rchild("clanIcon")

	if clanid == 10 or clanid == 11 then
		clanIcon:hide()
	else
		clanIcon:show()
		clanIcon:setIconSource("/assets/images_ui/game/clans/" .. Clans[clanid])
	end

	e_profileAvatar:getParent():setImageColor(ClansColors[clanid])
	onInfoUpdate(localPlayer, localPlayer.bless or {})

	local playerMainName = e_profileMainWindow:rchild("playerName")

	playerMainName:setText(localPlayer:getName())
end

function onProfessionInfo(localPlayer)
	local professionName = localPlayer.professionName

	if localPlayer.specializationName and localPlayer.specializationName ~= "none" then
		professionName = localPlayer.specializationName
	end

	e_headerProfessionName:setText(professionName or "")
	e_mainProfession:setVisible(professionName)

	if professionName then
		e_mainProfessionName:setText(professionName)
		setProfileInfoValue("professionName", localPlayer.professionSkill)
		setProfileInfoValue("profession", localPlayer.professionSkill)
		setProfileInfoPercent("professionPercent", localPlayer.professionPercent, tr("You have %s percent to go", 100 - math.floor(localPlayer.professionPercent)))
		setProfileInfoPercent("profession", localPlayer.professionPercent, tr("You have %s percent to go", 100 - math.floor(localPlayer.professionPercent)))
	end
end

function onSpeedChange(localPlayer, speed)
	g_game.changeWalkBySpeed(speed)

	local controllingCreature = g_game.getControllingCreature()

	if controllingCreature then
		setProfileInfoValue("speed", controllingCreature:getSpeed())
	else
		setProfileInfoValue("speed", speed)
	end
end

function onRegionChange(localPlayer, region)
	g_localPlayer.expSpeed = nil
	g_localPlayer.lastExps = nil

	emit(g_localPlayer, "onExperienceSpeed", g_localPlayer.expSpeed)
end

function onInfoUpdate(creature, params)
	local player = g_localPlayer

	if not player or player ~= creature then
		return
	end

	if params.info == "bless" then
		local playerMainName = e_profileMainWindow:rchild("playerName")
		local blessType = params.value

		player.bless = params

		if blessType == "normal" then
			playerMainName:setColor("#89cff0")
			playerMainName:setTooltip(tr("You are blessed."))
		elseif blessType == "plus" then
			playerMainName:setColor("#7ef9ff")
			playerMainName:setTooltip(tr("You are blessed plus."))
		elseif blessType == "ultra" then
			playerMainName:setColor("#7ef9ff")
			playerMainName:setTooltip(tr("You are blessed ultra."))
		elseif blessType == "max" then
			playerMainName:setColor("#7ef9ff")
			playerMainName:setTooltip(tr("You are blessed max."))
		else
			playerMainName:setColor("white")
			playerMainName:setTooltip(tr("You are not blessed."))
		end
	end
end

function onCooldownReductionChange(localPlayer, value)
	local tooltip

	if type(value) ~= "number" then
		tooltip = tr("Your Pokémon do not recover their moves' cooldowns while inside the Poké Ball.")
	else
		tooltip = tr("Your Pokémon recover their moves' cooldowns while inside the Poké Ball and is outside of Nightmare World.")
	end

	local widget = e_profileMainWindow:rchild("cooldown"):child("name")

	widget:setTooltip(tooltip)
	setProfileInfoValue("cooldown", value)
end

function onExtraMaxLevelChange(localPlayer, value)
	setProfileInfoValue("extraMaxLevel", value)
end

function onWeeklyImprovedExperienceChange(localPlayer, value)
	local canShowInfo = value and g_localPlayer:getLevel() >= MAX_DEFAULT_LEVEL

	e_weeklyImprovedExperience:setVisible(canShowInfo)

	if not canShowInfo then
		return
	end

	local currentExp = value.exp
	local neededExp = value.expToReward
	local formattedCurrentExp = tr(currentExp)
	local formattedNeededExp = tr(neededExp)
	local text = string.format("%s/%s\n", formattedCurrentExp, formattedNeededExp)
	local rewardDelivered = value.rewardDelivered

	if rewardDelivered then
		text = text .. WeeklyImprovedExperienceRewardReceived
	else
		text = text .. string.format(WeeklyImprovedExperienceRewardPending, tr(neededExp - currentExp))
	end

	local constText = string.format(WeeklyImprovedExperienceTooltip, MAX_DEFAULT_LEVEL)

	text = text .. "\n" .. constText

	local percent = math.floor(currentExp / neededExp * 100)

	setProfileInfoPercent("weeklyImprovedExperience", percent, text)
	setProfileInfoValue("weeklyImprovedExperience", formattedCurrentExp)
end

function onDistinctItemsCount(itemCount)
	setProfileInfoValue("capacity", string.format("%s / %s", itemCount, 1000))
end

function onControlCreatureChange(controllingCreature)
	e_guarder:release("controlled-creature-spd")

	if controllingCreature then
		e_guarder:reconnect("controlled-creature-spd", controllingCreature, "onSpeedChange", onSpeedChange)
		setProfileInfoValue("speed", controllingCreature:getSpeed())
	else
		setProfileInfoValue("speed", g_localPlayer:getSpeed())
	end
end

function getNightmarePanel()
	return e_nightmareProfilePanel
end

function onNightmareEnter()
	e_switchProfileButton:show()
end

function onNightmareLeave()
	e_switchProfileButton:uncheck()
	e_switchProfileButton:hide()
	hideNightmareExtraLevel()
end

function updateNightmareExtraLevel(level)
	return
end

function hideNightmareExtraLevel()
	return
end

function onReceiveNotification(params)
	local notificationType = params.type

	if notificationType ~= "achievement" and notificationType ~= "pokelog" then
		return
	end

	if notificationType == "achievement" then
		Achievements.addAchievementNotification(params)
	elseif notificationType == "pokelog" then
		Pokelog.addPokelogNotification(params)
	end

	return true
end

function _onReceiveOpCode(params)
	local action = params.action

	if action == "show-profile" then
		onPublicCharacterInfo(params.profileInfo, params.isMyProfile, params.allCollectionItems)
	elseif action == "edit-info" then
		startEditProfile(params.backgrounds, params.avatars, params.titles)
	elseif action == "update-profile" then
		updatePlayerProfile(params.currentBackground, params.currentAvatar, params.currentTitle, params.collectionItem)
	elseif action == "update-profile-clan" then
		updatePlayerClan(params.clan, params.inactiveClan)
	elseif action == "show-achievements-categories" then
		Achievements.updatePoints(params.achievementPoints)
		Achievements.onReceiveInfo(params.achievementsInfo, params.totalCompleted)
	elseif action == "show-achievements" then
		Achievements.updatePoints(params.achievementPoints)
		Achievements.updateGender(params.isMale)
		Achievements.show(params.category, params.achievements)
	elseif action == "update-achievement" then
		Achievements.updatePoints(params.achievementPoints)
		Achievements.updateGender(params.isMale)
		Achievements.sortAchievements(params.identifier, params.achievement, params.hide, params.step)
	elseif action == "done-notification" then
		Achievements.showAchievementDone(params.title, params.icon, params.category, params.step)
	elseif action == "update-region" then
		g_localPlayer.currentRegion = params.region

		emit(g_localPlayer, "onRegionChange", g_localPlayer.currentRegion)
	elseif action == "pokelog-category-info" then
		Pokelog.setCategoryPokemonInfo(params)
	elseif action == "pokelog-pokemon" then
		Pokelog.onPokemonInfo(params)
	elseif action == "pokelog-categories" then
		Pokelog.setupMainPanel(params)
	elseif action == "pokelog-tracker-add" then
		Pokelog.addPokemonListToTracker(params)
	elseif action == "pokelog-tracker-remove" then
		Pokelog.removePokemonFromTracker(params.pokemonName)
	elseif action == "pokelog-tracker-update" then
		Pokelog.updateTracker(params)
	elseif action == "pokelog-update-points" then
		Pokelog.updatePokelogPoints(params.points)
	elseif action == "open-pokelog-interface" then
		Pokelog.openInterface()
	elseif action == "bonus-shop" then
		Bonus.parseShop(params.shop)
	elseif action == "bonus-purchase-finished" then
		local success = params.success
		local message = params.message

		Bonus.parseFinishPurchase(success, message)
	end
end
