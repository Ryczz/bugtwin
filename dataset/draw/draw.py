"""Step 5 draw. Rules fixed on 23 December 2026 before any list was seen.
1. Every change (no merges) from 22 Dec 2021 to 22 Dec 2026 on the main line of each design, that edits the chip's own Verilog.
2. The first line of its message contains a repair word, and the first line or the text contains a topic word.
3. Fixes already used in the 17 pairs are left out.
4. Shuffle with seed 20261222. Work down the list in that order. Every skipped entry gets a written reason.
usage: python3 draw.py [output file]. It should give the same list as candidates.csv."""
import subprocess,re,random,csv,sys,os
D=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..','designs')      # filled by scripts/get_designs.sh. Only these paths and the fixed end versions were changed for the release
R={'ibex':(D+'/ibex','85b41d552f14f17c3ef7e45d49f92fa216289785',r'^rtl/.*\.svh?$'),'cv32e40p':(D+'/cv32e40p','b353438ff469c030c89f6804f3b24a2852880e8b',r'^rtl/.*\.svh?$'),
   'cva6':(D+'/cva6','bc70d82da186048a64b95060fb22f388895a2909',r'^core/.*\.svh?$'),'hazard3':(D+'/Hazard3','ba0c83c657a21f2e9946cf02cbc6c8d3d9a7dab6',r'^hdl/.*\.vh?$')}
FIX=re.compile(r'\b(fix\w*|bug\w*|correct\w*|wrong\w*|incorrect\w*|repair\w*|prevent\w*|missing|illegal|must|should)\b',re.I)
TOPIC=re.compile(r'\b(pmp\w*|smepmp|privilege\w*|priv|m-mode|u-mode|s-mode|mret|sret|dret|mstatus|mprv|mpp|debug\w*|dcsr|dpc|trigger\w*|interrupt\w*|irq\w*|nmi|exception\w*|trap\w*|csr\w*|lock\w*|reset|medeleg|mideleg|mcounteren|wfi|ebreak|ecall|illegal)\b',re.I)
USED={'46404cf8','48733e23','423264ce','a05d4d82','409892ec','2bc785e7','7f9e704f','90d780eb1','0a160c929','ad99b0f6e','8bf6edcdc','e96842f','9b21083','c1d6f27','8f58779','a84742a','a1d1320'}
rows=[]
for d,(p,tip,pat) in R.items():
    out=subprocess.run(['git','-C',p,'log','--no-merges','--since=2021-12-22T00:00:00Z','--until=2026-12-22T23:59:59Z','--date=short','--format=\x1e%H\x1f%cd\x1f%s\x1f%b\x1f','--name-only',tip],capture_output=True,text=True,errors='replace').stdout
    n=m=0
    for rec in out.split('\x1e')[1:]:
        h,date,s,b,files=rec.split('\x1f'); f=[x for x in files.split() if re.match(pat,x)]
        if not f: continue
        n+=1
        if not(FIX.search(s) and TOPIC.search(s+' '+b)): continue
        if any(h.startswith(u) for u in USED): continue
        m+=1; rows.append((d,h[:12],date,s.strip(),len(f)))
    print(d,'changes to chip code',n,'candidates',m,file=sys.stderr)
rows.sort(key=lambda r:(r[0],r[2],r[1])); random.Random(20261222).shuffle(rows)
w=csv.writer(open(sys.argv[1] if len(sys.argv)>1 else 'candidates_again.csv','w',newline=''),lineterminator='\n'); w.writerow(['order','design','change','date','message','chip files changed'])
for i,r in enumerate(rows,1): w.writerow((i,*r))
