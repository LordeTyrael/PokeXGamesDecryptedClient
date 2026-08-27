-- chunkname: @/assets/modules/menu_status/menu_status.klua

function init()
	e_menu = g_styler:fork("menu_status"):createWidget("MenuStatus", g_rootWidget)

	g_states:refreshState()
end

function terminate()
	e_menu:destroy()
end

function show(message)
	local delay = "500ms"

	if not e_menu:isOn() then
		delay = "300ms,500ms"
	end

	message = message:gsub("\n", " ")

	e_message:forwardTransitions()
	e_message:applyTransition("text", message, delay)
	e_menu:on()
end

function hide()
	e_menu:off()
end

function update(message)
	if e_message:isVisible() then
		e_message:setText(message)
	end
end
