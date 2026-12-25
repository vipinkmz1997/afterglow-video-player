"""List DLLs that something in the app imports but that neither ships nor belongs to Windows."""
import os,subprocess,sys,collections
R=sys.argv[1]; have=set(); files=[]
for d,_,fs in os.walk(R):
    for f in fs:
        if f.lower().endswith(('.dll','.pyd','.exe')): have.add(f.lower()); files.append(os.path.join(d,f))
W=set(x.lower() for x in os.listdir('/usr/lib/x86_64-linux-gnu/wine/x86_64-windows'))
miss=collections.defaultdict(set)
for f in files:
    o=subprocess.run(['x86_64-w64-mingw32-objdump','-p',f],capture_output=True,text=True).stdout
    for l in o.splitlines():
        if 'DLL Name:' in l:
            n=l.split(':')[1].strip().lower()
            if n not in have: miss[n].add(os.path.basename(f))
for n,u in sorted(miss.items()):
    if n not in W: print('NOT IN WINE',n,sorted(u)[:4])
print('system:',sorted(n for n in miss if n in W and not n.startswith('api-ms')))
