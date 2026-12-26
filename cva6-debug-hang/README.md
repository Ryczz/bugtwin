# CVA6: a locked memory rule can shut the debugger out

If trusted software locks a memory protection (PMP) entry that covers the debugger's memory, the newest CVA6 can hang when a debugger tries to stop it.

**Credit:** r0r0k reported this publicly first, on 22 December 2026: [CVA6 issue 3959](https://github.com/openhwfoundation/cva6/issues/3959). That report tested two 64-bit set-ups. I found the problem independently, and these tests show it on a **32-bit** one.

    bash scripts/get_designs.sh            # once, from the main folder
    bash cva6-debug-hang/run.sh

| Test | What is locked | Published CVA6 | With the trial change |
|---|---|---|---|
| control_unlocked | nothing: the debug area is read-only, but not locked | PASSED | PASSED |
| control_program_refused | the debug area; an ordinary program must still be refused | PASSED | PASSED |
| locked_debug_data | 128 bytes of the debug area, no access | **FAILED**: the debugger's read is refused | PASSED |
| locked_debug_area | the 4 KiB debug area, no execute | **TIMEOUT**: the halt code never runs and the chip hangs | PASSED |
| locked_noexec_everywhere | the program region with all permissions, then all other memory without execute | **TIMEOUT**: the same | PASSED |

Every test first checks that debugging works before the lock is set.

- **Version:** CVA6 `bc70d82da186048a64b95060fb22f388895a2909` (18 December 2026), with its own `fpga_linux_cv32a6` settings, unedited.
- **Cause:** `pmp_data_if.sv` and `pmp_fetch_check.sv` in `core/pmp/src` refuse an access without looking at debug mode.
- **Trial change:** `trial_change.patch` lets accesses to the debugger's 4 KiB through while the chip is in debug mode, and nothing else. It shows the cause, but it is not a finished repair.

## How serious is it?

It is a debugging problem, not a way in for an attacker. Only machine-mode software, the most trusted kind, can set the lock.

It is also a matter of which edition of the standard applies. Debug specification 1.0 (appendix A.2) says memory protection must not block the debugger's memory in debug mode. Edition 0.13.2, which CVA6's documents cite, does not say so.

## How it was handled

I wrote to the Eclipse Foundation's security address on 24 December 2026, before publishing anything. That address no longer takes reports by email. While preparing to use CVA6's private report form, I found r0r0k's public report, so I sent no second one.

## Limits

Simulation only, one 32-bit set-up, and a simple stand-in for the debug hardware. No real debugger or board was used.
