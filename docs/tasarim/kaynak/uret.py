import json,math
R='canvas/project/'
INK='#1C2B5A';SEA='#17A9C4';SUN='#FFC928';TOM='#F2503B';LEAF='#35B05A';GRAPE='#5A48C8'
FONT='<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Baloo+2:wght@500;600;700;800&display=swap">'
def page(name,title,w,h,body,js='return {};',state='{}',extra=''):
    open(R+name+'.dc.html','w').write(f'''<!doctype html>
<html lang="tr">
<head>
<meta charset="utf-8">
<title>{title}</title>
<script src="./support.js"></script>
</head>
<body>
<x-dc>
<helmet>
{FONT}
<style>
body{{margin:0}}
a{{color:{INK};text-decoration:none}}a:hover{{color:{INK}}}
button{{font-family:inherit;cursor:pointer}}
a:focus-visible,button:focus-visible{{outline:4px solid {INK};outline-offset:3px}}
</style>
</helmet>
<div style="position: relative; width: {w}px; height: {h}px; box-sizing: border-box; overflow: hidden; font-family: 'Baloo 2', 'Trebuchet MS', sans-serif; color: {INK}; {extra}">
{body}
</div>
</x-dc>
<script type="text/x-dc" data-dc-script data-props='{{"$preview":{{"width":{w},"height":{h}}}}}'>
class Component extends DCLogic {{
constructor(p) {{ super(p); this.state = {state}; }}
renderVals() {{
{js}
}}
}}
</script>
</body>
</html>
''')
def svg(w,h,inner,vb=None,st=''):
    return f'<svg aria-hidden="true" width="{w}" height="{h}" viewBox="{vb or f"0 0 {w} {h}"}" style="display: block; {st}">{inner}</svg>'
def bg(inner,w=390,h=844): return svg(w,h,inner,st='position: absolute; left: 0; top: 0')
def at(x,y,inner,more=''): return f'<div style="position: absolute; left: {x}px; top: {y}px; {more}">{inner}</div>'
def star(cx,cy,r,f=SUN,s='#E8A400'):
    p=lambda R0:' '.join(f'{cx+(R0 if i%2==0 else R0*.52)*math.sin(i*math.pi/5):.1f},{cy-(R0 if i%2==0 else R0*.52)*math.cos(i*math.pi/5):.1f}' for i in range(10))
    return f'<polygon points="{p(r)}" fill="{f}" stroke="{f}" stroke-width="{r*.22:.1f}" stroke-linejoin="round"/>'+(f'<ellipse cx="{cx-r*.24:.1f}" cy="{cy-r*.22:.1f}" rx="{r*.2:.1f}" ry="{r*.11:.1f}" fill="#fff" opacity=".75" transform="rotate(-38 {cx-r*.24:.1f} {cy-r*.22:.1f})"/>' if f==SUN else '')
# --- Van kedisi
ACC={
'':'',
'atki':'<path d="M58 142q42 24 84 0l4 15q-46 25-92 0z" fill="#F2503B"/><path d="M122 156l20-5 8 40-20 4z" fill="#CF3A27"/>',
'tac':'<path d="M66 44l-6-36 22 16 18-24 18 24 22-16-6 36q-34-10-68 0z" fill="#FFC928"/><path d="M64 34q36-11 72 0l-2 10q-34-10-68 0z" fill="#E8A400"/><circle cx="100" cy="20" r="5" fill="#F2503B"/>',
'kondüktör':'<path d="M58 40q42-44 84 0v8q-42-14-84 0z" fill="#1C2B5A"/><path d="M52 50q48-20 96 0-8 10-20 8-28-7-56 0-12 2-20-8z" fill="#0F1A3D"/><path d="M58 38q42-15 84 0v6q-42-14-84 0z" fill="#FFC928"/><circle cx="100" cy="26" r="6" fill="#FFC928"/>',
'asci':'<path d="M66 46q-24-10-12-30 10-14 26-6 8-16 24-14 18-2 22 14 20-4 22 12 2 16-14 24z" fill="#fff"/><path d="M66 46q34-12 68 0v8q-34-12-68 0z" fill="#D4E3F0"/>',
'uzay':'<circle cx="100" cy="84" r="80" fill="#BFF0FF" fill-opacity=".3" stroke="#fff" stroke-width="8"/><path d="M44 46q12-20 32-27" fill="none" stroke="#fff" stroke-width="8" stroke-linecap="round"/>',
'kasif':'<path d="M62 44q4-34 38-34t38 34z" fill="#35B05A"/><path d="M44 46q56-20 112 0 6 10-4 10-52-16-104 0-10 0-4-10z" fill="#268645"/>',
}
def cat(size,acc='',body='#fff',x=0,y=0,cheer=False):
    sh='#D9E6F2'
    arms=('<path d="M62 158q-34-10-36-46" stroke="#fff" stroke-width="22" stroke-linecap="round" fill="none"/><path d="M138 158q34-10 36-46" stroke="#E6EFF7" stroke-width="22" stroke-linecap="round" fill="none"/>' if cheer else '')
    suit=('#F4F7FB' if acc!='uzay' else '#FF9A3D')
    g=f'''<path d="M140 196q52 4 46-40-4-24-22-20" fill="none" stroke="#F08A2C" stroke-width="20" stroke-linecap="round"/><path d="M183 168q5-8 3-18M164 136q10-2 16 8" fill="none" stroke="#C96815" stroke-width="20" stroke-linecap="butt"/>
<ellipse cx="100" cy="208" rx="62" ry="9" fill="#1C2B5A" opacity=".16"/>{arms}
<path d="M52 204q-6-66 48-68 54 2 48 68-48 8-96 0z" fill="{'#FF9A3D' if acc=='uzay' else '#fff'}"/><path d="M118 139q34 10 30 65-14 3-32 4 16-34 2-69z" fill="{'#E2761B' if acc=='uzay' else sh}"/>
<ellipse cx="76" cy="203" rx="18" ry="10" fill="#fff"/><ellipse cx="124" cy="203" rx="18" ry="10" fill="#EDF4FA"/>
<path d="M36 70L38 14q2-8 10-4l34 24zM164 70l-2-56q-2-8-10-4l-34 24z" fill="#F08A2C"/><path d="M47 48l1-22 17 14zM153 48l-1-22-17 14z" fill="#FFB8A8"/>
<path d="M100 26c48 0 74 26 74 62 0 38-32 58-74 58s-74-20-74-58c0-36 26-62 74-62z" fill="#fff"/>
<path d="M146 38c18 12 28 29 28 50 0 38-32 58-74 58-10 0-20-1-28-3 62-2 92-46 74-105z" fill="{sh}"/>
<path d="M82 27q-4 24-28 30-12 2-19-1 12-24 47-29zM118 27q4 24 28 30 12 2 19-1-12-24-47-29z" fill="#F08A2C"/>
<ellipse cx="68" cy="88" rx="15" ry="18" fill="#2A9FE8"/><ellipse cx="132" cy="88" rx="15" ry="18" fill="#F0A21C"/><ellipse cx="69" cy="89" rx="8" ry="13" fill="{INK}"/><ellipse cx="131" cy="89" rx="8" ry="13" fill="{INK}"/><circle cx="73" cy="82" r="5" fill="#fff"/><circle cx="135" cy="82" r="5" fill="#fff"/>
<ellipse cx="46" cy="112" rx="11" ry="7" fill="#FFB8A8"/><ellipse cx="154" cy="112" rx="11" ry="7" fill="#FFA997"/>
<path d="M93 105h14q2 1 0 3l-7 7-7-7q-2-2 0-3z" fill="#F2503B"/>'''
    g+=('<path d="M84 117q16 8 32 0-2 21-16 21t-16-21z" fill="#8E2231"/><path d="M90 131q10-7 20 0-4 7-10 7t-10-7z" fill="#FF8C7C"/>' if cheer else f'<path d="M84 117q8 10 16 0 8 10 16 0" fill="none" stroke="{INK}" stroke-width="4" stroke-linecap="round"/>')
    g+=ACC[acc]
    return svg(size,round(size*1.15),g,'0 -8 200 230','overflow: visible')
