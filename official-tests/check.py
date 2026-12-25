#!/usr/bin/env python3
"""Runs the official RISC-V tests on versions of Hazard3 and CVA6 with known mistakes and compares with the results of 22 December 2026."""
import os,re,subprocess,sys,time,shutil
from concurrent.futures import ThreadPoolExecutor
OFF=os.environ['OFF']; HERE=os.environ['HERE']; N=min(4,os.cpu_count() or 2); os.chdir(OFF); t0=time.time(); os.makedirs('results',exist_ok=True)
sh=lambda *c,**k: subprocess.run(c,capture_output=True,text=True,errors='replace',**k)
def images(work,kind):
    out={}; root='arch/%s/'%work; cfg=[d for d in os.listdir(root) if os.path.isdir(root+d+'/elfs')][0]; top=root+cfg+'/elfs'; dst='img/'+work; os.makedirs(dst,exist_ok=True)
    for b,_,fs in os.walk(top):
        for f in fs:
            if not f.endswith('.elf'): continue
            n=os.path.relpath(os.path.join(b,f),top)[:-4].replace('/','_'); p='%s/%s.bin'%(dst,n)
            if not os.path.exists(p): sh('riscv64-unknown-elf-objcopy','-O','binary',os.path.join(b,f),p,check=True)
            if kind=='h3': out[n]=(p,None); continue
            h=p[:-4]+'.hex'
            if not os.path.exists(h):
                d=open(p,'rb').read(); d+=b'\0'*(-len(d)%4); open(h,'w').write('\n'.join('%08x'%int.from_bytes(d[i:i+4],'little') for i in range(0,len(d),4)))
            a=[l.split()[0] for l in sh('riscv64-unknown-elf-nm',os.path.join(b,f)).stdout.splitlines() if l.endswith(' tohost')][0]; out[n]=(h,a)
    # an empty list would make "before" and "after" look identical, so never compare one
    if not out: sys.exit('STOP: 0 test programs were built in %s, so there is nothing to compare. This is NOT a match. See %s/%s.log'%(work,OFF,work))
    return out
def one(kind,build,img):
    try:
        if kind=='h3': p=sh('h3/%s/tb'%build,'--bin',img[0],'--cycles','50000000','--cpuret',timeout=300); ok=p.returncode==0 and 'TEST PASSED' in p.stdout
        else: p=sh('cva6/%s/sim'%build,'+prog='+img[0],'+tohost='+img[1],'+max=2000000',timeout=600); ok='RESULT PASSED' in p.stdout
    except subprocess.TimeoutExpired: return False,'TIME LIMIT'
    m=re.search(r'Test Info: "(.*?)"',p.stdout); return ok,(m[1] if m else '') 
def run(kind,build,imgs):
    with ThreadPoolExecutor(N) as ex: r=dict(zip(imgs,ex.map(lambda k: one(kind,build,imgs[k]),imgs)))
    with open('results/%s_%s.txt'%(kind,build),'w') as f:
        for k in sorted(r): f.write('%s\t%s\t%s\n'%(k,'PASSED' if r[k][0] else 'FAILED',r[k][1]))
    bad={k:v[1] for k,v in r.items() if not v[0]}; print('  %-14s %3d passed, %2d failed'%(build,len(r)-len(bad),len(bad))); sys.stdout.flush(); return bad
def build(script,jobs):
    with ThreadPoolExecutor(2) as ex:
        for r in ex.map(lambda j: sh('bash',HERE+'/'+script,*j),jobs): print('  '+r.stdout.strip()); sys.stdout.flush()
rows=[]; add=lambda what,got,want: rows.append((what,got,want))
print('1. Building 12 versions of Hazard3'); build('build_h3.sh',[('ba0c83c','newest'),('8f58779^','P01_before'),('8f58779','P01_after'),('a1d1320^','P09_before'),('a1d1320','P09_after'),('a84742a^','P05_before'),('a84742a','P05_after')]+[('ba0c83c','put_'+r,r) for r in ('P03x','P05','P07','P09','P15')])
print('2. Building 4 versions of CVA6'); build('build_cva6.sh',[('0a160c929','P07_before'),('0a160c929','P07_after','only_cva6_mret'),('bc70d82da','newest'),('bc70d82da','put_P03','p03_revert')])
print('3. Official tests on Hazard3'); I=images('work_h3','h3'); J=images('work_h3n','h3'); L='priv_PMP_PMP_Sm_cfg_L_modify_tor-00'
print('   %d programs'%len(I)); b=run('h3','newest',I); add('Control: newest Hazard3 passes everything','yes' if not b else 'no','yes')
b=run('h3','P01_before',I); a=run('h3','P01_after',I); c='L1_modify_pmpaddr0' in b.get(L,'') and 'L1_modify_pmpaddr0' not in a.get(L,''); add('P01 locked range (real Hazard3)','CAUGHT' if c else 'NOT CAUGHT','CAUGHT')
add('   the first repair was itself incomplete','CAUGHT' if 'L1_modify_pmpcfg0' in a.get(L,'') else 'NOT CAUGHT','CAUGHT')
b=run('h3','P09_before',I); a=run('h3','P09_after',I); add('P09 debug access (real Hazard3)','CAUGHT' if b!=a else 'NOT CAUGHT','NOT CAUGHT')
b=run('h3','P05_before',J); a=run('h3','P05_after',J); add('P05 held-off interrupt (real Hazard3, 2024)','CAUGHT' if set(b)-set(a) else 'NOT CAUGHT','CAUGHT')
for r,w in (('P03x','NOT CAUGHT'),('P05','CAUGHT'),('P07','CAUGHT'),('P09','NOT CAUGHT'),('P15','CAUGHT')): add('%s put back into newest Hazard3'%r,'CAUGHT' if run('h3','put_'+r,I) else 'NOT CAUGHT',w)
print('4. Official tests on CVA6'); S=images('work_s','cva6'); M=images('work_mu','cva6'); X='priv_Sm_Sm_xret-00'
b=run('cva6','P07_before',{X:S[X]}); a=run('cva6','P07_after',{X:S[X]}); add('P07 MPRV after return (real CVA6, 2024)','CAUGHT' if 'cp_mret' in b.get(X,'') and 'cp_mret' not in a.get(X,'') else 'NOT CAUGHT','CAUGHT')
own=(HERE+'/files/own_p03.hex',open(HERE+'/files/own_p03.addr').read().strip()); add('Control: our own P03 test sees the mistake',' then '.join('quiet' if one('cva6',n,own)[0] else 'fires' for n in ('put_P03','newest')),'fires then quiet')
print('   %d programs'%len(M)); b=run('cva6','put_P03',M); a=run('cva6','newest',M); add('P03 next memory read (put back into newest CVA6)','CAUGHT' if b!=a else 'NOT CAUGHT','NOT CAUGHT')
print('\n%-52s %-18s %-18s'%('RESULT','here','22 December')); 
for r in rows: print('%-52s %-18s %-18s %s'%(*r,'same' if r[1]==r[2] else 'DIFFERENT'))
d=sum(r[1]!=r[2] for r in rows); print('\n%d checks, %d different, %d seconds\n%s'%(len(rows),d,time.time()-t0,'ALL MATCH' if not d else 'SOME DIFFER - do not continue until explained')); sys.exit(bool(d))
