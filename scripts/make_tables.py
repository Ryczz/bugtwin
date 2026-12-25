#!/usr/bin/env python3
"""Turns the raw results into two tables and compares them with the published ones in dataset/.
  results/runs.csv   one line for every single test run
  results/pairs.csv  one line for every comparison (one mistake, checked in one other design)
usage: make_tables.py                      after a run: write results/ and compare with dataset/
       make_tables.py --from H B1 B2 S OUT  read other raw files (used once, to make dataset/ from the original results)"""
import csv,os,re,subprocess,sys
ROOT=os.path.dirname(os.path.dirname(os.path.abspath(__file__))); os.chdir(ROOT); D=os.environ.get('DESIGNS',ROOT+'/designs')
if '--from' in sys.argv: H,B1,B2,S,OUT=sys.argv[2:7]
else: H,B1,B2,S,OUT='hand-picked/results.csv','random-fixes/results_batch1.csv','random-fixes/results_batch2.csv','random-fixes/results_starve.csv','results'
rd=lambda f: list(csv.DictReader(open(f,newline='')))
N={'ibex':'Ibex','cvp':'CV32E40P','cv32e40p':'CV32E40P','cva6':'CVA6','h3':'Hazard3'}; REPO={'ibex':'ibex','cvp':'cv32e40p','cv32e40p':'cv32e40p','cva6':'cva6','h3':'Hazard3'}; DATE={}
def date(c,v):
    if (c,v) not in DATE:
        p=subprocess.run(['git','-C',D+'/'+REPO[c],'show','-s','--format=%cs',v+'^{commit}'],capture_output=True,text=True)
        if p.returncode: sys.exit('STOP: version %s of %s is not in %s. Run scripts/get_designs.sh'%(v,c,D))
        DATE[c,v]=p.stdout.strip()
    return DATE[c,v]
runs=[]; pairs=[]; problems=[]
def run(**k): runs.append({f:k.get(f,'') for f in ('selection','id','source_design','design','version','commit','date','patch','setting','role','test','result','log')})
# ---- the 17 hand-picked pairs and the 5 controls. The label is a judgement and is read from hand-picked/pairs_info.csv; the results must agree with it
raw=rd(H)
for r in raw:
    c=r['core'].split(':')[-1]; run(selection='control' if r['id'][0]=='C' else 'hand-picked',id=r['id'],design=N[c],version=r['role'],commit=r['version'],date=date(c,r['version']),patch=r['patch'],
        setting='instruction decoder block only, all 65,536 inputs' if ':' in r['core'] else '',role=r['role'],test=r['test'],result=r['got'],log=r['log'])
for i in rd('hand-picked/pairs_info.csv'):
    rows=[r for r in raw if r['id']==i['id']]
    if not rows: continue
    src=[r for r in rows if r['role'].startswith('source')]; anc=[r for r in rows if r['role'].startswith('shared')]; tgt=[r for r in rows if r not in src and r not in anc]; new=[r for r in tgt if r['role']=='target current version'][0]
    for x in runs:
        if x['id']==i['id']: x['source_design']=i['source_design']
    show=lambda r: '%s%s (%s) %s'%(r['version'],' + '+r['patch'] if r['patch'] else '',date(r['core'].split(':')[-1],r['version']),r['got'])
    res=[r['got'] for r in tgt]; lab=i['label']
    good=[r['got'] for r in src]==['FIRES','QUIET'] and ('FIRES' in res and new['got']=='QUIET' if lab.startswith('twin') or lab.startswith('could') else new['got']=='FIRES' if lab.startswith('lookalike') else set(res)=={'QUIET'})
    if not good: problems.append('%s: the results no longer fit the label "%s"'%(i['id'],lab)); lab='RESULTS DO NOT FIT: '+lab
    pairs.append(dict(id=i['id'],selection='hand-picked',use_for_rate='no',fix=i['id'],source_design=i['source_design'],source_fix=i['source_fix'],rule=i['rule'],standard=i['standard'],source_before_fix=src[0]['got'],source_after_fix=src[1]['got'],
        target_design=i['target_design'],target_results='; '.join(map(show,tgt)),newest_result=new['got'],planted_copy='',label=lab,note=i['note']))
