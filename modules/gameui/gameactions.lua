-- chunkname: @/assets/modules/gameui/gameactions.klua

g_gameActions = {}
LeftMouseClickActions = {
	Nothing = 3,
	OrderPokemon = 2,
	Walk = 1
}
e_settings = {
	{
		default = true,
		type = "checkbox",
		key = "classicControl",
		text = tr("Classic control"),
		tooltip = tr("Use preferred action upon right-click. Clicking while holding CTRL will open up action choice menu")
	},
	{
		default = true,
		type = "checkbox",
		key = "smartWalk",
		text = tr("Enable smart walking"),
		tooltip = tr("Detect when to use diagonal step based on the keys you are pressing")
	},
	{
		default = 20,
		maximum = 100,
		showValue = "%d ms",
		key = "smartWalkDelay",
		minimum = 0,
		type = "slider",
		text = tr("Smart walk delay"),
		tooltip = tr("Delay to consider simultaneous press during smart walk"),
		dependencies = {
			smartWalk = true
		}
	},
	{
		default = true,
		type = "checkbox",
		key = "walkOnUse",
		text = tr("Walk to item on use"),
		tooltip = tr("Right-clicking distant items will make your character walk up to them. Only works with classic control")
	},
	{
		type = "combobox",
		key = "leftClickAction",
		text = tr("Left mouse button action"),
		default = LeftMouseClickActions.Walk,
		tooltip = tr("Select what action the left mouse button performs in-game"),
		values = {
			{
				text = tr("Walk"),
				data = LeftMouseClickActions.Walk
			},
			{
				text = tr("Order Pokémon"),
				data = LeftMouseClickActions.OrderPokemon
			},
			{
				text = tr("Nothing"),
				data = LeftMouseClickActions.Nothing
			}
		}
	}
}

local p_mouseGrabberWidget, p_guarder

local function _useThing(thing, mousePosition)
	local function useFunc()
		g_game.use(thing)
		emit(g_game, "onClickUseThing", thing, mousePosition)
	end

	if modules.game_actionbar and thing:isAskMove() then
		local delay = ACTION_USE_EXHAUST - 50 - (math.millis() - modules.game_actionbar.getLastScheduledQuickUse())

		if delay > 0 then
			p_guarder:rescheduleEvent("use-thing", useFunc, math.ceil(delay))

			return
		end
	end

	useFunc()
end

function g_gameActions.init()
	p_mouseGrabberWidget = UIWidget.create()
	p_guarder = guarder.new(p_mouseGrabberWidget)

	p_guarder:connect(g_ui, "onMouseReceiverChange", function(receiver, oldReceiver)
		if oldReceiver == p_mouseGrabberWidget then
			g_mouse.popCursor("crosshair")
		end
	end)
	p_guarder:connect(g_ui, "onClick", function(oldPressedWidget, clickedPos, button)
		return not _.contains({
			MouseButton.Left,
			MouseButton.Right
		}, button)
	end)

	if not g_app.isMobile() then
		modules.menu_options.registerOptions(tr("Gameplay"), tr("Game"), e_settings)
	end

	local mouseWalkSetting = g_settings.get("mouseWalk")

	if mouseWalkSetting ~= nil then
		if mouseWalkSetting then
			g_settings.set("leftClickAction", LeftMouseClickActions.Walk)
		else
			g_settings.set("leftClickAction", LeftMouseClickActions.Nothing)
		end

		g_settings.remove("mouseWalk")
	end
end

function g_gameActions.terminate()
	if not g_app.isMobile() then
		modules.menu_options.unregisterOptions(tr("Gameplay"), tr("Game"), e_settings)
	end

	p_mouseGrabberWidget:ungrabMouse()

	p_mouseGrabberWidget = nil

	p_guarder:destroy()

	p_guarder = nil
end

