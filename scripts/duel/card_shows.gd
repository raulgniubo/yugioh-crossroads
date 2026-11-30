class_name CardShows
extends RefCounted
## (0.88.0) The look of several hundred more well-known Spells and Traps. StrikeFx has the set
## pieces made one by one for the most famous cards (Mirror Force, Magic Cylinder...); this is the
## next ring out: each card here has its own two colours and one of twenty-three short pieces,
## by what the card does. Every piece is made of the shapes the table already has (rings, pillars,
## ribbons, bursts), is over in about a second, leaves nothing behind and has its sound.
##   draw    0 a fan of light from the Deck to the hand      1 the pot: a crown opens on the Deck
##   revive  0 a pillar out of the Graveyard                 1 a halo comes down over it
##   bury    a card of light sinks into the Graveyard
##   search  0 a ring sweeps the Deck and one light leaves   1 a beacon in the sky
##   call    a gate opens on your side of the field
##   fuse    a whirl of the card's two colours
##   equip   0 a blade comes down   1 an aura climbs   2 plates of armour close round it
##   weaken  0 a veil falls   1 rings bind it   2 a hand of light reaches across
##   counter 0 a seal is stamped over their side             1 a wall stands before yours
##   strike  0 lightning  1 a blast  2 two cuts  3 a light from the sky  4 a gale  5 the floor opens
## The pieces that land on one card (equip, weaken, strike) come in two beats: the card gathers
## its light where it was played (play), and it lands on the card it was aimed at (play_on).

