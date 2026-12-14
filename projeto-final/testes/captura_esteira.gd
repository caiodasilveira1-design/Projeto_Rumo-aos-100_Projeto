extends SceneTree
## Tira capturas de tela da fase da esteira (precisa de janela, sem --headless).

func _initialize() -> void:
	_rodar.call_deferred()

func _rodar() -> void:
	root.size = Vector2i(1152, 648)
	var dados := root.get_node("Dados")
	dados.receita_escolhida = "Salada"
	change_scene_to_file("res://cenas/esteira.tscn")
	for i in 5: await process_frame
	var fase := current_scene
	await create_timer(2.5).timeout
	var certo = null
	var errado = null
	for item in fase.itens_na_esteira():
		if item.global_position.x > 0 and item.global_position.x < 900:
			if item.correto and certo == null: certo = item
			elif not item.correto and errado == null: errado = item
	if certo: certo.pressed.emit()
	if errado: errado.pressed.emit()
	await create_timer(0.3).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../capturas/esteira_jogo.png"))
	fase.coletados.assign(fase.necessarios)
	fase._mostrar_conclusao()
	await create_timer(0.3).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../capturas/esteira_conclusao.png"))
	dados.receita_escolhida = ""
	change_scene_to_file("res://cenas/esteira.tscn")
	await create_timer(0.5).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../capturas/esteira_escolha.png"))
	change_scene_to_file("res://cenas/livro_de_receitas.tscn")
	for i in 3: await process_frame
	current_scene.mostrar_receita("Sopa")
	await create_timer(0.3).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../capturas/livro.png"))
	# Para os sons e espera um quadro antes de sair (senão: "leaked at exit")
	root.get_node("Sons").parar_tudo()
	await process_frame
	quit()
