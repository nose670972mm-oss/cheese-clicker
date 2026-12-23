extends TextureButton

signal queso_clicado

func _on_pressed() -> void:
	var tween: Tween = create_tween()
	tween.tween_property(self, "scale", Vector2(0.9, 0.9), 0.05)
	tween.tween_property(self, "scale", Vector2.ONE, 0.1)
	queso_clicado.emit()