function g_gameActions.createThingMenu(menuPosition, lookThing, useThing, creatureThing)
	if not g_game.isOnline() then
		return
	end

	if creatureThing and creatureThing:isFakeInvisible() then
		creatureThing = nil
	end

	local menu = g_styler:createWidget("PopupMenu", g_gameRootPanel)

	if lookThing then
		menu:addOption(tr("Look"), function()
			g_game.look(lookThing)
		end)

		if gameutil.isDevServer() or g_game.isGM() then
			menu:addOption(tr("Inspect"), function()
				g_game.inspect(lookThing)
			end)
		end
	end

	if useThing then
		if useThing:isContainer() then
			if useThing:getParentContainer() then
				menu:addOption(tr("Open"), function()
					g_game.open(useThing, useThing:getParentContainer())
				end)
				menu:addOption(tr("Open in new window"), function()
					g_game.open(useThing)
				end)
			else
				menu:addOption(tr("Open"), function()
					g_game.open(useThing)
				end)
			end

			if modules.game_depot and useThing:isDepot() then
				if not modules.game_depot.isPasswordSet() or modules.game_depot.isUnlocked() then
					menu:addOption(tr("Change Depot Password"), function()
						modules.game_depot.openChangePasswordWindow()
					end)
				end

				if modules.game_depot.isPasswordSet() and not modules.game_depot.isUnlocked() then
					menu:addOption(tr("Lost Depot Password"), function()
						g_game.depotLostPassword()
					end)
				end

				if modules.game_depot.isUnlocked() then
					menu:addOption(tr("Remove Depot Password"), function()
						modules.game_depot.openRemovePasswordWindow()
					end)
				end
			end
		elseif useThing:isMultiUse() then
			menu:addOption(tr("Use with..."), function()
				g_gameActions.startUseWith(useThing)
			end)
		else
			menu:addOption(tr("Use"), function()
				local function useFunc()
					_useThing(useThing, menuPosition)
				end

				if useThing:isAskUse() then
					local e_msgBox = UIMessageBox.displayYesNoBox("MessageBox", "xf128", tr("You are going to use a special item, are you sure?"), useFunc)

					e_msgBox:setDestroyOnLoseFocus(true)
				else
					useFunc()
				end
			end)
		end

		if useThing:isRotateable() then
			menu:addOption(tr("Rotate"), function()
				g_game.rotate(useThing)
			end)
		end

		if useThing:isInInterface() then
			menu:addOption(tr("Search for item"), function()
				modules.game_localplayer.searchContainerSimilarItems(useThing)
			end)
		end

		if useThing:hasAttachmentDevice() then
			menu:addOption(tr("Detach device"), function()
				g_game.talk("!deattach")
			end)
		end

		for key, data in pairs(useThing:getMenu()) do
			local text, args

			if type(data) == "string" then
				text = data
				args = {
					key = key
				}
			else
				text = data.text
				args = data
			end

			menu:addOption(tr(text), function()
				g_game.useThingMenu(useThing, args)
			end)
		end
	end

	if lookThing and not lookThing:isCreature() and not lookThing:isNotMoveable() and lookThing:isPickupable() then
		menu:addSeparator()

		if modules.game_playertrade then
			menu:addOption(tr("Trade with..."), function()
				g_gameActions.startTradeWith(lookThing)
			end)
		end
	end

	if lookThing then
		local parentContainer = lookThing:getParentContainer()

		if parentContainer and parentContainer:hasParent() then
			menu:addOption(tr("Move up"), function()
				g_game.moveToParentContainer(lookThing, lookThing:getCount())
			end)
		end
	end

	if creatureThing then
		if creatureThing:isLocalPlayer() and (not modules.game_tv or not modules.game_tv.isWatching()) then
			menu:addSeparator()
			menu:addOption(tr("Set Outfit"), function()
				g_game.selectOutfit()
			end)

			if g_localSummonId then
				menu:addOption(tr("Customize Poké Ball"), function()
					modules.game_customization.requestWindow()
				end)
			end

			menu:addSeparator()

			if modules.game_party and modules.game_party.localPlayerIsInParty() then
				if modules.game_party.localPlayerIsLeader() then
					menu:addOption(tr("Disband party"), function()
						UIMessageBox.displayYesNoBox("MessageBox", "xf128", tr("Your party will be disbanded, are you sure?"), function()
							modules.game_party._sendDisbandParty()
						end)
					end)
				else
					menu:addOption(tr("Leave party"), function()
						UIMessageBox.displayYesNoBox("MessageBox", "xf128", tr("Are you sure you want to leave?"), function()
							modules.game_party._sendLeaveParty()
						end)
					end)
				end
			end

			if modules.game_improvedduel.isMember(creatureThing) then
				if modules.game_improvedduel.isOwner(creatureThing) then
					if not modules.game_improvedduel.isDuelStarted() then
						menu:addOption(tr("Start Duel"), function()
							modules.game_improvedduel.sendStartDuel()
						end)
					end

					menu:addOption(tr("Manage Duel"), function()
						modules.game_improvedduel.showDuelsWindow()
					end)
				else
					menu:addOption(tr("See Duel"), function()
						modules.game_improvedduel.showDuelsWindow()
					end)
				end

				menu:addOption(tr("Leave Duel"), function()
					modules.game_improvedduel.sendLeaveDuel()
				end)
			else
				if modules.game_improvedduel.hasReceivedInvitations() then
					menu:addOption(tr("Join Duel"), function()
						modules.game_improvedduel.showDuelsWindow(true)
					end)
				end

				menu:addOption(tr("Create Duel"), function()
					modules.game_improvedduel.showCreateDuelWindow()
				end)
				menu:addOption(tr("Fast Duel"), function()
					modules.game_improvedduel.createDuel(true)
				end)
			end
		else
			menu:addSeparator()

			if not creatureThing:isNpc() then
				if g_game.getAttackingCreature() ~= creatureThing then
					menu:addOption(tr("Attack"), function()
						g_game.attack(creatureThing)
					end)
				else
					menu:addOption(tr("Stop Attack"), function()
						g_game.cancelAttack()
					end)
				end
			elseif creatureThing:isBanner() then
				if creatureThing:getOwner() == g_localPlayer:getId() then
					menu:addOption(tr("Remove"), function()
						UIMessageBox.displayYesNoBox("MessageBox", "xf128", tr("Are you sure you want to remove this %s?\nYour item will NOT be refunded.", creatureThing:getName()), function()
							g_game.sendExtended(AdditionalExtendedIds.RemoveBanner, creatureThing:getId())
						end)
					end)
				end
			else
				menu:addOption(tr("Talk"), function()
					g_game.sendTalkNpc(creatureThing)
				end)
			end

			if not creatureThing:hasShop() and not creatureThing:isBanner() then
				if g_game.getFollowingCreature() ~= creatureThing then
					menu:addOption(tr("Follow"), function()
						g_game.follow(creatureThing)
					end)
				else
					menu:addOption(tr("Stop Follow"), function()
						g_game.cancelFollow()
					end)
				end
			end

			if creatureThing:isPlayer() then
				menu:addSeparator()

				local creatureName = creatureThing:getName()

				menu:addOption(tr("Message to %s", creatureName), function()
					g_game.openPrivateChannel(creatureName)
				end)

				if modules.game_profile then
					menu:addOption(tr("Open %s profile", creatureName), function()
						modules.game_profile.requestPlayerProfile(creatureName)
					end)
				end

				if modules.game_console and modules.game_console.getOwnPrivateTab() then
					menu:addOption(tr("Invite to private chat"), function()
						g_game.inviteToOwnChannel(creatureName)
					end)
					menu:addOption(tr("Exclude from private chat"), function()
						g_game.excludeFromOwnChannel(creatureName)
					end)
				end

				if not g_localPlayer:hasVip(creatureName) then
					menu:addOption(tr("Add to friends list"), function()
						g_game.addVip(creatureName)
					end)
				end

				if modules.game_console.isIgnored(creatureName) then
					menu:addOption(tr("Unignore") .. " " .. creatureName, function()
						modules.game_console.removeIgnoredPlayer(creatureName)
					end)
				else
					menu:addOption(tr("Ignore") .. " " .. creatureName, function()
						modules.game_console.addIgnoredPlayer(creatureName)
					end)
				end

				if modules.game_party then
					local name = creatureThing:getName()

					if modules.game_party.localPlayerIsLeader() then
						if modules.game_party.isPlayerMember(name) then
							menu:addOption(tr("Pass party leadership"), function()
								UIMessageBox.displayYesNoBox("MessageBox", "xf128", tr("Are you sure you want to pass leadership to this member?"), function()
									modules.game_party._sendPassLeadership(name)
								end)
							end)
							menu:addOption(tr("Kick %s from party", name), function()
								UIMessageBox.displayYesNoBox("MessageBox", "xf128", tr("You will kick this member, are you sure?"), function()
									modules.game_party.kickMember(name)
								end)
							end)
						elseif modules.game_party.isPlayerInvited(name) then
							menu:addOption(tr("Revoke invitation"), function()
								modules.game_party.revokeInviteByName(name)
							end)
						else
							menu:addOption(tr("Invite to party"), function()
								modules.game_party.invitePlayerByName(name)
							end)
						end
					elseif modules.game_party.localPlayerIsInvitedByPlayer(name) then
						menu:addOption(tr("Join %s's party", name), function()
							modules.game_party.acceptPlayerInvite(name)
						end)
					end
				end

				if modules.game_improvedduel.isOwner(g_localPlayer) then
					if modules.game_improvedduel.isInvitee(creatureThing) then
						menu:addOption(tr("Remove Duel Invite"), function()
							modules.game_improvedduel.sendRemoveInvitation({
								name = creatureName,
								uid = creatureThing:getId()
							})
						end)
					elseif modules.game_improvedduel.isMember(creatureThing) then
						menu:addOption(tr("Remove Duel Member"), function()
							modules.game_improvedduel.sendRemoveMember({
								uid = creatureThing:getId()
							})
						end)
						menu:addOption(tr("Change Duel Member Team"), function()
							modules.game_improvedduel.changeTeam(creatureThing)
						end)
					else
						menu:addOption(tr("Invite To Duel"), function()
							modules.game_improvedduel.addInvitation(creatureName)
						end)
					end
				elseif modules.game_improvedduel.isInviter(creatureThing) then
					menu:addOption(tr("Accept %s's Duel", creatureName), function()
						modules.game_improvedduel.joinDuel(creatureThing:getId())
					end)
				elseif not modules.game_improvedduel.isMember(g_localPlayer) then
					menu:addOption(tr("Duel"), function()
						modules.game_improvedduel.showCreateDuelWindow({
							teamId = 2,
							name = creatureName
						})
					end)
				end
			end

			menu:addSeparator()
			menu:addOption(tr("Copy Name"), function()
				g_window.setClipboardText(creatureThing:getName())
			end)
		end

		if creatureThing:hasShop() then
			menu:addOption(tr("Shop"), function()
				g_game.openNpcShop(creatureThing)
			end)
		end

		if creatureThing:isLocalPlayerSummon() then
			menu:addSeparator()
			menu:addOption(tr("Customize Poké Ball"), function()
				modules.game_customization.requestWindow()
			end)

			if modules.game_pokemon then
				local pokeInfo = modules.game_pokemon.getActivePokemonInfo()

				if pokeInfo and pokeInfo.dittoMemory then
					menu:addOption(tr("Ditto memory"), function()
						modules.game_pokemon.openDittoMemory()
					end)
				end
			end
		end

		if not creatureThing:isLocalPlayer() and not creatureThing:isPlayer() and not creatureThing:isNpc() and (not modules.game_tv or not modules.game_tv.isWatching()) then
			menu:addOption(tr("Open Pokélog"), function()
				modules.game_profile.Pokelog.openPokelog(creatureThing:getId())
			end)
		end
	end

	if gameutil.isDevServer() and lookThing and not lookThing:isInInterface() then
		menu:addSeparator()
		menu:addOption(tr("Copy coordinates"), function()
			gameutil.copyPosition(lookThing:getPosition())
		end)
	end

	menu:display(menuPosition, nil, true)