# ---- the 6 random fixes, 9 separate mistakes, 3 other designs each
PV='Privileged Architecture 1.12 (20211203) '; FIX={'4':'722c67a4148e','10':'6fe7b9591034','16':'7d370292b00f','22':'d1b0237f8e28','27':'0efcf53fe554','28':'e2b9a3b2f98c'}
M=[('4','cva6','f04_step','A single-stepped store and the stores after it must reach memory','Debug Specification 0.13.2, Single Step'),
 ('10','cva6','f10_tor','With a protection grain of 8 bytes, bit 0 of pmpaddr must not move a TOR range',PV+'3.7.1 Address Matching'),
 ('16','h3','f16_rx','In pmpcfg, bit 0 is the read permission and bit 2 the execute permission',PV+'3.7.1'),
 ('22','cva6','f22_irq','An enabled, waiting interrupt must be taken before the next instruction, even if that instruction cannot be fetched',PV+'3.1.9'),
 ('27a','h3','f27a_mem','A load or store that may not be executed must not read or write memory',PV+'3.7.1'),
 ('27b','h3','f27b_lr','A load-reserved that may not be executed must not leave a reservation','Unprivileged ISA 20191213, A extension 2.1, 8.2; '+PV+'3.7.1'),
 ('27c','h3','f27c_wfi','A sleep instruction (wfi) that may not be executed must not put the chip to sleep',PV+'3.7.1 and 3.3.3'),
 ('28a','h3','f28a_nomem','Only an instruction that loads or stores may be refused as a load or store',PV+'3.7.1'),
 ('28b','h3','f28b_mepc','When a fetch is refused, mepc must hold the address of the refused instruction',PV+'3.1.14')]
R1,R2=rd(B1),rd(B2); A={}
for b,R in ((1,R1),(2,R2)):
    for r in R: A[b,r['core'],r['label'],r['test']]=r['result']
YS=['y2022','y2023','y2024','y2025','newest']; T={m[2]:m for m in M}; T['f04_ctl']=T['f04_step']
def when(l):
    two=l.endswith('_2p'); l=l.replace('_2p',''); w={'b':'just before fix '+l[1:],'a':'just after fix '+l[1:]}
    s='newest' if l=='newest' else 'end of '+l[1:] if l[0]=='y' else w[l[0]] if l[0] in w else 'newest + mistake %s planted'%l[1:].lstrip('0') if l[0]=='p' else 'end of %s, only mistake %s repaired'%(l[-4:],l[1:3].lstrip('0')) if l[0]=='r' else 'just before fix %s, only %s repaired'%(l[1:3],l[1:])
    return s.replace('fix 04','fix 4')
def setting(b,c,l):
    g='4-byte grain' if b==2 and c=='h3' and re.match('[bao]2',l) else '8-byte grain'
    return {'ibex':g,'cvp':'default (no memory protection, no user mode)','cva6':g+('; MMU off, write buffer 4' if l.endswith('y2025') else ''),'h3':g+('; separate instruction and data connectors' if l.endswith('_2p') else '; one shared connector')}[c]
for b,R in ((1,R1),(2,R2)):
    for r in R:
        m=T[r['test']]; c,l=r['core'],r['label'].replace('_2p',''); num=re.match(r'\d+',m[0])[0].zfill(2); listed=l[0]=='y' or l=='newest'
        own=listed or (l[0] in 'ba' and l[1:3]==num and c==m[1]) or (l[0] in 'po' and l[1:].lstrip('0')==m[0]) or (l[0]=='r' and l[1:3]==num)
        role='cross-check (mistake of another fix)' if not own else 'result' if listed else {'b':'before','a':'after','p':'planted check','r':'repair check','o':'repair check'}[l[0]]
        if r['test']=='f04_ctl': role='control program'
        if own and b==2 and c=='h3' and r['label'].endswith('_2p')!=(m[0]=='27b'): role+=' (extra: other wiring)'
        run(selection='random',id=m[0],source_design=N[m[1]],design=N[c],version=when(r['label']),commit=r['version'],date=date(c,r['version']),patch=r['patch'],setting=setting(b,c,r['label']),role=role,test=r['test'],result=r['result'],log=r['log'])
