-- chunkname: @/assets/modules/gamelib/protocolgameext.klua

local ExtGameOpcode = AdditionalExtendedIds.ExtGame
local ExtServerOpcodes
local ExtClientOpcodes = {
	Duel = 5,
	Depot = 4,
	PokeAddons = 3,
	Guild = 2,
	Multiclient = 1
}
local ExtWindows = {
	Moves = 2,
	Menu = 0
}

local function parseReconnect(protocol, msg)
	g_loginCharacter.world_port = msg:getU16()

	local encryptedGameserverIp = msg:getString()

	if encryptedGameserverIp ~= "" then
		g_loginCharacter.encrypted_gameserver_ip = g_crypt.base64Encode(encryptedGameserverIp)
	end

	g_loginCharacter.customPort = nil
	g_loginCharacter.customEncryptedGameserverIp = nil

	modules.menu_game.relogin()
end

local function parseExtGameMessage(protocol, msg)
	local opcode = msg:getU8()
	local parseFunc = ExtServerOpcodes[opcode]

	if parseFunc then
		parseFunc(protocol, msg)
	else
		error("unknown ext game opcode " .. opcode)
	end
end

local function parseOpenWindow(protocol, msg)
	local window = msg:getU8()

	if window == ExtWindows.Menu then
		-- block empty
	elseif window == ExtWindows.Moves then
		local count = msg:getU8()
	else
		lError("parseOpenWindow: unknown window " .. window)
	end
end

local function parseCloseWindow(protocol, msg)
	local window = msg:getU8()

	if window == ExtWindows.Moves then
		emit(g_game, "onPokemonMovesClear")
	else
		lError("parseCloseWindow: unknown window " .. window)
	end
end

local function parseMovesCooldown(protocol, msg)
	local count = msg:getU8()
	local cooldowns = {}

	for i = 1, count do
		local cooldown = {}

		cooldown.moveId = msg:getU8()
		cooldown.delay = msg:getU32()
		cooldowns[i] = cooldown
	end

	emit(g_game, "onPokemonMovesCooldown", cooldowns)
end

local function parseMovesInfo(protocol, msg)
	local moves = {}
	local pokemon = msg:getString()
	local count = msg:getU8()

	for i = 1, count do
		local move = {}

		if g_game.getFeature(GameFeatures.GameItemIdU32) then
			move.activeItem = msg:getU32()
			move.inactiveItem = msg:getU32()
		else
			move.activeItem = msg:getU16()
			move.inactiveItem = msg:getU16()
		end

		move.requiredLevel = msg:getU16()
		move.name = msg:getString()
		move.word = msg:getString()
		moves[i] = move
	end

	emit(g_game, "onPokemonMovesInfo", moves, pokemon)
	parseMovesCooldown(protocol, msg)
end

local function parseGuildRank(protocol, msg)
	local rank = msg:getU8()
	local canKick = false
	local canInvite = false
	local canSeeInvites = false
	local canCancelInvite = false

	if rank == 2 then
		canKick = toboolean(msg:getU8())
		canInvite = toboolean(msg:getU8())
		canSeeInvites = toboolean(msg:getU8())
		canCancelInvite = toboolean(msg:getU8())
	end

	emit(g_game, "onGuildRank", rank)
	emit(g_game, "onGuildViceOptions", canKick, canInvite, canSeeInvites, canCancelInvite)
end

local function parseGuildEnable(protocol, msg)
	emit(g_game, "onGuildCheckShow")
end

local function parseOpenDepot(protocol, msg)
	emit(g_game, "onDepotPasswordWindow")
end

local function parseDepotState(protocol, msg)
	local state = msg:getU8()

	emit(g_game, "onDepotState", state)
end

