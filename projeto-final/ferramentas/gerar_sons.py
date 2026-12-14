#!/usr/bin/env python3
"""Gera todos os sons do jogo (efeitos e músicas) em audio/.

Os sons são sintetizados do zero por este script (só Python, sem bibliotecas
extras), então não dependem de nenhum arquivo de terceiros. Ficam em domínio
público (CC0), como descrito em audio/CREDITOS.md.

Uso, na pasta projeto-final/:
    python3 ferramentas/gerar_sons.py

O resultado é sempre o mesmo (as escolhas "aleatórias" usam semente fixa).
Ideia geral: timbres suaves (sinos, marimba, caixinha de música), volumes
baixos, ataques sem estalos e nada de sons agudos ou estridentes.
"""

import math
import os
import random
import struct
import wave

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PASTA_EFEITOS = os.path.join(RAIZ, "audio", "efeitos")
PASTA_MUSICA = os.path.join(RAIZ, "audio", "musica")

TAXA_EFEITOS = 44100
TAXA_MUSICA = 22050  # música suave não precisa de agudos; arquivo menor
DOIS_PI = 2.0 * math.pi


def nota(nome):
    """'C4', 'F#5', 'Bb3' -> frequência em Hz."""
    semitons = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}
    n = semitons[nome[0]]
    resto = nome[1:]
    if resto[0] == "#":
        n += 1
        resto = resto[1:]
    elif resto[0] == "b":
        n -= 1
        resto = resto[1:]
    midi = 12 * (int(resto) + 1) + n
    return 440.0 * 2 ** ((midi - 69) / 12.0)


# ------------------------------------------------------------------ timbres

def envelope(t, ataque, decaimento):
    """Ataque curto e suave (sem estalo) seguido de queda exponencial."""
    if t < ataque:
        return math.sin(0.5 * math.pi * t / ataque)
    return math.exp(-(t - ataque) / decaimento)


def adicionar(buf, taxa, inicio, dur, freq, amp, parciais, ataque, decaimento, circular=False):
    """Soma uma nota ao buffer. parciais = [(multiplicador, ganho, decaimento_relativo)]."""
    i0 = int(inicio * taxa)
    n = int(dur * taxa)
    tamanho = len(buf)
    for k in range(n):
        t = k / taxa
        # Fim da nota: rampa curta para não estalar
        fim = min(1.0, (dur - t) / 0.03)
        e = envelope(t, ataque, decaimento) * fim
        if e < 1e-4:
            if t > ataque:
                break
            continue
        v = 0.0
        for mult, ganho, dec_rel in parciais:
            v += ganho * math.sin(DOIS_PI * freq * mult * t) * math.exp(-t / (decaimento * dec_rel))
        idx = i0 + k
        if circular:
            buf[idx % tamanho] += amp * e * v
        elif idx < tamanho:
            buf[idx] += amp * e * v


SINO = [(1.0, 1.0, 1.0), (2.0, 0.35, 0.6), (3.01, 0.12, 0.35), (4.2, 0.05, 0.25)]
MARIMBA = [(1.0, 1.0, 1.0), (4.0, 0.18, 0.25), (10.0, 0.03, 0.1)]
CAIXINHA = [(1.0, 1.0, 1.0), (2.0, 0.2, 0.5), (5.4, 0.06, 0.2)]
SUAVE = [(1.0, 1.0, 1.0), (2.0, 0.12, 1.0)]
PAD = [(1.0, 1.0, 10.0), (2.0, 0.18, 10.0), (3.0, 0.05, 10.0)]


def ruido_suave(buf, taxa, inicio, dur, amp, decaimento, corte=0.08, semente=1):
    """Ruído filtrado (abafado), como um toque leve em madeira ou tecido."""
    rng = random.Random(semente)
    i0 = int(inicio * taxa)
    y = 0.0
    for k in range(int(dur * taxa)):
        t = k / taxa
        y += corte * (rng.uniform(-1, 1) - y)
        if i0 + k < len(buf):
            buf[i0 + k] += amp * y * envelope(t, 0.002, decaimento)


def passa_baixa(buf, corte, circular=False):
    y = 0.0
    if circular:  # começa já no estado do fim, para o loop não ter "emenda"
        for v in buf:
            y += corte * (v - y)
    for i in range(len(buf)):
        y += corte * (buf[i] - y)
        buf[i] = y


def eco(buf, taxa, atrasos, ganho, circular=False):
    """Pequena ambiência (ecos curtos e baixos), deixa o som mais 'redondo'."""
    voltas = 2 if circular else 1
    tamanho = len(buf)
    for atraso in atrasos:
        d = int(atraso * taxa)
        for _ in range(voltas):
            for i in range(tamanho):
                j = i - d
                if j >= 0:
                    buf[i] += ganho * buf[j]
                elif circular:
                    buf[i] += ganho * buf[j % tamanho]


