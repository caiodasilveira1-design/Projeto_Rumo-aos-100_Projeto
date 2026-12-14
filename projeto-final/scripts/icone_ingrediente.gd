extends Control
## Desenha um ícone simples, grande e bem contrastado para cada ingrediente,
## sem depender de imagens externas. Também desenha a marca de acerto (✓)
## ou de erro (✗) por cima do ícone.

## Nome do ingrediente, igual ao do catálogo (ex.: "Cenoura").
var ingrediente: String = "":
	set(valor):
		ingrediente = valor
		queue_redraw()

## "" (nenhuma), "ok" (acerto) ou "erro".
var marca: String = "":
	set(valor):
		marca = valor
		queue_redraw()

## Quando verdadeiro, desenha apenas a marca (usado na lista de ingredientes).
var somente_marca: bool = false

const COR_MARROM := Color(0.427, 0.267, 0.169)
const COR_ACERTO := Color(0.2, 0.6, 0.27)
const COR_ERRO := Color(0.78, 0.18, 0.16)

## nome em minúsculas -> [forma, cor principal, cor secundária]
const ESTILOS := {
	"alface": ["folhas", Color(0.55, 0.8, 0.3), Color(0.35, 0.62, 0.2)],
	"espinafre": ["folhas", Color(0.2, 0.52, 0.22), Color(0.12, 0.38, 0.14)],
	"tomate": ["redondo", Color(0.9, 0.2, 0.15), Color(0.3, 0.6, 0.2)],
	"batata": ["batata", Color(0.8, 0.62, 0.38), Color(0.58, 0.43, 0.26)],
	"abóbora": ["redondo", Color(0.96, 0.56, 0.14), Color(0.35, 0.55, 0.2)],
	"chuchu": ["redondo", Color(0.68, 0.83, 0.45), Color(0.4, 0.6, 0.25)],
	"maçã": ["redondo", Color(0.86, 0.14, 0.2), Color(0.3, 0.6, 0.2)],
	"laranja": ["redondo", Color(1.0, 0.6, 0.1), Color(0.3, 0.6, 0.2)],
	"cebola": ["redondo", Color(0.85, 0.66, 0.45), Color(0.6, 0.45, 0.3)],
	"alho": ["redondo", Color(0.97, 0.95, 0.88), Color(0.8, 0.75, 0.62)],
	"uva": ["uva", Color(0.52, 0.27, 0.62), Color(0.3, 0.6, 0.2)],
	"cenoura": ["cenoura", Color(0.96, 0.5, 0.1), Color(0.3, 0.65, 0.2)],
	"milho": ["milho", Color(1.0, 0.85, 0.25), Color(0.45, 0.7, 0.3)],
	"pepino": ["pepino", Color(0.25, 0.55, 0.22), Color(0.6, 0.82, 0.45)],
	"banana": ["banana", Color(1.0, 0.86, 0.28), Color(0.45, 0.33, 0.15)],
	"ovo": ["ovo", Color(0.99, 0.95, 0.86), Color(0.85, 0.8, 0.7)],
	"ovos": ["ovo", Color(0.99, 0.95, 0.86), Color(0.85, 0.8, 0.7)],
	"queijo": ["queijo", Color(1.0, 0.82, 0.3), Color(0.88, 0.62, 0.15)],
	"água": ["gota", Color(0.35, 0.65, 0.95), Color(0.8, 0.92, 1.0)],
	"leite": ["garrafa", Color(0.98, 0.98, 0.98), Color(0.3, 0.5, 0.85)],
	"azeite": ["garrafa", Color(0.72, 0.74, 0.2), Color(0.3, 0.45, 0.15)],
	"óleo": ["garrafa", Color(1.0, 0.84, 0.3), Color(0.9, 0.55, 0.1)],
	"mel": ["pote", Color(0.95, 0.65, 0.1), Color(0.6, 0.4, 0.2)],
	"café": ["pote", Color(0.35, 0.2, 0.1), Color(0.75, 0.2, 0.15)],
	"sal": ["po", Color(0.99, 0.99, 0.99), Color(0.5, 0.68, 0.85)],
	"açúcar": ["po", Color(1.0, 0.97, 0.9), Color(0.88, 0.55, 0.5)],
	"aveia": ["po", Color(0.88, 0.77, 0.55), Color(0.62, 0.45, 0.3)],
	"farinha de trigo": ["saco", Color(0.97, 0.94, 0.85), Color(0.75, 0.55, 0.3)],
	"arroz": ["saco", Color(0.98, 0.98, 0.95), Color(0.35, 0.55, 0.85)],
	"macarrão": ["saco", Color(1.0, 0.88, 0.5), Color(0.2, 0.45, 0.75)],
	"canela": ["canela", Color(0.62, 0.36, 0.18), Color(0.45, 0.25, 0.12)],
	"pimenta": ["pimenta", Color(0.88, 0.1, 0.1), Color(0.3, 0.6, 0.2)],
	"chocolate": ["barra", Color(0.4, 0.22, 0.12), Color(0.28, 0.14, 0.07)],
	"manteiga": ["barra", Color(1.0, 0.9, 0.5), Color(0.85, 0.72, 0.3)],
	"feijão": ["tigela", Color(0.38, 0.18, 0.12), Color(0.92, 0.86, 0.74)],
	"peixe": ["peixe", Color(0.55, 0.66, 0.78), Color(0.38, 0.48, 0.6)],
}


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)


