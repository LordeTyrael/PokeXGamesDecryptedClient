-- chunkname: @/assets/modules/game_berryinfo/berryinfo.klua

local p_window
local p_opCode = AdditionalExtendedIds.BerryInfo
local p_updateProgressRefresh = 100
local p_closeEvent, p_clock, p_refreshTooltip, p_updateProgress
local p_berryGrowing = 1
local p_berryReadyToHarvest = 2
local p_berryDead = 3
local p_timeoutDuration = 5400

local function _onHoverChange(widget, hovered)
	if not e_transition then
		return
	end

	if hovered then
		e_timeoutCircle:off()
		e_transition:pause()
	else
		e_timeoutCircle:on()
		e_transition:unpause()
	end
end

function init()
	g_game.handleExtended(p_opCode, onReceiveOpCode)

	e_styler = g_styler:fork("berryinfo")
	p_window = e_styler:createWidget("BerryInfoWindow", g_gameRootPanel)
	p_clock = p_window:recursiveGetChildById("clock")

	connect(p_window, "onHoverChange", _onHoverChange)
	connect(p_window, "onClick", hide)
	connect(p_clock, "onHoverChange", _onHoverChange)
	connect(p_clock, "onClick", hide)

	e_guarder = guarder.new(p_window)
	e_guarderEvents = guarder.new()

	e_guarder:connect(g_game, "onGameEnd", hide)
end

function terminate()
	g_game.unhandleExtended(p_opCode, onReceiveOpCode)
	e_guarderEvents:destroy()
	e_guarder:destroy()
end

function hide()
	p_window:off()
	e_guarderEvents:releaseAll()

	e_transition = nil
end

function refreshProgress(totalTime, time, stage)
	e_guarderEvents:cycleEvent(function()
		if stage == p_berryGrowing then
			timePercent = 100 - time / totalTime * 100
		elseif stage == p_berryReadyToHarvest then
			timePercent = time / totalTime * 100
		end

		if timePercent >= 0 and timePercent < 100 then
			p_window:recursiveGetChildById("progressRect"):setPercent(timePercent)
		else
			hide()
		end

		time = time - p_updateProgressRefresh / 1000
	end, p_updateProgressRefresh)
end

function onReceiveOpCode(params)
	if params.action == "show" then
		local timeLeft = params.time

		e_guarderEvents:releaseAll()

		if params.stage == p_berryGrowing then
			p_window:recursiveGetChildById("progressRect"):setPercent(params.time / params.totalTime * 100)
			refreshProgress(params.totalTime, params.time, params.stage)
		elseif params.stage == p_berryReadyToHarvest then
			p_window:recursiveGetChildById("progressRect"):setPercent((100 - params.time / params.totalTime) * 100)
			refreshProgress(params.totalTime, params.time, params.stage)
		elseif params.stage == p_berryDead then
			p_window:recursiveGetChildById("progressRect"):setPercent(0)
		end

		p_window:on()
		p_window:show()
		p_window:raise()
		p_window:focus()
		p_clock:setVisible(false)
		p_window:recursiveGetChildById("plant"):setItemId(params.itemClientId)
		p_window:recursiveGetChildById("message"):setText(params.message)
		p_window:recursiveGetChildById("name"):setText(params.plantName)

		local durationIcon = p_window:recursiveGetChildById("growIcon")

		if params.growSpeed and params.growSpeed > 0 then
			durationIcon:setVisible(true)
			durationIcon:setTooltip(tr("Fertilized: It'll grow %d%% faster.", params.growSpeed))
		else
			durationIcon:setVisible(false)
		end

		local text = getTooltip(timeLeft, params.totalTime, params.stage, params.customTooltip)

		if text ~= "" then
			p_clock:setVisible(true)
			p_clock:setTooltip(text)
		end

		e_guarderEvents:cycleEvent(function()
			timeLeft = timeLeft - 1

			p_clock:setTooltip(getTooltip(timeLeft, params.totalTime, params.stage, params.customTooltip))
		end, 1000)
		animateTimeout(p_timeoutDuration)
	end
end

function getTooltip(timeLeft, totalTime, stage, customTooltip)
	local tooltipOfClock

	if stage == p_berryGrowing then
		if customTooltip then
			return string.format(customTooltip, gameutil.convertTime(timeLeft))
		end

		local timeLeftInDays = math.floor(timeLeft / 86400)

		timeLeft = timeLeft - 86400 * timeLeftInDays

		local timeLeftInHours = math.floor(timeLeft / 3600)

		timeLeft = timeLeft - 3600 * timeLeftInHours

		local timeLeftInMinutes = math.floor(timeLeft / 60)

		timeLeft = timeLeft - 60 * timeLeftInMinutes

		local timeLeftInSeconds = math.floor(timeLeft)

		timeLeft = timeLeft - timeLeftInSeconds

		if timeLeftInDays == 0 and timeLeftInHours == 0 and timeLeftInMinutes == 0 and timeLeftInSeconds == 0 then
			return ""
		end

		if timeLeftInDays > 0 then
			tooltipOfClock = tr("Please, you need to wait more %d days, %d hours, after it, this berry will evolve to the next stage!", timeLeftInDays, timeLeftInHours)
		elseif timeLeftInHours > 0 then
			tooltipOfClock = tr("Please, you need to wait more %d hours, %d minutes and %d seconds, after it, this berry will evolve to the next stage!", timeLeftInHours, timeLeftInMinutes, timeLeftInSeconds)
		elseif timeLeftInMinutes > 0 then
			tooltipOfClock = tr("Please, you need to wait more %d minutes and %d seconds, after it, this berry will evolve to the next stage!", timeLeftInMinutes, timeLeftInSeconds)
		elseif timeLeftInSeconds > 0 then
			tooltipOfClock = tr("Please, you need to wait more %d seconds, after it, this berry will evolve to the next stage!", timeLeftInSeconds)
		end
	elseif stage == p_berryReadyToHarvest then
		if customTooltip then
			return string.format(customTooltip, gameutil.convertTime(timeLeft))
		end

		if timeLeft < totalTime * 0.1 then
			tooltipOfClock = tr("This berry looks horrible, it seems that it will not live too much!")
		elseif timeLeft < totalTime * 0.3 then
			tooltipOfClock = tr("This berry isn't well, it's getting older and older.")
		elseif timeLeft < totalTime * 0.5 then
			tooltipOfClock = tr("This berry is on a bad mood, it may be just the bad weather.")
		elseif timeLeft < totalTime * 0.8 then
			tooltipOfClock = tr("This berry looks nice, it seems to be healthy!")
		elseif timeLeft <= totalTime * 1 then
			tooltipOfClock = tr("This berry looks amazing, it seems to be really yummy!")
		end
	end

	return tooltipOfClock
end

function animateTimeout(duration)
	if not p_window:isHovered() then
		e_timeoutCircle:on()
	end

	e_timeoutCircle:setPercent(100)

	e_transition = e_timeoutCircle:applyTransition("percent", 0, duration .. "ms")

	e_transition:setFinishedCallback(hide)
end
