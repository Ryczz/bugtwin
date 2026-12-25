# Writes inst.svh (core instance wired by port name, so old and new versions both fit) and files.f
import re,sys,os,glob
STUBS=os.environ['STUBS']
core,src=sys.argv[1],sys.argv[2]
def ports(path,mod):
    t=open(path,errors='replace').read(); t=re.sub(r'//.*','',t); t=re.sub(r'/\*.*?\*/','',t,flags=re.S)
    out=[];lines=[];stack=[]   # tiny ifdef evaluator: only SYNTHESIS is defined
    for l in t.splitlines():
        m=re.match(r'\s*`(ifdef|ifndef|else|endif|elsif)\b\s*(\w*)',l)
        if m:
            k,a=m.groups()
            if k=='ifdef': stack.append(a in('SYNTHESIS',))
            elif k=='ifndef': stack.append(a not in('SYNTHESIS',))
            elif k=='else': stack[-1]=not stack[-1]
            elif k=='endif': stack.pop()
            continue
        if all(stack): lines.append(l)
    t='\n'.join(lines); t=t[re.search(r'\bmodule\s+'+mod+r'\b',t).start():]; hdr=t[:t.index(');')+2]
    # parameters and ports
    pars=set(re.findall(r'parameter\b[^=,\n]*?(\w+)\s*(?:\[[^\]]*\])?\s*=',hdr))
    pt=re.findall(r'\b(input|output)\b([^,;]*?)\b(\w+)\s*(?:\[[^\]]*\]\s*)?(?=,|\)\s*;|\n\s*\)\s*;)',hdr)
    return pars,[(d,n) for d,_,n in pt]
common={'clk_i':'clk','rst_ni':'rst_n','instr_req_o':'ireq','instr_gnt_i':"ireq",'instr_rvalid_i':'irv','instr_addr_o':'iaddr','instr_rdata_i':'ird',
 'data_req_o':'dreq','data_gnt_i':'dreq','data_rvalid_i':'drv','data_we_o':'dwe','data_be_o':'dbe','data_addr_o':'daddr','data_wdata_o':'dwd','data_rdata_i':'drd','debug_req_i':'dbg_req'}
S=src; vend=S+'/vendor/lowrisc_ip'
if core=='ibex':
    top='ibex_top' if os.path.exists(S+'/rtl/ibex_top.sv') else 'ibex_core'
    pars,pt=ports(f'{S}/rtl/{top}.sv',top)
    want={'PMPEnable':"1'b1",'PMPNumRegions':'4','PMPGranularity':'0','DbgTriggerEn':"1'b1",'DmHaltAddr':"32'h10800",'DmExceptionAddr':"32'h10900",'DmBaseAddr':"32'h10000",'DmAddrMask':"32'hFFF"}
    common.update({'boot_addr_i':"32'h0",'irq_software_i':'soft_irq','scan_rst_ni':'rst_n'})
    t=open(f'{S}/rtl/ibex_pkg.sv').read()
    for n in('fetch_enable_i',):
        common[n]='ibex_pkg::IbexMuBiOn' if 'IbexMuBiOn' in t else ("ibex_pkg::FetchEnableOn" if 'FetchEnableOn' in t else "1'b1")
    if 'IbexMuBiOn' in t:
        for n in('cheriot_enable_i','cheriot_enable_shadow_i','cheriot_enable_cmp_i','data_tag_i','mcounteren_writable_i'): common[n]='ibex_pkg::IbexMuBiOff'
    stubs=STUBS
    pk=sorted(set(glob.glob(S+'/rtl/*_pkg.sv')))
    pk=[p for p in pk if 'tracer' not in p]
    prim=[p for p in ['ip/prim/rtl/prim_util_pkg.sv','ip/prim/rtl/prim_mubi_pkg.sv','ip/prim/rtl/prim_secded_pkg.sv','ip/prim_generic/rtl/prim_ram_1p_pkg.sv','ip/prim/rtl/prim_ram_1p_pkg.sv','ip/prim/rtl/prim_cipher_pkg.sv','ip/prim/rtl/prim_count_pkg.sv','ip/prim_generic/rtl/prim_pkg.sv'] if os.path.exists(f'{vend}/{p}')]
    seen=set();pp=[]
    for p in prim:
        b=os.path.basename(p)
        if b not in seen: seen.add(b);pp.append(f'{vend}/{p}')
    pk.sort(key=lambda p:0 if p.endswith('/ibex_pkg.sv') else 1)
    if not any(p.endswith('prim_ram_1p_pkg.sv') for p in pp): pp.append(stubs+'/pk/prim_ram_1p_pkg.sv')
    rf=S+'/rtl/ibex_register_file_ff.sv'
    if os.path.exists(rf) and re.search(r'module\s+ibex_register_file\b',open(rf).read()): pk.append(rf)
    open(S+'/prim_assert.sv','w').write('''`define ASSERT_INIT(a,b)
`define ASSERT(a,b,c=0,d=0)
`define ASSERT_KNOWN(a,b,c=0,d=0)
`define ASSERT_KNOWN_IF(a,b,e,c=0,d=0)
`define ASSERT_NEVER(a,b,c=0,d=0)
`define ASSERT_IF(a,b,e,c=0,d=0)
`define ASSUME(a,b,c=0,d=0)
`define COVER(a,b,c=0,d=0)
''') if not os.path.exists(vend+'/ip/prim/rtl/prim_assert.sv') else None
    inc=[f'+incdir+{S}',f'+incdir+{vend}/ip/prim/rtl',f'+incdir+{vend}/dv/sv/dv_utils',f'+incdir+{S}/rtl']
    lib=[f'-y {S}/rtl',f'-y {vend}/ip/prim/rtl',f'-y {vend}/ip/prim_generic/rtl',f'-y {stubs}','+libext+.sv']
    files=inc+pp+pk+lib
