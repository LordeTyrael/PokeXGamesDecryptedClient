-- chunkname: @/assets/modules/game_profile/const.klua

ClansColors = {
	"#45b828",
	"#b05a33",
	"#630580",
	"#919191",
	"#d4d015",
	"#b330ac",
	"#4f4c4f",
	"#427efa",
	"#bf1f1f",
	"#427efa",
	"#427efa",
	"#666666"
}
AVATARS_PER_PAGE = 16
BACKGROUNDS_PER_PAGE = 6
TITLES_PER_PAGE = 8
ACHIEVEMENT_POINT_ITEM_ID = 61633
TITLE_ITEM_ID = 61299
MAX_LEVEL_ITEM_ID = 61300
TALENT_POINT_ITEM_ID = 61301
OrangeOtml = OTMLNode.fromTable({
	effect = "sparkles_orange_effect"
})
AchievementsCategories = {
	{
		image = "images/achievements/general",
		category = "general",
		title = tr("General")
	},
	{
		image = "images/achievements/progress",
		category = "progress",
		title = tr("Progress")
	},
	{
		image = "images/achievements/bosses",
		category = "bosses",
		title = tr("Bosses")
	},
	{
		image = "images/achievements/brotherhood",
		category = "brotherhood",
		title = tr("Brotherhood")
	},
	{
		image = "images/achievements/capture",
		category = "capture",
		title = tr("Capture")
	},
	{
		image = "images/achievements/duel",
		category = "duel",
		title = tr("Duel")
	},
	{
		image = "images/achievements/dungeon",
		category = "dungeon",
		title = tr("Dungeon")
	},
	{
		image = "images/achievements/exploration",
		category = "exploration",
		title = tr("Exploration")
	},
	{
		image = "images/achievements/profession",
		category = "profession",
		title = tr("Profession")
	},
	{
		image = "images/achievements/quests",
		category = "quests",
		title = tr("Quests")
	}
}
AchievementNotificationTime = 10000
Opcode = AdditionalExtendedIds.Profile
ProfileInformation = {
	Fishing = 6,
	PvpScore = 5,
	OfficialLosses = 3,
	OfficialWins = 2,
	Losses = 1,
	Wins = 0
}
WeeklyImprovedExperienceTooltip = tr("Improved experience gained when over level %s. Rewards are given automatically when you gain a determined amount of experience every week.")
WeeklyImprovedExperienceRewardReceived = tr("You already received the reward for this week.")
WeeklyImprovedExperienceRewardPending = tr("You still need %s improved experience this week to receive rewards.")
ProfileInformationReverse = {}

for k, v in pairs(ProfileInformation) do
	ProfileInformationReverse[v] = k
end

ProfileProgressInfo = {
	{
		imageSource = "profile_up",
		info = "level",
		progressName = tr("Level")
	},
	{
		imageSource = "profile_catches",
		info = "catches",
		progressName = tr("Catches")
	},
	{
		progressName = "currentProfession",
		imageSource = "profile_%s",
		info = "currentProfessionSkill",
		getCurrentProfessionName = true
	},
	{
		imageSource = "profile_nightmare",
		isMinorProgress = true,
		info = "nwLevel",
		progressName = tr("Nightmare Level")
	},
	{
		imageSource = "profile_johto",
		isMinorProgress = true,
		info = "johtoLevel",
		progressName = tr("Johto Level")
	},
	{
		imageSource = "profile_achievements",
		isMinorProgress = true,
		info = "achievements",
		progressName = tr("Achievements")
	},
	{
		imageSource = "profile_avatars",
		isMinorProgress = true,
		info = "avatars",
		progressName = tr("Avatars")
	},
	{
		imageSource = "profile_backgrounds",
		isMinorProgress = true,
		info = "backgrounds",
		progressName = tr("Backgrounds")
	},
	{
		imageSource = "profile_rainbow_orbs",
		isMinorProgress = true,
		info = "rainbowOrbs",
		progressName = tr("Rainbow Orbs")
	},
	{
		imageSource = "profile_pokelog",
		isMinorProgress = true,
		info = "pokelogPoints",
		progressName = tr("Pokélog Points")
	},
	{
		imageSource = "profile_fishing",
		isMinorProgress = true,
		info = "fishing",
		progressName = tr("Fishing")
	},
	{
		imageSource = "profile_tournaments",
		isMinorProgress = true,
		info = "tournaments",
		progressName = tr("Tournaments")
	},
	{
		imageSource = "profile_official_wins",
		isMinorProgress = true,
		info = "officialWins",
		progressName = tr("Official Wins")
	},
	{
		imageSource = "profile_adventurer",
		isMinorProgress = true,
		info = "adventurer",
		progressName = tr("Adventurer")
	},
	{
		imageSource = "profile_engineer",
		isMinorProgress = true,
		info = "engineer",
		progressName = tr("Engineer")
	},
	{
		imageSource = "profile_professor",
		isMinorProgress = true,
		info = "professor",
		progressName = tr("Professor")
	},
	{
		imageSource = "profile_stylist",
		isMinorProgress = true,
		info = "stylist",
		progressName = tr("Stylist")
	}
}
BadgesTooltipByRegion = {
	kanto = {
		tr("Boulder Badge"),
		tr("Cascade Badge"),
		tr("Thunder Badge"),
		tr("Rainbow Badge"),
		tr("Marsh Badge"),
		tr("Soul Badge"),
		tr("Volcano Badge"),
		tr("Earth Badge")
	},
	johto = {
		tr("Zephyr Badge"),
		tr("Hive Badge"),
		tr("Plain Badge"),
		tr("Fog Badge"),
		tr("Storm Badge"),
		tr("Mineral Badge"),
		tr("Glacier Badge"),
		tr("Rising Badge")
	}
}
RegionNameByExpName = {
	kantoExp = "Kanto",
	johtoExp = "Johto"
}
PokelogSortPriorityException = {
	unownx = 2,
	unownw = 1
}
ConfigByBonusType = {
	exp = {
		color = "pallet-red-idle",
		text = tr("Coming soon.")
	},
	loot = {
		color = "pallet-green-idle",
		text = tr("Coming soon.")
	},
	catch = {
		color = "pallet-blue-idle",
		text = tr("Coming soon.")
	},
	charm = {
		color = "pallet-pink-idle",
		text = tr("<highlight>&currentBonus&</highlight> rare attraction that results in <highlight>+&currentBonusPercentage&%</highlight> rare Pokémon chance."),
		noBonusText = tr("You have no bonus.")
	}
}