def salvar(caminho, buf, taxa, pico=0.5):
    """Normaliza até o pico pedido (bem abaixo do máximo) e salva WAV 16 bits."""
    maior = max(abs(v) for v in buf) or 1.0
    ganho = pico / maior
    os.makedirs(os.path.dirname(caminho), exist_ok=True)
    with wave.open(caminho, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(taxa)
        dados = bytearray()
        for v in buf:
            dados += struct.pack("<h", int(max(-1.0, min(1.0, v * ganho)) * 32767))
        w.writeframes(bytes(dados))
    print("gerado", os.path.relpath(caminho, RAIZ), "%.2fs" % (len(buf) / taxa))


def novo(dur, taxa=TAXA_EFEITOS):
    return [0.0] * int(dur * taxa)


# ------------------------------------------------------------------ efeitos

def efeito_clique():
    # Toque curto e macio, como um botão de madeira.
    b = novo(0.12)
    adicionar(b, TAXA_EFEITOS, 0, 0.12, nota("A5"), 0.6, SUAVE, 0.002, 0.025)
    adicionar(b, TAXA_EFEITOS, 0, 0.12, nota("E5"), 0.35, SUAVE, 0.002, 0.03)
    ruido_suave(b, TAXA_EFEITOS, 0, 0.05, 0.25, 0.008, semente=3)
    passa_baixa(b, 0.35)
    salvar(os.path.join(PASTA_EFEITOS, "clique.wav"), b, TAXA_EFEITOS, pico=0.35)


def efeito_ingrediente_certo():
    # Duas notas subindo, timbre de marimba: "acertou!".
    b = novo(0.75)
    adicionar(b, TAXA_EFEITOS, 0.0, 0.6, nota("G5"), 0.8, MARIMBA, 0.004, 0.18)
    adicionar(b, TAXA_EFEITOS, 0.09, 0.66, nota("C6"), 0.9, MARIMBA, 0.004, 0.22)
    eco(b, TAXA_EFEITOS, [0.07], 0.18)
    passa_baixa(b, 0.5)
    salvar(os.path.join(PASTA_EFEITOS, "ingrediente_certo.wav"), b, TAXA_EFEITOS, pico=0.45)


def efeito_aviso():
    # Duas notas graves descendo, bem abafadas: avisa sem assustar.
    b = novo(0.6)
    adicionar(b, TAXA_EFEITOS, 0.0, 0.4, nota("E4"), 0.7, SUAVE, 0.01, 0.12)
    adicionar(b, TAXA_EFEITOS, 0.14, 0.45, nota("C4"), 0.8, SUAVE, 0.01, 0.15)
    passa_baixa(b, 0.2)
    salvar(os.path.join(PASTA_EFEITOS, "aviso.wav"), b, TAXA_EFEITOS, pico=0.33)


def efeito_receita_concluida():
    # Arpejo de sino subindo e um acorde final: comemoração tranquila.
    b = novo(2.4)
    for i, nome in enumerate(["C5", "E5", "G5", "C6"]):
        adicionar(b, TAXA_EFEITOS, i * 0.14, 1.6, nota(nome), 0.6, SINO, 0.004, 0.45)
    for nome in ["C5", "E5", "G5"]:
        adicionar(b, TAXA_EFEITOS, 0.62, 1.7, nota(nome), 0.25, PAD, 0.08, 0.6)
    adicionar(b, TAXA_EFEITOS, 0.62, 1.7, nota("E6"), 0.35, SINO, 0.004, 0.6)
    eco(b, TAXA_EFEITOS, [0.11, 0.23], 0.2)
    passa_baixa(b, 0.45)
    salvar(os.path.join(PASTA_EFEITOS, "receita_concluida.wav"), b, TAXA_EFEITOS, pico=0.5)


def efeito_balanca_colocar():
    # Algo sendo apoiado no prato da balança: "tum" grave e leve tilintar.
    b = novo(0.45)
    adicionar(b, TAXA_EFEITOS, 0, 0.3, 110.0, 0.9, SUAVE, 0.004, 0.06)
    ruido_suave(b, TAXA_EFEITOS, 0, 0.12, 0.6, 0.025, corte=0.05, semente=7)
    adicionar(b, TAXA_EFEITOS, 0.03, 0.4, nota("D6"), 0.08, SINO, 0.003, 0.12)
    passa_baixa(b, 0.3)
    salvar(os.path.join(PASTA_EFEITOS, "balanca_colocar.wav"), b, TAXA_EFEITOS, pico=0.4)


def efeito_balanca_ajuste():
    # "Tic" bem curto do ponteiro da balança mudando de peso.
    b = novo(0.07)
    adicionar(b, TAXA_EFEITOS, 0, 0.07, nota("E6"), 0.4, SUAVE, 0.001, 0.012)
    ruido_suave(b, TAXA_EFEITOS, 0, 0.03, 0.3, 0.005, corte=0.2, semente=11)
    passa_baixa(b, 0.4)
    salvar(os.path.join(PASTA_EFEITOS, "balanca_ajuste.wav"), b, TAXA_EFEITOS, pico=0.25)


def efeito_balanca_peso_certo():
    # Um "plim" de sino quando o peso fica certo.
    b = novo(1.3)
    adicionar(b, TAXA_EFEITOS, 0, 1.2, nota("A5"), 0.8, SINO, 0.004, 0.4)
    adicionar(b, TAXA_EFEITOS, 0.06, 1.2, nota("E6"), 0.4, SINO, 0.004, 0.35)
    eco(b, TAXA_EFEITOS, [0.1], 0.2)
    passa_baixa(b, 0.45)
    salvar(os.path.join(PASTA_EFEITOS, "balanca_peso_certo.wav"), b, TAXA_EFEITOS, pico=0.42)


# ------------------------------------------------------------------ músicas

def musica(arquivo, bpm, acordes, escala, timbre_melodia, semente, oitava_baixo=2):
    """Música em loop perfeito: o que passa do fim volta para o começo.

    acordes: lista de compassos (4/4), cada um com as notas do acorde.
    escala: notas que a melodia pode usar (só notas que combinam).
    """
    rng = random.Random(semente)
    tempo = 60.0 / bpm
    compasso = 4 * tempo
    dur_total = compasso * len(acordes)
    b = [0.0] * int(dur_total * TAXA_MUSICA)
    taxa = TAXA_MUSICA

    alturas = [nota(n) for n in escala]
    pos = len(alturas) // 2
    for c, acorde in enumerate(acordes):
        inicio = c * compasso
        # Fundo: acorde longo, ataque lento (sem batida)
        for n in acorde:
            adicionar(b, taxa, inicio, compasso * 1.25, nota(n + "4"), 0.11, PAD, 0.6, 1.6, circular=True)
        # Baixo macio nos tempos 1 e 3
        raiz = nota(acorde[0] + str(oitava_baixo))
        for tempo_baixo in (0, 2):
            adicionar(b, taxa, inicio + tempo_baixo * tempo, tempo * 1.9, raiz, 0.22, SUAVE, 0.03, 0.5, circular=True)
        # Melodia: passos pequenos, com respiros; termina cada 4 compassos numa nota longa
        t = 0.0
        frase_final = c % 4 == 3
        while t < 4.0 - 1e-6:
            if frase_final and t >= 2.0:
                duracao = 4.0 - t
            else:
                duracao = rng.choice([0.5, 0.5, 1.0, 1.0, 1.0, 1.5, 2.0])
                duracao = min(duracao, 4.0 - t)
            if rng.random() < 0.2 and not (frase_final and t >= 2.0):
                t += duracao  # pausa
                continue
            # Nos tempos fortes, prefere nota do acorde
            if t in (0.0, 2.0):
                candidatos = [i for i, n in enumerate(escala) if n[:-1] in acorde]
                pos = min(candidatos, key=lambda i: abs(i - pos))
            else:
                pos = max(0, min(len(alturas) - 1, pos + rng.choice([-2, -1, -1, 1, 1, 2])))
            vel = rng.uniform(0.85, 1.0)
            adicionar(b, taxa, inicio + t * tempo, max(duracao * tempo, 0.6) + 0.8, alturas[pos],
                      0.16 * vel, timbre_melodia, 0.006, 0.55, circular=True)
            t += duracao

    eco(b, taxa, [0.19, 0.31], 0.16, circular=True)
    passa_baixa(b, 0.35, circular=True)
    salvar(os.path.join(PASTA_MUSICA, arquivo), b, taxa, pico=0.55)


def musica_menu():
    # Dó maior, 66 bpm, caixinha de música.
    acordes = [
        ["C", "E", "G"], ["A", "C", "E"], ["F", "A", "C"], ["G", "B", "D"],
        ["C", "E", "G"], ["E", "G", "B"], ["F", "A", "C"], ["G", "B", "D"],
        ["A", "C", "E"], ["F", "A", "C"], ["C", "E", "G"], ["G", "B", "D"],
        ["F", "A", "C"], ["G", "B", "D"], ["E", "G", "B"], ["C", "E", "G"],
    ]
    escala = ["G4", "A4", "C5", "D5", "E5", "G5", "A5", "C6"]
    musica("menu.wav", 66, acordes, escala, CAIXINHA, semente=4)


def musica_fases():
    # Fá maior, 76 bpm, marimba: um pouco mais animada, mas ainda calma.
    acordes = [
        ["F", "A", "C"], ["D", "F", "A"], ["Bb", "D", "F"], ["C", "E", "G"],
        ["F", "A", "C"], ["A", "C", "E"], ["Bb", "D", "F"], ["C", "E", "G"],
        ["D", "F", "A"], ["Bb", "D", "F"], ["F", "A", "C"], ["C", "E", "G"],
        ["Bb", "D", "F"], ["C", "E", "G"], ["D", "F", "A"], ["F", "A", "C"],
    ]
    escala = ["C5", "D5", "F5", "G5", "A5", "C6", "D6"]
    musica("fases.wav", 76, acordes, escala, MARIMBA, semente=9)


if __name__ == "__main__":
    efeito_clique()
    efeito_ingrediente_certo()
    efeito_aviso()
    efeito_receita_concluida()
    efeito_balanca_colocar()
    efeito_balanca_ajuste()
    efeito_balanca_peso_certo()
    musica_menu()
    musica_fases()
