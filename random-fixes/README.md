# The 6 randomly drawn fixes

Batch 1 is fixes 4, 10 and 16. Batch 2 is fixes 22, 27 and 28. Fix 27 repairs three separate mistakes (27a, 27b, 27c) and fix 28 repairs two (28a, 28b), so there are 9 mistakes.

    cd random-fixes && bash run.sh         # after bash scripts/get_designs.sh

How the draw was made is in dataset/draw/. The original changes can be read on GitHub:

| Fix | Change |
|---|---|
| 4 | https://github.com/openhwgroup/cva6/commit/722c67a4148eadf5dec4fea1b3a98ff88c1ec19b |
| 10 | https://github.com/openhwgroup/cva6/commit/6fe7b95910343aa81d67eb07527b7590770464bc |
| 16 | https://github.com/Wren6991/Hazard3/commit/7d370292b00f5bab846a1702ee24cc41179d631e |
| 22 | https://github.com/openhwgroup/cva6/commit/d1b0237f8e28a16d5c761159dea903129ec8c3f7 |
| 27 | https://github.com/Wren6991/Hazard3/commit/0efcf53fe55471f75c3635bf992e468d85b3d7cf |
| 28 | https://github.com/Wren6991/Hazard3/commit/e2b9a3b2f98c1f1016a45563b5242fbf5adcd4a5 |

- builds_batch1.csv, builds_batch2.csv: every chip that is built. Labels: `y2022` = last version of that year, `newest`, `b10`/`a10` = just before/after fix 10, `p10` = newest with that mistake planted, `r10...` and `o27a` = only the suspected lines repaired, `_2p` = Hazard3 with separate instruction and data connectors
- tests/: one program per mistake. `f04_ctl` is the control for `f04_step`. `p22_starve` is an extra: it counts how long an interrupt can be kept waiting
- tb/: the simulated benches. The `_b2` files add a delayed interrupt, a device that counts reads, and answers for exclusive accesses
- patches/: the planted mistakes and the single-line repairs, with the licence notes of the original files

A planted mistake shows that the test can see the mistake in that design. Without it, QUIET would mean little.
