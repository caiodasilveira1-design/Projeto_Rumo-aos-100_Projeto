extends Control
## Faixa animada desenhada por cima da esteira, para dar a sensação de movimento.
## A posição e o tamanho vêm da cena; aqui fica só o desenho.

@export var espaco: float = 118.0

var deslocamento: float = 0.0


func _draw() -> void:
	var x := fmod(deslocamento, espaco) - espaco
	while x < size.x:
		draw_line(Vector2(x, 2), Vector2(x, size.y - 2), Color(0, 0, 0, 0.35), 3.0)
		draw_line(Vector2(x + 3, 2), Vector2(x + 3, size.y - 2), Color(1, 1, 1, 0.12), 2.0)
		x += espaco
