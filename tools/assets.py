import re,sys
from fontTools.ttLib import TTFont
from fontTools.varLib.instancer import instantiateVariableFont as inst
D='/home/user/dl/'
def mk(src,axes,fam,out):
    f=inst(TTFont(D+src),axes); n=f['name']
    for i in (16,17,21,22,25): n.removeNames(nameID=i)
    for r in list(n.names):
        v={1:fam,2:'Regular',4:fam,6:fam.replace(' ','')}.get(r.nameID)
        if v: n.setName(v,r.nameID,r.platformID,r.platEncID,r.langID)
    f['OS/2'].usWeightClass=400; f['OS/2'].usWidthClass=5; f['OS/2'].fsSelection=0x40; f['head'].macStyle=0
    if 'STAT' in f: del f['STAT']
    f.save('app/fonts/'+out); print(fam, 'tnum' in {x.FeatureTag for x in f['GSUB'].table.FeatureList.FeatureRecord})
mk('HankenGrotesk.ttf',{'wght':430},'Glow Text','text.ttf')
mk('HankenGrotesk.ttf',{'wght':620},'Glow Text Strong','strong.ttf')
mk('Archivo.ttf',{'wdth':66,'wght':600},'Glow Title','title.ttf')
P='/home/user/dl/ph/package/assets/'
F="play pause skip-forward skip-back speaker-high speaker-low speaker-x corners-out corners-in subtitles queue picture-in-picture folder-open folder-plus link-simple camera repeat repeat-once moon-stars trash plus x minus square check house-simple gauge waveform sliders-horizontal keyboard caret-right cards magic-wand music-notes film-strip arrow-u-up-left".split()
B="arrow-counter-clockwise arrow-clockwise x minus square cards check plus caret-right".split()
import os
for i in F:
    p=P+f'fill/{i}-fill.svg'
    if os.path.exists(p): open(f'app/icons/{i}.svg','w').write(open(p).read().replace('currentColor','#fff'))
    else: print('missing',i)
for i in B:
    open(f'app/icons/{i}.svg','w').write(open(P+f'bold/{i}-bold.svg').read().replace('currentColor','#fff'))