end

function g_gameActions.createWatchThingMenu(menuPosition, lookThing, creatureThing)
	if not g_game.isOnline() then
		return
	end

	if creatureThing and creatureThing:isFakeInvisible() then
		creatureThing = nil
	end

	local menu = g_styler:createWidget("PopupMenu", g_rootWidget)

	if lookThing then
		menu:addOption(tr("Look"), function()
			g_game.look(lookThing)
		end)

		if gameutil.isDevServer() or g_game.isGM() then
			menu:addOption(tr("Inspect"), function()
				g_game.inspect(lookThing)
			end)
		end
	end

	if creatureThing then
		local creatureName = creatureThing:getName()

		if creatureThing:isPlayer() then
			menu:addOption(tr("Message to %s", creatureName), function()
				g_game.openPrivateChannel(creatureName)
			end)
		end

		menu:addOption(tr("Copy Name"), function()
			g_window.setClipboardText(creatureThing:getName())
		end)
	end

	menu:display(menuPosition)
end

function g_gameActions.processMouseAction(menuPosition, mouseButton, autoWalkPos, lookThing, useThing, creatureThing, watching)
	if not g_game.isOnline() then
		return
	end

	if creatureThing and creatureThing:isFakeInvisible() then
		creatureThing = nil
	end

	local canUse = g_settings.getBoolean("walkOnUse") or not autoWalkPos or g_localPlayer:isNear(autoWalkPos)
	local classicControl = g_settings.getBoolean("classicControl")

	if not classicControl then
		if not g_keyboard.isAnyModifierPressed() and mouseButton == MouseButton.Right then
			if watching then
				g_gameActions.createWatchThingMenu(menuPosition, lookThing, creatureThing)
			else
				g_gameActions.createThingMenu(menuPosition, lookThing, useThing, creatureThing)
			end

			return true
		elseif lookThing and g_keyboard.isOnlyShiftPressed() and (mouseButton == MouseButton.Left or mouseButton == MouseButton.Right) then
			g_game.look(lookThing)

			return true
		elseif lookThing and g_keyboard.isShiftPressed() and g_keyboard.isCtrlPressed() and (mouseButton == MouseButton.Left or mouseButton == MouseButton.Right) and (gameutil.isDevServer() or g_game.isGM()) then
			g_game.inspect(lookThing)

			return true
		elseif useThing and g_keyboard.isOnlyCtrlPressed() and (mouseButton == MouseButton.Left or mouseButton == MouseButton.Right) then
			if useThing:isContainer() then
				if useThing:getParentContainer() then
					g_game.open(useThing, useThing:getParentContainer())

					return true
				else
					g_game.open(useThing)

					return true
				end
			elseif useThing:isMultiUse() then
				g_gameActions.startUseWith(useThing)

				return true
			else
				local function useFunc()
					_useThing(useThing, menuPosition)
				end

				if useThing:isAskUse() then
					local e_msgBox = UIMessageBox.displayYesNoBox("MessageBox", "xf128", tr("You are going to use a special item, are you sure?"), useFunc)

					e_msgBox:setDestroyOnLoseFocus(true)
				else
					useFunc()
				end

				return true
			end

			return true
		elseif creatureThing and not watching and g_keyboard.isAltPressed() and (mouseButton == MouseButton.Left or mouseButton == MouseButton.Right) and not creatureThing:isNpc() then
			g_game.attack(creatureThing)

			return true
		elseif creatureThing and not watching and g_keyboard.isAltPressed() and (mouseButton == MouseButton.Left or mouseButton == MouseButton.Right) and creatureThing:isNpc() then
			g_game.sendTalkNpc(creatureThing)

			return true
		end
	elseif useThing and not g_keyboard.isAnyModifierPressed() and mouseButton == MouseButton.Right and not g_mouse.isButtonPressed(MouseButton.Left) then
		if creatureThing and creatureThing ~= g_localPlayer and not creatureThing:isNpc() then
			g_game.attack(creatureThing)

			return true
		elseif creatureThing and creatureThing ~= g_localPlayer and creatureThing:isNpc() then
			g_game.sendTalkNpc(creatureThing)

			return true
		elseif useThing:isContainer() then
			if useThing:getParentContainer() then
				g_game.open(useThing, useThing:getParentContainer())

				return true
			elseif canUse then
				g_game.open(useThing)

				return true
			end
		elseif useThing:isMultiUse() and canUse then
			g_gameActions.startUseWith(useThing)

			return true
		elseif canUse then
			local function useFunc()
				_useThing(useThing, menuPosition)
			end

			if useThing:isAskUse() then
				local e_msgBox = UIMessageBox.displayYesNoBox("MessageBox", "xf128", tr("You are going to use a special item, are you sure?"), useFunc)

				e_msgBox:setDestroyOnLoseFocus(true)
			else
				useFunc()
			end

			return true
		end

		return true
	elseif useThing and g_keyboard.isOnlyShiftPressed() and mouseButton == MouseButton.Right and useThing:isContainer() then
		g_game.open(useThing)

		return true
	elseif lookThing and g_keyboard.isOnlyShiftPressed() and mouseButton == MouseButton.Left then
		g_game.look(lookThing)

		return true
	elseif lookThing and g_keyboard.isShiftPressed() and g_keyboard.isCtrlPressed() and mouseButton == MouseButton.Left and (gameutil.isDevServer() or g_game.isGM()) then
		g_game.inspect(lookThing)

		return true
	elseif lookThing and (g_mouse.isButtonPressed(MouseButton.Left) and mouseButton == MouseButton.Right or g_mouse.isButtonPressed(MouseButton.Right) and mouseButton == MouseButton.Left) then
		g_game.look(lookThing)

		return true
	elseif (watching and lookThing or useThing) and g_keyboard.isOnlyCtrlPressed() and (mouseButton == MouseButton.Left or mouseButton == MouseButton.Right) then
		if watching then
			g_gameActions.createWatchThingMenu(menuPosition, lookThing, creatureThing)
		else
			g_gameActions.createThingMenu(menuPosition, lookThing, useThing, creatureThing)
		end

		return true
	elseif creatureThing and not watching and g_keyboard.isAltPressed() and (mouseButton == MouseButton.Left or mouseButton == MouseButton.Right) and not creatureThing:isNpc() then
		g_game.attack(creatureThing)

		return true
	elseif creatureThing and not watching and g_keyboard.isAltPressed() and (mouseButton == MouseButton.Left or mouseButton == MouseButton.Right) and creatureThing:isNpc() then
		g_game.sendTalkNpc(creatureThing)

		return true
	end

	if not watching then
		g_localPlayer:stopAutoWalk()
	end

	if mouseButton == MouseButton.Left then
		local actionData = g_settings.getInteger("leftClickAction")

		if actionData == LeftMouseClickActions.Nothing then
			return false
		elseif actionData == LeftMouseClickActions.OrderPokemon then
			modules.game_pokemon.orderPokemon()

			return true
		elseif autoWalkPos and not g_keyboard.isAnyModifierPressed() and actionData == LeftMouseClickActions.Walk then
			emit(g_game, "onMapClick", autoWalkPos, "screen")
			g_localPlayer:autoWalk(autoWalkPos)

			return true
		end
	end

	return false
