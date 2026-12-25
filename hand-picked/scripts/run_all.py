#!/usr/bin/env python3
"""Builds every chip version in checks.csv, runs the test, compares with what was measured before.
Writes results.csv. FIRES = the chip broke the rule. QUIET = the chip kept the rule."""
import csv, subprocess, os, re, shutil, sys, time
from concurrent.futures import ThreadPoolExecutor
KIT=os.environ['KIT']; os.chdir(KIT); rows=list(csv.DictReader(open('checks.csv')))
only=set(sys.argv[1:]); rows=[r for r in rows if not only or r['id'] in only]
out=[]; t0=time.time(); P=int(os.environ.get('P') or min(4,os.cpu_count() or 2))
if os.path.exists('results.csv'): os.remove('results.csv')      # old answers must not be mistaken for new ones
key=lambda r: (r['core'],r['version'],r['patch'])
jobs={}      # every different chip is built once, P at a time
for r in rows: jobs.setdefault(key(r),(r,'v%02d'%len(jobs)))
def build(j):
    r,lab=j
    if r['core'].startswith('decoder:'): return subprocess.run(['bash','scripts/decoder_block.sh',r['core'].split(':')[1],r['version']],capture_output=True,text=True).stdout
    d='build/%s_%s'%(r['core'],lab); a=['bash','scripts/'+('build_cva6.sh' if r['core']=='cva6' else 'build_core.sh')]+([] if r['core']=='cva6' else [r['core']])+[r['version'],lab]+([r['patch']] if r['patch'] else [])
    subprocess.run(a,capture_output=True,text=True)
    if os.path.exists(d+'/sim') and not os.environ.get('KEEP'): shutil.rmtree(d+'/obj',ignore_errors=True); shutil.rmtree(d+'/src',ignore_errors=True)      # saves disk space
    return d
print('building %d chips, %d at a time'%(len(jobs),P),flush=True)
with ThreadPoolExecutor(P) as ex: built=dict(zip(jobs,ex.map(build,jobs.values())))
for r in rows:
    if r['core'].startswith('decoder:'):
        txt=built[key(r)]
    else:
        d=built[key(r)]
        txt=subprocess.run([d+'/sim','+prog=build/%s.hex'%r['test']],capture_output=True,text=True).stdout if os.path.exists(d+'/sim') else 'RESULT BUILDFAIL'
    m=re.search(r'QUIET|FIRES|NOTEST|TIMEOUT|BUILDFAIL|CODE \d+',txt); got=m.group(0) if m else 'NONE'
    log=' '.join(re.findall(r'LOG ([0-9a-f]+)',txt)); ok='same' if got==r['expected'] else 'DIFFERENT'
    out.append(dict(r,got=got,log=log,compare=ok)); print('%-5s %-34s %-10s %-11s %-13s got %-8s expected %-8s %s'%(r['id'],r['role'],r['core'],r['version'],r['test'],got,r['expected'],ok),flush=True)
w=csv.DictWriter(open('results.csv','w',newline=''),fieldnames=list(out[0])); w.writeheader(); w.writerows(out)
bad=sum(o['compare']!='same' for o in out); print('\n%d checks, %d the same as before, %d different, %d seconds'%(len(out),len(out)-bad,bad,time.time()-t0)); print('ALL MATCH' if not bad else 'SOME DIFFER - do not continue until explained'); sys.exit(bool(bad))
