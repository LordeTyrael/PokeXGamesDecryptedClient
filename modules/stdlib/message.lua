-- chunkname: @/assets/modules/stdlib/message.klua

function translateNetworkError(errcode, connecting, errdesc)
	local text

	if errcode == 111 then
		text = tr("Connection refused, the server might be offline or restarting.\nPlease try again later.")
	elseif errcode == 110 then
		text = tr("Connection timed out. Either your network is failing or the server is offline.")
	elseif errcode == 1 then
		text = tr("Connection failed, the server address does not exist.")
	elseif connecting then
		text = tr("Connection failed.")
	else
		text = tr("Your connection has been lost.\nEither your network or the server went down.")
	end

	text = text .. " " .. tr("(ERROR %d)", errcode)

	return text
end

function translateSystemError(errcode, message)
	local systemError = _.findWhere(SystemErrorMessage, {
		code = errcode
	})

	if systemError then
		local failed
		local translatedMessage = systemError.message

		if not translatedMessage and systemError.translateTo then
			local translatedError = _.findWhere(SystemErrorMessage, {
				code = systemError.translateTo
			})

			if not translatedError or not translatedError.message then
				failed = true

				lError("Error not properly registered for system error code %d, message \"%s\"", errcode, message)
			else
				translatedMessage = translatedError.message
			end
		end

		if not failed then
			if not translatedMessage then
				lError("Message not registered for system error code %d, message \"%s\"", errcode, message)
			else
				message = translatedMessage()
			end
		end
	else
		lError("Code not registered for system error code %d, message \"%s\"", errcode, message)
	end

	return message .. " " .. tr("(ERROR %d)", errcode)
end
