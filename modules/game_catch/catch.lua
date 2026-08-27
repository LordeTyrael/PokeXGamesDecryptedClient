-- chunkname: @/assets/modules/game_catch/catch.klua

local NOTIFICATION_TIME = 10
local p_opCode = AdditionalExtendedIds.Catch

function init()
	e_styler = g_styler:fork("catch")

	g_game.handleExtended(p_opCode, onReceiveOpCode)
end

function terminate()
	g_game.unhandleExtended(p_opCode, onReceiveOpCode)
end

function showCatch(params)
	local desc = tr("You caught a %s!", params.name:ucnonspaces())
	local xpDesc = string.format("<font color=\"%s\"><i>XP: </font><highlight>%s</highlight></i>", colortostring(Color.fromAlias("text-light-inactive")):sub(0, -3), tr(params.exp))
	local widget = e_styler:createWidget("CatchNotificationWindow", nil, "catch-" .. params.name)
	local descWidget = widget:child("description")
	local xpWidget = widget:child("exp")

	descWidget:setText(desc)
	xpWidget:setHTML(xpDesc)
	widget:setHeight(widget:getHeight() + descWidget:getHeight() + xpWidget:getHeight())
	widget:child("icon"):setImageSource(gameutil.getPokeImage(params.pokemonId, params.shinyId))

	widget.params = {
		temporary = true,
		minimize = true
	}

	local playSound

	modules.game_notification.addNotificationWidget(widget, NOTIFICATION_TIME * 1000, nil, playSound)
end

function onReceiveOpCode(params)
	if params.action == "open" then
		showCatch(params)
	end
end
