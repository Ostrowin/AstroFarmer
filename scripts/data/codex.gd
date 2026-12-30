class_name Codex
extends RefCounted
## Baza danych: wpisy o roślinach, stworzeniach i minerałach.
## Każdy wpis ma kilka faktów, odkrywanych różnymi akcjami ("how"):
##   scan (skaner Q), grow (wyhodowane w bazie), harvest (zbiór w bazie),
##   eat, hit (trafienie z pistoletu), trap, boom, pickup, craft, repel (obrona w najeździe),
##   raid (przetrwany najazd), sprout (obudzenie Mgielnika).
## Czysta logika: funkcje dostają słownik research z GameState
## (id -> Array nazw "how"), żeby dało się je testować bez autoloadów.

## Ile wpisów poziomu 1 trzeba odkryć, żeby odblokować poziom 2 doliny.
const LEVEL2_REQUIRED := 6

const CATEGORIES := ["Plants", "Creatures", "Minerals"]

const ENTRIES := {
	&"voidberry": {"name": "Voidberry", "category": "Plants", "level": 1, "facts": [
		{"how": "scan", "text": "A wild bush with violet berries.", "hint": "scan a wild bush"},
		{"how": "harvest", "text": "Yields 2-3 berries and 1-2 seeds.", "hint": "harvest one at the base"},
		{"how": "eat", "text": "Berries heal: wild 25, packed 30.", "hint": "eat one on an expedition"},
	]},
	&"crystal_bloom": {"name": "Crystal Bloom", "category": "Plants", "level": 1, "facts": [
		{"how": "scan", "text": "Pulls minerals from the soil into crystals.", "hint": "scan its seeds"},
		{"how": "grow", "text": "Needs no water, but each stage takes 2 cycles.", "hint": "grow one"},
		{"how": "harvest", "text": "Yields crystals.", "hint": "harvest one"},
	]},
	&"snapper": {"name": "Snapper", "category": "Plants", "level": 1, "facts": [
		{"how": "scan", "text": "A carnivorous jaw, grown for its seeds.", "hint": "scan its seeds"},
		{"how": "trap", "text": "A thrown seed grows into a 4 s trap.", "hint": "trap something"},
		{"how": "repel", "text": "Ripe, it catches 2 pests within 3 m.", "hint": "defend the farm with it"},
	]},
	&"boomshroom": {"name": "Boomshroom", "category": "Plants", "level": 1, "facts": [
		{"how": "scan", "text": "A mushroom that bursts into spores.", "hint": "scan its seeds"},
		{"how": "boom", "text": "Thrown, it stuns everything within 4 m.", "hint": "stun something with it"},
		{"how": "repel", "text": "Ripe, it blasts 3 pests within 4.5 m.", "hint": "defend the farm with it"},
	]},
	&"pollenbug": {"name": "Pollenbug", "category": "Creatures", "level": 1, "facts": [
		{"how": "scan", "text": "A shy pollinator near wild bushes.", "hint": "scan one"},
		{"how": "hit", "text": "Hit, it drops a ball of pollen.", "hint": "hit one"},
		{"how": "pickup", "text": "Pollen makes Pollen Cookies.", "hint": "pick up pollen"},
	]},
	&"chrupik": {"name": "Muncher", "category": "Creatures", "level": 1, "facts": [
		{"how": "scan", "text": "A herd grazer. Eats wild bushes from Danger 1.", "hint": "scan one"},
		{"how": "hit", "text": "Harmless. Flees when hit, drops fertilizer.", "hint": "hit one"},
		{"how": "raid", "text": "Munchers are the ones raiding your farm.", "hint": "survive a raid"},
	]},
	&"thornback": {"name": "Thornback", "category": "Creatures", "level": 1, "facts": [
		{"how": "scan", "text": "A spiny predator sleeping in the north den.", "hint": "scan it from afar"},
		{"how": "hit", "text": "Shooting wakes it. Wounded, it flees; dead, it drops spikes.", "hint": "hit it"},
		{"how": "trap", "text": "A Snapper holds it for 4 s.", "hint": "trap it"},
	]},
	# "new_look": spotkasz go tylko w nowym wyglądzie łąki, więc do odkrycia nie widać go na liście ani w procentach.
	&"weepstalker": {"name": "Weepstalker", "category": "Creatures", "level": 1, "new_look": true, "facts": [
		{"how": "scan", "text": "Sleeps disguised as a ribbon tree. Look for the one that breathes.", "hint": "scan it from afar"},
		{"how": "hit", "text": "Shooting wakes it. Wounded, it flees; dead, it drops spikes.", "hint": "hit it"},
		{"how": "trap", "text": "A Snapper holds it for 4 s.", "hint": "trap it"},
	]},
	&"glowmoss": {"name": "Glowmoss", "category": "Minerals", "level": 1, "facts": [
		{"how": "scan", "text": "Rare glowing moss in risky spots.", "hint": "scan it"},
		{"how": "pickup", "text": "Rare. Takes one slot.", "hint": "pick it up"},
		{"how": "craft", "text": "Used for upgrades.", "hint": "use it at the workbench"},
	]},
	&"crystal_vein": {"name": "Crystal Vein", "category": "Minerals", "level": 1, "facts": [
		{"how": "scan", "text": "Crystals growing straight from the ground.", "hint": "scan them"},
		{"how": "pickup", "text": "Light: one slot each.", "hint": "pick one up"},
		{"how": "craft", "text": "3 crystals make a Watering Drone.", "hint": "craft something"},
	]},
	&"misty_spring": {"name": "Misty Spring", "category": "Minerals", "level": 2, "facts": [
		{"how": "scan", "text": "A glowing spring on Meadow II.", "hint": "find it on Meadow II"},
		{"how": "pickup", "text": "Water is carried in the backpack.", "hint": "collect water"},
		{"how": "sprout", "text": "Only this water wakes a Mistbloom seed.", "hint": "water a Mistbloom"},
	]},
	&"mistbloom": {"name": "Mistbloom", "category": "Plants", "level": 2, "facts": [
		{"how": "scan", "text": "A hard-shelled seed. Plain water won't wake it.", "hint": "scan its seed"},
		{"how": "grow", "text": "Once awake, it grows and glows in the fog.", "hint": "grow one"},
		{"how": "harvest", "text": "Mist Fruit makes Mist Brew.", "hint": "harvest one"},
	]},
	&"moonpetal": {"name": "Moonpetal", "category": "Plants", "level": 1, "facts": [
		{"how": "scan", "text": "A flower that opens only at night.", "hint": "scan one at night"},
		{"how": "grow", "text": "At the base it glows after dark.", "hint": "grow one"},
		{"how": "harvest", "text": "Moon Petals make Moon Tea.", "hint": "harvest one"},
	]},
	&"glowcap": {"name": "Glowcap", "category": "Plants", "level": 1, "facts": [
		{"how": "scan", "text": "Tiny mushrooms that glow and drift spores at night.", "hint": "scan them at night"},
		{"how": "pickup", "text": "The spores can be carried home.", "hint": "collect spores"},
		{"how": "craft", "text": "Spores feed the Bright Lamp.", "hint": "use them at the workbench"},
	]},
	&"starfall": {"name": "Starfall Shard", "category": "Minerals", "level": 1, "facts": [
		{"how": "scan", "text": "A glowing rock that fell from the sky.", "hint": "scan one at night"},
		{"how": "pickup", "text": "Rare. Takes one slot.", "hint": "pick one up"},
		{"how": "craft", "text": "Powers the Bright Lamp.", "hint": "use it at the workbench"},
	]},
	&"lumimoth": {"name": "Lumimoth", "category": "Creatures", "level": 1, "facts": [
		{"how": "scan", "text": "A night moth drawn to your helmet light.", "hint": "scan one at night"},
		{"how": "hit", "text": "Hit, it falls and sheds Lumen Dust.", "hint": "hit one"},
		{"how": "craft", "text": "Lumen Dust feeds the Bright Lamp.", "hint": "use the dust at the workbench"},
	]},
	&"spore_pod": {"name": "Spore Pod", "category": "Plants", "level": 2, "facts": [
		{"how": "scan", "text": "A pod blown here from a distant forest.", "hint": "find it on Meadow II"},
		{"how": "pickup", "text": "It smells of mushrooms and damp shade.", "hint": "pick it up"},
	]},
	# --- Grzybowy Las (forest: zablokowane, dopóki las nie jest odkryty) ---
	&"sporebat": {"name": "Sporebat", "category": "Creatures", "level": 1, "forest": true, "facts": [
		{"how": "scan", "text": "A mushroom bat. Circles above, then dives.", "hint": "scan one"},
		{"how": "hit", "text": "One shot brings it down. Dash aside when it shrieks.", "hint": "hit one"},
		{"how": "kill", "text": "Drops Mycelium Fiber.", "hint": "defeat one"},
	]},
	&"rotling": {"name": "Rotling", "category": "Creatures", "level": 1, "forest": true, "facts": [
		{"how": "scan", "text": "A Muncher taken over by fungus.", "hint": "scan one"},
		{"how": "hit", "text": "Takes three shots. A Snapper holds it.", "hint": "hit one"},
		{"how": "kill", "text": "Bursts into spores and drops Mycelium Fiber.", "hint": "defeat one"},
	]},
	&"spore_tick": {"name": "Spore Tick", "category": "Creatures", "level": 1, "forest": true, "facts": [
		{"how": "scan", "text": "Walks up walls and leaps at you.", "hint": "scan one"},
		{"how": "bite", "text": "Its bite floods you with spores.", "hint": "get bitten"},
		{"how": "hit", "text": "Fragile. Easiest to shoot mid-leap.", "hint": "hit one"},
	]},
	&"rot_thornback": {"name": "Rot Thornback", "category": "Creatures", "level": 1, "forest": true, "facts": [
		{"how": "scan", "text": "A Thornback rotten with fungus.", "hint": "scan one"},
		{"how": "hit", "text": "It paws the ground, then charges in a straight line.", "hint": "hit one"},
		{"how": "kill", "text": "Its growths burst in a spore cloud.", "hint": "defeat one"},
	]},
	&"hammer_cap": {"name": "Hammer Cap", "category": "Creatures", "level": 1, "forest": true, "facts": [
		{"how": "scan", "text": "Grows from canyon walls and slams the floor.", "hint": "scan one"},
		{"how": "wave", "text": "The shockwave runs along the ground. Jump it.", "hint": "get hit by its wave"},
		{"how": "hit", "text": "A shot breaks its swing.", "hint": "hit one"},
	]},
	&"sporekin": {"name": "Sporekin", "category": "Creatures", "level": 1, "forest": true, "facts": [
		{"how": "scan", "text": "Smiling swamp folk. Mushrooms grow on their clothes.", "hint": "scan one"},
		{"how": "visit", "text": "Their village is safe from cocoons.", "hint": "visit the village"},
		{"how": "trade", "text": "They trade plans and goods for fiber and spores.", "hint": "trade with them"},
	]},
	&"rot_shepherd": {"name": "Rot Shepherd", "category": "Creatures", "level": 1, "forest": true, "facts": [
		{"how": "scan", "text": "Herds the rotten flock in the Sunbreak Glade.", "hint": "scan him"},
		{"how": "hit", "text": "Hit the glowing staff while he raises it.", "hint": "hit him"},
		{"how": "kill", "text": "Defeated, the glade heals and a moth follows you.", "hint": "defeat him"},
	]},
	&"puffking": {"name": "The Puffking", "category": "Creatures", "level": 1, "forest": true, "facts": [
		{"how": "scan", "text": "A giant puffball sleeping where the mycelium thickens.", "hint": "scan it"},
		{"how": "hit", "text": "Glowing vents take double damage.", "hint": "hit it"},
		{"how": "kill", "text": "It bursts into three Pufflings that explode.", "hint": "defeat it"},
	]},
	&"spindler": {"name": "Spindler", "category": "Creatures", "level": 1, "forest": true, "new_look": true, "facts": [
		{"how": "scan", "text": "A stilted spool of silk. Three guard the web.", "hint": "scan it from afar"},
		{"how": "hit", "text": "The red sac under its body takes double damage.", "hint": "hit it"},
		{"how": "kill", "text": "Its leg sticks after a stab. Killed, it stays dead.", "hint": "defeat it"},
	]},
	&"spider_queen": {"name": "Spider Queen", "category": "Creatures", "level": 1, "forest": true, "new_look": true, "facts": [
		{"how": "scan", "text": "Hangs like a cocoon until you come close.", "hint": "scan it from afar"},
		{"how": "hit", "text": "The red sac inside her veil takes double damage.", "hint": "hit her"},
		{"how": "kill", "text": "Defeated, she returns on later expeditions.", "hint": "defeat her"},
	]},
	&"mycelium_fiber": {"name": "Mycelium Fiber", "category": "Minerals", "level": 1, "forest": true, "facts": [
		{"how": "scan", "text": "Tough glowing threads from forest creatures.", "hint": "scan some"},
		{"how": "pickup", "text": "Light: one slot per tangle.", "hint": "pick some up"},
		{"how": "craft", "text": "Used for the Spore Mask and Fungicide.", "hint": "use it at the workbench"},
	]},
	&"glade_bloom": {"name": "Glade Bloom", "category": "Plants", "level": 1, "forest": true, "facts": [
		{"how": "scan", "text": "A sun flower from the Sunbreak Glade.", "hint": "scan its seeds"},
		{"how": "grow", "text": "Grows at the base like any flower.", "hint": "grow one"},
		{"how": "harvest", "text": "Gives pollen for Pollen Cookies.", "hint": "harvest one"},
	]},
	&"cluster_shroom": {"name": "Cluster Shroom", "category": "Plants", "level": 1, "forest": true, "facts": [
		{"how": "scan", "text": "A Boomshroom from the Puffking.", "hint": "scan its seeds"},
		{"how": "boom", "text": "Thrown, it bursts into three smaller bombs.", "hint": "throw one"},
		{"how": "grow", "text": "Grows at the base for more seeds.", "hint": "grow one"},
	]},
	&"mushroom_log": {"name": "Mushroom Log", "category": "Plants", "level": 1, "forest": true, "facts": [
		{"how": "place", "text": "A log from the Sporekin, placed at the base.", "hint": "place one"},
		{"how": "harvest", "text": "A mushroom grows each cycle, no water needed.", "hint": "harvest mushrooms"},
		{"how": "cook", "text": "Mushroom Stew slows hallucinations.", "hint": "cook Mushroom Stew"},
	]},
	&"drifter": {"name": "Drifter", "category": "Creatures", "level": 1, "facts": [
		{"how": "scan", "text": "A floating jelly that lights up the night.", "hint": "scan one at night"},
		{"how": "sting", "text": "Its tentacles sting. Keep your distance.", "hint": "get too close"},
		{"how": "hit", "text": "Shot, it pops and drops Lumen Dust.", "hint": "hit one"},
	]},
	# Bagna Mgieł (zablokowane, dopóki bagno nie jest odkryte; nie liczą się do Meadow II).
	&"razorwing": {"name": "Razorwing", "category": "Creatures", "level": 1, "marsh": true, "facts": [
		{"how": "scan", "text": "A dragonfly the size of a hawk. Hunts low over the water.", "hint": "scan one"},
		{"how": "hit", "text": "It hovers before it strikes. Shoot then, or dash aside.", "hint": "hit one"},
		{"how": "kill", "text": "Sometimes drops a Toxin Gland.", "hint": "defeat one"},
	]},
	&"puffer_frog": {"name": "Puffer Frog", "category": "Creatures", "level": 1, "marsh": true, "facts": [
		{"how": "scan", "text": "A warty toad full of poison sacs.", "hint": "scan one"},
		{"how": "hit", "text": "Up close it swells and bursts into a toxic cloud. Shoot from afar.", "hint": "hit one"},
		{"how": "kill", "text": "Sometimes drops a Toxin Gland.", "hint": "defeat one"},
	]},
	&"stilt_shoebill": {"name": "Stilt Shoebill", "category": "Creatures", "level": 1, "marsh": true, "facts": [
		{"how": "scan", "text": "Stands in the shallows like a dead branch.", "hint": "scan one"},
		{"how": "strike", "text": "Strikes anything within 4 m, creatures too.", "hint": "get too close"},
		{"how": "scare", "text": "Can't be killed. A shot scares it off.", "hint": "shoot one"},
	]},
	&"bog_basilisk": {"name": "Bog Basilisk", "category": "Creatures", "level": 1, "marsh": true, "facts": [
		{"how": "scan", "text": "A frilled lizard that runs on water.", "hint": "scan one"},
		{"how": "gaze", "text": "Looking into its eyes slows you down. Look away.", "hint": "look at one"},
		{"how": "kill", "text": "Sometimes drops a Toxin Gland.", "hint": "defeat one"},
	]},
	&"leech": {"name": "Leech", "category": "Creatures", "level": 1, "marsh": true, "facts": [
		{"how": "attach", "text": "Lurks in reedy shallows and latches onto your legs.", "hint": "wade into the reeds"},
		{"how": "shake", "text": "Dry ground for 3 s, a dash or a Boomshroom shakes it off.", "hint": "get rid of one"},
		{"how": "boom", "text": "A Boomshroom kills leeches in the water.", "hint": "blast a leech bed"},
	]},
	&"bog_iron": {"name": "Bog Iron", "category": "Minerals", "level": 1, "marsh": true, "facts": [
		{"how": "scan", "text": "Rusty ore from the marsh floor.", "hint": "scan some"},
		{"how": "pickup", "text": "A rainbow sheen on deep water marks it. Hold E to dig.", "hint": "dig some up"},
		{"how": "craft", "text": "Used for Waders.", "hint": "use it at the workbench"},
	]},
	&"toxin_gland": {"name": "Toxin Gland", "category": "Minerals", "level": 1, "marsh": true, "facts": [
		{"how": "scan", "text": "A glowing gland from marsh creatures.", "hint": "scan one"},
		{"how": "pickup", "text": "Light: one slot per gland.", "hint": "pick one up"},
		{"how": "craft", "text": "Used for Waders.", "hint": "use it at the workbench"},
	]},
	&"bonepicker": {"name": "Bonepicker", "category": "Creatures", "level": 1, "marsh": true, "facts": [
		{"how": "steal", "text": "Dives where its shadow grows and steals from your backpack.", "hint": "get robbed"},
		{"how": "drop", "text": "Shot while carrying loot, it drops it.", "hint": "make it drop your loot"},
		{"how": "kill", "text": "Defeated, its nest gives everything back.", "hint": "defeat it"},
	]},
	&"old_bones": {"name": "Old Bones", "category": "Minerals", "level": 1, "marsh": true, "facts": [
		{"how": "scan", "text": "Bones from the Bone Barrow, picked clean.", "hint": "scan some"},
		{"how": "pickup", "text": "The Bonepicker drops them.", "hint": "pick some up"},
		{"how": "craft", "text": "Ground into Bone Meal.", "hint": "use them at the workbench"},
	]},
	&"honeybell": {"name": "Honeybell", "category": "Plants", "level": 1, "marsh": true, "facts": [
		{"how": "scan", "text": "Amber bells from the marsh. They glow at night.", "hint": "scan its seeds"},
		{"how": "grow", "text": "Grows at the base like any flower.", "hint": "grow one"},
		{"how": "harvest", "text": "Gives honey for Honey Tea.", "hint": "harvest one"},
	]},
	&"bone_meal": {"name": "Bone Meal", "category": "Minerals", "level": 1, "marsh": true, "facts": [
		{"how": "use", "text": "A crop grows twice as fast until harvest.", "hint": "feed a crop"},
	]},
	&"bogmaw_elder": {"name": "Bogmaw Elder", "category": "Creatures", "level": 1, "marsh": true, "facts": [
		{"how": "bite", "text": "Bubbles rise just before it bites from the mud.", "hint": "get bitten"},
		{"how": "grab", "text": "It may drag you into the lake. Three dashes break free.", "hint": "get grabbed"},
		{"how": "eyes", "text": "Only its eyes show above the mud: double damage.", "hint": "hit its eyes"},
		{"how": "snapper", "text": "In the mire, a Snapper catches it as it leaps.", "hint": "trap it"},
		{"how": "kill", "text": "Defeated, the marsh opens deeper.", "hint": "defeat it"},
	]},
	&"mire_titan": {"name": "Mire Titan", "category": "Plants", "level": 1, "marsh": true, "facts": [
		{"how": "root", "text": "Giant trees. Their roots bridge the channels: dry and fast.", "hint": "walk a root"},
		{"how": "climb", "text": "Glowing brackets spiral up to the limbs. Loot waits up there.", "hint": "climb a titan"},
	]},
	&"waders": {"name": "Waders", "category": "Minerals", "level": 1, "marsh": true, "facts": [
		{"how": "craft", "text": "Rubber boots up to the chest, from a titan's plan.", "hint": "craft them"},
		{"how": "wade", "text": "No slowdown in the shallows, leeches can't bite.", "hint": "wear them in the marsh"},
	]},
	&"rice": {"name": "Rice", "category": "Plants", "level": 1, "marsh": true, "facts": [
		{"how": "place", "text": "A paddy holds its own water. No watering.", "hint": "place a Rice Paddy"},
		{"how": "harvest", "text": "Golden ears every few cycles.", "hint": "harvest rice"},
		{"how": "cook", "text": "Rice Bowl: +40 max health.", "hint": "cook a Rice Bowl"},
	]},
	&"bogmaw_tooth": {"name": "Bogmaw Tooth", "category": "Minerals", "level": 1, "marsh": true, "facts": [
		{"how": "scan", "text": "A fang from the Bogmaw Elder.", "hint": "scan it"},
		{"how": "pickup", "text": "A trophy for now. Sharp enough for tools later.", "hint": "pick it up"},
	]},
	# Mroźne Szczyty, etap 1 (docs/Mrozne_Szczyty_etap1.md).
	&"heater_bloom": {"name": "Heater Bloom", "category": "Plants", "level": 1, "peaks": true, "facts": [
		{"how": "scan", "text": "A frost plant with a glowing bulb.", "hint": "scan one"},
		{"how": "warm", "text": "Standing next to it warms you up.", "hint": "warm up by one"},
		{"how": "grow", "text": "Grows at the base too; Thermal Peppers need one next to them.", "hint": "grow one"},
		{"how": "harvest", "text": "Gives Warm Bulbs for Ember Stew.", "hint": "harvest one"},
	]},
	&"thermal_pepper": {"name": "Thermal Pepper", "category": "Plants", "level": 1, "peaks": true, "facts": [
		{"how": "scan", "text": "Wild pods by the springs, glowing like embers.", "hint": "scan a bush"},
		{"how": "pickup", "text": "Pick the pods: they keep in the backpack.", "hint": "pick some"},
		{"how": "eat", "text": "Eaten: +50 warmth and half the chill for 90 s.", "hint": "eat one in the cold"},
		{"how": "throw", "text": "Thrown (RMB), it bursts into embers that burn and warm.", "hint": "throw one"},
		{"how": "grow", "text": "At the base it grows only next to a Heater Bloom.", "hint": "grow one"},
	]},
	&"steam_springs": {"name": "Steamhollow Springs", "category": "Minerals", "level": 1, "peaks": true, "facts": [
		{"how": "warm", "text": "Hot pools: warm, and creatures don't rise here.", "hint": "warm up in the springs"},
	]},
	&"shardskipper": {"name": "Shardskipper", "category": "Creatures", "level": 1, "peaks": true, "facts": [
		{"how": "scan", "text": "A crystal caltrop that tumbles from spike to spike.", "hint": "scan one"},
		{"how": "knock", "text": "Its leap throws you back. Mind the edges.", "hint": "get hit by one"},
		{"how": "kill", "text": "Shatters; sometimes leaves a Frost Core.", "hint": "defeat one"},
	]},
	&"gale_piper": {"name": "Gale Piper", "category": "Creatures", "level": 1, "peaks": true, "facts": [
		{"how": "scan", "text": "Organ pipes on stilts. Its lung swells before it blows.", "hint": "scan one"},
		{"how": "gust", "text": "The gust pushes you away and steals warmth. Rock stops it.", "hint": "get caught in a gust"},
		{"how": "lung", "text": "A shot into the swollen lung: double damage, no gust.", "hint": "hit the lung"},
		{"how": "kill", "text": "Its pipes fall silent.", "hint": "defeat one"},
	]},
	&"cagefrond": {"name": "Cagefrond", "category": "Plants", "level": 1, "peaks": true, "facts": [
		{"how": "scan", "text": "Crystal leaves under the snow; only the tips glint.", "hint": "scan one"},
		{"how": "trap", "text": "Step on it and it cages you. It's cold inside.", "hint": "get caught"},
		{"how": "free", "text": "Three dashes or a shot at the bulb break it open.", "hint": "break free"},
		{"how": "ember", "text": "Embers from a pepper open it at once.", "hint": "burn it open"},
	]},
	&"driftroller": {"name": "Driftroller", "category": "Creatures", "level": 1, "peaks": true, "facts": [
		{"how": "scan", "text": "A gas bag that packs itself in snow to get heavy.", "hint": "scan one"},
		{"how": "roll", "text": "It rolls straight downhill. Step aside.", "hint": "get rolled over"},
		{"how": "break", "text": "Hitting something hard bursts the snow shell.", "hint": "break its shell"},
		{"how": "kill", "text": "Bare, it floats away: easy prey, always a Frost Core.", "hint": "defeat one"},
	]},
	&"frost_core": {"name": "Frost Core", "category": "Minerals", "level": 1, "peaks": true, "facts": [
		{"how": "scan", "text": "A hexagonal crystal with a snowflake glowing inside.", "hint": "scan one"},
		{"how": "pickup", "text": "Shardskippers leave them; veins glow in glacier crevasses.", "hint": "pick one up"},
		{"how": "craft", "text": "Lines the Insulated Suit.", "hint": "use it at the workbench"},
	]},
	&"steamtusk": {"name": "Steamtusk", "category": "Creatures", "level": 1, "peaks": true, "facts": [
		{"how": "scan", "text": "Sleeps in the biggest pool, armoured in travertine scales.", "hint": "scan it"},
		{"how": "charge", "text": "Scales lift and steam bursts out just before it charges.", "hint": "dodge a charge"},
		{"how": "weak", "text": "Winded or surfacing, its glowing seams take double damage.", "hint": "hit it while it's open"},
		{"how": "geyser", "text": "Bubble rings warn of geysers. The steam after them warms.", "hint": "get caught by a geyser"},
		{"how": "kill", "text": "Defeated, it leaves Heater Bloom and Thermal Pepper seeds.", "hint": "defeat it"},
	]},
	&"rimecat": {"name": "Rimecat", "category": "Creatures", "level": 1, "peaks": true, "facts": [
		{"how": "scan", "text": "A snow cat with four eyes and a heat organ in its belly.", "hint": "scan one"},
		{"how": "pounce", "text": "Eyes flare and the tail rattles before it leaps. It steals warmth.", "hint": "get pounced"},
		{"how": "ember", "text": "Embers scare it off. It never leaps onto an Ember Vent.", "hint": "scare one with fire"},
		{"how": "kill", "text": "The pride hunts together in the blizzard.", "hint": "defeat one"},
	]},
	&"hoarfrost": {"name": "Hoarfrost", "category": "Creatures", "level": 1, "peaks": true, "facts": [
		{"how": "howl", "text": "Her howl thickens the blizzard and calls the pride.", "hint": "hear her howl"},
		{"how": "belly", "text": "Rearing up, she shows her heat organ: double damage.", "hint": "hit her belly"},
		{"how": "armor", "text": "Badly hurt, she grows armour of ice. Bullets bounce off.", "hint": "see her armour"},
		{"how": "ember", "text": "Embers or an Ember Vent crack the ice armour.", "hint": "break her armour"},
		{"how": "kill", "text": "Defeated, the peaks open higher.", "hint": "defeat her"},
	]},
	&"rimecat_pelt": {"name": "Rimecat Pelt", "category": "Minerals", "level": 1, "peaks": true, "facts": [
		{"how": "scan", "text": "A pelt of frost needles on soft skin.", "hint": "scan it"},
		{"how": "pickup", "text": "A trophy for now; warm enough for clothing later.", "hint": "pick it up"},
	]},
	&"ice_pick": {"name": "Ice Pick", "category": "Minerals", "level": 1, "peaks": true, "facts": [
		{"how": "craft", "text": "A crystal pick from Hoarfrost's plan. For the ice walls higher up.", "hint": "craft it"},
	]},
	&"puffmite": {"name": "Puffmite", "category": "Creatures", "level": 1, "peaks": true, "facts": [
		{"how": "scan", "text": "A fluffy mint ball riding the steam over the springs. Harmless and shy.", "hint": "scan one"},
	]},
	&"frozen_robot": {"name": "Frozen Robot", "category": "Minerals", "level": 1, "peaks": true, "facts": [
		{"how": "scan", "text": "A giant machine frozen in the ice. Who built it? ???", "hint": "scan it"},
		{"how": "climb", "text": "Its raised hand reaches high. Something waited on the palm.", "hint": "climb to its palm"},
	]},
	&"insulated_suit": {"name": "Insulated Suit", "category": "Minerals", "level": 1, "peaks": true, "facts": [
		{"how": "craft", "text": "Frost Core lining, from the plan on the robot's palm.", "hint": "craft it"},
		{"how": "warm", "text": "You chill 40% slower in the Frost Peaks.", "hint": "wear it in the cold"},
	]},
	&"ember_vent": {"name": "Ember Vent", "category": "Minerals", "level": 1, "peaks": true, "facts": [
		{"how": "scan", "text": "Glowing cracks on the summit, warm even in the blizzard.", "hint": "scan one"},
		{"how": "warm", "text": "Stand on it to warm up.", "hint": "warm up on one"},
	]},
	# Etap 2 Szczytów „Zamieć i Lawina” (docs/Mrozne_Szczyty_etap2.md).
	&"whiteout": {"name": "Whiteout", "category": "Minerals", "level": 1, "peaks": true, "facts": [
		{"how": "see", "text": "The wind rises, then all goes white: 15 m of sight, twice the chill.", "hint": "live through the start of one"},
		{"how": "survive", "text": "It passes in under a minute. Warm lights shine through it.", "hint": "outlast one"},
	]},
	&"avalanche": {"name": "Avalanche", "category": "Minerals", "level": 1, "peaks": true, "facts": [
		{"how": "scan", "text": "A cornice over a steep slope. The crack beneath it grows with noise.", "hint": "scan a cornice"},
		{"how": "see", "text": "Shots, blasts and gusts load the snow until it breaks loose.", "hint": "see one fall"},
		{"how": "shoot", "text": "A shot into the cornice adds a lot of strain at once.", "hint": "shoot a cornice"},
		{"how": "shelter", "text": "Right behind a rock, downhill side, the wave passes you by.", "hint": "shelter behind a rock"},
		{"how": "buried", "text": "Caught in the wave: buried, and the cold seeps in.", "hint": "get buried"},
		{"how": "dig", "text": "Three dashes dig you out.", "hint": "dig yourself out"},
		{"how": "hall", "text": "The Matron's roar brings snow pouring through the hall's mouth.", "hint": "see it in the ice hall"},
	]},
	&"thin_ice": {"name": "Thin Ice", "category": "Minerals", "level": 1, "peaks": true, "facts": [
		{"how": "scan", "text": "Dark ice over a crevasse, already cracked.", "hint": "scan it"},
		{"how": "crack", "text": "It breaks 1.5 s after you step on it. Run, don't stop.", "hint": "make it crack"},
		{"how": "fall", "text": "Through you go. An ice ramp leads back out.", "hint": "fall through"},
		{"how": "break", "text": "Frostskaters crack it on purpose.", "hint": "see it break"},
	]},
	&"icefall": {"name": "Icefall", "category": "Minerals", "level": 1, "peaks": true, "facts": [
		{"how": "scan", "text": "A frozen cascade on a rock wall.", "hint": "scan one"},
		{"how": "climb", "text": "With an Ice Pick, push into it to climb. It's cold up there.", "hint": "climb one"},
		{"how": "top", "text": "Ledges above hide Frost Cores and shortcuts.", "hint": "reach the top"},
	]},
	&"frostskater": {"name": "Frostskater", "category": "Creatures", "level": 1, "peaks": true, "facts": [
		{"how": "scan", "text": "A tripod that sails the ice on a membrane sail.", "hint": "scan one"},
		{"how": "slash", "text": "It loops around you and slashes with a crystal blade as it passes.", "hint": "get slashed"},
		{"how": "sail", "text": "Shoot the sail: torn, it can't sail and takes more damage.", "hint": "tear its sail"},
		{"how": "kill", "text": "On snow it is slow and clumsy. Lure it off the ice.", "hint": "defeat one"},
	]},
	&"echoveil": {"name": "Echoveil", "category": "Creatures", "level": 1, "peaks": true, "facts": [
		{"how": "scan", "text": "Three membrane wings around a spiral ear. Comes only with the whiteout.", "hint": "scan one"},
		{"how": "mimic", "text": "It repeats sounds it heard, a little off, to lure you.", "hint": "hear it mimic"},
		{"how": "listen", "text": "After each sound it listens, ear glowing: double damage.", "hint": "hit it while it listens"},
		{"how": "wrap", "text": "It wraps you in its wings: blinding and freezing.", "hint": "get wrapped"},
		{"how": "free", "text": "Two dashes or a shot break the wrap.", "hint": "break free"},
		{"how": "kill", "text": "When the whiteout ends, it falls apart into snow.", "hint": "defeat one"},
	]},
	&"crystalsong_hollow": {"name": "Crystalsong Hollow", "category": "Minerals", "level": 1, "peaks": true, "facts": [
		{"how": "enter", "text": "A crystal hollow where no snow falls and the whiteout never reaches.", "hint": "find it"},
		{"how": "warm", "text": "The crystals keep it warm.", "hint": "warm up there"},
	]},
	&"songglass": {"name": "Songglass", "category": "Plants", "level": 1, "peaks": true, "facts": [
		{"how": "scan", "text": "A tree of twisted crystal, hung with bells that sing in the wind.", "hint": "scan one"},
		{"how": "chime", "text": "Shot, it rings, and the Prism Warden rings with it.", "hint": "make one ring"},
	]},
	&"prism_warden": {"name": "Prism Warden", "category": "Creatures", "level": 1, "peaks": true, "facts": [
		{"how": "scan", "text": "A geode on crystal legs, guarding a ring of sleeping golems.", "hint": "scan it"},
		{"how": "reflect", "text": "Bullets bounce off it, back at you.", "hint": "see a bullet bounce"},
		{"how": "ring", "text": "Ringing after a stomp or a chiming tree, it can be hurt.", "hint": "make it ring"},
		{"how": "beam", "text": "The crown sweeps a low beam. Jump it.", "hint": "get hit by the beam"},
		{"how": "split", "text": "Hurt, it splits the beam in three and shatters the trees.", "hint": "push it to half"},
		{"how": "kill", "text": "Shattered, it leaves a harp plan and lily seeds.", "hint": "defeat it"},
	]},
	&"songglass_shard": {"name": "Songglass Shard", "category": "Minerals", "level": 1, "peaks": true, "facts": [
		{"how": "scan", "text": "A rose and gold crystal that still hums.", "hint": "scan one"},
		{"how": "pickup", "text": "Found at the feet of Songglass trees.", "hint": "pick one up"},
	]},
	&"ice_hall": {"name": "Ice Hall", "category": "Minerals", "level": 1, "peaks": true, "facts": [
		{"how": "scan", "text": "An ice dome over the summit bowl, pillars like hourglasses.", "hint": "scan it"},
		{"how": "enter", "text": "No wind inside. The mouth faces the trail.", "hint": "go in"},
	]},
	&"avalanche_matron": {"name": "Avalanche Matron", "category": "Creatures", "level": 1, "peaks": true, "facts": [
		{"how": "scan", "text": "A six-legged plough with a scallop shield and a snow mantle full of boulders.", "hint": "scan her"},
		{"how": "eyes", "text": "The eye sockets under the shield take double damage.", "hint": "hit her eyes"},
		{"how": "boulder", "text": "Shoot the boulder in her tendril: it drops on her back.", "hint": "drop a boulder on her"},
		{"how": "bellows", "text": "The swelling sac takes heavy damage. Enough of it stops the roar.", "hint": "hit the sac"},
		{"how": "roar", "text": "Her roar sends an avalanche through the mouth. Hide behind a pillar.", "hint": "hear her roar"},
		{"how": "pups", "text": "In a frenzy she calls her pups.", "hint": "see her pups"},
		{"how": "icicle", "text": "Her stomps bring icicles down. Shadows mark where.", "hint": "get hit by an icicle"},
		{"how": "kill", "text": "Defeated, the peaks open higher still.", "hint": "defeat her"},
	]},
	&"avalanche_pup": {"name": "Avalanche Pup", "category": "Creatures", "level": 1, "peaks": true, "facts": [
		{"how": "scan", "text": "A Matron in miniature, already pushing snow with its shield.", "hint": "scan one"},
		{"how": "back", "text": "The shield guards its front. From behind it takes more.", "hint": "hit one from behind"},
		{"how": "kill", "text": "A falling icicle finishes one at once.", "hint": "defeat one"},
	]},
	&"matron_crest": {"name": "Matron Crest", "category": "Minerals", "level": 1, "peaks": true, "facts": [
		{"how": "scan", "text": "A broken fan of the Matron's shield, set in ice.", "hint": "scan it"},
		{"how": "pickup", "text": "A trophy for the base.", "hint": "pick it up"},
	]},
	&"snowglass_lily": {"name": "Snowglass Lily", "category": "Plants", "level": 1, "peaks": true, "facts": [
		{"how": "scan", "text": "A crystal lily with glowing veins.", "hint": "scan one"},
		{"how": "grow", "text": "Grows only away from a Heater Bloom: it likes the cold.", "hint": "grow one"},
		{"how": "harvest", "text": "Petals for Clearsight Tea.", "hint": "harvest one"},
		{"how": "cook", "text": "Clearsight Tea: see 10 m further in a whiteout.", "hint": "brew the tea"},
	]},
	&"resonance_harp": {"name": "Resonance Harp", "category": "Minerals", "level": 1, "peaks": true, "facts": [
		{"how": "scan", "text": "A crystal lyre on a stone base, seven glowing strings.", "hint": "scan it"},
		{"how": "craft", "text": "Built from Songglass Shards and Frost Cores.", "hint": "craft it"},
		{"how": "place", "text": "In a raid it plays and lulls up to four pests within 8 m.", "hint": "place it at the base"},
	]},
	# Etap 3 Szczytów „Noc Polarna” (docs/Mrozne_Szczyty_etap3.md). Strony Ark Log pisze autor.
	&"glacier_shift": {"name": "Groaning Glacier", "category": "Minerals", "level": 1, "peaks": true, "facts": [
		{"how": "cue", "text": "Glowing cracks run along the ice for four seconds before it splits.", "hint": "hear it groan"},
		{"how": "open", "text": "A new crevasse opens, with Frost Core veins in its walls.", "hint": "see one open"},
		{"how": "fall", "text": "Standing on the line drops you in. One end slopes back up.", "hint": "fall in"},
	]},
	&"serac": {"name": "Serac", "category": "Minerals", "level": 1, "peaks": true, "facts": [
		{"how": "scan", "text": "A tower of glacier ice, taller than it is steady.", "hint": "scan one"},
		{"how": "see", "text": "When the glacier shifts, the nearest ones lean and fall.", "hint": "see one fall"},
		{"how": "hit", "text": "The shadow on the ice marks where it lands.", "hint": "get hit by one"},
	]},
	&"ice_tunnel": {"name": "Melted Tunnel", "category": "Minerals", "level": 1, "peaks": true, "facts": [
		{"how": "enter", "text": "Something warm bored through the glacier. No wind reaches inside.", "hint": "go in"},
		{"how": "niche", "text": "Niches in the walls fit one farmer.", "hint": "stand in a niche"},
	]},
	&"thawborer": {"name": "Thawborer", "category": "Creatures", "level": 1, "peaks": true, "facts": [
		{"how": "scan", "text": "Seven cups nested like a spyglass around a cord of heat.", "hint": "scan one"},
		{"how": "cue", "text": "Ice glows and cracks above it a second before it strikes.", "hint": "see the ice glow"},
		{"how": "head", "text": "The hot hand at its tip takes double damage.", "hint": "hit its head"},
		{"how": "hole", "text": "The hole it leaves stays warm for a while.", "hint": "see it dive"},
		{"how": "warm", "text": "Its hole warms you up.", "hint": "warm up at its hole"},
		{"how": "kill", "text": "It can only be hurt while it is out.", "hint": "defeat one"},
	]},
	&"rimeweaver": {"name": "Rimeweaver", "category": "Creatures", "level": 1, "peaks": true, "facts": [
		{"how": "scan", "text": "A floating lens with a crystal rosette and fourteen eyes.", "hint": "scan one"},
		{"how": "weave", "text": "It spins rime webs across fresh crevasses.", "hint": "see it weave"},
		{"how": "spinner", "text": "Low and spread out while it weaves: double damage.", "hint": "hit it while it weaves"},
		{"how": "aim", "text": "The spinneret glows before it throws a thread.", "hint": "see it aim"},
		{"how": "bind", "text": "Its thread slows you and draws out warmth.", "hint": "get bound"},
		{"how": "free", "text": "A dash snaps the thread.", "hint": "break free"},
		{"how": "kill", "text": "Its webs stay behind as bridges.", "hint": "defeat one"},
	]},
	&"rime_web": {"name": "Rime Web", "category": "Minerals", "level": 1, "peaks": true, "facts": [
		{"how": "scan", "text": "Frozen thread, strong enough to walk on.", "hint": "scan one"},
		{"how": "cross", "text": "A slow but sure way over a crevasse.", "hint": "walk on one"},
		{"how": "stick", "text": "Stay on it for two seconds and you are stuck.", "hint": "get stuck"},
		{"how": "free", "text": "One dash pulls you loose.", "hint": "pull loose"},
	]},
	&"frozen_ark": {"name": "Frozen Ark", "category": "Minerals", "level": 1, "peaks": true, "facts": [
		{"how": "scan", "text": "A ship, bow first in the glacier. Some windows still flicker.", "hint": "scan the hull"},
		{"how": "enter", "text": "Torn plates lead into a ring of dark corridors.", "hint": "go in"},
		{"how": "warm", "text": "Two reactors still give off heat.", "hint": "warm up at a reactor"},
	]},
	&"ark_alloy": {"name": "Ark Alloy", "category": "Minerals", "level": 1, "peaks": true, "facts": [
		{"how": "scan", "text": "A bent hull plate with a glowing sign.", "hint": "scan one"},
		{"how": "pickup", "text": "Found only aboard the Ark.", "hint": "pick one up"},
		{"how": "craft", "text": "The signs light up when it is worked.", "hint": "craft with it"},
	]},
	&"ark_log": {"name": "Ark Log", "category": "Minerals", "level": 1, "peaks": true, "facts": [
		{"how": "scan", "text": "Rings of signs under glass. ???", "hint": "scan one"},
		{"how": "page_one", "text": "Page 1: ???", "hint": "look on the bridge"},
		{"how": "page_two", "text": "Page 2: ???", "hint": "look in the outer pod room"},
		{"how": "page_three", "text": "Page 3: ???", "hint": "look in the inner pod room"},
		{"how": "page_four", "text": "Page 4: ???", "hint": "defeat the Mimic Crew"},
	]},
	&"mimic_crew": {"name": "The Mimic Crew", "category": "Creatures", "level": 1, "peaks": true, "facts": [
		{"how": "scan", "text": "They look like colonists in suits. They are not.", "hint": "scan one"},
		{"how": "empty", "text": "No life signs: an empty shell. Shot, it bursts into frost.", "hint": "scan an empty one"},
		{"how": "core", "text": "Life signs: ??? One shell carries the core. Scanned, it takes more damage.", "hint": "find the core"},
		{"how": "cloud", "text": "The frost cloud chills and blinds.", "hint": "stand in a burst"},
		{"how": "grab", "text": "Up close they hold on. A dash breaks the grip.", "hint": "get grabbed"},
		{"how": "jump", "text": "Hurt enough, the core jumps to another shell in the dark.", "hint": "make it jump"},
		{"how": "true", "text": "Without a shell: a lantern on stilts with a sheaf of ribbons.", "hint": "see its true form"},
		{"how": "lantern", "text": "The lantern always takes double damage.", "hint": "hit the lantern"},
		{"how": "echo", "text": "Shots come back along the same line. Shoot, then step aside.", "hint": "see a shot return"},
		{"how": "lash", "text": "The ribbons stiffen before they sweep.", "hint": "get lashed"},
		{"how": "vent", "text": "Shoot a reactor: the steam stuns it.", "hint": "stun it with steam"},
		{"how": "kill", "text": "One being, many suits.", "hint": "defeat it"},
	]},
	&"cryo_rifle": {"name": "Cryo Rifle", "category": "Minerals", "level": 1, "peaks": true, "facts": [
		{"how": "craft", "text": "Built from Frost Cores and Ark Alloy, from the Mimic's plan.", "hint": "craft it"},
		{"how": "freeze", "text": "Three quick hits freeze a creature. Peak creatures need five.", "hint": "freeze something"},
		{"how": "slow", "text": "Giants only slow down.", "hint": "hit a boss"},
		{"how": "floe", "text": "A shot into water makes a small floe.", "hint": "shoot the water"},
	]},
	&"glacier_heart": {"name": "Glacier Heart", "category": "Minerals", "level": 1, "peaks": true, "facts": [
		{"how": "enter", "text": "A plate of ice over a dark lake, in the summit bowl.", "hint": "walk onto the ice"},
		{"how": "water", "text": "The water steals warmth fast. Reach an edge and climb out.", "hint": "fall in"},
		{"how": "floes", "text": "Broken, the plate drifts as floes. They sink if you linger.", "hint": "see it break"},
	]},
	&"ice_tomb": {"name": "Ice Tomb", "category": "Minerals", "level": 1, "peaks": true, "facts": [
		{"how": "vent", "text": "Hjaltar's breath seals warm vents in ice.", "hint": "see a vent sealed"},
		{"how": "break", "text": "Three shots shatter it.", "hint": "shatter one"},
		{"how": "pepper", "text": "A thrown Thermal Pepper melts it at once.", "hint": "melt one with a pepper"},
	]},
	&"hjaltar": {"name": "Hjaltar", "category": "Creatures", "level": 1, "peaks": true, "facts": [
		{"how": "scan", "text": "A wyrm of glacier glass with a crescent head and cores in its flanks.", "hint": "scan it"},
		{"how": "window", "text": "It swims under the glacier. Clear ice shows it passing.", "hint": "see it through clear ice"},
		{"how": "tunnel", "text": "It passes through the tunnels, too big to step around.", "hint": "get hit in a tunnel"},
		{"how": "niche", "text": "In a niche it passes you by.", "hint": "hide in a niche"},
		{"how": "breach", "text": "It bursts out where the ice bulges and glows.", "hint": "see it breach"},
		{"how": "core", "text": "In the air the cores in its sides take double damage.", "hint": "hit a core"},
		{"how": "eyes", "text": "On the plate, aim for the eyes on the crescent.", "hint": "hit its eyes"},
		{"how": "frozen", "text": "Its breath freezes you. Dash to break out.", "hint": "get frozen"},
		{"how": "tail", "text": "Jump the ring from its tail.", "hint": "get hit by the ring"},
		{"how": "fly", "text": "Wounded, it unfolds its spines and flies.", "hint": "make it fly"},
		{"how": "shelter", "text": "Behind a serac the breath passes over.", "hint": "shelter from the breath"},
		{"how": "mouth", "text": "While it draws breath, the open mouth takes the most damage.", "hint": "hit the open mouth"},
		{"how": "crash", "text": "Enough damage in one breath brings it down.", "hint": "bring it down"},
		{"how": "bite", "text": "Bubbles under a floe: move.", "hint": "see it bite a floe"},
		{"how": "kill", "text": "The lake froze over it.", "hint": "defeat it"},
	]},
	&"wyrm_core": {"name": "Wyrm Core", "category": "Minerals", "level": 1, "peaks": true, "facts": [
		{"how": "scan", "text": "A core from Hjaltar's flank, still bright.", "hint": "scan it"},
		{"how": "pickup", "text": "It hums like the glacier did.", "hint": "pick one up"},
		{"how": "craft", "text": "The heart of a Cryo Pylon.", "hint": "craft with it"},
	]},
	&"cryo_pylon": {"name": "Cryo Pylon", "category": "Minerals", "level": 1, "peaks": true, "facts": [
		{"how": "scan", "text": "Ark plates hold a wyrm's core in a ring of frost.", "hint": "scan it"},
		{"how": "craft", "text": "Built from a Wyrm Core, Ark Alloy and Frost Cores.", "hint": "craft it"},
		{"how": "place", "text": "In a raid it freezes up to three pests within 7 m.", "hint": "place it at the base"},
	]},
	&"hjaltar_tusk": {"name": "Hjaltar's Tusk", "category": "Minerals", "level": 1, "peaks": true, "facts": [
		{"how": "scan", "text": "A horn of clear ice with a glow at the root.", "hint": "scan it"},
		{"how": "pickup", "text": "A trophy for the base.", "hint": "pick it up"},
	]},
}

