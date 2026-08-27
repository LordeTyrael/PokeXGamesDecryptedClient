-- chunkname: @/assets/modules/gamelib/protocolgameextended.klua

AdditionalExtendedIds = {
	Guide = 199,
	Balls = 166,
	RemoveBanner = 149,
	ConditionIcons = 148,
	LugiaFortress = 147,
	Pokemon = 146,
	Party = 145,
	Nightmare = 144,
	ImprovedDuel = 143,
	Customization = 142,
	Look = 141,
	Confirmation = 140,
	PlayTutorial = 138,
	Restaurant = 137,
	House = 135,
	Outfit = 134,
	BerryInfo = 133,
	Computer = 132,
	HouseFloor = 131,
	SlotMachine = 130,
	CreatureExtendedState = 129,
	Shake = 128,
	GameCreatureOverlays = 127,
	ItemOpacity = 126,
	GameCreatureProgress = 125,
	GameCreaturePokeballs = 124,
	GameCustomNameColor = 123,
	GameAnimateWalkAlways = 122,
	Bot = 121,
	Crafting = 120,
	Flashbang = 119,
	ChangeName = 117,
	Story = 116,
	GameParticles = 115,
	Pokedex = 114,
	Arena = 113,
	GameClusterCommandResponse = 112,
	GameClusterCommand = 111,
	GameMapIcon = 110,
	GameImage = 109,
	GameOwnSummon = 108,
	GameMessageBox = 107,
	GameShop = 106,
	Diamonds = 105,
	WalkMode = 104,
	CreatureInfo = 103,
	AutoLoot = 102,
	MtSilver = 63,
	Profile = 61,
	Mail = 60,
	Collection = 59,
	GameImageOverlay = 58,
	Creature = 57,
	GamePass = 56,
	Questlog = 55,
	Management = 54,
	Notification = 53,
	NightmareGauntlet = 52,
	Cinematics = 51,
	BootstrapTour = 50,
	LoginRewards = 48,
	RecoverDeath = 47,
	Analytics = 46,
	ServerDiagnostic = 45,
	ServerTerminal = 44,
	Reconnect = 24,
	Calendar = 18,
	LocalPlayer = 8,
	UpdateInformation = 7,
	MapShader = 6,
	Particles = 5,
	Game = 4,
	Sound = 3,
	Ping = 2,
	Locale = 1,
	Activate = 0,
	Mentoring = 255,
	Safe = 254,
	Market = 253,
	Poll = 252,
	Tv = 251,
	Battlegrounds = 250,
	Tg = 249,
	Dungeon = 248,
	Picklock = 247,
	Warning = 246,
	PokeAlbum = 245,
	TunerKit = 244,
	Chronometer = 243,
	ExtGame = 242,
	Ditto = 241,
	JoinDungeon = 237,
	TalkNpc = 236,
	Crafting2 = 235,
	NpcChat = 234,
	Report = 233,
	ReportEval = 232,
	Menu = 231,
	GroupCooldown = 213,
	WorldcupAlbum = 211,
	Brotherhood = 210,
	SharedDepot = 209,
	Catch = 208,
	Tower = 207,
	Duel2 = 205,
	Duel = 204,
	Twitch = 203,
	LoginCount = 201
}

local function parseCreatureName(msg)
	local id = msg:getU32()
	local name = msg:getString()
	local creature = g_map.getCreatureById(id)

	if creature then
		creature:setName(name)
	end
end

local function parseCreatureJump(msg)
	local id = msg:getU32()
	local height = msg:getU8()
	local duration = msg:getU16()
	local creature = g_map.getCreatureById(id)

	if creature then
		if modules.game_creature and modules.game_creature.cancelMove then
			modules.game_creature.cancelMove(id)
		end

		creature:jump(height, duration)
	end
end

local function parseLoadingContainers(state)
	local player = g_game.getLocalPlayer()

	player.loadingContainers = state

	if state then
		emit(g_game, "onStartLoadingContainers")
	else
		emit(g_game, "onFinishLoadingContainers")
	end
end

local function parseCreatureMeleeAttack(msg)
	local attackerId = msg:getU32()
	local targetId = msg:getU32()

	emit(Creature, "onMeleeAttack", attackerId, targetId)
end

