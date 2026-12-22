#!/usr/bin/env python3
"""EN-01: compare two EAR/WAR files by content, sorting the differences: line endings only, build records (dates, versions), or real.
Usage: compare-ear-text.py A.ear B.ear"""
import sys,zipfile,io,difflib,collections
def walk(data,pre,out):
    with zipfile.ZipFile(io.BytesIO(data)) as z:
        for i in z.infolist():
            if i.is_dir(): continue
            d=z.read(i); n=pre+i.filename
            if i.filename.lower().endswith(('.war','.jar')): out[n+' [package]']=b''; walk(d,n+'!/',out)
            else: out[n]=d
a,b={},{}
for p,o in zip(sys.argv[1:3],(a,b)): walk(open(p,'rb').read(),'',o)
lf=lambda d:d.replace(b'\r\n',b'\n')
k=collections.defaultdict(list)
for n in sorted(set(a)&set(b)):
    if a[n]==b[n]: k['identical'].append(n)
    elif lf(a[n])==lf(b[n]): k['line endings only'].append(n)
    elif n.endswith(('MANIFEST.MF','pom.properties')): k['build records'].append(n)
    else: k['REAL'].append(n)
k['only in first']=sorted(set(a)-set(b)); k['only in second']=sorted(set(b)-set(a))
print({x:len(v) for x,v in k.items()},'classes:',sum(n.endswith('.class') for n in a),'identical classes:',sum(n.endswith('.class') for n in k['identical']))
for x in ('REAL','only in first','only in second'):
    for n in k[x][:60]:
        print(x,n,len(a.get(n,b'')),len(b.get(n,b'')))
        if x=='REAL' and not n.endswith('.class'):
            for l in list(difflib.unified_diff(lf(a[n]).decode('latin-1').split('\n'),lf(b[n]).decode('latin-1').split('\n'),lineterm='',n=0))[2:14]: print('     ',l[:170])
