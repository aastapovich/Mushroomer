class_name LeaveScene
extends Cutscene
## Лукьян дошёл по следу монет до конца пути: лес коротко гаснет, в темноте проступает корзина, гриб в ней подмигивает (basket_shot.gd),
## и он идёт домой (home_scene.gd).
## Сложность и всё собранное по дороге — с ним.

var game: Node2D

func _ready() -> void:
	super._ready()
	_play()

func _play() -> void:
	move_child(_black, _top.get_index())   # темнеет только картинка: титр уже читается
	say(Story.TRAIL_LOST)
	await fade(1.0, 0.9)
	var voices := forest(false)     # стемнело: птиц уже не слышно
	voices.hush(0.8, 0.8)
	voices.night(1.4)
	var shot := BasketShot.new()
	add_child(shot)
	move_child(shot, 0)
	fade(0.0, 0.8)
	await shot.play(self, Story.FAREWELL_SCENE[4])
	clear_caption()
	voices.hush(0.0, 0.7)
	await fade(1.0, 0.7)
	Home.go(get_tree(), game.level_number)
