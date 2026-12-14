extends Node
## Autoload "Dados": guarda informações que passam de uma cena para outra.

## Chave da receita escolhida no livro de receitas (ex.: "Salada").
## As chaves são as mesmas do catálogo em CatalogooReceitas.gd.
var receita_escolhida: String = ""

## Ingredientes que o jogador separou na fase da esteira
## (fica disponível para a próxima fase, como a balança).
var ingredientes_coletados: Array[String] = []