## Jaki wpis odkrywa użycie przedmiotu w warsztacie.
const CRAFT_SOURCES := {
	&"crystal": &"crystal_vein",
	&"sample_glowmoss": &"glowmoss",
	&"glow_spores": &"glowcap",
	&"starfall_shard": &"starfall",
	&"lumen_dust": &"lumimoth",
	&"mycelium_fiber": &"mycelium_fiber",
	&"bog_iron": &"bog_iron",
	&"toxin_gland": &"toxin_gland",
	&"old_bones": &"old_bones",
	&"frost_core": &"frost_core",
	&"songglass_shard": &"songglass_shard",
	&"ark_alloy": &"ark_alloy",
	&"wyrm_core": &"wyrm_core",
}

## Stare nazwy akcji z wcześniejszych zapisów -> nowe.
const RENAMED_HOWS := {"stun": "hit"}


## Wpis z Grzybowego Lasu (zablokowany, dopóki las nie jest odkryty; nie liczy się do Meadow II).
static func is_forest(id: StringName) -> bool:
	return ENTRIES.has(id) and bool(ENTRIES[id].get("forest", false))


## Wpis z Bagien Mgieł (zablokowany, dopóki bagno nie jest odkryte; nie liczy się do Meadow II).
static func is_marsh(id: StringName) -> bool:
	return ENTRIES.has(id) and bool(ENTRIES[id].get("marsh", false))


