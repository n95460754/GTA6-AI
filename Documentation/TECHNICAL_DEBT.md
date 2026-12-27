# Technical debt
| Item | Where | Why it matters | Plan |
|---|---|---|---|
| Large scripts | `city.gd`, `world.gd`, `missions.gd`, `hud.gd` (550 to 690 lines) | harder to change safely | split shops and pause pages out of `hud.gd`, objective types out of `missions.gd`, when they next grow |
| Mission types in one `match` | `missions.gd` | every new type touches the same function | one small class per type |
| Pedestrian avoidance compares everyone with everyone | `peds.gd` `_step` | cost grows with the square of the crowd | fine at 40 people; use a grid before going past 100 |
| Dents copy the body mesh | `vehicle.gd` `dent` | memory per damaged car | acceptable while few cars are damaged |
| Tests in one file | `tests/run_tests.gd` | long | split by group |
| Procedural animation | `make_characters.py` | stiff movement, no faces | motion capture with a free licence |
| No GPU in the test machine | GitHub and the development container | rendering faults on High to Ultra can go unseen | a person has to play on real hardware |
