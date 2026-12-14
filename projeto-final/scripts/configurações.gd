extends Control
## Tela de configurações.
##
## Monta o painel de opções sobre o fundo da cozinha. Os valores ficam no
## autoload "Config" (scripts/config.gd), que salva e aplica tudo no jogo.

const CENA_MENU := "res://cenas/menu_inicial.tscn"

const COR_VERMELHO := Color(0.651, 0.18, 0.165)
const COR_MARROM := Color(0.427, 0.267, 0.169)
const COR_CREME := Color(0.99, 0.95, 0.86)
const COR_TEXTO_BOTAO := Color(0.973, 0.875, 0.659)

const TAMANHO_FONTE := 28
const ALTURA_BOTAO := 60.0
const PASSO_VOLUME := 10.0

var botoes_tamanho: Dictionary = {}
var slider_musica: HSlider
var slider_efeitos: HSlider
var lbl_musica: Label
var lbl_efeitos: Label
var btn_sons: Button
var btn_tela_cheia: Button
var btn_restaurar: Button
var btn_voltar: Button


func _ready() -> void:
	_construir_interface()
	_atualizar()
	Config.mudou.connect(_atualizar)


func _unhandled_input(evento: InputEvent) -> void:
	if evento.is_action_pressed("ui_cancel"):
		_voltar()


func _voltar() -> void:
	get_tree().change_scene_to_file(CENA_MENU)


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


# ---------------------------------------------------------------- interface

func _construir_interface() -> void:
	var centro := CenterContainer.new()
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(centro)

	var painel := PanelContainer.new()
	painel.add_theme_stylebox_override("panel", _estilo(Color(COR_CREME, 0.96), 25, 4, COR_MARROM, 28))
	centro.add_child(painel)

	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 16)
	painel.add_child(coluna)

	var titulo := _rotulo("Configurações", 46, COR_VERMELHO)
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	coluna.add_child(titulo)

	var grade := GridContainer.new()
	grade.columns = 2
	grade.add_theme_constant_override("h_separation", 28)
	grade.add_theme_constant_override("v_separation", 12)
	coluna.add_child(grade)

	# Tamanho dos botões
	var grupo := ButtonGroup.new()
	var linha_tamanho := _linha()
	for item in [[Config.Tamanho.PEQUENO, "Pequeno"], [Config.Tamanho.MEDIO, "Médio"], [Config.Tamanho.GRANDE, "Grande"]]:
		var botao := _botao_opcao(item[1], 150.0)
		botao.button_group = grupo
		botao.pressed.connect(Config.definir.bind("tamanho_botoes", item[0]))
		botoes_tamanho[item[0]] = botao
		linha_tamanho.add_child(botao)
	_adicionar_linha(grade, "Tamanho dos botões", linha_tamanho)

	# Volumes
	var musica := _controle_volume("volume_musica")
	slider_musica = musica[1]
	lbl_musica = musica[2]
	_adicionar_linha(grade, "Volume da música", musica[0])

	var efeitos := _controle_volume("volume_efeitos")
	slider_efeitos = efeitos[1]
	lbl_efeitos = efeitos[2]
	_adicionar_linha(grade, "Volume dos efeitos", efeitos[0])

	# Sons ligados / desligados
	btn_sons = _botao_opcao("Ligados", 220.0)
	btn_sons.toggled.connect(func(ligado: bool): Config.definir("sons_ligados", ligado))
	_adicionar_linha(grade, "Sons", btn_sons)

	# Tela cheia (só aparece onde é possível usar)
	btn_tela_cheia = _botao_opcao("Desligada", 220.0)
	btn_tela_cheia.toggled.connect(func(ligada: bool): Config.definir("tela_cheia", ligada))
	if Config.tela_cheia_disponivel():
		_adicionar_linha(grade, "Tela cheia", btn_tela_cheia)

	# Restaurar e voltar
	var rodape := _linha()
	rodape.alignment = BoxContainer.ALIGNMENT_CENTER
	rodape.add_theme_constant_override("separation", 28)
	btn_restaurar = _botao("Restaurar padrão", 270.0)
	btn_restaurar.pressed.connect(Config.restaurar_padrao)
	btn_voltar = _botao("Voltar", 200.0)
	btn_voltar.pressed.connect(_voltar)
	rodape.add_child(btn_restaurar)
	rodape.add_child(btn_voltar)
	coluna.add_child(rodape)


func _adicionar_linha(grade: GridContainer, texto: String, controle: Control) -> void:
	grade.add_child(_rotulo(texto, TAMANHO_FONTE, COR_MARROM))
	grade.add_child(controle)