## Wpis z Mroźnych Szczytów (zablokowany, dopóki Szczyty nie są odkryte; nie liczy się do Meadow II).
static func is_peaks(id: StringName) -> bool:
	return ENTRIES.has(id) and bool(ENTRIES[id].get("peaks", false))


## Wpis spoza doliny (las, bagno, Szczyty): nie liczy się do odblokowania Meadow II.
static func is_biome(id: StringName) -> bool:
	return is_forest(id) or is_marsh(id) or is_peaks(id)


## Wpis, którego jeszcze nie ma na liście (stworzenie z nowego wyglądu krainy, zanim gracz je pozna).
static func is_hidden(research: Dictionary, id: StringName) -> bool:
	return bool(ENTRIES[id].get("new_look", false)) and known_count(research, id) == 0


static func has_entry(id: StringName) -> bool:
	return ENTRIES.has(id)


static func entry_name(id: StringName) -> String:
	return ENTRIES[id]["name"] if ENTRIES.has(id) else String(id)


## Fakt dla danej akcji albo pusty słownik.
static func fact(id: StringName, how: String) -> Dictionary:
	if not ENTRIES.has(id):
		return {}
	for item: Dictionary in ENTRIES[id]["facts"]:
		if item["how"] == how:
			return item
	return {}


static func known_count(research: Dictionary, id: StringName) -> int:
	return (research.get(id, []) as Array).size()


static func fact_count(id: StringName) -> int:
	return (ENTRIES[id]["facts"] as Array).size()


## Ile wpisów danego poziomu ma choć jeden fakt.
static func discovered_count(research: Dictionary, level: int) -> int:
	var count := 0
	for id in ENTRIES:
		if int(ENTRIES[id]["level"]) == level and not is_biome(id) and known_count(research, id) > 0:
			count += 1
	return count


static func entry_count(level: int) -> int:
	var count := 0
	for id in ENTRIES:
		if int(ENTRIES[id]["level"]) == level and not is_biome(id) and not is_hidden({}, id):
			count += 1
	return count


## Kompletność bazy danych w procentach (fakty ze wszystkich wpisów do danego poziomu).
static func completion(research: Dictionary, max_level := 2, forest := false, marsh := false, peaks := false) -> int:
	var known := 0
	var total := 0
	for id in ENTRIES:
		if int(ENTRIES[id]["level"]) > max_level or (is_forest(id) and not forest) or (is_marsh(id) and not marsh) \
				or (is_peaks(id) and not peaks) or is_hidden(research, id):
			continue
		known += known_count(research, id)
		total += fact_count(id)
	return roundi(100.0 * known / maxf(1.0, total))