def cloud(x,y,s=1,o=1): return f'<g transform="translate({x} {y}) scale({s})" opacity="{o}"><path d="M10 40q-16-2-10-18 6-12 20-8 6-18 26-14 16 2 18 16 18-4 22 10 2 14-14 14z" fill="#fff"/><path d="M4 32q34 8 80 2-2 6-12 6H10q-4-2-6-8z" fill="#D8EEF8"/></g>'
def tree(x,y,s=1,c=LEAF,d='#268645'): return f'<g transform="translate({x} {y}) scale({s})"><rect x="-5" y="-22" width="10" height="26" rx="4" fill="#A8612F"/><circle cx="0" cy="-42" r="26" fill="{c}"/><path d="M10-66a26 26 0 0 1-22 47 30 30 0 0 0 22-47z" fill="{d}"/></g>'
def pill(txt,icon='',st=''): return f'<div style="display: flex; align-items: center; gap: 6px; height: 44px; padding: 0 14px; border-radius: 22px; background: #fff; font-size: 20px; font-weight: 800; {st}">{icon}<span>{txt}</span></div>'
ST=svg(24,24,star(12,12.5,9.5))
BACK=svg(22,22,f'<path d="M14 4L6 11l8 7" fill="none" stroke="{INK}" stroke-width="4" stroke-linecap="round" stroke-linejoin="round"/>')
SND=svg(24,24,f'<path d="M3 9h4l6-5v16l-6-5H3z" fill="#fff"/><path d="M16 8q4 4 0 8M19 5q7 7 0 14" fill="none" stroke="#fff" stroke-width="2.4" stroke-linecap="round"/>')
LOCK='<g><path d="M-7-3v-6a7 7 0 0 1 14 0v6" fill="none" stroke="#1C2B5A" stroke-width="4"/><rect x="-11" y="-4" width="22" height="17" rx="5" fill="#1C2B5A"/><circle cy="4" r="3" fill="#FFC928"/></g>'

# ---------- HARİTA
def island(x,y,w,top,topd,deco='',sand='#FFE2A0'):
    h=w*.3
    return f'<g transform="translate({x} {y})"><ellipse cy="{h*.32}" rx="{w*.6}" ry="{h*.86}" fill="#fff" opacity=".35"/><path d="M{-w/2} 0v{h*.3}a{w/2} {h*.62} 0 0 0 {w} 0v{-h*.3}z" fill="#E3A95A"/><ellipse rx="{w/2}" ry="{h*.62}" fill="{sand}"/><ellipse cy="{-h*.1}" rx="{w*.42}" ry="{h*.48}" fill="{top}"/><path d="M{w*.1} {-h*.57}a{w*.42} {h*.48} 0 0 1 {-w*.1} {h*.95} {w*.5} {h*.5} 0 0 0 {w*.1} {-h*.95}z" fill="{topd}"/>{deco}</g>'
apple=lambda x,y,s=1:f'<g transform="translate({x} {y}) scale({s})"><path d="M0-12q6-8 15-5 12 5 8 20-4 16-14 17-5 1-9-1-4 2-9 1-10-1-14-17-4-15 8-20 9-3 15 5z" fill="{TOM}"/><path d="M15-17q12 5 8 20-4 16-14 17-4 0-6-1 18-12 12-36z" fill="#C93A27"/><path d="M0-12q-1-8 4-13" stroke="#7A4420" stroke-width="3.5" fill="none" stroke-linecap="round"/><path d="M4-20q6-10 17-7-5 10-17 7z" fill="#9BE07A"/><ellipse cx="-12" cy="-5" rx="4" ry="6" fill="#fff" opacity=".5"/></g>'
waves=''.join(f'<path d="M{x} {y}q9-8 18 0t18 0" fill="none" stroke="#fff" stroke-opacity=".45" stroke-width="4" stroke-linecap="round"/>' for x,y in [(20,300),(330,235),(160,520),(22,470),(330,560),(190,690),(40,725),(300,415)])
m=f'<rect width="390" height="844" fill="{SEA}"/><path d="M0 0h390v190q-60 26-130 4t-140 8-120-8z" fill="#7FDCEB"/><path d="M0 168q60-22 120 0t120 0 150-4v40q-70 22-150 4t-120 6-120-8z" fill="#4CC6DA"/>'+cloud(18,112,.9)+cloud(290,98,.8)+waves
m+='<path d="M118 640C250 640 300 600 282 540S120 480 110 420 290 370 285 305 180 250 140 232" fill="none" stroke="#fff" stroke-width="12" stroke-linecap="round" stroke-dasharray="1 24"/>'
m+=island(125,205,150,'#9FD4C0','#86C2AD')+f'<g transform="translate(125 190)">{LOCK}</g>'
m+=island(280,300,160,'#B9D9A6','#A2C78D',)+f'<g transform="translate(280 285)">{LOCK}</g>'
m+=island(118,432,205,LEAF,'#268645',tree(-62,-4,.8)+tree(66,0,.7)+f'<path d="M-2-14v-64" stroke="#7A4420" stroke-width="5"/><path d="M0-78l44 12-44 14z" fill="{TOM}"/>')
m+=island(276,566,180,'#F7B733','#E59A15',''.join(f'<g transform="translate({a} {b})"><ellipse rx="11" ry="14" fill="{c}"/><path d="M0 14v16" stroke="#1C2B5A" stroke-width="2"/></g>' for a,b,c in [(-46,-50,TOM),(-24,-66,GRAPE),(48,-52,'#2A9FE8')]))
m+=island(112,672,186,LEAF,'#268645',tree(-56,0,1)+apple(-66,-44,.34)+apple(-46,-34,.34)+apple(44,-10,.6)+apple(66,0,.5))
def lab(x,y,t,n,cur=False,lock=False):
    s='' if lock or cur else svg(66,22,''.join(star(11+i*22,12,8.5,SUN if i<n else '#CBD5E4') for i in range(3)))
    return f'<a href="{t[1]}" style="position: absolute; left: {x}px; top: {y}px; min-height: 44px; box-sizing: border-box; padding: 4px 14px; border-radius: 22px; background: {SUN if cur else "#fff"}; display: flex; flex-direction: column; align-items: center; justify-content: center; font-size: 18px; line-height: 1.1; font-weight: 800; white-space: nowrap">{t[0]}{s}</a>'