local function parseOwnProfile(procotol, msg)
	g_localPlayer.clan = msg:getU8()
	g_localPlayer.catchesKanto = msg:getU8()
	g_localPlayer.catchesJohto = msg:getU8()
	g_localPlayer.catchesSinnoh = msg:getU8()
	g_localPlayer.catchesHoenn = msg:getU8()
	g_localPlayer.catchesUnova = msg:getU8()
	g_localPlayer.catchesKalos = msg:getU8()
	g_localPlayer.catchesAlola = msg:getU8()
	g_localPlayer.catchesGalar = msg:getU8()
	g_localPlayer.catchesPaldea = msg:getU8()
	g_localPlayer.catches = g_localPlayer.catchesKanto + g_localPlayer.catchesJohto + g_localPlayer.catchesSinnoh + g_localPlayer.catchesHoenn + g_localPlayer.catchesUnova + g_localPlayer.catchesKalos + g_localPlayer.catchesAlola + g_localPlayer.catchesGalar + g_localPlayer.catchesPaldea
	g_localPlayer.coins = msg:getU32()

	emit(g_localPlayer, "onProfileInfo")
end

ExtServerOpcodes = {
	parseOpenWindow,
	parseCloseWindow,
	[5] = parseMovesInfo,
	[6] = parseMovesCooldown,
	[7] = parseGuildRank,
	[8] = parseGuildEnable,
	[9] = parseOpenDepot,
	[16] = parseDepotState,
	[17] = parseOwnProfile
}

function ProtocolGame.registerGameExtOpcodes()
	ProtocolGame.registerOpcode(ExtGameOpcode, parseExtGameMessage)
	ProtocolGame.registerOpcode(AdditionalExtendedIds.Reconnect, parseReconnect)
end

function ProtocolGame.unregisterGameExtOpcodes()
	ProtocolGame.unregisterOpcode(ExtGameOpcode)
	ProtocolGame.unregisterOpcode(AdditionalExtendedIds.Reconnect)
end

function g_game.depotCreatePassword(new, confirm)
	local protocol = g_game.getProtocolGame()

	if not protocol then
		return
	end

	local msg = OutputMessage.create()

	msg:addU8(ExtGameOpcode)
	msg:addU8(ExtClientOpcodes.Depot)
	msg:addU8(1)
	msg:addString(new)
	msg:addString(confirm)
	protocol:send(msg)
end

function g_game.depotLostPassword()
	local protocol = g_game.getProtocolGame()

	if not protocol then
		return
	end

	local msg = OutputMessage.create()

	msg:addU8(ExtGameOpcode)
	msg:addU8(ExtClientOpcodes.Depot)
	msg:addU8(2)
	protocol:send(msg)
end

function g_game.depotChangePassword(current, new, confirm)
	local protocol = g_game.getProtocolGame()

	if not protocol then
		return
	end

	local msg = OutputMessage.create()

	msg:addU8(ExtGameOpcode)
	msg:addU8(ExtClientOpcodes.Depot)
	msg:addU8(3)
	msg:addString(current)
	msg:addString(new)
	msg:addString(confirm)
	protocol:send(msg)
end

function g_game.depotRemovePassword(current)
	local protocol = g_game.getProtocolGame()

	if not protocol then
		return
	end

	local msg = OutputMessage.create()

	msg:addU8(ExtGameOpcode)
	msg:addU8(ExtClientOpcodes.Depot)
	msg:addU8(4)
	msg:addString(current)
	protocol:send(msg)
end

function g_game.depotEnterPassword(current)
	local protocol = g_game.getProtocolGame()

	if not protocol then
		return
	end

	local msg = OutputMessage.create()

	msg:addU8(ExtGameOpcode)
	msg:addU8(ExtClientOpcodes.Depot)
	msg:addU8(5)
	msg:addString(current)
	protocol:send(msg)
end

function g_game.requestPokeAddons(current)
	local protocol = g_game.getProtocolGame()

	if not protocol then
		return
	end

	local msg = OutputMessage.create()

	msg:addU8(ExtGameOpcode)
	msg:addU8(ExtClientOpcodes.PokeAddons)
	protocol:send(msg)
end

