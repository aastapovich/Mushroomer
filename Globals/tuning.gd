class_name Tuning
extends RefCounted
## Числа, которые автор меняет прямо в игре через админскую панель (UI/Admin/admin_screen.gd).
## Здесь — что можно менять и в каких пределах. Сами числа живут в своих скриптах и в balance.gd,
## сюда попадают только отличия от них. Пока отличий нет, игра идёт как обычно.
## Имя числа — «чей.поле»: mushroom.speed — это speed в Mobs/mushroom.gd. Новое число: строчка
## в LIMITS и место в TABLE, MORE или PAGES. balance.… — static var в balance.gd,
## sound.… — громкость из sounds.gd, все звуки попадают в панель сами. pick.… — какой вариант звука
## выбран: номер файла из Assets/Sound/Варианты, 0 — звук самой игры. up.… — улучшения лавки, их пределы считаются сами.

const NEW := "user://numbers_new.cfg"   ## утверждённые числа: с ними идёт игра
const OLD := "user://numbers_old.cfg"   ## те, что были перед ними

const SOURCES := {
	"hero": "res://Player/player.gd",
	"ball": "res://Player/Bullet/bullet.gd",
	"mushroom": "res://Mobs/mushroom.gd",
	"skeleton": "res://Mobs/skeleton.gd",
	"king": "res://Mobs/skeleton_king.gd",
	"house": "res://Building/monster_hous.gd",
	"bomb": "res://Building/monstr_bullet.gd",
	"spider": "res://Mobs/spider.gd",
	"lame": "res://Mobs/limping_king.gd",
	"yaga": "res://Mobs/yaga.gd",
	"kikimora": "res://Mobs/kikimora.gd",
	"crow": "res://Mobs/crow.gd",
	"game": "res://game.gd",
	"fx": "res://Juice/ground_fx.gd",
}

