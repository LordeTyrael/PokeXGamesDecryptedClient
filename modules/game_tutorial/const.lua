-- chunkname: @/assets/modules/game_tutorial/const.klua

tutorialsIndex = {
	tr("Basic"),
	tr("Intermediate"),
	tr("Advanced"),
	tr("Ability"),
	tr("Professions"),
	tr("Extra"),
	tr("Tournament"),
	tr("Hot Quests")
}
tutorialsInfo = {
	{
		{
			img = "imgs/b1",
			name = tr("01. Introduction"),
			text = tr("1. The Pokémon menu is where you call your Pokémon, check your status and commands.\n\n2. Your backpack is where you will store your items and Pokémon.\n\n3. Details of your character, such as your level and experience.")
		},
		{
			img = "imgs/b2",
			name = tr("02. Handling Items"),
			text = tr("To handle items, just click and hold the left mouse button and drag it to where you want, you can move items into or out of your inventory, and also collect them or throw them away.")
		},
		{
			img = "imgs/b3",
			name = tr("03. Calling Pokémon"),
			text = tr("To call your Pokémon, drag it to the Pokémon menu, then click the right mouse button on it.")
		},
		{
			img = "imgs/b4",
			name = tr("04. Attacking Enemies"),
			text = tr("To attack an enemy, just click on your target(right mouse button), after the target has been selected, your Pokémon will be attack the enemy automatically.")
		},
		{
			img = "imgs/b5",
			name = tr("05. Using Attacks"),
			text = tr("The attacks of each Pokémon are unlocked when you raises your level. To use an attack just click in their icon (left mouse button) or you can use the shortcuts 'F1, F2, F3, F4, ...'. Shortcuts can also be redefined in Hotkeys settings.")
		},
		{
			img = "imgs/b6",
			name = tr("06. Loot of Pokémon"),
			text = tr("All Pokémon after defeating may contain items to collecting them, just click on the defeated Pokémon body (right mouse button). If the option Auto-loot is enabled, the items will be collected automatically, otherwise you should drag the items you want to your backpack.")
		},
		{
			img = "imgs/b7",
			name = tr("07. Catching Pokémon"),
			text = tr("To catch a Pokémon, click in your empty Poké Balls (right mouse button), then use in a defeated Pokémon (left mouse button).\n\nIf the center of the Pokeball turns green, you have captured, turn red, the Pokémon has escaped!")
		},
		{
			img = "imgs/b8",
			name = tr("08. Healing Pokémon"),
			text = tr("To heal your injured Pokémon, It's just about go to a Pokemon Center and say 'hi' to the Nurse Joy. Heal your Pokémon has no cost.")
		},
		{
			img = "imgs/stair",
			name = tr("09. Ladders and ropes"),
			text = tr("To climb ladders or ropes, just click using the right button of the mouse on the BASE of the ladder as shown in the picture.")
		},
		{
			img = "imgs/b9",
			name = tr("10. Map"),
			text = tr("The game map can be opened with the shortcut 'Ctrl + M' or its icon.\nThe map shows important locations like cities, Pokémon Center and shops.\n\nTo see the entire map, use Ctrl + tab '.")
		},
		{
			img = "imgs/b10",
			name = tr("11. Shops"),
			text = tr("To open a shop, press 'Ctrl' and click on the NPC (right mouse button), then select the 'shop' option.\n\n")
		},
		{
			img = "imgs/b11",
			name = tr("12. Pokedéx"),
			text = tr("To unlock data from a new Pokemon, just click on the icon of the Pokedex and then use it in the Pokémon you want to collect the data (left mouse button).\n\nTo open the Pokédex repeat the same process, but use it on your character.\n\nIn Pokedex you can find many data such as level, evolution, boost, stats, attacks, skills, effectivities and curiosities.")
		},
		{
			img = "imgs/b12",
			name = tr("13. Deposit of items"),
			text = tr("The depot can be found in any Pokémon Center, to open, just click on the depot (right mouse button). In the depot you can store as many Pokémon or items you want.")
		}
	},
	{
		{
			img = "imgs/i1",
			name = tr("14. Looking items"),
			text = tr("To look something, place your mouse and press 2 buttons simultaneously.\n\nAnother way to look at something is using 'Ctrl' + right mouse button and selecting the 'look' option.\n\nLook at an item is very useful to get information about items and Pokémon, mainly to know the name of items.")
		},
		{
			img = "imgs/i2",
			name = tr("15. Changing Outfit"),
			text = tr("To change your outfit, press 'Ctrl' and click in your character(right mouse button), then select 'Set Outfit'.\n\nHint: Basic clothes are sold by NPC Cillian in Cerulean.")
		},
		{
			img = "imgs/i3",
			name = tr("16. Fishing"),
			text = tr("To fish, use the shortcut 'Ctrl + Z' and use in any lake or ocean (left button), when some Pokémon take the bait, press 'Ctrl + Z' again.\n\nNew Pokémon appear depending on the bait you use and your level of fishing.\n\nHint: Baits can be bought from NPC Guru.")
		},
		{
			img = "imgs/i4",
			name = tr("17. Pokémon Happiness"),
			text = tr("The happiness of your Pokémon is an extremely important factor. How much happier your pokémon is, stronger your attacks are, if a Pokémon is sad, his attack is much weaker than it should be.\n\nNever let your Pokémon sad. To make him happy, you should always feed him when he asks for food, he gets upset quickly.\n\nOther factors that increase the happiness of your Pokemon, you win battles and use the 'affection'.")
		},
		{
			img = "imgs/i5",
			name = tr("18. Instance Battle"),
			text = tr("Instances of battles are very important, especially for duels.\n\nOffensive: 10% extra attack, but you lose 10% of defese.\n\nBalanced: Natural strength of Pokémon\n\nDefensive: 10% of extra defense but you lose 10% of attack.")
		},
		{
			img = "imgs/i6",
			name = tr("19. Hotkeys"),
			text = tr("Here you can add new shortcuts and also place items like revive, medicine, potions, or battle commands like Pokémon moves, attacks and switch instances.")
		},
		{
			img = "imgs/i7",
			name = tr("20. Accepting Quests"),
			text = tr("To accept any basic quest is very simple, start talking with any NPC by clicking on him with the right button of your mouse, then provide help for the NPC with 'help', then accept the quest with 'yes'.\n\nWhen finished the requested task, come back to NPC and repeat the same process.\n\nQuests most complex require your own interpretation to discover the dialogue involved.")
		},
		{
			img = "imgs/i8",
			name = tr("21. Daily Quests"),
			text = tr("Daily Quests can be made every day, with rewards in Experience points, Bronze Dimensional Key and Tokens. The NPCs who provide these quests are located in TC and change their challenges every day.\n\nLeiko: Beginner Level\nMiyuki: Easy level\nAmaya:Average Level\nJunko: Hard Level\n\nTo start that quest, start talking 'hi', then accept it with a 'yes' and then say the Pokémon name and confirm with a 'yes'.")
		},
		{
			img = "imgs/i9",
			name = tr("22. Battling with NPC"),
			text = tr("To battle with against a NPC, start clicking on him with the right button of your mouse, then suggest the battle with 'battle', then accept the battle with 'yes' and select the number of Pokémon in the end.")
		},
		{
			img = "imgs/i10",
			name = tr("23. Traveling"),
			text = tr("To travel with NPC is very easy, just make the dialogue: 'hi' 'travel' 'yes'.\n\nTracey: Pallet(Kanto) to Hamlin(Orange Islands)\n\nAviator: Cerulean(Kanto) to Mandarin(Orange Islands).\n\nBetween Orange Islands there are many Nurse Joy who make routes between the islands, and also, in Kanto some places have motorcycles available.")
		},
		{
			img = "imgs/i11",
			name = tr("24. Pokémon Evolution"),
			text = tr("To evolve a Pokémon, just use one or more stones of evolution. To see which stone is required, use the Pokédex.")
		},
		{
			img = "imgs/i12",
			name = tr("25. Friend List"),
			text = tr("The friend list shows if your friends are online or offline in the game, and provides many options like private messaging or ignore.\n\nTo add a friend is very easy, just click the right button in the list, select the option to add and put the name of the player you want to add the list.")
		}
	},
	{
		{
			img = "imgs/a1",
			name = tr("26. Trade"),
			text = tr("To do a trade, press 'Ctrl' and click with the right mouse button in the item you want to change and select 'trade with', then select the player you wish to make the trade by using the left mouse button on him. (in case of multiple items, place them in a bag and change the bag).")
		},
		{
			img = "imgs/a2",
			name = tr("27. House"),
			text = tr("To buy a house, you need to have VIP account and you need to be level 30 as minimum. \n\nFirstly find a house without owner, 'look' the door of the house to check and know the price, then stand facing the door of the house and then type !buyhouse.\n\nEvery month will be charged the price of the house from your depot, otherwise you will lose your house (the items are shipped to the depot automatically). To view information about renting type !houseinfo.\n\nThe homeowner has many commands:\n!invite - To invte someone to your house.\n!viceowner - To set a second owner for the house\n!door - To define who can open a certain door (stand facing the door you want).\n!housekick player - To kick the person out of your house.\n!sellhouse player - To sell the house for any player.\n!leavehouse To leave your home.")
		},
		{
			img = "imgs/a3",
			name = tr("28. Duel"),
			text = tr("Search for the player you want to duel, press 'Ctrl' and then click with right button in the player and select 'Duel', then select the number of players and the amount of Pokémon. In case of team duels, you must first invite your team, after that invite the opposing team.\n\nTo accept a duel just press 'Ctrl' and click right button on who made the call, and select 'Accept Duel'")
		},
		{
			img = "imgs/a4",
			name = tr("29. Party and Channels"),
			text = tr("1. Private Chat Channel (to create a private channel and invite players)\n2. Game-Chats (Channel of conversation between players in the server)\n3. Trade Center (Trade channel, to buy and sell items and Pokémon)\n4. Help (Help Channel, to do questions to tutors)\n5. Tournament Channel (Channel for information about the rounds of the tournaments)\n6. Party (To create a party and split the loot with your friends. The Xp may also be shared if the level difference between players is not very large, if you do not want to share the experience, use the command !partyexp)")
		},
		{
			img = "imgs/a5",
			name = tr("30. Guild"),
			text = tr("A Guild can only be created by a player of level 80 or more, and need 2 vice-leaders. To create or join a guild is very simple, just click on the Guild button and select and follow the option you want. ")
		},
		{
			img = "imgs/a6",
			name = tr("31. TV"),
			text = tr("Every player can open his own live channel, you only need to have a TV camera that can be bought from NPC Mite.\n\nTo watch a channel, just click in one TV and select the channel you want to watch.\n\nBasic commands for the owner of the channel: !listtv and !kicktv player\nCan you buy a TV Camera by clicking with the right button of your mouse on NPC Mite and searching for it on his SHOP")
		},
		{
			img = "imgs/a7",
			name = tr("32. Video Game"),
			text = tr("Many minigames can be found in Video Games. They can be bought from NPC Mite or found in TC. To play, just use a video game (right button) and select the minigame.\n\nEach game have unique rewards.\n\n1. Christmas Puzzle\n2. Memory\n3. Minefield\n4. Zombie Snake Game\n5. Pacman Game")
		},
		{
			img = "imgs/a8",
			name = tr("33. Direction of Pokémon"),
			text = tr("To change the direction of a Pokémon is very simple and useful for duels and hunts. Just type in your Hotkeys the following commands:\n\nNorth: t1\nEast: t2\nSouth: t3\nWest: t4")
		},
		{
			img = "imgs/a9",
			name = tr("34. Changing Tokens"),
			text = tr("To change Tokens there is no requirements. Go to Shamouti, in the Brotherhood's Duelist Hall which is located to the west of the Pokemon Center.\n\nUse a 'Held Item Factory' and select the Tokens you wish to exchange.")
		},
		{
			img = "imgs/a10",
			name = tr("35. Password of depot"),
			text = tr("To set a password for your depot, press 'Ctrl' and click the right mouse button and select the 'Change Password' and set a password.\n\nEvery time you enter in the game, you must enter the password to unlock the depot, leaving your items protected in case of hack.\n\nIf you forget the password, select 'Lost Depot Password' and in 7 days if the option is not canceled, the password will be removed.")
		},
		{
			img = "imgs/a11",
			name = tr("36. Lock Anti-Hack"),
			text = tr("The lock system is perfect for those players that don't want to share or sell Pokémon. With this 'Lock' the Pokémon get stuck on your character, unable to be sold or thrown away for a certain period of time.\n\nThe number of days is set to your choice, you can choose from 1 to 90 days.\n\nTo do lock, go to NPC Yami in Saffron, place the desired Pokémon in the Pokémon menu, and do the following dialogue:\n\n'hi'   'lock'   '30'(number of days) ")
		},
		{
			img = "imgs/cla1",
			name = tr("37. Clans"),
			text = tr("From the moment the trainer reaches level 80 he shall be accepted in Pokémon Clans, divided according to the elements, where he will start at rank 1 and can reach the rank 5, following the hierarchy of the Clans, to rise in a rank within your clan you will have to follow the instructions of their mentors, these mentors will change every rank you go up. To join a clan, talk to the leader, who is in the Main Hall, you will find each clan in the TC. \n\n Every Clan has a bonus attack and defense on its elements plus a unique Pokémon, which can be acquired by NPCs clan:\n\nNaturia: Grass/Bug - Pokémon: Shiny Vileplume\nVolcanic: Fire - Pokémon: Shiny Flareon\nRaibolt: Electric - Pokémon: Shiny Jolteon\nSeavell: Water/Ice - Pokémon: Shiny Vaporeon\nWingeon: Dragon/Flying - Pokémon: Shiny Fearow\nOrebound: Rock/Ground - Pokémon: Shiny Golem\nGardestrike: Fighting/normal - Pokémon: Elite Hitmontop\nPsycraft: Psychic/Fairy - Pokémon: Shiny Hypno\nMalefic: Ghost/Poison/Dark - Pokémon: Shiny Nidoking\nIronhard: Metal/Crystal - Pokémon: Shiny Lucario")
		},
		{
			img = "imgs/a12",
			name = tr("38. Arena PxG"),
			text = tr("The Arena PxG is a common place for all servers, where you can find powerful opponents to duel. To enter the arena, just click the icon 'Arena'. \n\nYou can also join ranked duels with Honored Tokens as rewards on your source server.\n\n!duel (to join the queue and find an opponent on your level)\n!rank (with this command is possible to see Raking, you can consult your SDR and your CAP.)\n\nSDR (Solo Duel Rating) indicating your strength in ranked Duel, and it is also what defines your opponents in the arena.\n\nCAP (capacity) is how many tokens you can collect in the week, this amount may increase as its SDR increases.\n\nTable of CAPxSDR\n100 CAP = 2000 SDR\n95 CAP = 1940 SDR\n90 CAP = 1910 SDR\n85 CAP = 1880 SDR\n80 CAP = 1850 SDR\n75 CAP = 1820 SDR\n70 CAP = 1790 SDR\n65 CAP = 1760 SDR\n60 CAP = 1730 SDR\n55 CAP = 1700 SDR\n50 CAP = 1670 SDR\n45 CAP = 1640 SDR\n40 CAP = 1610 SDR\n35 CAP = 1580 SDR\n30 CAP = 1550 SDR\n25 CAP = 1520 SDR\n20 CAP = 1490 SDR\n15 CAP = 1460 SDR\n10 CAP = 1430 SDR\n5 CAP = 1400 SDR")
		}
	},
	{
		{
			img = "imgs/h1",
			name = tr("39. Moving"),
			text = tr("To move your Pokémon, open the Pokémon Window and click on icon 'Order' and then click on the floor, your Pokémon will go to the ordained place.\n\nThis command is of vital importance in duels of high level, so it is recommended to use a hotkey for it. The default is the hotkey 'button scroll mouse', just click with the 'scroll button' on the floor, your Pokémon will go to the ordained place.")
		},
		{
			img = "imgs/h2",
			name = tr("40. Cut"),
			text = tr("To cut bushes, just order a Pokémon with the ability Cut in the bush.")
		},
		{
			img = "imgs/h3",
			name = tr("41. Dig"),
			text = tr("To open closed holes, just order a Pokémon with the ability Dig in the hole.")
		},
		{
			img = "imgs/h4",
			name = tr("42. Light"),
			text = tr("To use light, just order a Pokémon with Light ability in himself.")
		},
		{
			img = "imgs/h5",
			name = tr("43. Rock Smash"),
			text = tr("To break stones, just order a Pokemon with Rock Smash ability in the stone.")
		},
		{
			img = "imgs/h6",
			name = tr("44. Headbutt"),
			text = tr("Just order a Pokémon with the ability Headbutt in big trees to find wild Pokémon.\n\nThe Pokémon you found change as your level.")
		},
		{
			img = "imgs/h7",
			name = tr("45. Ride"),
			text = tr("To ride on a Pokémon, just order a Pokémon with Ride on your character.\n\nto dismount, repeat the same process.")
		},
		{
			img = "imgs/h8",
			name = tr("46. Surf"),
			text = tr("To swim, just order a Pokémon with 'Surf' At the edge from somewhere that contains water, after that walk to the Pokémon.\n\nTo leave, repeat the same process.")
		},
		{
			img = "imgs/h9",
			name = tr("47. Fly"),
			text = tr("To fly on a Pokémon, just order a Pokémon with 'Fly' in your character.\n\nTo change your floor, use the command 'h1' to up and 'h2' to down.\n\nTo desmount, repeat the same process.")
		},
		{
			img = "imgs/h10",
			name = tr("48. Teleport"),
			text = tr("To teleport to any city you need a Pokemon with Teleport. Then type the command: 'h\"city' (placing the city name you want, ex: h\"pewter)\n\nYou can see the time left to the teleport with the command:!cd")
		},
		{
			img = "imgs/h11",
			name = tr("49. Mind Control"),
			text = tr("To control the mind of a Pokémon, just order a Pokémon with 'Control mind' in a wild Pokémon.\n\nEvery one can control different Pokémon depending on their level.")
		},
		{
			img = "imgs/h12",
			name = tr("50. Blink"),
			text = tr("When a Pokémon has Dark Portal or Blink and you order him to walk to some location, it will automatically use the Blink.")
		}
	},
	{
		{
			img = "imgs/professor",
			name = tr("51. Professor"),
			text = tr("Professor, there is no doubt about ths one being a very lucrative profession. The mentor of the professors is the Professor Elm, located in the Newbark Town at the Johto continent.\n\nThe main responsibility of a professor is to manage and guide their students in their journeys and aventures aimed leaves them stronger and experienced.\n\nProfessors are also masters in gardening arts, cultivating berries and plants, each with a different effect.\n\nWith the domain of the Alchemy, these professionals can also build Matter, a compound used to raise the boost of a Pokémon that is already 50.")
		},
		{
			img = "imgs/stylist",
			name = tr("52. Stylist"),
			text = tr("Having Shae as a mentor, Stylist is the profession that has more possibilities because you can make Outfits, Addons, furniture, toys and even useful accessories.\n\nA Stylist takes creativity, from studying and taking ideas by defeating Pokemon during the journey, which can use it to improve items made by other professions.\n\nAs an exclusivity, a designer can build diving accessories, snowboarding and sandboarding. That makes this profession one of the most desirable!\n\nYou can also cut trees to build furniture and floors, creating several market possibilities!")
		},
		{
			img = "imgs/adventurer",
			name = tr("53. Adventurer"),
			text = tr("An adventurer do not want to sit doing nothing, he want the thrill of exploring and aventure, encountering surprises along the way.\n\nTodd Snap, a famous photographer who travels the world to pursue dreams and myths is the mentor of the profession.\n\nUnlike other, the routine of an adventurer is not exact, it is a mystery, follow your item finder, maps and clues, to find treasure chests and unexplored places!")
		},
		{
			img = "imgs/engineer",
			name = tr("54. Engineer"),
			text = tr("Engineers are experts in the art of building mechanical and electronic objects, from a simple TV to a giant robot.\n\nTeaching the ancient arts, the mentor of Engineers is Kurt, notorious for his work in the creation of custom Pokeballs, with unique capabilities for capturing specific Pokemon.\n\nUsing minerals that can be found around the world, this professional can create multiple of accessories and items that make the life easier for any Trainer, either in battle or outside.")
		}
	},
	{
		{
			img = "imgs/x1",
			name = tr("55. Saffari"),
			text = tr("The Saffari Zone is located in Fuchsia, to the west of the Pokemon Center. It is a place where you can find rare Pokémon. To enter you must be Diamond Account, and it has a cost of 1000 dollars, doing the following dialogue:\n'hi' 'saffari' 'yes'\n\nYou can stay as long as you want inside the Saffari, but if you spend all Saffari Ball or if you are defeated, you will automatically be sent out of the Saffari Zone.\n\nNote: If you die on Saffari, you will not lose experience points and neither Bless.")
		},
		{
			img = "imgs/x2",
			name = tr("56. Golden Arena"),
			text = tr("The Golden Survival Arena is an event that occurs every 5 hours, where players are teleported into an arena and must survive to waves with various Pokémon and the strength of the pokemon increase in every wave.\n\nTo participate in this event you must use Meowth Coin item. This item can be obtained by buying from NPC Meowth Dealer or by dropping from Hunter Meowth.\n\nIn the event area, there are tables showing the rank of the event and the players registered in the round.\nYou can see the time left with the command:!golden")
		},
		{
			img = "imgs/x3",
			name = tr("57. Outland"),
			text = tr("Outland is a parallel world, where wild Pokémon are very powerful. Only players level 150 or more may enter in this area. There are 3 portals to outland, North, South and East.")
		},
		{
			img = "imgs/x4",
			name = tr("58. Pokémon Smeargle"),
			text = tr("Smeargle is a special Pokémon, where his only attack is Sketch. Sketch copies an attack from a Pokémon with the same force and position (If using a Sketch m1, will copie m1 attack of the desired Pokémon). To copy an attack using the Sketch follow this:\n\n1º Step: Take out the Smeargle of the Pokéball and keep in mind which attack and what Pokemon you want to copy.\n\n2º Step: Use the Sketch according to the number of attack you want to copy, if you want to copy the 'm1' use sketch 'm1'.\n\n3º Step: Click in Order button and then use in the Pokémon you want to copy the attack.\n\nAfter copying an attack, this attack will be permanently on your Smeargle, so think well before you use it.\n\nThe number of Sketch is according to the rarity of Smeargle, you can find Smeargle with 2-8 Sketch")
		},
		{
			img = "imgs/x5",
			name = tr("59. Pokémon Ditto"),
			text = tr("Ditto is a special Pokémon that has no level requirement and can be bought at Diamond Shop. The special ability of Ditto is Transform, which allow Ditto to transform into other Pokémon.\n\nTo transform Ditto, you should use the Order button in another Pokémon. If you want to reverse the transformation, use !revert.\n\nThe Shiny Ditto has better status and the time is longer than the common Ditto transformation, and can be transformed into shiny Pokemon.\n\nTo check the remaining time of transformation use the command !ditto ")
		},
		{
			img = "imgs/x6",
			name = tr("60. Boost"),
			text = tr("Boost is a method to let your Pokemon stronger. To do that, you have to finish the Gary Oak Quest.\n\nIn the lab you will find the boost machine, use it to put the Pokémon in the machine on the right, and the stones on the left of the machine and click on the central panel.\n\nTo Boost a Pokémon you use evolution stones, each Pokemon in your Pokedex has the stone that should be used and a number. This number show you when will increase the number of stones required for each boost. Ex: Boost: Water Stone (5), it means the number of stones required for boost will increase 1 stone every 5 boost.")
		},
		{
			img = "imgs/x7",
			name = tr("61. Pokémon Name"),
			text = tr("The name of the Pokémon can be defined when the boost of the pokemon reach 5 or more.\n\nTo change the name, go to NPC Shurya in Gary's Lab or in TC and do the following dialogue:\n'hi' 'change name' 'yes' 'name you want'")
		},
		{
			img = "imgs/x8",
			name = tr("62. Pokémon Aura"),
			text = tr("The Aura is an animation for when the pokémon boost reach 50. There are 3 types of aura:\n\n1. Common Aura: You can purchase a common aura in the NPC Shurya in Gary's Lab or in TC, with the following dialog:\n'hi' 'change aura' 'yes' 'name of the aura'\n\n2. Urn's Aura: Urn are items that can be get in drops in game, when used in the Pokémon, change your aura to the one contained on the Urn.\n\n3. Particle Aura: You can buy it on the diamond shop and can change it at any time with the command: !particle")
		},
		{
			img = "imgs/x9",
			name = tr("63. Pokémon Addon"),
			text = tr("Addons are clothes for Pokémon. You can find them in the Diamond Shop or in Profissions.")
		},
		{
			img = "imgs/x10",
			name = tr("64. Held Items"),
			text = tr("The Held Item is an item that a Pokémon can carry. Each held comes with a feature called Tier, which is nothing more than the level, it means, Held items with a higher tier will be better and rarer.\n\nYour Pokemon can only carry two Held Item (one with prefix 'X' and other with prefix 'Y'. It is possible to replace the Held Item in your Pokémon, but you will lose the one that is replaced.\n\nList of Held Item X:\nX-Accuracy\nX-Agility\nX-Attack\nX-Blink\nX-Block\nX-Boost\nX-Cooldown\nX-Critical\nX-Defense\nX-Elemental\nX-Experience\nX-Harden\nX-Haste\nX-Hellfire\nX-Lucky\nX-Poison\nX-Rage\nX-Return\nX-Strafe\nX-Vitality\n\nList of Held Item Y:\nY-Antiburn\nY-Antipoison\nY-Antiself\nY-Blur\nY-Control\nY-Cure\nY-Cut\nY-Dig\nY-Ghost\nY-Headbutt\nY-Light\nY-Regeneration\nY-Smash\nY-Teleport\nY-Wing")
		},
		{
			img = "imgs/x11",
			name = tr("65. Emoticons"),
			text = tr("They are small animations or memes you can do with commands.\n\nMemes:\n!troll\n!alone\n!face\n!yao\n\nEmoticons:\n!:)\n!:D\n!:(\n!:@\n!!\n!?\n!idea\n!$\n!...\n!lol\n!yes\n!no\n!go\n!:l\n!:S\n!damn\n!pikachu\n!pb\n!O.o\n!xD")
		},
		{
			img = "imgs/x12",
			name = tr("66. Taunt"),
			text = tr("Taunt is an animation that many outfits can use. The most outfits bought on the diamond shop have taunt. Some common outfits of the game also has taunt, but must be unlocked with achievements.\n\nThe command to use is !taunt")
		},
		{
			img = "imgs/x13",
			name = tr("67. Casino"),
			text = tr("The casino is located in Celadon, in it you can find the Slot Machines.")
		}
	},
	{
		{
			img = "imgs/t1",
			name = tr("68. Dates and Times"),
			text = tr("The tournament is at the Coliseum, which is located to the left of the Viridian's Pokémon Center. Tournament takes place every Saturday and Sunday, alternating modalities.\n\nSaturday\nLevel 80-119 at 03:00PM (Brazilian Time)\nLevel 120-149 at 05:00PM (Brazilian Time)\n\nSunday\nLevel 150-199 at 03:00PM (Brazilian Time)\nLevel 200-249 at 05:00PM (Brazilian Time)\nLevel 250-350 at 08:00PM (Brazilian Time) \n\nTornament 3v3\nThe 3x3 Tournament is different than others modalities, it has an arena itself and happens in different modalities and times:\n\nSaturday \nLevel 80-149 at 05:00PM (Brazilian Time) \n\nSunday \nLevel 150-249 at 03:00PM (Brazilian Time)\nLevel 250-350 at 06:00PM (Brazilian Time) ")
		},
		{
			img = "imgs/t1",
			name = tr("69. Registration"),
			text = tr("To sign up, go to NPC Tobby and do the dialogue:\n'hi' 'subscribe' 'yes'\n\nAfter subscribing, you need to create your team:\n'hi' 'create team' 'yes' 'name of the team'\nIf the tournament is in teams, you should invite your partners:\n'hi' 'invite' 'name of the player'\nTo accept an invitation from another player:\n'hi' 'accept' 'name of the leader'\n\nOther dialogues that can be used in NPC Tobby:\n'info' 'statistics' 'leave team' 'kick' 'see invites' ")
		},
		{
			img = "imgs/t1",
			name = tr("70. Info"),
			text = tr("1. When the tournament starts you can see all the battles in all arenas, which will be televised by an NPC in the arena.\n2. Only Diamond Accounts players can participate in the tournament.\n3. The rounds and tournament winners will appear in the Tournament Channel at the end of the tournament, the awards instantly appear in the Pokémon Center.\n4. If you or your team is disqualified from the tournament, the reason will appear on your Msg Box.\n5. You can see your opponent with the command:!battle")
		},
		{
			img = "imgs/t1",
			name = tr("71. Awards"),
			text = tr("The award will be some dollars and Honored Tokens or Conqueror Tokens. Just for participating the player earns tokens, so it is important to you participate, even if you don't win the battle.\n\nTournament 1v1 and 2v2:\n\nLevel 80-119: 6 Honored Token for participation and 20/16/12/8/4/2/1 Honored Token based on the position of the player in the Tournament.\nLevel 120-149: 8 Honored Token for participation and 25/20/16/12/8/5/2 Honored Token based on the position of the player in the Tournament.\nLevel 150-199: 10 Honored Token for participation and 50/40/30/25/20/15/5 Honored Token based on the position of the player in the Tournament.\nLevel 200-249: 12 Honored Token for participation and 70/60/50/40/30/20/10 Honored Token based on the position of the player in the Tournament.\nLevel 250+: 16 Conqueror Token for participation and 70/60/50/40/30/20/10 Conqueror Token based on the position of the player in the Tournament. \n\nTournament 3v3 \n\nLevel 80-199 5 Honored Token for participation and 50/40/30/25/20/15/5 Honored Token based on the position of the player in the Tournament.\n\nLevel 200+ 10 Honored Token for participation and 70/60/50/40/30/20/10 Honored Token based on the position of the player in the Tournament. \n\n*If Player level is higher than 250, he receive Conqueror Token. ")
		},
		{
			img = "imgs/t1",
			name = tr("72. Master World Arena"),
			text = tr("In the fourth week of each month there'll be a tournament between worlds with its modality varied (1vs1, 2vs2). In such global tournaments the modalities level are going to be divided in a different way, to increase the competitiveness:\n\nSaturday \nLevel 120-149 at 01:00PM (Brazilian Time). \nLevel 150-199 at 03:00PM (Brazilian Time). \nLevel 200-249 at 06:00PM (Brazilian Time). \n\nSunday \nLevel 250-299 at 01:00PM (Brazilian Time). \nLevel 300-349 at 05:00PM (Brazilian Time). \nLevel 350-400 at 08:00PM (Brazilian Time).")
		}
	},
	{
		{
			img = "imgs/z0",
			name = tr("00. Lost Chest"),
			text = tr("Level Requirement: 30-40\n\nThere are rumors that there are 4 chests around the map keeping great rewards to the brave adventurers who decide to explore the Pokémon world.\n\nThe first is located in the region of Cerulean, to the west of the city, being protected by poisonous Pokemon.\n\nThe second is in the area of Pewter, northeast of the Pokémon Center, with many pokemon type rock, earth and fighter protecting the treasure.\n\nThe third is located to the east of the abandoned town of Lavender with several pokemons Psychic-type protecting him.\n\nThe last is in the main island of Seafoam in the underground, along with several pokemons type ice and water.")
		},
		{
			img = "imgs/z1",
			name = tr("01. Team Rocket and Police"),
			text = tr("Level Requirement: 40\n\nGood guy or bad guy? It's time to decide which road you will tread in the Pokémon world. Think very carefully, because this choice has no back and determine your future. Many quests and new challenges will be enabled after your choice, maybe early to complete them yet, but do not give up, strive and win the trust of Giovanni (Rocket / Celadon) or Captain Jenny (Police / Pallet).")
		},
		{
			img = "imgs/z2",
			name = tr("02. Teacher Oak"),
			text = tr("Level Requirement: 60\n\nTeacher Oak needs you to a number of tasks, help him to open other quests and receive awesome rewards!")
		},
		{
			img = "imgs/z3",
			name = tr("03. Gary Oak"),
			text = tr("Level Requirement: 40\n\nGary Oak become a great Pokémon researcher, to help you in your research and get access to the machine boosts.")
		},
		{
			img = "imgs/z4",
			name = tr("04. Ash Ketchum"),
			text = tr("Level Requirement: 40\n\nAsh Ketchum, needs your help to investigate the Team Rocket and other mysteries that are taking place in the world! But first you must prove that you are worthy of trust.")
		},
		{
			img = "imgs/z5",
			name = tr("05. Elite Four Bruno"),
			text = tr("Level Requirement: 60\n\nBruno is a member of the Elite Four, Pokémon fighters are their specialty and he lives to train them. Recently Bruno is helping a little girl, he intends to study a rare Crystal Pokémon to find inspiration for Mateo, Marissa's brother.")
		},
		{
			img = "imgs/z6",
			name = tr("06. Elite Four Lorelei"),
			text = tr("Level Requirement: 40\n\nLorelei, is a member of the Elite Four, she is known for her logical and calculated battling, Pokémon ice style are her specialty. Recently she seeks reinforcements to clear a large fire.")
		},
		{
			img = "imgs/z7",
			name = tr("07. Elite Four Agatha"),
			text = tr("Level Requirement: 100\n\nAgatha, is a member of the Elite Four. Her specialty is ghost Pokemon, she feel a huge curiosity for any Pokémon with gruesome features. Her house was sent to another dimension by some Dark Abra, some mirrors may bring you through to this dimension, find them and help Agatha!")
		},
		{
			img = "imgs/z8",
			name = tr("08. Elite Four Lance"),
			text = tr("Level Requirement: 80\n\nLance is the Leader of the Elite Four, his specialties are Dragon Pokémon, is a big challenge for him to train and teach techniques for these peculiar types of Pokémon. Recently he's been studying a peculiar artifact: The \"Charizard Heart\", nobody known about this artifact, but it is believed that it can be found in a place with a lot of Charizards.")
		},
		{
			img = "imgs/z25",
			name = tr("09. Bill Lighthouse"),
			text = tr("Level Requirement: 80\n\nTo complete this objective, you should find Bill and help him find the mysterious Pokémon, who resides near of Cerulean. But be careful, this is not an easy journey, you definitely have to make several challenges for which you may not be prepared, good luck on your journey.")
		},
		{
			img = "imgs/z9",
			name = tr("10. Cyber World"),
			text = tr("Level Requirement: 120\n\nThe Mysterious Porygon has always been a mystery for Pokémon researchers, but now, Pokémon trainers found a way to invade the Cyber World! To enter this world you need:\n     - Scoring 38 points in Snake.\n     - Scoring 550 points in Pac-Man.")
		},
		{
			img = "imgs/z10",
			name = tr("11. Last Battle"),
			text = tr("Level Requirement: 120\n\nFinally it was time to prove if you are a Police or Rocket Elite. Invade the hideout of the Police/Rocket and beat the leader of the rival faction. Do not forget that this is the last challenge level of the factions, so be well prepared, you can take other two partners from the same faction that you're trying to complete this challenge, good luck.")
		},
		{
			img = "imgs/z11",
			name = tr("12. Pokemon League"),
			text = tr("Level Requirement: 150\n\nThe Pokémon League, a major objective of Pokémon trainers in the world, consists on defeat 8 GYM Leaders of Kanto cities, which will give you a badge if you defeat them. When you get the 8 badges, the Elite Four of Kanto will judge that you are able to enter the Pokemon League, where you will battle with the best! Prove that you are capable of defeating them for become the new Pokemon Champion!")
		},
		{
			img = "imgs/z12",
			name = tr("13. Outland Main"),
			text = tr("Level Requirement: 150\n\nVery strong and aggressive Pokémon from another dimension called Outland are trying to invade our world, GYM Leaders and legendary Pokémon Trainers are there, what are you waiting for help? Go to the mentor of your clan and offer to help in this battle!")
		},
		{
			img = "imgs/z13",
			name = tr("14. Duelist Brotherhood"),
			text = tr("Level Requirement: 100\n\nThe League of duelists is looking for Pokemon trainers strong enough to find duelists around the world and defeat them, they can reward you very well, go to Shamouti and offer your services for this brotherhood if you are interested!")
		},
		{
			img = "imgs/z14",
			name = tr("15. Moro Island"),
			text = tr("Level Requirement: 100\n\nThe main Art Attraction of Moro Island, a trophy from the Orange Islands that have more than 300 years was stolen, they suspected of the Team Rocket, but there is no certainty, can you help Officer Jenny to solve this case?")
		},
		{
			img = "imgs/z15",
			name = tr("16. Golden Island"),
			text = tr("Level Requirement: 40\n\nThe Meowth's Tribe is looking for a Pokemon trainer who can help them to realize their prophecy, it is rumored that this tribe usually reward the visitors who help a lot!")
		},
		{
			img = "imgs/z16",
			name = tr("17. Tarroco Island"),
			text = tr("Level Requirement: 60\n\nThe police captain Locker is in Tarroco Island and need strong polices for an attack on the Rocket Base")
		},
		{
			img = "imgs/z17",
			name = tr("18. Ascorbia Island"),
			text = tr("Level Requirement: 60\n\nCassidy and Butch are in Ascorbia Island planning an attack against the Police, help them if you are Rocket")
		},
		{
			img = "imgs/z18",
			name = tr("20. Firefighter"),
			text = tr("Level Requirement: 40\n\nTrain at the Fire Station, surprise Captain Aiden and his aquatic Pokémon to get a special reward.")
		},
		{
			img = "imgs/z19",
			name = tr("21. Grapefruit Island"),
			text = tr("Level Requirement: 50\n\nA giant Snorlax is eating all grapefruits from the Seven Grapefruit Islands, help the Pokémon researcher called Ruby and her biologists colleagues to prevent all fruits are eaten!")
		},
		{
			img = "imgs/z20",
			name = tr("22. Kabuto Fossil Island"),
			text = tr("Level Requirement: 100\n\nThere is someone sabotaging the scientific expedition about fossilized Kabutos, find that person and help Nurse Joy to solve the mystery behind this island!")
		},
		{
			img = "imgs/z21",
			name = tr("23. Pinkan Island"),
			text = tr("Level Requirement: 60\n\nPinkan fruit is a common fruit in this island, Pokémon who ate this fruit for a long time become permanently pink. Team Rocket is trying to steal these Pokémon, if you are Rocket you will have to help them, if you are Police try to stop them!")
		},
		{
			img = "imgs/z22",
			name = tr("24. The Mystery of Unown"),
			text = tr("Level Requirement: 120\n\nUnravel the mystery of the Unown, this is one of the biggest dreams of all the trainers from the whole world. What secrets are they trying to hide? Will you be able to solve this mystery? Start the research for truth in Mandarin, at the ancient ruins.")
		},
		{
			img = "imgs/z23",
			name = tr("25. New Island"),
			text = tr("Level Requirement: 120\n\nMewtwo is trying to dominate the world with his army of clones, try to stop him before it's too late. This quest can be repeated every month.")
		},
		{
			img = "imgs/z24",
			name = tr("26. Mewtwo The Final Battle"),
			text = tr("Level Requirement: 200\n\nMewtwo has invited only the best trainers in the world to witness his power and superiority of Pokemon clones. Will you be able to stop him? To start this quest you need to finish all the challenges of the Unown.")
		}
	}
}
categoriesColor = "white"
defaultButton = "imgs/tutorial"
specialButton = "imgs/tutorial1"
