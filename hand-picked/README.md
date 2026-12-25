# The 17 hand-picked pairs (P01 to P17)

Repeat only this part, or one pair, after `bash scripts/get_designs.sh`:

    cd hand-picked && bash run.sh          # all 93 checks
    cd hand-picked && bash run.sh P05      # one pair only

- checks.csv: every check, with the exact public version and the answer measured on 22 December 2026
- pairs_info.csv: the rule of each pair, where it is written, and our judgement (twin, no twin and so on)
- tests/: one small program per rule. The same program runs on every processor
- tb/: the simulated memory and clock around each processor
- patches/: `plant_*` puts a known mistake into a clean copy, `only_*` adds a single rule, `revert_*` puts old lines back

Mistakes this kit already made once, and what the tests do about it now:

1. A test passed for the wrong reason: a wrong jump to address 0 also looks like "refused". The tests now check where the refusal happened.
2. A test fired for the wrong reason: another bug (swapped permission bits) looked like a twin. The tests now have their own controls.
3. Reset and clock details of the bench gave false results until they were fixed.
