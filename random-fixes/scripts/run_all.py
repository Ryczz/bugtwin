#!/usr/bin/env python3
"""Builds every chip in builds_batch1.csv and builds_batch2.csv, runs every test on it, and writes results_batch1.csv, results_batch2.csv and results_starve.csv.
FIRES = the chip broke the rule. QUIET = it obeyed. NOTEST = it lacks the feature. CODE n = the test's own control failed, so this run says nothing."""
import csv,os,re,shutil,subprocess,sys,time
from concurrent.futures import ThreadPoolExecutor
KIT=os.environ['KIT']; os.chdir(KIT); P=int(os.environ.get('P') or min(4,os.cpu_count() or 2)); t0=time.time()
T1=['f04_step','f04_ctl','f10_tor','f16_rx']; T2=['f22_irq','f27a_mem','f27b_lr','f27c_wfi','f28a_nomem','f28b_mepc']
B1=list(csv.DictReader(open('builds_batch1.csv'))); B2=list(csv.DictReader(open('builds_batch2.csv')))
def script(b,batch):
    c,l=b['core'],b['label']
    if batch==1: return 'build_cva6_mid.sh' if c=='cva6' else 'build_core.sh'
    if c=='cva6': return 'build_cva6_mid_b2.sh'
    if c=='h3' and l.endswith('_2p'): return 'build_core_2p_b2.sh'
    return 'build_core_old_b2.sh' if c=='h3' and re.match('[bao]2[78]',l) else 'build_core_b2.sh'      # May 2022 versions of Hazard3 use older wire names
def folder(b,batch): return 'build/%s%s_%s'%('b2_' if batch==2 else '',b['core'],b['label'])
def build(j):
    b,batch=j; d=folder(b,batch); s=time.time()
    a=['bash','scripts/'+script(b,batch)]+([] if b['core']=='cva6' else [b['core']])+[b['version'],b['label']]+([b['patch']] if b['patch'] else [])
    subprocess.run(a,capture_output=True,text=True); ok=os.path.exists(d+'/sim')
    if ok and not os.environ.get('KEEP'): shutil.rmtree(d+'/obj',ignore_errors=True); shutil.rmtree(d+'/src',ignore_errors=True)      # saves about 15 GB
    print('  %s batch %d %s_%s %ds'%('built    ' if ok else 'BUILDFAIL',batch,b['core'],b['label'],time.time()-s),flush=True); return ok
START=int([l for l in subprocess.run(['riscv64-unknown-elf-nm','build/f04_step.elf'],capture_output=True,text=True).stdout.splitlines() if l.endswith(' step_start')][0].split()[0],16)
def judge04(x):
    """Only used when the chip hung in the test of fix 4. The bench then printed memory. FIRES only if the control stops (after no-op steps) were all recorded
    in order with cause 'step' and the very next store after the first single-stepped store is the one that is missing."""
    d={int(a,16):int(v,16) for a,v in re.findall(r'DUMP (\w+) (\w+)',x)}; S=0x5e5e5e5e; t=[(d.get(0x9000+8*i),d.get(0x9004+8*i)) for i in range(24)]
    for i in range(20):
        if all(t[i+k][0]==START+4*k and t[i+k][1]>>6&7==4 for k in range(3)):
            if t[i+3][0]==S: return 'FIRES','store lost after stepped store; stops recorded before it %d; stepped store itself %s'%(i+3,'arrived' if d.get(0x8000)==0x11111111 else 'LOST')
            return 'HANG','hung, but the next store arrived'
    return 'HANG','hung before the control stops were recorded'
def one(j):
    b,batch,t=j; s=folder(b,batch)+'/sim'
    if not os.path.exists(s): return dict(b,test=t,result='BUILDFAIL',log='')
    try: x=subprocess.run([s,'+prog=build/%s.hex'%t],capture_output=True,text=True,timeout=300).stdout
    except subprocess.TimeoutExpired: x='RESULT TIMEOUT'
    m=re.search(r'QUIET|FIRES|NOTEST|TIMEOUT|CODE \d+',x); r=m[0] if m else 'NONE'; g=' '.join(re.findall(r'LOG ([0-9a-f]+)',x))
    if t=='f04_step' and r=='TIMEOUT': r,g=judge04(x)
    return dict(b,test=t,result=r,log=g)
def save(f,R):
    w=csv.DictWriter(open(f,'w',newline=''),fieldnames=list(R[0]),lineterminator='\n'); w.writeheader(); w.writerows(R)
for f in ('results_batch1.csv','results_batch2.csv','results_starve.csv'):      # old answers must not be mistaken for new ones
    if os.path.exists(f): os.remove(f)
print('building %d chips, %d at a time'%(len(B1)+len(B2),P),flush=True)
with ThreadPoolExecutor(P) as ex: ok=list(ex.map(build,[(b,1) for b in B1]+[(b,2) for b in B2]))
with ThreadPoolExecutor(P) as ex:
    R1=list(ex.map(one,[(b,1,t) for b in B1 for t in T1])); R2=list(ex.map(one,[(b,2,t) for b in B2 for t in T2]))
    V=[b for b in B2 if b['core']+'_'+b['label'] in ['cva6_'+l for l in ('y2022','y2023','y2024','y2025','b22','a22','newest','r22y2022','r22y2023','r22y2024','r22y2025')]+['ibex_newest','h3_newest']]
    R3=list(ex.map(one,[(b,2,'p22_starve') for b in V]))
for i in range(0,len(R1),4):   # an answer for fix 4 only counts if the same program without stepped stores finished QUIET
    if R1[i]['result'] in('FIRES','QUIET') and R1[i+1]['result']!='QUIET': R1[i]['result']='CONTROL FAILED'
save('results_batch1.csv',R1); save('results_batch2.csv',R2); save('results_starve.csv',R3)
print('%d chips built, %d failed to build, %d test runs, %d seconds'%(sum(ok),len(ok)-sum(ok),len(R1)+len(R2)+len(R3),time.time()-t0)); sys.exit(not all(ok))
