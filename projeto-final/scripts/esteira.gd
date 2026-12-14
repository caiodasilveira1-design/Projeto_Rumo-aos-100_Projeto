extends Control
## Fase da esteira de alimentos.
##
## O jogador escolhe uma receita no livro de receitas (a escolha fica no
## autoload "Dados"). Aqui os ingredientes passam pela esteira e o jogador
## toca nos que fazem parte da receita, deixando passar os outros.
## Os ingredientes vêm do catálogo em CatalogooReceitas.gd.
## A interface fixa vive em cenas/esteira.tscn; os cards e chips vêm de cenas próprias.

const Catalogo := preload("res://scripts/CatalogooReceitas.gd")
const ItemEsteira := preload("res://scripts/item_esteira.gd")
const ItemEsteiraCena := preload("res://cenas/item_esteira.tscn")
const IconeIngrediente := preload("res://scripts/icone_ingrediente.gd")

const CENA_PROXIMA_FASE := "res://cenas/balança.tscn"
const CENA_LIVRO := "res://cenas/livro_de_receitas.tscn"
const CENA_JOGOS := "res://cenas/jogos.tscn"

const COR_MARROM := Color(0.427, 0.267, 0.169)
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

## Velocidade da esteira (pixels por segundo). Devagar, para dar tempo de ler.
@export var velocidade: float = 80.0
## Distância entre um ingrediente e o próximo (maior que a largura do card,
## assim os ingredientes nunca ficam um em cima do outro).
@export var espaco_entre_itens: float = 250.0
## Quantos enganos seguidos (toque errado ou ingrediente que passou) antes
## de pausar e oferecer "Continuar" ou "Tentar de novo".
@export var max_erros: int = 3
## Visuais do chip da lista (definidos em cenas/esteira.tscn).
@export var estilo_chip: StyleBox
@export var estilo_chip_acerto: StyleBox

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

# ---------------------------------------------------------------- interface
@onready var camada_itens: Control = $Itens
@onready var faixa = $Faixa
@onready var lbl_receita: Label = $BarraSuperior/Linha/Textos/Receita
@onready var lbl_instrucao: Label = $BarraSuperior/Linha/Textos/Instrucao
@onready var lbl_contador: Label = $BarraSuperior/Linha/ContadorPainel/Contador
@onready var lbl_feedback: Label = $PainelInferior/Coluna/Feedback
@onready var lista_chips: HFlowContainer = $PainelInferior/Coluna/ListaChips
@onready var painel_conclusao: Control = $PainelConclusao
@onready var lbl_conclusao: Label = $PainelConclusao/Centro/Painel/Coluna/Texto
@onready var painel_erros: Control = $PainelErros
@onready var painel_escolha: Control = $PainelEscolha
@onready var grade_escolha: GridContainer = $PainelEscolha/Centro/Painel/Coluna/Grade
@onready var btn_voltar: Button = $BarraSuperior/Linha/BotaoVoltar
@onready var btn_recomecar: Button = $BarraSuperior/Linha/BotaoRecomecar
@onready var btn_proxima: Button = $PainelConclusao/Centro/Painel/Coluna/Botoes/BotaoProxima
@onready var btn_jogar_novamente: Button = $PainelConclusao/Centro/Painel/Coluna/Botoes/BotaoJogarNovamente
@onready var btn_outra_receita: Button = $PainelConclusao/Centro/Painel/Coluna/Botoes/BotaoOutraReceita
@onready var btn_continuar: Button = $PainelErros/Centro/Painel/Coluna/Botoes/BotaoContinuar
@onready var btn_tentar_novamente: Button = $PainelErros/Centro/Painel/Coluna/Botoes/BotaoTentarNovamente

var chips: Dictionary = {}
var botoes_escolha: Dictionary = {}


func _ready() -> void:
	_rng.randomize()
	_dados = get_node_or_null("/root/Dados")
	resized.connect(_ao_redimensionar)
	_ao_redimensionar()
	_montar_escolha()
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
	var item = ItemEsteiraCena.instantiate()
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


func _ir_proxima_fase() -> void:
	_ir_para(CENA_PROXIMA_FASE)


func _ir_livro() -> void:
	_ir_para(CENA_LIVRO)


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


## Um chip da lista: o visual vem dos estilos exportados pela cena.
func _criar_chip(nome: String) -> Dictionary:
	var painel := PanelContainer.new()
	painel.add_theme_stylebox_override("panel", estilo_chip)
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 8)
	painel.add_child(linha)
	var marca := IconeIngrediente.new()
	marca.somente_marca = true
	marca.custom_minimum_size = Vector2(30, 30)
	marca.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	linha.add_child(marca)
	var rotulo := Label.new()
	rotulo.text = nome
	rotulo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	linha.add_child(rotulo)
	return {"painel": painel, "marca": marca}


func _montar_lista() -> void:
	for filho in lista_chips.get_children():
		filho.queue_free()
	chips.clear()
	for nome in necessarios:
		var chip := _criar_chip(nome)
		lista_chips.add_child(chip["painel"])
		chips[nome] = chip


func _marcar_chip(nome: String) -> void:
	if not chips.has(nome):
		return
	chips[nome]["marca"].marca = "ok"
	chips[nome]["painel"].add_theme_stylebox_override("panel", estilo_chip_acerto)


func _montar_escolha() -> void:
	for chave in Catalogo.RECEITAS:
		var botao := Button.new()
		botao.text = str(Catalogo.RECEITAS[chave]["nome"])
		botao.custom_minimum_size = Vector2(320, 68)
		botao.focus_mode = Control.FOCUS_NONE
		botao.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		botao.pressed.connect(iniciar_fase.bind(chave))
		grade_escolha.add_child(botao)
		botoes_escolha[chave] = botao
