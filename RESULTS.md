# Results

When a mistake is fixed in one open-source RISC-V processor design, is the same mistake also present in others? I looked at four designs: Ibex, CV32E40P, CVA6 and Hazard3. All results come from simulation, on local copies of public code.

**FIRES** means the chip broke the rule. **QUIET** means it obeyed. **NOTEST** means the chip lacks the feature. A **twin** is the same mistake, really present in another design.

`python3 scripts/check_totals.py` counts every total in the first three parts from the files in dataset/.

## 1. The 17 hand-picked pairs

These pairs were chosen by reading project histories and looking for likely matches. **They must not be used to estimate a rate.**

| Result | Count | Pairs |
|---|---|---|
| Clear twin, independent | 4 | P01, P03, P05, P07 |
| Clear twin, inherited from shared code | 1 | P12 |
| Twin, but the rule is only in debug standard 1.0 | 1 | P09 |
| Lookalike, not a bug | 2 | P10, P11 |
| Could not tell | 1 | P13 |
| No twin | 8 | P02, P04, P06, P08, P14, P15, P16, P17 |

| Twin | Rule | Fixed first in | Also found in |
|---|---|---|---|
| P01 | A locked memory region also locks its start address | CVA6, April 2024 | Hazard3, fixed October 2025 |
| P03 | A memory-protection change counts for the very next instruction | Ibex, August 2022 | CVA6, fixed December 2026 |
| P05 | User programs cannot hold off system interrupts | Ibex, October 2022 | Hazard3, fixed May 2024 |
| P07 | Borrowed memory rights end when leaving system mode | Ibex, September 2022 | CVA6, shown on April 2024, obeyed by the newest version |
| P12 | A reserved jump instruction is refused | Ibex, May 2019 | CV32E40P, fixed May 2020 |
| P09 | Memory protection must not lock out the debugger | Ibex, December 2024 | Hazard3, fixed October 2025 |

- **P12** was inherited: Ibex and CV32E40P share their first 415 changes, up to November 2016, and the mistake was already there.
- **P09** is kept apart. Its rule is in debug standard 1.0 and not in edition 0.13.2, which both designs say they follow. Ibex's page about memory protection has named debug standard 1.0 for this one rule since the fix itself (a05d4d82, added on 19 December 2024). Its other pages still cite 0.13.2.
- **P10 and P11**: the newest Ibex and the newest Hazard3 FIRE here. I do not call this a bug, because the rule was added after debug standard 0.13.
  - P10: Ibex says it follows 0.13.2. A developer from lowRISC, the organisation behind Ibex, publicly gave the same reason on 1 September 2026: https://github.com/lowRISC/ibex/issues/2473. The issue is still open.
  - P11: Hazard3's documents follow 0.13.2.
- **P13**: the old CV32E40P broke the same rule, but through a different mistake.
- **P01**: the first repair in Hazard3 locked too much. My test went QUIET, but an official test still failed. Hazard3 corrected it in August 2026.

All 17 tests FIRE on the source design just before its fix and are QUIET just after it. Five mistakes planted in clean copies (C1 to C5) were all caught. That makes 93 checks.

## 2. The 6 randomly drawn fixes

A fixed rule and a fixed random seed put 195 candidate fixes in random order. I read them from the top and wrote down a reason for every one I skipped (dataset/draw/). The first 28 gave 6 usable fixes: 4, 10, 16, 22, 27 and 28. Fixes 27 and 28 each repair several mistakes, so there are **9 separate mistakes**. Each was checked in the 3 other designs, in five versions from the end of 2022 to the newest.

| Result | Comparisons |
|---|---|
| Twin | **0** |
| No twin | 18 |
| Feature missing | 9 |
| All | 27 |

