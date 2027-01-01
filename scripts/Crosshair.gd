extends Control

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _draw() -> void:
	var center = size * 0.5
	var color = Color(0.95, 0.95, 0.85, 0.9)
	draw_line(center + Vector2(-14, 0), center + Vector2(-5, 0), color, 2.0)
	draw_line(center + Vector2(5, 0), center + Vector2(14, 0), color, 2.0)
	draw_line(center + Vector2(0, -14), center + Vector2(0, -5), color, 2.0)
	draw_line(center + Vector2(0, 5), center + Vector2(0, 14), color, 2.0)
	draw_circle(center, 1.5, color)