## card name, lower case -> [piece, style, colour A, colour B]
const TABLE := {
	"different dimension capsule": ["bury", 0, "b06bff", "ffd76a"],
	"dragon ravine": ["bury", 0, "5ab8ff", "8a4dff"],
	"foolish burial": ["bury", 0, "8a4dff", "2a0a4a"],
	"foolish burial goods": ["bury", 0, "8a4dff", "6dff9a"],
	"gold sarcophagus": ["bury", 0, "ffd76a", "5a3a1a"],
	"magical stone excavation": ["bury", 0, "c9a76a", "5ab8ff"],
	"needlebug nest": ["bury", 0, "c9a76a", "8a4dff"],
	"a hero emerges": ["call", 0, "ff5a3c", "5ab8ff"],
	"a hero lives": ["call", 0, "ff5a3c", "ffd76a"],
	"advanced ritual art": ["call", 0, "5a9eff", "ffd76a"],
	"ancient rules": ["call", 0, "c9a76a", "ffd76a"],
	"assault mode activate": ["call", 0, "ff5a3c", "ffd76a"],
	"black luster ritual": ["call", 0, "ffd76a", "2a2a4a"],
	"call of the mummy": ["call", 0, "c9a76a", "6dff9a"],
	"cyber repair plant": ["call", 0, "9fe8ff", "6dff9a"],
	"dark magic curtain": ["call", 0, "8a4dff", "ff3a3a"],
	"destiny signal": ["call", 0, "5a6aff", "101830"],
	"double summon": ["call", 0, "ffd76a", "6dff9a"],
	"emergency teleport": ["call", 0, "ff8ad8", "6dff9a"],
	"hero signal": ["call", 0, "ffd76a", "101830"],
	"inferno reckless summon": ["call", 0, "ff5a3c", "8a4dff"],
	"last will": ["call", 0, "c0c8ff", "8a4dff"],
	"level up!": ["call", 0, "ffd76a", "ff5a3c"],
	"machine duplication": ["call", 0, "9aa0b8", "6fd0ff"],
	"monster gate": ["call", 0, "b06bff", "ffd76a"],
	"one for one": ["call", 0, "ffd76a", "6dff9a"],
	"rank-up-magic astral force": ["call", 0, "9fe8ff", "ffd76a"],
	"rank-up-magic barian's force": ["call", 0, "ff3a5a", "101020"],
	"rank-up-magic numeron force": ["call", 0, "ffd76a", "5a6aff"],
	"reasoning": ["call", 0, "5ab8ff", "ffd76a"],
	"shien's smoke signal": ["call", 0, "c9783e", "ff5a3c"],
	"summoner's art": ["call", 0, "ffd76a", "b06bff"],
	"the flute of summoning dragon": ["call", 0, "ffd76a", "5ab8ff"],
	"the flute of summoning kuriboh": ["call", 0, "c9783e", "ffd76a"],
	"ties of the brethren": ["call", 0, "ffd76a", "ff8a3a"],
	"ultimate offering": ["call", 0, "ff3a3a", "ffd76a"],
	"unexpected dai": ["call", 0, "c9a76a", "ffd76a"],
	"where arf thou?": ["call", 0, "ffd76a", "c9783e"],
	"black horn of heaven": ["counter", 0, "8a4dff", "101020"],
	"champion's vigilance": ["counter", 0, "ffd76a", "ffffff"],
	"cursed seal of the forbidden spell": ["counter", 0, "8a4dff", "ff3a3a"],
	"dark bribe": ["counter", 0, "8a4dff", "ffd76a"],
	"dark illusion": ["counter", 0, "8a4dff", "b06bff"],
	"divine punishment": ["counter", 0, "fff6a0", "ffffff"],
	"divine wrath": ["counter", 0, "fff6a0", "ffffff"],
	"evenly matched": ["counter", 0, "ffe9a8", "9aa0b8"],
	"forced back": ["counter", 0, "5aff8a", "dff2ff"],
	"goblin out of the frying pan": ["counter", 0, "6dff9a", "ff5a3c"],
	"horn of heaven": ["counter", 0, "ffe9a8", "ffffff"],
	"infinite impermanence": ["counter", 0, "c0c8ff", "5ad0ff"],
	"magic drain": ["counter", 0, "5ab8ff", "b06bff"],
	"magic jammer": ["counter", 0, "b06bff", "ffd76a"],
	"malfunction": ["counter", 0, "ff3a8a", "9aa0b8"],
	"nature's reflection": ["counter", 0, "6dff9a", "ffe9a8"],
	"pulling the rug": ["counter", 0, "c9a76a", "ff3a3a"],
	"red reboot": ["counter", 0, "ff3a3a", "101020"],
	"remote revenge": ["counter", 0, "ff3a3a", "9aa0b8"],
	"riryoku field": ["counter", 0, "b06bff", "5ab8ff"],
	"seven tools of the bandit": ["counter", 0, "ffd76a", "9aa0b8"],
	"spell vanishing": ["counter", 0, "5ab8ff", "ffffff"],
	"stardust re-spark": ["counter", 0, "dff2ff", "9fe8ff"],
	"starlight road": ["counter", 0, "dff2ff", "9fe8ff"],
	"the huge revolution is over": ["counter", 0, "ff3a3a", "ffd76a"],
	"trap jammer": ["counter", 0, "ff3a8a", "ffd76a"],
	"trap stun": ["counter", 0, "ff3a8a", "fff6a0"],
	"vanity's call": ["counter", 0, "c0c8ff", "101020"],
	"astral barrier": ["counter", 1, "5a6aff", "dff2ff"],
	"attack reflector unit": ["counter", 1, "9fe8ff", "ffd76a"],
	"black feather beacon": ["counter", 1, "101020", "ff3a3a"],
	"blackwing - backlash": ["counter", 1, "101020", "5a6aff"],
	"defense draw": ["counter", 1, "5ab8ff", "6dff9a"],
	"dimensional barrier": ["counter", 1, "b06bff", "5ad0ff"],
	"fake feather": ["counter", 1, "101020", "8a4dff"],
	"half unbreak": ["counter", 1, "ffd76a", "5a6aff"],
	"hallowed life barrier": ["counter", 1, "ffe9a8", "ffffff"],
	"hero barrier": ["counter", 1, "5ab8ff", "ffd76a"],
	"interdimensional matter transporter": ["counter", 1, "b06bff", "5ad0ff"],
	"kaiser colosseum": ["counter", 1, "c9a76a", "ffd76a"],
	"magical arm shield": ["counter", 1, "9aa0b8", "b06bff"],
	"mirror wall": ["counter", 1, "c0c8ff", "5ab8ff"],
	"my body as a shield": ["counter", 1, "ffd76a", "ff3a3a"],
	"photon generator unit": ["counter", 1, "9fe8ff", "ffffff"],
	"rainbow life": ["counter", 1, "ff9ad5", "6dff9a"],
	"ray of hope": ["counter", 1, "ffe9a8", "ffffff"],
	"scrap-iron scarecrow": ["counter", 1, "9aa0b8", "ffd76a"],
	"shift": ["counter", 1, "5ab8ff", "ffd76a"],
	"spell shield type-8": ["counter", 1, "5ab8ff", "b06bff"],
	"spirit barrier": ["counter", 1, "c0c8ff", "5ab8ff"],
	"synchro barrier": ["counter", 1, "dff2ff", "5ab8ff"],
	"tornado wall": ["counter", 1, "5ab8ff", "dff2ff"],
	"wall of revealing light": ["counter", 1, "fff6a0", "ffffff"],
	"allure of darkness": ["draw", 0, "8a4dff", "2a0a4a"],
	"card of demise": ["draw", 0, "ff3a3a", "101010"],
	"cards of consonance": ["draw", 0, "ffd76a", "ff8a3a"],
	"dark factory of mass production": ["draw", 0, "8a8a9a", "6dff9a"],
	"dark world dealings": ["draw", 0, "8a4dff", "6dff9a"],
	"destiny draw": ["draw", 0, "5a6aff", "c0c8ff"],
	"good goblin housekeeping": ["draw", 0, "6dff9a", "ffd76a"],
	"hand destruction": ["draw", 0, "ff5a3c", "6dff9a"],
	"legacy of yata-garasu": ["draw", 0, "5a6aff", "101030"],
	"magical mallet": ["draw", 0, "ffd76a", "c9783e"],
	"painful choice": ["draw", 0, "ff5a3c", "ffd76a"],
	"solemn wishes": ["draw", 0, "fff6d6", "6dff9a"],
	"supply squad": ["draw", 0, "6dff9a", "5ab8ff"],
	"trade-in": ["draw", 0, "5ab8ff", "dff2ff"],
	"upstart goblin": ["draw", 0, "6dff9a", "c9ff6a"],
	"accumulated fortune": ["draw", 1, "ffd76a", "6dff9a"],
	"cup of ace": ["draw", 1, "ffd76a", "ffffff"],
	"jar of greed": ["draw", 1, "6dff9a", "3aa86a"],
	"pot of avarice": ["draw", 1, "c9ff6a", "8a4dff"],
	"pot of desires": ["draw", 1, "ff4a8a", "6dff9a"],
	"pot of duality": ["draw", 1, "6dff9a", "ffd76a"],
	"pot of extravagance": ["draw", 1, "ffd76a", "ff4a8a"],
	"pot of prosperity": ["draw", 1, "ffd76a", "6dff9a"],
	"reckless greed": ["draw", 1, "ff8a3a", "6dff9a"],
	"shard of greed": ["draw", 1, "6dff9a", "ffd76a"],
	"axe of despair": ["equip", 0, "ff3a3a", "5a3a1a"],
	"beast fangs": ["equip", 0, "c9783e", "ffd76a"],
	"big bang shot": ["equip", 0, "ff5a3c", "ffd76a"],
	"blast with chain": ["equip", 0, "ff5a3c", "9aa0b8"],
	"bubble shuffle": ["equip", 0, "5ab8ff", "dff2ff"],
	"butterfly dagger - elma": ["equip", 0, "ff9ad5", "dff2ff"],
	"divine sword - phoenix blade": ["equip", 0, "ff8a3a", "ffd76a"],
	"edge hammer": ["equip", 0, "c9783e", "ffd76a"],
	"fairy meteor crush": ["equip", 0, "ff9ad5", "ffd76a"],
	"feather shot": ["equip", 0, "5aff8a", "ffffff"],
	"forbidden lance": ["equip", 0, "ffe9a8", "ffffff"],
	"fusion sword murasame blade": ["equip", 0, "dff2ff", "5ab8ff"],
	"gravity axe - grarl": ["equip", 0, "c9a76a", "9aa0b8"],
	"horn of the unicorn": ["equip", 0, "ffffff", "ffd76a"],
	"junk barrage": ["equip", 0, "ff8a3a", "9aa0b8"],
	"kunai with chain": ["equip", 0, "9aa0b8", "ffd76a"],
	"legendary sword": ["equip", 0, "dff2ff", "ffd76a"],
	"lightning blade": ["equip", 0, "fff6a0", "5ab8ff"],
	"lucky iron axe": ["equip", 0, "ffd76a", "9aa0b8"],
	"rod of silence - kay'est": ["equip", 0, "5ab8ff", "dff2ff"],
	"shooting star bow - ceal": ["equip", 0, "dff2ff", "ff9ad5"],
	"silver bow and arrow": ["equip", 0, "dff2ff", "ffd76a"],
	"spark blaster": ["equip", 0, "fff6a0", "5ab8ff"],
	"sword of deep-seated": ["equip", 0, "8a4dff", "c0c8ff"],
	"twin swords of flashing light - tryce": ["equip", 0, "fff6a0", "dff2ff"],
	"wicked-breaking flamberge - baou": ["equip", 0, "ff5a3c", "8a4dff"],
	"battle waltz": ["equip", 1, "ff9ad5", "ffd76a"],
	"black pendant": ["equip", 1, "8a4dff", "101020"],
	"book of secret arts": ["equip", 1, "b06bff", "5ab8ff"],
	"double or nothing!": ["equip", 1, "ffd76a", "ffffff"],
	"dragon treasure": ["equip", 1, "5ab8ff", "ffd76a"],
	"ego boost": ["equip", 1, "ffd76a", "ff5a3c"],
	"elf's light": ["equip", 1, "6dff9a", "ffe9a8"],
	"gust fan": ["equip", 1, "5aff8a", "dff2ff"],
	"h - heated heart": ["equip", 1, "ff5a3c", "ffd76a"],
	"heart of clear water": ["equip", 1, "5ab8ff", "dff2ff"],
	"mage power": ["equip", 1, "b06bff", "ffd76a"],
	"malevolent nuzzler": ["equip", 1, "8a4dff", "ff3a8a"],
	"mask of brutality": ["equip", 1, "8a4dff", "ff3a3a"],
	"megamorph": ["equip", 1, "ffd76a", "ff5a3c"],
	"mist body": ["equip", 1, "c0c8ff", "9fe8ff"],
	"reinforcements": ["equip", 1, "ffd76a", "c9783e"],
	"ribbon of rebirth": ["equip", 1, "ff9ad5", "ffd76a"],
	"rising energy": ["equip", 1, "ffd76a", "ff5a3c"],
	"rush recklessly": ["equip", 1, "ff8a3a", "ffd76a"],
	"salamandra": ["equip", 1, "ff5a3c", "ffb03a"],
	"skill successor": ["equip", 1, "ffd76a", "b06bff"],
	"stim-pack": ["equip", 1, "6dff9a", "ff5a3c"],
	"synchro boost": ["equip", 1, "9fe8ff", "ffd76a"],
	"united we stand": ["equip", 1, "ffd76a", "ff8a3a"],
	"xyz energy": ["equip", 1, "ffd76a", "5a6aff"],
	"assault armor": ["equip", 2, "ff5a3c", "9aa0b8"],
	"bashing shield": ["equip", 2, "9aa0b8", "ffd76a"],
	"castle walls": ["equip", 2, "c9a76a", "9aa0b8"],
	"cyber shield": ["equip", 2, "ff9ad5", "c0c8d8"],
	"forbidden dress": ["equip", 2, "ff9ad5", "ffffff"],
	"limiter overload": ["equip", 2, "ff5a3c", "9aa0b8"],
	"metalmorph": ["equip", 2, "c0c8d8", "6fd0ff"],
	"moon mirror shield": ["equip", 2, "dff2ff", "ffd76a"],
	"steel shell": ["equip", 2, "5ab8ff", "9aa0b8"],
	"the reliable guardian": ["equip", 2, "9aa0b8", "5ab8ff"],
	"chain material": ["fuse", 0, "b06bff", "9aa0b8"],
	"cybernetic fusion support": ["fuse", 0, "9fe8ff", "b06bff"],
	"dark fusion": ["fuse", 0, "8a4dff", "ff3a3a"],
	"dragon's mirror": ["fuse", 0, "5ab8ff", "b06bff"],
	"fusion gate": ["fuse", 0, "b06bff", "5ad0ff"],
	"fusion recovery": ["fuse", 0, "b06bff", "ffd76a"],
	"fusion sage": ["fuse", 0, "b06bff", "6dff9a"],
	"future fusion": ["fuse", 0, "9fe8ff", "b06bff"],
	"instant fusion": ["fuse", 0, "b06bff", "ff9a3c"],
	"miracle fusion": ["fuse", 0, "5aff8a", "ffd76a"],
	"miracle synchro fusion": ["fuse", 0, "dff2ff", "b06bff"],
	"overload fusion": ["fuse", 0, "8a4dff", "9fe8ff"],
	"autonomous action unit": ["revive", 0, "6fd0ff", "ffd76a"],
	"back to the front": ["revive", 0, "ffd76a", "ff5a3c"],
	"birthright": ["revive", 0, "ffd76a", "ff8a3a"],
	"burial from a different dimension": ["revive", 0, "b06bff", "2a0a4a"],
	"dark eruption": ["revive", 0, "8a4dff", "ff5a3c"],
	"limit reverse": ["revive", 0, "b06bff", "ffd76a"],
	"monster reincarnation": ["revive", 0, "6dff9a", "ffd76a"],
	"oasis of dragon souls": ["revive", 0, "5ab8ff", "ffd76a"],
	"return from the different dimension": ["revive", 0, "b06bff", "5ad0ff"],
	"rope of life": ["revive", 0, "ffd76a", "c9783e"],
	"silent doom": ["revive", 0, "9aa0b8", "5a6aff"],
	"soul resurrection": ["revive", 0, "c0c8ff", "ffd76a"],
	"swing of memories": ["revive", 0, "ffd76a", "c9783e"],
	"the warrior returning alive": ["revive", 0, "ffd76a", "c9783e"],
	"wicked rebirth": ["revive", 0, "8a4dff", "ff3a3a"],
	"book of life": ["revive", 1, "6dff9a", "ffe9a8"],
	"descending lost star": ["revive", 1, "dff2ff", "5ab8ff"],
	"graceful revival": ["revive", 1, "ffe9a8", "ffffff"],
	"miracle's wake": ["revive", 1, "ffe9a8", "ff9ad5"],
	"pyramid of light": ["revive", 1, "ffe9a8", "5ab8ff"],
	"soul charge": ["revive", 1, "9fe8ff", "ffd76a"],
	"stardust shimmer": ["revive", 1, "dff2ff", "9fe8ff"],
	"symbol of heritage": ["revive", 1, "ffd76a", "ffffff"],
	"xyz reborn": ["revive", 1, "ffd76a", "5a6aff"],
	"black whirlwind": ["search", 0, "101020", "8a4dff"],
	"charge of the light brigade": ["search", 0, "ffe9a8", "ffffff"],
	"cyber emergency": ["search", 0, "9fe8ff", "dff2ff"],
	"e - emergency call": ["search", 0, "ff5a3c", "5ab8ff"],
	"fire formation - tenki": ["search", 0, "ff5a3c", "ffd76a"],
	"gladiator proving ground": ["search", 0, "ffd76a", "c9783e"],
	"reinforcement of the army": ["search", 0, "ffd76a", "ff5a3c"],
	"sage's stone": ["search", 0, "b06bff", "ff8ad8"],
	"terraforming": ["search", 0, "6dff9a", "5ab8ff"],
	"tuning": ["search", 0, "9fe8ff", "6dff9a"],
	"galaxy expedition": ["search", 1, "5ad0ff", "101040"],
	"photon veil": ["search", 1, "dff2ff", "5ad0ff"],
	"diffusion wave-motion": ["strike", 0, "b06bff", "ff8ad8"],
	"galaxy storm": ["strike", 0, "5ad0ff", "101040"],
	"paralyzing chain": ["strike", 0, "9aa0b8", "fff6a0"],
	"wave-motion cannon": ["strike", 0, "9fe8ff", "ff5a3c"],
	"barrel behind the door": ["strike", 1, "9aa0b8", "ffd76a"],
	"blaze accelerator": ["strike", 1, "ff5a3c", "9aa0b8"],
	"burst return": ["strike", 1, "ff5a3c", "ffd76a"],
	"ceasefire": ["strike", 1, "ffd76a", "9aa0b8"],
	"cemetary bomb": ["strike", 1, "8a4dff", "ff5a3c"],
	"chain strike": ["strike", 1, "ff5a3c", "9aa0b8"],
	"crimson fire": ["strike", 1, "ff3a3a", "ffb03a"],
	"dark burning attack": ["strike", 1, "ff8ad8", "b06bff"],
	"dark burning magic": ["strike", 1, "ff8ad8", "5a1ad0"],
	"dark magic twin burst": ["strike", 1, "b06bff", "ff8ad8"],
	"detonate": ["strike", 1, "c9783e", "ff5a3c"],
	"dragon's gunfire": ["strike", 1, "ff5a3c", "ffd76a"],
	"dragon's rage": ["strike", 1, "ff5a3c", "8a4dff"],
	"red screen": ["strike", 1, "ff3a3a", "ff8a3a"],
	"secret barrel": ["strike", 1, "9aa0b8", "ff5a3c"],
	"widespread ruin": ["strike", 1, "ff5a3c", "ffb03a"],
	"card of sacrifice": ["strike", 2, "ff3a3a", "ffd76a"],
	"half or nothing": ["strike", 2, "ff3a3a", "9aa0b8"],
	"karma cut": ["strike", 2, "b06bff", "5ad0ff"],
	"nobleman of crossout": ["strike", 2, "ffd76a", "dff2ff"],
	"nobleman of extermination": ["strike", 2, "ffd76a", "ff3a3a"],
	"r - righteous justice": ["strike", 2, "ffd76a", "ff5a3c"],
	"scrubbed raid": ["strike", 2, "9aa0b8", "5ab8ff"],
	"shield crush": ["strike", 2, "ff5a3c", "9aa0b8"],
	"spell shattering arrow": ["strike", 2, "ffd76a", "b06bff"],
	"synchro strike": ["strike", 2, "9fe8ff", "ffd76a"],
	"dedication through light and darkness": ["strike", 3, "ffe9a8", "8a4dff"],
	"magic formula": ["strike", 3, "b06bff", "ffd76a"],
	"nex": ["strike", 3, "9fe8ff", "ffd76a"],
	"o - oversoul": ["strike", 3, "ff5a3c", "ffd76a"],
	"soul taker": ["strike", 3, "8a4dff", "6dff9a"],
	"stamping destruction": ["strike", 3, "5ab8ff", "c9a76a"],
	"transcendent wings": ["strike", 3, "ffe9a8", "ffffff"],
	"tribute to the doomed": ["strike", 3, "c9a76a", "8a4dff"],
	"blustering winds": ["strike", 4, "5aff8a", "dff2ff"],
	"earthbound whirlwind": ["strike", 4, "8a4dff", "ff8a3a"],
	"gift card": ["strike", 4, "ff9ad5", "6dff9a"],
	"icarus attack": ["strike", 4, "5aff8a", "ffffff"],
	"minor goblin official": ["strike", 4, "6dff9a", "ffd76a"],
	"ojama delta hurricane!!": ["strike", 4, "ffd76a", "6dff9a"],
	"xyz gift": ["strike", 4, "ffd76a", "6dff9a"],
	"chain destruction": ["strike", 5, "9aa0b8", "ff3a3a"],
	"clock tower prison": ["strike", 5, "5a6aff", "ffd76a"],
	"contact out": ["strike", 5, "9fe8ff", "b06bff"],
	"cost down": ["strike", 5, "6dff9a", "ffd76a"],
	"d - chain": ["strike", 5, "5a6aff", "9aa0b8"],
	"d - time": ["strike", 5, "5a6aff", "c0c8ff"],
	"dark core": ["strike", 5, "8a4dff", "101020"],
	"dimension wall": ["strike", 5, "b06bff", "5ad0ff"],
	"elemental recharge": ["strike", 5, "6dff9a", "ffd76a"],
	"gaia power": ["strike", 5, "c9a76a", "ffd76a"],
	"graverobber": ["strike", 5, "8a4dff", "ffd76a"],
	"malevolent catastrophe": ["strike", 5, "8a4dff", "ff3a3a"],
	"michizure": ["strike", 5, "8a4dff", "9aa0b8"],
	"monster recovery": ["strike", 5, "5ab8ff", "6dff9a"],
	"multiply": ["strike", 5, "c9783e", "ffd76a"],
	"neo space": ["strike", 5, "9fe8ff", "ff9ad5"],
	"ojamagic": ["strike", 5, "ffd76a", "6dff9a"],
	"question": ["strike", 5, "5ab8ff", "ffd76a"],
	"ring of defense": ["strike", 5, "9fe8ff", "ffd76a"],
	"skyscraper": ["strike", 5, "5ab8ff", "ffd76a"],
	"soul release": ["strike", 5, "c0c8ff", "5ad0ff"],
	"urgent tuning": ["strike", 5, "9fe8ff", "ffd76a"],
	"burden of the mighty": ["weaken", 0, "8a4dff", "c9a76a"],
	"dark renewal": ["weaken", 0, "8a4dff", "ffd76a"],
	"forbidden chalice": ["weaken", 0, "ffe9a8", "8a4dff"],
	"half shut": ["weaken", 0, "9aa0b8", "5ab8ff"],
	"lightforce sword": ["weaken", 0, "fff6a0", "ffffff"],
	"mirage of nightmare": ["weaken", 0, "8a4dff", "6dff9a"],
	"reverse trap": ["weaken", 0, "b06bff", "ff3a8a"],
	"riryoku": ["weaken", 0, "b06bff", "ffd76a"],
	"shadow of eyes": ["weaken", 0, "ff3a8a", "101020"],
	"staunch defender": ["weaken", 0, "ffd76a", "5ab8ff"],
	"vengeful bog spirit": ["weaken", 0, "6a8a5a", "8a4dff"],
	"xyz veil": ["weaken", 0, "ffd76a", "5a6aff"],
	"mark of the rose": ["weaken", 1, "ff3a8a", "6dff9a"],
	"mask of the accursed": ["weaken", 1, "8a4dff", "ff3a3a"],
	"nightmare wheel": ["weaken", 1, "8a4dff", "9aa0b8"],
	"nightmare's steelcage": ["weaken", 1, "9aa0b8", "8a4dff"],
	"pole position": ["weaken", 1, "ff5a3c", "9aa0b8"],
	"seed of deception": ["weaken", 1, "6dff9a", "8a4dff"],
	"spiritual earth art - kurogane": ["weaken", 1, "c9a76a", "ffd76a"],
	"stumbling": ["weaken", 1, "c9a76a", "9aa0b8"],
	"swords of concealing light": ["weaken", 1, "8a4dff", "101020"],
	"thorn of malice": ["weaken", 1, "6dff9a", "ff3a8a"],
	"time seal": ["weaken", 1, "5ab8ff", "c0c8ff"],
	"windstorm of etaqua": ["weaken", 1, "5aff8a", "dff2ff"],
	"wonder clover": ["weaken", 1, "6dff9a", "ffd76a"],
	"zero gravity": ["weaken", 1, "5a6aff", "dff2ff"],
	"battle mania": ["weaken", 2, "ff3a3a", "ff8a3a"],
	"confiscation": ["weaken", 2, "8a4dff", "ffd76a"],
	"creature swap": ["weaken", 2, "6dff9a", "b06bff"],
	"dark designator": ["weaken", 2, "8a4dff", "ff3a8a"],
	"delinquent duo": ["weaken", 2, "ff3a3a", "8a4dff"],
	"drop off": ["weaken", 2, "8a4dff", "9aa0b8"],
	"exchange": ["weaken", 2, "6dff9a", "b06bff"],
	"fairy box": ["weaken", 2, "ff9ad5", "ffd76a"],
	"final attack orders": ["weaken", 2, "ff3a3a", "ffd76a"],
	"graceful dice": ["weaken", 2, "ffe9a8", "5ab8ff"],
	"magical hats": ["weaken", 2, "b06bff", "101020"],
	"mind crush": ["weaken", 2, "b06bff", "ff3a8a"],
	"mystic box": ["weaken", 2, "b06bff", "ffd76a"],
	"ojama trio": ["weaken", 2, "ffd76a", "6dff9a"],
	"roulette spider": ["weaken", 2, "ff3a3a", "101020"],
	"skull dice": ["weaken", 2, "8a4dff", "ff3a3a"],
	"soul exchange": ["weaken", 2, "8a4dff", "5ab8ff"],
	"the forceful sentry": ["weaken", 2, "9aa0b8", "ffd76a"],
	"tragedy": ["weaken", 2, "8a4dff", "5ab8ff"],
	"trap dustshoot": ["weaken", 2, "c9a76a", "8a4dff"],
}
const AIMED := ["equip", "weaken", "strike"]