body=bg(m)
body+=at(70,344,cat(92,'kasif'))
body+=lab(66,698,('Sayma','Meyve.dc.html'),3)+lab(226,604,('Toplama','Balon.dc.html'),2)+lab(44,464,('Çıkarma: oyna','Balon.dc.html'),0,True)+lab(236,328,('Örüntüler','Tren.dc.html'),0,lock=True)+lab(88,232,('Şekiller','Main.dc.html'),0,lock=True)
body+=f'<div style="position: absolute; left: 16px; right: 16px; top: 16px; display: flex; justify-content: space-between; align-items: center"><a href="Profil.dc.html" style="display: flex; align-items: center; gap: 8px; height: 48px; padding: 0 16px 0 6px; border-radius: 24px; background: #fff; font-size: 20px; font-weight: 800"><span style="display: block; width: 38px; height: 38px; border-radius: 19px; background: {SUN}; overflow: hidden">{cat(38)}</span>Ela</a>{pill("128",ST)}</div>'
body+=f'<h1 style="position: absolute; left: 16px; right: 16px; top: 72px; margin: 0; text-align: center; font-size: 30px; line-height: 1.1; font-weight: 800">Meyve Adaları</h1>'
def nav(t,ic,h,on=False): return f'<a href="{h}" style="flex: 1; display: flex; flex-direction: column; align-items: center; justify-content: center; height: 64px; border-radius: 20px; background: {"#FFE9A8" if on else "transparent"}; font-size: 15px; line-height: 1.2; font-weight: 700">{svg(30,30,ic)}{t}</a>'
body+=f'<nav style="position: absolute; left: 0; right: 0; bottom: 0; height: 80px; box-sizing: border-box; padding: 8px 12px; display: flex; gap: 6px; background: #fff; border-radius: 26px 26px 0 0">'+nav('Harita',f'<path d="M3 7l8-3 8 3 8-3v19l-8 3-8-3-8 3z" fill="{SEA}"/><path d="M11 4v19M19 7v19" stroke="#fff" stroke-width="2"/>','Main.dc.html',True)+nav('Çıkartmalar',star(15,16,11),'Odul.dc.html')+nav('Dolap',f'<path d="M10 5l5 4 5-4 8 6-4 6-3-2v11H9V15l-3 2-4-6z" fill="{TOM}"/>','Karakter.dc.html')+nav('Ebeveyn',f'<g transform="translate(15 15)">{LOCK}</g>','Ebeveyn.dc.html')+'</nav>'
page('Main','Macera haritası',390,844,body)

# ---------- PROFİL
def kid(n,acc,c,g,h='Main.dc.html'): return f'<a href="{h}" style="display: flex; flex-direction: column; align-items: center; gap: 2px; padding: 22px 8px 12px; border-radius: 32px; background: {c}; box-shadow: 0 7px 0 rgba(28,43,90,.22)">{cat(104,acc)}<span style="font-size: 26px; line-height: 1.1; font-weight: 800; margin-top: 8px">{n}</span><span style="font-size: 17px; font-weight: 600">{g}</span></a>'
b=bg(f'<rect width="390" height="844" fill="{SUN}"/><g fill="#FFD960">'+''.join(f'<path d="M195 300L{195+900*math.cos(a):.0f} {300+900*math.sin(a):.0f}L{195+900*math.cos(a+.13):.0f} {300+900*math.sin(a+.13):.0f}z"/>' for a in [i*.2618*1 for i in range(24)])+f'</g><path d="M0 740q100-50 210-16t180-14v134H0z" fill="{LEAF}"/><path d="M0 790q120-40 240-10t150-12v76H0z" fill="#268645"/>')
b+=f'<h1 style="position: absolute; left: 20px; right: 20px; top: 56px; margin: 0; text-align: center; font-size: 42px; line-height: 1.05; font-weight: 800">Kim oynuyor?</h1>'
b+=f'<div style="position: absolute; left: 24px; right: 24px; top: 136px; display: grid; grid-template-columns: repeat(2, minmax(0, 1fr)); gap: 24px 18px">{kid("Ela","kasif","#7FDCEB","1. sınıf")}{kid("Kerem","kondüktör","#FF9C8B","2. sınıf")}{kid("Defne","uzay","#A99CF0","3. sınıf")}<a href="Ebeveyn.dc.html" style="display: flex; flex-direction: column; align-items: center; justify-content: center; gap: 8px; border-radius: 32px; background: #fff; font-size: 20px; line-height: 1.15; font-weight: 800; text-align: center">{svg(64,64,f"<circle cx=32 cy=32 r=30 fill={chr(34)}{LEAF}{chr(34)}/>".replace("cx=32","cx=\"32\"").replace("cy=32","cy=\"32\"").replace("r=30","r=\"30\"")+"<path d=\"M32 18v28M18 32h28\" stroke=\"#fff\" stroke-width=\"7\" stroke-linecap=\"round\"/>")}Çocuk ekle</a></div>'
b+=f'<a href="Ebeveyn.dc.html" style="position: absolute; left: 95px; width: 200px; bottom: 28px; height: 52px; border-radius: 26px; background: #fff; display: flex; align-items: center; justify-content: center; font-size: 19px; font-weight: 800">Ebeveyn bölümü</a>'
page('Profil','Kim oynuyor',390,844,b)

