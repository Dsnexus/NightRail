from PIL import Image,ImageDraw,ImageFont,ImageFilter,ImageColor
from random import Random
from math import cos,sin,pi
from pathlib import Path
A=Path(__file__).parent/"NightRail/art"
def rgb(c):return ImageColor.getrgb('#'+c)
def blend(a,b,t):
    return tuple(round(i*(1-t)+j*t) for i,j in zip(rgb(a),rgb(b)))
def grad(i,j,a,b):
    for y in range(i,j+1):d.line((0,y,639,y),blend(a,b,(y-i)/(j-i)))
def rect(c,*v):d.rectangle(v,'#'+c)
def poly(c,*v):d.polygon(v,'#'+c)
def line(c,*v):d.line(v,'#'+c)
def disk(c,x,y,r):d.ellipse((x-r,y-r,x+r,y+r),'#'+c)
def glow(x,y,r,col,amt):
    for j in range(max(0,y-r),min(360,y+r)):
        for i in range(max(0,x-r),min(640,x+r)):
            m=max(0,1-((i-x)**2+(j-y)**2)/r**2)**2*amt
            if m>0:
                im.putpixel((i,j),tuple(min(255,round(a+b*m)) for a,b in zip(im.getpixel((i,j)),col)))
def tower(x,y,w,depth):
    dark,lit=(('423874','514692'),('222350','302960'),('111434','201b47'))[depth]
    rect(dark,x,y,x+w,202);rect(lit,x+1,y,x+w//3,202)
    rect(dark,x+3,y-4,x+w-3,y);rect(lit,x+4,y-5,x+w//2,y-4)
    h=n(4,20);line(dark,x+w//2,y-4,x+w//2,y-h)
    if depth>0:rect('ff6097',x+w//2,y-h,x+w//2+1,y-h+1)
    st=n(4,6)
    k=pick(['75d8fa','dc74bf','efb289','b089db','3989d0'])
    for j in range(y+4,202,st):
        for i in range(x+2,x+w-2,4):
            if rng.random()>.36: rect(pick([k,lit,lit,'484480',k]),i,j,i+1,j+n(0,1))
    if w>17 and depth>0:rect(k,x,y+7,x+1,y+27)
def sign(x,y,words,tint,hi):
    h=len(words)*18+8
    rect('121537',x-2,y-2,x+23,y+h+2)
    rect(tint,x,y,x+21,y+h);rect('221942',x+1,y+1,x+20,y+h-1)
    font=ImageFont.truetype('C:/Windows/Fonts/simhei.ttf',17)
    for i,c in enumerate(words):
        d.text((x+2,y+3+i*18),c,font=font,fill='#'+hi,stroke_width=0)
    glow(x+10,y+h//2,48,rgb(tint),.24)
def tree(x,y,h,cl,hi):
    rect(cl,x-1,y-h,x+1,y)
    for i in range(8):
        z=y-h+int(h*i/10)
        w=int(h*(i+3)/37)
        poly(cl,x,z-h//7,x-w-2,z+4,x-3,z+3,x,z+7,x+w,z+2,x+3,z-2)
        line(hi,x-2,z-h//8,x-w-1,z+2)
def roof(x,y,w):
    rect('2a1a38',x-w//2,y,x+w//2,y+20)
    for i in range(x-w//2+2,x+w//2-1,5):rect('fa9161',i,y+5,i+2,y+10)
    poly('2f1c3e',x-w,y-3,x-w*.6,y-2,x-w*.28,y-9,x,y-16,x+w*.31,y-9,x+w*.66,y-2,x+w,y-3,x+w*.64,y+4,x-w*.66,y+4)
    line('fe875b',x-w,y-4,x-w*.6,y-3,x,y-17,x+w*.6,y-3,x+w,y-4)
    line('864253',x-w*.71,y+2,x+w*.71,y+2)
def torii(x,y):
    for u in (x-48,x+48):
        rect('351536',u-6,y-95,u+6,y)
        rect('8c283f',u-4,y-94,u+4,y-13)
        rect('e3503c',u-4,y-94,u-2,y-13)
        rect('261730',u-8,y-20,u+8,y-15)
    rect('591937',x-70,y-75,x+70,y-68)
    rect('d04337',x-68,y-75,x+68,y-73)
    rect('ac2a3c',x-69,y-92,x+69,y-87)
    poly('281733',x-84,y-103,x-67,y-99,x+65,y-99,x+83,y-103,x+74,y-92,x-75,y-92)
    line('ff8d53',x-84,y-103,x-67,y-99,x+65,y-99,x+83,y-103)
    rect('251934',x-9,y-94,x+9,y-73);rect('ed733e',x-6,y-91,x+6,y-75);rect('341735',x-5,y-90,x+5,y-76)
    for i in range(-48,49):
        yy=y-67+int((48**2-i*i)*.005)
        rect('46223f',x+i,yy,x+i,yy+1)
        if i%13==0: poly('ffdf87',x+i,yy,x+i-1,yy+8,x+i+4,yy+5)
def lantern(x,y):
    line('321730',x,y-28,x,y)
    rect('371735',x-5,y-11,x+5,y+11)
    d.ellipse((x-7,y-9,x+7,y+9),'#dd3f38')
    d.ellipse((x-4,y-9,x+4,y+9),'#ffbc57')
    for i in (-7,-3,2,6):line('d55231',x-6,y+i,x+6,y+i)
    glow(x,y,23,(255,98,28),.58)
for evening in (0,1):
    rng=Random(404+evening);n=rng.randint;pick=rng.choice
    im=Image.new('RGB',(640,360));d=ImageDraw.Draw(im)
    if evening:
        grad(0,88,'532552','ee4b55');grad(89,158,'f05052','ffbb58');grad(159,225,'ffb659','932d59')
    else:
        grad(0,100,'0a0d34','34347d');grad(101,174,'33347f','e85496');grad(175,215,'dd5998','63498d')
        for i in range(190):
            x=n(0,640);y=n(0,114);cl=pick(['827cba','5959a7','ffcbee'])
            rect(cl,x,y,x,y)
            if i%24==0:line(cl,x-1,y,x+1,y);line(cl,x,y-2,x,y+2)
    x,y=(350,113) if evening else (320,95)
    glow(x,y,99,(220,80,21) if evening else (23,82,220),.97)
    disk('ffce69' if evening else '98e6ff',x,y,35)
    disk('fff3ad' if evening else 'e6fdff',x,y,33)
    if not evening:
        for i in range(36):
            u=x+n(-26,26);v=y+n(-26,26)
            if (u-x)**2+(v-y)**2<660:disk('c7edff',u,v,n(1,5))
    for q in range(23):
        u=n(-70,640);v=n(46,148)
        if abs(u-x)<40 and abs(v-y)<22:continue
        for a in range(8):
            w=n(4,46);ix=u+n(-34,34);iy=v-n(0,6)
            rect(pick(['ee7052','ff9961','eb6561'] if evening else ['7660b4','564aa4','7a62b5']),ix,iy,ix+w,iy+n(0,2))
        line('ffca6f' if evening else 'aa82e4',u-42,v+2,u+43,v+2)
    if evening:
        for dep,cl,li in [(0,'c55a5d','ffab57'),(1,'97425c','eb7057'),(2,'5c3257','a64953')]:
            pts=[-20,200]
            for i in range(-20,684,25):pts.extend([i,130+dep*16+n(-16,15)+int(10*cos(i/28))])
            poly(cl,*pts,681,220,-20,220)
            line(li,*pts)
        for u,s in [(420,20),(235,32),(390,14)]:
            line('5a2951',u,128,u,98)
            for i in range(5):roof(u,117+i*15,int(s*(.67+.1*i)))
        for i in range(70):
            xx=n(0,640);tree(xx,208,n(17,34)+int(abs(xx-320)*.14),'372043','903951')
        for i in [8,23,56,128,601,585,624]:tree(i,205,n(84,145),'251637','a23448')
        torii(113,204);torii(538,204)
        for u in [44,181,470,606]:lantern(u,159)
    else:
        for level in range(3):
            pos=-2
            while pos<640:
                t=n(9,18)+level*6
                tower(pos,n(120,153)+level*16-int(abs(pos-320)*(.11+.08*level)),t,level)
                pos+=t+n(0,6)
        for x,y,w in [(35,64,32),(543,74,41),(583,39,59),(-28,38,65),(92,101,38)]:tower(x,y,w,2)
        for x,y in [(158,75),(469,94)]:
            poly('24204a',x-15,186,x-6,y+33,x-3,y+32,x,y,x+3,y+32,x+6,y+33,x+15,186)
            for yy in range(y+15,180,11):
                wid=int((yy-y)*.11)
                rect('ff488c',x-wid,yy,x+wid,yy+1)
            rect('101434',x-12,y+31,x+12,y+37)
            rect('79eaff',x-10,y+32,x+10,y+33);disk('ffabdd',x,y,1)
        for u in range(0,640,56):
            rect('1f2044',u,177,u+52,196);rect('707abe',u,177,u+52,178)
            for t in range(4):rect('f7a2bb',u+4+t*12,181,u+11+t*12,185)
        rect('171630',0,188,639,198);rect('4c5096',0,188,639,189)
        sign(32,86,'夜行線','ed2981','ffe6fe')
        sign(561,91,'電光','20b8f8','affbff')
        sign(97,129,'酒場','602ff4','f9a3ff')
        for x in (16,608):
            rect('0e0d27',x-3,29,x+3,206)
            for y in (55,76,89,105):rect('0d1024',x-14,y,x+14,y+2)
        for a,b,c in [(-15,300,70),(680,385,66),(-20,200,100),(650,400,77)]:
            pts=[]
            for j in range(100):
                t=j/99
                pts.extend([a+(b-a)*t,c+90*t-136*t*t])
            line('131335',*pts)
    # upper fence
    dark='20152d' if evening else '0a112a'
    light='ff9257' if evening else '5d85e1'
    rect(dark,0,201,639,212)
    for j in range(-1,641,38):
        rect(dark,j-2,178,j+2,206);rect(light,j-1,178,j+1,179)
    for y in [181,193]:
        rect(dark,0,y,639,y+2);line(light,0,y,639,y)
    for i in [18,167,472,620]:
        rect(dark,i-5,171,i+5,205);rect(light,i-4,172,i+4,174)
        if evening:lantern(i,174)
        else:glow(i,173,19,(0,118,255),.75)
    # platform
    if evening:grad(208,359,'643449','241931')
    else:grad(208,359,'302a62','11162e')
    rect(light,0,208,639,209)
    for j in range(220,356,22):
        line(dark,0,j,639,j);line('884255' if evening else '353566',0,j+1,639,j+1)
        for i in range(-200,841,68):
            u=i+(i-320)*(j-220)*.002
            line(dark,u,j,u+(i-320)*.044,j+20)
    for _ in range(1850):
        y=n(211,345);x=n(0,639)
        line(pick(['603044','422039','813947'] if evening else ['2e2e5b','161b44','3c3464']),x,y,x+n(0,10),y)
    for ax,col in ([(39,'df6544'),(174,'ff9954'),(304,'dd663f'),(475,'ff7843'),(614,'fd6b3b')] if evening else [(40,'d73284'),(166,'412ea2'),(317,'477edf'),(562,'17a6ce'),(585,'4436b4')]):
        for _ in range(89):
            u=ax+int(rng.gauss(0,16));v=n(211,305)
            d.line((u,v,u+n(1,13),v),blend(col,'382747' if evening else '242055',min(.95,(v-209)/115+n(0,45)*.01)))
    for i in (9,617):
        for j in range(219,309,15):poly(light,i,j,i+6,j,i+10,j+5,i+4,j+5)
    rect(dark,0,309,639,313);rect(light,0,309,639,309)
    for i in range(0,640,17):
        poly('e57a39' if evening else '505181',i,311,i+7,311,i+10,313,i+3,313)
    grad(314,359,dark,'07081a')
    im.save(A/('shrine.png' if evening else 'rail.png'))
