# Projeto-Final

Jogo educativo de culinária para pessoas idosas, feito no Godot 4.7.
O projeto do Godot fica na pasta `projeto-final/`.

## Organização das pastas

```
projeto-final/
├── project.godot        configuração do projeto (cena inicial e autoload "Dados")
├── cenas/               todas as telas do jogo
│   ├── menu_inicial.tscn      tela inicial (cena principal)
│   ├── jogos.tscn             escolha do jogo
│   ├── livro_de_receitas.tscn livro de receitas (escolha da receita)
│   ├── esteira.tscn           fase da esteira de ingredientes
│   ├── balança.tscn           fase da balança (em construção)
│   ├── caça_palavras.tscn     caça-palavras (em construção)
│   ├── receitas.tscn          tela de progresso
│   └── configurações.tscn     configurações
├── scripts/             código GDScript
│   ├── CatalogooReceitas.gd   catálogo de receitas (RECEITAS) + livro de receitas
│   ├── dados.gd               autoload "Dados": receita escolhida e ingredientes coletados
│   ├── esteira.gd             lógica e interface da fase da esteira
│   ├── item_esteira.gd        card de um ingrediente na esteira
│   ├── icone_ingrediente.gd   desenho dos ícones dos ingredientes
│   └── ...                    scripts das outras telas
├── imagens/             fundos das telas
├── fontes/              fontes (ADELIA.otf)
├── testes/              testes automáticos
│   ├── teste_esteira.gd       testa a fase da esteira com todas as receitas
│   └── captura_esteira.gd     gera capturas de tela em ../capturas/
└── _antigo/             versões antigas das cenas (ignoradas pelo Godot, só para consulta)
```

## Fluxo do jogo

Menu inicial → Jogar → Livro de receitas → "Cozinhar esta receita" → Esteira → Balança

## Rodar os testes

Na pasta `projeto-final/`:

```bash
godot --headless --path . -s res://testes/teste_esteira.gd
```

(Com o Godot do Flatpak: `flatpak run --command=godot-bin org.godotengine.Godot` no lugar de `godot`.)