# ---------- OYUN ÇATISI
def game(name,title,scene,q,ask,hint,opts,correct,acc,prog,extra='',pos=None,frac=False,ground='#fff',btn=''):
    top=f'<div style="position: absolute; left: 16px; right: 16px; top: 16px; display: flex; align-items: center; gap: 12px"><a href="Main.dc.html" aria-label="Haritaya dön" style="width: 48px; height: 48px; border-radius: 24px; background: #fff; display: flex; align-items: center; justify-content: center">{BACK}</a><div style="flex: 1; height: 20px; border-radius: 10px; background: #fff; padding: 4px; box-sizing: border-box"><div style="width: {prog}%; height: 12px; border-radius: 6px; background: {LEAF}"></div></div>{pill("128",ST)}</div>'
    qh=f'<h1 style="position: absolute; left: 24px; right: 24px; top: 82px; margin: 0; text-align: center; {q[1]}">{q[0]}</h1>' if q else ''
    if pos:
        ans=f'<sc-for list="{{{{ opts }}}}" as="o" hint-placeholder-count="{len(opts)}"><button onClick="{{{{ o.pick }}}}" style="position: absolute; left: {{{{ o.x }}}}; top: {{{{ o.y }}}}; width: 124px; height: 190px; padding: 0; border: 0; background: transparent; opacity: {{{{ o.op }}}}; color: #fff; font-size: 54px; font-weight: 800; line-height: 1"><svg aria-hidden="true" width="124" height="190" viewBox="0 0 124 190" style="position: absolute; left: 0; top: 0"><path d="M62 142q-12 22 2 46" fill="none" stroke="{INK}" stroke-width="2.5"></path><path d="M52 146l10-14 10 14z" fill="{{{{ o.c }}}}"></path><path d="M62 4c34 0 54 26 54 58 0 38-30 76-54 76S8 100 8 62C8 30 28 4 62 4z" fill="{{{{ o.c }}}}"></path><path d="M92 13c16 11 24 29 24 49 0 38-30 76-54 76-7 0-14-3-21-8 46-10 68-66 51-117z" fill="{INK}" opacity=".16"></path><path d="M26 52q4-22 22-30" fill="none" stroke="#fff" stroke-opacity=".7" stroke-width="8" stroke-linecap="round"></path></svg><span style="position: absolute; left: 0; right: 0; top: 46px">{{{{ o.t }}}}</span></button></sc-for>'
    else:
        inner=('<span style="display: block; border-bottom: 5px solid #1C2B5A; padding: 0 8px; line-height: 1">{{ o.t }}</span><span style="display: block; line-height: 1.1">{{ o.d }}</span>' if frac else '{{ o.t }}')
        ans=f'<div style="position: absolute; left: 20px; right: 20px; top: 596px; display: flex; gap: 14px"><sc-for list="{{{{ opts }}}}" as="o" hint-placeholder-count="3"><button onClick="{{{{ o.pick }}}}" style="flex: 1; height: 104px; padding: 0; border: 0; border-radius: 30px; background: {{{{ o.bg }}}}; box-shadow: 0 8px 0 {{{{ o.sh }}}}; color: {INK}; font-size: {btn or ("36px" if frac else "52px")}; font-weight: 800; line-height: 1; display: flex; flex-direction: column; align-items: center; justify-content: center">{inner}</button></sc-for></div>'
    bub=f'<div style="position: absolute; left: 0; right: 0; bottom: 0; height: 112px; background: {{{{ bar }}}}"></div>'+at(8,716,cat(100,acc))+f'<div style="position: absolute; left: 116px; right: 16px; top: 748px; min-height: 76px; display: flex; align-items: center; gap: 10px; color: {INK}"><p aria-live="polite" style="flex: 1; margin: 0; font-size: 19px; line-height: 1.2; font-weight: 700">{{{{ msg }}}}</p><sc-if value="{{{{ ok }}}}" hint-placeholder-val="{{{{ false }}}}"><a href="Odul.dc.html" style="height: 52px; padding: 0 20px; border-radius: 26px; background: {SUN}; display: flex; align-items: center; font-size: 20px; font-weight: 800">Devam</a></sc-if><sc-if value="{{{{ no }}}}" hint-placeholder-val="{{{{ true }}}}"><button aria-label="Soruyu dinle" style="flex: none; width: 52px; height: 52px; border: 0; border-radius: 26px; background: {INK}; display: flex; align-items: center; justify-content: center">{SND}</button></sc-if></div>'
    O=[{'t':str(o[0] if isinstance(o,tuple) else o),'d':str(o[1]) if isinstance(o,tuple) else ''} for o in opts]
    if pos:
        for o,p in zip(O,pos): o.update(x=f'{p[0]}px',y=f'{p[1]}px',c=p[2])
    js=f'''const s = this.state.picked, good = {correct};
const opts = {json.dumps(O,ensure_ascii=False)}.map((o, i) => ({{ ...o,
bg: s === i ? (i === good ? '#8BE0A0' : '#FFD0C7') : '#FFFFFF',
sh: s === i ? (i === good ? '#35B05A' : '#F2503B') : 'rgba(28,43,90,.28)',
op: s === good && i !== good ? 0.35 : (s === i && i !== good ? 0.45 : 1),
pick: () => this.setState({{ picked: i }}) }}));
const ok = s === good;
return {{ opts, ok, no: !ok, bar: ok ? '#B5EFC2' : '#FFFFFF', msg: ok ? 'Harika, doğru buldun!' : s === null ? {json.dumps(ask,ensure_ascii=False)} : {json.dumps(hint,ensure_ascii=False)} }};'''
    page(name,title,390,844,bg(scene)+top+qh+extra+ans+bub,js,'{ picked: null }')
