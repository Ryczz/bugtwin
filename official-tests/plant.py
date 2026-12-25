"""Puts one known mistake back into a copy of Hazard3. usage: plant.py <hdl folder> <rule>"""
import sys
E={'P03x':('hazard3_csr.v','\t(PMP_REGIONS   > 0 && addr >= PMPCFG0  && addr <= PMPCFG3  ) ||\n',''),
 'P05':('hazard3_csr.v','(mstatus_mie || !m_mode)','mstatus_mie'),
 'P07':('hazard3_csr.v',"if (!mstatus_mpp) begin\n\t\t\t\t\tmstatus_mprv <= 1'b0;","if (!mstatus_mpp) begin\n\t\t\t\t\tmstatus_mprv <= mstatus_mprv;"),
 'P09':('hazard3_core.v','x_loadstore_pmp_badperm && x_memop_vld && !debug_mode','x_loadstore_pmp_badperm && x_memop_vld'),
 'P15':('hazard3_csr.v','MHARTID: if (CSR_M_MANDATORY) begin\n\t\tdecode_match = match_mro;','MHARTID: if (CSR_M_MANDATORY) begin\n\t\tdecode_match = match_mrw;')}
f,o,n=E[sys.argv[2]]; p=sys.argv[1]+'/'+f; s=open(p).read()
assert s.count(o)==1,'the text to change was found %d times'%s.count(o); open(p,'w').write(s.replace(o,n))
