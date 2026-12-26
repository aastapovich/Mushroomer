class_name English
extends RefCounted
## Английские тексты игры: слева русский, как в коде и сценах, справа перевод.
## Поправил русский текст в игре — поправь его и здесь слева, иначе он останется без перевода.
## История переводится ниже, в story(): там русские тексты берутся прямо из story.gd.
## %d и %s — места для чисел и слов: их число и порядок менять нельзя. %% — знак процента.

const HERO := "Lukyan"

const TEXTS := {
	# ─── Меню ───
	"Игра": "Play",
	"Загрузить": "Load",
	"Настройки": "Settings",
	"Управление": "Controls",
	"Обучение": "Tutorial",
	"Об игре": "About",
	"Выход": "Quit",
	"Пауза": "Paused",
	"Продолжить": "Resume",
	"В главное меню": "Main Menu",
	"Выйти из игры?": "Quit the game?",
	"Выйти в меню?": "Back to the menu?",
	"Всё, что было после последнего сохранения, пропадёт": "Everything since the last save will be lost",
	"Здесь сохраниться нельзя: этот путь придётся пройти заново": "You can't save here: you will have to walk this way again",
	"Остаться": "Stay",
	"Сохранить и выйти": "Save and quit",
	"Выйти без сохранения": "Quit without saving",
	"Сохранить не вышло": "Could not save",
	"Сохранить": "Save",
	"Назад  [Esc]": "Back  [Esc]",
	"Назад": "Back",
	"Дальше": "Next",
	"В бой!": "To battle!",
	"Сложность": "Difficulty",
	"Сложность: %s": "Difficulty: %s",
	"Лёгкий": "Easy",
	"Средний": "Medium",
	"Сложный": "Hard",

	# ─── Сохранения ───
	"Сохранений пока нет: игра сохраняется сама каждое утро": "No saves yet: the game saves itself every morning",
	"День %d  ·  %s  ·  %s": "Day %d  ·  %s  ·  %s",
	"Сохранено вами": "Your save",
	"Перед боем с Королём": "Before the King fight",
	"После гибели Короля": "After the King's fall",
	"Утро": "Morning",
	"Игра сохранена": "Game saved",
	"Здесь сохраниться нельзя": "You can't save here",
	"Лавка ушла, а монеты остались": "The Emporium is gone, but the coins remain",
	"Монеты ведут к болоту": "The coins lead to the swamp",

	# ─── Настройки ───
	"Звук": "Sound",
	"Бой": "Combat",
	"Язык": "Language",
	"Общий уровень": "Master volume",
	"Музыка в игре": "Music",
	"Звуки в игре": "Game sounds",
	"Звуковые эффекты": "Sound effects",
	"Окружение": "Ambience",
	"Тряска и вспышки": "Shake and flashes",

	# ─── Поражение ───
	"Лавка разрушена": "The Emporium Has Fallen",
	"Король пал, но его войско унесло Лунный Шар...": "The King fell, but his army carried off the Moon Orb...",
	"Лунный Шар снова у скелетов...": "The skeletons have the Moon Orb again...",
	"День: %d     Врагов повержено: %d": "Day: %d     Enemies defeated: %d",
	"Загрузить сохранение": "Load a save",
	"Начать заново": "Start over",
	"В меню": "Main menu",

	# ─── Управление ───
	"A  D  или  ←  →": "A  D  or  ←  →",
	"идти": "walk",
	"бежать": "run",
	"Пробел": "Space",
	"удар палкой, до трёх подряд": "swing the stick, up to three in a row",
	"S  или  ↓": "S  or  ↓",
	"стоя — закрыться корзиной, на ходу — подкат": "standing: block with the basket, moving: slide",
	"бросить шар из корзины (1 💎)": "throw an orb from the basket (1 💎)",
	"торговать возле лавки": "trade at the Emporium",
	"пауза, сохранить игру": "pause, save the game",
	"лазер у лавки (10 ⭐), дар за первый Дом монстров": "laser at the Emporium (10 ⭐), a gift for the first Monster House",
	"пробел — дальше    Esc — пропустить": "Space: next    Esc: skip",

	# ─── Урок ───
	"Иди": "Walk",
	"Беги": "Run",
	"Закройся корзиной": "Block with your basket",
	"Подкат": "Slide",
	"держи  S  или  ↓": "hold  S  or  ↓",
	"S  или  ↓  на ходу": "S  or  ↓  while moving",
	"Один удар": "Single hit",
	"Двойной удар": "Double hit",
	"Тройной удар": "Triple hit",
	"Теперь скелет идёт к тебе": "Here comes a skeleton",
	"Брось шар": "Throw an orb",
	"Рука у тебя верная!": "You've got a steady hand!",
	"Esc — пропустить урок": "Esc: skip the lesson",

	# ─── Цели вверху слева и стрелки по краям ───
	"Победи Короля скелетов!": "Defeat the Skeleton King!",
	"Последний бой: не дай разрушить лавку!": "The last stand: don't let the Emporium fall!",
	"Скелеты уже вышли. Скорее к лавке!": "The skeletons are on the move. Hurry to the Emporium!",
	"Защити лавку от скелетов": "Defend the Emporium from the skeletons",
	"Дом палкой не возьмёшь. Осмотри всё вокруг": "A stick won't break this house. Take a good look around",
	"Обследуй лес: монстры откуда-то приходят": "Search the forest: the monsters must come from somewhere",
	"Бей дерево возле дома: в нём его сердце": "Strike the tree by the house: its heart is inside",
	"Король просыпается. Его логово где-то в чаще": "The King is stirring. His lair is somewhere in the thicket",
	"Дом монстров ещё дышит. Где-то в чаще бьётся его сердце": "The Monster House still breathes. Its heart beats somewhere in the thicket",
	"Лес спасён! Защищай лавку дальше": "The forest is saved! Keep defending the Emporium",
	"Доживи до рассвета": "Survive until dawn",
	"Готовься к ночи: собирай монеты и кости": "Get ready for the night: gather coins and bones",
	"До рассвета %s": "Dawn in %s",
	"До ночи %s": "Nightfall in %s",
	"До ночи %s — пора к лавке!": "Nightfall in %s. Time to head for the Emporium!",
	"Лавка": "Emporium",
	"Логово": "Lair",
	"Дом монстров": "Monster House",
	"Король": "The King",
	"%s %d м": "%s %d m",

	# ─── Большие надписи ───
	"День": "Day",
	"День %d": "Day %d",
	"Ночь %d: скелеты идут!": "Night %d: the skeletons are coming!",
	"Вторая волна!": "Second wave!",
	"Осада отбита!\n+%d 💰   +%d 💎   +%d ♦️   +%d 🏠": "Siege repelled!\n+%d 💰   +%d 💎   +%d ♦️   +%d 🏠",
	"\nВ лавке открыт %d-й уровень улучшений": "\nLevel %d upgrades unlocked at the Emporium",
	"Дом пал...\nЧто-то шевелится под землёй": "The house has fallen...\nSomething stirs beneath the earth",
	"Король скелетов вышел на бой!": "The Skeleton King has come to fight!",
	"Дар Лунного Шара:\nлазер [E] и молния [W]!": "A gift from the Moon Orb:\nthe laser [E] and lightning [W]!",
	"Король пал!\nНо его войско рвётся к лавке": "The King has fallen!\nBut his army storms the Emporium",
	"Войско Короля разбито!\nЛавка выстояла": "The King's army is broken!\nThe Emporium still stands",
	"👑 Король скелетов 👑": "👑 Skeleton King 👑",
	"💀 Войско Короля 💀": "💀 The King's Army 💀",
	"Вернись на поле боя!": "Come back to the fight!",
	"Не бросай лавочника одного...": "Don't leave the keeper all alone...",
	"Неплохо!": "Not bad!",
	"Мощно!": "Mighty!",
	"Ярость!": "Fury!",
	"Гроза скелетов!": "Bonebreaker!",
	"Легенда!": "Legend!",
	"АПЧХИ!": "ACHOO!",

	# ─── Короткие сообщения ───
	"[F] — торговать в лавке": "[F] to trade at the Emporium",
	"В лавке открылся обмен: кости на золото и красные алмазы ⚖": "The Emporium now trades bones for gold and red diamonds ⚖",
	"Лавка отремонтирована: +%d 🏠": "Emporium repaired: +%d 🏠",
	"+1 жизнь ❤": "+1 life ❤",
	"Здоровье восстановлено ❤": "Health restored ❤",
	"Магнит: монетки летят к тебе %d сек 🧲": "Magnet: coins fly to you for %d sec 🧲",
	"Ядовитый газ! Руки и ноги не слушаются ☠": "Poison gas! Your arms and legs won't obey ☠",
	"Для шара нужен алмаз: %d 💎": "An orb needs a diamond: %d 💎",
	"Лунный Шар зарядил лазер ⚡": "The Moon Orb has charged your laser ⚡",
	"Дар Лунного Шара ещё спит... Разрушь дом монстров": "The Moon Orb's gift still sleeps... Destroy a Monster House",
	"Лазер зарядится с наступлением ночи": "The laser will recharge at nightfall",
	"Для лазера нужно %d ⭐": "The laser needs %d ⭐",
	"Лазер работает только у лавки": "The laser only works near the Emporium",
	"У лавки нет врагов": "No enemies near the Emporium",
	"Лавка стала крепче и наряднее 🏠": "The Emporium is sturdier and prettier now 🏠",

	# ─── Торговля ───
	"У лавочника": "At the Emporium",
	"❤ Умения": "❤ Skills",
	"⚔ Оружие": "⚔ Weapons",
	"🏠 Лавка": "🏠 Emporium",
	"Закрыть  [F]": "Close  [F]",
	"❤ Костяной отвар: +%d к здоровью": "❤ Bone broth: +%d health",
	"👢 Сильный подкат: +%d%% урона": "👢 Mighty slide: +%d%% damage",
	"⚡ Сильная молния: +%d%% урона": "⚡ Mighty lightning: +%d%% damage",
	"🧲 Сильный магнит: +%d сек": "🧲 Strong magnet: +%d sec",
	"💖 Жизнь герою: +1": "💖 Extra life: +1",
	"Лавка рассердилась!": "The Emporium is angry!",
	"⚔ Крепкая палка: +%d к урону": "⚔ Sturdy stick: +%d damage",
	"🧺 Большая корзина: шаров +%d": "🧺 Bigger basket: +%d orb",
	"🎯 Дальний бросок: +%d%%": "🎯 Long throw: +%d%%",
	"💎 Алмаз для броска": "💎 A diamond to throw",
	"⚡ Запасной заряд лазера": "⚡ Spare laser charge",
	"🏠 Перестроить лавку: +%d": "🏠 Rebuild the Emporium: +%d",
	"🔨 Ремонт лавки: +%d": "🔨 Repair the Emporium: +%d",
	"💰 Обмен костей на золото: +%d": "💰 Trade bones for gold: +%d",
	"♦️ Обмен костей на красный алмаз: +%d": "♦️ Trade bones for a red diamond: +%d",
	"ещё %d осада": "%d more siege",
	"ещё %d осады": "%d more sieges",
	"ещё %d осад": "%d more sieges",
	"лавка цела": "Emporium is intact",
	"дар ещё спит": "gift still sleeps",
	"максимум": "maxed out",
	"Здоровье героя: %d": "Hero's health: %d",
	"Подкат отнимает у скелета %d%%": "A slide takes %d%% off a skeleton",
	"Молния отнимает у врага %d%% здоровья": "Lightning takes %d%% of a foe's health",
	"Магнит работает %d сек": "The magnet lasts %d sec",
	"%d сек": "%d sec",
	"Урон палки: +%d": "Stick damage: +%d",
	"Шаров в броске: %d, алмаз в лавке за %d 💰": "Orbs per throw: %d, a diamond costs %d 💰",
	"%d, алмаз за %d 💰": "%d, a diamond for %d 💰",
	"Шары летят %d%% от обычного": "Orbs fly %d%% of the usual distance",
	"Здоровье лавки: %d": "Emporium's health: %d",
	"%d, и она похорошеет": "%d, and it will look nicer too",
	"Сейчас у лавки %d из %d. Ремонт дорожает с каждым днём": "The Emporium has %d of %d. Repairs cost more every day",
	"Бросок [Q] стоит %d 💎, сколько бы шаров ни вылетело": "A throw [Q] costs %d 💎, however many orbs fly out",
	"Запасных зарядов: %d из %d": "Spare charges: %d of %d",
	"Жизней: %d из %d": "Lives: %d of %d",
	"Курс невыгодный: обмен — для тех, у кого всё уже куплено": "A poor rate: this trade is for those who already own everything",
	"Красный алмаз — жизнь, заряд лазера или верхний уровень улучшения": "A red diamond buys a life, a laser charge or a top upgrade",
	"%s.  Дальше — за отбитые осады": "%s.  Repel more sieges to go further",
}

