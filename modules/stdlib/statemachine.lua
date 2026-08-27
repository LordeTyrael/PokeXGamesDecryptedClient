-- chunkname: @/assets/modules/stdlib/statemachine.klua

StateMachine = newclass("StateMachine")

local _enterState, _enterStateBegin, _enterStateFinish, _leaveState, _leaveStateFinish, _removeChangeStateEvent, _getLogPrefix

function StateMachine.create(id)
	local self = StateMachine.internalCreate()

	self.p_id = id
	self.p_stateReady = true
	self.p_escapeHotkeyEnabled = true
	self.p_states = {}
	self.p_stateIndex = 0
	self.p_debug = false
	self.p_nextStates = {}
	self.p_customStates = {}

	if g_app.isMobile() then
		connect(g_window, "onFocusLost", self, "pauseState")
		connect(g_window, "onFocusGained", self, "unpauseState")
	end

	connect(g_app, "onQuit", self, "stopState")

	return self
end

function StateMachine:reset()
	self.p_stateReady = true
	self.p_escapeHotkeyEnabled = true
	self.p_states = {}
	self.p_stateIndex = 0
	self.p_debug = false
	self.p_nextStates = {}
	self.p_customStates = {}
end

function StateMachine:resetStates()
	if not table.empty(self.p_states) then
		lDebugGreen(_getLogPrefix(self) .. "Resetting states...")
	end

	self:stopState()

	self.p_stateReady = true
	self.p_states = {}
	self.p_stateIndex = 0
	self.p_nextStates = {}
end

function StateMachine:destroy()
	if g_app.isMobile() then
		disconnect(g_window, "onFocusLost", self, "pauseState")
		disconnect(g_window, "onFocusGained", self, "unpauseState")
	end

	disconnect(g_app, "onQuit", self, "stopState")
	_removeChangeStateEvent(self)
end

function StateMachine:isEscapeHotkeyEnabled()
	return self.p_escapeHotkeyEnabled
end

function StateMachine:setEscapeHotkeyEnabled(enabled)
	self.p_escapeHotkeyEnabled = enabled
end

function StateMachine:isNextStateScheduled()
	return #self.p_nextStates > 0
end

function StateMachine:setState(state, stateIndex, ...)
	if not self.p_stateReady then
		local args = table.pack(...)

		table.insert(self.p_nextStates, 1, function()
			self:setState(state, stateIndex, unpack(args))
		end)

		return
	end

	if not _getStateConfig(self, state) then
		local logFunc = g_app.isStopping() and lWarning or lTraceError

		logFunc(_getLogPrefix(self) .. "State " .. state .. " does not exist.")

		return
	end

	local oldState = self.p_states[self.p_stateIndex]

	if oldState == state then
		return
	end

	if stateIndex then
		for i = self.p_stateIndex, stateIndex, -1 do
			self.p_states[i] = nil
		end

		self.p_states[stateIndex] = state
		self.p_stateIndex = stateIndex
	else
		if self.p_stateIndex == 0 then
			self.p_stateIndex = 1
		end

		self.p_states[self.p_stateIndex] = state
	end

	self:switchState(oldState, state, ...)
end

function StateMachine:resetState(state, ...)
	if not self.p_stateReady then
		local args = table.pack(...)

		table.insert(self.p_nextStates, 1, function()
			self:resetState(state, unpack(args))
		end)

		return
	end

	if not _getStateConfig(self, state) then
		local logFunc = g_app.isStopping() and lWarning or lTraceError

		logFunc(_getLogPrefix(self) .. "State " .. state .. " does not exist.")

		return
	end

	assert(state == self.p_states[self.p_stateIndex])
	self:switchState(state, state, ...)
end

function StateMachine:pushState(state, ...)
	if not self.p_stateReady then
		local args = table.pack(...)

		table.insert(self.p_nextStates, function()
			self:pushState(state, unpack(args))
		end)

		return
	end

	if self.p_customStates[state] and self:isState(state) then
		return
	end

	if not _getStateConfig(self, state) then
		local logFunc = g_app.isStopping() and lWarning or lTraceError

		logFunc(_getLogPrefix(self) .. "State " .. state .. " does not exist.")

		return
	end

	local oldState = self.p_states[self.p_stateIndex]

	self.p_stateIndex = self.p_stateIndex + 1
	self.p_states[self.p_stateIndex] = state

	self:switchState(oldState, state, ...)
