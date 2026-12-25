# The data

| File | What it holds |
|---|---|
| pairs.csv | One line per comparison: one mistake, checked in one other design. 44 lines |
| runs.csv | One line per single test run behind pairs.csv, 709 lines |
| official.csv | One line for each of the 15 mistakes: did the official RISC-V tests catch it? |
| official_results/ | The answer of every official program behind official.csv |
| extra_fix22_repeated.csv | How often a waiting interrupt was passed over when the trap handler keeps returning to the refused address (200 tries) |
| draw/ | The random draw: draw.py (the rules), candidates.csv (all 195), screening_batch1.csv and screening_batch2.csv (the reason for each of the first 28), versions.csv (the yearly versions) |

Columns of pairs.csv that need a word:

- **selection**: `hand-picked` or `random`. **use_for_rate** says `yes` only for the random ones
- **fix**: rows with the same fix belong together. Fix 27 has three mistakes and fix 28 has two
- **source_before_fix, source_after_fix**: the test on the design where the mistake was fixed first. It must say FIRES, then QUIET
- **target_results**: every version of the other design that was tested, with its result
- **planted_copy**: the same mistake put into the newest version of the other design on purpose. FIRES means the test can see it there
- **label**: for the random fixes this follows from the results by a fixed rule. For the hand-picked pairs it is our judgement, checked against the results

In runs.csv, `CODE 6`, `CODE 7` and `CODE 9` mean that a test's own control failed, so that run says nothing. This happens only in cross-checks and in one repair check, never in a line that decides a label.

`python3 dataset/draw/draw.py again.csv` repeats the draw from the downloaded designs.
