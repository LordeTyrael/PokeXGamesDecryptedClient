-- chunkname: @/assets/modules/game_containers/containers.klua

function init()
	e_styler = g_styler:fork("container")
	e_guarder = guarder.new()

	e_guarder:connect(g_game, "onMapKnown", online)
	e_guarder:connect(g_game, "onGameEnd", offline)
	e_guarder:connect(g_game, "onCreateInventoryBag", onCreateInventoryBag)
	e_guarder:connect(g_game, "onDestroyInventoryBag", onDestroyInventoryBag)
	e_guarder:connect(g_game, "onFinishLoadingContainers", onFinishLoadingContainers)
	refresh()
end

function terminate()
	offline()
	e_guarder:destroy()
end

function online()
	return
end

function offline()
	saveSettings()
	clean()
end

function saveSettings()
	for _, container in pairs(g_game.getContainers()) do
		if container.window then
			container.window:saveSettings()
		end
	end
end

function refresh()
	if not g_game.isOnline() then
		return
	end

	clean()

	for _, container in pairs(g_game.getContainers()) do
		container:createWindow()
	end
end

function clean()
	for _, container in pairs(g_game.getContainers()) do
		container:destroyWindow()
	end
end

function toggle()
	local sound
	local inventoryBag = getInventoryBag()

	if inventoryBag and inventoryBag.window then
		inventoryBag.window:close()

		sound = "bag_close_01"
	else
		local openFunc = g_game.openInventory

		if not openFunc then
			openFunc = g_game.openInventoryBag

			lError("Theres no function called \"openInventory\", build might be outdated")
		end

		openFunc()

		sound = "bag_open_01"
	end

	g_game.playInterfaceSound(sound)
	emit(modules.game_containers, "onToggle")
end

function getInventoryBag()
	for _, container in pairs(g_game.getContainers()) do
		if container:isInventoryBag() then
			return container
		end
	end
end

function getTopMenuButton()
	return modules.game_topmenu.getButton("inventoryButton")
end

function onCreateInventoryBag(inventoryBag)
	getTopMenuButton():setOn(true)
end

function onDestroyInventoryBag(inventoryBag)
	getTopMenuButton():setOn(false)
end

function onFinishLoadingContainers()
	local windows = {}

	for _, container in pairs(g_game.getContainers()) do
		if container.window and container.window:isDocked() and container.window.mdiDockIndex then
			table.insert(windows, container.window)
		end
	end

	table.bubblesort(windows, function(a, b)
		return a.mdiDockIndex > b.mdiDockIndex
	end)

	for _, window in ipairs(windows) do
		local parent = window:getParent()
		local index = math.min(parent:getChildCount(), window.mdiDockIndex)

		parent:moveChildToIndex(window, index)
	end
end