end

function StateMachine:popState(nstates, ...)
	if not self.p_stateReady then
		local args = table.pack(...)

		table.insert(self.p_nextStates, function()
			self:popState(nstates, unpack(args))
		end)

		return true
	end

	local oldState = self.p_states[self.p_stateIndex]

	nstates = nstates or 1

	if self.p_stateIndex == 1 then
		if oldState and self.p_customStates[oldState] then
			return false
		end

		if g_app.isMobile() then
			lDebugGreen(_getLogPrefix(self) .. "No states to pop, moving to app background...")
			g_platform.moveProcessToBackground()

			return false
		else
			lDebugGreen(_getLogPrefix(self) .. "No states to pop, resetting current state...")
			self:resetState(self.p_states[self.p_stateIndex])

			return false
		end
	end

	local state = self.p_states[self.p_stateIndex - nstates]

	if emit(g_states, "onPopState", oldState, state, ...) then
		return false
	end

	self.p_states[self.p_stateIndex] = nil
	self.p_stateIndex = self.p_stateIndex - nstates

	self:switchState(oldState, state, ...)

	return true
end

function StateMachine:switchState(oldState, state, ...)
	assert(self.p_stateReady)
	_removeChangeStateEvent(self)

	self.p_stateReady = false
	self.p_nextState = state

	local leaveDelay

	if oldState then
		leaveDelay = _leaveState(self, oldState)
	end

	if state then
		_enterStateBegin(self, state)
	end

	local params = table.pack(...)

	local function enterFunc()
		_leaveStateFinish(self, oldState)

		self.p_nextState = nil

		if state then
			local enterDelay = _enterState(self, state, unpack(params))

			if enterDelay and enterDelay > 0 then
				self.p_changeStateEvent = g_eventDispatcher.schedule(function()
					_enterStateFinish(self, state)
				end, enterDelay)
			else
				_enterStateFinish(self, state)
			end
		elseif table.empty(self.p_customStates) then
			g_app.quit()
		end
	end

	if leaveDelay and leaveDelay > 0 then
		self.p_changeStateEvent = g_eventDispatcher.schedule(enterFunc, leaveDelay)
	else
		enterFunc()
	end
end

function StateMachine:stopState(stateName)
	if stateName and not self:isState(stateName) then
		return
	end

	local state = self.p_states[self.p_stateIndex]

	if state then
		_leaveState(self, state)
		_leaveStateFinish(self, state)
	end
end

function StateMachine:pauseState()
	local state = self.p_states[self.p_stateIndex]

	if not state then
		lDebugGreen(_getLogPrefix(self) .. "No state found to pause")

		return
	end

	local stateConfig = _getStateConfig(self, state)

	if not stateConfig then
		return
	end

	if stateConfig.pause then
		lDebugGreen(_getLogPrefix(self) .. "Pause state %s", state)
		stateConfig.pause()
	end
end

function StateMachine:unpauseState()
	local state = self.p_states[self.p_stateIndex]

	if not state then
		lDebugGreen(_getLogPrefix(self) .. "No state found to unpause")

		return
	end

	local stateConfig = _getStateConfig(self, state)

	if not stateConfig then
		return
	end

	if stateConfig.unpause then
		lDebugGreen(_getLogPrefix(self) .. "Unpause state %s", state)
		stateConfig.unpause()
	end
end

function StateMachine:cancelNextStates()
	self.p_nextStates = {}
end

function StateMachine:getState()
	return self.p_states[self.p_stateIndex]
end

function StateMachine:getNextState()
	return self.p_states[self.p_stateIndex - 1]
end

function StateMachine:isState(name)
	return self.p_states[self.p_stateIndex] == name
end

function StateMachine:hasState(name)
	for _, sname in pairs(self.p_states) do
		return sname == name
	end
end

function StateMachine:isStateReady()
	return self.p_stateReady
end

function StateMachine:getStateStackSize()
	return self.p_stateIndex
end

