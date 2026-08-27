-- chunkname: @/assets/modules/game_picklock/picklock.klua

local p_window, p_spacePanel, p_lockpick, p_rotation
local p_opcode = AdditionalExtendedIds.Picklock
local p_lockCenterX, p_lockCenterY, p_lockpickSize
local p_lockHoleDistance = dpunittopixels("30sp")
local p_angularVelocity = 60
local p_w = 0
local p_unlockMinAngle, p_unlockMaxAngle, p_receivedAngle, p_shakeAngle, p_breakAngle, p_difficulty, p_unlocked, p_startedUnlock, p_lockpickDestroyed
local dt = 0.016666666666666666
local p_shakeDelta = {
	30,
	20,
	15,
	10,
	5,
	5
}
local p_unlockDelta = {
	50,
	40,
	30,
	20,
	10,
	10
}

function init()
	e_styler = g_styler:fork("picklock")
	p_window = e_styler:createWidget("PickLockWindow", g_rootWidget)
	p_spacePanel = e_styler:createWidget("PicklockSpace", g_rootWidget)
	e_guarder = guarder.new(p_window, p_spacePanel)
	e_guarderTrack = guarder.new()
	p_lockpick = p_window:getChildById("lockpick")
	p_lockpickSize = p_lockpick:getSize()
	p_lock = p_window:getChildById("lock")
	p_lockCenterX = p_lock:getWidth() / 2
	p_lockCenterY = p_lock:getHeight() / 2 + 1

	g_game.handleExtended(p_opcode, onReceiveOpcode)
	e_guarder:connect(g_game, "onGameEnd", hide)
	e_guarder:connect(g_app, "onUpdateFps", _onUpdateFps)
	e_guarder:connect(p_window, "onMouseMove", onWindowMouseMove)
	e_guarder:connect(p_window, "onKeyDown", onWindowKeyDown)
	e_guarder:connect(p_window, "onKeyUp", onWindowKeyUp)
	e_guarder:connect(p_window, "onKeyPress", onWindowKeyPress)
	e_guarder:connect(p_window, "onFocusChange", function(self, focused, reason)
		if not focused and reason == FocusReason.Mouse then
			sendCloseChest()
		end
	end)
	p_window:setAutoRepeatDelay(200)
end

function terminate()
	g_game.unhandleExtended(p_opcode, onReceiveOpcode)
	e_guarderTrack:destroy()
	e_guarder:destroy()
end

local function trackMove()
	e_guarderTrack:connect(g_mouse, "onMouseMove", onWindowMouseMove)
end

local function untrackMove()
	e_guarderTrack:releaseAll()
end

function show()
	p_window:show()
	p_window:raise()
	p_window:focus()
	p_spacePanel:show()
	p_spacePanel:raise()
	trackMove()

	p_unlocked = false
	p_startedUnlock = false

	p_window:setImageSource("img/lock_base_" .. p_difficulty)
	p_lock:setImageSource("img/lock_" .. p_difficulty)
	p_lock:setRotation(0)
	p_lockpick:setOn(false)
	p_lockpick:show()

	p_lockpickDestroyed = false

	updateLockpick(g_mouse.getCursorPosition(), true)
end

function hide()
	p_window:hide()
	p_spacePanel:hide()
	untrackMove()
end

function updateLockpick(mousePos, changeRotation)
	local lockpickTheta

	if changeRotation then
		local dx = mousePos.x - (p_lock:getX() + p_lockCenterX)
		local dy = mousePos.y - (p_lock:getY() + p_lockCenterY)

		lockpickTheta = math.atan2(dy, dx)

		if lockpickTheta > math.pi / 2 then
			lockpickTheta = -math.pi
		end

		lockpickTheta = math.min(0, lockpickTheta)

		local lockpickRotation = 180 * lockpickTheta / math.pi

		p_lockpick:setRotation(lockpickRotation)
	else
		lockpickTheta = math.pi * p_lockpick:getRotation() / 180
	end

	local lockRotation = 90 - p_lock:getRotation()
	local lockTheta = math.pi * lockRotation / 180
	local d2 = p_lockpickSize.width / 2 - math.cos(lockpickTheta) * p_lockpickSize.width / 2
	local marginLeft = p_lockCenterX + math.cos(lockTheta) * p_lockHoleDistance - d2

	p_lockpick:setMarginLeft(marginLeft)

	local d3 = math.sin(lockpickTheta) * p_lockpickSize.width / 2
	local marginTop = p_lockCenterY - math.sin(lockTheta) * p_lockHoleDistance + d3

	p_lockpick:setMarginTop(marginTop)
