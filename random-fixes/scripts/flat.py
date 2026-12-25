import sys,re,os
def flat(p):
    for l in open(p):
        l=re.sub(r'//.*','',l).strip()
        l=re.sub(r'\$\{(\w+)\}',lambda m:os.environ.get(m[1],''),l)
        if not l: continue
        if l[:3] in('-F ','-f '): flat(l[3:].strip())
        elif l[0]=="+" or l[0]=="-" or os.path.exists(l): print(l)
flat(sys.argv[1])
