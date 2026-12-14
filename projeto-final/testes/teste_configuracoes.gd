extends SceneTree
## Testa as configurações: valores padrão, salvar/carregar, tamanho dos botões
## nas telas e o botão "Restaurar padrão". Sai com código 0 se tudo der certo.
##   godot --headless --path . -s res://testes/teste_configuracoes.gd
## O arquivo de configurações do jogador é guardado antes e devolvido no fim.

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
	var config := root.get_node("Config")
	var caminho: String = config.ARQUIVO
	var backup := FileAccess.get_file_as_bytes(caminho) if FileAccess.file_exists(caminho) else PackedByteArray()

	config.restaurar_padrao()
	_checar(config.tamanho_botoes == config.Tamanho.GRANDE, "padrão: botões grandes")
	_checar(config.sons_ligados, "padrão: sons ligados")
	_checar(AudioServer.get_bus_index("Musica") != -1 and AudioServer.get_bus_index("Efeitos") != -1, "barramentos Musica e Efeitos existem")

	# Alterar, salvar e carregar de novo (como ao reiniciar o jogo)
	config.definir("tamanho_botoes", config.Tamanho.PEQUENO)
	config.definir("volume_musica", 0.3)
	config.definir("volume_efeitos", 0.5)
	config.definir("sons_ligados", false)
	config.tamanho_botoes = config.Tamanho.GRANDE
	config.volume_musica = 1.0
	config.sons_ligados = true
	config.carregar()
	_checar(config.tamanho_botoes == config.Tamanho.PEQUENO, "tamanho salvo e carregado")
	_checar(is_equal_approx(config.volume_musica, 0.3), "volume da música salvo e carregado")
	_checar(is_equal_approx(config.volume_efeitos, 0.5), "volume dos efeitos salvo e carregado")
	_checar(not config.sons_ligados, "sons desligados salvos e carregados")
	config.aplicar()
	_checar(AudioServer.is_bus_mute(0), "sons desligados silenciam o Master")
	_checar(is_equal_approx(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Musica")), linear_to_db(0.3)), "volume da música aplicado")

	# Botões das telas seguem o tamanho escolhido
	for cena in ["res://cenas/menu_inicial.tscn", "res://cenas/jogos.tscn", "res://cenas/livro_de_receitas.tscn", "res://cenas/configurações.tscn"]:
		change_scene_to_file(cena)
		for i in 3: await process_frame
		var botoes := current_scene.find_children("*", "Button", true, false)
		var todos_ok := botoes.size() > 0
		for botao in botoes:
			if not is_equal_approx(botao.scale.x, config.escala_botoes()):
				todos_ok = false
				print("   ", botao.get_path(), " ", botao.scale)
		_checar(todos_ok, "botões pequenos em " + cena.get_file())

	# Mudar na tela de configurações vale na hora
	config.definir("tamanho_botoes", config.Tamanho.MEDIO)
	var botao_voltar: Button = current_scene.btn_voltar
	_checar(is_equal_approx(botao_voltar.scale.x, config.ESCALA[config.Tamanho.MEDIO]), "mudança aplicada na hora")

	# Ingredientes da esteira não mudam de tamanho
	root.get_node("Dados").receita_escolhida = "Salada"
	change_scene_to_file("res://cenas/esteira.tscn")
	await create_timer(1.5).timeout
	var itens: Array = current_scene.itens_na_esteira()
	var itens_ok := itens.size() > 0
	for item in itens:
		if item.scale != Vector2.ONE:
			itens_ok = false
	_checar(itens_ok, "ingredientes da esteira mantêm o tamanho")
	root.get_node("Dados").receita_escolhida = ""

	# Restaurar padrão
	config.restaurar_padrao()
	config.carregar()
	_checar(config.tamanho_botoes == config.Tamanho.GRANDE and config.sons_ligados and is_equal_approx(config.volume_musica, 0.8), "restaurar padrão")

	# Devolve o arquivo do jogador como estava
	if backup.is_empty():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(caminho))
	else:
		var arquivo := FileAccess.open(caminho, FileAccess.WRITE)
		arquivo.store_buffer(backup)
		arquivo.close()

	print("FALHAS: ", falhas)
	# Para os sons e espera um quadro antes de sair (senão: "leaked at exit")
	root.get_node("Sons").parar_tudo()
	await process_frame
	quit(1 if falhas > 0 else 0)
