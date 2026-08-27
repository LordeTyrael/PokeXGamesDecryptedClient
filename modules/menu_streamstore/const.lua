-- chunkname: @/assets/modules/menu_streamstore/const.klua

SYSTEM_INFORMATION_TEXT = tr("Link your Twitch account to your PokeXGames account to start earning points automatically by watching partnered creators. Streams that grant points are listed in the \"Watch\" tab of the client. These points can be exchanged for exclusive rewards in the store.<br/><br/>Periodically, the store will go through a reset. When that happens, all accumulated points will be wiped, and the items available in the store may be replaced with new rewards. Important: your progress related to Stream Chests will not be affected. This means both your Stream Chests opening progress and the rewards obtained from them will remain exactly as they were before the reset.<br/><br/>Each account has a weekly score that grants points while watching valid streams - you can check your remaining score time by hovering over the clock icon in the interface. While you still have score time available, you'll earn increased points per minute. Once that weekly score runs out, you'll start earning at the reduced rate.<br/><br/>If there's an active event, you'll earn extra points specifically from the event while watching streams. However, even with the event bonus, the points you earn will still be at the reduced rate once your weekly score runs out.<br/><br/>The next store and points reset will happen on %s.<br/><br/>For every %s spent watching valid streams, you will earn %s points while the weekly bonus is active. After that, you will receive %s point for every %s spent.")
SYSTEM_INFORMATION_TEXT_EVENT_COMPLEMENT = tr("With the %s event currently active, you'll also receive an extra %s points during that time.")
SYSTEM_INFORMATION_TEXT_VIP_WARNING = tr("Remember, only VIP accounts are eligible to earn points through the Stream Drops system.")
CHEST_DETAILS_TEXT = tr("During this season, you can use your Stream Points to open Stream Chests. These virtual containers include a range of in-game items, from common to legendary.<br/><br/>By opening %s chests, you will unlock an exclusive reward. This reward can also be obtained earlier through random chance. The system tracks your progress automatically throughout the period.")
SEASON_WIKI_LINK = "https://wiki.pokexgames.com/index.php/Stream_Drops"
CONFIG_BY_RARITY = {
	{
		color = "pallet-idle",
		jumps = 1,
		name = tr("Common"),
		imagePath = {
			unique = "/assets/images_ui/game/reward_unique_gray",
			default = "/assets/images_ui/game/reward_gray"
		}
	},
	{
		color = "pallet-green-idle",
		jumps = 1,
		name = tr("Uncommon"),
		imagePath = {
			unique = "/assets/images_ui/game/reward_unique_green",
			default = "/assets/images_ui/game/reward_green"
		}
	},
	{
		color = "pallet-blue-idle",
		jumps = 2,
		name = tr("Rare"),
		imagePath = {
			unique = "/assets/images_ui/game/reward_unique",
			default = "/assets/images_ui/game/reward"
		}
	},
	{
		color = "pallet-purple-idle",
		jumps = 2,
		name = tr("Epic"),
		imagePath = {
			unique = "/assets/images_ui/game/reward_unique_purple",
			default = "/assets/images_ui/game/reward_purple"
		}
	},
	{
		color = "pallet-yellow-idle",
		jumps = 3,
		name = tr("Legendary"),
		imagePath = {
			unique = "/assets/images_ui/game/reward_unique_yellow",
			default = "/assets/images_ui/game/reward_yellow"
		}
	}
}
SEASON_ID = 1
