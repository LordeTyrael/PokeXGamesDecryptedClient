-- chunkname: @/assets/modules/menu_community/menu_community.klua

function init()
	e_menu = g_styler:fork("menu_community"):createWidget("MenuCommunity", g_rootWidget)
	e_navPanel = e_menu:child("navPanel")
	e_navContent = e_menu:child("navContent")
	e_filtersPanel = e_menu:child("filtersPanel")
	e_guarderEvents = guarder.new()
	e_guarder = guarder.new(e_menu, e_guarderEvents)
	e_reqs = {}

	Worlds.init()
	Highscores.init()
	Pokemons.init()
	Characters.init()
	e_guarder:addEvent(function()
		g_states:refreshState("menu_community")
	end)
end

function terminate()
	Worlds.terminate()
	Highscores.terminate()
	Pokemons.terminate()
	Characters.terminate()
	e_guarder:destroy()
end

function enter()
	modules.menu_navbar.show()
	e_navPanel:child("characters"):setEnabled(modules.menu_navbar.getProfileCharacter().name ~= g_account:getEmail())
	e_menu:on()

	return 500
end

function leave()
	hide()

	return 600
end

function hide()
	cancelRequests()
	e_guarderEvents:releaseAll()
	e_menu:off()
	modules.menu_background.hideMessage(true)
end

function cancelRequests()
	for req in values(e_reqs) do
		g_http:cancel(req)
	end

	e_reqs = {}
end

function enableCharacters()
	e_navPanel:child("characters"):enable()
end

function getMenu()
	return e_menu
end

function onFilterOnState(self, on)
	self:setTextHorizontalAutoResize(not on)
	self:setWidth(on and math.max(dpunittopixels(self.minWidth), self:getWidth()) or 0)
end

function onFilterDisplayComboBoxMenu(self, menu)
	e_guarderEvents:addEvent(function()
		local oldWidth, newWidth = menu:getWidth(), self:getWidth()

		menu:setWidth(newWidth)
		menu:move(menu:getX() - (newWidth - oldWidth), menu:getY())
	end)
end