function StateMachine:refreshState(ostate)
	local state = self.p_states[self.p_stateIndex]

	if not _getStateConfig(self, state) then
		return
	end

	if not ostate or ostate == state then
		local enterDelay = _enterState(self, state)

		if enterDelay and enterDelay > 0 then
			self.p_changeStateEvent = g_eventDispatcher.schedule(function()
				_enterStateFinish(self, state)
			end, enterDelay)
		else
			_enterStateFinish(self, state)
		end
	end
end

function StateMachine:callStateFunction(funcName, ...)
	local state = self.p_states[self.p_stateIndex]

	if not _getStateConfig(self, state) then
		return
	end

	return _callStateFunction(self, state, funcName, ...)
end

function StateMachine:addCustomState(module, stateId, config)
	if not config then
		lTraceError("Could not add custom state \"" .. stateId .. "\", it does not have a config.")

		return
	end

	if not config.enter then
		lTraceError("Could not add custom state \"" .. stateId .. "\", it does not have an Enter function.")

		return
	end

	if not config.leave then
		lTraceError("Could not add custom state \"" .. stateId .. "\", it does not have a Leave function.")

		return
	end

	self.p_customStates[stateId] = {
		module = module,
		config = config
	}
end

function _enterState(self, state, ...)
	lDebugGreen(_getLogPrefix(self) .. "Enter state %s", state)

	if type(state) ~= "string" then
		lTraceError(_getLogPrefix(self) .. "enterState state is not a string")

		return
	end

	if self.p_debug then
		lDebug(_getLogPrefix(self) .. "Entering " .. state)
	end

	local stateConfig = _getStateConfig(self, state)

	if not stateConfig then
		local logFunc = g_app.isStopping() and lWarning or lTraceError

		logFunc(_getLogPrefix(self) .. "State " .. state .. " does not exist.")

		return
	end

	if not stateConfig.enter then
		lTraceError(_getLogPrefix(self) .. "State " .. state .. " does not have an Enter function.")

		return
	end

	local ret = stateConfig.enter(...)

	emit(g_states, "onEnterState", state)

	return ret
end

function _enterStateBegin(self, state)
	local stateConfig = _getStateConfig(self, state)

	if not stateConfig then
		return
	end

	if stateConfig.enterBegin then
		stateConfig.enterBegin()
	end
end

function _enterStateFinish(self, state)
	if not g_app.isRunning() then
		return
	end

	local stateConfig = _getStateConfig(self, state)

	if stateConfig and stateConfig.enterFinish then
		stateConfig.enterFinish()
	end

	self.p_stateReady = true

	local oldNextStates = self.p_nextStates

	self.p_nextStates = {}

	for i, f in pairs(oldNextStates) do
		f()
	end
end

function _leaveState(self, state)
	lDebugGreen(_getLogPrefix(self) .. "Leave state %s", state)

	if self.p_debug then
		lDebug(_getLogPrefix(self) .. "Leaving " .. state)
	end

	local stateConfig = _getStateConfig(self, state)

	if not stateConfig then
		return
	end

	if not stateConfig.leave then
		lTraceError(_getLogPrefix(self) .. "State " .. state .. " does not have a Leave function.")

		return
	end

	local ret = stateConfig.leave()

	emit(g_states, "onLeaveState", state)

	return ret
end

function _leaveStateFinish(self, state)
	if not state then
		return
	end

	local stateConfig = _getStateConfig(self, state)

	if not stateConfig then
		return
	end

	if stateConfig.leaveFinish then
		stateConfig.leaveFinish()
	end
end

function _callStateFunction(self, state, funcName, ...)
	local stateConfig = _getStateConfig(self, state)

	if not stateConfig then
		return
	end

	if stateConfig[funcName] then
		return stateConfig[funcName](...)
	end
end

function _removeChangeStateEvent(self)
	if self.p_changeStateEvent then
		self.p_changeStateEvent:cancel()

		self.p_changeStateEvent = nil
	end
end

function _getStateConfig(self, state)
	if not state then
		return nil
	end

	if self.p_customStates[state] then
		local module = self.p_customStates[state].module
		local config = self.p_customStates[state].config
		local ret = {}

		for k, v in pairs(config) do
			ret[k] = modules[module][v]
		end

		return ret
	end

	return modules[state]
end

function _getLogPrefix(self)
	if not self.p_id then
		return ""
	end

	return string.format("[%s] ", self.p_id)
end
