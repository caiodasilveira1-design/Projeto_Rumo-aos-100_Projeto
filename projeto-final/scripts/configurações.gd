extends Control
## Tela de configurações.
##
## A interface (nós, estilos e sinais) vive em cenas/configurações.tscn.
## Aqui fica só a ligação entre os controles da cena e o autoload Config.

const CENA_MENU := "res://cenas/menu_inicial.tscn"
const PASSO_VOLUME := 10.0

@onready var botoes_tamanho: Dictionary = {
	Config.Tamanho.PEQUENO: $Centro/Painel/Coluna/Grade/TamanhoOpcoes/Pequeno,
	Config.Tamanho.MEDIO: $Centro/Painel/Coluna/Grade/TamanhoOpcoes/Medio,
	Config.Tamanho.GRANDE: $Centro/Painel/Coluna/Grade/TamanhoOpcoes/Grande,
}
@onready var slider_musica: HSlider = $Centro/Painel/Coluna/Grade/Musica/Slider
@onready var slider_efeitos: HSlider = $Centro/Painel/Coluna/Grade/Efeitos/Slider
@onready var lbl_musica: Label = $Centro/Painel/Coluna/Grade/Musica/Porcentagem
@onready var lbl_efeitos: Label = $Centro/Painel/Coluna/Grade/Efeitos/Porcentagem
@onready var btn_sons: Button = $Centro/Painel/Coluna/Grade/Sons
@onready var btn_tela_cheia: Button = $Centro/Painel/Coluna/Grade/TelaCheia
@onready var btn_voltar: Button = $Centro/Painel/Coluna/Rodape/Voltar


func _ready() -> void:
	Config.mudou.connect(_atualizar)
	if not Config.tela_cheia_disponivel():
		$Centro/Painel/Coluna/Grade/TelaCheiaLabel.visible = false
		btn_tela_cheia.visible = false
	_atualizar()


func _unhandled_input(evento: InputEvent) -> void:
	if evento.is_action_pressed("ui_cancel"):
		_voltar()


## Mostra na tela os valores atuais das configurações.
func _atualizar() -> void:
	for tamanho in botoes_tamanho:
		botoes_tamanho[tamanho].set_pressed_no_signal(tamanho == Config.tamanho_botoes)
	slider_musica.set_value_no_signal(round(Config.volume_musica * 100.0))
	slider_efeitos.set_value_no_signal(round(Config.volume_efeitos * 100.0))
	lbl_musica.text = "%d%%" % int(slider_musica.value)
	lbl_efeitos.text = "%d%%" % int(slider_efeitos.value)
	btn_sons.set_pressed_no_signal(Config.sons_ligados)
	btn_sons.text = "Ligados" if Config.sons_ligados else "Desligados"
	btn_tela_cheia.set_pressed_no_signal(Config.tela_cheia)
	btn_tela_cheia.text = "Ligada" if Config.tela_cheia else "Desligada"


# ---------------------------------------------------------------- ações

func _tamanho_pequeno() -> void:
	Config.definir("tamanho_botoes", Config.Tamanho.PEQUENO)


func _tamanho_medio() -> void:
	Config.definir("tamanho_botoes", Config.Tamanho.MEDIO)


func _tamanho_grande() -> void:
	Config.definir("tamanho_botoes", Config.Tamanho.GRANDE)


func _definir_volume(chave: String, valor: float) -> void:
	Config.definir(chave, valor / 100.0)
	if chave == "volume_efeitos":
		Sons.tocar("clique")  # amostra do novo volume (a música já está tocando)


func _volume_musica(valor: float) -> void:
	_definir_volume("volume_musica", valor)


func _volume_efeitos(valor: float) -> void:
	_definir_volume("volume_efeitos", valor)


func _musica_menos() -> void:
	slider_musica.value -= PASSO_VOLUME


func _musica_mais() -> void:
	slider_musica.value += PASSO_VOLUME


func _efeitos_menos() -> void:
	slider_efeitos.value -= PASSO_VOLUME


func _efeitos_mais() -> void:
	slider_efeitos.value += PASSO_VOLUME


func _sons(ligado: bool) -> void:
	Config.definir("sons_ligados", ligado)


func _tela_cheia(ligada: bool) -> void:
	Config.definir("tela_cheia", ligada)


func _restaurar() -> void:
	Config.restaurar_padrao()


func _voltar() -> void:
	get_tree().change_scene_to_file(CENA_MENU)
