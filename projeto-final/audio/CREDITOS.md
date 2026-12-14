# Sons do jogo: origem e licença

Todos os sons desta pasta foram **criados especialmente para este jogo**, por
síntese, pelo script `ferramentas/gerar_sons.py` (só Python, sem amostras nem
arquivos de terceiros). Por isso não há autores externos a creditar.

Licença: **CC0 1.0 (domínio público)** — https://creativecommons.org/publicdomain/zero/1.0/

Para gerar de novo (por exemplo, depois de mudar uma nota ou o volume no script),
na pasta `projeto-final/`:

```bash
python3 ferramentas/gerar_sons.py
```

| Arquivo | Onde toca | Como é |
|---|---|---|
| `musica/menu.wav` | menu, escolha de jogo, livro de receitas, configurações, progresso | caixinha de música em Dó maior, 66 bpm, ~58 s em loop |
| `musica/fases.wav` | esteira, balança, caça-palavras | marimba em Fá maior, 76 bpm, ~50 s em loop |
| `efeitos/clique.wav` | todos os botões | toque curto e macio |
| `efeitos/ingrediente_certo.wav` | ingrediente certo na esteira | duas notas subindo (marimba) |
| `efeitos/aviso.wav` | ingrediente errado ou que passou | duas notas graves e abafadas descendo |
| `efeitos/receita_concluida.wav` | fim da receita | arpejo de sino e acorde final |
| `efeitos/balanca_colocar.wav` | balança: colocar algo no prato | "tum" grave e leve |
| `efeitos/balanca_ajuste.wav` | balança: ponteiro mudando | "tic" curtinho |
| `efeitos/balanca_peso_certo.wav` | balança: peso certo | "plim" de sino |

As músicas estão importadas com repetição (Loop Mode "Forward" na aba Importar do Godot).