static func has(n: String) -> bool:
	return TABLE.has(n)


static func aims(n: String) -> bool:
	return TABLE.has(n) and str(TABLE[n][0]) in AIMED


static func _floor(v: Vector3) -> Vector3:
	return Vector3(v.x, 0.03, v.z)


## A colour bright enough to be seen as light. (0.89.0: the pieces are drawn by adding light, and a
## card whose colours are dark, black feathers, a black horn, drew next to nothing.)
static func _vis(col: Color) -> Color:
	var l := col.get_luminance()
	return col if l >= 0.4 else col.lerp(Color(0.8, 0.82, 1.0), clampf((0.4 - l) * 1.6, 0.0, 0.75))


## What every piece that lands on a card has under it, so none of them is a faint line: the card
## lights up and a ring runs out from it.
static func _land(board: Node3D, f: Vector3, a: Color, b: Color, strong: bool) -> void:
	DuelFx.glow(board, f + Vector3(0, 0.6, 0), a, 2.0 if strong else 1.4, 0.5, 0.9)
	DuelFx.ring(board, f, b, 0.25, 1.9 if strong else 1.4, 0.5, 0.06, 0.0, 3.0)
	DuelFx.glyph(board, f, a, 0.85, 0.8, {"rings": 1, "ticks": 20, "star": 3 if strong else 0, "energy": 2.6})