static func all() -> Dictionary:
	var texts := TEXTS.duplicate()
	texts.merge(story())
	return texts

static func story() -> Dictionary:
	return {
		# Изба: мысли Лукьяна облачком, до трёх коротких строк
		Story.IZBA_SCENE[0]: "Now, why don't I go\nmushroom picking?\nOut in the woods...",
		Story.IZBA_SCENE[1]: "Yes! I do believe\nI will...",
		Story.LEAVE_SCENE[0]: "Lukyan dreamed of mushrooms for supper.",
		Story.LEAVE_SCENE[1]: "The mushrooms dreamed of Lukyan.",

		# Заставка перед первым днём, по титру на кадр
		Story.INTRO_SCENE[0]: "“One more mushroom, then home,” said %s.\nThat was three hours ago." % HERO,
		Story.INTRO_SCENE[1]: "He had never seen mushrooms like these. He soon wished he never had.",
		Story.INTRO_SCENE[2]: "It felt like air had turned to jelly. His legs wouldn't listen.",
		Story.INTRO_SCENE[3]: "And someone was following him, taking their time, bones clicking.",
		Story.INTRO_SCENE[4]: "“Come in, if you're alive,” said the old man in the Emporium.\n“They can wait outside.”",

		Story.INTRO[0]["title"]: "Your Task",
		Story.INTRO[0]["text"]:
"""The keeper guards the Moon Orb, the last light left in this forest.
Every night the skeletons come for it, from both sides.

Protect the Emporium: if it falls, all is lost.
By day, gather coins, bones and diamonds, and grow stronger at the Emporium.
Live to see victory, and the Orb will lead you home.""",

		Story.FIRST_HOUSE[0]["title"]: "Tracks in the Forest",
		Story.FIRST_HOUSE[0]["text"]:
"""There are more skeletons now, and they do not come from under the ground.

“You should search the forest more carefully,” said the keeper.
“Perhaps you will find the den of these ravenous monsters
and put an end to them at last.”

The tracks fade in the thicket. They say no stick can break the walls of such a house:
its life is hidden somewhere near. Look closely, the forest knows how to hide things.

Just don't stay away too long: at night the Emporium will need your stick.""",

		Story.KING_LAIR[0]["title"]: "The King Awakens",
		Story.KING_LAIR[0]["text"]:
"""In the night the ground trembled, and deep in the forest red windows lit up.

“It's him,” whispered the keeper. “The Skeleton King. While his lair stands,
the nights will only grow more terrible.”

The lair awaits your great deeds, %s. But first, prepare yourself:
a stick with a better grip, a stronger broth, a few more diamonds.
When the lair falls, the King will come out to meet you himself.

And don't forget the Emporium: they say the King carries his whole army inside him.""" % HERO,

		Story.ENDING[0]["title"]: "The King Is Defeated",
		Story.ENDING[0]["buttons"][0]: "See the Emporium off",
		Story.ENDING[0]["buttons"][1]: "Stay",
		Story.ENDING[0]["text"]:
"""The last skeleton crumbled at the Emporium's doorstep,
and for the first time in years the peaceful silence filled the forest.

The Moon Orb flared, and a bright path stretched out between the trees. The path home.

You can see the Emporium off and learn how it all ended,
or stay and keep defending it: the nights in this forest are not over yet.""",

		# Финал «Проводить лавку»
		Story.FAREWELL_SCENE[0]: "For the first time in a hundred years, peaceful silence filled the forest.",
		Story.FAREWELL_SCENE[1]: "“Well, that's that,” said the old man. “We've stayed too long.”",
		Story.FAREWELL_SCENE[2]: "%s decided he had breathed in too much mushroom after all." % HERO,
		Story.FAREWELL_SCENE[3]: "“Where are you going?!”\n“Wherever someone else is lost!”",
		Story.FAREWELL_SCENE[4]: "One single mushroom was left in the basket.\nThe mushroom winked.",
		Story.WOW: "“Whoa!”",
		Story.TO_BE_CONTINUED: "To be continued…",

		# Болото
		Story.SWAMP_SCENE[0]: "Coins glinted on the trail, one after another.",
		Story.SWAMP_SCENE[1]: "“Wait! What about my change?!”",
		Story.SWAMP_SCENE[2]: "The Emporium stopped where the forest ended.",
		Story.SWAMP_SCENE[3]: "Beyond it lay the swamp.\nAnd the swamp opened its eyes.",

		Story.BY: "Author: %s\n",
		Story.ABOUT:
"""Version %s
%s
Sound and music: OpenGameArt.org, Freesound.org, CC0 license:
artisticdude, rubberduck, Colodical, AntumDeluge, syncopika,
cynicmusic, Emma_MA, Juhani Junkala (SubspaceAudio),
PagDev, qubodup, TinyWorlds, Kinoton

Fonts: Ruslan Display and Kurale, OFL license

Made with Godot Engine, MIT license
godotengine.org/license""",
	}