BIG='font-size: 76px; line-height: 1; font-weight: 800'
MID='font-size: 30px; line-height: 1.1; font-weight: 800'
# 1 balon
s='<rect width="390" height="844" fill="#8FDDF5"/><circle cx="330" cy="150" r="120" fill="#B4E9F9"/><circle cx="330" cy="150" r="44" fill="#FFC928"/>'+cloud(14,190,1.1)+cloud(250,330,1)+cloud(20,520,.8)+f'<path d="M0 650q90-60 190-20t200-30v244H0z" fill="#7CCB6B"/><path d="M0 700q110-46 220-10t170-20v174H0z" fill="{LEAF}"/>'+tree(40,668,.9)+tree(350,664,1)
game('Balon','Balon patlatma',s,('5 + 3',BIG),'Doğru balona dokun ve patlat.','Az kaldı! 5’ten başla, üç kez ileri say: 6, 7, …',[7,8,6,9],1,'atki',40,pos=[(24,196,TOM),(222,176,GRAPE),(56,420,'#1579B8'),(236,404,'#C2410C')])
# 2 meyve
s=f'<rect width="390" height="844" fill="#FFE9A8"/><path d="M0 430q100-40 200-14t190-20v450H0z" fill="#9BD66F"/><path d="M0 500q120-30 240-6t150-10v360H0z" fill="{LEAF}"/><path d="M178 250h34q-4 130 22 230h-78q26-100 22-230z" fill="#A8612F"/><path d="M200 250h12q-4 130 22 230h-28q10-110-6-230z" fill="#84481F"/><path d="M60 300c-50-10-48-80 0-90 0-60 70-90 110-54 44-40 130-16 130 44 60 0 66 90 8 102-30 46-100 30-120 12-40 30-110 24-128-14z" fill="#35B05A"/><path d="M300 200c60 0 66 90 8 102-30 46-100 30-120 12 80 4 120-50 112-114z" fill="#268645"/>'
for x,y in [(92,250),(150,205),(208,188),(262,222),(312,256),(140,282),(226,276)]: s+=apple(x,y,1.05)
s+='<path d="M120 490h150l-16 72q-4 12-16 12h-86q-12 0-16-12z" fill="#D98B3A"/><path d="M114 480h162v20H114z" fill="#F2AE5F"/><path d="M130 520h130M136 545h118" stroke="#A8612F" stroke-width="5"/><path d="M130 482q65-90 130 0" fill="none" stroke="#A8612F" stroke-width="9"/>'
game('Meyve','Meyve sayma',s,('Ağaçta kaç elma var?',MID),'Elmaları parmağınla tek tek say.','Bir daha sayalım. Saydığın elmaya dokun.',[6,7,8],1,'',20)
# 3 tren
s=f'<rect width="390" height="844" fill="#FFB59F"/><circle cx="195" cy="330" r="120" fill="#FFD960"/><path d="M0 360l90-120 70 80 90-130 140 170v140H0z" fill="#E77A6B"/><path d="M250 190l140 170v120H220z" fill="#CF5F55"/><path d="M0 440q120-50 230-16t160-18v440H0z" fill="#F7B733"/><path d="M0 560q140-26 390-6v290H0z" fill="#E59A15"/><path d="M0 531h390" stroke="#7A4420" stroke-width="7"/>'+''.join(f'<rect x="{i*30+4}" y="534" width="14" height="14" rx="3" fill="#A8612F"/>' for i in range(13))
wh=lambda x,r=12:f'<circle cx="{x}" cy="{528-r}" r="{r}" fill="{INK}"/><circle cx="{x}" cy="{528-r}" r="{r*.42}" fill="{SUN}"/>'
s+=f'<g><rect x="296" y="408" width="48" height="98" rx="8" fill="{TOM}"/><rect x="288" y="398" width="62" height="14" rx="7" fill="{INK}"/><rect x="306" y="422" width="28" height="28" rx="6" fill="#BFF0FF"/><rect x="338" y="446" width="44" height="60" rx="14" fill="{TOM}"/><path d="M338 484h44v8q0 14-14 14h-30z" fill="#C93A27"/><path d="M350 446l-4-34h26l-4 34z" fill="{INK}"/><circle cx="366" cy="384" r="12" fill="#fff"/><circle cx="346" cy="360" r="16" fill="#fff"/><circle cx="316" cy="340" r="11" fill="#fff" opacity=".8"/>'+wh(314,15)+wh(346,11)+wh(371,11)+'</g>'
ex=''
for i,(n,c,d) in enumerate([('2','#1579B8','#0F5C8E'),('4','#1F7F3E','#16602E'),('6',GRAPE,'#43339E'),('?','#fff','#D9E6F2')]):
    x=8+i*71; s+=f'<path d="M{x+60} 494h14" stroke="{INK}" stroke-width="6"/><rect x="{x}" y="436" width="64" height="70" rx="12" fill="{c}"/><path d="M{x} 490h64v4q0 12-12 12h-40q-12 0-12-12z" fill="{d}"/>'+wh(x+16,11)+wh(x+48,11)
    ex+=at(x,440,n,f'width: 64px; text-align: center; font-size: 40px; line-height: 50px; font-weight: 800; color: {"#fff" if i<3 else INK}')
game('Tren','Sayı treni',s,('Boş vagona hangi sayı gelir?',MID),'Vagonlar ikişer ikişer artıyor.','Her vagonda 2 ekle: 2, 4, 6, sonra?',[7,8,9],1,'kondüktör',60,ex)
# 4 roket
s='<rect width="390" height="844" fill="#2D2380"/><path d="M0 560q120-60 240-16t150-30v330H0z" fill="#43339E"/><circle cx="330" cy="200" r="52" fill="#FF9A3D"/><path d="M352 153a52 52 0 0 1-46 93 60 60 0 0 0 46-93z" fill="#D96F17"/><ellipse cx="330" cy="204" rx="84" ry="14" fill="none" stroke="#FFC928" stroke-width="7" transform="rotate(-16 330 204)"/>'+''.join(f'<circle cx="{x}" cy="{y}" r="{r}" fill="#fff" opacity=".8"/>' for x,y,r in [(30,120,3),(90,190,2),(250,180,2),(370,330,3),(20,380,2),(180,210,3),(60,560,3),(350,470,2),(210,560,2),(300,300,2)])
s+='<g transform="translate(84 220)"><path d="M28 268q18 74 32 84 14-10 32-84z" fill="#FF9A3D"/><path d="M42 268q10 44 18 52 8-8 18-52z" fill="#FFC928"/><path d="M18 180L-8 236l4 24 34-22zM102 180l26 56-4 24-34-22z" fill="#F2503B"/><path d="M60 0q52 60 46 180-2 54-14 88H28q-12-34-14-88Q8 60 60 0z" fill="#fff"/><path d="M60 0q52 60 46 180-2 54-14 88H66q30-120-6-268z" fill="#D9E6F2"/><path d="M60 0q22 26 33 62-33-12-66 0Q38 26 60 0z" fill="#F2503B"/><circle cx="60" cy="112" r="27" fill="#1C2B5A"/><circle cx="60" cy="112" r="20" fill="#7FDCEB"/><path d="M48 108q3-10 12-12" stroke="#fff" stroke-width="5" fill="none" stroke-linecap="round"/><path d="M24 226h72" stroke="#F2503B" stroke-width="12"/></g>'
s+=''.join(f'<rect x="226" y="{312+r*68}" width="148" height="54" rx="27" fill="#5A48C8"/>'+''.join(star(250+c*33,340+r*68,11) for c in range(4)) for r in range(3))
game('Roket','Çarpım roketi',s,('3 × 4',BIG+'; color: #fff'),'Yakıtı doldur! 3 sıra, her sırada 4 yıldız var.','Dörder dörder say: 4, 8, …',[10,12,14],1,'uzay',50)
# 5 pizza
cx,cy=195,372
s=f'<rect width="390" height="844" fill="#FF7D66"/><g fill="#FF9C8B">'+''.join(f'<rect x="{(i%5)*78+(i//5%2)*39-39}" y="{150+(i//5)*64}" width="70" height="56" rx="8"/>' for i in range(35))+f'</g><path d="M0 560h390v284H0z" fill="#A8612F"/><path d="M0 560h390v16H0z" fill="#F2AE5F"/><ellipse cx="{cx}" cy="{cy+18}" rx="172" ry="168" fill="{INK}" opacity=".2"/><circle cx="{cx}" cy="{cy}" r="168" fill="#fff"/><circle cx="{cx}" cy="{cy}" r="148" fill="#E4EDF5"/>'
def sl(dx,dy,a):
    return f'<g transform="translate({cx+dx} {cy+dy}) rotate({a})"><path d="M0 0V-136A136 136 0 0 1 136 0z" fill="#D98B3A"/><path d="M0 0V-118A118 118 0 0 1 118 0z" fill="#FFD45E"/><circle cx="34" cy="-78" r="17" fill="{TOM}"/><circle cx="82" cy="-40" r="17" fill="{TOM}"/><circle cx="34" cy="-30" r="12" fill="{TOM}"/><path d="M66-92q12-4 16 8-12 4-16-8zM56-50q12-2 14 8-12 4-14-8z" fill="{LEAF}"/></g>'
