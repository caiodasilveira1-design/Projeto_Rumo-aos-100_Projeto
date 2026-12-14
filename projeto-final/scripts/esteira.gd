extends Control
## Fase da esteira de alimentos.
##
## O jogador escolhe uma receita no livro de receitas (a escolha fica no
## autoload "Dados"). Aqui os ingredientes passam pela esteira e o jogador
## toca nos que fazem parte da receita, deixando passar os outros.
## Os ingredientes vêm do catálogo em CatalogooReceitas.gd.

const Catalogo := preload("res://scripts/CatalogooReceitas.gd")
const ItemEsteira := preload("res://scripts/item_esteira.gd")
const IconeIngrediente := preload("res://scripts/icone_ingrediente.gd")

const CENA_PROXIMA_FASE := "res://cenas/balança.tscn"
const CENA_LIVRO := "res://cenas/livro_de_receitas.tscn"
const CENA_JOGOS := "res://cenas/jogos.tscn"

const COR_VERMELHO := Color(0.651, 0.18, 0.165)
const COR_MARROM := Color(0.427, 0.267, 0.169)
const COR_CREME := Color(0.99, 0.95, 0.86)
const COR_TEXTO_BOTAO := Color(0.973, 0.875, 0.659)
const COR_ACERTO := Color(0.16, 0.5, 0.22)
const COR_ERRO := Color(0.72, 0.15, 0.13)

## Ingredientes "intrusos" além dos que já existem nas outras receitas.
const DISTRATORES_EXTRAS := [
	"Chocolate", "Café", "Arroz", "Feijão", "Peixe", "Maçã", "Uva",
	"Cebola", "Alho", "Mel", "Pimenta", "Manteiga", "Macarrão", "Laranja",
]

## Posição da superfície da esteira na imagem de fundo (fração da altura).
const ESTEIRA_TOPO := 0.50
const ESTEIRA_BASE := 0.565
const ESPACO_COSTURA := 118.0

## Velocidade da esteira (pixels por segundo). Devagar, para dar tempo de ler.
@export var velocidade: float = 80.0
## Distância entre um ingrediente e o próximo (maior que a largura do card,
## assim os ingredientes nunca ficam um em cima do outro).
@export var espaco_entre_itens: float = 250.0
## Quantos enganos seguidos (toque errado ou ingrediente que passou) antes
## de pausar e oferecer "Continuar" ou "Tentar de novo".
@export var max_erros: int = 3

var id_receita: String = ""
var receita: Dictionary = {}
var necessarios: Array[String] = []
var coletados: Array[String] = []
var distratores: Array[String] = []
var erros: int = 0
var total_acertos: int = 0
var total_toques_errados: int = 0
var total_perdidos: int = 0
var em_jogo: bool = false

var _rng := RandomNumberGenerator.new()
var _desde_ultimo_correto: int = 0
var _ultimo_nome: String = ""
var _dados: Node

# Interface
var camada_itens: Control
var faixa: Control
var lbl_receita: Label
var lbl_instrucao: Label
var lbl_contador: Label
var lbl_feedback: Label
var lista_chips: HFlowContainer
var chips: Dictionary = {}
var painel_conclusao: Control
var lbl_conclusao: Label
var painel_erros: Control
var painel_escolha: Control
var btn_voltar: Button
var btn_recomecar: Button
var btn_proxima: Button
var btn_jogar_novamente: Button
var btn_outra_receita: Button
var btn_continuar: Button
var btn_tentar_novamente: Button
var botoes_escolha: Dictionary = {}


## Faixa animada desenhada por cima da esteira, para dar a sensação de movimento.
class FaixaEsteira extends Control:
	var deslocamento: float = 0.0
	var espaco: float = 118.0

	func _draw() -> void:
		var x := fmod(deslocamento, espaco) - espaco
		while x < size.x:
			draw_line(Vector2(x, 2), Vector2(x, size.y - 2), Color(0, 0, 0, 0.35), 3.0)
			draw_line(Vector2(x + 3, 2), Vector2(x + 3, size.y - 2), Color(1, 1, 1, 0.12), 2.0)
			x += espaco


