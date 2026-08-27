-- chunkname: @/assets/modules/game_questlog/const.klua

MessageByPeriodicType = {
	weekly = tr("This task is available weekly and resets every Monday."),
	daily = tr("This task is available daily and resets every day."),
	monthly = tr("This task is available monthly and resets every day 1 of the month.")
}
CategoriesSortOrder = {
	guide = 2,
	journey = 1,
	uncategorized = 7,
	task = 6,
	adventure = 5,
	periodic = 4,
	side = 3
}
CategoriesAssets = {
	journey = {
		header = "images/categories/journey_header",
		backgroundColor = "pallet-yellow-idle",
		name = tr("Journey Quests"),
		infoText = tr("Journey Quests: Adventures that uncover each region's story and lead to meaningful rewards.")
	},
	guide = {
		fade = "images/categories/guide_fade",
		header = "images/categories/guide_header",
		backgroundColor = "#FF5087",
		name = tr("Guide Quests"),
		infoText = tr("Guide Quests: Quests that introduce important mechanics and guide your progression.")
	},
	side = {
		fade = "images/categories/side_fade",
		header = "images/categories/side_header",
		backgroundColor = "pallet-orange-idle",
		name = tr("Side Quests"),
		infoText = tr("Side Quests: Adventures that expand the world with optional stories and challenges.")
	},
	periodic = {
		fade = "images/categories/periodic_fade",
		header = "images/categories/periodic_header",
		backgroundColor = "#7942E7",
		name = tr("Periodic Tasks"),
		infoText = tr("Periodic Tasks: Recurring activities that can be completed regularly for rewards.")
	},
	adventure = {
		fade = "images/categories/adventure_fade",
		header = "images/categories/adventure_header",
		backgroundColor = "#2FB743",
		name = tr("Adventure Tasks"),
		infoText = tr("Adventure Tasks: Objectives that involve multiple steps and small-scale adventures.")
	},
	task = {
		fade = "images/categories/task_fade",
		header = "images/categories/task_header",
		backgroundColor = "pallet-blue-idle",
		name = tr("Tasks"),
		infoText = tr("Tasks: Short objectives focused on quick and straightforward completion.")
	},
	uncategorized = {
		fade = "images/categories/uncategorized_fade",
		header = "images/categories/uncategorized_header",
		backgroundColor = "pallet-gray-idle",
		name = tr("Uncategorized"),
		infoText = tr("Uncategorized: Quests that are not yet associated with any quest entry. They may be reviewed and categorized in the future.")
	}
}
MoneyItemIdsValue = {
	[2152] = 1,
	[2160] = 100,
	[9290] = 10000
}