for m in M:
    b=1 if m[0] in('4','10','16') else 2; num=re.match(r'\d+',m[0])[0]; g=lambda c,l: A.get((b,c,l+('_2p' if c=='h3' and m[0]=='27b' else ''),m[2]),'')
    for c in ('ibex','cvp','cva6','h3'):
        if c==m[1]: continue
        a=[g(c,y) for y in YS]; pl=g(c,'p'+m[0].zfill(2 if b==1 else 1)); be,af=g(m[1],'b'+num.zfill(2)),g(m[1],'a'+num.zfill(2))
        if (be,af)!=('FIRES','QUIET'): lab='INVALID: the test does not see the fix'
        elif all(x=='NOTEST' for x in a): lab='feature missing'
        elif pl!='FIRES' or any(x not in('FIRES','QUIET','NOTEST') for x in a): lab='could not tell'
        else: lab='twin' if 'FIRES' in a else 'no twin'
        note=[]
        if 'NOTEST' in a and lab=='no twin': note.append('the older versions lack the feature (NOTEST)')
        if num in('27','28'): note.append('this mistake lived for less than a day in Hazard3 (24 and 25 May 2022)')
        pairs.append(dict(id=m[0]+' in '+N[c],selection='random',use_for_rate='yes',fix=num,source_design=N[m[1]],source_fix=FIX[num],rule=m[3],standard=m[4],source_before_fix=be,source_after_fix=af,target_design=N[c],
            target_results='; '.join('%s %s'%(when(y),x) for y,x in zip(YS,a)),newest_result=a[-1],planted_copy=pl,label=lab,note='; '.join(note)))
starve=[dict(design=N[r['core']],version=when(r['label']),commit=r['version'],refusals_before_the_interrupt_was_taken=str(int(r['log'].split()[-1],16)) if r['log'] else '',result=r['result']) for r in sorted(rd(S),key=lambda r: (r['core'],r['label']))]
def save(f,R):
    os.makedirs(OUT,exist_ok=True); w=csv.DictWriter(open(OUT+'/'+f,'w',newline=''),fieldnames=list(R[0]),lineterminator='\n'); w.writeheader(); w.writerows(R)
save('pairs.csv',pairs); save('runs.csv',runs); save('extra_fix22_repeated.csv',starve)
print('%d comparisons (%d hand-picked, %d random), %d single test runs'%(len(pairs),sum(p['selection']=='hand-picked' for p in pairs),sum(p['selection']=='random' for p in pairs),len(runs)))
for p in problems: print('PROBLEM',p)
bad=len(problems)
if '--from' not in sys.argv:
    for f in ('pairs.csv','runs.csv','extra_fix22_repeated.csv'):
        a,b=rd('dataset/'+f),rd('results/'+f); d=[(x,y) for x,y in zip(a,b) if x!=y]; bad+=len(d)+abs(len(a)-len(b))
        for x,y in d[:20]: print('DIFFERENT in %s, %s %s:'%(f,x.get('id',''),x.get('design',x.get('target_design',''))),'; '.join('%s was "%s", now "%s"'%(k,x[k],y.get(k)) for k in x if x[k]!=y.get(k)))
        print('%-26s %3d lines published, %3d lines now, %d different'%(f,len(a),len(b),len(d)))
    print('ALL RESULTS MATCH dataset/' if not bad else 'SOMETHING DIFFERS, see the lines above')
sys.exit(bool(bad))
