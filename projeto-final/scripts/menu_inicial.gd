extends  Control

func _on_button_pressed():
	get_tree().change_scene_to_file("res://cenas/jogos.tscn")

func _on_configuracoes_pressed():
	get_tree().change_scene_to_file("res://cenas/configurações.tscn")


func _on_progresso_pressed():
	get_tree().change_scene_to_file("res://cenas/receitas.tscn")