local function parseMapControlCreature(msg)
	local controlCid = msg:getU32()
	local canControl = true

	if not msg:eof() then
		canControl = msg:getU8() == 1
	end

	local controlCreature = controlCid > 0 and g_map.getCreatureById(controlCid)
	local mapPanel = g_game.getMapPanel()

	if controlCreature and controlCid ~= g_localPlayer:getId() then
		g_game.setCanControlCreature(canControl)
		g_game.setControl(controlCreature)
		mapPanel:followCreature(controlCreature)
	else
		g_game.setCanControlCreature(true)
		g_game.removeControl()
		mapPanel:followCreature(g_localPlayer)
	end

	emit(g_game, "onControlCreatureChange", controlCreature)
end

local function parseGameExtended(protocol, opcode, buffer)
	local msg = InputMessage.create()

	msg:setBuffer(buffer)

	local opt = msg:getU8()

	if opt == 0 then
		parseCreatureName(msg)
	elseif opt == 2 then
		parseCreatureJump(msg)
	elseif opt == 3 then
		parseLoadingContainers(true)
	elseif opt == 4 then
		parseLoadingContainers(false)
	elseif opt == 5 then
		parseCreatureMeleeAttack(msg)
	elseif opt == 6 then
		parseMapControlCreature(msg)
	end
end

local function parseSound(protocol, opcode, buffer)
	local msg = InputMessage.create()

	msg:setBuffer(buffer)

	local Channels = {
		Effects = 0,
		Environment = 2,
		Music = 1
	}
	local channel = msg:getData()

	if channel == Channels.Music then
		local musicArea = msg:getData()
	end

	local musicQueue = {}
	local count = msg:getData()

	if count > 0 then
		for i = 1, count do
			local soundName = msg:getData()
			local soundVolume = tonumber(msg:getData()) or 100

			if channel == Channels.Music or channel == Channels.Environment then
				table.insert(musicQueue, {
					name = soundName,
					volume = soundVolume / 100
				})
			else
				local duration = msg:getData()
				local pos = msg:getData()
				local translate = msg:getData()
				local playerPos = g_localPlayer:getPosition()

				if pos and playerPos and pos.x == playerPos.x and pos.y == playerPos.y then
					pos = nil
				end

				g_game.playSound(soundName, soundVolume / 100, pos, nil, duration, translate)
			end
		end
	elseif channel == Channels.Music or channel == Channels.Environment then
		g_sounds.clearMusicQueue(channel - 1)
	else
		g_game.stopSound()
	end

	if #musicQueue > 0 then
		local currentMusicQueue = g_sounds.getMusicQueue(channel - 1)
		local isEqual = true

		if #musicQueue == #currentMusicQueue then
			for _, music in ipairs(musicQueue) do
				local found = false

				for _, cMusic in ipairs(currentMusicQueue) do
					if music.name == cMusic[1] and music.volume == cMusic[2] then
						found = true

						break
					end
				end

				if not found then
					isEqual = false

					break
				end
			end
		else
			isEqual = false
		end

		if not isEqual then
			g_sounds.clearMusicQueue(channel - 1)

			for _, music in ipairs(musicQueue) do
				g_game.queueMusic(music.name, music.volume, 250, channel - 1)
			end
		end
	end
end

local function parseMapShader(protocol, opcode, buffer)
	local msg = InputMessage.create()

	msg:setBuffer(buffer)

	local params = msg:getData()

	emit(g_game, "onMapShader", params)
end

local function parseAutoLoot(protocol, opcode, buffer)
	local msg = InputMessage.create()

	msg:setBuffer(buffer)

	local params = msg:getData()

	emit(g_game, "onAutoLoot", params)
end

local function parseUpdateInformation(protocol, opcode, buffer)
	local msg = InputMessage.create()

	msg:setBuffer(buffer)

	local signature = msg:getString()
	local message = msg:getString()

	emit(g_game, "onUpdateInformation", signature, message)
end

local function parseServerTerminal(text)
	if modules.terminal and not modules.terminal.isDisabled() then
		lServer(text)
		modules.terminal.show(true)
	end
end

local function parseCreatureInfo(protocol, opcode, buffer)
	local msg = InputMessage.create()

	msg:setBuffer(buffer)

	local creatureId = msg:getData()
	local creature = g_map.getCreatureById(creatureId)
	local opt = msg:getData()

	if creature then
		if opt == 1 then
			creature.isShopable = true
		elseif type(opt) == "table" then
			emit(Creature, "onInfoUpdate", creature, opt)
		end
	else
		lError("parseCreatureInfo: invalid creature id " .. creatureId)
	end
