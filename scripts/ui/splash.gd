extends Control

var _elapsed: float = 0.0
var _duration: float = 1.35
var _label: Label
var _done: bool = false

func _ready() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.027, 0.043, 0.071, 1.0)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 14)
	center.add_child(vbox)

	var title := Label.new()
	title.text = "DEFANCE DATA"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 42)
	title.add_theme_color_override("font_color", Color(0.18, 0.88, 0.96, 1.0))
	vbox.add_child(title)

	_label = Label.new()
	_label.text = LocalizationManager.tr_key("splash_init")
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.add_theme_font_size_override("font_size", 16)
	_label.add_theme_color_override("font_color", Color(0.62, 0.74, 0.88, 1.0))
	vbox.add_child(_label)

	modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 1.0, 0.35)

func _process(delta: float) -> void:
	if _done:
		return
	_elapsed += delta
	queue_redraw()
	if _elapsed >= _duration:
		_go_to_menu()

func _draw() -> void:
	var c := size * 0.5
	var angle := _elapsed * 3.2
	draw_arc(c, 130.0, angle, angle + PI * 1.4, 48, Color(0.18, 0.88, 0.96, 0.25), 3.0)
	draw_arc(c, 150.0, -angle * 0.7, -angle * 0.7 + PI * 1.1, 48, Color(0.28, 0.92, 0.56, 0.18), 2.0)

func _input(event: InputEvent) -> void:
	if _done:
		return
	if (event is InputEventMouseButton and event.pressed) or (event is InputEventKey and event.pressed):
		_go_to_menu()

func _go_to_menu() -> void:
	if _done:
		return
	_done = true
	get_tree().change_scene_to_file("res://scenes/MainMenu.tscn")
