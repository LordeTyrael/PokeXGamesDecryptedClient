-- chunkname: @/assets/modules/game_nightmare/nightmare_stats.klua

NightmareStats = {}

local _boostFormatTime, p_nightmarePanel
local p_nightmareActive = false
local p_nightmareDaily, p_nightmareBadgesPanel, p_nightmareTotalDefeatedLabel, p_nightmareTokensLabel, p_nightmareCooldown, p_nightmareLegendaryDefeatedLabel, p_nightmareWindow, p_nightmareTotalDefeated, p_nightmareTokens, p_nightmareCooldownLabel, p_nightmareLegendaryDefeated, p_nightmareBoostLabel, p_nightmareFloor, p_nightmareBoost, p_nightmareDailyLabel, p_nightmareLevel, p_nightmareExperienceProgress, p_nightmareExperience

function NightmareStats.init()
	e_styler:import("widgets/nightmareStats")

	p_nightmareWindow = e_styler:createWidget("NightmareWindow")

	p_nightmareWindow:setContentMaximumHeight(dpunittopixels("420sp"))
	p_nightmareWindow:setup(g_gameRootPanel:child("gameRightPanel"))
	p_nightmareWindow:close(true)

	p_nightmarePanel = modules.game_profile.getNightmarePanel()
	p_nightmareLevel = p_nightmarePanel:rchild("nightmareLevel"):child("value")
	p_nightmareExperience = p_nightmarePanel:rchild("nightmareExperience"):child("value")
	p_nightmareExperienceProgress = p_nightmarePanel:rchild("nightmareExperience"):child("progress")
	p_nightmareCooldownLabel = p_nightmarePanel:rchild("cooldown"):child("name")
	p_nightmareCooldown = p_nightmarePanel:rchild("cooldown"):child("value")
	p_nightmareTokensLabel = p_nightmarePanel:rchild("tokens"):child("name")
	p_nightmareTokens = p_nightmarePanel:rchild("tokens"):child("value")
	p_nightmareFloor = p_nightmarePanel:rchild("labFloor"):child("value")
	p_nightmareBadgesPanel = p_nightmarePanel:rchild("badgesPanel")
	p_nightmareBoostLabel = p_nightmarePanel:rchild("boost"):child("name")
	p_nightmareBoost = p_nightmarePanel:rchild("boost"):child("value")
	p_nightmareDailyLabel = p_nightmarePanel:rchild("brotherhoodDaily"):child("name")
	p_nightmareDaily = p_nightmarePanel:rchild("brotherhoodDaily"):child("value")
	p_nightmareTotalDefeatedLabel = p_nightmarePanel:rchild("brotherhoodTotal"):child("name")
	p_nightmareTotalDefeated = p_nightmarePanel:rchild("brotherhoodTotal"):child("value")
	p_nightmareLegendaryDefeatedLabel = p_nightmarePanel:rchild("brotherhoodLegendaries"):child("name")
	p_nightmareLegendaryDefeated = p_nightmarePanel:rchild("brotherhoodLegendaries"):child("value")

	e_guarder:acquireMany(p_nightmareWindow)
	e_guarder:connect(g_game, "onGameEnd", onGameEnd)
end

function NightmareStats.terminate()
	e_guarder:destroy()
end

function NightmareStats.isActive()
	return p_nightmareActive
end

function NightmareStats.open()
	if getTopMenuButton():isVisible() then
		p_nightmareWindow:open()
		getTopMenuButton():setOn(true)
	end
end

function NightmareStats.close()
	p_nightmareWindow:close()
end

function NightmareStats.toggle()
	if getTopMenuButton():isOn() then
		NightmareStats.close()
	else
		NightmareStats.open()
	end
end

function NightmareStats.onOpenCloseStats(show)
	p_nightmareActive = show

	if show then
		if modules.game_profile then
			modules.game_profile.onNightmareEnter()
		end

		if modules.game_actionbar then
			modules.game_actionbar.onNightmareEnter()
		end
	else
		if modules.game_profile then
			modules.game_profile.onNightmareLeave()
		end

		if modules.game_actionbar then
			modules.game_actionbar.onNightmareLeave()
		end

		NightmareStats.close()
	end
end

function NightmareStats.onNightmareLevelChange(level, factorLevel)
	if not p_nightmareActive then
		return
	end

	p_nightmareLevel:setText(level)

	if modules.game_profile then
		modules.game_profile.updateNightmareExtraLevel(factorLevel)
	end

	if modules.game_actionbar then
		modules.game_actionbar.updateNightmareExtraLevel(level, factorLevel)
	end