static func _snd(name: String, db := -4.0, pitch := 1.0) -> void:
	StrikeFx._snd(name, db, pitch)


## The card is activated. `p` is who played it. Returns whether it had a look.
static func play(board: Node3D, n: String, p: int, ctx := {}) -> bool:
	PerfJournal.mark("card show " + n)
	if not TABLE.has(n):
		return false
	var spec: Array = TABLE[n]
	var kind := str(spec[0])
	var style := int(spec[1])
	var a := _vis(Color(str(spec[2])))
	var b := _vis(Color(str(spec[3])))
	var o := 1 - p
	var mine: Vector3 = _floor(board.monster_zone_pos(p, 2))
	var theirs: Vector3 = _floor(board.monster_zone_pos(o, 2))
	var deck: Vector3 = _floor(board.deck_pos(p))
	var gy: Vector3 = _floor(board.gy_pos(p))
	var hand: Vector3 = board.hand_pos(p)
	var up := Vector3(0, 1, 0)
	match kind:
		"draw":
			if style == 0:
				# A fan of light leaves the Deck for the hand, three bands one after another.
				for k in 3:
					ElementFx._later(board, k * 0.09, func():
						ElementFx.ribbon(board, deck + up * 0.5, hand + Vector3((k - 1) * 0.5, 0.2, 0), 3, a, b, 0.22, 0.3, {"arc": 0.9, "hold": 0.04, "fade": 0.22})
						DuelFx.ring(board, deck, a, 0.2, 0.75 + k * 0.2, 0.35, 0.045))
				DuelFx.glow(board, deck + up * 0.4, a, 1.3, 0.4)
				ElementFx._later(board, 0.42, func(): DuelFx.sparks(board, hand + up * 0.2, b, 18, 3.2, 0.7, 0.6, -5.0, 0.045))
				_snd("draw", -2.0)
				_snd("sparkle", -8.0, 1.25)
			else:
				# The pot: a crown of light opens on the Deck and its coins fly up.
				ElementFx.crown(board, deck, a, b, 0.55, 1.1, 0.75, 12.0)
				DuelFx.glyph(board, deck, a, 0.7, 0.9, {"rings": 2, "ticks": 24, "star": 0})
				DuelFx.sparks(board, deck + up * 0.3, b, 26, 4.2, 1.2, 0.8, -8.0, 0.055)
				ElementFx._later(board, 0.25, func(): ElementFx.ribbon(board, deck + up * 0.9, hand + up * 0.2, 3, b, a, 0.3, 0.3, {"arc": 0.7, "fade": 0.25}))
				_snd("coin", -4.0, 0.85)
				_snd("draw", -5.0)
		"revive":
			if style == 0:
				# A pillar stands in the Graveyard and what was lost climbs it.
				DuelFx.pillar(board, gy, a, 0.5, 5.5, 0.85)
				DuelFx.glyph(board, gy, b, 0.8, 1.0, {"rings": 2, "ticks": 30, "star": 4})
				for k in 3:
					DuelFx.ring(board, gy + up * (0.2 + k * 0.5), a, 0.25, 0.8, 0.5, 0.04, k * 0.1)
				DuelFx.embers(board, gy, b, 0.5, 22, 1.0, 2.6, 0.055)
				ElementFx._later(board, 0.4, func(): ElementFx.ribbon(board, gy + up * 1.6, mine + up * 0.4, 3, a, b, 0.3, 0.32, {"arc": 1.1, "fade": 0.3}))
				ElementFx.light(board, gy + up * 0.8, a, 2.2, 0.8)
				_snd("gone_rise", -5.0, 1.1)
				_snd("special", -7.0, 0.8)
			else:
				# A halo comes down over the Graveyard, a soft column of light stands under it, and
				# what was lost goes up it as sparks.
				DuelFx.pillar(board, gy, a, 0.8, 4.2, 0.95, 0.0, 1.5)
				for k in 3:
					DuelFx.ring(board, gy + up * (2.2 - k * 0.7), b, 1.3 - k * 0.2, 0.6, 0.4, 0.045, k * 0.1)
				DuelFx.glow(board, gy + up * 0.7, a, 1.8, 0.7, 0.6)
				DuelFx.embers(board, gy, b, 0.6, 26, 1.1, 3.0, 0.055)
				ElementFx._later(board, 0.45, func(): ElementFx.ribbon(board, gy + up * 1.6, mine + up * 0.4, 3, b, a, 0.26, 0.3, {"arc": 1.0, "fade": 0.3}))
				_snd("heal", -4.0, 0.9)
				_snd("flutter", -6.0)
		"bury":
			# A card of light drops from the Deck into the Graveyard, and the floor closes over it.
			ElementFx.ribbon(board, deck + up * 0.8, gy + up * 0.1, 4, a, b, 0.3, 0.3, {"arc": 0.8, "fade": 0.25})
			DuelFx.glow(board, deck + up * 0.8, a.lightened(0.4), 1.1, 0.35, 0.7)
			ElementFx._later(board, 0.28, func():
				DuelFx.glow(board, gy + up * 0.5, a.lightened(0.45), 1.3, 0.45, 0.6)
				DuelFx.ring(board, gy, a.lightened(0.5), 0.2, 1.0, 0.4, 0.05)
				DuelFx.pit(board, gy, 0.75, 0.7)
				DuelFx.ring(board, gy, a, 1.1, 0.25, 0.45, 0.05)
				ElementFx.puff(board, gy + up * 0.4, 4, a, b, 1.3, 0.6, -0.3))
			_snd("gone_sink", -5.0)
		"search":
			if style == 0:
				# A ring sweeps down over the Deck, finds its card, and one light leaves for the hand.
				for k in 3:
					DuelFx.ring(board, deck + up * (1.4 - k * 0.55), a, 0.75, 0.55, 0.3, 0.035, k * 0.08)
				DuelFx.glyph(board, deck, a, 0.75, 0.9, {"rings": 1, "ticks": 40, "star": 0, "dash": 6})
				DuelFx.pillar(board, deck, a, 0.4, 2.6, 0.6, 0.0, 2.0)
				ElementFx._later(board, 0.3, func():
					DuelFx.glow(board, deck + up * 0.5, b, 1.0, 0.35, 0.8)
					ElementFx.ribbon(board, deck + up * 0.5, hand + up * 0.2, 3, b, a, 0.2, 0.28, {"arc": 1.0, "fade": 0.22}))
				ElementFx._later(board, 0.62, func(): DuelFx.sparks(board, hand + up * 0.2, b, 14, 2.6, 0.6, 0.5, -4.0, 0.045))
				_snd("pickup", -3.0)
				_snd("sparkle", -9.0, 1.4)
			else:
				# A beacon: a thin light goes up from your side and opens into a sign in the sky.
				DuelFx.pillar(board, mine, a, 0.16, 7.0, 0.9)
				ElementFx._later(board, 0.2, func():
					DuelFx.glow(board, mine + up * 4.2, a, 3.2, 0.8, 0.9, 3.0, true)
					DuelFx.spiral(board, mine + up * 4.2, a, b, 1.6, 0.8, {"flat": false, "arms": 4, "twist": 2.0}))
				ElementFx._later(board, 0.5, func(): ElementFx.ribbon(board, mine + up * 4.0, deck + up * 0.4, 3, b, a, 0.28, 0.3, {"fade": 0.25}))
				DuelFx.ring(board, mine, a, 0.3, 1.5, 0.5, 0.05)
				_snd("bell", -6.0, 1.2)
				_snd("special", -6.0)
		"call":
			# A gate opens on your side: its circle writes itself, a pillar answers, and it is there.
			DuelFx.glyph(board, mine, a, 1.15, 1.1, {"rings": 3, "ticks": 36, "star": 5})
			DuelFx.spiral(board, mine + up * 0.02, a, b, 1.0, 0.9, {"arms": 3, "twist": 4.0, "hole": 0.15})
			ElementFx._later(board, 0.3, func():
				DuelFx.pillar(board, mine, b, 0.55, 5.0, 0.6)
				DuelFx.rays(board, mine, a, 2.0, 0.4, 20)
				DuelFx.sparks(board, mine + up * 0.3, b, 24, 4.5, 0.9, 0.7, -7.0, 0.05))
			ElementFx.light(board, mine + up * 0.8, a, 2.0, 0.8)
			_snd("special", -3.0)
			_snd("charge", -8.0, 1.2)
		"fuse":
			# The whirl of a Fusion, in this card's own two colours.
			board._swirl(mine + up * 0.8, a)
			board._swirl(mine + up * 0.8, b)
			board._vortex(mine + up * 0.8, a)
			DuelFx.spiral(board, mine, a, b, 1.5, 1.0, {"arms": 2, "twist": 6.0})
			ElementFx._later(board, 0.55, func():
				DuelFx.glow(board, mine + up * 0.8, b, 2.4, 0.4, 1.0)
				DuelFx.ring(board, mine, b, 0.3, 2.0, 0.45, 0.06))
			_snd("fusion", -3.0)
		"equip":
			# (first beat: the card gathers its light over your side; it lands in play_on)
			DuelFx.glow(board, mine + up * 1.6, a, 1.2, 0.55, 0.7)
			DuelFx.ring(board, mine + up * 1.6, b, 0.9, 0.2, 0.4, 0.04)
			DuelFx.sparks(board, mine + up * 1.6, a, 12, 1.6, 0.2, 0.5, 0.0, 0.04)
			_snd("charge", -9.0, 1.3)
		"weaken":
			DuelFx.glow(board, mine + up * 1.2, a, 1.1, 0.5, 0.4)
			ElementFx.ribbon(board, mine + up * 1.2, theirs + up * 1.4, 4 if a.get_luminance() < 0.45 else 2, a, b, 0.3, 0.35, {"arc": 0.5, "fade": 0.3})
			_snd("el_dark_up", -8.0, 1.1)
		"strike":
			DuelFx.glow(board, mine + up * 1.3, a, 1.4, 0.45, 0.9)
			DuelFx.ring(board, mine, a, 1.2, 0.3, 0.35, 0.05)
			_snd("charge", -8.0, 0.9)
		"counter":
			var front := 0.9 if p == 1 else -0.9
			if style == 0:
				# A seal comes down over their side and is stamped shut: no.
				var at2 := Vector3(theirs.x, 0.03, theirs.z * 0.55)
				DuelFx.glyph(board, at2, a, 1.5, 0.95, {"rings": 3, "ticks": 28, "star": 6, "energy": 2.8})
				DuelFx.ring(board, at2, b, 2.4, 1.4, 0.22, 0.07)
				StrikeFx._slash(board, at2 + up * 0.7, a, 0.75, 0.0, 0.18, 3.0)
				StrikeFx._slash(board, at2 + up * 0.7, a, -0.75, 0.0, 0.24, 3.0)
				ElementFx._later(board, 0.22, func():
					board.shake(0.5)
					DuelFx.rays(board, at2, b, 2.2, 0.35, 18))
				_snd("negate", -2.0)
				_snd("counter", -7.0)
			else:
				# A wall stands up before your side of the field.
				StrikeFx._barrier(board, mine + Vector3(0, 0, front), a)
				for z in 5:
					var zp: Vector3 = _floor(board.monster_zone_pos(p, z)) + Vector3(0, 0, front)
					DuelFx.pillar(board, zp, b, 0.1, 2.4, 0.7, z * 0.04, 1.8)
					DuelFx.ring(board, zp, a, 0.15, 0.6, 0.4, 0.035, z * 0.04)
				ElementFx.light(board, mine + Vector3(0, 0.9, front), a, 1.8, 0.7)
				_snd("attack_stopped", -3.0)
				_snd("sparkle", -9.0, 0.8)
	return true


