# Projeto-Final

Jogo educativo de culinária para pessoas idosas, feito no Godot 4.7.
O projeto do Godot fica na pasta `projeto-final/`.

## Organização das pastas

```
projeto-final/
├── project.godot        configuração do projeto (cena inicial e autoloads Dados, Config, Sons)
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
│   ├── config.gd              autoload "Config": configurações salvas (tamanho, volumes, sons)
│   ├── sons.gd                autoload "Sons": música de fundo e efeitos sonoros
│   ├── esteira.gd             lógica e interface da fase da esteira
│   ├── item_esteira.gd        card de um ingrediente na esteira
│   ├── icone_ingrediente.gd   desenho dos ícones dos ingredientes
│   └── ...                    scripts das outras telas
├── imagens/             fundos das telas
├── audio/               sons do jogo (musica/, efeitos/, CREDITOS.md com a licença)
├── ferramentas/         gerar_sons.py (cria os sons de audio/) e verificar_caminhos.py
│                        (confere se nenhuma cena aponta para arquivo que não existe); ignorada pelo Godot
├── fontes/              fontes (ADELIA.otf)
├── testes/              testes automáticos
│   ├── teste_esteira.gd       testa a fase da esteira com todas as receitas
│   ├── teste_configuracoes.gd testa as configurações
│   ├── teste_sons.gd          testa música, cliques e efeitos sonoros
│   └── captura_esteira.gd     gera capturas de tela em ../capturas/
└── _antigo/             versões antigas das cenas (ignoradas pelo Godot, só para consulta)
```

## Fluxo do jogo

Menu inicial → Jogar → Livro de receitas → "Cozinhar esta receita" → Esteira → Balança

## Sons

O autoload `Sons` (`scripts/sons.gd`) cuida de tudo:

- a música muda sozinha conforme a tela (lista `MUSICA_DA_CENA`);
- todo botão faz som de clique (botões com som próprio entram no grupo `sem_som_de_clique`);
- outros efeitos: `Sons.tocar("ingrediente_certo")`, `"aviso"`, `"receita_concluida"`,
  `"balanca_colocar"`, `"balanca_ajuste"`, `"balanca_peso_certo"`.

Volume da música, volume dos efeitos e liga/desliga ficam nas Configurações (autoload `Config`).

## Rodar os testes

Na pasta `projeto-final/`:

```bash
godot --headless --path . -s res://testes/teste_esteira.gd
```

(Com o Godot do Flatpak: `flatpak run --command=godot-bin org.godotengine.Godot` no lugar de `godot`.)

## Antes de mover ou renomear arquivos

Feche o Godot (ou mova os arquivos pelo próprio painel FileSystem do editor).
Se o editor estiver aberto com as cenas antigas, ao salvar ele recria as cenas
nos caminhos velhos. Depois de mover, confira com:

```bash
python3 ferramentas/verificar_caminhos.py
```
