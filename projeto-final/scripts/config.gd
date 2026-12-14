extends Node
## Autoload "Config": guarda as configurações do jogador e as aplica no jogo todo.
##
## As configurações ficam salvas em user://configuracoes.cfg, então continuam
## valendo quando o jogo é aberto de novo.
##
## - Tamanho dos botões: todo Button que entra na cena é ajustado (o tamanho
##   grande é o tamanho original das telas). Um botão que não deve mudar de
##   tamanho (como os ingredientes da esteira) entra no grupo GRUPO_SEM_AJUSTE.
## - Volumes: controlam os barramentos de áudio "Musica" e "Efeitos".
##   Para um som seguir a configuração, o AudioStreamPlayer deve usar
##   bus = "Musica" (música de fundo) ou bus = "Efeitos" (efeitos sonoros).

signal mudou

const ARQUIVO := "user://configuracoes.cfg"
const SECAO := "configuracoes"
const BUS_MUSICA := "Musica"
const BUS_EFEITOS := "Efeitos"
const GRUPO_SEM_AJUSTE := "sem_ajuste_de_tamanho"

enum Tamanho { PEQUENO, MEDIO, GRANDE }

## Escala aplicada aos botões em cada tamanho. O pequeno continua grande o
## bastante para ler e tocar com facilidade.
const ESCALA := {Tamanho.PEQUENO: 0.78, Tamanho.MEDIO: 0.89, Tamanho.GRANDE: 1.0}

const PADRAO := {
	"tamanho_botoes": Tamanho.GRANDE,
	"volume_musica": 0.8,
	"volume_efeitos": 0.8,
	"sons_ligados": true,
	"tela_cheia": false,
}

var tamanho_botoes: int = PADRAO.tamanho_botoes
var volume_musica: float = PADRAO.volume_musica
var volume_efeitos: float = PADRAO.volume_efeitos
var sons_ligados: bool = PADRAO.sons_ligados
var tela_cheia: bool = PADRAO.tela_cheia


func _ready() -> void:
	_garantir_bus(BUS_MUSICA)
	_garantir_bus(BUS_EFEITOS)
	carregar()
	aplicar()
	get_tree().node_added.connect(_ao_adicionar_no)


## Tela cheia só faz sentido em computador (no celular o jogo já ocupa a tela toda).
func tela_cheia_disponivel() -> bool:
	return not OS.has_feature("mobile") and DisplayServer.get_name() != "headless"


func escala_botoes() -> float:
	return ESCALA.get(tamanho_botoes, 1.0)


func definir(chave: String, valor: Variant) -> void:
	set(chave, valor)
	aplicar()
	salvar()


func restaurar_padrao() -> void:
	for chave in PADRAO:
		set(chave, PADRAO[chave])
	aplicar()
	salvar()


func carregar() -> void:
	var arquivo := ConfigFile.new()
	if arquivo.load(ARQUIVO) != OK:
		return
	tamanho_botoes = clampi(int(arquivo.get_value(SECAO, "tamanho_botoes", PADRAO.tamanho_botoes)), Tamanho.PEQUENO, Tamanho.GRANDE)
	volume_musica = clampf(float(arquivo.get_value(SECAO, "volume_musica", PADRAO.volume_musica)), 0.0, 1.0)
	volume_efeitos = clampf(float(arquivo.get_value(SECAO, "volume_efeitos", PADRAO.volume_efeitos)), 0.0, 1.0)
	sons_ligados = bool(arquivo.get_value(SECAO, "sons_ligados", PADRAO.sons_ligados))
	tela_cheia = bool(arquivo.get_value(SECAO, "tela_cheia", PADRAO.tela_cheia))


func salvar() -> void:
	var arquivo := ConfigFile.new()
	for chave in PADRAO:
		arquivo.set_value(SECAO, chave, get(chave))
	arquivo.save(ARQUIVO)


func aplicar() -> void:
	_aplicar_volume(BUS_MUSICA, volume_musica)
	_aplicar_volume(BUS_EFEITOS, volume_efeitos)
	AudioServer.set_bus_mute(0, not sons_ligados)  # 0 = Master

	if tela_cheia_disponivel():
		var modo := DisplayServer.WINDOW_MODE_FULLSCREEN if tela_cheia else DisplayServer.WINDOW_MODE_WINDOWED
		if DisplayServer.window_get_mode() != modo:
			DisplayServer.window_set_mode(modo)

	_ajustar_botoes(get_tree().root)
	mudou.emit()


func _aplicar_volume(nome: String, volume: float) -> void:
	var indice := AudioServer.get_bus_index(nome)
	if indice == -1:
		return
	AudioServer.set_bus_volume_db(indice, linear_to_db(volume))
	AudioServer.set_bus_mute(indice, volume <= 0.0)


## Cria o barramento de áudio se o projeto ainda não tiver um com esse nome.
func _garantir_bus(nome: String) -> void:
	if AudioServer.get_bus_index(nome) != -1:
		return
	AudioServer.add_bus()
	var indice := AudioServer.bus_count - 1
	AudioServer.set_bus_name(indice, nome)
	AudioServer.set_bus_send(indice, "Master")


func _ao_adicionar_no(no: Node) -> void:
	if no is Button:
		_ajustar_botao(no)


func _ajustar_botoes(no: Node) -> void:
	if no is Button:
		_ajustar_botao(no)
	for filho in no.get_children():
		_ajustar_botoes(filho)


func _ajustar_botao(botao: Button) -> void:
	if botao.is_in_group(GRUPO_SEM_AJUSTE):
		return
	var escala := escala_botoes()
	# Diminui a partir do centro, assim o botão continua no mesmo lugar da tela.
	botao.pivot_offset_ratio = Vector2(0.5, 0.5)
	botao.scale = Vector2(escala, escala)
	# Containers (VBox, HBox...) voltam a escala para 1 sempre que reorganizam
	# os filhos; por isso a escala é aplicada de novo depois de cada arrumação.
	var pai := botao.get_parent()
	if pai is Container and not pai.has_meta("ajuste_de_botoes"):
		pai.set_meta("ajuste_de_botoes", true)
		pai.sort_children.connect(_reajustar_filhos.bind(pai))


func _reajustar_filhos(container: Container) -> void:
	for filho in container.get_children():
		if filho is Button and not filho.is_in_group(GRUPO_SEM_AJUSTE):
			filho.scale = Vector2(escala_botoes(), escala_botoes())
