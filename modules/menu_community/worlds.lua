-- chunkname: @/assets/modules/menu_community/worlds.klua

Worlds = {}

local p_loadTries, p_styler, p_worlds, p_worldsPanel, p_worldsContentPanel
local textColors = {
	colortostring(Color.fromAlias("pallet-red-idle")),
	colortostring(Color.fromAlias("pallet-orange-idle")),
	colortostring(Color.fromAlias("pallet-yellow-idle")),
	colortostring(Color.fromAlias("pallet-green-idle"))
}

PopulationStyles = {
	veryhigh = {
		text = tr("Very high"),
		color = textColors[1]
	},
	high = {
		text = tr("High"),
		color = textColors[2]
	},
	medium = {
		text = tr("Medium"),
		color = textColors[3]
	},
	low = {
		text = tr("Low"),
		color = textColors[4]
	}
}
AgeStyles = {
	veryold = {
		text = tr("Very old"),
		color = textColors[1]
	},
	old = {
		text = tr("Old"),
		color = textColors[2]
	},
	young = {
		text = tr("Young"),
		color = textColors[3]
	},
	new = {
		text = tr("New"),
		color = textColors[4]
	}
}

function Worlds.init()
	p_styler = g_styler:fork("worlds")
	p_worlds = p_styler:createWidget("WorldsTab", e_navContent)
	p_worldsPanel = p_worlds:getChildById("worldsPanel")
	p_worldsContentPanel = p_worldsPanel:getChildById("worldsContentPanel")

	connect(p_worlds, "onVisibilityChange", Worlds.onVisibilityChange)
end

function Worlds.terminate()
	p_styler = nil
end

function Worlds.update(worlds)
	p_worldsContentPanel:destroyChildren()
	p_worldsContentPanel:setLayoutUpdatesEnabled(false)

	for _, w in ipairs(worlds) do
		world = w
		age = "new"

		if world.age == "a year ago" then
			age = "old"
		elseif string.find(world.age, "years") then
			age = "veryold"
		elseif string.find(world.age, "months") then
			age = "young"
		end

		p_styler:createWidget("WorldsTableContentRow", p_worldsContentPanel)
	end

	p_worldsContentPanel:setLayoutUpdatesEnabled(true)
	p_worlds:on()
end

function Worlds.load(retry)
	if p_worlds:isOn() then
		return
	end

	if not retry then
		p_worlds:off()
		modules.menu_background.displayLoadMessage(tr("Loading worlds"))

		p_loadTries = 1
	else
		p_loadTries = p_loadTries + 1
	end

	cancelRequests()

	local req

	req = g_http:get("/api/community/worlds", function(status)
		if not p_worlds:isVisible() then
			return
		end

		if status == HttpStatus.Ok then
			local body = g_http:getBodyFromReceivedRequest(req)

			Worlds.update(cjson.decode(body))
			modules.menu_background.hideMessage()
		elseif p_loadTries < MAX_LOAD_TRIES then
			e_guarderEvents:rescheduleEvent("load-worlds", function()
				Worlds.load(true)
			end, LOAD_REQUEST_INTERVAL)
		else
			modules.menu_background.displayStaticMessage(tr("Could not load worlds. (Error %d)", status))
		end
	end)

	table.insert(e_reqs, req)
end

function Worlds.onVisibilityChange(widget, visible)
	if visible then
		Worlds.load()
	else
		e_guarderEvents:release("load-worlds")
		modules.menu_background.hideMessage(true)
	end
end
