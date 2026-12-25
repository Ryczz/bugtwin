#!/usr/bin/env python3
"""Counts the totals quoted in README.md and RESULTS.md straight from the tables and the saved official-test results. Needs no chip tools."""
import collections,csv,os,sys
os.chdir(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))); rd=lambda f: list(csv.DictReader(open('dataset/'+f,newline='')))
P,O=rd('pairs.csv'),rd('official.csv'); H=[p for p in P if p['selection']=='hand-picked']; R=[p for p in P if p['selection']=='random']; bad=0
def check(what,got,want):
    global bad; ok=got==want; bad+=not ok; print('%-62s %s%s'%(what,got,'' if ok else '   <-- expected %s'%(want,)))
ids=lambda rows,start: ' '.join(p['id'] for p in rows if p['label'].startswith(start))
check('hand-picked pairs',len(H),17)
check('  independent twins',ids(H,'twin (independent'),'P01 P03 P05 P07')
check('  inherited twin',ids(H,'twin (inherited'),'P12')
check('  twin, rule only in debug standard 1.0',ids(H,'twin (rule only'),'P09')
check('  lookalikes, not a bug',ids(H,'lookalike'),'P10 P11')
check('  could not tell',ids(H,'could not'),'P13')
check('  no twin',ids(H,'no twin'),'P02 P04 P06 P08 P14 P15 P16 P17')
check('random fixes',len({p['fix'] for p in R}),6)
check('  separate mistakes',len({p['id'].split()[0] for p in R}),9)
c=collections.Counter(p['label'] for p in R)
check('  twins',c['twin'],0); check('  comparisons with no twin',c['no twin'],18); check('  comparisons where the feature is missing',c['feature missing'],9); check('  all comparisons',len(R),27)
f=lambda k,v: ' '.join(o['mistake'] for o in O if o[k]==v)
check('mistakes checked against the official tests',len(O),15)
check('  caught',f('result','caught'),'P01 P05 P07 16 28a 28b'); check('  missed',f('result','missed'),'P03 P09 P12 4 10 22 27a 27b 27c'); check('  read, not run',f('run_or_read','read'),'P12 4')
def off(n): return {l.split('\t')[0]:tuple(l.rstrip('\n').split('\t')[1:]) for l in open('dataset/official_results/%s.txt'%n)}
F={'P01':('hand-picked/h3_P01_after','hand-picked/h3_P01_before'),'P03':('hand-picked/cva6_newest','hand-picked/cva6_put_P03'),'P05':('hand-picked/h3_P05_after','hand-picked/h3_P05_before'),'P07':('hand-picked/cva6_P07_after','hand-picked/cva6_P07_before'),'P09':('hand-picked/h3_P09_after','hand-picked/h3_P09_before'),
 '10':('random_batch1/cva6_newest','random_batch1/cva6_s5_put_F10'),'16':('random_batch1/h3_newest','random_batch1/h3_s5_put_F16'),'22':('random_batch2/cva6_newest','random_batch2/cva6_s5b_put_22'),**{m:('random_batch2/h3_newest','random_batch2/h3_s5b_put_'+m) for m in('27a','27b','27c','28a','28b')}}
n=0
for o in O:
    if o['mistake'] not in F: continue
    a,b=map(off,F[o['mistake']]); diff=sum(a[q]!=b[q] for q in a); new=sum(a[q][0]=='PASSED' and b[q][0]=='FAILED' for q in a)
    n+=a.keys()==b.keys() and [str(len(a)),str(new),str(diff)]==[o['programs_run'],o['newly_failing'],o['different_answers']] and (diff>0)==(o['result']=='caught')
check('official results that agree with the saved lists of programs',n,13)
C=rd('draw/candidates.csv'); S=rd('draw/screening_batch1.csv')+rd('draw/screening_batch2.csv')
check('candidates in the random draw',len(C),195); check('  read in order, each with a written reason',len(S),28); check('  taken',' '.join(s['order'] for s in S if s['decision']=='TAKE'),'4 10 16 22 27 28')
check('  the first 28 of the draw are the 28 that were read',[(x['order'],x['change']) for x in C[:28]]==[(x['order'],x['change']) for x in S],True)
print('\nALL TOTALS MATCH' if not bad else '\n%d TOTALS DO NOT MATCH'%bad); sys.exit(bool(bad))
