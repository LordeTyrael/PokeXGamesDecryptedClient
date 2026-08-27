-- chunkname: @/assets/modules/game_topmenu/topmenu.klua

local p_activeIcons = {}
local p_isTrackingMouse

function init()
	e_styler = g_styler:fork("topmenu")
	e_topMenu = e_styler:createWidget("TopMenu", g_gameRootPanel)
	e_showTopMenuButton = e_styler:createWidget("ShowTopMenuButton", g_gameRootPanel)
	e_topMenu.bondedOpacityWidget = e_showTopMenuButton
	e_showTopMenuButton.bondedOpacityWidget = e_topMenu

	if g_settings.getBoolean("topmenu-visible", true) then
		show()
	else
		hide()
	end

	e_guarder = guarder.new(e_topMenu, e_showTopMenuButton)

	e_guarder:connect(g_game, "onGameEnd", offline)
	e_guarder:connect(g_game, "onLegacyInterfaceChange", _onLegacyInterfaceChange)
	e_guarder:connect(g_mouse, "onMouseMove", _onWindowMouseMove)
	e_guarder:connect(LocalPlayer, "onLevelChange", _onLevelChange)
	_onLegacyInterfaceChange(modules.menu_game.isLegacyInterface())

	for child in ivalues(e_topMenu:getChildren()) do
		connect(child, "onChangeChange", updateNotification)
	end
end

function terminate()
	e_guarder:destroy()
end

function offline()
	g_settings.set("topmenu-visible", e_topMenu:isOn())
end

function toggle()
	if e_topMenu:isOn() then
		hide()
	else
		show()
	end
end

function show()
	e_topMenu:setOn(true)
	e_showTopMenuButton:setOn(true)
	updateAutolootMargin()
end

function hide()
	e_topMenu:setOn(false)
	e_showTopMenuButton:setOn(false)
	updateNotification()
	updateAutolootMargin()
end

function setEnabled(enabled, showButtons)
	if not enabled then
		hide()
		e_topMenu:forwardTransitions()
		e_showTopMenuButton:hide()

		for child in ivalues(e_topMenu:getChildren()) do
			child:change()
		end
	else
		if showButtons then
			for child in ivalues(e_topMenu:getChildren()) do
				child:unchange()
			end
		end

		show()
		e_showTopMenuButton:show()
	end
end

function showButton(buttonId)
	e_topMenu:child(buttonId):unchange()
	setEnabled(true)
end

function updateAutolootMargin()
	if not modules.game_autoloot then
		return
	end

	modules.game_autoloot.updateMarginTop(e_topMenu:isOn())
end

function activateIcon(icon)
	if type(icon) == "string" then
		icon = e_topMenu:child(icon)
	end

	if not icon then
		return
	end

	icon:setChecked(true)

	p_activeIcons[icon:getId()] = true

	updateNotification()
end

function deactivateIcon(icon)
	if type(icon) == "string" then
		icon = e_topMenu:child(icon)
	end

	if not icon then
		return
	end

	icon:setChecked(false)

	p_activeIcons[icon:getId()] = nil

	updateNotification()
end

function updateNotification()
	local notify = false

	if e_topMenu:isOn() then
		notify = false
	else
		for iconName, _ in pairs(p_activeIcons) do
			local icon = e_topMenu:child(iconName)

			if not icon:isChanged() and icon:isChecked() then
				notify = true
			end
		end
	end

	e_showTopMenuButton:setChecked(notify)
end

function getTopMenu()
	return e_topMenu
end

function getShowPanelButton()
	return e_showTopMenuButton
end

function getButton(id)
	return e_topMenu:recursiveGetChildById(id)
end

function _onLegacyInterfaceChange(legacy)
	e_showTopMenuButton:setCustomState("legacy", legacy)
end

function _onWindowHoverChange(self, hovered)
	if e_topMenu:isOn() and not p_isTrackingMouse and hovered then
		e_showTopMenuButton:change()

		p_isTrackingMouse = true
	end
end

function _onWindowMouseMove(mousePos)
	if p_isTrackingMouse then
		local windowX, windowY = e_topMenu:getX(), e_topMenu:getY()
		local rangeX = {
			windowX - 30,
			windowX + e_topMenu:getWidth() + 30
		}
		local rangeY = {
			windowY - 30,
			windowY + e_topMenu:getHeight() + 30
		}

		if not e_topMenu:isOn() or mousePos.x < rangeX[1] or mousePos.x > rangeX[2] or mousePos.y < rangeY[1] or mousePos.y > rangeY[2] then
			e_showTopMenuButton:unchange()

			p_isTrackingMouse = nil
		end
	elseif not e_topMenu:isOn() then
		e_showTopMenuButton:setCustomState("isShown", mousePos.y <= e_showTopMenuButton:getY() + e_showTopMenuButton:getHeight())
	end
end

function _onLevelChange(localPlayer, level)
	for child in ivalues(e_topMenu:getChildren()) do
		if child.requireLevel then
			child:setCustomState("hasLevel", level >= child.requireLevel or g_game.isGM())
		end
	end
end

function onAssignKey(button, key)
	local id = button .. "Button"
	local child = e_topMenu:child(id)

	if not child then
		return
	end

	if key then
		child:setTooltip(string.format("%s (%s)", child.baseTooltip, key))
	else
		child:setTooltip(child.baseTooltip)
	end
end
