# BugTwin: does a fixed mistake live on in other processors?

By Laith Al-Heji

When a mistake is fixed in one open-source RISC-V processor design (a free, public chip design), is the same mistake also present in others? This release holds the tests, the data and the results of a small student study of four designs: Ibex, CV32E40P, CVA6 and Hazard3.

**In short:** 17 hand-picked pairs gave 5 clear twins (the same mistake in both designs), plus one whose rule is only in a newer standard. Six randomly drawn fixes, with 9 separate mistakes, gave none. The official RISC-V tests caught 6 of 15 mistakes and missed 9. All results and limits are in [RESULTS.md](RESULTS.md).

## What it does

- Downloads public versions of the four designs and builds a simulated chip from each one.
- Runs small test programs on them, one per rule. **FIRES** means the chip broke the rule, **QUIET** means it obeyed, **NOTEST** means it lacks the feature.
- Compares every answer with the published tables in [dataset/](dataset/README.md).

## What it does not do

- It does not search for new mistakes. We built a tool for that, it failed its exam, and it is not included.
- It does not prove that a design is free of mistakes. QUIET means only that the rule held in this test.
- It does not say how common twins are. Six random fixes are too few, and the hand-picked pairs must not be used for that at all.
- It contains no chip designs and no official test programs. Scripts download them from their own projects.

## How to install

You need Linux on an ordinary PC (x86-64), or Ubuntu inside Windows (WSL), with at least 8 GB of memory and 8 GB of free disk space. It was tested on Ubuntu 24.04 inside Windows.

**1. Install the tools.** The first line asks for your password. The second downloads the chip tools (OSS CAD Suite, about 690 MB) into your home folder.

    sudo apt install build-essential git python3 patch curl ccache gcc-riscv64-unknown-elf
    cd ~ && curl -L https://github.com/YosysHQ/oss-cad-suite-build/releases/download/2026-12-22/oss-cad-suite-linux-x64-20261222.tgz | tar xz

If the chip tools are somewhere else, put `OSSCAD=/their/folder` in front of the commands below.

**2. Go to the folder of this release.** All commands below start from there. The path must not contain spaces. The scripts stop if it does.

## Repeat every result

    bash run_all.sh

This one command downloads the designs (about 300 MB), builds 164 simulated chips and 5 decoder blocks, runs all tests and compares everything with dataset/. **The last line must say EVERYTHING MATCHES.** It took 11 minutes (2 for the download, 9 for the rest) on a PC with 8 processor threads and 12 GB of memory for Linux. Your own tables are then in results/.

- On a computer with less than 12 GB of memory, use `P=2 bash run_all.sh`. It builds two chips at a time instead of four.
- To repeat one hand-picked pair: `bash hand-picked/run.sh P05`
- To count the published totals again without any chip tools: `python3 scripts/check_totals.py`

**The official RISC-V tests are the one part this command leaves out**, because they need another 15 GB. The exact versions and the steps are in [official-tests/README.md](official-tests/README.md).

## What is where

| Folder | Contents |
|---|---|
| dataset/ | The tables. Start with pairs.csv and official.csv |
| hand-picked/ | The 17 pairs P01 to P17: tests, test bench, patches |
| random-fixes/ | The 6 randomly drawn fixes: tests, test bench, patches |
| official-tests/ | How to run the official RISC-V tests on the same mistakes |
| scripts/ | Download, tables, totals |
| stubs/ | Small stand-ins for parts of the designs that the tests do not need |

## Known limits

- Few fixes, few designs, one set of settings per design, and simulation only. The full list is in [RESULTS.md](RESULTS.md#6-limits).
- Some designs need small changes just to build: two unused labels in CVA6's cache part, and stand-ins for clock and memory cells. None of them touches a tested rule. The scripts say where they do this.
- The study compares fixed versions. "Newest" means the newest on 22 December 2026.
- Two things were not tested from start to finish: the `apt install` line on a computer without those packages, and building the official test programs with this release's own scripts.
- No second person has checked the work yet.

**AI coding tools were used** to write and check the code, the tests and the texts. Please judge the work by running it.

## Licence

Our own code, data and texts are under the [Apache License 2.0](LICENSE). The patches contain a few lines of the four designs, which keep their own licences. [NOTICE](NOTICE) names every project and its licence.
