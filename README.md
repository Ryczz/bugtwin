# BugTwin: does a bug fixed in one open processor live on in others?

By Laith Al-Heji

[![check totals](https://github.com/Ryczz/bugtwin/actions/workflows/check.yml/badge.svg)](https://github.com/Ryczz/bugtwin/actions/workflows/check.yml)

When a protection bug is fixed in one open-source processor, do the others have it too? I took public fixes from four RISC-V processor designs (**Ibex, CV32E40P, CVA6 and Hazard3**), turned each one into a small test program, and ran it on simulated versions of the other designs. RISC-V is a free, public standard for processors.

## Main results

| Question | Answer |
|---|---|
| Do today's official RISC-V tests catch these mistakes? | **They miss 9 of 15.** They catch the other 6 |
| Does the same mistake appear in more than one design? | **Yes, in 5 of 17 hand-picked pairs:** 4 independent, and 1 inherited from shared code. A sixth depends on which edition of the standard applies |
| How often does that happen? | **Not known yet.** 6 fixes drawn at random gave no repeats, which is too few to call them rare |
| How long do mistakes last? | Three of the random ones were in every yearly CVA6 version I tested from the end of 2022 to the end of 2025. All three were fixed in 2026 |
| Is anything still unfixed? | The newest CVA6 (18 December 2026) [can hang when a debugger tries to stop it](cva6-debug-hang/README.md). r0r0k [reported it first](https://github.com/openhwfoundation/cva6/issues/3959); I found it independently and show it on a 32-bit set-up |

All numbers, every miss and every limit are in [RESULTS.md](RESULTS.md).

## How it works

1. Take a public fix in one design, and write one small program that checks the rule it repaired.
2. Run it on that design just before and just after the fix. It must say **FIRES** (the chip broke the rule), then **QUIET** (it obeyed). Otherwise the test is not used.
3. Run the same program on the other designs, in several versions. **NOTEST** means a design lacks the feature.
4. For the random fixes, plant the same mistake in the newest version of each other design that has the feature. The test must catch it, or a QUIET there would mean little.
5. Run the official RISC-V tests with and without each mistake, to see whether they notice.

## Repeat every result

You need Linux on an ordinary PC (x86-64), or Ubuntu inside Windows (WSL), with at least 8 GB of memory and 8 GB of free disk space. It was tested on Ubuntu 24.04.

**1. Install the tools.** The first line asks for your password. The second downloads the chip tools (OSS CAD Suite, about 690 MB) into your home folder.

    sudo apt install build-essential git python3 patch curl ccache gcc-riscv64-unknown-elf
    cd ~ && curl -L https://github.com/YosysHQ/oss-cad-suite-build/releases/download/2026-12-22/oss-cad-suite-linux-x64-20261222.tgz | tar xz

**2. Download this repository and run it.** The folder path must not contain spaces. The scripts stop if it does.

    cd ~ && git clone https://github.com/Ryczz/bugtwin.git
    cd ~/bugtwin && bash run_all.sh

This downloads the designs (about 300 MB), builds 166 simulated chips and 5 decoder blocks, runs all tests and compares everything with [dataset/](dataset/README.md). **The last line must say EVERYTHING MATCHES.** It took 19 minutes on a small computer with 2 processor cores.

| To do this | Run this from the main folder |
|---|---|
| Use less memory (under 12 GB): two builds at a time instead of four | `P=2 bash run_all.sh` |
| Repeat one hand-picked pair, after a first full run | `bash hand-picked/run.sh P05` |
| Repeat only the CVA6 debugger hang, after a first full run | `bash cva6-debug-hang/run.sh` |
| Count the published totals, without any chip tools | `python3 scripts/check_totals.py` |

If the chip tools are somewhere else, put `OSSCAD=/their/folder` in front of a command.

**The official RISC-V tests are the one part this leaves out**, because they need another 15 GB. The exact versions and steps are in [official-tests/README.md](official-tests/README.md).

## What is where

| Folder | Contents |
|---|---|
| dataset/ | The tables. Start with pairs.csv and official.csv |
| hand-picked/ | The 17 pairs P01 to P17: tests, test bench, patches |
| random-fixes/ | The 6 randomly drawn fixes: tests, test bench, patches |
| cva6-debug-hang/ | The CVA6 debugger hang: tests, controls, trial change |
| official-tests/ | How to run the official RISC-V tests on the same mistakes |
| scripts/ | Download, tables, totals |
| stubs/ | Small stand-ins for parts of the designs that the tests do not need |

## How I handle findings

- I test only public source code, on local copies on my own computer. Never live systems or other people's devices.
- A finding is a suspected bug until it has been reproduced, with controls that show the test itself works.
- An unfixed problem that is not public yet goes privately to the maintainers first, with time to fix it before anything is published.
- If someone else reported it first, they get the credit.

## Known limits

- Few fixes, few designs, one set of settings per design, and simulation only. The full list is in [RESULTS.md](RESULTS.md#6-limits).
- It does not search for new mistakes. I built a tool for that, it failed its exam, and it is not included.
- QUIET means only that the rule held in this test, not that the design is free of mistakes.
- Some designs need small changes just to build: two unused labels in CVA6's cache part, and stand-ins for clock and memory cells. None of them touches a tested rule. The scripts say where they do this.
- "Newest" means the newest on 22 December 2026.
- Two things were not tested from start to finish: the `apt install` line on a computer without those packages, and building the official test programs with this release's own scripts.
- No second person has checked the work yet.

**AI coding tools were used** to write and check the code, the tests and the texts. Please judge the work by running it.

## Licence

My own code, data and texts are under the [Apache License 2.0](LICENSE). The patches contain a few lines of the four designs, which keep their own licences. [NOTICE](NOTICE) names every project and its licence.
