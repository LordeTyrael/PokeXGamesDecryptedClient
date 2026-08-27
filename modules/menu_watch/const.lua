-- chunkname: @/assets/modules/menu_watch/const.klua

CHANNEL_LOAD_DELAY = 500
CHANNEL_LOAD_INTERVAL = 125
CHANNEL_LOAD_MAX_TRIES = 3
CHANNEL_LOAD_RETRY_DELAY = 500
CHANNEL_MAP_CACHE_TIME = 60000
MAX_CHANNELS_PREVIEW = g_app.isMobile() and 4 or 8
MAX_LOAD_TRIES = 3
LOAD_REQUEST_INTERVAL = 500
REFRESH_REQUEST_INTERVAL = 10
AUTO_REFRESH_INTERVAL = 60
MAX_STREAMS_PREVIEW = 4
WAITING_LINK_ACCOUNT_MESSAGE = tr("Please link your Twitch account on the redirected website. Once you're done, close this message and we'll link your account here as well.")
LOGIN_SITE_LINK = "https://support.pokexgames.com/#/login"
STREAM_IMAGE_WIDTH = 400
STREAM_IMAGE_HEIGHT = 185

if gameutil.isDevServer() then
	LOGIN_SITE_LINK = "https://pxg-newts.hopto.me:4000/#/login"
end