# Самое маленькое и самое большое. Дробей нет: доли — в процентах (PERCENT)
const LIMITS := {
	"hero.speed": [70, 150],
	"hero.max_health": [50, 200],
	"hero.stick_damage": [2, 20],
	"hero.round_damage": [5, 40],
	"ball.bullet_damage_amount": [30, 120],
	"hero.rebound": [100, 400],
	"mushroom.speed": [40, 120],
	"mushroom.health": [100, 450],
	"mushroom.damage": [8, 40],
	"mushroom.touch_damage": [10, 70],
	"mushroom.touch_push": [200, 700],
	"game.siege_speed": [60, 160],
	"skeleton.max_health": [15, 90],
	"skeleton.shop_damage": [6, 30],
	"game.first_house_health": [600, 1700],
	"game.lair_health": [1000, 3000],
	"bomb.bomb_damage": [20, 80],
	"bomb.blast_knock": [0, 900],
	"bomb.blast_hop": [0, 700],
	"king.walk_speed": [40, 110],
	"king.king_health": [1000, 3000],
	"king.damage": [15, 60],
	"king.stomp_damage": [15, 50],
	"ball.side_damage": [10, 40],
	"hero.laser_boss_damage": [75, 300],
	"hero.slide_power": [25, 80],
	"hero.lightning_cooldown": [3, 30],
	"hero.lightning_damage": [5, 60],
	"hero.lightning_boss_damage": [10, 200],
	"hero.lightning_reach": [120, 400],
	"hero.lightning_knock": [0, 1200],
	"hero.magnet_time": [10, 40],
	"mushroom.pause_respawn": [1, 15],
	"house.bomb_spread": [200, 700],
	"house.bomb_period": [3, 12],
	"house.royal_spiders": [1, 6],
	"spider.damage": [1, 10],
	"fx.brightness": [10, 300],
	# Лавка
	"balance.SHOP_HEALTH": [250, 1000],
	"balance.SHOP_PER_SIEGE": [75, 300],
	"balance.REPAIR_HEALTH": [100, 400],
	"balance.REPAIR_BONES": [10, 50],
	"balance.REPAIR_BONES_PER_DAY": [1, 10],
	"balance.DIAMOND.gold": [5, 20],
	"balance.DIAMOND_PER_BASKET": [0, 20],
	"balance.THROW_DIAMONDS": [1, 3],
	"balance.LIFE.red": [1, 5],
	"balance.CHARGE.red": [1, 3],
	"balance.MAX_SPARE_CHARGES": [1, 6],
	"balance.EXCHANGE_GOLD.bones": [25, 100],
	"balance.EXCHANGE_GOLD_GETS": [5, 20],
	"balance.EXCHANGE_RED.bones": [150, 600],
	"balance.SIEGES_FOR_LEVEL": [0, 16],
	# Ночь и волны. Дом и Король не пересекаются: сначала дом, потом Король
	"game.morning_time": [40, 120],
	"game.night_time": [60, 180],
	"game.skeleton_wave_count": [5, 40],
	"game.skeleton_wave_growth": [3, 20],
	"game.skeleton_wave_max": [30, 100],
	"game.wave_pause": [10, 40],
	"balance.SLOW_AFTER_DAY": [3, 12],
	"balance.COMBO_SPARE": [20, 200],
	"balance.COMBO_WIDE": [40, 250],
	"balance.COMBO_WINS": [1, 200],
	"game.wanderer_interval": [10, 60],
	"game.first_house_day": [2, 6],
	"game.lair_day": [7, 14],
	"game.lair_after_house": [1, 7],
	"game.horde_skeletons": [20, 70],
	"game.horde_spiders": [15, 50],
	# Доходы
	"balance.SKELETON_BONES": [2, 10],
	"skeleton.gold_coin_count": [1, 4],
	"mushroom.gold_coin_count": [2, 10],
	"mushroom.diamond_coin_count": [1, 3],
	"balance.SIEGE_GOLD": [10, 40],
	"balance.SIEGE_DIAMONDS": [1, 5],
	"balance.SIEGE_RED": [1, 3],
	"balance.HOUSE_GOLD": [15, 60],
	"balance.HOUSE_DIAMONDS": [2, 10],
	"balance.HOUSE_RED": [1, 6],
	"balance.LAIR_RED": [2, 10],
	"king.gold_reward": [30, 120],
	"king.diamond_reward": [5, 20],
	"skeleton.heart_chance": [1, 10],
	"skeleton.magnet_chance": [1, 10],
	"mushroom.heart_chance": [5, 30],
	"mushroom.magnet_chance": [5, 30],
	# Болото
	"lame.king_health": [500, 2000],
	"lame.walk_speed": [30, 80],
	"lame.damage": [10, 60],
	"yaga.full_health": [500, 2000],
	"yaga.broom_hit": [8, 60],
	"yaga.burn": [8, 50],
	"yaga.whistle_breath": [30, 200],
	"yaga.soup": [50, 400],
	"kikimora.claws": [5, 35],
	"kikimora.pinch": [2, 20],
	"kikimora.pocket": [2, 15],
	"crow.peck": [3, 25],
	"balance.HATLESS_DAMAGE": [100, 200],
	"balance.STICK_BIG": [100, 300],
	"balance.MUSHROOM_STICK": [105, 250],
	"balance.MUSHROOM_HEALTH": [40, 100],
	"balance.MUSHROOM_LIGHTNING": [20, 100],
	"balance.MUSHROOM_PACE": [60, 100],
	"balance.MUSHROOM_GOLD": [2, 5],
	"balance.MUSHROOM_WAVE": [100, 250],
	"balance.HUT_KICK": [5, 50],
	"balance.HUT_KICK_GROWS": [0, 20],
	"balance.HUT_FOOD": [10, 300],
	"balance.HUT_FOOD_PER_DAY": [0, 30],
	"balance.HUT_PATIENCE": [5, 60],
	"balance.HUT_ANGRY": [0, 60],
	"balance.HUT_TIRED": [5, 180],
	"balance.SWAMP_SKELETON_GOLD": [0, 5],
	"balance.SWAMP_SKELETON_BONES": [0, 10],
	"balance.SWAMP_MUSHROOM_GOLD": [0, 12],
	"balance.SWAMP_MUSHROOM_DIAMONDS": [0, 4],
	"balance.SWAMP_MUSHROOM_REST": [0, 30],
	"balance.SWAMP_KIKIMORA_GOLD": [0, 6],
	"balance.CROW_GOLD": [0, 12],
	"balance.FERN_GOLD": [20, 300],
	"balance.FERN_RED": [0, 10],
	"balance.FERN_POOR": [0, 150],
	"balance.WATER_BONES": [10, 200],
	"balance.WATER_MORE": [0, 60],
	"balance.FERN_SPARE": [0, 30],
	"balance.STORM_HERO": [5, 80],
	"balance.STORM_BOSS": [0, 400],
	"balance.FOG_WAVE": [30, 100],
}
# Здесь не одно число, а несколько через запятую. Пределы, если их нет в LIMITS, считаются сами
const LISTS := ["balance.SIEGES_FOR_LEVEL", "balance.COMBO_SPARE", "balance.DIFFICULTY.enemies", "balance.DIFFICULTY.skeleton_damage",
	"balance.DIFFICULTY.king_damage", "balance.DIFFICULTY.boss", "balance.DIFFICULTY.mushroom_growth",
	"balance.DIFFICULTY.wave", "balance.DIFFICULTY.price"]
const PERCENT := ["balance.FERN_POOR", "balance.HUT_PATIENCE", "balance.STICK_BIG", "balance.FOG_WAVE", "balance.HATLESS_DAMAGE", "balance.MUSHROOM_STICK", "balance.MUSHROOM_HEALTH", "balance.MUSHROOM_LIGHTNING", "balance.MUSHROOM_PACE", "balance.MUSHROOM_WAVE",
	"fx.brightness", "hero.lightning_damage", "mushroom.touch_damage", "bomb.bomb_damage", "hero.slide_power", "up.reach.step", "up.slide.step", "up.lightning.step",
	"skeleton.heart_chance", "skeleton.magnet_chance", "mushroom.heart_chance", "mushroom.magnet_chance",
	"balance.DIFFICULTY.enemies", "balance.DIFFICULTY.skeleton_damage", "balance.DIFFICULTY.king_damage",
	"balance.DIFFICULTY.boss", "balance.DIFFICULTY.wave", "balance.DIFFICULTY.price"]