end

function NightmareStats.onNightmareExperienceChange(exp, expToAdvance, percent)
	local text = tr("You have %.2f%% to go", 100 - percent) .. "\n" .. tr("%s of experience left", tr(math.floor(expToAdvance)))

	p_nightmareExperience:setText(tr(exp))
	p_nightmareExperienceProgress:setTooltip(text)
	p_nightmareExperienceProgress:setPercent(percent)
	emit(LocalPlayer, "onNightmareExperienceChange", exp, expToAdvance, percent)
end

function NightmareStats.onNightmareTokensChange(value, max)
	p_nightmareTokensLabel:setTooltip(tr("You've got %d nightmare tokens today. The daily limit is %d tokens.", value, max))
	p_nightmareTokens:setText(value .. "/" .. max)
end

function NightmareStats.onNightmareBoostChange(seconds)
	if p_nightmareBoost.event then
		p_nightmareBoost.event:execute()
		e_guarder:release(p_nightmareBoost.event)

		p_nightmareBoost.event = nil
	end

	if seconds <= 0 then
		p_nightmareBoost:setText("00:00:00")
	else
		p_nightmareBoost.time = g_clock.seconds() + seconds
		p_nightmareBoost.event = e_guarder:cycleEvent(function()
			local value = math.max(0, p_nightmareBoost.time - g_clock.seconds())

			if value == 0 then
				p_nightmareBoost:setText("00:00:00")
				e_guarder:release(p_nightmareBoost.event)

				p_nightmareBoost.event = nil
			end

			p_nightmareBoost:setText(_boostFormatTime(value))
		end, 1000)
	end
end

function NightmareStats.onNightmareFloorChange(floor, max)
	p_nightmareFloor:setText(floor .. "/" .. max)
end

function NightmareStats.onNightmareCooldownReductionChange(factor)
	local tip

	if not factor then
		factor = "-"
		tip = tr("Your Pokémon do not recover their moves' cooldowns while inside the Poké Ball.")
	else
		tip = tr("Your Pokémon recover their moves' cooldowns while inside the Poké Ball within the Nightmare World. Time there passes %d times slower than outside.", factor)
	end

	p_nightmareCooldownLabel:setTooltip(tip)
	p_nightmareCooldown:setText(factor)
end

function NightmareStats.onNightmareBrotherhoodChange(daily, dailyMax, total, legendary, contractsDone, lunarFeatherContracts, lunarFeatherRatio)
	p_nightmareDailyLabel:setTooltip(tr("You have defeated %d Brotherhood NPCs today.", daily))
	p_nightmareDaily:setText(daily .. "/" .. dailyMax)

	if lunarFeatherContracts > 0 then
		local lunarFeatherBonus = math.floor(lunarFeatherContracts / lunarFeatherRatio)

		p_nightmareTotalDefeatedLabel:setTooltip(tr("You have defeated %d Brotherhood NPCs since you first arrived at Nightmare World. You have removed the corruption from %d Brotherhood Duelists, which increases your total NPC count by %d.", contractsDone, lunarFeatherContracts, lunarFeatherBonus))
	else
		p_nightmareTotalDefeatedLabel:setTooltip(tr("You have defeated %d Brotherhood NPCs since you first arrived at Nightmare World.", contractsDone))
	end

	p_nightmareTotalDefeated:setText(total)
	p_nightmareLegendaryDefeatedLabel:setTooltip(tr("You have defeated %d legendary Brotherhood NPCs since you first arrived at Nightmare World.", legendary))
	p_nightmareLegendaryDefeated:setText(legendary)
end

function NightmareStats.onNightmareTransportChange(transports)
	for i, transport in ipairs(transports) do
		local badget = p_nightmareBadgesPanel:child(transport.city)

		if badget then
			badget:setOn(transport.unlocked)
		end
	end
end

function NightmareStats.setNightmareLevel(level, extraLevel)
	g_localPlayer:setNightmareLevel(level)
	NightmareStats.onNightmareLevelChange(level, extraLevel)
end

function getTopMenuButton()
	return modules.game_topmenu.getButton("nightmareButton")
end

function _boostFormatTime(secs)
	local hours = math.floor(secs / 3600)

	secs = secs - hours * 3600

	local minutes = math.floor(secs / 60)

	secs = secs - minutes * 60

	return string.format("%02d:%02d:%02d", hours, minutes, secs)
end

function onGameEnd()
	NightmareStats.onOpenCloseStats(false)
end

function getNightmareExperienceProgress()
	return p_nightmareExperienceProgress:getPercent()
end
