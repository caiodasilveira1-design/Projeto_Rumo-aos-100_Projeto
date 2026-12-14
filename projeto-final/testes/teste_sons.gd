extends SceneTree
## Testa o autoload "Sons": arquivos carregam, barramentos certos, música de
## cada tela, música em loop, clique nos botões e sons da esteira.
## Sai com código 0 se tudo der certo.
##   godot --headless --path . -s res://testes/teste_sons.gd

var falhas := 0


func _initialize() -> void:
	_rodar.call_deferred()


func _checar(condicao: bool, descricao: String) -> void:
	if condicao:
		print("ok    ", descricao)
	else:
		falhas += 1
		printerr("FALHA ", descricao)


func _rodar() -> void:
	var sons := root.get_node_or_null("Sons")
	_checar(sons != null, "autoload Sons existe")
	if sons == null:
		quit(1)
		return

	for nome in sons.EFEITOS:
		_checar(sons.EFEITOS[nome] is AudioStream, "efeito carrega: " + nome)
	for nome in sons.MUSICAS:
		var musica: AudioStream = sons.MUSICAS[nome]
		_checar(musica is AudioStreamWAV and musica.loop_mode == AudioStreamWAV.LOOP_FORWARD, "música em loop: " + nome)

	for tocador in sons._tocadores_musica:
		_checar(tocador.bus == &"Musica", "música usa o barramento Musica")
	for canal in sons._canais:
		_checar(canal.bus == &"Efeitos", "efeitos usam o barramento Efeitos")

	# Música de cada tela
	var esperado := {
		"res://cenas/menu_inicial.tscn": "menu",
		"res://cenas/jogos.tscn": "menu",
		"res://cenas/configurações.tscn": "menu",
		"res://cenas/esteira.tscn": "fases",
		"res://cenas/livro_de_receitas.tscn": "menu",
	}
	for cena in esperado:
		change_scene_to_file(cena)
		for i in 3: await process_frame
		_checar(sons.musica_atual == esperado[cena], "música '%s' em %s" % [esperado[cena], cena.get_file()])
		var tocando := false
		for tocador in sons._tocadores_musica:
			tocando = tocando or (tocador.playing and tocador.stream == sons.MUSICAS[esperado[cena]])
		_checar(tocando, "música tocando em " + cena.get_file())

		# Todo botão da tela faz clique
		var botoes := current_scene.find_children("*", "BaseButton", true, false)
		var todos := botoes.size() > 0
		for botao in botoes:
			todos = todos and botao.has_meta("som_de_clique")
		_checar(todos, "botões com som de clique em " + cena.get_file())

	# Clique toca no barramento de efeitos
	sons._ultima_vez.clear()
	var antes := _efeitos_tocando(sons, "clique")
	sons.tocar("clique")
	_checar(_efeitos_tocando(sons, "clique") == antes + 1, "tocar('clique') toca um efeito")
	sons.tocar("clique")
	_checar(_efeitos_tocando(sons, "clique") == antes + 1, "mesmo som não repete em seguida")

	# Esteira: acerto, erro e conclusão
	change_scene_to_file("res://cenas/esteira.tscn")
	for i in 3: await process_frame
	var esteira := current_scene
	esteira.iniciar_fase(esteira.Catalogo.RECEITAS.keys()[0])
	var certo = null
	var errado = null
	for item in esteira.itens_na_esteira():
		if item.correto and certo == null:
			certo = item
		elif not item.correto and errado == null:
			errado = item
	_checar(certo != null and certo.is_in_group(sons.GRUPO_SEM_CLIQUE), "ingrediente não usa som de clique")
	sons._ultima_vez.clear()
	for canal in sons._canais:
		canal.stop()
	if certo:
		certo.pressed.emit()
		_checar(_efeitos_tocando(sons, "ingrediente_certo") == 1, "som de ingrediente certo")
		_checar(_efeitos_tocando(sons, "clique") == 0, "ingrediente não faz clique")
	if errado:
		errado.pressed.emit()
		_checar(_efeitos_tocando(sons, "aviso") == 1, "som de aviso no erro")
	sons._ultima_vez.clear()
	esteira._mostrar_conclusao()
	_checar(_efeitos_tocando(sons, "receita_concluida") == 1, "som de receita concluída")

	# Sons desligados silenciam tudo (Config)
	var config := root.get_node("Config")
	var ligados: bool = config.sons_ligados
	config.sons_ligados = false
	config.aplicar()
	_checar(AudioServer.is_bus_mute(0), "sons desligados silenciam música e efeitos")
	config.sons_ligados = ligados
	config.aplicar()

	# Fechar a janela para todos os sons antes de sair
	sons._ultima_vez.clear()
	sons.tocar("clique")
	root.propagate_notification(NOTIFICATION_WM_CLOSE_REQUEST)
	var algum_tocando := false
	for tocador in sons._tocadores_musica + sons._canais:
		algum_tocando = algum_tocando or tocador.playing
	_checar(not algum_tocando and sons.musica_atual == "", "fechar a janela para todos os sons")
	await process_frame

	print("\n%s" % ("TUDO CERTO" if falhas == 0 else "%d FALHA(S)" % falhas))
	quit(0 if falhas == 0 else 1)


func _efeitos_tocando(sons: Node, nome: String) -> int:
	var total := 0
	for canal in sons._canais:
		if canal.playing and canal.stream == sons.EFEITOS[nome]:
			total += 1
	return total
