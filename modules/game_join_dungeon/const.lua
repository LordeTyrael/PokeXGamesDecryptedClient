-- chunkname: @/assets/modules/game_join_dungeon/const.klua

HealthColorByPercent = {
	{
		percent = 70,
		color = "#ab0909"
	},
	{
		percent = 41,
		color = "#f5ce42"
	},
	{
		percent = 20,
		color = "#5f0a0a"
	},
	{
		color = "#64f064"
	}
}
BASE_HEIGHT_PLAYER = math.round(dpunittopixels("32sp"))
RankingsNameByPlace = {
	tr("First place"),
	tr("Second place"),
	tr("Third place"),
	tr("Fourth place"),
	tr("Fifth place"),
	tr("Sixth place"),
	tr("Seventh place"),
	tr("Eighth place"),
	tr("Ninth place"),
	(tr("Tenth place"))
}
EnergyItemIdByIdentifier = {
	energy_red = 3057,
	energy_blue = 859
}
RarityParticles = {
	"blue",
	"purple",
	"orange"
}
MinDifficultyPercent = 60
Opcode = AdditionalExtendedIds.JoinDungeon
LimitedRewardTypeTexts = {
	shutdown = tr("You will receive increased rewards for this item %s more times today."),
	weekly = tr("You will receive increased rewards for this item %s more times this week."),
	monthly = tr("You will receive increased rewards for this item %s more times this month.")
}
LimitedRewardTypeTextsDone = {
	shutdown = tr("You already received all extra rewards today."),
	weekly = tr("You already received all extra rewards this week."),
	monthly = tr("You already received all extra rewards this month.")
}
DifficultyIcons = {
	ultra = "images/difficulty/ultra",
	silver = "images/difficulty/silver",
	hyper = "images/difficulty/hyper",
	bronze = "images/difficulty/bronze",
	grandmaster = "images/difficulty/grandmaster",
	rookie = "images/difficulty/rookie",
	default = "images/difficulty/normal",
	ace = "images/difficulty/ace",
	diamond = "images/difficulty/diamond",
	platinum = "images/difficulty/platinum",
	gold = "images/difficulty/gold"
}
MaxInfosRewards = 6
EnergyAmount = 5
InfosCategories = {
	{
		id = "energy_blue",
		color = "#3ecbff",
		name = tr("Blue Energy")
	},
	{
		id = "energy_red",
		color = "pallet-red-idle",
		name = tr("Red Energy")
	}
}
RewardTextsByType = {
	daily = {
		text = tr("Daily"),
		tooltip = tr("You can receive rewards from this dungeon %sx per day")
	},
	weekly = {
		text = tr("Weekly"),
		tooltip = tr("You can receive rewards from this dungeon %sx per week")
	},
	monthly = {
		text = tr("Monthly"),
		tooltip = tr("You can receive rewards from this dungeon %sx per month")
	}
}
