extends Button
## Um ingrediente que passa na esteira. É um Button, então funciona com
## clique do mouse e com toque na tela (o Godot converte toque em clique).
## O visual fica em cenas/item_esteira.tscn; aqui fica o comportamento.

signal tocado(item: Button)

const TAMANHO := Vector2(170, 200)

@export var estilo_normal: StyleBox
@export var estilo_hover: StyleBox
@export var estilo_pressed: StyleBox
@export var estilo_acerto: StyleBox
@export var estilo_erro: StyleBox
@export var estilo_foco: StyleBox

var icone
var rotulo: Label

var nome_ingrediente: String = ""
var correto: bool = false
## Verdadeiro depois que o item foi tocado (ou saiu da tela):
## a esteira para de movê-lo e ele não aceita novos toques.
var resolvido: bool = false


func configurar(p_nome: String, p_correto: bool) -> void:
	# A cena já está instanciada, mas ainda não entrou na árvore: por isso
	# os nós são resolvidos aqui, e não com @onready.
	icone = get_node("Icone")
	rotulo = get_node("Rotulo")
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
	icone.ingrediente = p_nome
	rotulo.text = p_nome
	rotulo.add_theme_font_size_override("font_size", 26 if p_nome.length() <= 9 else 21)
	_aplicar_estilos(estilo_normal, estilo_hover, estilo_pressed, estilo_normal)
	pressed.connect(_ao_pressionar)


func _ao_pressionar() -> void:
	if not resolvido:
		tocado.emit(self)


func _aplicar_estilos(normal: StyleBox, hover: StyleBox, pressionado: StyleBox, desativado: StyleBox) -> void:
	add_theme_stylebox_override("normal", normal)
	add_theme_stylebox_override("hover", hover)
	add_theme_stylebox_override("pressed", pressionado)
	add_theme_stylebox_override("disabled", desativado)
	add_theme_stylebox_override("focus", estilo_foco)


## Ingrediente certo: fica verde, mostra ✓ e vai para a caixa verde.
func marcar_acerto(destino: Vector2) -> void:
	resolvido = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_aplicar_estilos(estilo_acerto, estilo_acerto, estilo_acerto, estilo_acerto)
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
	_aplicar_estilos(estilo_erro, estilo_erro, estilo_erro, estilo_erro)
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
