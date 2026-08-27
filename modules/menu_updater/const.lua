-- chunkname: @/assets/modules/menu_updater/const.klua

UPDATER_HOSTS = {
	"asset-na.hopto.me",
	"asset-sa.hopto.me",
	"asset-eu.hopto.me",
	"asset-as.hopto.me",
	"asset-sa.sytes.net",
	"asset-eu.sytes.net",
	"asset-as.sytes.net",
	"asset-na.sytes.net"
}
UPDATER_PORT = 4541
CLIENT_PATH = g_app.isMobile() and "/downloaded" or "/"

local branch

if g_app.hasStartupOption("-branch") then
	branch = g_app.getStartupOption("-branch")
end

if branch then
	CLIENT_REPO = "pxgmeclient-" .. branch
else
	CLIENT_REPO = "pxgmeclient"
end
