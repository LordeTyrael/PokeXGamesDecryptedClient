-- chunkname: @/assets/modules/game_house/const.klua

HouseExplanation = tr("- Each player can bid one house at a time until another bidder outbids them. You cannot bid on another house while your other bid is still in effect, and you cannot cancel your bid.\n- A bidder's maximum bid is confidential. Only this bidder will know the total amount they are willing to pay, and it will be shown only to them through the \"Your Bid Limit\" information.\n- The amount a player bids does not reflect the value that will be charged to purchase the house.\n- The \"Current Bid\" is the amount that will be subtracted at the end of the auction. It reflects the highest value that other players tried to bid, but they did not surpass the secret bid limit previously placed by someone else.\n- At the end of the auction, the winner might receive some of his money back to their Pokémon Center locker, depending on their secret bid limit and the value of the current bid.\n- When the secret bid limit is surpassed by another bidder, the money will be returned to their Pokémon Center locker.\n- Once you have placed the highest secret bid, it is unnecessary to be online when other bidders are bidding lower or when the auction is over.")
InviteTerms = tr("Terms of Use and Rules - Granting Access to a House<br><br>By granting access to your house to another player, you acknowledge and fully agree to the following terms:<br><br>Full owner responsibility: You are solely and fully responsible for all actions performed within your house, including those carried out by invited players, regardless of direct or indirect authorization or misuse of access.<br><br>Art. 1.x.7.1.4. The house owner is fully responsible for any irregularities occurring within the property, even if committed by invited players. Inviting others is a voluntary act and carries full risk. Violations may result in penalties, including house removal and account ban.<br><br>Shared liability of invited players: All players granted access to the house may be held responsible for violations, including direct or indirect involvement, benefit, or complicity.<br><br>Irregular item handling: It is prohibited to use the house to store, circulate, or conceal items of irregular origin, including those obtained through bots, illegal software, RMT, or any prohibited activity. Violations will result in immediate house removal and penalties for all involved parties, including owner and guests.<br><br>Currency movement (economic rule):<br>It is strictly prohibited to pick up, move, or interact with significant amounts of money placed on the ground, whether in houses or in the game world, regardless of intent. In-game currency (cash and diamonds) must be handled exclusively through the Market and official trade channels. Violations impact the game economy and may result in account suspension or termination.<br><br>Item security and assumed risk: The administration is not responsible for theft, movement, loss, or destruction of items, decorations, or resources within the house, regardless of who caused the event.<br><br>No support or intervention: The support team will not mediate disputes, will not investigate private theft claims, will not disclose technical data (including IP addresses), and will not restore items in any situation involving third-party access.<br><br>Art. 1.s.2. Support will not provide technical data for private investigations. Valuable items must be stored in depot with password and/or available protection mechanisms.<br><br>Log and tracking limitations:<br>Art. 1.s.3. PokeXGames does not maintain permanent, detailed, or retroactive tracking of item movements within houses, containers, or bags. Logs are limited to what is visible in the interface and for a restricted time.<br><br>§1. Players who wish to keep detailed records must use their own means (recordings, screenshots, etc.) at their own risk.<br>§2. By granting access to the house, the owner assumes full responsibility for any losses incurred.<br>§3. No support, investigation, or compensation will be provided for disputes between players sharing the same house.<br><br>Access management: The owner may revoke access from any player at any time using the available house management tools.<br><br>Acceptance of general rules: By proceeding, you also agree to the general [Terms of Use and Game Rules.](https://support.pokexgames.com/#/rules)")
AcceptTerms = tr("Terms of Use and Rules - Access to Third-Party House<br><br>By accepting an invitation to access another player's house, you acknowledge and fully agree to the following terms:<br><br>Revocable access and owner control: Access is granted on a temporary, personal, and revocable basis, and may be withdrawn at any time at the sole discretion of the house owner, without prior notice or justification.<br><br>Full risk over items and interactions: Any items, currency, Pokémon, or resources dropped, stored, or handled within the house may be used, moved, taken, or destroyed by the owner or authorized third parties. All risk lies solely with the user.<br><br>No support or intervention: The administration and support team do not mediate disputes, do not investigate private theft claims, do not disclose technical data (including IP addresses), and do not restore items under any circumstances involving shared houses or third-party access.<br><br>Art. 1.s. We are not responsible for theft, loans, mistaken trades, catch services, or any trust-based interaction between players. We are also not responsible for user errors, including accidental item drops. Repeated abuse of mechanics, misleading practices, or listings with disproportionately low or high values may be punished.<br><br>Art. 1.s.2. Support will not provide technical data for private investigations. Valuable items must be stored in depot with password and/or available protection mechanisms.<br><br>House owner responsibility:<br>Art. 1.x.7.1.4. The house owner is fully responsible for any irregularities occurring within the property, even if committed by invited players. Inviting others is a voluntary act and carries full risk. Violations may result in penalties, including house removal and account ban.<br><br>Shared liability of invited players: Any player granted access to the house may be held responsible and punished for violations committed within it, including direct or indirect involvement, benefit, or complicity.<br><br>Irregular item handling: Using a house to store, circulate, or conceal items of irregular origin (including bots, illegal software, RMT, or fraud) will result in immediate house removal and penalties for all involved parties, including owner and guests.Currency movement (economic rule):<br>It is strictly prohibited to pick up, move, or interact with significant amounts of money placed on the ground, whether in houses or in the game world, regardless of intent. In-game currency (cash and diamonds) must be handled exclusively through the Market and official trade channels. Violations impact the game economy and may result in account suspension or termination.<br><br>Log and tracking limitations:<br>Art. 1.s.3. PokeXGames does not maintain permanent, detailed, or retroactive tracking of item movements within houses, containers, or bags. Logs are limited to what is visible in the interface and for a restricted time.<br><br>§1. Players who wish to keep detailed records must use their own means (recordings, screenshots, etc.) at their own risk.<br>§2. By allowing access to the house, the owner assumes full responsibility for any losses incurred.<br>§3. No support, investigation, or compensation will be provided for disputes between players sharing the same house.<br><br>Access management: Users may leave the house or revoke their own access at any time, acknowledging that this does not entitle them to any restitution or compensation.<br><br>Acceptance of general rules: By proceeding, you also agree to the general [Terms of Use and Game Rules.](https://support.pokexgames.com/#/rules)")
MoneyItemId = 9290
MoneyItemCount = 25
LogsDayRange = 7
FixedPermissionsType = {
	ViewLogsPermission = 256
}
FixedAccessLevel = {
	Owner = 3,
	SubOwner = 2
}
FixedAccessType = {
	Migrated = 259,
	Pending = 258,
	Guest = 256
}
FixedAccessTypeConfig = {
	[FixedAccessType.Guest] = {
		order = 1,
		name = tr("Guest")
	},
	[FixedAccessType.Pending] = {
		order = 2,
		name = tr("Pending")
	},
	[FixedAccessType.Migrated] = {
		order = 3,
		name = tr("Migrated")
	}
}
HouseActionsPerPage = 5
HouseActions = {
	DropItem = 9,
	RemoveAccess = 8,
	EditAccess = 7,
	CreateAccess = 6,
	ChangeInviteAccess = 5,
	RevokeInvite = 4,
	CancelInvite = 3,
	DeclineInvite = 2,
	AcceptInvite = 1,
	SendInvite = 0,
	Unknown = -1,
	CloseDoor = 19,
	OpenDoor = 18,
	RemoveCollectible = 17,
	AddCollectible = 16,
	ConsumeBed = 15,
	UnpackItem = 14,
	PackItem = 13,
	InteractItem = 12,
	MoveItem = 11,
	PickItem = 10
}
HouseActionsConfig = {
	[HouseActions.Unknown] = {
		name = tr("Unknow"),
		icon = {
			color = "pallet-idle",
			source = "@FontAwesome-flat-20sp-x3f",
			tooltip = tr("Unknown action %s")
		},
		texts = {
			action = tr("Unknown action %s")
		}
	},
	[HouseActions.SendInvite] = {
		name = tr("Send Invite"),
		texts = {
			action = string.format("%s <highlight>%s</highlight>", tr("Invited"), "%s")
		}
	},
	[HouseActions.AcceptInvite] = {
		name = tr("Accept Invite"),
		texts = {
			action = string.format("<highlight>%s</highlight> %s", "%s", tr("accepted the invite"))
		}
	},
	[HouseActions.DeclineInvite] = {
		name = tr("Decline Invite"),
		texts = {
			action = string.format("<highlight>%s</highlight> %s", "%s", tr("declined the invite"))
		}
	},
	[HouseActions.CancelInvite] = {
		name = tr("Cancel Invite"),
		texts = {
			action = string.format("%s <highlight>%s</highlight>", tr("Canceled the invite to"), "%s")
		}
	},
	[HouseActions.RevokeInvite] = {
		name = tr("Revoke Invite"),
		texts = {
			action = string.format("%s <highlight>%s</highlight>", tr("Revoked invite from"), "%s"),
			revokeOwnInvite = string.format("<highlight>%s</highlight> %s", "%s", tr("revoked their own invite"))
		}
	},
	[HouseActions.ChangeInviteAccess] = {
		name = tr("Change Invite Access"),
		texts = {
			action = string.format("%s <highlight>%s</highlight>", tr("Changed access from"), "%s"),
			change = string.format("%s <highlight>%s</highlight> %s <highlight>%s</highlight>", tr("Changed access from"), "%s", tr("to"), "%s")
		}
	},
	[HouseActions.CreateAccess] = {
		name = tr("Create Access"),
		texts = {
			action = string.format("%s <highlight>%s</highlight>", tr("Created access"), "%s"),
			addPermission = string.format("%s <highlight>%s</highlight>", tr("Created access with permission to"), "%s")
		}
	},
	[HouseActions.EditAccess] = {
		name = tr("Edit Access"),
		texts = {
			action = string.format("%s <highlight>%s</highlight>", tr("Edited access"), "%s"),
			changeName = string.format("%s <highlight>%s</highlight> %s <highlight>%s</highlight>", tr("Changed access name from"), "%s", tr("to"), "%s"),
			addPermission = string.format("%s <highlight>%s</highlight>", tr("Added permission to"), "%s"),
			removePermission = string.format("%s <highlight>%s</highlight>", tr("Removed permission to"), "%s")
		}
	},
	[HouseActions.RemoveAccess] = {
		name = tr("Remove Access"),
		texts = {
			action = string.format("%s <highlight>%s</highlight>", tr("Removed access"), "%s"),
			removePermission = string.format("%s <highlight>%s</highlight>", tr("Removed access with permission to"), "%s")
		}
	},
	[HouseActions.DropItem] = {
		name = tr("Drop Item"),
		icon = {
			color = "pallet-green-idle",
			source = "@FontAwesome-flat-20sp-xf35d",
			rotation = 90,
			tooltip = tr("Drop Item")
		}
	},
	[HouseActions.PickItem] = {
		name = tr("Pick Item"),
		icon = {
			color = "pallet-red-idle",
			source = "@FontAwesome-flat-20sp-xf35d",
			rotation = 270,
			tooltip = tr("Pick Item")
		}
	},
	[HouseActions.MoveItem] = {
		name = tr("Move Item"),
		icon = {
			color = "pallet-yellow-idle",
			source = "@FontAwesome-flat-20sp-xe60a",
			tooltip = tr("Move Item")
		}
	},
	[HouseActions.InteractItem] = {
		name = tr("Interact Item"),
		icon = {
			color = "pallet-orange-idle",
			source = "@FontAwesome-flat-20sp-xf256",
			tooltip = tr("Interact with Item")
		}
	},
	[HouseActions.PackItem] = {
		name = tr("Pack Item"),
		icon = {
			color = "pallet-orange-idle",
			source = "@FontAwesome-flat-20sp-xf49a",
			tooltip = tr("Pack Item")
		}
	},
	[HouseActions.UnpackItem] = {
		name = tr("Unpack Item"),
		icon = {
			color = "pallet-orange-idle",
			source = "@FontAwesome-flat-20sp-xf49e",
			tooltip = tr("Unpack Item")
		}
	},
	[HouseActions.ConsumeBed] = {
		name = tr("Consume Bed"),
		icon = {
			color = "pallet-orange-idle",
			source = "@FontAwesome-flat-20sp-xf236",
			tooltip = tr("Consume Bed")
		}
	},
	[HouseActions.AddCollectible] = {
		name = tr("Add Collectible"),
		icon = {
			color = "pallet-green-idle",
			source = "images/add_collection",
			tooltip = tr("Add Collectible")
		}
	},
	[HouseActions.RemoveCollectible] = {
		name = tr("Remove Collectible"),
		icon = {
			color = "pallet-red-idle",
			source = "images/remove_collection",
			tooltip = tr("Remove Collectible")
		}
	},
	[HouseActions.OpenDoor] = {
		name = tr("Open Door"),
		icon = {
			color = "pallet-yellow-idle",
			source = "@FontAwesome-flat-20sp-xf52b",
			tooltip = tr("Open Door")
		}
	},
	[HouseActions.CloseDoor] = {
		name = tr("Close Door"),
		icon = {
			color = "pallet-yellow-idle",
			source = "@FontAwesome-flat-20sp-xf52a",
			tooltip = tr("Close Door")
		}
	}
}