end

function _onUpdateFps(fps)
	dt = 1 / math.clamp(fps, 10, 60)
end

function onWindowMouseMove(mousePos, mouseMoved)
	if p_w <= 0 then
		updateLockpick(mousePos, not p_unlocked)
	end
end

function onWindowKeyDown(widget, keyCode)
	if keyCode ~= Key.Space or p_unlocked then
		return
	end

	p_spacePanel:hide()

	if p_w == 0 and p_lockpick:isVisible() then
		startUnlock()
	end

	return true
end

function onWindowKeyUp(widget, keyCode)
	if keyCode ~= Key.Space or p_unlocked then
		return
	end

	stopUnlock()

	return true
end

function onWindowKeyPress(widget, keyCode)
	if keyCode ~= Key.Space or p_unlocked or not p_startedUnlock then
		return
	end

	p_rotation = p_lock:getRotation()

	unlockVerifier(p_rotation)

	return true
end

function startUnlock()
	local lockpickAngle = -p_lockpick:getRotation()
	local p_unlockAngle = (p_unlockMinAngle + p_unlockMaxAngle) / 2
	local difficultyDelta = p_shakeDelta[p_difficulty]

	p_breakAngle = math.max(difficultyDelta, 90 - 90 * math.abs(p_unlockAngle - lockpickAngle) / 180)
	p_shakeAngle = math.max(0, p_breakAngle - difficultyDelta)
	p_w = p_angularVelocity

	e_guarder:rescheduleEvent("unlock-event", unlock, dt * 1000)

	p_startedUnlock = true
end

function stopUnlock()
	p_startedUnlock = false
	p_w = -4 * p_angularVelocity

	p_lockpick:setOn(false)
	e_guarder:rescheduleEvent("unlock-event", unlock, dt * 1000)
end

function unlock()
	local rotation = p_lock:getRotation()

	rotation = math.min(90, math.max(0, rotation + p_w * dt))

	p_lock:setRotation(rotation)

	if p_w < 0 and rotation > 0 then
		e_guarder:rescheduleEvent("unlock-event", unlock, dt * 1000)
		updateLockpick(g_mouse.getCursorPosition(), true)
	elseif p_w > 0 and rotation < 90 then
		if not canUnlock() and rotation >= p_shakeAngle then
			p_lockpick:setOn(true)
		end

		e_guarder:rescheduleEvent("unlock-event", unlock, dt * 1000)
		updateLockpick({
			y = 0,
			x = 0
		}, false)
	else
		p_w = 0

		e_guarder:release("unlock-event")
	end
end

function onReceiveOpcode(params)
	local action = params.action

	if action == "open" then
		p_unlockMaxAngle = params.angle
		p_receivedAngle = params.angle
		p_difficulty = params.difficulty
		p_unlockMinAngle = p_unlockMaxAngle - p_unlockDelta[p_difficulty]

		if p_unlockMinAngle < 0 then
			p_unlockMaxAngle = p_unlockMaxAngle - p_unlockMinAngle
			p_unlockMinAngle = 0
		end

		show()
	elseif action == "close" then
		hide()
	end
end

function sendCloseChest()
	g_game.sendExtended(p_opcode, "close")
end

function sendChestUnlocked(angle)
	local responseHash = g_crypt.sha1(angle)

	g_game.sendExtended(p_opcode, "unlocked", responseHash)
end

function sendLockpickDestroyed()
	if p_lockpickDestroyed then
		return
	end

	p_lockpickDestroyed = true

	g_game.sendExtended(p_opcode, "lockpick_destroyed")
end

function unlockVerifier(rotation)
	if canUnlock() then
		if not p_unlocked and rotation == 90 then
			sendChestUnlocked(tostring(p_receivedAngle))

			p_unlocked = true
		end
	elseif rotation >= p_breakAngle then
		sendLockpickDestroyed()
		stopUnlock()
	end
end

function canUnlock()
	local rotation = -p_lockpick:getRotation()

	return rotation >= p_unlockMinAngle and rotation <= p_unlockMaxAngle
end