# Меняются и у тех, кто уже на поле. Остальное — у тех, кто появится позже, или пересчитывает game.gd
const LIVE := ["hero.speed", "hero.stick_damage", "hero.round_damage", "hero.rebound", "hero.laser_boss_damage",
	"hero.lightning_cooldown", "hero.lightning_boss_damage", "hero.lightning_reach", "hero.lightning_knock",
	"mushroom.speed", "mushroom.damage", "mushroom.touch_damage", "mushroom.touch_push", "mushroom.pause_respawn",
	"game.siege_speed", "game.first_house_health", "game.lair_health",
	"king.walk_speed", "king.damage", "king.stomp_damage",
	"house.bomb_spread", "house.bomb_period", "house.royal_spiders",
	"game.morning_time", "game.night_time", "game.skeleton_wave_count", "game.skeleton_wave_growth", "game.skeleton_wave_max",
	"game.wave_pause", "game.wanderer_interval", "game.first_house_day", "game.lair_day", "game.lair_after_house", "game.horde_skeletons", "game.horde_spiders",
	"mushroom.gold_coin_count", "mushroom.diamond_coin_count", "mushroom.heart_chance", "mushroom.magnet_chance",
	"king.gold_reward", "king.diamond_reward"]

# Вкладка «Герой и враги»
const COLUMNS := ["Кто", "Скорость", "Здоровье", "Урон", "Доп. урон", "Отброс"]
const TABLE := [
	["Лукьян", "hero.speed", "hero.max_health", "hero.stick_damage", "ball.bullet_damage_amount", "hero.rebound"],
	["Гриб", "mushroom.speed", "mushroom.health", "mushroom.damage", "mushroom.touch_damage", "mushroom.touch_push"],
	["Скелет", "game.siege_speed", "skeleton.max_health", "skeleton.shop_damage", "", ""],
	["Дом монстров", "", "game.first_house_health", "bomb.bomb_damage", "", ""],
	["Логово", "", "game.lair_health", "", "", ""],
	["Король", "king.walk_speed", "king.king_health", "king.damage", "king.stomp_damage", ""],
]
const MORE := [
	["Урон остальных шаров в броске", "ball.side_damage"],
	["Урон кругового удара", "hero.round_damage"],
	["Палка по грибу, домам и боссам", "balance.STICK_BIG"],
	["Урон лазера Королю", "hero.laser_boss_damage"],
	["Молния готова снова через, секунд", "hero.lightning_cooldown"],
	["Молния: сколько снимает у скелета и гриба", "hero.lightning_damage"],
	["Урон молнии Королю", "hero.lightning_boss_damage"],
	["Куда бьёт дальняя молния", "hero.lightning_reach"],
	["Молния отшвыривает скелетов", "hero.lightning_knock"],
	["Подкат: сколько снимает у скелета", "hero.slide_power"],
	["Магнит работает, секунд", "hero.magnet_time"],
	["Гриб возвращается через, секунд", "mushroom.pause_respawn"],
	["Разлёт бомб вокруг Лукьяна", "house.bomb_spread"],
	["Взрыв отшвыривает Лукьяна вбок", "bomb.blast_knock"],
	["Взрыв подбрасывает Лукьяна вверх", "bomb.blast_hop"],
	["Дом бросает бомбы раз в, секунд", "house.bomb_period"],
	["Паучков в бомбе логова", "house.royal_spiders"],
	["Укус паучка", "spider.damage"],
	["Яркость меток на земле", "fx.brightness"],
]
# Остальные вкладки: пояснение сверху и строчки «надпись, число»
const PAGES := {
	"Лавка": ["Цены улучшений — на вкладке «Улучшения»", [
		["Здоровье в первый день", "balance.SHOP_HEALTH"],
		["Крепнет за отбитую осаду", "balance.SHOP_PER_SIEGE"],
		["Ремонт возвращает здоровья", "balance.REPAIR_HEALTH"],
		["Ремонт стоит, костей", "balance.REPAIR_BONES"],
		["Ремонт дорожает за день, костей", "balance.REPAIR_BONES_PER_DAY"],
		["Синий алмаз, золота", "balance.DIAMOND.gold"],
		["Синий алмаз дорожает за уровень корзины", "balance.DIAMOND_PER_BASKET"],
		["Синих алмазов за бросок", "balance.THROW_DIAMONDS"],
		["Жизнь, красных алмазов", "balance.LIFE.red"],
		["Заряд лазера, красных алмазов", "balance.CHARGE.red"],
		["Запасных зарядов, не больше", "balance.MAX_SPARE_CHARGES"],
		["Обмен: отдать костей", "balance.EXCHANGE_GOLD.bones"],
		["…и получить золота", "balance.EXCHANGE_GOLD_GETS"],
		["Красный алмаз, костей", "balance.EXCHANGE_RED.bones"],
		["Осад до 1-го, 2-го… 5-го уровня", "balance.SIEGES_FOR_LEVEL"],
	]],
	"Ночь и волны": ["Время — в секундах. Новая длина дня и ночи начнётся со следующего утра, число скелетов — со следующей ночи", [
		["Утро, день и вечер, каждый", "game.morning_time"],
		["Ночь", "game.night_time"],
		["Скелетов в первую ночь", "game.skeleton_wave_count"],
		["Прибавляется каждую ночь", "game.skeleton_wave_growth"],
		["Скелетов за ночь, не больше", "game.skeleton_wave_max"],
		["Передышка между волнами", "game.wave_pause"],
		["Враги крепнут медленнее после дня", "balance.SLOW_AFTER_DAY"],
		["Одинокий скелет из чащи раз в", "game.wanderer_interval"],
		["Дом монстров появляется в день", "game.first_house_day"],
		["Логово появляется не раньше дня", "game.lair_day"],
		["Логово через, дней после гибели дома", "game.lair_after_house"],
		["Скелетов в войске Короля", "game.horde_skeletons"],
		["Паучков в войске Короля", "game.horde_spiders"],
	]],
	"Удары": ["Вокруг привычной паузы игрока стоит ловушка: попал — удар серии вышел. Время — в тысячных секунды: 100 — это 0,1 с", [
		["Промах в обе стороны: лёгкий, средний, сложный", "balance.COMBO_SPARE"],
		["И сразу после урока", "balance.COMBO_WIDE"],
		["Сужается за удачных серий", "balance.COMBO_WINS"],
	]],
	"Сложность": ["По три числа: лёгкий, средний, сложный. 100 % — столько, сколько написано на других вкладках", [
		["Все враги сразу", "balance.DIFFICULTY.enemies"],
		["Урон скелетов", "balance.DIFFICULTY.skeleton_damage"],
		["Урон Короля", "balance.DIFFICULTY.king_damage"],
		["Здоровье домов и Короля", "balance.DIFFICULTY.boss"],
		["Скелетов за ночь", "balance.DIFFICULTY.wave"],
		["Цены в лавке", "balance.DIFFICULTY.price"],
		["Гриб крепнет за день", "balance.DIFFICULTY.mushroom_growth"],
	]],
	"Доходы": ["Проценты — как часто выпадает", [
		["Скелет: костей", "balance.SKELETON_BONES"],
		["Скелет: монет", "skeleton.gold_coin_count"],
		["Скелет: сердечко", "skeleton.heart_chance"],
		["Скелет: магнит", "skeleton.magnet_chance"],
		["Гриб: монет", "mushroom.gold_coin_count"],
		["Гриб: алмазов", "mushroom.diamond_coin_count"],
		["Гриб: сердечко", "mushroom.heart_chance"],
		["Гриб: магнит", "mushroom.magnet_chance"],
		["Осада: золота", "balance.SIEGE_GOLD"],
		["Осада: алмазов", "balance.SIEGE_DIAMONDS"],
		["Дом и логово: золота", "balance.HOUSE_GOLD"],
		["Дом и логово: алмазов", "balance.HOUSE_DIAMONDS"],
		["Дом: красных алмазов", "balance.HOUSE_RED"],
		["Логово: красных алмазов", "balance.LAIR_RED"],
		["Король: золота", "king.gold_reward"],
		["Король: алмазов", "king.diamond_reward"],
		["Осада: красных алмазов", "balance.SIEGE_RED"],
	]],
	"Болото": ["Второй уровень. Меняется у тех, кто появится позже. Проценты: 100 % — как обычно", [
		["Хромой Король: здоровье", "lame.king_health"],
		["Хромой Король: скорость", "lame.walk_speed"],
		["Хромой Король: урон бадиком", "lame.damage"],
		["Баба-яга: здоровье", "yaga.full_health"],
		["Баба-яга: урон помелом", "yaga.broom_hit"],
		["Баба-яга: ожог от склянки", "yaga.burn"],
		["Свист Яги обрывает урон в", "yaga.whistle_breath"],
		["Избушка лечит Ягу на", "yaga.soup"],
		["Кикимора: урон когтей", "kikimora.claws"],
		["Кикимора: щиплет за ноги", "kikimora.pinch"],
		["Кикимора: крадёт из кармана, монет", "kikimora.pocket"],
		["Ворона: клюёт, если шляпы нет", "crow.peck"],
		["Без шляпы удары больнее", "balance.HATLESS_DAMAGE"],
		["Красный гриб: удар палкой", "balance.MUSHROOM_STICK"],
		["Красный гриб: здоровье", "balance.MUSHROOM_HEALTH"],
		["Синий гриб: отдых между молниями", "balance.MUSHROOM_LIGHTNING"],
		["Синий гриб: скорость", "balance.MUSHROOM_PACE"],
		["Золотой гриб: монет больше в, раз", "balance.MUSHROOM_GOLD"],
		["Золотой гриб: скелетов ночью", "balance.MUSHROOM_WAVE"],
		["Избушка: урон пинка", "balance.HUT_KICK"],
		["Избушка: пинок + за стены", "balance.HUT_KICK_GROWS"],
		["Гриб для лавки, костей", "balance.HUT_FOOD"],
		["Гриб для лавки: дороже за день", "balance.HUT_FOOD_PER_DAY"],
		["Избушка сердится, если потеряла", "balance.HUT_PATIENCE"],
		["Избушка отбивается, секунд", "balance.HUT_ANGRY"],
		["Избушка потом отдыхает, секунд", "balance.HUT_TIRED"],
		["Скелет: монет сверх обычного", "balance.SWAMP_SKELETON_GOLD"],
		["Скелет: костей сверх обычного", "balance.SWAMP_SKELETON_BONES"],
		["Гриб: монет сверх обычного", "balance.SWAMP_MUSHROOM_GOLD"],
		["Гриб: алмазов сверх обычного", "balance.SWAMP_MUSHROOM_DIAMONDS"],
		["Гриб: возвращается позже, секунд", "balance.SWAMP_MUSHROOM_REST"],
		["Кикимора: своих монет за удар", "balance.SWAMP_KIKIMORA_GOLD"],
		["Ворона: монет", "balance.CROW_GOLD"],
		["Папоротник: золота в кладе", "balance.FERN_GOLD"],
		["Папоротник: красных алмазов", "balance.FERN_RED"],
		["Папоротник чаще, если прокачан хуже", "balance.FERN_POOR"],
		["Полив папоротника, костей", "balance.WATER_BONES"],
		["Полив дорожает на, костей", "balance.WATER_MORE"],
		["Папоротник: запас времени, секунд", "balance.FERN_SPARE"],
		["Гроза: молния по герою", "balance.STORM_HERO"],
		["Гроза: молния по боссу", "balance.STORM_BOSS"],
		["Туман: скелетов ночью", "balance.FOG_WAVE"],
	]],
}
const NOTES := {
	"sound.Палка_взмах_1": "Первый удар серии",
	"sound.Палка_взмах_2": "Второй удар серии",
	"sound.Палка_взмах_3": "Третий удар серии",
	"sound.Палка_круговой": "Круговой удар",
	"sound.Палка_достаёт": "Первый удар после затишья",
	"sound.Гул_удара": "Низкий «бум» под сильные удары, гибель и взрывы",
	"sound.Глухой_удар": "«Бум» лавки под деревянным стуком",
	"sound.Корзина": "Удар пришёлся в корзину",
	"sound.Газ": "Шипит из-под земли и у грибницы",
	"sound.Из_могилы": "Скелеты лезут из-под земли",
	"sound.Шаг_земля": "У лавки, где вытоптано",
	"sound.Гриб_прыжок": "Исчез и появился за спиной",
	"sound.Лазер": "Взрыв, когда шар ударил в землю",
	"sound.Молния": "Треск молнии героя (W)",
	"sound.Лазер_заряд": "Шар растёт на конце палки",
	"sound.Печь_треск": "Заставка «Изба»",
	"sound.Муха": "Заставка «Изба»",
	"sound.Шмыг_носом": "Заставка «Изба»",
	"sound.Рукав": "Заставка «Изба»",
	"sound.Герой_ого": "Лавка встала на курьи ножки. Четыре попытки автора",
	"sound.Ворона_1": "Второй уровень: каркает перед броском за шляпой",
	"sound.Ворона_2": "Второй уровень: каркает перед броском за шляпой",
	"sound.Ворона_ранена": "Второй уровень: стукнули по вороне или её коряге",
	"sound.Кикимора_плеск": "Второй уровень: выныривает и ныряет",
	"sound.Кукушка": "Заставка «Изба»: кукует столько раз, какой уровень",
	"sound.Часы_тик": "Заставка «Изба»",
	"sound.Шаги_изба": "Заставка «Изба»",
	"sound.Собака": "Заставка «Изба»",
	"sound.Дверь_открылась": "Заставка «Изба»",
	"sound.Дверь_закрылась": "Заставка «Изба»",
	"balance.SHOP_PER_SIEGE": "Уже набранное за прошлые осады остаётся",
	"balance.EXCHANGE_GOLD.bones": "Обмен открывается после победы над войском Короля",
	"balance.EXCHANGE_RED.bones": "Обмен открывается после победы над войском Короля",
	"balance.SIEGES_FOR_LEVEL": "Каждое следующее не меньше прежнего",
	"balance.SIEGE_GOLD": "Умножается на номер ночи",
	"game.skeleton_wave_count": "На среднем уровне. В первые дни их меньше",
	"game.lair_after_house": "Пока первый дом стоит, логово не появится",
	"balance.DIFFICULTY.enemies": "Умножает урон скелетов и Короля, здоровье домов, Короля и гриба",
	"balance.DIFFICULTY.mushroom_growth": "Столько здоровья прибавляется грибу каждый день",
	"hero.speed": "Шагом. Бегом — вдвое быстрее",
	"hero.round_damage": "Попал в тройку и третье нажатие не отпустил. Бьёт всех вокруг",
	"hero.stick_damage": "Первый удар палкой по скелету. Второй — вдвое сильнее, третий — втрое",
	"ball.bullet_damage_amount": "Первый шар из корзины. Скелетам хватает любого",
	"hero.rebound": "Как далеко Лукьян отлетает от удара",
	"hero.lightning_cooldown": "Полоска под здоровьем наполняется за столько секунд",
	"hero.lightning_damage": "Без улучшения из лавки. Каждый уровень «Сильной молнии» прибавляет к этому",
	"hero.lightning_reach": "Ближняя молния бьёт вдвое ближе. Ранит всех от Лукьяна до места удара и чуть дальше",
	"hero.lightning_knock": "0 — не отшвыривает. Король не отлетает, грибы отскакивают, как от палки",
	"mushroom.health": "В первый день на среднем уровне. Дальше растёт каждый день",
	"mushroom.touch_damage": "Доля полного здоровья, если налететь на гриба",
	"game.siege_speed": "Скорость тех, кто идёт ночью к лавке",
	"skeleton.max_health": "Столько же он отнимает у Лукьяна, если налетит",
	"skeleton.shop_damage": "Урон лавке. На среднем уровне — вдвое больше",
	"bomb.bomb_damage": "Доля полного здоровья. Бомбы у дома и логова одинаковые",
	"bomb.blast_knock": "Скорость в середине круга, у края слабее. Обычный удар — «Отброс» Лукьяна. 0 — не отшвыривает",
	"bomb.blast_hop": "Скорость вверх в середине круга, у края слабее. 0 — не подбрасывает",
	"king.damage": "На среднем уровне Король бьёт слабее на пятую часть",
	"king.stomp_damage": "Топот по кругу. На среднем уровне — слабее на пятую часть",
	"house.bomb_period": "Логово бросает на четверть чаще",
	"spider.damage": "Сколько здоровья отнимает у Лукьяна. Паучки из бомб логова, чиха Короля и его войска",
	"fx.brightness": "Круг бомбы, прыжок и колдовской круг Короля. Меняется у новых меток",
}