func _draw() -> void:
	var c := size / 2.0
	var r := minf(size.x, size.y) / 2.0
	if somente_marca:
		_desenhar_marca(c, r * 0.92, true)
		return
	var estilo: Array = ESTILOS.get(ingrediente.to_lower(), ["letra", Color(0.98, 0.86, 0.62), COR_MARROM])
	call("_forma_" + str(estilo[0]), c, r * 0.9, estilo[1], estilo[2])
	if marca != "":
		var rm := r * 0.36
		_desenhar_marca(Vector2(size.x - rm, rm), rm, false)


# ---------------------------------------------------------------- marcas

func _desenhar_marca(centro: Vector2, raio: float, mostrar_vazio: bool) -> void:
	if marca == "":
		if mostrar_vazio:
			draw_arc(centro, raio * 0.85, 0.0, TAU, 32, COR_MARROM.lightened(0.3), maxf(2.0, raio * 0.14), true)
		return
	var cor := COR_ACERTO if marca == "ok" else COR_ERRO
	draw_circle(centro, raio, cor)
	draw_arc(centro, raio, 0.0, TAU, 32, Color.WHITE, maxf(2.0, raio * 0.12), true)
	var largura := maxf(3.0, raio * 0.26)
	if marca == "ok":
		var pontos := PackedVector2Array([
			centro + Vector2(-0.45, 0.0) * raio,
			centro + Vector2(-0.12, 0.35) * raio,
			centro + Vector2(0.5, -0.38) * raio,
		])
		draw_polyline(pontos, Color.WHITE, largura, true)
	else:
		var d := raio * 0.4
		draw_line(centro + Vector2(-d, -d), centro + Vector2(d, d), Color.WHITE, largura, true)
		draw_line(centro + Vector2(d, -d), centro + Vector2(-d, d), Color.WHITE, largura, true)


# ---------------------------------------------------------------- auxiliares

func _pontos_elipse(centro: Vector2, rx: float, ry: float, angulo: float = 0.0, n: int = 36) -> PackedVector2Array:
	var pontos := PackedVector2Array()
	for i in n:
		var a := TAU * float(i) / float(n)
		pontos.append(centro + Vector2(cos(a) * rx, sin(a) * ry).rotated(angulo))
	return pontos


func _contorno(pontos: PackedVector2Array, cor: Color, largura: float = 2.5) -> void:
	var fechado := pontos.duplicate()
	fechado.append(pontos[0])
	draw_polyline(fechado, cor, largura, true)


func _elipse(centro: Vector2, rx: float, ry: float, cor: Color, angulo: float = 0.0, com_contorno: bool = true) -> void:
	var pontos := _pontos_elipse(centro, rx, ry, angulo)
	draw_colored_polygon(pontos, cor)
	if com_contorno:
		_contorno(pontos, cor.darkened(0.4))