func _ready() -> void:
	_rng.randomize()
	_dados = get_node_or_null("/root/Dados")
	_construir_interface()
	resized.connect(_ao_redimensionar)
	_ao_redimensionar()
	var escolhida: String = _dados.receita_escolhida if _dados else ""
	if Catalogo.RECEITAS.has(escolhida):
		iniciar_fase(escolhida)
	else:
		_mostrar_escolha_receita()


# ================================================================ lógica

func iniciar_fase(p_id: String) -> void:
	id_receita = p_id
	receita = Catalogo.RECEITAS[p_id]
	if _dados:
		_dados.receita_escolhida = p_id
	necessarios.clear()
	for ingrediente in receita["ingredientes"]:
		if not necessarios.has(ingrediente):
			necessarios.append(ingrediente)
	coletados.clear()
	erros = 0
	total_acertos = 0
	total_toques_errados = 0
	total_perdidos = 0
	_desde_ultimo_correto = 0
	_ultimo_nome = ""
	distratores = _montar_distratores()

	for item in camada_itens.get_children():
		item.queue_free()
		camada_itens.remove_child(item)

	painel_conclusao.visible = false
	painel_erros.visible = false
	painel_escolha.visible = false
	lbl_receita.text = "Receita: " + str(receita["nome"])
	_montar_lista()
	_atualizar_contador()
	_mostrar_feedback("Toque nos ingredientes da receita.", COR_MARROM)
	_preencher_esteira_inicial()
	em_jogo = true


func reiniciar() -> void:
	iniciar_fase(id_receita)


func _normalizar(texto: String) -> String:
	var t := texto.strip_edges().to_lower()
	if t.length() > 3 and t.ends_with("s"):
		t = t.left(t.length() - 1)
	return t


## Ingredientes que NÃO fazem parte da receita: os das outras receitas do
## catálogo mais alguns extras. "Ovo" e "Ovos" contam como o mesmo.
func _montar_distratores() -> Array[String]:
	var proibidos := {}
	for n in necessarios:
		proibidos[_normalizar(n)] = true
	var resultado: Array[String] = []
	var candidatos: Array = []
	for chave in Catalogo.RECEITAS:
		candidatos.append_array(Catalogo.RECEITAS[chave]["ingredientes"])
	candidatos.append_array(DISTRATORES_EXTRAS)
	for candidato in candidatos:
		var chave_norm := _normalizar(candidato)
		if not proibidos.has(chave_norm):
			proibidos[chave_norm] = true
			resultado.append(candidato)
	return resultado


func itens_na_esteira() -> Array:
	var lista: Array = []
	for item in camada_itens.get_children():
		if not item.resolvido:
			lista.append(item)
	return lista


func _pendentes_fora_da_esteira() -> Array[String]:
	var na_esteira := {}
	for item in itens_na_esteira():
		na_esteira[item.nome_ingrediente] = true
	var lista: Array[String] = []
	for n in necessarios:
		if not coletados.has(n) and not na_esteira.has(n):
			lista.append(n)
	return lista


## Escolhe o próximo ingrediente: mistura certos e errados, mas garante que
## um ingrediente da receita apareça pelo menos a cada 3 itens.
func _sortear_proximo() -> Array:
	var pendentes := _pendentes_fora_da_esteira()
	var forcar := _desde_ultimo_correto >= 2
	if not pendentes.is_empty() and (forcar or _rng.randf() < 0.5):
		_desde_ultimo_correto = 0
		var nome_certo: String = pendentes[_rng.randi_range(0, pendentes.size() - 1)]
		_ultimo_nome = nome_certo
		return [nome_certo, true]
	_desde_ultimo_correto += 1
	var nome_errado: String = distratores[_rng.randi_range(0, distratores.size() - 1)]
	if nome_errado == _ultimo_nome and distratores.size() > 1:
		nome_errado = distratores[(distratores.find(nome_errado) + 1) % distratores.size()]
	_ultimo_nome = nome_errado
	return [nome_errado, false]


