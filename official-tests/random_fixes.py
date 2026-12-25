#!/usr/bin/env python3
"""The official RISC-V tests on the newest chip, healthy and with each mistake of the random fixes planted. Run setup.sh and check.py first.
Also counts, with chips that only print a line, how often an official program reaches the situation that mistakes 4, 22 and 27a-c need."""
import csv,os,re,subprocess,sys,time
from concurrent.futures import ThreadPoolExecutor
OFF,HERE,ROOT=(os.environ[k] for k in('OFF','HERE','ROOT')); os.chdir(OFF); N=min(4,os.cpu_count() or 2); t0=time.time(); os.makedirs('results_random',exist_ok=True)
H3='ba0c83c'; C6='bc70d82da186048a64b95060fb22f388895a2909'
B={'h3':[('newest',''),('put_16','s5_f16_h3')]+[('put_'+p,'s5b_p%s_h3'%p) for p in('27a','27b','27c','28a','28b')]+[('print','s5b_mon_h3')],
   'cva6':[('newest',''),('put_10','s5_f10_cva6'),('put_22','s5b_p22_cva6'),('print4','s5_mon_newest'),('print22','s5b_mon_cva6')]}
exe=lambda k,b: '%s/%s/%s'%(k,b,'tb' if k=='h3' else 'sim')
def build(j):
    k,(b,p)=j
    if b=='newest' and os.path.exists(exe(k,b)): return
    subprocess.run(['bash',HERE+('/build_h3.sh' if k=='h3' else '/build_cva6.sh'),H3 if k=='h3' else C6,b]+([p] if p else []),capture_output=True,text=True)
    print('  %s %s %s'%(k,b,'built' if os.path.exists(exe(k,b)) else 'FAILED'),flush=True)
print('1. Building'); 
with ThreadPoolExecutor(2) as ex: list(ex.map(build,[(k,x) for k in B for x in B[k]]))
ELF={}; top='arch/work_mu/mu/elfs'
for b,_,fs in os.walk(top):
    for f in fs:
        if f.endswith('.elf'): ELF[os.path.relpath(os.path.join(b,f),top)[:-4].replace('/','_')]=[l.split()[0] for l in subprocess.run(['riscv64-unknown-elf-nm',os.path.join(b,f)],capture_output=True,text=True).stdout.splitlines() if l.endswith(' tohost')][0]
P={'h3':sorted(f[:-4] for f in os.listdir('img/work_h3') if f.endswith('.bin')),'cva6':sorted(f[:-4] for f in os.listdir('img/work_mu') if f.endswith('.hex'))}
if not all(P.values()): sys.exit('STOP: 0 test programs, nothing to compare. Run setup.sh and check.py first')
def one(j):
    k,b,n=j; c=[exe(k,b),'--bin','img/work_h3/'+n+'.bin','--cycles','50000000','--cpuret'] if k=='h3' else [exe(k,b),'+prog=img/work_mu/'+n+'.hex','+tohost='+ELF[n],'+max=2000000']
    try: p=subprocess.run(c,capture_output=True,text=True,errors='replace',timeout=600)
    except subprocess.TimeoutExpired: return False,'TIME LIMIT',''
    ok=(p.returncode==0 and 'TEST PASSED' in p.stdout) if k=='h3' else 'RESULT PASSED' in p.stdout; m=re.search(r'Test Info: "(.*?)"',p.stdout); return ok,m[1] if m and not ok else '',p.stdout
R={}; hits={}
print('2. Running')
for k in B:
    for b,_ in B[k]:
        with ThreadPoolExecutor(N) as ex: r=dict(zip(P[k],ex.map(one,[(k,b,n) for n in P[k]])))
        R[k,b]={n:v[0] for n,v in r.items()}; print('  %-5s %-8s %3d programs, %3d passed'%(k,b,len(r),sum(v[0] for v in r.values())),flush=True)
        if b.startswith('print'):
            for w in (['S5R mem','S5R lr','S5R wfi'] if k=='h3' else ['S5MEET'] if b=='print4' else ['S5I']): hits[w]=sum(bool(re.search('^%s$'%w,v[2],re.M)) for v in r.values())
        else: open('results_random/%s_%s.txt'%(k,b),'w').write(''.join('%s\t%s\t%s\n'%(n,'PASSED' if v[0] else 'FAILED',v[1]) for n,v in r.items()))
W={r['mistake']:r for r in csv.DictReader(open(ROOT+'/dataset/official.csv'))}; bad=0
print('\n%-8s %-9s %-12s %-22s %s'%('MISTAKE','programs','newly fail','published','')); SITU={'22':'S5I','27a':'S5R mem','27b':'S5R lr','27c':'S5R wfi'}
for m in ('10','16','22','27a','27b','27c','28a','28b'):
    k='cva6' if m in('10','22') else 'h3'; n=sum(R[k,'newest'][q] and not R[k,'put_'+m][q] for q in P[k]); got=(str(len(P[k])),str(n),'caught' if n else 'missed'); want=tuple(W[m][f] for f in('programs_run','newly_failing','result')); same=got==want; bad+=not same
    print('%-8s %-9s %-12s %-22s %s'%(m,got[0],got[1],' '.join(want[1:]),'same' if same else 'DIFFERENT'))
print('\nOfficial programs that reach the needed situation:'); 
for m,w in {'4':'S5MEET',**SITU}.items(): print('  mistake %-4s %d'%(m,hits[w])); bad+=hits[w]>0
print('%d seconds\n%s'%(time.time()-t0,'ALL MATCH' if not bad else 'SOME DIFFER')); sys.exit(bool(bad))