# Вкладка «Улучшения»
const UPGRADES := [
	["Здоровье лавки", "walls"], ["Здоровье Лукьяна", "vitality"], ["Урон палки", "sword"], ["Шаров в броске", "basket"],
	["Дальность броска", "reach"], ["Сила подката", "slide"], ["Время магнита", "magnet"], ["Урон молнии", "lightning"],
]

static var edits := {}         # отличия от кода: имя -> число или список чисел
static var _code := {}           # числа из кода, прочитанные для панели
static var _peeking := false     # узел создан, только чтобы прочитать его числа

# Вкладка «Проверка»
const NOT_SAVED := "Проверка: игра не сохраняется"
static var testing := false      # проверочная игра: ничего не сохраняет
static var from_day := 0         # с какого дня её начать; 0 — обычная игра
static var from_upgrades := 0    # и сколько уровней улучшений уже куплено
static var immortal := false     # Лукьян не теряет здоровья
static var strong_shop := false  # лавка не рушится
static var show_combo := false   # ловушки серии ударов видно прямо в игре

static func start() -> void:
	for id in ids():
		if id.begins_with("balance."):
			_code[id] = _read_balance(id)  # пока там ещё числа из кода
	edits = read(NEW)
	_write_balance()

# ─── Числа в игре ────────────────────────────────────────────────────────────

