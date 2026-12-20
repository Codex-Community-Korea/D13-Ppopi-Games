extends Node

# Only one controller owns the viewport, input and soundtrack at any given time.
var game
var switching=false

func _ready():
	opening(false)

func opening(fresh:bool):
	game=preload("res://opening/core/game.gd").new()
	game.start_fresh=fresh
	game.next_chapter.connect(on_journal_closed)
	add_child(game)

func on_journal_closed(record,restoring:bool):
	if switching:return
	switching=true
	if not restoring:
		# In the first two days the scarf denotes the visible prop, not a keepsake.
		record.flags.erase("scarf")
		record.flags.erase("road_back")
		record.flags.erase("camp")
	call_deferred("switch_to",record,restoring)

func start_over():
	if switching:return
	switching=true
	call_deferred("switch_to",null,false)

func switch_to(record,restoring:bool):
	game.ambience.stop_all()
	remove_child(game)
	game.queue_free()
	if record==null:
		opening(true)
	else:
		game=preload("res://core/game.tscn").instantiate()
		game.r=record
		game.entering_campaign=true
		game.restoring_campaign=restoring
		game.restart_campaign.connect(start_over)
		add_child(game)
	switching=false