end

local function parseWalkMode(protocol, opcode, buffer)
	local msg = InputMessage.create()

	msg:setBuffer(buffer)

	local mode = msg:getData()
	local walkOnWater = false
	local swapMovements

	if not msg:eof() then
		walkOnWater = msg:getData()
	end

	if not msg:eof() then
		swapMovements = msg:getData()
	end

	g_game.setWalkMode(mode, walkOnWater, swapMovements)
end

local function parseDiamonds(protocol, opcode, buffer)
	local msg = InputMessage.create()

	msg:setBuffer(buffer)

	local diamonds = msg:getU16()

	g_localPlayer:setDiamonds(diamonds)
end

local function parseGameShop(protocol, opcode, buffer)
	local msg = InputMessage.create()

	msg:setBuffer(buffer)

	local what = msg:getData()
	local category = msg:getString()

	emit(g_game, "onGameShop", what, category)
end

local function parseGameMessageBox(protocol, opcode, buffer)
	local msg = InputMessage.create()

	msg:setBuffer(buffer)

	local title = msg:getData()
	local message = msg:getData()

	emit(g_game, "onGameMessageBox", title, message)
end

local function parseGameOwnSummon(protocol, opcode, buffer)
	local msg = InputMessage.create()

	msg:setBuffer(buffer)

	local ownsummonid = msg:getData()
	local creature = g_map.getCreatureById(ownsummonid)

	if creature then
		creature.isOwnSummon = true
	end

	_G.g_localSummonId = ownsummonid

	emit(g_game, "onGameOwnSummon", ownsummonid)
end

local function parseGameImage(protocol, opcode, buffer)
	local msg = InputMessage.create()

	msg:setBuffer(buffer)

	local image = msg:getData()

	emit(g_game, "onGameImage", image)
end

local function parseGameMapIcon(protocol, opcode, buffer)
	local msg = InputMessage.create()

	msg:setBuffer(buffer)

	local add, pos, icon, description, color, savable = unpack(msg:getData())

	if add then
		emit(g_game, "onAddAutomapFlag", pos, icon, description, color, savable)
	else
		emit(g_game, "onRemoveAutomapFlag", pos)
	end
end

local function parseFlashbang(millis, fadeMillis, color)
	emit(g_game, "onFlashbang", millis, fadeMillis, color)
end

local function parseShake(frequency, distance, time, fade)
	g_game.getMapPanel():shake(frequency, distance, time, fade)
end

local function parseGameImageOverlay(path, opacity)
	emit(g_game, "onGameImageOverlay", path, opacity)
end

local function parseGameAnimateWalkAlways(id, animate, delay)
	local creature = g_map.getCreatureById(id)

	if creature then
		creature:setForceAnimateWalkAlways(animate, delay)
	end
end

local function parseGameCustomNameColor(id, color)
	local creature = g_map.getCreatureById(id)

	if creature then
		creature:setCustomInformationColor(color)
	end
end

local function parseGameCreatureProgress(id, duration, startTime)
	local creature = g_map.getCreatureById(id)

	if creature then
		creature:setProgressDuration(duration, startTime)
	end
end

local function parseGameItemOpacity(protocol, opcode, buffer)
	local msg = InputMessage.create()

	msg:setBuffer(buffer)

	local position = msg:getPosition()
	local stackpos = msg:getU8()
	local opacity = msg:getU8()
	local thing = g_map.getThing(position, stackpos)

	if thing and thing:isItem() then
		thing:setOpacity(opacity)
	end
end