func _criar_item(x: float) -> void:
	var sorteio := _sortear_proximo()
	var item := ItemEsteira.new()
	item.configurar(sorteio[0], sorteio[1])
	item.position = Vector2(x, _y_dos_itens())
	item.tocado.connect(_ao_tocar_item)
	camada_itens.add_child(item)


func _x_inicial() -> float:
	return -ItemEsteira.TAMANHO.x


func _y_dos_itens() -> float:
	return size.y * (ESTEIRA_BASE - 0.01) - ItemEsteira.TAMANHO.y


func _preencher_esteira_inicial() -> void:
	# Já começa com ingredientes na esteira, para ninguém ficar esperando.
	var x := size.x * 0.62
	while x >= _x_inicial():
		_criar_item(x)
		x -= espaco_entre_itens


func _process(delta: float) -> void:
	if not em_jogo:
		return
	faixa.deslocamento += velocidade * delta
	faixa.queue_redraw()
	var menor_x := INF
	for item in camada_itens.get_children():
		if item.resolvido:
			continue
		item.position.x += velocidade * delta
		if item.position.x > size.x + 10.0:
			_item_saiu(item)
			continue
		menor_x = minf(menor_x, item.position.x)
	if menor_x == INF or menor_x >= _x_inicial() + espaco_entre_itens:
		_criar_item(_x_inicial())


func _item_saiu(item: Button) -> void:
	item.resolvido = true
	camada_itens.remove_child(item)
	item.queue_free()
	if item.correto and not coletados.has(item.nome_ingrediente):
		total_perdidos += 1
		Sons.tocar("aviso")
		_registrar_engano("%s passou! Fique de olho, ele vai voltar." % item.nome_ingrediente)


func _ao_tocar_item(item: Button) -> void:
	if not em_jogo or item.resolvido:
		return
	if item.correto and not coletados.has(item.nome_ingrediente):
		coletados.append(item.nome_ingrediente)
		total_acertos += 1
		item.marcar_acerto(_posicao_caixa(true))
		Sons.tocar("ingrediente_certo", true)
		_marcar_chip(item.nome_ingrediente)
		_atualizar_contador()
		_mostrar_feedback("Muito bem! %s faz parte da receita." % item.nome_ingrediente, COR_ACERTO)
		if coletados.size() >= necessarios.size():
			em_jogo = false
			get_tree().create_timer(1.2).timeout.connect(_mostrar_conclusao)
	else:
		total_toques_errados += 1
		item.marcar_erro(_posicao_caixa(false))
		Sons.tocar("aviso")
		_registrar_engano("%s não faz parte desta receita." % item.nome_ingrediente)


func _registrar_engano(mensagem: String) -> void:
	erros += 1
	_mostrar_feedback(mensagem, COR_ERRO)
	if erros >= max_erros:
		em_jogo = false
		painel_erros.visible = true


func continuar_apos_erros() -> void:
	erros = 0
	painel_erros.visible = false
	_mostrar_feedback("Vamos lá! Toque nos ingredientes da lista.", COR_MARROM)
	em_jogo = true


func _posicao_caixa(certa: bool) -> Vector2:
	# Caixa verde à esquerda (certos) e vermelha à direita (errados) no fundo.
	return Vector2(size.x * (0.07 if certa else 0.93), size.y * 0.86)


func _mostrar_conclusao() -> void:
	if not is_inside_tree():
		return
	if _dados:
		_dados.ingredientes_coletados = coletados.duplicate()
	lbl_conclusao.text = "Você separou todos os ingredientes da\n%s.\n\nAcertos: %d     Enganos: %d" % [
		receita["nome"], total_acertos, total_toques_errados + total_perdidos]
	painel_erros.visible = false
	painel_conclusao.visible = true
	Sons.tocar("receita_concluida")
	Sons.abaixar_musica(2.0)


# ================================================================ navegação