elif core=='cvp':
    top='cv32e40p_top' if os.path.exists(S+'/rtl/cv32e40p_top.sv') else ('cv32e40p_core' if os.path.exists(S+'/rtl/cv32e40p_core.sv') else 'riscv_core')
    pars,pt=ports(f'{S}/rtl/{top}.sv',top); want={'NUM_MHPMCOUNTERS':'1','FPU':'0','DM_HALTADDRESS':"32'h10800",'DM_HaltAddress':"32'h10800"}
    common.update({'boot_addr_i':"32'h80",'mtvec_addr_i':"32'h100",'dm_halt_addr_i':"32'h10800",'dm_exception_addr_i':"32'h10900",'fetch_enable_i':"1'b1",'irq_i':"{28'b0,soft_irq,3'b0}",'irq_software_i':'soft_irq','pulp_clock_en_i':"1'b1",'clock_en_i':"1'b1"})
    pk=[p for p in glob.glob(S+'/rtl/include/*.sv') if 'fpu_pkg' not in p and 'tracer' not in p]
    pk.sort(key=lambda p:0 if 'apu_core' in p else 1)
    pre='cv32e40p' if 'cv32e40p' in top else 'riscv'
    fs=[p for p in sorted(glob.glob(S+'/rtl/*.sv')) if not re.search(r'latch|fp_wrapper|tracer|_pmp_|L0|fpu|clock_gate',p)]
    cg=[STUBS+'/pk/cv32e40p_clock_gate.sv']
    if re.search(r'\[30:0\]\s*boot_addr_i',open(f'{S}/rtl/{top}.sv').read()): common['boot_addr_i']="32'h40"
    fp=[STUBS+'/pk/fpnew_pkg.sv'] if 'fpnew_pkg::' in ''.join(open(q,errors='replace').read() for q in fs) else []
    files=[f'+incdir+{S}/rtl/include',f'+incdir+{S}/bhv',f'+incdir+{S}/bhv/include']+fp+pk+fs+cg
if core=='h3':
    top='hazard3_cpu_2port'
    pars,pt=ports(f'{S}/hdl/{top}.v',top); cfg=open(f'{S}/hdl/hazard3_config.vh').read()
    pars|=set(re.findall(r'parameter\s+(\w+)',cfg))
    want={'RESET_VECTOR':"32'h80",'U_MODE':1,'PMP_REGIONS':4,'PMP_MATCH_TOR':1,'PMP_GRAIN':os.environ.get('S5_GRAIN','1'),'DEBUG_SUPPORT':1,'CSR_COUNTER':1,'BREAKPOINT_TRIGGERS':1,'EXTENSION_ZIFENCEI':1}
    common={'clk':'clk','clk_always_on':'clk','rst_n':'rst_n','pwrup_ack':"1'b1",'d_haddr':'haddr','d_hwrite':'hwrite','d_htrans':'htrans','d_hsize':'hsize','d_hready':"1'b1",'i_hready':"1'b1",'i_haddr':'i_haddr','i_htrans':'i_htrans','i_hrdata':'i_hrdata','d_hexcl':'hexcl','d_hexokay':'hexok','d_hwdata':'hwdata','d_hrdata':'hrdata','fence_rdy':"1'b1",
     'dbg_req_halt':'dbg_req','dbg_req_resume':'halted&&is_dret','dbg_halted':'halted','dbg_running':'running','dbg_instr_data':'di','dbg_instr_data_vld':'halted&&!is_dret','dbg_instr_data_rdy':'irdy','soft_irq':'soft_irq'}
    files=[f'-I{S}/hdl',f'-I{S}/hdl/arith']+sorted(glob.glob(S+'/hdl/*.v')+glob.glob(S+'/hdl/arith/*.v'))
conn=[]
for d,n in pt:
    m=n[6:] if core=='h3' and n.startswith('ahblm_') else n   # Hazard3 before mid-2022 used older bus names
    if m in common: conn.append(f'.{n}({common[m]})')
    elif d=='input': conn.append(f".{n}('0)" if core!='h3' else f'.{n}(0)')
    else: conn.append(f'.{n}()')
pp_=[f'.{k}({v})' for k,v in want.items() if k in pars]
print(f'{top} #({", ".join(pp_)}) dut (\n  '+',\n  '.join(conn)+');')
open('files.f','w').write('\n'.join(files)+'\n')
