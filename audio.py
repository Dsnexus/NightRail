from pathlib import Path
from PIL import Image,ImageDraw
import wave,numpy as np
p=Path(__file__).parent/'NightRail'

rate=22050
rng=np.random.default_rng(30)
def save(name,data):
    audio=np.clip(data,-.97,.97)
    with wave.open(str(p/'sound'/(name+'.wav')),'w') as f:
        f.setparams((1,2,rate,0,'NONE',''))
        f.writeframes((audio*28000).astype('<i2').tobytes())
def sample(dur,hz,end,speed,waveform='sine'):
    t=np.arange(round(dur*rate))/rate
    phase=2*np.pi*(t*end+(hz-end)*(1-np.exp(-30*t))/30)
    if waveform=='noise':
        a=rng.normal(0,.5,len(t))
        a=(a+np.roll(a,1)+np.roll(a,2))*.5
    elif waveform=='triangle':a=np.arcsin(np.sin(phase))*.64
    elif waveform=='square':a=np.sign(np.sin(phase))*.6
    else:a=np.sin(phase)
    return a*np.exp(-t*speed)*np.minimum(1,t*600)*np.minimum(1,80*(dur-t))
def fx(name,dur,freq,hz,decay,hiss,form='sine'):
    s=sample(dur,freq,hz,decay,form)*.75+sample(dur,0,0,decay*1.7,'noise')*hiss
    save(name,s)
fx('swing',.13,380,60,28,.36)
fx('dash',.25,610,56,14,.62,'triangle')
fx('hit',.17,334,55,23,.96)
fx('heavy',.47,215,43,9,.92)
fx('special',.4,160,600,10,.35,'triangle')
fx('select',.067,574,1180,25,0,'square')
fx('start',.42,410,824,7,.06,'triangle')
fx('bell',.275,500,500,10,0,'triangle')
fx('ultimate',.64,87,348,4,.67,'square')
fx('finish',.82,560,70,5,.63,'triangle')
def strike(index,duration,*waves):
    data=np.zeros(round(rate*duration))
    for t,amp,f,g,exp,kind in waves:
        off=int(rate*t)
        tone=sample(duration,f,g,exp,kind)
        data[off:]+=amp*tone[:len(data)-off]
    save(index,data)
strike("fist",.58,(0,.88,360,54,11,"sine"),(0,.68,0,0,16,"noise"),(.12,.71,156,45,9,"sine"),(.14,.63,0,0,17,"noise"))
strike("wings",.65,(0,.5,0,0,8,"noise"),(.09,.41,310,166,6,"triangle"),(.16,.51,0,0,14,"noise"),(.28,.3,710,455,9,"sine"))
strike("bellmetal",.92,(0,.6,0,0,28,"noise"),(0,.42,1478,1478,5,"sine"),(.04,.34,780,780,6,"sine"),(.12,.19,2231,2231,6,"sine"),(0,.7,200,76,12,"sine"))
strike("space",.93,(0,.4,60,230,4,"sine"),(.06,.43,124,459,4,"sine"),(.23,.4,420,71,4,"sine"),(.04,.13,480,694,5,"triangle"))
strike("steel",.68,(0,.56,0,0,17,"noise"),(.06,.29,1390,1210,9,"sine"),(.11,.57,0,0,15,"noise"),(.15,.52,190,96,13,"triangle"),(.2,.15,2300,2165,7,"sine"))
step=60/126/4
song=np.zeros(round(step*256*rate))
def put(index,wave,volume):
    off=round(index*step*rate)
    size=min(len(song)-off,len(wave))
    if size>0:song[off:off+size]+=wave[:size]*volume
def note(i,n,length,vol,typ):
    hz=440*2**((n-69)/12)
    put(i,sample(step*length,hz,hz,2.3,typ),vol)
for bar in range(16):
    root=[40,36,31,38,40,36,43,38][bar%8]
    for k in range(16):
        i=bar*16+k
        if k in (0,6,8,11):put(i,sample(.26,165,45,14),.48)
        if k in (4,12):
            put(i,sample(.15,245,164,26),.23);put(i,sample(.23,0,0,22,'noise'),.34)
        if k%2==0 or (bar%2 and k in (11,15)):put(i,sample(.064,0,0,48,'noise'),.15)
        if k in (0,3,6,8,10,12,14):
            pitch=root+(12 if k in (3,10) else 7 if k==14 else 0)
            note(i,pitch,1.72,.24,'triangle');note(i,pitch+12,1.32,.07,'square')
        if k%2:
            x=[12,19,24,26,31,26,24,19][k//2]
            note(i,root+x,1.2,.067,'square')
            note(i+1.5,root+x,1.5,.04,'triangle')
    for k in [0,6,12]:
        for x in [12,19,15 if root==40 else 16]:note(bar*16+k,root+x,3,.036,'square')
    if bar>=4:
        seq=[[76,79,83,86],[84,83,79,76],[74,76,79,83],[81,79,76,74]][bar%4]
        for k,pitch in zip((0,3,7,12),seq):
            note(bar*16+k,pitch,2.7,.116,'triangle')
            note(bar*16+k+2,pitch,2.5,.035,'square')
song[-500:]*=np.linspace(1,0,500)
save('night',song)