func _ir_para(cena: String) -> void:
	get_tree().change_scene_to_file(cena)


func _on_voltar_pressed() -> void:
	_ir_para(CENA_JOGOS)


func _mostrar_escolha_receita() -> void:
	em_jogo = false
	lbl_receita.text = "Escolha uma receita"
	painel_escolha.visible = true


# ================================================================ interface

func _ao_redimensionar() -> void:
	if faixa == null:
		return
	faixa.position = Vector2(0, size.y * ESTEIRA_TOPO)
	faixa.size = Vector2(size.x, size.y * (ESTEIRA_BASE - ESTEIRA_TOPO))
	for item in itens_na_esteira():
		item.position.y = _y_dos_itens()


func _atualizar_contador() -> void:
	lbl_contador.text = "Ingredientes: %d/%d" % [coletados.size(), necessarios.size()]


func _mostrar_feedback(texto: String, cor: Color) -> void:
	lbl_feedback.text = texto
	lbl_feedback.add_theme_color_override("font_color", cor)
	lbl_feedback.modulate.a = 0.2
	lbl_feedback.scale = Vector2(1.08, 1.08)
	var tween := lbl_feedback.create_tween().set_parallel(true)
	tween.tween_property(lbl_feedback, "modulate:a", 1.0, 0.25)
	tween.tween_property(lbl_feedback, "scale", Vector2.ONE, 0.25)


func _montar_lista() -> void:
	for filho in lista_chips.get_children():
		filho.queue_free()
	chips.clear()
	for nome in necessarios:
		var chip := PanelContainer.new()
		chip.add_theme_stylebox_override("panel", _estilo(Color(1, 1, 1, 0.75), 16, 3, COR_MARROM.lightened(0.3), 8))
		var linha := HBoxContainer.new()
		linha.add_theme_constant_override("separation", 8)
		chip.add_child(linha)
		var marca := IconeIngrediente.new()
		marca.somente_marca = true
		marca.custom_minimum_size = Vector2(30, 30)
		marca.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		linha.add_child(marca)
		var rotulo := _label(nome, 24, COR_MARROM)
		linha.add_child(rotulo)
		lista_chips.add_child(chip)
		chips[nome] = {"painel": chip, "marca": marca}


func _marcar_chip(nome: String) -> void:
	if not chips.has(nome):
		return
	chips[nome]["marca"].marca = "ok"
	chips[nome]["painel"].add_theme_stylebox_override(
		"panel", _estilo(Color(0.85, 0.96, 0.84), 16, 3, COR_ACERTO, 8))


func _estilo(fundo: Color, raio: int = 25, borda: int = 0, cor_borda: Color = Color.TRANSPARENT, margem: int = 0) -> StyleBoxFlat:
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = fundo
	estilo.set_corner_radius_all(raio)
	estilo.set_border_width_all(borda)
	estilo.border_color = cor_borda
	estilo.set_content_margin_all(margem)
	return estilo


func _label(texto: String, tamanho: int, cor: Color) -> Label:
	var rotulo := Label.new()
	rotulo.text = texto
	rotulo.add_theme_font_size_override("font_size", tamanho)
	rotulo.add_theme_color_override("font_color", cor)
	rotulo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return rotulo


## Botão no mesmo estilo dos outros menus do jogo (vermelho, cantos redondos).
func _botao(texto: String, tamanho_fonte: int = 30, largura_minima: float = 220.0) -> Button:
	var botao := Button.new()
	botao.text = texto
	botao.focus_mode = Control.FOCUS_NONE
	botao.custom_minimum_size = Vector2(largura_minima, 68)
	botao.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	botao.add_theme_font_size_override("font_size", tamanho_fonte)
	for estado in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		botao.add_theme_color_override(estado, COR_TEXTO_BOTAO)
	botao.add_theme_stylebox_override("normal", _estilo(COR_VERMELHO, 25, 0, Color.TRANSPARENT, 14))
	botao.add_theme_stylebox_override("hover", _estilo(COR_VERMELHO.lightened(0.12), 25, 3, COR_TEXTO_BOTAO, 14))
	botao.add_theme_stylebox_override("pressed", _estilo(COR_VERMELHO.darkened(0.2), 25, 3, COR_TEXTO_BOTAO, 14))
	botao.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	return botao


