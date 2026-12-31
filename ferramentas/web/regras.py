"""Tira das tabelas da versão web (tabelas.json) as regras que o jogo usa e escreve data/regras.json.
Uso: python3 regras.py tabelas.json jogo_web/src"""
import json, os, re, sys

T = json.load(open(sys.argv[1]))
I, M = T["quest-itens"], T["core-mapa"]
MUDA = {"cavaleiro": "cavaleiro_negro"}  # espécies com outro nome no Godot


def limpa(x):
    if isinstance(x, dict):
        return {k: limpa(v) for k, v in x.items() if v is not None}
    if isinstance(x, list):
        return [limpa(v) for v in x]
    if isinstance(x, float):
        return round(x, 3)
    return MUDA.get(x, x) if isinstance(x, str) else x


r = {
    "tipos": I["TIPOS"], "raridades": I["RARIDADES"], "feitios": I["FEITIOS"], "tesouros": I["TESOUROS"],
    "encomendas": I["ENCOMENDAS"], "talentos": T["quest-talentos"]["TALENTOS"], "ramos": T["quest-talentos"]["RAMOS"],
    "runas": T["quest-talentos"]["RUNAS"], "linhagens": T["quest-linhagens"]["LINHAGENS"], "livres": T["player-armas"]["LIVRES"],
    "primeira": T["player-armas"]["PRIMEIRA"], "iniciais": I["INICIAIS"],
    "cronicas": T["quest-cronicas"]["CRONICAS"], "gente": T["quest-cronicas"]["GENTE"],
    "colegios": [{k: v for k, v in c.items() if k != "chao"} for c in T["core-colegios"]["COLEGIOS"]],
    "licoes": T["core-colegios"]["LICOES"], "marcas": T["world-campos"]["MARCAS"],
    "fundos": T["world-fundos"]["FUNDOS"], "bocas": M["BOCAS"],
    "terras": T["quest-terras"]["TERRAS"],
}
r = limpa(r)
# O que na web era uma função (frases e escolhas que mudam com o que já se fez).
C = r["cronicas"]
C["fio"]["passos"][6]["o"][0]["vai"]["o"] = [
    {"t": "Fechar a gaveta com ela", "sub": "Perdoar. Ela vai-se embora. Dois lumes de talento e um ponto.", "feito": {"brasia": "perdoada"}, "lume": 2, "pontos": 1, "resp": "Olha. Fechou. Quanto tempo é que... Não, não digas. Obrigada. Corre por ela, Sentinela. A rir, se conseguires."},
    {"t": "Pedir-lhe a nota certa", "sub": "Usar. Três runas de cada. Uma nota destas abre portas que não se fecham.", "feito": {"brasia": "nota"}, "runas": 3, "resp": "Também me perguntaste só se havia maneira. Está bem. É assim que se canta. Depois não digas que não escrevi."},
    {"t": "Deixá-la com a gaveta", "sub": "Condenar. Ela nem repara. 120 moedas soltas no fundo da gaveta.", "feito": {"brasia": "esquecida"}, "da": {"ouro": 120}, "resp": "Já te vais? Passa amanhã. Amanhã isto já está arrumado."}]
C["fio"]["passos"][9]["o"][2]["se"] = ["brasia", "nota"]
C["princesa"]["passos"][6].update(texto="Está morta, a serpe? Então o rei já não tem muralha. Leonor diz que não volta, e que sabe atirar.",
    texto_se=["serpe", "livre", "Vi-a passar por cima do telhado e não tive medo. Leonor diz que quer ver o mar, e que sabe atirar."])
C["doze"]["passos"][3]["texto"] = "Contei-nos eu, desta vez. Estamos cá. Da outra vez não chegou nenhum."
P = "É o meu Tadeu. Bateu três vezes, como batia sempre. Está frio e não fala, mas senta-se à mesa. Que querias que fizesse? Que o deixasse lá fora?"
C["porta"]["passos"][4].update(texto=P, texto_se=["porta", "errado", "Levaram o Zeferino por minha causa e eu não abri a boca. " + P])
r["lia"] = dict(re.findall(r"^  (\w+): '(.*)',$", open(os.path.join(sys.argv[2], "quest-colegios.js")).read().split("const LIA")[1].split("};")[0], re.M))
r["mestres"] = {k: json.loads(v) for k, v in re.findall(r"(\w+): (\[[^\]]*\])", re.search(r"const LUGAR = \{(.*?)\};", open(os.path.join(sys.argv[2], "quest-colegios.js")).read())[1])}
for k, c in r["cronicas"].items():
    for i, p in enumerate(c["passos"]):
        if p["tipo"] in ("fala", "diz") and not isinstance(p.get("texto"), str):
            print("sem texto:", k, i, p["t"])
d = os.path.join(os.path.dirname(__file__), "../../data/regras.json")
json.dump(r, open(d, "w"), ensure_ascii=False, separators=(",", ":"))
print(os.path.getsize(d))