function g_game.guildCreate(guildName, firstPlayer, secondPlayer)
	local protocol = g_game.getProtocolGame()

	if not protocol then
		return
	end

	local msg = OutputMessage.create()

	msg:addU8(ExtGameOpcode)
	msg:addU8(ExtClientOpcodes.Guild)
	msg:addU8(1)
	msg:addString(guildName)
	msg:addString(firstPlayer)
	msg:addString(secondPlayer)
	protocol:send(msg)
end

function g_game.guildLeave()
	local protocol = g_game.getProtocolGame()

	if not protocol then
		return
	end

	local msg = OutputMessage.create()

	msg:addU8(ExtGameOpcode)
	msg:addU8(ExtClientOpcodes.Guild)
	msg:addU8(2)
	protocol:send(msg)
end

function g_game.guildShowMembers()
	local protocol = g_game.getProtocolGame()

	if not protocol then
		return
	end

	local msg = OutputMessage.create()

	msg:addU8(ExtGameOpcode)
	msg:addU8(ExtClientOpcodes.Guild)
	msg:addU8(3)
	protocol:send(msg)
end

function g_game.guildJoin(guildName)
	local protocol = g_game.getProtocolGame()

	if not protocol then
		return
	end

	local msg = OutputMessage.create()

	msg:addU8(ExtGameOpcode)
	msg:addU8(ExtClientOpcodes.Guild)
	msg:addU8(4)
	msg:addString(guildName)
	protocol:send(msg)
end

function g_game.guildCheckInvites()
	local protocol = g_game.getProtocolGame()

	if not protocol then
		return
	end

	local msg = OutputMessage.create()

	msg:addU8(ExtGameOpcode)
	msg:addU8(ExtClientOpcodes.Guild)
	msg:addU8(5)
	protocol:send(msg)
end

function g_game.guildKickPlayer(playerName)
	local protocol = g_game.getProtocolGame()

	if not protocol then
		return
	end

	local msg = OutputMessage.create()

	msg:addU8(ExtGameOpcode)
	msg:addU8(ExtClientOpcodes.Guild)
	msg:addU8(6)
	msg:addString(playerName)
	protocol:send(msg)
end

function g_game.guildInvitePlayer(playerName)
	local protocol = g_game.getProtocolGame()

	if not protocol then
		return
	end

	local msg = OutputMessage.create()

	msg:addU8(ExtGameOpcode)
	msg:addU8(ExtClientOpcodes.Guild)
	msg:addU8(7)
	msg:addString(playerName)
	protocol:send(msg)
end

function g_game.guildCancelInvite(playerName)
	local protocol = g_game.getProtocolGame()

	if not protocol then
		return
	end

	local msg = OutputMessage.create()

	msg:addU8(ExtGameOpcode)
	msg:addU8(ExtClientOpcodes.Guild)
	msg:addU8(8)
	msg:addString(playerName)
	protocol:send(msg)
end

function g_game.guildShowInvites()
	local protocol = g_game.getProtocolGame()

	if not protocol then
		return
	end

	local msg = OutputMessage.create()

	msg:addU8(ExtGameOpcode)
	msg:addU8(ExtClientOpcodes.Guild)
	msg:addU8(9)
	protocol:send(msg)
end

function g_game.guildRemoveRank(rankName)
	local protocol = g_game.getProtocolGame()

	if not protocol then
		return
	end

	local msg = OutputMessage.create()

	msg:addU8(ExtGameOpcode)
	msg:addU8(ExtClientOpcodes.Guild)
	msg:addU8(10)
	msg:addString(rankName)
	protocol:send(msg)
end

function g_game.guildCreateRank(rankName)
	local protocol = g_game.getProtocolGame()

	if not protocol then
		return
	end

	local msg = OutputMessage.create()

	msg:addU8(ExtGameOpcode)
	msg:addU8(ExtClientOpcodes.Guild)
	msg:addU8(11)
	msg:addString(rankName)
	protocol:send(msg)
end

