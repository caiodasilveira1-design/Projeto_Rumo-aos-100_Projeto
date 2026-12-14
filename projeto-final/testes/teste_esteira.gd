extends SceneTree
## Teste automático da fase da esteira.
## Rodar (na pasta do projeto):
##   godot --headless --path . -s res://testes/teste_esteira.gd
## Sai com código 0 se tudo passou.

const Catalogo := preload("res://scripts/CatalogooReceitas.gd")

var falhas := 0
var dados: Node


func _initialize() -> void:
	_rodar.call_deferred()


func _ok(condicao: bool, mensagem: String) -> void:
	if condicao:
		print("  OK    ", mensagem)
	else:
		falhas += 1
		printerr("  FALHA ", mensagem)


func _esperar(quadros: int) -> void:
	for i in quadros:
		await process_frame


func _esperar_segundos(segundos: float) -> void:
	await create_timer(segundos).timeout


func _abrir(cena: String) -> Node:
	change_scene_to_file(cena)
	await _esperar(3)
	return current_scene


func _visivel(item: Control) -> bool:
	var tela := root.get_visible_rect()
	return tela.encloses(Rect2(item.global_position, item.size))


## Clique real (mouse) ou toque real (touch) na posição do item.
func _tocar(posicao: Vector2, usar_toque: bool) -> void:
	if usar_toque:
		for pressionado in [true, false]:
			var toque := InputEventScreenTouch.new()
			toque.index = 0
			toque.position = posicao
			toque.pressed = pressionado
			Input.parse_input_event(toque)
			Input.flush_buffered_events()
	else:
		for pressionado in [true, false]:
			var clique := InputEventMouseButton.new()
			clique.button_index = MOUSE_BUTTON_LEFT
			clique.position = posicao
			clique.global_position = posicao
			clique.pressed = pressionado
			Input.parse_input_event(clique)
			Input.flush_buffered_events()
	await _esperar(2)


func _achar_item(fase: Node, correto: bool) -> Control:
	for item in fase.itens_na_esteira():
		if item.correto == correto and _visivel(item) and item.global_position.x < root.get_visible_rect().size.x - 260:
			return item
	return null


func _esperar_item(fase: Node, correto: bool, limite: float = 25.0) -> Control:
	var tempo := 0.0
	while tempo < limite:
		var item := _achar_item(fase, correto)
		if item:
			return item
		await _esperar_segundos(0.1)
		tempo += 0.1
	return null


func _verificar_sobreposicao(fase: Node) -> bool:
	var itens: Array = fase.itens_na_esteira()
	for i in itens.size():
		for j in range(i + 1, itens.size()):
			var a := Rect2(itens[i].position, itens[i].size)
			var b := Rect2(itens[j].position, itens[j].size)
			if a.intersects(b):
				return false
	return true


func _rodar() -> void:
	root.size = Vector2i(1152, 648)  # tamanho padrão da janela do jogo
	await _esperar(2)
	print("Tamanho da tela: ", root.get_visible_rect().size)
	dados = root.get_node_or_null("Dados")
	_ok(dados != null, "autoload Dados está registrado")

	# ---------- Fluxo: livro de receitas -> esteira
	print("\n== Livro de receitas -> esteira")
	var livro := await _abrir("res://cenas/livro_de_receitas.tscn")
	var cozinhar: Button = livro.get_node("Detalhes/Cozinhar")
	_ok(not cozinhar.visible, "botão 'Cozinhar' escondido antes de escolher")
	livro.get_node("ListaReceitas/Sopa").pressed.emit()
	_ok(cozinhar.visible, "botão 'Cozinhar' aparece ao escolher a Sopa")
	cozinhar.pressed.emit()
	await _esperar(3)
	_ok(current_scene.scene_file_path == "res://cenas/esteira.tscn", "abriu a cena da esteira")
	_ok(dados.receita_escolhida == "Sopa", "receita escolhida guardada (Sopa)")
	_ok(current_scene.id_receita == "Sopa", "esteira recebeu a receita Sopa")

	# ---------- Cada receita
	var contagem := 0
	for id in ["Salada", "Sopa", "Omelete", "Panqueca", "Bolo"]:
		await _testar_receita(id, contagem % 2 == 1)
		contagem += 1

	# ---------- Sem receita escolhida: mostra o painel de escolha
	print("\n== Esteira aberta sem receita escolhida")
	dados.receita_escolhida = ""
	var fase := await _abrir("res://cenas/esteira.tscn")
	_ok(fase.painel_escolha.visible, "painel 'Qual receita vamos fazer?' aparece")
	_ok(fase.itens_na_esteira().is_empty(), "esteira parada sem receita")
	await _tocar(fase.botoes_escolha["Omelete"].get_global_rect().get_center(), false)
	_ok(fase.id_receita == "Omelete" and fase.em_jogo, "escolher Omelete no painel inicia a fase")

	print("\n== Resultado: ", "TUDO OK" if falhas == 0 else "%d FALHA(S)" % falhas)
	# Para os sons e espera um quadro antes de sair (senão: "leaked at exit")
	root.get_node("Sons").parar_tudo()
	await process_frame
	quit(falhas)