function ProtocolGame.registerGameExtendedOpcodes()
	ProtocolGame.registerExtendedOpcode(AdditionalExtendedIds.Game, parseGameExtended)
	ProtocolGame.registerExtendedOpcode(AdditionalExtendedIds.Sound, parseSound)
	ProtocolGame.registerExtendedOpcode(AdditionalExtendedIds.MapShader, parseMapShader)
	ProtocolGame.registerExtendedOpcode(AdditionalExtendedIds.AutoLoot, parseAutoLoot)
	ProtocolGame.registerExtendedOpcode(AdditionalExtendedIds.UpdateInformation, parseUpdateInformation)
	ProtocolGame.registerExtendedOpcode(AdditionalExtendedIds.CreatureInfo, parseCreatureInfo)
	ProtocolGame.registerExtendedOpcode(AdditionalExtendedIds.WalkMode, parseWalkMode)
	ProtocolGame.registerExtendedOpcode(AdditionalExtendedIds.Diamonds, parseDiamonds)
	ProtocolGame.registerExtendedOpcode(AdditionalExtendedIds.GameShop, parseGameShop)
	ProtocolGame.registerExtendedOpcode(AdditionalExtendedIds.GameMessageBox, parseGameMessageBox)
	ProtocolGame.registerExtendedOpcode(AdditionalExtendedIds.GameOwnSummon, parseGameOwnSummon)
	ProtocolGame.registerExtendedOpcode(AdditionalExtendedIds.GameImage, parseGameImage)
	ProtocolGame.registerExtendedOpcode(AdditionalExtendedIds.GameMapIcon, parseGameMapIcon)
	ProtocolGame.registerExtendedOpcode(AdditionalExtendedIds.ItemOpacity, parseGameItemOpacity)
	g_game.handleExtended(AdditionalExtendedIds.Flashbang, parseFlashbang)
	g_game.handleExtended(AdditionalExtendedIds.ServerTerminal, parseServerTerminal)
	g_game.handleExtended(AdditionalExtendedIds.GameAnimateWalkAlways, parseGameAnimateWalkAlways)
	g_game.handleExtended(AdditionalExtendedIds.GameCustomNameColor, parseGameCustomNameColor)
	g_game.handleExtended(AdditionalExtendedIds.GameCreatureProgress, parseGameCreatureProgress)
	g_game.handleExtended(AdditionalExtendedIds.Shake, parseShake)
	g_game.handleExtended(AdditionalExtendedIds.GameImageOverlay, parseGameImageOverlay)
end

function ProtocolGame.unregisterGameExtendedOpcodes()
	ProtocolGame.unregisterExtendedOpcode(AdditionalExtendedIds.Game)
	ProtocolGame.unregisterExtendedOpcode(AdditionalExtendedIds.Sound)
	ProtocolGame.unregisterExtendedOpcode(AdditionalExtendedIds.MapShader)
	ProtocolGame.unregisterExtendedOpcode(AdditionalExtendedIds.AutoLoot)
	ProtocolGame.unregisterExtendedOpcode(AdditionalExtendedIds.UpdateInformation)
	ProtocolGame.unregisterExtendedOpcode(AdditionalExtendedIds.CreatureInfo)
	ProtocolGame.unregisterExtendedOpcode(AdditionalExtendedIds.WalkMode)
	ProtocolGame.unregisterExtendedOpcode(AdditionalExtendedIds.Diamonds)
	ProtocolGame.unregisterExtendedOpcode(AdditionalExtendedIds.GameShop)
	ProtocolGame.unregisterExtendedOpcode(AdditionalExtendedIds.GameMessageBox)
	ProtocolGame.unregisterExtendedOpcode(AdditionalExtendedIds.GameOwnSummon)
	ProtocolGame.unregisterExtendedOpcode(AdditionalExtendedIds.GameImage)
	ProtocolGame.unregisterExtendedOpcode(AdditionalExtendedIds.GameMapIcon)
	ProtocolGame.unregisterExtendedOpcode(AdditionalExtendedIds.ItemOpacity, parseGameItemOpacity)
	g_game.unhandleExtended(AdditionalExtendedIds.Flashbang, parseFlashbang)
	g_game.unhandleExtended(AdditionalExtendedIds.ServerTerminal, parseServerTerminal)
	g_game.unhandleExtended(AdditionalExtendedIds.GameAnimateWalkAlways, parseGameAnimateWalkAlways)
	g_game.unhandleExtended(AdditionalExtendedIds.GameCustomNameColor, parseGameCustomNameColor)
	g_game.unhandleExtended(AdditionalExtendedIds.GameCreatureProgress, parseGameCreatureProgress)
	g_game.unhandleExtended(AdditionalExtendedIds.Shake, parseShake)
	g_game.unhandleExtended(AdditionalExtendedIds.GameImageOverlay, parseGameImageOverlay)
end
