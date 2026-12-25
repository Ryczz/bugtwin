# The official RISC-V tests

This part is optional and separate, because it is large: about 1.5 GB of downloads and 15 GB of disk space. It answers one question: do the official tests already catch these mistakes?

## Exact versions

| What | Version |
|---|---|
| Official tests, https://github.com/riscv/riscv-arch-test | `7d50bc42953882c94ba2dd6e656682c18172e2fc`, 21 December 2026 |
| Reference model, https://github.com/riscv/sail-riscv | release 0.17.1 |
| Compiler, xPack GNU RISC-V Embedded GCC | release 15.2.0-1 |
| Hazard3 with its official test bench | `ba0c83c657a21f2e9946cf02cbc6c8d3d9a7dab6`, 29 August 2026 (development branch) |
| CVA6 | `bc70d82da186048a64b95060fb22f388895a2909`, 18 December 2026 |
| Chip tools | OSS CAD Suite 2026-12-22 |

Our own tests use the newest Hazard3 on its main branch, `8af9929` of March 2026. The official bench is only made for `ba0c83c`.

## Steps

1. Do steps 1 and 2 of the main README, and also install the Python helper: `sudo apt install python3-venv curl`
2. From the main folder of this release:

        bash official-tests/run.sh

The script downloads the tests and tools into official-work/, builds the official programs, and then does two things:

- check.py: the twins P01, P03, P05, P07 and P09, on 16 chips. Its table must end with ALL MATCH.
- random_fixes.py: mistakes 10, 16, 22, 27a, 27b, 27c, 28a and 28b, planted in the newest chip. It also counts how often an official program reaches the situation that mistakes 4, 22 and 27a to 27c need. This must be 0.

It is safe to run again after a dropped connection. To put the work somewhere else, set OFF: `OFF=/big/disk/official bash official-tests/run.sh`

P12 and mistake 4 were answered by reading the official tests, so there is nothing to run for them.

## Read the results with care

- **caught** means that a test failed because of the mistake, and no longer failed in that way without it.
- P03 was tested by putting the old lines back into the newest CVA6. On the real older version, 29 programs fail for other reasons and could hide it.
- Our simple CVA6 memory does not support atomic instructions, so those tests fail in every version.
- Hazard3 of 2024 has no TOR address mode, so its tests open memory in the other official mode (NAPOT).
- The program lists behind every number are in dataset/official_results/.
