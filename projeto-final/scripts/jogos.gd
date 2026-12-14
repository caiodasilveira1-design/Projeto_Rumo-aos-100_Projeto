extends Control

func _on_voltar_pressed():
	get_tree().change_scene_to_file("res://cenas/menu_inicial.tscn");
	
	


func _on_livrodereceitas_pressed():
	get_tree().change_scene_to_file("res://cenas/livro_de_receitas.tscn");
	


func _on_esteira_pressed():
	get_tree().change_scene_to_file("res://cenas/esteira.tscn")