| Mistake | Found in | Ibex | CV32E40P | CVA6 | Hazard3 |
|---|---|---|---|---|---|
| 4: a single-stepped store loses the next store | CVA6 | no twin | no twin | source | no twin |
| 10: bit 0 of an address register moves a protected range | CVA6 | no twin | feature missing | source | no twin |
| 16: read and execute permissions swapped | Hazard3 | no twin | feature missing | no twin | source |
| 22: an interrupt waits behind a refused instruction | CVA6 | no twin | feature missing | source | no twin |
| 27a: a refused load or store still reaches memory | Hazard3 | no twin | feature missing | no twin | source |
| 27b: a refused load-reserved leaves a reservation | Hazard3 | feature missing | feature missing | no twin | source |
| 27c: a refused sleep instruction still sleeps | Hazard3 | no twin | feature missing | no twin | source |
| 28a: ordinary instructions refused as loads | Hazard3 | no twin | feature missing | no twin | source |
| 28b: a refusal reports the wrong address | Hazard3 | no twin | feature missing | no twin | source |

- In every "no twin" design, the same mistake was planted in the newest version, and the test caught it. So the test can see the mistake there.
- **The stopping plan was changed.** The plan was to stop after ten fixes without a twin. It was shortened to two batches before any batch 2 result was seen: if batch 2 gave no new twin, the study would end.
- **Fixes 27 and 28 lived for less than a day**, on 24 and 25 May 2022, while Hazard3's memory protection was still being written. They stay in because the draw rules do not exclude them.
- **Correction, 26 December 2026.** Version 1.0 used CVA6 `c635cf580` of 24 June 2025 as "end of 2025". That was the last change of a quieter branch. Daily work was on another branch, whose last change by 22 December 2025 is `aa4f5a548` of 7 December. All tests were repeated on that version and every FIRES and QUIET stayed the same. It also needs no change to CVA6's address translation or write buffer, which the old choice did.

**What this says about a rate.** I found no twin in 6 random fixes. That is too few to show that twins are rare: if as many as 39% of such fixes had a twin, a run of six without one would still happen about 5% of the time. The 9 mistakes and 27 comparisons are not independent of each other, so they do not make the sample larger.

## 3. Do the official RISC-V tests catch these mistakes?

I used riscv-arch-test of 21 December 2026, version `7d50bc42953882c94ba2dd6e656682c18172e2fc`. Of the 15 mistakes (6 twins and 9 from the random fixes), the official tests **caught 6 and missed 9**.

| | Mistakes |
|---|---|
| Caught | P01, P05, P07, 16, 28a, 28b |
| Missed | P03, P09, P12, 4, 10, 22, 27a, 27b, 27c |

P12 and 4 were answered by reading the official tests, not by running them. The other 13 were run. The original batch 2 table labelled 22, 27a, 27b and 27c "READ, NOT RUN"; I count them as run, because the whole suite was then run with and without each mistake and nothing newly failed (see the notes in dataset/official.csv).

- I only used the tests of December 2026. Whether the official tests of the time would have caught each mistake was not checked.
- The healthy newest Hazard3 passes all 291 official programs. The newest CVA6 passes 146 of 157 in my simple bench, with or without a planted mistake. Four of the 11 others use atomic instructions, which my simple CVA6 memory does not support. The other seven are Interrupts_Sm_trigger_M-00, Interrupts_Sm_trigger_U-00, Interrupts_Sm_wfi_U-00, Sm_mcsr_access-00, Sm_mcsr_cntr-00, Sm_mcsr_walk-01 and Sm_mcsr_walk-10:
  - All seven pass on CVA6 bc70d82da with another of CVA6's own settings, fpga_linux_cv32a6, and the matching official test settings. This was run on a different computer on 22 December 2026 and repeated on 26 December 2026. That run is not part of this release.
  - My set-up uses expected answers adapted from a Hazard3 settings file, which does not fully describe this CVA6 setting. Two failures were traced to that: Sm_mcsr_access-00 (which bits of mcounteren can be written) and Sm_mcsr_cntr-00 (an extra counter that CVA6 has).
  - The exact cause of the other five was not traced. They are not evidence of a chip bug.
- For P01 and P07, the official program fails both before and after the fix, but only the version with the mistake gives the error that belongs to it.

## 4. The automatic search tool failed its exam