func _testar_receita(id: String, usar_toque_nos_acertos: bool) -> void:
	print("\n== Receita: ", id, " (acertos via ", "toque" if usar_toque_nos_acertos else "mouse", ")")
	dados.receita_escolhida = id
	var fase := await _abrir("res://cenas/esteira.tscn")
	var esperado: Array = Catalogo.RECEITAS[id]["ingredientes"]
	var n := esperado.size()

	_ok(fase.id_receita == id, "fase recebeu a receita %s" % id)
	_ok(Array(fase.necessarios) == esperado, "ingredientes = catálogo %s" % str(esperado))
	_ok(fase.lbl_contador.text == "Ingredientes: 0/%d" % n, "contador inicial '%s'" % fase.lbl_contador.text)
	_ok(fase.chips.size() == n, "lista na tela tem %d ingredientes" % n)

	# Observa a esteira por alguns segundos (em velocidade maior)
	fase.velocidade = 320.0
	var vistos_certos := {}
	var vistos_errados := {}
	var sem_sobreposicao := true
	var errado_na_receita := false
	for passo in 60:
		for item in fase.itens_na_esteira():
			if item.correto:
				vistos_certos[item.nome_ingrediente] = true
			else:
				vistos_errados[item.nome_ingrediente] = true
				if esperado.has(item.nome_ingrediente):
					errado_na_receita = true
		if not _verificar_sobreposicao(fase):
			sem_sobreposicao = false
		await _esperar_segundos(0.1)
	fase.velocidade = 80.0
	var certos_ok := true
	for nome in vistos_certos:
		if not esperado.has(nome):
			certos_ok = false
	_ok(certos_ok and vistos_certos.size() > 0, "ingredientes certos aparecem e são da receita: %s" % str(vistos_certos.keys()))
	_ok(vistos_errados.size() > 0 and not errado_na_receita, "ingredientes errados aparecem e não são da receita: %s" % str(vistos_errados.keys()))
	_ok(sem_sobreposicao, "ingredientes nunca ficam sobrepostos")
	_ok(fase.coletados.is_empty(), "nada é coletado sem tocar")
	_ok(fase.total_perdidos > 0, "ingredientes certos que passaram foram contados como perdidos")
	# Recomeça limpo para os testes de toque (a observação rápida gerou enganos)
	fase.reiniciar()
	_ok(fase.erros == 0 and fase.total_perdidos == 0 and fase.em_jogo, "reiniciar zera os enganos")

	# 1) Toque num ingrediente errado (clique real do mouse)
	var errado := await _esperar_item(fase, false)
	_ok(errado != null, "achou ingrediente errado visível")
	if errado:
		var nome_errado: String = errado.nome_ingrediente
		await _tocar(errado.centro_global(), false)
		_ok(errado.resolvido and errado.icone.marca == "erro", "'%s' marcado com X vermelho" % nome_errado)
		_ok(fase.coletados.is_empty() and fase.total_toques_errados == 1, "ingrediente errado NÃO foi aceito")
		_ok(fase.lbl_contador.text == "Ingredientes: 0/%d" % n, "contador continua 0/%d" % n)
		_ok("não faz parte" in fase.lbl_feedback.text, "mensagem de erro: '%s'" % fase.lbl_feedback.text)

	# 2) Toque num ingrediente certo
	var certo := await _esperar_item(fase, true)
	_ok(certo != null, "achou ingrediente certo visível")
	if certo:
		var nome_certo: String = certo.nome_ingrediente
		await _tocar(certo.centro_global(), usar_toque_nos_acertos)
		_ok(Array(fase.coletados) == [nome_certo], "'%s' foi aceito" % nome_certo)
		_ok(certo.icone.marca == "ok", "'%s' marcado com ✓ verde" % nome_certo)
		_ok(fase.lbl_contador.text == "Ingredientes: 1/%d" % n, "contador atualizou para 1/%d" % n)
		_ok(fase.chips[nome_certo]["marca"].marca == "ok", "lista marcou '%s'" % nome_certo)
		# tocar de novo no mesmo item não conta duas vezes
		await _tocar(certo.centro_global(), usar_toque_nos_acertos)
		_ok(fase.coletados.size() == 1, "tocar duas vezes não conta em dobro")

	# 3) Deixar passar um ingrediente certo
	var passando := await _esperar_item(fase, true)
	if passando:
		var nome_passou: String = passando.nome_ingrediente
		var perdidos_antes: int = fase.total_perdidos
		passando.position.x = fase.size.x + 50.0
		await _esperar(3)
		_ok(fase.total_perdidos == perdidos_antes + 1, "'%s' passou e foi contado como perdido" % nome_passou)
		_ok(not fase.coletados.has(nome_passou), "ingrediente que passou continua pendente")
		_ok("passou" in fase.lbl_feedback.text, "aviso: '%s'" % fase.lbl_feedback.text)
	# (algum ingrediente certo pode ter passado sozinho nesse meio tempo)
	_ok(fase.erros >= 2, "enganos registrados (toque errado + ingrediente que passou)")

	# 4) Terceiro engano -> pausa com Continuar / Tentar de novo
	var errado2 := await _esperar_item(fase, false)
	if errado2:
		await _tocar(errado2.centro_global(), false)
	_ok(fase.painel_erros.visible and not fase.em_jogo, "após 3 enganos aparece 'Vamos com calma!' e a esteira pausa")
	var x_antes: float = fase.itens_na_esteira()[0].position.x if not fase.itens_na_esteira().is_empty() else 0.0
	await _esperar(5)
	var x_depois: float = fase.itens_na_esteira()[0].position.x if not fase.itens_na_esteira().is_empty() else 0.0
	_ok(is_equal_approx(x_antes, x_depois), "esteira parada durante o aviso")
	await _tocar(fase.btn_continuar.get_global_rect().get_center(), false)
	_ok(not fase.painel_erros.visible and fase.em_jogo and fase.erros == 0, "botão 'Continuar' volta ao jogo")

	# 5) Completar a receita
	fase.velocidade = 200.0
	var limite := 90.0
	while fase.coletados.size() < n and limite > 0.0:
		var proximo := _achar_item(fase, true)
		if proximo:
			await _tocar(proximo.centro_global(), usar_toque_nos_acertos)
		else:
			await _esperar_segundos(0.1)
			limite -= 0.1
		if fase.painel_erros.visible:
			fase.btn_continuar.pressed.emit()
	_ok(fase.coletados.size() == n, "coletou todos os %d ingredientes" % n)
	_ok(fase.lbl_contador.text == "Ingredientes: %d/%d" % [n, n], "contador final '%s'" % fase.lbl_contador.text)
	_ok(not fase.em_jogo, "esteira para ao completar")
	await _esperar_segundos(1.6)
	_ok(fase.painel_conclusao.visible, "tela de conclusão 'Parabéns!' aparece")
	_ok(Array(dados.ingredientes_coletados).size() == n, "ingredientes coletados guardados para a próxima fase")

	# 6) Reiniciar
	await _tocar(fase.btn_jogar_novamente.get_global_rect().get_center(), false)
	_ok(not fase.painel_conclusao.visible and fase.em_jogo, "'Jogar de novo' reinicia a fase")
	_ok(fase.coletados.is_empty() and fase.lbl_contador.text == "Ingredientes: 0/%d" % n, "contador volta a 0/%d" % n)
	_ok(not fase.itens_na_esteira().is_empty(), "esteira volta a ter ingredientes")
	fase.btn_recomecar.pressed.emit()
	_ok(fase.coletados.is_empty() and fase.em_jogo, "botão 'Recomeçar' da barra funciona")

	# 7) Próxima fase (só na primeira receita, depois volta)
	if id == "Salada":
		fase.coletados.assign(fase.necessarios)
		fase._mostrar_conclusao()
		await _tocar(fase.btn_proxima.get_global_rect().get_center(), false)
		await _esperar(3)
		_ok(current_scene.scene_file_path == "res://cenas/balança.tscn", "'Próxima fase' abre a balança")
