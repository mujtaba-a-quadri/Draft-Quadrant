# Headless tests

```
godot --headless --path . --fixed-fps 60 res://tests/run_tests.tscn
godot --headless --path . --fixed-fps 60 res://tests/run_tests.tscn -- --test=scaling
godot --headless --path . --fixed-fps 60 res://tests/run_tests.tscn -- --test=scaling::test_burn_ticks_ignore_puissance
```

Output is one `ok` / `FAIL` line per check, one `PASS` / `FAIL` line per test,
then `RESULT passed=N failed=M`. The exit code is 0 when everything passed, 1
otherwise. (Godot prints a leaked-instances warning at exit; it does not affect
the result.)

## Writing a test

Add `tests/test_<name>.gd` (`extends RefCounted`, no `class_name`). Every method
named `test_*` runs on its own fresh arena and receives the harness as `t`:

| | |
|---|---|
| `t.arena` | the arena node: `puissance`, `armor`, `relics`, `gold`, `hands`, `units`, `towers`, ... |
| `await t.restart({...})` | rebuild with `relics0`, `relics1`, `bots`, `seed`, `gold` |
| `await t.seconds(s)` / `await t.ticks(n)` | let the fight run (60 ticks per second) |
| `t.spawn(kind, team, col, row)` | put a troop down directly, returns the unit |
| `t.set_hand(team, [kinds])`, `t.play(team, slot, col, row)` | play a card through the real `deploy` path |
| `t.units_of(kind, team)` | live units of a kind |
| `t.check(name, ok, detail)`, `t.equal(...)`, `t.near(name, got, want, eps)` | record a requirement |

Rows run 0 (team 1's back line, top) to 29 (team 0's back line, bottom). The
river is rows 14-15.

A test fails on a failed check, on any script or engine error while it runs, if
it ran no checks, or if it has not finished after 120 s of game time.

The setup is deterministic (bots off, plain match, seeded deck), except that the
commanders are still picked at random in `arena._ready()`. Set `t.arena.ability`
if a test depends on them.
