"""Generate Kai Tak's backlit wayfinding atlas from the bundled fonts (Pillow)."""
from pathlib import Path
from math import cos, sin, pi
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[1] / 'game'
S = 2
atlas = Image.new('RGB', (3584*S, 2048*S), '#0d1d34')
ink = ImageDraw.Draw(atlas)
white, pale, gold, mint, navy = '#f6f9ff', '#d6e4f2', '#ffcc56', '#65d9cb', '#0c2038'
fonts = {}


def board(x, y, w, h=256):
    global ox, oy
    ox, oy = x, y
    for row in range(h):
        q = sin(pi*row/h)
        ink.rectangle(rect(0, row, w-1, 1), (int(11+5*q), int(26+10*q), int(47+14*q)))


def rect(x, y, w, h):
    return tuple(round(n*S) for n in (ox+x, oy+y, ox+x+w, oy+y+h))


def block(x, y, w, h, col, r=0):
    ink.rounded_rectangle(rect(x, y, w, h), r*S, col)


def label(text, x, y, size, col=white, weight='strong'):
    key = (weight, size)
    if key not in fonts:
        fonts[key] = ImageFont.truetype(str(ROOT/'ui'/(weight+'.otf')), size*S)
    font = fonts[key]
    x1, y1, x2, y2 = font.getbbox(text)
    ink.text((round((ox+x)*S-x1), round((oy+y)*S-(y1+y2)/2)), text, col, font)
    return (x2-x1)/S


def arrow(x, y, angle=0, color=gold):
    pts = [(-13,66),(13,66),(13,-19),(46,14),(64,-4),(0,-68),(-64,-4),(-46,14),(-13,-19)]
    ink.polygon([((ox+x+a*cos(angle)-b*sin(angle))*S, (oy+y+b*cos(angle)+a*sin(angle))*S)
                 for a,b in pts], color)


def icon(kind, x, y=128, color=gold, k=1):
    def b(i,j,w,h,c=navy,r=0):
        block(x+i*k,y+j*k,w*k,h*k,c,r*k)
    def circle(i,j,r,c=navy):
        ink.ellipse(rect(x+(i-r)*k,y+(j-r)*k,2*r*k,2*r*k),c)
    def shape(pts,c=navy):
        ink.polygon([((ox+x+a*k)*S,(oy+y+l*k)*S) for a,l in pts],c)
    b(-80,-80,160,160,color,23)
    if kind=='jet':
        pts=[(-59,8),(-52,5),(-31,14),(-9,3),(-43,-27),(-29,-33),(16,-8),
             (48,-22),(57,-22),(61,-17),(60,-11),(54,-6),(-26,30),(-38,30)]
        shape(pts)
        b(-56,43,112,8,r=4)
    if kind=='case':
        b(-22,-48,44,25,r=8)
        b(-14,-40,28,22,color,3)
        b(-54,-27,108,70,r=11)
        for a in [-33,27]:
            b(a,-27,6,70,color)
    if kind in ('rail','bus'):
        b(-43,-54,86,86,r=14)
        b(-32,-35,64,33,color,4)
        b(-17,-48,34,6,color,2)
        for a in [-27,27]:
            circle(a,14,7,color)
            if kind=='bus':b(a-7,24,14,20,r=4)
        if kind=='rail':
            shape([(-25,30),(-11,30),(-29,53),(-44,53)])
            shape([(25,30),(11,30),(29,53),(44,53)])
            b(-24,40,48,6)
    if kind=='info':
        circle(0,0,59)
        circle(0,-32,10,color)
        b(-9,-13,18,54,color,3)
        b(-18,-13,26,6,color,2)
        b(-17,36,34,6,color,2)
    if kind=='exit':
        b(-44,-49,64,99,r=4)
        b(-34,-37,45,77,color)
        b(-25,-5,72,13)
        shape([(22,-32),(57,1),(22,34),(22,16),(38,1),(22,-14)])


def group(kind, x, zh, en, col=gold):
    icon(kind, x, 128, col)
    label(zh,x+125,86,85)
    label(en,x+127,185,52,pale,'regular')


for row in range(3):
    board(0,row*256,1920)
    color=mint if row==2 else gold
    arrow(145,128,0,color)
    block(273,44,3,168,'#5c728a')
    if row==0:
        group('case',455,'辦理登機','Check-in')
        group('jet',1240,'登機閘口','Gates')
    elif row==1:
        group('jet',455,'登機閘口','Boarding gates')
        label('K01–K10',1150,80,99,gold)
        label('R01–R14',1150,185,82,white)
    else:
        group('exit',474,'出口','Exit',mint)
        group('rail',1060,'港鐵及巴士','MTR & buses',mint)

board(0,768,3584)
for x,side,bridge,coach in [(0,-1,'K08–K10','R08–R14'),(1792,1,'K01–K07','R01–R07')]:
    arrow(x+(142 if side<0 else 1650),128,side*pi/2)
    a=x+(363 if side<0 else 182)
    icon('jet',a)
    label(bridge,a+130,126,115,gold)
    icon('bus',a+763,128,white)
    label(coach,a+883,126,116)
block(1790,37,4,182,'#60748a')

board(1920,0,1376)
icon('info',168,128,mint,1.11)
label('旅客服務',346,128,94)
block(800,62,3,132,'#627d93')
label('Information',860,125,74)

board(0,1024,1664,736)
icon('jet',96,89,gold,.66)
label('離港航班',194,88,74)
label('Departures',555,84,67)
label('KAI TAK',1308,87,59,mint)
for x,title in [(57,'時間  Time'),(355,'航班  Flight'),(730,'目的地  Destination'),(1384,'閘口  Gate')]:
    label(title,x,205,37,pale)
block(34,244,1596,3,'#647992')
for i in range(4):
    y=249+i*116
    if i%2==0:block(34,y,1596,116,'#192f49')
    label('香港國際',730,y+57,56)
    label('HKG',1024,y+55,55,pale)
    block(1376,y+15,223,86,gold,8)

for i,letter in enumerate('ABCD'):
    board(1664+(i%2)*928,1024+(i//2)*512,928,512)
    label(letter,106,237,356,gold)
    block(421,86,3,340,'#576e86')
    icon('case',545,138,white,.54)
    label('辦理登機',500,270,81)
    label('Check-in',503,374,60,pale,'regular')

board(0,1760,1664)
icon('jet',176)
label('登機閘口',326,84,86)
label('Boarding gates',327,181,52,pale,'regular')
label('K01–K10',948,126,131,gold)
atlas.resize((3584,2048),Image.Resampling.LANCZOS).save(ROOT/'shaders/kai/wayfinding.png')
