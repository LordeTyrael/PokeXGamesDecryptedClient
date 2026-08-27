-- chunkname: @/assets/modules/gamelib/game.klua

function g_game.resetGameStates()
	g_game.doWalk = g_game.walk
	g_game.canControlCurrentCreature = nil
end

function g_game.openHelp()
	local helpChannel = 9

	if g_game.getProtocolVersion() <= 810 then
		helpChannel = 8
	end

	modules.game_console.addChannelInRequestedList(helpChannel)
	g_game.joinChannel(helpChannel)
end

function g_game.gotoPosition(pos)
	g_game.talk(string.format("/gotoxy %d %d %d", pos.x, pos.y, pos.z))
end

local MenuExtended = AdditionalExtendedIds.Menu
local PokeOutfitExtended = AdditionalExtendedIds.Outfit

function g_game.useThingMenu(thing, args)
	local position = thing:getPosition()

	position.stackpos = thing:getStackPos()

	g_game.sendExtended(MenuExtended, position, args)
end

function g_game.selectOutfit()
	g_game.sendExtended(PokeOutfitExtended, "selector")
end

local NpcBlackList = {
	"Nurse Chansey",
	"Nurse Blissey",
	"Buck's Claydol"
}

function g_game.talkToNearestNpc()
	local possibleNpcs = {}
	local controllingCreature = g_game.getControllingCreature() or g_localPlayer
	local creatures = g_map.getSpectatorsInRange(controllingCreature:getPosition(), false, 3, 3)

	for _, creature in ipairs(creatures) do
		if creature ~= controllingCreature and creature:isNpc() and not creature:isFakeInvisible() and not table.contains(NpcBlackList, creature:getName()) then
			table.insert(possibleNpcs, {
				creature = creature,
				distance = controllingCreature:getDistance(creature:getPosition()),
				talkPriority = creature:getTalkPriority()
			})
		end
	end

	if #possibleNpcs > 0 then
		table.sort(possibleNpcs, function(a, b)
			local aTalkPriority = a.talkPriority
			local bTalkPriority = b.talkPriority

			if aTalkPriority ~= bTalkPriority then
				return bTalkPriority < aTalkPriority
			end

			return a.distance < b.distance
		end)
		g_game.sendTalkNpc(possibleNpcs[1].creature)
	else
		modules.game_textmessage.displayFailureMessage(tr("No near NPC to start a conversation with."))
	end
end

function g_game.getMapPanel()
	return g_game.isWatching() and g_gameWatchMapPanel or g_gameMapPanel
end

function g_game.getRootPanel()
	return g_game.isWatching() and g_gameWatchRootPanel or g_gameRootPanel
end

function g_game.isArenaServer()
	return g_game.arenaServer
end

function g_game.isTgServer()
	return g_game.getWorldName():utf8lower() == "tg"
end

function g_game.setIsArenaServer(arena)
	g_game.arenaServer = arena
end

function g_game.canControlCreature()
	return g_game.canControlCurrentCreature ~= false
end

function g_game.setCanControlCreature(canControl)
	g_game.canControlCurrentCreature = canControl
end

function g_game.inspect(thing)
	modules.game_look.requestInspect(thing)
end