func _construir_interface() -> void:
	# Faixa animada da esteira
	faixa = FaixaEsteira.new()
	faixa.espaco = ESPACO_COSTURA
	faixa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(faixa)

	# Camada onde ficam os ingredientes
	camada_itens = Control.new()
	camada_itens.name = "Itens"
	camada_itens.mouse_filter = Control.MOUSE_FILTER_IGNORE
	camada_itens.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(camada_itens)

	_construir_barra_superior()
	_construir_painel_inferior()
	_construir_painel_conclusao()
	_construir_painel_erros()
	_construir_painel_escolha()


func _construir_barra_superior() -> void:
	var barra := PanelContainer.new()
	barra.name = "BarraSuperior"
	barra.add_theme_stylebox_override("panel", _estilo(Color(COR_CREME, 0.93), 22, 4, COR_MARROM, 10))
	barra.set_anchors_preset(Control.PRESET_TOP_WIDE)
	barra.offset_left = 10
	barra.offset_right = -10
	barra.offset_top = 8
	add_child(barra)

	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 14)
	barra.add_child(linha)

	btn_voltar = _botao("Voltar", 26, 130)
	btn_voltar.pressed.connect(_on_voltar_pressed)
	linha.add_child(btn_voltar)

	btn_recomecar = _botao("Recomeçar", 26, 170)
	btn_recomecar.pressed.connect(reiniciar)
	linha.add_child(btn_recomecar)

	var textos := VBoxContainer.new()
	textos.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	textos.alignment = BoxContainer.ALIGNMENT_CENTER
	textos.add_theme_constant_override("separation", 0)
	linha.add_child(textos)
	lbl_receita = _label("", 32, COR_MARROM)
	lbl_receita.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_receita.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	textos.add_child(lbl_receita)
	lbl_instrucao = _label("Toque só nos ingredientes da receita", 22, COR_MARROM.lightened(0.15))
	lbl_instrucao.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_instrucao.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	textos.add_child(lbl_instrucao)

	var contador := PanelContainer.new()
	contador.add_theme_stylebox_override("panel", _estilo(COR_VERMELHO, 20, 0, Color.TRANSPARENT, 12))
	linha.add_child(contador)
	lbl_contador = _label("Ingredientes: 0/0", 32, COR_TEXTO_BOTAO)
	lbl_contador.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	contador.add_child(lbl_contador)


func _construir_painel_inferior() -> void:
	var painel := PanelContainer.new()
	painel.name = "PainelInferior"
	painel.add_theme_stylebox_override("panel", _estilo(Color(COR_CREME, 0.93), 22, 4, COR_MARROM, 12))
	painel.anchor_left = 0.155
	painel.anchor_right = 0.845
	painel.anchor_top = 1.0
	painel.anchor_bottom = 1.0
	painel.offset_bottom = -10
	painel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	add_child(painel)

	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 8)
	painel.add_child(coluna)

	var titulo := _label("Ingredientes da receita:", 24, COR_MARROM)
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	coluna.add_child(titulo)

	lista_chips = HFlowContainer.new()
	lista_chips.alignment = FlowContainer.ALIGNMENT_CENTER
	lista_chips.add_theme_constant_override("h_separation", 10)
	lista_chips.add_theme_constant_override("v_separation", 8)
	coluna.add_child(lista_chips)

	lbl_feedback = _label("", 28, COR_MARROM)
	lbl_feedback.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_feedback.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_feedback.custom_minimum_size = Vector2(0, 40)
	lbl_feedback.resized.connect(func(): lbl_feedback.pivot_offset = lbl_feedback.size / 2.0)
	coluna.add_child(lbl_feedback)