## The card lands on the card it was aimed at.
static func play_on(board: Node3D, n: String, _p: int, at: Vector3) -> void:
	if not TABLE.has(n):
		return
	var spec: Array = TABLE[n]
	var kind := str(spec[0])
	var style := int(spec[1])
	var a := _vis(Color(str(spec[2])))
	var b := _vis(Color(str(spec[3])))
	var f := _floor(at)
	var up := Vector3(0, 1, 0)
	if kind == "weaken" or kind == "strike":
		_land(board, f, a, b, kind == "strike")
	match kind:
		"equip":
			match style:
				0:
					# A blade of light comes down point first and stands in the card.
					ElementFx.lance(board, f, a, 2.6, 0.0)
					# (0.89.0: seen in the reel, the blade alone was a thin line and a ring. It comes down a shaft
					# of light now, and the card it lands on lights up.)
					DuelFx.pillar(board, f, a, 0.14, 4.2, 0.5, 0.0, 2.8)
					DuelFx.glow(board, f + up * 0.6, b, 1.5, 0.45, 0.9)
					DuelFx.glyph(board, f, a, 0.8, 0.8, {"rings": 1, "ticks": 16, "star": 4, "energy": 2.6})
					ElementFx._later(board, 0.16, func():
						DuelFx.ring(board, f, a, 0.2, 1.1, 0.4, 0.05)
						DuelFx.rays(board, f, b, 1.5, 0.35, 14)
						DuelFx.sparks(board, f + up * 0.2, b, 16, 3.5, 0.9, 0.5, -7.0, 0.045))
					_snd("equip", -2.0)
				1:
					# An aura climbs it: a crown round its feet and rings going up.
					ElementFx.crown(board, f, a, b, 0.62, 1.5, 0.85, 14.0)
					# (0.89.0: it was nearly invisible. A column of its colour stands in the card and a whirl turns under it.)
					DuelFx.pillar(board, f, a, 0.55, 2.8, 0.85, 0.0, 2.0)
					DuelFx.spiral(board, f, a, b, 0.95, 0.9, {"arms": 3, "twist": 5.0, "hole": 0.25, "energy": 2.6})
					DuelFx.glow(board, f + up * 0.7, b, 1.6, 0.6, 0.6)
					for k in 3:
						DuelFx.ring(board, f + up * (0.15 + k * 0.45), b, 0.7, 0.5, 0.4, 0.06, k * 0.1, 3.0)
					DuelFx.embers(board, f, a, 0.55, 18, 0.9, 2.0, 0.05)
					_snd("equip", -3.0, 1.15)
					_snd("sparkle", -9.0)
				_:
					# Plates of light close round it from four sides and lock.
					for k in 4:
						var ang := TAU * k / 4.0 + 0.4
						var from := f + Vector3(cos(ang) * 1.6, 0.8, sin(ang) * 1.6)
						ElementFx.ribbon(board, from, f + up * 0.7, 3, a, b, 0.4, 0.2, {"hold": 0.2, "fade": 0.25, "energy": 2.4})
					# (0.89.0: the plates were four faint lines. A six-sided seal is drawn under it as they close.)
					DuelFx.glyph(board, f, a, 0.95, 0.9, {"rings": 2, "ticks": 12, "star": 6, "energy": 2.8})
					ElementFx._later(board, 0.2, func():
						DuelFx.rect(board, f, a, 1.9, 1.0, 0.35, false, 3.2)
						DuelFx.pillar(board, f, b, 0.6, 1.6, 0.45, 0.0, 2.2)
						DuelFx.rays(board, f, a, 1.4, 0.35, 12)
						DuelFx.glow(board, f + up * 0.7, b, 1.7, 0.4, 0.9))
					_snd("equip", -2.0, 0.85)
					_snd("set", -6.0)
		"weaken":
			DuelFx.pillar(board, f, a, 0.3, 2.4, 0.6, 0.0, 1.8)
			match style:
				0:
					# A veil falls over it and the light under it goes dull.
					ElementFx.puff(board, f + up * 1.7, 4, a, b, 1.9, 0.75, -1.1)
					DuelFx.ring(board, f + up * 1.2, a, 0.9, 0.5, 0.5, 0.05)
					ElementFx.decal(board, f, 2, a, b, 1.9, 1.1)
					_snd("el_dark_hit", -7.0, 1.2)
				1:
					# Three rings drop round it, one after another, and close.
					for k in 3:
						ElementFx._later(board, k * 0.09, func():
							DuelFx.ring(board, f + up * (1.1 - k * 0.4), a if k != 1 else b, 1.3, 0.48, 0.28, 0.05))
					ElementFx._later(board, 0.4, func():
						DuelFx.rect(board, f, b, 1.5, 1.0, 0.3)
						DuelFx.sparks(board, f + up * 0.5, a, 10, 2.0, 0.4, 0.4, -3.0, 0.04))
					_snd("st_chains", -5.0) if Sfx.has_own("st_chains") else _snd("set", -3.0, 0.8)
				_:
					# A hand of light reaches it, takes hold, and something of it comes away.
					DuelFx.spiral(board, f, a, b, 0.9, 0.8, {"arms": 2, "twist": 7.0, "hole": 0.2})
					DuelFx.glow(board, f + up * 0.8, a, 1.3, 0.5, 0.5)
					ElementFx._later(board, 0.3, func():
						ElementFx.ribbon(board, f + up * 0.8, f + Vector3(0, 2.6, 0), 3, b, a, 0.25, 0.3, {"fade": 0.3})
						DuelFx.sparks(board, f + up * 0.8, b, 14, 2.4, 1.4, 0.6, -1.0, 0.045))
					_snd("st_change_heart", -6.0) if Sfx.has_own("st_change_heart") else _snd("special", -5.0, 1.2)
		"strike":
			match style:
				0:
					DuelFx.pillar(board, f, Color(1.0, 0.97, 0.75), 0.13, 7.0, 0.4, 0.0, 3.2)
					StrikeFx._bolt(board, f)
					ElementFx._later(board, 0.07, func(): StrikeFx._bolt(board, f + Vector3(0.25, 0, -0.15)))
					board._flash(f + up * 0.5, a)
					DuelFx.ring(board, f, a, 0.2, 1.5, 0.4, 0.05)
					DuelFx.sparks(board, f + up * 0.2, b, 22, 5.0, 0.8, 0.5, -9.0, 0.045)
					board.shake(0.6)
					_snd("el_thunder_hit", -3.0)
				1:
					DuelFx.pillar(board, f, a, 0.75, 2.4, 0.5, 0.0, 2.6)
					ElementFx.puff(board, f + up * 0.7, 0, a, b, 2.1, 0.75, 0.35, 0.0, 1.15)
					ElementFx.puff(board, f + Vector3(0.35, 1.0, 0.1), 0, a, b, 1.3, 0.6, 0.5, 0.08, 1.2)
					ElementFx.decal(board, f, 0, a, b, 2.6, 1.6)
					DuelFx.rays(board, f, b, 2.0, 0.4, 20)
					DuelFx.sparks(board, f + up * 0.2, a, 24, 5.5, 0.6, 0.8, -7.0, 0.055)
					board.shake(0.75)
					_snd("el_fire_hit", -3.0)
				2:
					StrikeFx._slash(board, f + up * 0.7, a, 0.7, 0.0, 0.0, 3.2)
					StrikeFx._slash(board, f + up * 0.7, b, -0.7, 0.0, 0.1, 3.2)
					ElementFx._later(board, 0.2, func():
						DuelFx.ring(board, f, a, 0.2, 1.3, 0.35, 0.05)
						DuelFx.sparks(board, f + up * 0.5, b, 18, 4.5, 0.5, 0.5, -6.0, 0.045)
						board.shake(0.45))
					_snd("sig_slash", -3.0)
				3:
					DuelFx.pillar(board, f, a, 0.5, 8.0, 0.55)
					DuelFx.glyph(board, f, b, 0.95, 0.8, {"rings": 2, "ticks": 24, "star": 4})
					ElementFx._later(board, 0.14, func():
						DuelFx.ring(board, f, a, 0.3, 1.8, 0.45, 0.06)
						DuelFx.rays(board, f, b, 2.2, 0.4, 24)
						DuelFx.embers(board, f, a, 0.6, 20, 0.9, 2.4, 0.055)
						board.shake(0.6))
					ElementFx.light(board, f + up * 1.0, a, 2.6, 0.6)
					_snd("el_light_hit", -3.0)
				4:
					ElementFx.twister(board, f, a, b, 0.35, 0.95, 3.2, 0.9, 0.0, 1.3)
					ElementFx.puff(board, f + up * 0.6, 2, a, b, 2.0, 0.7, 0.6)
					DuelFx.ring(board, f, a, 0.3, 1.6, 0.5, 0.045)
					DuelFx.sparks(board, f + up * 0.3, b, 16, 4.0, 1.4, 0.7, -3.0, 0.04)
					_snd("el_wind_hit", -3.0)
				_:
					DuelFx.pit(board, f, 0.95, 0.9)
					DuelFx.spiral(board, f, a, b, 1.5, 0.95, {"arms": 3, "twist": 7.0, "hole": 0.1, "energy": 3.0})
					ElementFx.puff(board, f + up * 0.6, 4, a, b, 1.7, 0.7, -0.5)
					ElementFx._later(board, 0.45, func():
						DuelFx.ring(board, f, a, 1.4, 0.15, 0.3, 0.06)
						DuelFx.glow(board, f + up * 0.3, b, 1.1, 0.3, 0.8))
					_snd("el_dark_hit", -3.0)
