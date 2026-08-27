-- chunkname: @/assets/modules/stdlib/exception.klua

Exception = newclass("Exception")

function newException(category, message, code)
	local exception = Exception.internalCreate()

	exception.category = category
	exception.code = code
	exception.message = message

	local co = coroutine.running()
	local completeMessage = exception:getCompleteMessage()

	if co then
		exception.stack = debug.traceback(co, completeMessage)
	else
		exception.stack = debug.traceback(completeMessage, 2)
	end

	return exception
end

function isException(exception)
	return type(exception) == "table" and exception.getClassName and exception:getClassName() == "Exception"
end

function Exception:getMessage()
	return self.message
end

function Exception:formatMessage(s)
	self.message = string.format(s, self.message)
end

function Exception:getTracebackMessage()
	if self.stack then
		return self.stack
	else
		return self:getCompleteMessage()
	end
end

function Exception:getUserMessage()
	local categoryFunc = ExceptionMessageByCategory[self.category]
	local category = categoryFunc and categoryFunc() or tr(self.category)

	if self.code and self.code > 0 then
		return string.format("%s: %s (%d)", category, self.message, self.code)
	elseif self.category == "LuaError" then
		return tr("Internal script error.")
	else
		return string.format("%s: %s", category, self.message)
	end
end

function Exception:getCategory()
	return self.category
end

function Exception:getCode()
	return self.code
end

function Exception:getStacktrace()
	return self.stack
end

function Exception:getCompleteMessage()
	return string.format("%s: %s", self.category, self.message)
end

function Exception:isError(category, code)
	return self.category == category and (code == nil or self.code == code)
end

function Exception:setCustomButtons(customButtons)
	self.customButtons = customButtons
end

function Exception:getCustomButtons()
	return self.customButtons
end
