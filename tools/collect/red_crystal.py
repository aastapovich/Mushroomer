# Красный алмаз: перекрашивает синий (Assets/World/CollectNew/crystal.png), блики остаются белыми.
#   python3 -m pip install pillow  &&  python3 tools/collect/red_crystal.py
import os
from PIL import Image
D=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..','Assets','World','CollectNew')
a=Image.open(os.path.join(D,'crystal.png')).convert('RGBA')
def red(r,g,b,t):
    low=int(min(r,g,b)**2.2/255**1.2)   # чем дальше от белого, тем гуще красный
    return max(r,g,b),low,int(low+(g-low)*.12),t
a.putdata([red(*p) for p in a.getdata()])
a.save(os.path.join(D,'crystal_red.png'))