## Cria um painel centralizado sobre um fundo escurecido (bloqueia cliques atrás).
func _criar_painel(nome_no: String, titulo: String) -> Array:
	var sobreposicao := Control.new()
	sobreposicao.name = nome_no
	sobreposicao.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sobreposicao.mouse_filter = Control.MOUSE_FILTER_STOP
	sobreposicao.visible = false
	add_child(sobreposicao)

	var escuro := ColorRect.new()
	escuro.color = Color(0, 0, 0, 0.5)
	escuro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sobreposicao.add_child(escuro)

	var centro := CenterContainer.new()
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sobreposicao.add_child(centro)

	var painel := PanelContainer.new()
	painel.add_theme_stylebox_override("panel", _estilo(COR_CREME, 30, 6, COR_MARROM, 30))
	centro.add_child(painel)

	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 18)
	painel.add_child(coluna)

	var lbl_titulo := _label(titulo, 46, COR_VERMELHO)
	lbl_titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	coluna.add_child(lbl_titulo)

	var texto := _label("", 28, COR_MARROM)
	texto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	coluna.add_child(texto)

	var botoes := HBoxContainer.new()
	botoes.alignment = BoxContainer.ALIGNMENT_CENTER
	botoes.add_theme_constant_override("separation", 18)
	coluna.add_child(botoes)
	return [sobreposicao, texto, botoes, coluna]


func _construir_painel_conclusao() -> void:
	var partes := _criar_painel("PainelConclusao", "Parabéns!")
	painel_conclusao = partes[0]
	lbl_conclusao = partes[1]
	var botoes: HBoxContainer = partes[2]
	btn_proxima = _botao("Próxima fase", 30, 240)
	btn_proxima.pressed.connect(_ir_para.bind(CENA_PROXIMA_FASE))
	btn_jogar_novamente = _botao("Jogar de novo", 30, 240)
	btn_jogar_novamente.pressed.connect(reiniciar)
	btn_outra_receita = _botao("Outra receita", 30, 240)
	btn_outra_receita.pressed.connect(_ir_para.bind(CENA_LIVRO))
	botoes.add_child(btn_proxima)
	botoes.add_child(btn_jogar_novamente)
	botoes.add_child(btn_outra_receita)


func _construir_painel_erros() -> void:
	var partes := _criar_painel("PainelErros", "Vamos com calma!")
	painel_erros = partes[0]
	var texto: Label = partes[1]
	texto.text = "Alguns ingredientes não eram da receita\nou passaram sem ser pegos.\nOlhe a lista na parte de baixo da tela."
	var botoes: HBoxContainer = partes[2]
	btn_continuar = _botao("Continuar", 30, 240)
	btn_continuar.pressed.connect(continuar_apos_erros)
	btn_tentar_novamente = _botao("Tentar de novo", 30, 240)
	btn_tentar_novamente.pressed.connect(reiniciar)
	botoes.add_child(btn_continuar)
	botoes.add_child(btn_tentar_novamente)


func _construir_painel_escolha() -> void:
	var partes := _criar_painel("PainelEscolha", "Qual receita vamos fazer?")
	painel_escolha = partes[0]
	var texto: Label = partes[1]
	texto.text = "Toque em uma receita para começar."
	var botoes: HBoxContainer = partes[2]
	var coluna: VBoxContainer = partes[3]
	var grade := GridContainer.new()
	grade.columns = 2
	grade.add_theme_constant_override("h_separation", 16)
	grade.add_theme_constant_override("v_separation", 12)
	coluna.add_child(grade)
	coluna.move_child(grade, botoes.get_index())
	for chave in Catalogo.RECEITAS:
		var botao := _botao(str(Catalogo.RECEITAS[chave]["nome"]), 26, 320)
		botao.pressed.connect(iniciar_fase.bind(chave))
		grade.add_child(botao)
		botoes_escolha[chave] = botao
	var voltar := _botao("Voltar", 26, 160)
	voltar.pressed.connect(_on_voltar_pressed)
	botoes.add_child(voltar)