func _poligono(c: Vector2, r: float, relativos: Array, cor: Color, com_contorno: bool = true) -> void:
	var pontos := PackedVector2Array()
	for p in relativos:
		pontos.append(c + Vector2(p[0], p[1]) * r)
	draw_colored_polygon(pontos, cor)
	if com_contorno:
		_contorno(pontos, cor.darkened(0.4))


func _retangulo(c: Vector2, r: float, x1: float, y1: float, x2: float, y2: float, cor: Color, com_contorno: bool = true) -> void:
	_poligono(c, r, [[x1, y1], [x2, y1], [x2, y2], [x1, y2]], cor, com_contorno)


# ---------------------------------------------------------------- formas

func _forma_redondo(c: Vector2, r: float, c1: Color, c2: Color) -> void:
	_elipse(c + Vector2(0, r * 0.12), r * 0.8, r * 0.72, c1)
	_elipse(c + Vector2(-r * 0.32, -r * 0.12), r * 0.18, r * 0.11, c1.lightened(0.45), -0.5, false)
	draw_line(c + Vector2(0, -r * 0.55), c + Vector2(r * 0.06, -r * 0.85), Color(0.4, 0.27, 0.15), r * 0.1, true)
	_elipse(c + Vector2(r * 0.28, -r * 0.72), r * 0.26, r * 0.1, c2, -0.4)


func _forma_batata(c: Vector2, r: float, c1: Color, c2: Color) -> void:
	_elipse(c, r * 0.92, r * 0.62, c1, 0.2)
	for p in [Vector2(-0.45, -0.1), Vector2(0.2, -0.28), Vector2(0.45, 0.15), Vector2(-0.1, 0.25), Vector2(-0.6, 0.25)]:
		draw_circle(c + p * r, r * 0.055, c2)


func _forma_folhas(c: Vector2, r: float, c1: Color, c2: Color) -> void:
	var base := c + Vector2(0, r * 0.85)
	for i in range(-2, 3):
		var angulo := float(i) * 0.42
		var cor := c1 if i % 2 == 0 else c2
		var centro := base + Vector2(0, -r * 0.85).rotated(angulo)
		_elipse(centro, r * 0.3, r * 0.75, cor, angulo)
		draw_line(base, base + Vector2(0, -r * 1.45).rotated(angulo), cor.darkened(0.35), 2.0, true)


func _forma_cenoura(c: Vector2, r: float, c1: Color, c2: Color) -> void:
	for angulo in [-0.5, 0.0, 0.5]:
		_elipse(c + Vector2(0, -r * 0.62) + Vector2(0, -r * 0.2).rotated(angulo), r * 0.1, r * 0.3, c2, angulo)
	_poligono(c, r, [[-0.4, -0.6], [0.4, -0.6], [0.06, 0.98], [-0.06, 0.98]], c1)
	for y in [-0.3, 0.0, 0.3, 0.6]:
		draw_line(c + Vector2(-r * 0.2, r * y), c + Vector2(-r * 0.02, r * y), c1.darkened(0.3), 2.0, true)


func _forma_milho(c: Vector2, r: float, c1: Color, c2: Color) -> void:
	_elipse(c + Vector2(-r * 0.28, r * 0.12), r * 0.22, r * 0.82, c2, 0.35)
	_elipse(c + Vector2(r * 0.28, r * 0.12), r * 0.22, r * 0.82, c2, -0.35)
	_elipse(c, r * 0.34, r * 0.88, c1)
	for yy in range(-5, 6):
		for xx in [-1, 0, 1]:
			draw_circle(c + Vector2(xx * r * 0.16, yy * r * 0.14), r * 0.055, c1.darkened(0.18))


func _forma_pepino(c: Vector2, r: float, c1: Color, c2: Color) -> void:
	_elipse(c, r * 0.98, r * 0.38, c1, -0.6)
	_elipse(c, r * 0.7, r * 0.1, c2, -0.6, false)
	for t in [-0.6, -0.2, 0.2, 0.6]:
		draw_circle(c + Vector2(t * r, 0).rotated(-0.6) + Vector2(0, r * 0.18).rotated(-0.6), r * 0.04, c2)


