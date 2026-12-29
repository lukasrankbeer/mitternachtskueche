extends Node3D
## Abspann: Die Sonne geht auf, beide sind zu Hause, Toaster und Frostbart schlafen.

var _age := 0.0

@onready var _sun: DirectionalLight3D = %Sun
@onready var _environment: WorldEnvironment = %Night
@onready var _text: Label = %Text
@onready var _hint: Label = %Hint


func _ready() -> void:
	MenuPage.add_controls()
	Pace.keep(self)
	Sfx.music("titel", "abspann")
	%Toaster.fall_asleep()
	var boss := Frostbart.new()
	$Tasse.hide()
	boss.position = Vector3(-3.4, 0, -4.8)
	boss.rotation.y = 0.35
	boss.scale = Vector3.ONE * 0.6
	add_child(boss)
	boss.stand_at(boss.position.z)
	boss.fall_asleep()
	var total := Game.STARS * Game.LEVELS.size()
	%Tafel.add_theme_stylebox_override("panel", Ui.panel(Ui.GOLD, 0.88, 30))
	var heading := Ui.label("Guten Morgen!", 88, Ui.GOLD, true)
	%List.add_child(heading)
	%List.move_child(heading, 0)
	_text.text += "\nSternenzucker: %d von %d%s" % [Game.all_stars(), total, "  Alle!" if Game.all_stars() == total else ""]
	_text.text += "\nStufe %d:  %s und %s" % [Growth.level(), Growth.title(Player.Kind.FUNKE), Growth.title(Player.Kind.EIS)]
	for p: Player in [%Funke, %Eis]:
		p.input = PlayerInput.keyboard(1)
		p.input.release_all()
	var rise := create_tween().set_parallel()
	rise.tween_property(_sun, "light_energy", 1.5, 7.0)
	rise.tween_property(_environment.environment, "background_color", Color("e58a6a"), 7.0)
	rise.tween_property(_environment.environment, "ambient_light_color", Color("ffc9a0"), 7.0)


func _process(delta: float) -> void:
	var before := _age
	_age += delta
	_hint.visible = _age > 3.0
	for i in 8:
		var beat := 1.0 + i * 1.3
		if before < beat and _age >= beat:
			var p: Player = [%Funke, %Eis][i % 2]
			p.launch(0.9)
			p.figure.call_out("Juhu!")
			Efx.burst(self, "konfetti", p.global_position + Vector3(0, 0.3, -0.4), 1.3)


func _unhandled_input(event: InputEvent) -> void:
	if _age > 3.0 and event.is_action_pressed(&"ui_accept"):
		Game.to_title()