function g_game.guildShowRanks()
	local protocol = g_game.getProtocolGame()

	if not protocol then
		return
	end

	local msg = OutputMessage.create()

	msg:addU8(ExtGameOpcode)
	msg:addU8(ExtClientOpcodes.Guild)
	msg:addU8(12)
	protocol:send(msg)
end

function g_game.guildChangeRank(playerName, rankName)
	local protocol = g_game.getProtocolGame()

	if not protocol then
		return
	end

	local msg = OutputMessage.create()

	msg:addU8(ExtGameOpcode)
	msg:addU8(ExtClientOpcodes.Guild)
	msg:addU8(13)
	msg:addString(playerName)
	msg:addString(rankName)
	protocol:send(msg)
end

function g_game.guildPassLeadership(playerName)
	local protocol = g_game.getProtocolGame()

	if not protocol then
		return
	end

	local msg = OutputMessage.create()

	msg:addU8(ExtGameOpcode)
	msg:addU8(ExtClientOpcodes.Guild)
	msg:addU8(14)
	msg:addString(playerName)
	protocol:send(msg)
end

function g_game.guildDisband()
	local protocol = g_game.getProtocolGame()

	if not protocol then
		return
	end

	local msg = OutputMessage.create()

	msg:addU8(ExtGameOpcode)
	msg:addU8(ExtClientOpcodes.Guild)
	msg:addU8(15)
	protocol:send(msg)
end

function g_game.guildChangeViceOptions(canKick, canInvite, canSeeInvites, canCancelInvite)
	local protocol = g_game.getProtocolGame()

	if not protocol then
		return
	end

	local msg = OutputMessage.create()

	msg:addU8(ExtGameOpcode)
	msg:addU8(ExtClientOpcodes.Guild)
	msg:addU8(16)
	msg:addU8(canKick and 1 or 0)
	msg:addU8(canInvite and 1 or 0)
	msg:addU8(canSeeInvites and 1 or 0)
	msg:addU8(canCancelInvite and 1 or 0)
	protocol:send(msg)
	emit(g_game, "onGuildViceOptions", canKick, canInvite, canSeeInvites, canCancelInvite)
end

function g_game.guildCheck(guildName)
	local protocol = g_game.getProtocolGame()

	if not protocol then
		return
	end

	local msg = OutputMessage.create()

	msg:addU8(ExtGameOpcode)
	msg:addU8(ExtClientOpcodes.Guild)
	msg:addU8(17)
	msg:addString(guildName)
	protocol:send(msg)
end

function g_game.changeAutoLoot(enabled)
	local protocol = g_game.getProtocolGame()
	local msg = OutputMessage.create()

	msg:addData(enabled)
	protocol:sendExtendedOpcode(AdditionalExtendedIds.AutoLoot, msg:getBuffer())
end

function g_game.collectLoot()
	local protocol = g_game.getProtocolGame()
	local msg = OutputMessage.create()

	msg:addData("collect")
	protocol:sendExtendedOpcode(AdditionalExtendedIds.AutoLoot, msg:getBuffer())
end

function g_game.openNpcShop(creature)
	local protocol = g_game.getProtocolGame()

	if not protocol then
		return
	end

	local msg = OutputMessage.create()

	msg:addData(creature:getId())
	msg:addData(1)
	protocol:sendExtendedOpcode(AdditionalExtendedIds.CreatureInfo, msg:getBuffer())
end

function g_game.buyGameShop(what)
	local protocol = g_game.getProtocolGame()
	local msg = OutputMessage.create()

	msg:addData(what)
	protocol:sendExtendedOpcode(AdditionalExtendedIds.GameShop, msg:getBuffer())
end

function g_game.sendTalkNpc(creature)
	local protocol = g_game.getProtocolGame()
	local msg = OutputMessage.create()

	msg:addData(creature:getId())
	protocol:sendExtendedOpcode(AdditionalExtendedIds.TalkNpc, msg:getBuffer())
end
