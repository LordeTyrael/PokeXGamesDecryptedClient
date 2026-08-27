-- chunkname: @/assets/modules/gamelib/account.klua

Account = newclass("Account")

local REFRESH_INTERVAL = 1800000

function Account.create(number, password, json, login)
	local account = Account.internalCreate()

	account.number = number
	account.password = password

	table.merge(account, json)

	if login then
		account:login()
	end

	account.hideDiamonds = g_settings.get("hide-account-diamonds" .. account:getSettingsHash(), false)

	return account
end

function Account:login()
	if not self.guarder then
		self.guarder = guarder.new()
		self.web = g_gameWeb:newSession(self.guarder)
	end

	self.guarder:recycleEvent("refresh-session", function()
		self:refreshSession()
	end, REFRESH_INTERVAL)

	self.logged = true
end

function Account:logout()
	if self.guarder then
		self.web = nil

		self.guarder:destroy()

		self.guarder = nil
	end

	self.logged = nil
	self.streamAccount = nil
end

function Account:refreshSession(ignoreUpdates)
	if not ignoreUpdates then
		modules.menu_updater.checkUpdates()
	end

	coroutine.try(function()
		self.web:asyncGet("/api/account/refresh", true)
		lDebugBlue("Account session refreshed")
	end, function(e)
		if not self.web then
			return
		end

		if e:isError("HttpError", 403) then
			if self.guarder then
				self.guarder:release("refresh-session")
			end

			lDebugBlue("Account session refresh failed, we will stay logged out")
		elseif e:isError("HttpError") then
			if self.guarder then
				self.guarder:rescheduleEvent("refresh-account", function()
					self:refreshSession(true)
				end, 5000)
			end
		else
			lError(e:getTracebackMessage())
		end
	end)

	if self.internalWeb then
		coroutine.try(function()
			self.internalWeb:asyncGet("/api/loggedin", true)
			lDebugBlue("Account session with internal game web refreshed")
		end, function(e)
			if e:isError("HttpError", 403) then
				modules.menu_watch.logoutStreamAccount()
			elseif e:isError("HttpError") then
				if self.guarder then
					self.guarder:rescheduleEvent("refresh-account", function()
						self:refreshSession(true)
					end, 5000)
				end
			else
				lError(e:getTracebackMessage())
			end
		end)
	end
end

function Account:setCharacters(characters)
	self.characters = characters
end

function Account:isLogged()
	return self.logged == true
end

function Account:getNumber()
	return self.number
end

function Account:getPassword()
	return self.password
end

function Account:getEmail()
	return self.email
end

function Account:getEmailChanging()
	return self.email_changing
end

function Account:getDiamonds()
	return self.diamonds
end

function Account:setDiamondHidden(hidden)
	if self.hideDiamonds == hidden then
		return
	end

	self.hideDiamonds = hidden

	g_settings.set("hide-account-diamonds" .. self:getSettingsHash(), hidden)
end

function Account:isDiamondHidden()
	return self.hideDiamonds
end

function Account:getAge()
	return self.age
end

function Account:getLastLogout()
	return self.lastlogout
end

function Account:getToken()
	return self.token
end

function Account:getVIPLeft()
	if self.vip_ends_at == nil then
		return 0
	end

	return date.diff(date(self.vip_ends_at), date(true)):spandays()
end

function Account:getCharacters()
	return self.characters
end

function Account:getMaxLevel()
	local maxLevel = 0

	if not self.characters then
		return maxLevel
	end

	for character in ivalues(self.characters) do
		maxLevel = math.max(maxLevel, character.level or 0, 0)
	end

	return maxLevel
end

function Account:getSettingsHash()
	return g_crypt.sha1(string.format("acc%d", self.number))
end

function Account:isEmailConfirmed()
	return self.email_confirmed
end

function Account:isGM()
	return self.gm == true
end

function Account:isAdmin()
	return self.admin == true
end

function Account:isDev()
	return self.dev == true
end

function Account:isVIP()
	return self.vip_ends_at ~= nil
end

function Account:donate()
	g_platform.openUrl("https://support.pokexgames.com/#/donate")
end

function Account:isNewbie()
	local daysSinceCreation = date.diff(date(true), date(self.created_at)):spandays()
	local maxLevel = self.max_level or 0

	return maxLevel < 30 or daysSinceCreation < 15
end

function Account:hasReferral()
	return self.ref_date and self.ref_date > 0
end

function Account:setStreamAccount(account)
	if account == nil then
		self.streamAccount = nil

		return
	elseif not self.streamAccount then
		self.streamAccount = {}
		self.internalWeb = g_internalGameWeb:newSession(self.guarder)

		self.internalWeb:connectProtocol()
	end

	table.merge(self.streamAccount, account)
end

function Account:getStreamAccount()
	return self.streamAccount
end