## Вызывается из _init: кто потом создал узел и дал ему свои числа, тот и прав
static func apply(node: Object, who: String) -> void:
	if edits.is_empty() or _peeking:
		return
	for id: String in edits:
		if id.get_slice(".", 0) == who:
			_put(node, id, edits[id])

static func _put(node: Object, id: String, value: Variant) -> void:
	var field := id.get_slice(".", 1)
	if value is Array or not field in node:
		return
	if id == "house.bomb_period":
		node.royal_bomb_period *= float(value) / node.bomb_period
	node.set(field, value / 100.0 if id in PERCENT else value)

# balance.LIFE.red — это Balance.LIFE["red"]
static func _read_balance(id: String) -> Variant:
	var path := id.split(".")
	var value = (Balance as Script).get(path[1])
	if path.size() == 3:
		value = value[path[2]]
	var k := 100.0 if id in PERCENT else 1.0
	return value.map(func(n): return roundi(n * k)) if value is Array else roundi(value * k)

static func _write_balance() -> void:
	for id in ids():
		if not id.begins_with("balance."):
			continue
		var value = now(id)
		if id in PERCENT:
			value = value.map(func(n): return n / 100.0) if value is Array else value / 100.0
		var path: PackedStringArray = id.split(".")
		if path.size() == 3:
			(Balance as Script).get(path[1])[path[2]] = value
		else:
			(Balance as Script).set(path[1], value)

