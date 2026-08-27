-- chunkname: @/assets/modules/game_crafting/const.klua

CRAFT_ANIM_SIZE = math.round(dpunittopixels("32sp"))
MATERIAL_ITEM_SIZE = math.round(dpunittopixels("24sp") + math.round(dpunittopixels("1sp")) * 2)
MATERIAL_PANEL_DEFAULT_COLUMNS = 9
MATERIAL_PANEL_DEFAULT_ROWS = 2
MATERIAL_PANEL_DEFAULT_ITEMS = MATERIAL_PANEL_DEFAULT_ROWS * MATERIAL_PANEL_DEFAULT_COLUMNS
MATERIAL_PANEL_WIDTH = MATERIAL_ITEM_SIZE * MATERIAL_PANEL_DEFAULT_COLUMNS + 1
MATERIAL_PANEL_HEIGHT = MATERIAL_ITEM_SIZE * MATERIAL_PANEL_DEFAULT_ROWS + 1
MATERIAL_TITLE_HEIGHT = math.ceil(dpunittopixels("2em"))
ROW_PADDING = math.round(dpunittopixels("5sp"))
ROW_HEIGHT_OFF = ROW_PADDING * 2 + MATERIAL_PANEL_HEIGHT + CRAFT_ANIM_SIZE + math.round(dpunittopixels("25sp"))
ROW_HEIGHT_ON = ROW_HEIGHT_OFF
ProfessionNames = {
	[0] = tr("None"),
	tr("Engineer"),
	tr("Stylist"),
	tr("Adventurer"),
	(tr("Professor"))
}
SpecializationNames = {
	[0] = tr("None"),
	tr("Hacker"),
	tr("Mechanic"),
	tr("Decorator"),
	tr("Designer"),
	tr("Archeologist"),
	tr("Cook"),
	tr("Alchemist"),
	(tr("Academic"))
}
OriginalSpecializationNames = {
	[0] = "None",
	"Hacker",
	"Mechanic",
	"Decorator",
	"Designer",
	"Archeologist",
	"Cook",
	"Alchemist",
	"Academic"
}
OriginalProfessionNames = {
	[0] = "none",
	"engineer",
	"stylist",
	"adventurer",
	"professor"
}
ProfessionImages = {
	[0] = "none",
	"engineer",
	"stylist",
	"adventurer",
	"professor"
}
RankNames = {
	"E",
	"D",
	"C",
	"B",
	"A",
	"S"
}
GenericRanks = {
	S = "Rank S",
	C = "Rank C",
	A = "Rank A",
	B = "Rank B",
	D = "Rank D",
	E = "Rank E"
}
TooltipByLimitType = {
	daily = tr("This item can be crafted %s times per day."),
	weekly = tr("This item can be crafted %s times per week."),
	monthly = tr("This item can be crafted %s times per month.")
}