s+=sl(4,4,90)+sl(-4,4,180)+sl(-4,-4,270)+f'<path d="M{cx+4} {cy-4}V{cy-136}A136 132 0 0 1 {cx+136} {cy-4}z" fill="none" stroke="#9DB2C9" stroke-width="4" stroke-dasharray="10 9"/>'
game('Pizza','Pizza kesirleri',s,('Pizzanın ne kadarı kaldı?',MID),'Pizza 4 eşit dilimdi. Kaç dilim duruyor?','Alta bütün dilimleri, üste kalanları yaz.',[(1,4),(2,4),(3,4)],2,'asci',70,frac=True)
# 6 dükkan
s=f'<rect width="390" height="844" fill="#BFEBDD"/><path d="M0 150h390v300H0z" fill="#9BDCC8"/>'+''.join(f'<path d="M{i*65} 140h65v44a32.500 30 0 0 1-65 0z" fill="{"#F2503B" if i%2==0 else "#fff"}"/>' for i in range(6))+'<rect y="132" width="390" height="14" fill="#1C2B5A"/>'
s+=f'<circle cx="316" cy="290" r="48" fill="{INK}"/><circle cx="316" cy="290" r="40" fill="#fff"/>'+''.join(f'<circle cx="{316+33*math.sin(i*math.pi/6):.1f}" cy="{290-33*math.cos(i*math.pi/6):.1f}" r="{3 if i%3==0 else 1.6}" fill="{INK}"/>' for i in range(12))+f'<path d="M316 290v-26M316 290h17" stroke="{TOM}" stroke-width="5" stroke-linecap="round"/><path d="M20 400h230" stroke="#A8612F" stroke-width="12"/>'
s+='<g transform="translate(24 394)"><path d="M0 0v-50q0-10 10-10h26q10 0 10 10V0z" fill="#FF9A3D"/><rect x="4" y="-72" width="38" height="14" rx="4" fill="#1C2B5A"/><rect x="2" y="-40" width="42" height="22" fill="#fff"/></g>'
counter='<path d="M0 452h390v24H0z" fill="#F2AE5F"/><path d="M0 476h390v368H0z" fill="#D98B3A"/><path d="M0 476h390v10H0z" fill="#A8612F"/>'
def simit(x,y): 
    return f'<g transform="translate({x} {y})"><circle r="38" fill="none" stroke="#B5651D" stroke-width="26"/><path d="M-27-27A38 38 0 0 1 38 0" fill="none" stroke="#D98B3A" stroke-width="18" stroke-linecap="round"/>'+''.join(f'<ellipse cx="{38*math.cos(a)+(i%3-1)*6:.1f}" cy="{38*math.sin(a)+(i%2)*6-3:.1f}" rx="3.4" ry="2" fill="#FFF0C2" transform="rotate({i*40} {38*math.cos(a):.1f} {38*math.sin(a):.1f})"/>' for i,a in enumerate([k*.33 for k in range(19)]))+'</g>'
ex=at(84,262,cat(168,'asci'))+bg(counter+f'<ellipse cx="276" cy="446" rx="80" ry="14" fill="#fff"/>'+simit(276,396)+f'<path d="M58 470h130l16 38-16 38H58q-10 0-10-10v-56q0-10 10-10z" fill="#fff"/><circle cx="184" cy="508" r="6" fill="{INK}"/>')+at(62,482,'15 lira','font-size: 34px; line-height: 52px; font-weight: 800; white-space: nowrap')
game('Dukkan','Simit dükkânı',s,('Simidi tam parayla al',MID),'Toplamı 15 lira olan parayı seç.','Önce 10’u say, sonra kaç eklemelisin?',['5+5','10+5','10+10'],1,'atki',80,ex,btn='32px')

# ---------- ÖDÜL
b=bg(f'<rect width="390" height="844" fill="{GRAPE}"/><g fill="#6C5BD6">'+''.join(f'<path d="M195 400L{195+900*math.cos(a):.0f} {400+900*math.sin(a):.0f}L{195+900*math.cos(a+.19):.0f} {400+900*math.sin(a+.19):.0f}z"/>' for a in [i*.3927 for i in range(16)])+'</g>'+''.join(f'<rect x="{x}" y="{y}" width="14" height="22" rx="4" fill="{c}" transform="rotate({r} {x} {y})"/>' for x,y,c,r in [(30,150,SUN,20),(340,130,TOM,-30),(60,330,SEA,50),(345,320,LEAF,15),(24,470,TOM,-20),(356,470,SUN,40),(36,250,LEAF,-40),(350,236,SEA,25),(52,610,SUN,10)])+star(92,196,40)+star(298,196,40)+star(195,160,56)+f'<ellipse cx="195" cy="548" rx="130" ry="20" fill="#43339E"/>')
b+=at(75,286,cat(240,'tac',cheer=True))
b+=f'<h1 style="position: absolute; left: 20px; right: 20px; top: 44px; margin: 0; text-align: center; font-size: 46px; line-height: 1.05; font-weight: 800; color: #fff">Bravo Ela!</h1>'
b+=f'<div style="position: absolute; left: 20px; right: 20px; bottom: 24px; padding: 18px; border-radius: 34px; background: #fff; display: flex; flex-direction: column; gap: 14px"><div style="display: flex; align-items: center; gap: 14px">{svg(70,70,f"<circle cx=\"35\" cy=\"35\" r=\"33\" fill=\"#FFE9A8\"/>"+apple(35,38,1.1))}<p style="margin: 0; font-size: 21px; line-height: 1.2; font-weight: 700">Yeni çıkartma kazandın: Kırmızı elma</p></div><a href="Tren.dc.html" style="height: 60px; border-radius: 30px; background: {SUN}; box-shadow: 0 6px 0 #D99A00; display: flex; align-items: center; justify-content: center; font-size: 24px; font-weight: 800">Sonraki oyun</a><a href="Main.dc.html" style="height: 44px; margin-top: 4px; display: flex; align-items: center; justify-content: center; font-size: 19px; font-weight: 700">Haritaya dön</a></div>'
page('Odul','Oyun sonu',390,844,b)