func _forma_banana(c: Vector2, r: float, c1: Color, c2: Color) -> void:
	var centro := c + Vector2(0, -r * 0.6)
	var raio := r * 1.05
	draw_arc(centro, raio, PI * 0.2, PI * 0.8, 32, c1.darkened(0.3), r * 0.46, true)
	draw_arc(centro, raio, PI * 0.2, PI * 0.8, 32, c1, r * 0.38, true)
	draw_arc(centro, raio - r * 0.08, PI * 0.25, PI * 0.75, 32, c1.lightened(0.35), r * 0.07, true)
	for a in [PI * 0.2, PI * 0.8]:
		draw_circle(centro + Vector2(cos(a), sin(a)) * raio, r * 0.1, c2)


func _forma_ovo(c: Vector2, r: float, c1: Color, _c2: Color) -> void:
	if ingrediente.to_lower() == "ovos":
		_elipse(c + Vector2(-r * 0.34, r * 0.06), r * 0.44, r * 0.6, c1)
		_elipse(c + Vector2(r * 0.34, r * 0.16), r * 0.44, r * 0.6, c1)
		_elipse(c + Vector2(r * 0.22, -r * 0.1), r * 0.1, r * 0.16, Color.WHITE, 0.0, false)
	else:
		_elipse(c, r * 0.62, r * 0.84, c1)
		_elipse(c + Vector2(-r * 0.2, -r * 0.3), r * 0.12, r * 0.2, Color.WHITE, 0.0, false)


func _forma_queijo(c: Vector2, r: float, c1: Color, c2: Color) -> void:
	_poligono(c, r, [[-0.85, -0.05], [0.85, -0.5], [0.85, -0.05]], c1.lightened(0.2))
	_retangulo(c, r, -0.85, -0.05, 0.85, 0.6, c1)
	for p in [Vector2(-0.45, 0.25), Vector2(0.1, 0.35), Vector2(0.5, 0.15), Vector2(0.35, -0.22)]:
		draw_circle(c + p * r, r * 0.1, c2)


func _forma_gota(c: Vector2, r: float, c1: Color, c2: Color) -> void:
	_poligono(c, r, [[-0.52, 0.0], [0.0, -0.95], [0.52, 0.0]], c1, false)
	draw_circle(c + Vector2(0, r * 0.28), r * 0.6, c1)
	_elipse(c + Vector2(-r * 0.22, r * 0.2), r * 0.1, r * 0.22, c2, 0.3, false)


func _forma_garrafa(c: Vector2, r: float, c1: Color, c2: Color) -> void:
	_retangulo(c, r, -0.42, -0.25, 0.42, 0.92, c1)
	_retangulo(c, r, -0.16, -0.75, 0.16, -0.25, c1)
	_retangulo(c, r, -0.2, -0.95, 0.2, -0.72, c2)
	_retangulo(c, r, -0.42, 0.15, 0.42, 0.55, c2, false)


func _forma_pote(c: Vector2, r: float, c1: Color, c2: Color) -> void:
	_retangulo(c, r, -0.58, -0.35, 0.58, 0.85, c1)
	_retangulo(c, r, -0.66, -0.62, 0.66, -0.35, c2)
	_retangulo(c, r, -0.58, 0.05, 0.58, 0.45, Color(1, 1, 1, 0.85), false)


func _forma_po(c: Vector2, r: float, c1: Color, c2: Color) -> void:
	_elipse(c + Vector2(0, r * 0.08), r * 0.62, r * 0.5, c1)
	var tigela := PackedVector2Array()
	var centro := c + Vector2(0, r * 0.2)
	for i in 21:
		var a := PI * float(i) / 20.0
		tigela.append(centro + Vector2(cos(a) * r * 0.9, sin(a) * r * 0.7))
	draw_colored_polygon(tigela, c2)
	_contorno(tigela, c2.darkened(0.4))
	draw_line(centro + Vector2(-r * 0.9, 0), centro + Vector2(r * 0.9, 0), c2.darkened(0.4), 3.0, true)


func _forma_tigela(c: Vector2, r: float, c1: Color, c2: Color) -> void:
	_forma_po(c, r, c1, c2)
	for p in [Vector2(-0.3, -0.05), Vector2(0.1, -0.2), Vector2(0.35, 0.0), Vector2(-0.05, 0.05), Vector2(-0.4, 0.12)]:
		_elipse(c + p * r, r * 0.09, r * 0.06, c1.lightened(0.25), 0.4, false)


