extends Node
## Autoload "Sons": música de fundo e efeitos sonoros do jogo todo.
##
## O volume e o liga/desliga ficam no autoload "Config" (scripts/config.gd):
## aqui a música toca no barramento "Musica" e os efeitos no "Efeitos", então
## as configurações valem automaticamente para todos os sons.
##
## - Música: troca sozinha conforme a tela (calma no menu, outra nas fases),
##   com transição suave. Telas que não estão em MUSICA_DA_CENA usam a do menu.
## - Clique: todo botão do jogo faz o som de clique ao ser apertado. Um botão
##   que tem som próprio (como os ingredientes da esteira) entra no grupo
##   GRUPO_SEM_CLIQUE.
## - Efeitos: Sons.tocar("nome"), com os nomes de EFEITOS. Para a balança:
##   "balanca_colocar" (algo posto no prato), "balanca_ajuste" (ponteiro
##   mudando, pode ser chamado várias vezes seguidas) e "balanca_peso_certo".
##
## Os arquivos ficam em res://audio/ (créditos e licença em audio/CREDITOS.md).

const GRUPO_SEM_CLIQUE := "sem_som_de_clique"

## As músicas estão importadas com repetição (Loop Mode "Forward" na aba
## Importar) e foram feitas para emendar o fim no começo sem corte.
const MUSICAS := {
	"menu": preload("res://audio/musica/menu.wav"),
	"fases": preload("res://audio/musica/fases.wav"),
}

## Música de cada tela (pelo nome do arquivo da cena). As outras usam "menu".
const MUSICA_DA_CENA := {
	"esteira.tscn": "fases",
	"balança.tscn": "fases",
	"caça_palavras.tscn": "fases",
}

const EFEITOS := {
	"clique": preload("res://audio/efeitos/clique.wav"),
	"ingrediente_certo": preload("res://audio/efeitos/ingrediente_certo.wav"),
	"aviso": preload("res://audio/efeitos/aviso.wav"),
	"receita_concluida": preload("res://audio/efeitos/receita_concluida.wav"),
	"balanca_colocar": preload("res://audio/efeitos/balanca_colocar.wav"),
	"balanca_ajuste": preload("res://audio/efeitos/balanca_ajuste.wav"),
	"balanca_peso_certo": preload("res://audio/efeitos/balanca_peso_certo.wav"),
}

## Volume de base de cada som (dB). A música fica baixinha, por trás de tudo.
const VOLUME_MUSICA_DB := -10.0
const VOLUME_EFEITO_DB := {
	"clique": -6.0,
	"aviso": -4.0,
	"balanca_ajuste": -8.0,
}

## Tempo mínimo entre duas vezes o mesmo efeito, para não "metralhar".
const INTERVALO_MINIMO := 0.08
const TRANSICAO_MUSICA := 1.2
const QUANTIDADE_DE_CANAIS := 6
const SILENCIO_DB := -40.0
## Tempo (segundos) para o áudio soltar os sons parados antes de fechar o jogo.
const ESPERA_PARA_SAIR := 0.15

var musica_atual: String = ""

var _tocadores_musica: Array[AudioStreamPlayer] = []
var _tocador_musica_ativo: int = 0
var _canais: Array[AudioStreamPlayer] = []
var _ultima_vez: Dictionary = {}
var _tween_musica: Tween
var _tween_abaixar: Tween
var _abaixamento_db: float = 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().auto_accept_quit = false  # ver _notification: para os sons antes de fechar
	for i in 2:
		var tocador := AudioStreamPlayer.new()
		tocador.bus = Config.BUS_MUSICA
		tocador.volume_db = SILENCIO_DB
		add_child(tocador)
		_tocadores_musica.append(tocador)
	for i in QUANTIDADE_DE_CANAIS:
		var canal := AudioStreamPlayer.new()
		canal.bus = Config.BUS_EFEITOS
		add_child(canal)
		_canais.append(canal)

	get_tree().node_added.connect(_ao_adicionar_no)
	_conectar_botoes(get_tree().root)
	_ao_trocar_cena.call_deferred(get_tree().current_scene)


## Ao fechar a janela: primeiro para todos os sons e só fecha um instante
## depois. O servidor de áudio só solta um som parado na próxima mixagem; se
## o jogo fechar com algum som tocando, o Godot avisa "leaked at exit".
func _notification(o_que: int) -> void:
	if o_que == NOTIFICATION_WM_CLOSE_REQUEST:
		sair()


## Fecha o jogo sem deixar sons tocando. Use no lugar de get_tree().quit().
func sair() -> void:
	parar_tudo()
	await get_tree().create_timer(ESPERA_PARA_SAIR, true, false, true).timeout
	get_tree().quit()


