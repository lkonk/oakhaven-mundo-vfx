"""Tira as pontes e as cidades para a ferramenta do Godot que ergue as ruínas."""
from monta0 import *
D=pickle.load(open(S+'b.pkl','rb')); H=D['H']
json.dump(dict(pontes=D['PON'],mapa=D['MAPA']),open(S+'obra.json','w'),default=lambda o:float(o) if not hasattr(o,'tolist') else o.tolist()); print(len(D['PON']),D['MAPA'])