## Число, как оно сейчас в игре: утверждённое или из кода
static func now(id: String) -> Variant:
	return edits[id] if edits.has(id) else code(id)

## Во сколько раз число больше, чем в коде
static func share(id: String) -> float:
	return float(edits[id]) / code(id) if edits.has(id) else 1.0

## Число из кода, даже если сейчас действует другое
static func code(id: String) -> Variant:
	if not _code.has(id):
		var who := id.get_slice(".", 0)
		if who == "sound":
			_code[id] = Sounds.VOLUME[id.get_slice(".", 1)]
		elif who == "pick":
			_code[id] = 0
		elif who == "up":
			var numbers: Array = Balance.UPGRADES[id.get_slice(".", 1)][_kind(id)]
			_code[id] = numbers.map(func(n): return roundi(n * 100.0) if id in PERCENT else int(n))
		elif id == "mushroom.health":
			_code[id] = int(Balance.DIFFICULTY["mushroom_health"][Levels.MEDIUM])
		else:
			_peek(who)
	return _code[id]

static func _peek(who: String) -> void:
	_peeking = true
	var node: Node = load(SOURCES[who]).new()
	_peeking = false
	for id: String in LIMITS:
		var field := id.get_slice(".", 1)
		if id.get_slice(".", 0) == who and field in node:
			_code[id] = roundi(node.get(field) * (100.0 if id in PERCENT else 1.0))
	# Дом сразу создаёт себе помощников: без сцены их некому убрать
	for property in node.get_property_list():
		if property["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE:
			var part = node.get(property["name"])
			if part is Node and part.get_parent() == null:
				part.free()
	node.free()

# up.walls.price — это "bones" или "gold" в balance.gd
static func _kind(id: String) -> String:
	var kind := id.get_slice(".", 2)
	return money(id.get_slice(".", 1)) if kind == "price" else kind

static func money(upgrade: String) -> String:
	return "gold" if Balance.UPGRADES[upgrade].has("gold") else "bones"

# ─── Пределы ─────────────────────────────────────────────────────────────────

## Все числа, которые есть в панели
static func ids() -> Array:
	var all := LIMITS.keys()
	all.append_array(LISTS.filter(func(id): return not LIMITS.has(id)))
	for row in UPGRADES:
		for kind in ["step", "price", "red"]:
			all.append("up.%s.%s" % [row[1], kind])
	for sound in Sounds.VOLUME:
		all.append("sound." + sound)
		if not Sounds.variants(sound).is_empty():
			all.append("pick." + sound)
	return all

## Несколько чисел через запятую
static func is_list(id: String) -> bool:
	return id.begins_with("up.") or id in LISTS

## У списка пределы общие: от половины самого маленького числа до двух самых больших
static func limits(id: String) -> Array:
	if LIMITS.has(id):
		return LIMITS[id]
	if id.ends_with(".red"):
		return [0, 5]
	if id.begins_with("sound."):  # на 20 тише — почти не слышно, на 8 громче — уже кричит
		return [floori(code(id) - 20.0), ceili(code(id) + 8.0)]
	if id.begins_with("pick."):
		return [0, Sounds.variants(id.get_slice(".", 1)).keys().max()]
	var numbers: Array = code(id)
	return [maxi(roundi(numbers.min() / 2.0), 1), numbers.max() * 2]

static func limits_text(id: String) -> String:
	var ends := limits(id)
	if id.begins_with("sound."):
		return "от %d до %d дБ" % ends
	return "%d–%d%s" % [ends[0], ends[1], " %" if id in PERCENT else ""]

static func write(value: Variant) -> String:
	if value is float:
		return str(int(value)) if value == floorf(value) else "%.1f" % value
	return ", ".join(value.map(str)) if value is Array else str(value)

## Разбирает то, что напечатали: {"value": число или список} либо {"error": что не так}.
## Запятая, точка с запятой и пробел одинаково разделяют числа
static func check(id: String, text: String) -> Dictionary:
	if id.begins_with("sound."):
		return _check_sound(id, text)
	var many := is_list(id)
	var count: int = code(id).size() if many else 1
	var ends := limits(id)
	var need := "Нужно %s от %d до %d" % ["одно число" if not many else "%d чисел через запятую, каждое" % count, ends[0], ends[1]]
	var numbers := []
	for word in text.replace(";", " ").replace(",", " ").replace("%", " ").split(" ", false):
		if not word.is_valid_int():
			return {"error": need + ". Непонятно: «%s»" % word}
		numbers.append(word.to_int())
	if numbers.size() != count:
		return {"error": need + ". Сейчас чисел: %d" % numbers.size()}
	for number in numbers:
		if number < ends[0] or number > ends[1]:
			return {"error": need + ". А тут %d" % number}
	if id == "balance.SIEGES_FOR_LEVEL" and not _climbs(numbers):
		return {"error": "Каждое следующее число не меньше прежнего"}
	return {"value": numbers if many else numbers[0]}

# Децибелы бывают с половинкой, а число всегда одно: здесь запятая — то же, что точка
static func _check_sound(id: String, text: String) -> Dictionary:
	var ends := limits(id)
	var word := text.replace("дБ", "").replace(",", ".").replace("−", "-").strip_edges()
	if not word.is_valid_float() or word.to_float() < ends[0] or word.to_float() > ends[1]:
		return {"error": "Нужно одно число от %d до %d, можно с половинкой: -2.5" % ends}
	return {"value": snappedf(word.to_float(), 0.1)}

static func _climbs(numbers: Array) -> bool:
	var sorted := numbers.duplicate()
	sorted.sort()
	return sorted == numbers

# ─── Два файла ───────────────────────────────────────────────────────────────

## Новые числа начинают действовать, прежние уходят в OLD. false — ничего не изменилось
static func approve(numbers: Dictionary) -> bool:
	var fresh := {}
	for id in numbers:
		if numbers[id] != code(id):
			fresh[id] = numbers[id]
	if fresh == edits:
		return false
	_save(OLD, edits)
	_save(NEW, fresh)
	edits = fresh
	_write_balance()
	return true

## Отличия из файла. Лишнее пропускает, слишком большое и слишком маленькое возвращает в пределы
static func read(path: String) -> Dictionary:
	var found := {}
	var cfg := ConfigFile.new()
	if cfg.load(path) != OK or not cfg.has_section("numbers"):
		return found
	var known := ids()
	for id in cfg.get_section_keys("numbers"):
		if not id in known:
			continue
		var value = cfg.get_value("numbers", id)
		var ends := limits(id)
		if value is Array and is_list(id) and value.size() == code(id).size() \
				and value.all(func(n): return n is int or n is float):
			found[id] = value.map(func(n): return clampi(roundi(n), ends[0], ends[1]))
			if id == "balance.SIEGES_FOR_LEVEL":
				found[id].sort()
		elif id.begins_with("pick."):  # файла с таким номером нет — остаётся звук игры
			if value is int and Sounds.variants(id.get_slice(".", 1)).has(value):
				found[id] = value
		elif id.begins_with("sound.") and (value is int or value is float):
			found[id] = snappedf(clampf(value, ends[0], ends[1]), 0.1)
		elif (value is int or value is float) and not is_list(id):
			found[id] = clampi(roundi(value), ends[0], ends[1])
	return found

static func _save(path: String, numbers: Dictionary) -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("about", "text", "Числа из админской панели, только отличия от игры")
	for id in numbers:
		cfg.set_value("numbers", id, numbers[id])
	cfg.save(path)

# ─── Уже идущая игра ─────────────────────────────────────────────────────────

## Утверждённые числа — тем, кто уже на поле. before — какими они были: сила врагов умножена
## на сложность, поэтому меняем её во столько же раз, а не ставим число как есть
static func refresh(tree: SceneTree, before: Dictionary) -> void:
	var game := tree.current_scene
	if game == null or not game.has_method("retune"):
		return
	var alive := {"game": [game], "hero": [Signals.player], "mushroom": tree.get_nodes_in_group("mushrooms"),
		"king": tree.get_nodes_in_group("bosses").filter(func(boss): return boss is SkeletonKing), "house": tree.get_nodes_in_group("monster_houses")}
	for id in LIVE:
		var was = before.get(id, code(id))
		if was == now(id):
			continue
		for node in alive[id.get_slice(".", 0)]:
			if id == "house.bomb_period":
				node.royal_bomb_period *= float(now(id)) / was
			var field: String = id.get_slice(".", 1)
			var value: float = node.get(field) * float(now(id)) / was
			node.set(field, roundi(value) if node.get(field) is int else value)
	game.retune()

## Надпись в углу игры: не забыть, что она не такая, как у игроков
static func mark() -> String:
	var words := []
	if testing:
		words.append("проверка, не сохраняется")
	if immortal:
		words.append("Лукьян неуничтожим")
	if strong_shop:
		words.append("лавка не рушится")
	var changed := edits.keys().filter(func(id): return edits[id] != code(id)).size()  # перенесённые в код не в счёт
	if changed > 0:
		words.append("изменено чисел: %d" % changed)
	return ", ".join(words)

## Для Claude: что перенести в код
static func report(numbers: Dictionary) -> String:
	var lines := []
	for id in numbers:
		if numbers[id] != code(id):
			lines.append("%s: %s → %s%s" % [id, write(code(id)), write(numbers[id]), " %" if id in PERCENT else ""])
	return "\n".join(lines)
