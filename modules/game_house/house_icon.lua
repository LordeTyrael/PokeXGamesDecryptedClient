-- chunkname: @/assets/modules/game_house/house_icon.klua

local p_commandsButton, _kickPlayerFromHouse

function createIcon(icon, houseStats)
	p_commandsButton = modules.game_topmenu.getButton("houseCommandsButton")

	p_commandsButton:setImageSource("/assets/modules/game_house/images/" .. icon)

	g_localPlayer.houseIcon = icon
	g_localPlayer.houseStats = houseStats

	p_commandsButton:show()
	g_localPlayer:setInHouse(true)
end

function destroyIcon(terminate)
	if p_commandsButton then
		p_commandsButton:hide()
	end

	if not terminate then
		g_localPlayer:setInHouse(false)
	end
end

function showInformation()
	if not g_localPlayer.houseStats then
		return
	end

	local houseOptions = e_styler:createWidget("PopupMenu")

	if g_localPlayer.houseStats >= HouseAccess.Owner then
		houseOptions:addOption(tr("Rent Info"), function()
			g_game.talk("!houseinfo")
		end)
		houseOptions:addOption(tr("Pay Rent in Advance"), function()
			anticipateRent()
		end)
		houseOptions:addSeparator()
		houseOptions:addOption(tr("Vice Owner"), function()
			openWindowToGivePermissions(tr("Give vice-owner access to"), "viceOwner")
		end)
		houseOptions:addOption(tr("Invite"), function()
			openWindowToGivePermissions(tr("Give invitation access to"), "invite")
		end)
		houseOptions:addOption(tr("Door"), function()
			refreshDoorAccessList()
		end)
		houseOptions:addSeparator()
		houseOptions:addOption(tr("Kick"), function()
			_kickPlayerFromHouse()
		end)
		houseOptions:addOption(tr("Self Kick"), function()
			g_game.sendExtended(opCode, {
				action = "selfKick"
			})
		end)
		houseOptions:addSeparator()
		houseOptions:addOption(tr("Sell House"), function()
			sellHouseToPlayer()
		end)
		houseOptions:addOption(tr("Leave House"), function()
			leaveHouse()
		end)
	elseif g_localPlayer.houseStats >= HouseAccess.SubOwner then
		houseOptions:addOption(tr("Invite"), function()
			openWindowToGivePermissions(tr("Give invitation access to"), "invite")
		end)
		houseOptions:addOption(tr("Door"), function()
			refreshDoorAccessList()
		end)
		houseOptions:addSeparator()
		houseOptions:addOption(tr("Kick"), function()
			_kickPlayerFromHouse()
		end)
		houseOptions:addOption(tr("Self Kick"), function()
			g_game.sendExtended(opCode, {
				action = "selfKick"
			})
		end)
	elseif g_localPlayer.houseStats >= HouseAccess.Guest then
		houseOptions:addOption(tr("Self Kick"), function()
			g_game.sendExtended(opCode, {
				action = "selfKick"
			})
		end)
	end

	houseOptions:display()
end

function _kickPlayerFromHouse()
	local function ok(playerName)
		g_game.sendExtended(opCode, {
			action = "kickPlayer",
			playerName = playerName
		})
	end

	local inputBox = UIInputBox.displayTextInputBox("InputBox", tr("Kicking player"), tr("Player name") .. "...", ok)

	inputBox:setDestroyOnLoseFocus(true)
end

function sellHouseToPlayer()
	local function ok(playerName)
		g_game.sendExtended(opCode, {
			action = "houseSell",
			playerName = playerName
		})
	end

	local inputBox = UIInputBox.displayTextInputBox("InputBox", tr("Selling your house to"), tr("Player name") .. "...", ok)

	inputBox:setDestroyOnLoseFocus(true)
end