end

function g_gameActions.getThingByMousePosition(mousePosition)
	local clickedWidget = g_gameRootPanel:recursiveGetChildByPos(mousePosition, false)

	if not clickedWidget then
		return
	end

	if clickedWidget:getClassName() == "UIGameMap" then
		local tile = clickedWidget:getTile(mousePosition)

		if tile then
			local thing = tile:getTopMultiUseThing()

			if thing:isCreature() and thing:isFakeInvisible() then
				return tile:getTopUseThing()
			else
				return thing
			end
		end
	elseif clickedWidget:getClassName() == "UIItem" and not clickedWidget:isVirtual() then
		return clickedWidget:getItem()
	elseif clickedWidget:getClassName() == "UICreatureButton" then
		return clickedWidget:getCreature()
	elseif clickedWidget.pokeId then
		local pokeball = Pokeball.create()

		pokeball:setId(clickedWidget.pokeId)

		return pokeball
	end
end

function g_gameActions.getMapThingByMousePosition(mousePosition)
	local mapPanel = g_game.getMapPanel()
	local tile = mapPanel:getTile(mousePosition)

	if tile then
		return tile:getTopMultiUseThing()
	end
end

function g_gameActions.getCreatureByMousePosition(mousePosition)
	local clickedWidget = g_gameRootPanel:recursiveGetChildByPos(mousePosition, false)

	if not clickedWidget then
		return
	end

	if clickedWidget:getClassName() == "UIGameMap" then
		local tile = clickedWidget:getTile(mousePosition)

		if tile then
			local creature = tile:getTopCreature()

			if creature and not creature:isFakeInvisible() then
				return creature
			end
		end
	elseif clickedWidget:getClassName() == "UICreatureButton" then
		return clickedWidget:getCreature()
	end
