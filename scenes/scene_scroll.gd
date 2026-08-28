extends Control

@export var duration_sec := 8.0

var elapsed := 0.0

func _ready() -> void:
	size = Vector2(720, 480)

func _process(delta: float) -> void:
	elapsed += delta
	var p := clampf(elapsed / maxf(duration_sec, 0.001), 0.0, 1.0)
	$ScrollLabel.position.x = lerpf(720.0, -600.0, p)
	$Bounce.position = Vector2(320.0, 200.0 + 140.0 * sin(elapsed * PI))