# ---------- EBEVEYN
days=[('Pzt',18),('Sal',25),('Çar',12),('Per',30),('Cum',22),('Cmt',28),('Paz',15)]
bars=''.join(f'<div style="flex: 1; display: flex; flex-direction: column; align-items: center; justify-content: flex-end; gap: 4px; height: 150px; font-size: 14px; line-height: 1.2; font-weight: 600"><span>{v}</span><div style="width: 100%; max-width: 30px; height: {v*3.4:.0f}px; border-radius: 8px; background: {SEA}"></div><span>{d}</span></div>' for d,v in days)
def topic(n,p,c,t): return f'<div style="display: flex; flex-direction: column; gap: 5px"><div style="display: flex; justify-content: space-between; font-size: 17px; line-height: 1.2; font-weight: 700"><span>{n}</span><span style="font-weight: 600">{t}</span></div><div style="height: 12px; border-radius: 6px; background: #E2EAF2"><div style="width: {p}%; height: 12px; border-radius: 6px; background: {c}"></div></div></div>'
card='background: #fff; border-radius: 24px; padding: 16px 18px'
b=f'<div style="position: absolute; left: 0; top: 0; width: 390px; height: 176px; background: {INK}"></div>'+at(290,58,cat(92,'atki'))
b+=f'<div style="position: absolute; left: 18px; right: 18px; top: 18px; display: flex; flex-direction: column; gap: 12px"><a href="Main.dc.html" style="align-self: flex-start; height: 44px; display: flex; align-items: center; gap: 8px; padding: 0 16px 0 10px; border-radius: 22px; background: #fff; font-size: 17px; font-weight: 700">{BACK}Haritaya dön</a><h1 style="margin: 2px 0 10px; color: #fff; font-size: 32px; line-height: 1.1; font-weight: 800">Ela bu hafta<br>150 dakika oynadı</h1>'
b+=f'<section style="{card}"><h2 style="margin: 0 0 6px; font-size: 19px; line-height: 1.2; font-weight: 700">Günlük dakika</h2><div style="display: flex; gap: 8px">{bars}</div></section>'
b+=f'<section style="{card}; display: flex; flex-direction: column; gap: 12px"><h2 style="margin: 0; font-size: 19px; line-height: 1.2; font-weight: 700">Konular</h2>{topic("Sayma",96,LEAF,"Çok iyi")}{topic("Toplama",78,LEAF,"İyi")}{topic("Çıkarma",42,TOM,"Desteğe ihtiyacı var")}</section>'
b+=f'<section style="{card}; display: flex; align-items: center; justify-content: space-between"><div><h2 style="margin: 0; font-size: 19px; line-height: 1.2; font-weight: 700">Günlük süre sınırı</h2><p style="margin: 2px 0 0; font-size: 16px; line-height: 1.2">{{{{ dk }}}} dakika</p></div><div style="display: flex; gap: 8px"><button onClick="{{{{ az }}}}" aria-label="Azalt" style="width: 46px; height: 46px; border: 0; border-radius: 23px; background: #E2EAF2; color: {INK}; font-size: 28px; line-height: 1; font-weight: 700">−</button><button onClick="{{{{ art }}}}" aria-label="Artır" style="width: 46px; height: 46px; border: 0; border-radius: 23px; background: #E2EAF2; color: {INK}; font-size: 28px; line-height: 1; font-weight: 700">+</button></div></section>'
b+=f'<section style="background: {SUN}; border-radius: 24px; padding: 14px 18px; display: flex; align-items: center; justify-content: space-between; gap: 10px"><p style="margin: 0; font-size: 18px; line-height: 1.2; font-weight: 700">Pro ile tüm adalar ve 4 çocuk profili</p><button style="flex: none; height: 48px; padding: 0 20px; border: 0; border-radius: 24px; background: {INK}; color: #fff; font-size: 18px; font-weight: 700">Pro’yu gör</button></section><p style="margin: 0; text-align: center; font-size: 14px; color: #47557E">Örnek veriler</p></div>'
page('Ebeveyn','Ebeveyn bölümü',390,844,b,'const n = this.state.dk; return { dk: n, az: () => this.setState({ dk: Math.max(10, n - 5) }), art: () => this.setState({ dk: Math.min(120, n + 5) }) };','{ dk: 30 }',extra='background: #D9EEF4;')

# ---------- KARAKTER
def c1(n,a,t,ch=False): return f'<div style="display: flex; flex-direction: column; align-items: center; text-align: center">{cat(138,a,cheer=ch)}<span style="margin-top: 10px; font-size: 22px; line-height: 1.15; font-weight: 800">{n}</span><span style="font-size: 17px; line-height: 1.25; font-weight: 500">{t}</span></div>'
pal=[('Deniz',SEA,INK),('Güneş',SUN,INK),('Nar','#F2503B',INK),('Yaprak',LEAF,INK),('Gece',GRAPE,'#fff'),('Mürekkep',INK,'#fff')]
b=bg(f'<rect width="1330" height="760" fill="#7FDCEB"/><path d="M0 560q330-80 700-20t630-30v250H0z" fill="#fff"/><circle cx="240" cy="330" r="200" fill="{SUN}"/>',1330,760)
b+=at(70,150,cat(330,'',cheer=True))
b+=f'<div style="position: absolute; left: 500px; top: 48px; width: 780px"><h1 style="margin: 0; font-size: 52px; line-height: 1.05; font-weight: 800">Mırnav, bir Van kedisi</h1><p style="margin: 10px 0 0; font-size: 21px; line-height: 1.35; font-weight: 500; max-width: 700px">Bir gözü mavi, bir gözü kehribar. Çocuğa soruyu okur, takılınca ipucu verir, kazandığı yıldızlarla giyinir.</p></div>'
b+=f'<div style="position: absolute; left: 490px; top: 232px; width: 800px; display: grid; grid-template-columns: repeat(5, minmax(0, 1fr)); gap: 12px">{c1("Kâşif","kasif","Haritada")}{c1("Kondüktör","kondüktör","Sayı treninde")}{c1("Astronot","uzay","Roket oyununda")}{c1("Aşçı","asci","Pizzacıda")}{c1("Kral","tac","Oyun sonunda",True)}</div>'
b+=f'<div style="position: absolute; left: 40px; right: 40px; bottom: 36px; display: grid; grid-template-columns: repeat(6, minmax(0, 1fr)); gap: 14px">'+''.join(f'<div style="height: 104px; border-radius: 26px; background: {c}; color: {t}; display: flex; flex-direction: column; justify-content: flex-end; padding: 12px 18px; box-sizing: border-box"><span style="font-size: 22px; line-height: 1.1; font-weight: 800">{n}</span><span style="font-size: 16px; line-height: 1.2; font-weight: 600">{c}</span></div>' for n,c,t in pal)+'</div>'
page('Karakter','Mırnav ve renkler',1330,760,b)