end

function g_gameActions.getCreatureOrMapThingByMousePosition(mousePosition)
	local clickedWidget = g_gameRootPanel:recursiveGetChildByPos(mousePosition, false)

	if clickedWidget and clickedWidget:getClassName() == "UICreatureButton" then
		return clickedWidget:getCreature()
	else
		return g_gameActions.getMapThingByMousePosition(mousePosition)
	end
end

function g_gameActions.startsSelectThing(okCb, cancelCb, getFunc)
	if not g_ui.isMouseGrabbed() then
		p_mouseGrabberWidget:grabMouse()
		g_mouse.pushCursor("crosshair")
	elseif g_ui.getMouseReceiver() ~= p_mouseGrabberWidget then
		return
	end

	p_mouseGrabberWidget:bindMouseUp(nil, function(grabber, mousePosition, mouseButton)
		grabber:ungrabMouse()
		g_mouse.popCursor("crosshair")

		local thing

		if mouseButton ~= MouseButton.Right then
			thing = getFunc and getFunc(mousePosition) or g_gameActions.getThingByMousePosition(mousePosition)
		end

		if okCb and thing then
			okCb(thing, mousePosition)
		elseif cancelCb then
			cancelCb()
		end
	end)
end

function g_gameActions.startsSelectCreature(okCb, cancelCb)
	if not g_ui.isMouseGrabbed() then
		p_mouseGrabberWidget:grabMouse()
		g_mouse.pushCursor("crosshair")
	elseif g_ui.getMouseReceiver() ~= p_mouseGrabberWidget then
		return
	end

	p_mouseGrabberWidget:bindMouseUp(nil, function(grabber, mousePosition, mouseButton)
		grabber:ungrabMouse()
		g_mouse.popCursor("crosshair")

		local creature

		if mouseButton ~= MouseButton.Right then
			creature = g_gameActions.getCreatureByMousePosition(mousePosition)
		end

		if okCb and creature then
			okCb(creature)
		elseif cancelCb then
			cancelCb()
		end
	end)
end

function g_gameActions.startUseWith(thing)
	g_gameActions.startsSelectThing(function(atThing)
		g_gameActions.useWith(thing, atThing)
	end)
end

function g_gameActions.startTradeWith(thing)
	g_gameActions.startsSelectCreature(function(creature)
		g_game.requestTradeItem(thing, creature)
	end)
end

function g_gameActions.useWith(item, thing)
	if thing:isPokeball() then
		thing:onUseWith(item)

		return
	end

	g_game.useWith(item, thing)
end

function g_gameActions.useInventoryItemWith(itemId, thing)
	if thing:isPokeball() then
		thing:onUseInventoryItemWith(itemId)

		return
	end

	g_game.useInventoryItemWith(itemId, thing)
end