I also built a tool that was meant to find twins by itself. It is not in this release. It was tested on 20 hidden questions: 10 copies of a design with a planted mistake and 10 harmless ones. The limits were set beforehand.

| Limit set beforehand | Result | Met? |
|---|---|---|
| At least 8 of 10 planted mistakes proven by a test | 10 of 10 | Yes, but see below |
| At most 1 false alarm | 0 of 10 | Yes, but see below |
| Right place in the top ten for at least 5 of 10 | **1 of 10** | **No** |
| Official tests miss at least 2 of the 6 twins | 3 of 6 missed | Yes |

The first two scores were almost guaranteed. The exam kept only copies that gave the right answer with this kit's tests, and the tool mostly uses the same tests.

Every planted question:

| Question | Rule | Rank of the planted line | Why it was missed |
|---|---|---|---|
| Q02 | P13 | not in the list | The mistake is a deleted line, so there is nothing to find |
| Q03 | P17 | 101 of 10,857 | The condition is too short to stand out. The line below it was 8th |
| Q04 | P14 | **2 of 10,857** | Found |
| Q05 | P15 | 1,158 of 2,168 | Hazard3 writes this rule in a different way from CV32E40P |
| Q07 | P15 | not in the list | The mistake is a case label, which the tool skips |
| Q08 | P01 | 15 of 2,168 | Close, but outside the top ten |
| Q10 | P07 | 16 of 19,753 | Close, but outside the top ten |
| Q14 | P16 | not in the list | The mistake is a deleted line |
| Q16 | P09 | 1,010 of 2,168 | Different names and a different file |
| Q19 | P04 | 501 of 2,168 | Different names. Part of the mistake is a deleted line |

- Counting a place up to three lines away gives 3 of 10, still below 5. Leaving out the three questions with nothing to find gives 1 of 7.
- On five real twins it found two: P05 (1st) and P01 (5th). It missed P03, P07 and P09. P05 was used to build the tool, so it is not a fair example.
- Plain text search for the signal names of the fix did at least as well: 1 of 10 in file order, 3 of 10 when lines with the most matching names came first.

So I dropped the search and kept the tests, the data and the results.

## 5. One public problem in CVA6

CVA6 at version bc70d82da can hang when a debugger tries to stop it, if a locked memory protection entry covers the debugger's memory. I found this independently, but **r0r0k reported it publicly first**, on 22 December 2026: https://github.com/openhwfoundation/cva6/issues/3959. Credit for the report belongs to them.

That report tested two 64-bit set-ups. [cva6-debug-hang/](cva6-debug-hang/README.md) shows the same hang on a 32-bit one, with two controls, and a two-line trial change that makes it go away. It is the same rule as P09, and the P09 test (hand-picked/tests/dbg_pmp.S) FIRES on this version too. It is not counted in any total above.

## 6. Limits

- **Small numbers.** Six random fixes and 17 hand-picked pairs, in four designs. CVA6 supplies 113 of the 195 candidates because it changes most often.
- **Scope by judgement.** Whether a fix was in scope (privilege modes, memory protection, debug access, interrupts, lock and reset bits) was decided by reading. The reasons are in dataset/draw/.
- **Fix 16 was not new to me.** It had caused a false alarm while the hand-picked tests were made.
- **Simulation only**, with one set of settings per design and a simple test bench instead of a full system. No mathematical proof was made. QUIET means the rule held in this test, not that the design has no other mistake.
- **A few versions only.** Hand-picked targets were checked in one to four versions, random ones in five. Something could be broken in between.
- **Different settings.** Hazard3 of May 2022 uses a 4-byte protection grain, the others 8 bytes in the random part.
- **27b shows only with one of two wirings** of Hazard3: separate instruction and data connectors.
- **Two mistakes hide each other.** In the Hazard3 version just before fix 28, repairing only 28b makes that test stop FIRING, but it ends with "could not tell" (CODE 6) and not QUIET, because 28a blocks one of its four roads.
- **Some planted mistakes are equivalents.** Where a design has no matching line, a mistake with the same effect was written.
- **No second person has checked the work.** AI coding tools were used for the code and the reading.
