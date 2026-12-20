#!/usr/bin/env python3
"""Compare two EAR files by content, opening the WARs and JARs inside. Usage: compare-ear.py A.ear B.ear"""
import sys,zipfile,io,hashlib
def walk(data,pre,out):
    with zipfile.ZipFile(io.BytesIO(data)) as z:
        for i in z.infolist():
            if i.is_dir(): continue
            d=z.read(i); n=pre+i.filename
            if i.filename.lower().endswith(('.war','.jar')): out[n+' [package]']=None; walk(d,n+'!/',out)
            else: out[n]=hashlib.sha256(d).hexdigest()
a,b=({},{})
for p,o in zip(sys.argv[1:3],(a,b)): walk(open(p,'rb').read(),'',o)
A,B=set(a),set(b); ch=sorted(n for n in A&B if a[n]!=b[n])
print(f'files: {len(a)} and {len(b)}; identical {sum(a[n]==b[n] for n in A&B)}; changed {len(ch)}; only in first {len(A-B)}; only in second {len(B-A)}')
for t,l in (('changed',ch),('only in first',sorted(A-B)),('only in second',sorted(B-A))):
    for n in l[:40]: print(' ',t,n)