func parar_tudo() -> void:
	musica_atual = ""
	for tween in [_tween_musica, _tween_abaixar]:
		if tween:
			tween.kill()
	for tocador in _tocadores_musica + _canais:
		tocador.stop()


# ---------------------------------------------------------------- efeitos

## Toca um efeito sonoro. variar_tom deixa sons repetidos menos cansativos.
func tocar(nome: String, variar_tom: bool = false) -> void:
	if not EFEITOS.has(nome):
		push_warning("Sons: efeito desconhecido '%s'" % nome)
		return
	var agora := Time.get_ticks_msec() / 1000.0
	if agora - float(_ultima_vez.get(nome, -1.0)) < INTERVALO_MINIMO:
		return
	_ultima_vez[nome] = agora
	var canal := _canal_livre()
	canal.stream = EFEITOS[nome]
	canal.volume_db = VOLUME_EFEITO_DB.get(nome, 0.0)
	canal.pitch_scale = randf_range(0.95, 1.05) if variar_tom else 1.0
	canal.play()


func _canal_livre() -> AudioStreamPlayer:
	var mais_adiantado := _canais[0]
	for canal in _canais:
		if not canal.playing:
			return canal
		if canal.get_playback_position() > mais_adiantado.get_playback_position():
			mais_adiantado = canal
	return mais_adiantado  # todos ocupados: reaproveita o que está quase acabando


# ---------------------------------------------------------------- música

func tocar_musica(nome: String) -> void:
	if nome == musica_atual or not MUSICAS.has(nome):
		return
	musica_atual = nome
	var antigo := _tocadores_musica[_tocador_musica_ativo]
	_tocador_musica_ativo = 1 - _tocador_musica_ativo
	var novo := _tocadores_musica[_tocador_musica_ativo]
	novo.stream = MUSICAS[nome]
	novo.volume_db = SILENCIO_DB
	novo.play()
	if _tween_musica:
		_tween_musica.kill()
	_tween_musica = create_tween().set_parallel(true)
	_tween_musica.tween_property(novo, "volume_db", _volume_musica_db(), TRANSICAO_MUSICA)
	if antigo.playing:
		_tween_musica.tween_property(antigo, "volume_db", SILENCIO_DB, TRANSICAO_MUSICA)
		_tween_musica.chain().tween_callback(antigo.stop)


func parar_musica() -> void:
	musica_atual = ""
	if _tween_musica:
		_tween_musica.kill()
	_tween_musica = create_tween().set_parallel(true)
	for tocador in _tocadores_musica:
		if tocador.playing:
			_tween_musica.tween_property(tocador, "volume_db", SILENCIO_DB, TRANSICAO_MUSICA)
	_tween_musica.chain().tween_callback(func():
		for tocador in _tocadores_musica:
			tocador.stop())


## Abaixa a música por um tempo (ex.: enquanto toca a comemoração de receita
## concluída) e depois volta devagar.
func abaixar_musica(segundos: float, quanto_db: float = 9.0) -> void:
	if _tween_abaixar:
		_tween_abaixar.kill()
	_tween_abaixar = create_tween()
	_tween_abaixar.tween_method(_definir_abaixamento, _abaixamento_db, -quanto_db, 0.3)
	_tween_abaixar.tween_interval(segundos)
	_tween_abaixar.tween_method(_definir_abaixamento, -quanto_db, 0.0, 1.5)


func _definir_abaixamento(db: float) -> void:
	_abaixamento_db = db
	if _tween_musica and _tween_musica.is_running():
		return  # a transição entre músicas já está cuidando do volume
	var ativo := _tocadores_musica[_tocador_musica_ativo]
	if ativo.playing:
		ativo.volume_db = _volume_musica_db()


func _volume_musica_db() -> float:
	return VOLUME_MUSICA_DB + _abaixamento_db


func _ao_trocar_cena(cena: Node) -> void:
	if cena == null:
		return
	tocar_musica(MUSICA_DA_CENA.get(cena.scene_file_path.get_file(), "menu"))


# ---------------------------------------------------------------- botões

func _ao_adicionar_no(no: Node) -> void:
	if no is BaseButton:
		_conectar_botao(no)
	elif no.get_parent() == get_tree().root and no.scene_file_path != "":
		# Uma tela nova entrou (change_scene_to_file): escolhe a música dela.
		_ao_trocar_cena(no)


func _conectar_botoes(no: Node) -> void:
	if no is BaseButton:
		_conectar_botao(no)
	for filho in no.get_children():
		_conectar_botoes(filho)


func _conectar_botao(botao: BaseButton) -> void:
	if botao.has_meta("som_de_clique"):
		return
	botao.set_meta("som_de_clique", true)
	botao.pressed.connect(_ao_clicar.bind(botao))


func _ao_clicar(botao: BaseButton) -> void:
	if not botao.is_in_group(GRUPO_SEM_CLIQUE):
		tocar("clique", true)