func _forma_saco(c: Vector2, r: float, c1: Color, c2: Color) -> void:
	_poligono(c, r, [[-0.3, -0.48], [0.3, -0.48], [0.45, -0.9], [-0.45, -0.9]], c1)
	_poligono(c, r, [[-0.55, -0.48], [0.55, -0.48], [0.72, 0.92], [-0.72, 0.92]], c1)
	_poligono(c, r, [[-0.6, 0.05], [0.6, 0.05], [0.65, 0.45], [-0.65, 0.45]], c2, false)
	draw_line(c + Vector2(-r * 0.32, -r * 0.5), c + Vector2(r * 0.32, -r * 0.5), c2.darkened(0.3), r * 0.08, true)


func _forma_canela(c: Vector2, r: float, c1: Color, _c2: Color) -> void:
	for deslocamento in [-0.35, 0.0, 0.35]:
		var a := c + Vector2(-r * 0.75, r * (deslocamento + 0.3))
		var b := c + Vector2(r * 0.75, r * (deslocamento - 0.3))
		draw_line(a, b, c1.darkened(0.35), r * 0.26, true)
		draw_line(a, b, c1, r * 0.18, true)


func _forma_pimenta(c: Vector2, r: float, c1: Color, c2: Color) -> void:
	_elipse(c + Vector2(0, r * 0.1), r * 0.88, r * 0.3, c1, 0.5)
	draw_line(c + Vector2(-r * 0.68, -r * 0.3), c + Vector2(-r * 0.85, -r * 0.6), c2, r * 0.12, true)


func _forma_barra(c: Vector2, r: float, c1: Color, c2: Color) -> void:
	_retangulo(c, r, -0.78, -0.55, 0.78, 0.55, c1)
	for x in [-0.26, 0.26]:
		draw_line(c + Vector2(r * x, -r * 0.55), c + Vector2(r * x, r * 0.55), c2, 3.0, true)
	draw_line(c + Vector2(-r * 0.78, 0), c + Vector2(r * 0.78, 0), c2, 3.0, true)


func _forma_peixe(c: Vector2, r: float, c1: Color, c2: Color) -> void:
	_poligono(c, r, [[0.45, 0.0], [0.95, -0.45], [0.95, 0.45]], c2)
	_elipse(c + Vector2(-r * 0.12, 0), r * 0.7, r * 0.42, c1)
	draw_circle(c + Vector2(-r * 0.5, -r * 0.08), r * 0.1, Color.WHITE)
	draw_circle(c + Vector2(-r * 0.52, -r * 0.08), r * 0.05, Color.BLACK)


func _forma_uva(c: Vector2, r: float, c1: Color, c2: Color) -> void:
	draw_line(c + Vector2(0, -r * 0.55), c + Vector2(r * 0.1, -r * 0.9), Color(0.4, 0.27, 0.15), r * 0.08, true)
	_elipse(c + Vector2(r * 0.3, -r * 0.75), r * 0.25, r * 0.1, c2, -0.3)
	var linhas := [[-0.44, -0.4, 4], [-0.3, -0.05, 3], [-0.15, 0.3, 2], [0.0, 0.62, 1]]
	for linha in linhas:
		for i in int(linha[2]):
			var p := c + Vector2(float(linha[0]) + i * 0.3, float(linha[1])) * r
			draw_circle(p, r * 0.17, c1)
			draw_arc(p, r * 0.17, 0.0, TAU, 20, c1.darkened(0.35), 2.0, true)


func _forma_letra(c: Vector2, r: float, c1: Color, c2: Color) -> void:
	draw_circle(c, r * 0.8, c1)
	draw_arc(c, r * 0.8, 0.0, TAU, 36, c2, 3.0, true)
	var fonte := ThemeDB.fallback_font
	var tamanho := int(r * 0.9)
	var letra := ingrediente.left(1).to_upper()
	var medida := fonte.get_string_size(letra, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho)
	draw_string(fonte, c + Vector2(-medida.x / 2.0, medida.y * 0.32), letra, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho, c2)
