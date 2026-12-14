#!/usr/bin/env python3
"""Confere se todas as cenas e scripts apontam para arquivos que existem.

Uso (na pasta projeto-final/):
    python3 ferramentas/verificar_caminhos.py

Mostra:
  FALTA        uma cena/script aponta para um arquivo que não existe
  UID ERRADO   o uid:// de uma referência não bate com o do arquivo
  UID DUPLICADO dois arquivos com o mesmo uid:// (o Godot confunde os dois)
Termina com código 0 quando não há problemas.
"""
import collections
import os
import re
import sys

IGNORAR = {".godot", ".git"}


def res(caminho):
    return "res://" + os.path.relpath(caminho, ".").replace(os.sep, "/")


def main():
    arquivos = []
    for raiz, pastas, nomes in os.walk("."):
        pastas[:] = [p for p in pastas if p not in IGNORAR]
        arquivos += [os.path.join(raiz, n) for n in nomes]

    uid_de = {}
    por_uid = collections.defaultdict(list)
    for p in arquivos:
        if p.endswith(".uid"):
            uid, alvo = open(p, encoding="utf-8").read().strip(), res(p[:-4])
        elif p.endswith(".import"):
            m = re.search(r'^uid="(uid://[^"]+)"', open(p, encoding="utf-8").read(), re.M)
            if not m:
                continue
            uid, alvo = m.group(1), res(p[:-7])
        elif p.endswith((".tscn", ".tres")):
            m = re.search(r'uid="(uid://[^"]+)"', open(p, encoding="utf-8").readline())
            if not m:
                continue
            uid, alvo = m.group(1), res(p)
        else:
            continue
        uid_de[alvo] = uid
        por_uid[uid].append(alvo)

    problemas = 0
    for uid, alvos in por_uid.items():
        if len(alvos) > 1:
            print("UID DUPLICADO", uid, alvos)
            problemas += 1

    for p in arquivos:
        if p.endswith((".tscn", ".tres")):
            for linha in open(p, encoding="utf-8"):
                m = re.match(r'\[ext_resource .*?path="([^"]+)"', linha)
                if not m:
                    continue
                caminho = m.group(1)
                m_uid = re.search(r'uid="([^"]+)"', linha)
                if not os.path.exists("./" + caminho[6:]):
                    print("FALTA", p, "->", caminho)
                    problemas += 1
                elif m_uid and uid_de.get(caminho) != m_uid.group(1):
                    print("UID ERRADO", p, "->", caminho)
                    problemas += 1
        if p.endswith((".gd", ".tscn", ".tres", ".godot")):
            texto = open(p, encoding="utf-8").read()
            for m in re.finditer(r'res://[^"\'\)\]\s]+\.(?:tscn|tres|gd|png|jpe?g|svg|ogg|wav|mp3|otf|ttf)', texto):
                caminho = m.group(0)
                if ".." in caminho:
                    continue
                if not os.path.exists("./" + caminho[6:]):
                    print("FALTA", p, "->", caminho)
                    problemas += 1

    print("Problemas encontrados:", problemas)
    return 1 if problemas else 0


if __name__ == "__main__":
    sys.exit(main())
