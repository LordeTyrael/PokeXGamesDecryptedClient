-- chunkname: @/assets/modules/discord/discord.klua

local p_appId = "589305775747497984"

function init()
	if gameutil.isDevServer() then
		return
	end

	g_discord.init(p_appId, false)
	g_discord.updatePresence("")

	e_guarder = guarder.new()

	e_guarder:connect(g_game, "onGameStart", onGameStart)
	e_guarder:connect(g_game, "onGameEnd", onGameEnd)
	e_guarder:connect(LocalPlayer, "onProfileInfo", onProfileInfo)
end

function terminate()
	if gameutil.isDevServer() then
		return
	end

	g_discord.terminate()
	e_guarder:destroy()
end

function onGameStart()
	onProfileInfo(g_localPlayer)
end

function onGameEnd()
	g_discord.updatePresence("")
end

function onProfileInfo(player)
	local state = string.format("Online: %s (%s)", player:getName(), string.capitalize(g_game.getWorldName()))

	g_discord.updatePresence(state)
end
