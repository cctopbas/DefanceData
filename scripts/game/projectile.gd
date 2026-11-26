extends Node2D
class_name Projectile

var _target: Node2D
var _target_pos: Vector2 = Vector2.ZERO
var _damage: float = 10.0
var _pierce: float = 0.0
var _splash: float = 0.0
var _is_crit: bool = false
var _color: Color = Color.CYAN
var _speed: float = 480.0
var _virus_parent: Node2D

func setup(p_target: Node2D, p_dmg: float, p_splash: float, p_crit: bool, p_color: Color, p_virus_parent: Node2D, p_pierce: float = 0.0) -> void:
	_target = p_target
	if is_instance_valid(_target):
		_target_pos = _target.global_position
	_damage = p_dmg
	_pierce = p_pierce
	_splash = p_splash
	_is_crit = p_crit
	_color = p_color
	_virus_parent = p_virus_parent
	if _splash > 0.0:
		_speed = 320.0

func _process(delta: float) -> void:
	if is_instance_valid(_target) and not _target.is_queued_for_deletion():
		_target_pos = _target.global_position

	var diff := _target_pos - global_position
	var step := _speed * delta
	if diff.length() <= step:
		_impact()
		queue_free()
		return

	global_position += diff.normalized() * step
	queue_redraw()

func _impact() -> void:
	if _splash > 0.0 and _virus_parent != null:
		for v in _virus_parent.get_children():
			if is_instance_valid(v) and not v.is_queued_for_deletion():
				if _target_pos.distance_to(v.global_position) <= _splash:
					v.take_damage(_damage, _pierce)
		AudioManager.play_sfx("hit")
	elif is_instance_valid(_target) and not _target.is_queued_for_deletion():
		_target.take_damage(_damage, _pierce)
		AudioManager.play_sfx("hit")

func _draw() -> void:
	var r := 4.5 if _is_crit else 3.0
	draw_circle(Vector2.ZERO, r, Color.WHITE if _is_crit else _color)
	draw_circle(Vector2.ZERO, r + 2.0, Color(_color.r, _color.g, _color.b, 0.3))