# ---------- DÜNYALAR
W=[('1. sınıf','Meyve Adaları','Sayma, toplama, çıkarma, şekiller','#17A9C4',lambda:f'<path d="M0 230h317v130H0z" fill="#0F8CA5"/>'+island(158,230,230,LEAF,'#268645',tree(-60,0,1.5)+apple(-76,-66,.5)+apple(-48,-52,.5)+apple(30,-16,1)+apple(68,0,.8)),INK),
('2. sınıf','Tren Vadisi','Örüntü, para, saat, çarpmaya giriş','#FFB59F',lambda:f'<circle cx="160" cy="170" r="80" fill="#FFD960"/><path d="M0 260l80-130 60 90 70-120 107 150v110H0z" fill="#E77A6B"/><path d="M0 270h317v90H0z" fill="#F7B733"/><path d="M0 300h317" stroke="#7A4420" stroke-width="7"/><rect x="40" y="236" width="76" height="54" rx="10" fill="#2A9FE8"/><rect x="128" y="236" width="76" height="54" rx="10" fill="{LEAF}"/><rect x="216" y="204" width="40" height="86" rx="8" fill="{TOM}"/><rect x="250" y="240" width="46" height="50" rx="12" fill="{TOM}"/><path d="M262 240l-4-30h24l-4 30z" fill="{INK}"/><rect x="224" y="216" width="22" height="22" rx="5" fill="#BFF0FF"/>'+''.join(f'<circle cx="{x}" cy="288" r="11" fill="{INK}"/><circle cx="{x}" cy="288" r="4.500" fill="{SUN}"/>' for x in (58,98,146,186,232,278)),INK),
('3. sınıf','Yıldız Üssü','Çarpma, bölme, kesirler, ölçme','#2D2380',lambda:'<path d="M0 270q90-50 180-10t137-16v116H0z" fill="#5A48C8"/><circle cx="84" cy="140" r="46" fill="#FF9A3D"/><path d="M104 98a46 46 0 0 1-42 82 54 54 0 0 0 42-82z" fill="#D96F17"/><ellipse cx="84" cy="144" rx="74" ry="12" fill="none" stroke="#FFC928" stroke-width="6" transform="rotate(-16 84 144)"/><g transform="translate(180 96) scale(.66) rotate(14 60 130)"><path d="M28 268q18 74 32 84 14-10 32-84z" fill="#FFC928"/><path d="M18 180L-8 236l4 24 34-22zM102 180l26 56-4 24-34-22z" fill="#F2503B"/><path d="M60 0q52 60 46 180-2 54-14 88H28q-12-34-14-88Q8 60 60 0z" fill="#fff"/><path d="M60 0q52 60 46 180-2 54-14 88H66q30-120-6-268z" fill="#D9E6F2"/><path d="M60 0q22 26 33 62-33-12-66 0Q38 26 60 0z" fill="#F2503B"/><circle cx="60" cy="112" r="27" fill="#1C2B5A"/><circle cx="60" cy="112" r="20" fill="#7FDCEB"/></g>'+star(40,230,10)+star(150,60,9)+star(290,90,7),'#fff'),
('4. sınıf','Buluş Şehri','Büyük sayılar, kesirler, alan, problemler','#FF7D66',lambda:'<path d="M0 190h60v-50h60v70h50v-110h70v80h77v180H0z" fill="#E0604C"/><path d="M20 210h74v150H20zM116 160h80v200h-80zM216 200h84v160h-84z" fill="#1C2B5A"/>'+''.join(f'<rect x="{x}" y="{y}" width="16" height="18" rx="4" fill="#FFC928"/>' for x,y in [(34,226),(62,226),(34,258),(62,258),(130,178),(164,178),(130,210),(164,210),(130,242),(232,218),(266,218),(232,250),(266,250)])+'<path d="M0 290h317v70H0z" fill="#FFC928"/><g transform="translate(156 118)" fill="#35B05A">'+''.join(f'<rect x="-8" y="-46" width="16" height="92" rx="4" transform="rotate({a})"/>' for a in (0,45,90,135))+'<circle r="33"/></g><circle cx="156" cy="118" r="14" fill="#fff"/>',INK)]
b='<div style="position: absolute; left: 0; top: 0; display: flex; width: 1330px; height: 620px">'
for g,n,t,c,f,col in W:
    b+=f'<section style="flex: 1; display: flex; flex-direction: column; background: {c}; color: {col}"><div style="height: 243px; box-sizing: border-box; padding: 40px 28px 0"><p style="margin: 0; font-size: 24px; line-height: 1.2; font-weight: 700">{g}</p><h2 style="margin: 2px 0 12px; font-size: 42px; line-height: 1.02; font-weight: 800">{n}</h2><p style="margin: 0; font-size: 20px; line-height: 1.3; font-weight: 600">{t}</p></div><svg aria-hidden="true" viewBox="0 0 317 360" preserveAspectRatio="xMidYMax slice" style="display: block; width: 100%; height: 377px">{f()}</svg></section>'
b+='</div>'
page('Dunyalar','Dört sınıf, dört dünya',1330,620,b)

B={};N={}
def put(n,x,y,w,h,t,i): B[n+'.dc.html']=dict(x=x,y=y,w=w,h=h,title=t,**({'is_interactive':True} if i else {}))
for i,(n,t) in enumerate([('Main','Macera haritası'),('Profil','Kim oynuyor?'),('Odul','Oyun sonu'),('Ebeveyn','Ebeveyn bölümü')]): put(n,i*470,0,390,844,t,True)
for i,(n,t) in enumerate([('Balon','Balon patlatma'),('Meyve','Meyve sayma'),('Tren','Sayı treni'),('Roket','Çarpım roketi'),('Pizza','Pizza kesirleri'),('Dukkan','Simit dükkânı')]): put(n,i*470,1264,390,844,t,True)
put('Karakter',0,2528,1330,760,'Mırnav ve renkler',False);put('Dunyalar',1410,2528,1330,620,'Dört dünya',False)
for k,y,t in [('t1',-240,'Ana ekranlar'),('t2',1024,'Altı oyun'),('t3',2288,'Karakter, renkler ve dünyalar')]: N[k]=dict(x=0,y=y,text=t,kind='title1',maxW=2740)
json.dump({"v":3,"createdOnFiles":{"v":1,"at":"2027-01-01T18:00:00Z"},"title":"Matematik macerası ekranları","launch":{"view":"canvas"},"pages":[],"boards":B,"order":list(B),"notes":N,"designSystems":[]},open(R+'canvas.json','w'),ensure_ascii=False,indent=1)