## Botões "−" e "+", barra deslizante e a porcentagem.
## Devolve [linha, slider, rótulo da porcentagem].
func _controle_volume(chave: String) -> Array:
	var linha := _linha()
	var slider := HSlider.new()
	slider.min_value = 0
	slider.max_value = 100
	slider.step = 5
	slider.custom_minimum_size = Vector2(240, ALTURA_BOTAO)
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.focus_mode = Control.FOCUS_NONE
	slider.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_estilizar_slider(slider)
	slider.value_changed.connect(func(valor: float):
		Config.definir(chave, valor / 100.0)
		# Amostra do novo volume dos efeitos (a música já está tocando).
		if chave == "volume_efeitos":
			Sons.tocar("clique"))

	var menos := _botao("−", ALTURA_BOTAO)
	menos.pressed.connect(func(): slider.value -= PASSO_VOLUME)
	var mais := _botao("+", ALTURA_BOTAO)
	mais.pressed.connect(func(): slider.value += PASSO_VOLUME)

	var porcentagem := _rotulo("80%", TAMANHO_FONTE, COR_MARROM)
	porcentagem.custom_minimum_size = Vector2(80, 0)

	linha.add_child(menos)
	linha.add_child(slider)
	linha.add_child(mais)
	linha.add_child(porcentagem)
	return [linha, slider, porcentagem]


func _linha() -> HBoxContainer:
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 12)
	return linha


func _rotulo(texto: String, tamanho: int, cor: Color) -> Label:
	var rotulo := Label.new()
	rotulo.text = texto
	rotulo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	rotulo.add_theme_font_size_override("font_size", tamanho)
	rotulo.add_theme_color_override("font_color", cor)
	return rotulo


## Botão de ação, no mesmo estilo dos outros menus (vermelho, cantos redondos).
func _botao(texto: String, largura_minima: float) -> Button:
	var botao := Button.new()
	botao.text = texto
	botao.focus_mode = Control.FOCUS_NONE
	botao.custom_minimum_size = Vector2(largura_minima, ALTURA_BOTAO)
	botao.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	botao.add_theme_font_size_override("font_size", TAMANHO_FONTE)
	for estado in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		botao.add_theme_color_override(estado, COR_TEXTO_BOTAO)
	botao.add_theme_stylebox_override("normal", _estilo(COR_VERMELHO, 25, 0, Color.TRANSPARENT, 12))
	botao.add_theme_stylebox_override("hover", _estilo(COR_VERMELHO.lightened(0.12), 25, 3, COR_TEXTO_BOTAO, 12))
	botao.add_theme_stylebox_override("pressed", _estilo(COR_VERMELHO.darkened(0.2), 25, 3, COR_TEXTO_BOTAO, 12))
	botao.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	return botao


## Botão de escolha: vermelho quando está selecionado, creme com borda quando não.
func _botao_opcao(texto: String, largura_minima: float) -> Button:
	var botao := _botao(texto, largura_minima)
	botao.toggle_mode = true
	var desligado := _estilo(COR_CREME, 25, 3, COR_MARROM, 12)
	var desligado_hover := _estilo(COR_CREME.darkened(0.06), 25, 4, COR_VERMELHO, 12)
	var ligado := _estilo(COR_VERMELHO, 25, 3, COR_MARROM, 12)
	botao.add_theme_stylebox_override("normal", desligado)
	botao.add_theme_stylebox_override("hover", desligado_hover)
	botao.add_theme_stylebox_override("pressed", ligado)
	botao.add_theme_stylebox_override("hover_pressed", _estilo(COR_VERMELHO.lightened(0.12), 25, 3, COR_MARROM, 12))
	for estado in ["font_color", "font_hover_color"]:
		botao.add_theme_color_override(estado, COR_MARROM)
	return botao


func _estilizar_slider(slider: HSlider) -> void:
	var trilho := _estilo(COR_MARROM.lightened(0.55), 8, 0, Color.TRANSPARENT, 0)
	trilho.content_margin_top = 7
	trilho.content_margin_bottom = 7
	slider.add_theme_stylebox_override("slider", trilho)
	var cheio := _estilo(COR_VERMELHO, 8, 0, Color.TRANSPARENT, 0)
	cheio.content_margin_top = 7
	cheio.content_margin_bottom = 7
	slider.add_theme_stylebox_override("grabber_area", cheio)
	slider.add_theme_stylebox_override("grabber_area_highlight", cheio)
	slider.add_theme_icon_override("grabber", _bolinha(COR_VERMELHO, 40))
	slider.add_theme_icon_override("grabber_highlight", _bolinha(COR_VERMELHO.lightened(0.15), 40))


## Puxador redondo da barra de volume (grande, fácil de pegar).
func _bolinha(cor: Color, diametro: int) -> Texture2D:
	var imagem := Image.create_empty(diametro, diametro, false, Image.FORMAT_RGBA8)
	var raio := diametro / 2.0
	var centro := Vector2(raio, raio)
	for y in diametro:
		for x in diametro:
			var distancia := Vector2(x + 0.5, y + 0.5).distance_to(centro)
			if distancia <= raio - 4.0:
				imagem.set_pixel(x, y, cor)
			elif distancia <= raio:
				imagem.set_pixel(x, y, COR_CREME)
	return ImageTexture.create_from_image(imagem)


func _estilo(cor: Color, raio: int, borda: int, cor_borda: Color, margem: float) -> StyleBoxFlat:
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = cor
	estilo.set_corner_radius_all(raio)
	estilo.set_border_width_all(borda)
	estilo.border_color = cor_borda
	estilo.content_margin_left = margem * 1.5
	estilo.content_margin_right = margem * 1.5
	estilo.content_margin_top = margem
	estilo.content_margin_bottom = margem
	estilo.anti_aliasing = true
	return estilo
