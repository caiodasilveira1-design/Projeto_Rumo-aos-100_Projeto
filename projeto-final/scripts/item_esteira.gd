extends Button
## Um ingrediente que passa na esteira. É um Button, então funciona com
## clique do mouse e com toque na tela (o Godot converte toque em clique).

signal tocado(item: Button)

const IconeIngrediente := preload("res://scripts/icone_ingrediente.gd")

const TAMANHO := Vector2(170, 200)
const COR_MARROM := Color(0.427, 0.267, 0.169)
const COR_CREME := Color(0.99, 0.95, 0.86)
const COR_VERMELHO := Color(0.651, 0.18, 0.165)
const COR_ACERTO := Color(0.2, 0.6, 0.27)
const COR_ERRO := Color(0.78, 0.18, 0.16)

var nome_ingrediente: String = ""
var correto: bool = false
## Verdadeiro depois que o item foi tocado (ou saiu da tela):
## a esteira para de movê-lo e ele não aceita novos toques.
var resolvido: bool = false

var icone: Control
var rotulo: Label


func configurar(p_nome: String, p_correto: bool) -> void:
	nome_ingrediente = p_nome
	correto = p_correto
	name = "Item_" + p_nome.validate_node_name()
	# Ingrediente do jogo, não botão de menu: não segue o tamanho dos botões.
	add_to_group("sem_ajuste_de_tamanho")
	# Tem som próprio (acerto ou aviso), tocado pela esteira: sem som de clique.
	add_to_group("sem_som_de_clique")
	custom_minimum_size = TAMANHO
	size = TAMANHO
	pivot_offset = TAMANHO / 2.0
	focus_mode = Control.FOCUS_NONE
	action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_aplicar_estilo(COR_CREME, COR_MARROM, COR_VERMELHO)

	icone = IconeIngrediente.new()
	icone.ingrediente = p_nome
	icone.position = Vector2(18, 10)
	icone.size = Vector2(TAMANHO.x - 36, 128)
	add_child(icone)

	rotulo = Label.new()
	rotulo.text = p_nome
	rotulo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rotulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rotulo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	rotulo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rotulo.position = Vector2(6, 138)
	rotulo.size = Vector2(TAMANHO.x - 12, 58)
	rotulo.add_theme_color_override("font_color", COR_MARROM)
	rotulo.add_theme_font_size_override("font_size", 26 if p_nome.length() <= 9 else 21)
	add_child(rotulo)

	pressed.connect(_ao_pressionar)


func _ao_pressionar() -> void:
	if not resolvido:
		tocado.emit(self)


func _estilo(fundo: Color, borda: Color) -> StyleBoxFlat:
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = fundo
	estilo.border_color = borda
	estilo.set_border_width_all(5)
	estilo.set_corner_radius_all(22)
	estilo.shadow_color = Color(0, 0, 0, 0.35)
	estilo.shadow_size = 6
	estilo.shadow_offset = Vector2(0, 4)
	return estilo


func _aplicar_estilo(fundo: Color, borda: Color, borda_destaque: Color) -> void:
	add_theme_stylebox_override("normal", _estilo(fundo, borda))
	add_theme_stylebox_override("hover", _estilo(fundo.lightened(0.3), borda_destaque))
	add_theme_stylebox_override("pressed", _estilo(fundo.darkened(0.08), borda_destaque))
	add_theme_stylebox_override("disabled", _estilo(fundo, borda))
	add_theme_stylebox_override("focus", StyleBoxEmpty.new())


## Ingrediente certo: fica verde, mostra ✓ e vai para a caixa verde.
func marcar_acerto(destino: Vector2) -> void:
	resolvido = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_aplicar_estilo(Color(0.85, 0.96, 0.84), COR_ACERTO, COR_ACERTO)
	icone.marca = "ok"
	var tween := create_tween()
	tween.tween_property(self, "scale", Vector2(1.15, 1.15), 0.15)
	tween.tween_interval(0.45)
	tween.tween_property(self, "position", destino - TAMANHO / 2.0, 0.75).set_trans(Tween.TRANS_SINE)
	tween.parallel().tween_property(self, "scale", Vector2(0.35, 0.35), 0.75)
	tween.parallel().tween_property(self, "modulate:a", 0.0, 0.75).set_ease(Tween.EASE_IN)
	tween.tween_callback(queue_free)


## Ingrediente errado: fica vermelho, mostra ✗, balança e vai para a caixa vermelha.
func marcar_erro(destino: Vector2) -> void:
	resolvido = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_aplicar_estilo(Color(0.99, 0.84, 0.82), COR_ERRO, COR_ERRO)
	icone.marca = "erro"
	var x := position.x
	var tween := create_tween()
	for deslocamento in [-14.0, 14.0, -10.0, 10.0, 0.0]:
		tween.tween_property(self, "position:x", x + deslocamento, 0.07)
	tween.tween_interval(0.5)
	tween.tween_property(self, "position", destino - TAMANHO / 2.0, 0.75).set_trans(Tween.TRANS_SINE)
	tween.parallel().tween_property(self, "scale", Vector2(0.35, 0.35), 0.75)
	tween.parallel().tween_property(self, "modulate:a", 0.0, 0.75).set_ease(Tween.EASE_IN)
	tween.tween_callback(queue_free)


## Centro do item em coordenadas globais (usado nos testes e nos efeitos).
func centro_global() -> Vector2:
	return global_position + TAMANHO / 2.0
