# Formal Verification of a Synchronous FIFO

ECE 506 course project, Portland State University.

Formal verification of a parameterized synchronous FIFO (DEPTH = 8, DWIDTH = 16) in Cadence JasperGold. The checker is a separate SystemVerilog module attached to the RTL with `bind`, so the design itself is not modified. There are no assumptions on the FIFO inputs.

The checker contains:

- an occupancy model and control assertions (reset, full/empty flags, pointer updates, overflow and underflow)
- a formal scoreboard that tracks a symbolically chosen entry and checks it is read back unchanged
- a second tracker for FIFO ordering
- helper invariants that tie the checker state to the DUT pointers and memory, so the proofs converge
- cover properties for reachability, plus formal coverage (stimuli, COI, proof core)

The RTL also has eight injected bugs, each behind its own `ifdef`, to check that the assertions catch real faults.

## Files

```
syncfifo.sv                 FIFO RTL, with bugs BUG1-BUG8 behind `ifdef (default build is bug-free)
syncfifo_sidemodule.sv      Checker module and the bind statement
run.tcl                     JasperGold script (clean run, bug runs, optional coverage)
Outputs and screesnhots/    Results files for the clean run and each bug run, and tool screenshots
ECE_506_Final_Report_Lokarjun_Ramesh.docx
ECE_506_Project_Proposal_Lokarjun_Ramesh _updated.pdf
```

## Running

Needs Cadence JasperGold (the results here were produced with 2022.12). Run from the top of the repository, where the `.sv` files are:

```
git clone https://github.com/lokarjun/Formal-Verification-of-FIFO---ECE-506.git
cd Formal-Verification-of-FIFO---ECE-506
jg run.tcl
```

That runs the clean design: it analyzes both files, elaborates `sync_fifo`, sets `clk` as the clock and `!rstn` as the reset, frees the two scoreboard select signals with `stopat`, and runs `prove -all`.

`run.tcl` reads two optional environment variables:

| Variable | Effect |
|---|---|
| `BUG=BUG1` ... `BUG8` | Runs with that bug compiled in (`+define+BUGn`). Unset or empty runs the clean design. |
| `COV=1` | Also measures formal coverage and writes `coverage_<run>.html`. |

They can be set in the shell before starting the tool (`BUG=BUG5 jg run.tcl` in bash, `setenv BUG BUG5` in csh), or from the JasperGold console without restarting:

```
set ::env(BUG) BUG5
source run.tcl
```

To repeat all eight bug runs and save a results file for each:

```
foreach b {BUG1 BUG2 BUG3 BUG4 BUG5 BUG6 BUG7 BUG8} {
    set ::env(BUG) $b
    source run.tcl
    report -results -file results_$b.txt -force
}
unset ::env(BUG)
```

## Expected results

Clean run:

- 29 assertions, all proven with an infinite bound
- 20 cover properties, all covered
- 23 of 24 automatic precondition covers reached. The one that is not is the precondition of `ast_reset_values`: JasperGold holds `rstn` inactive after the reset phase, so that check is vacuous in this version. Reset behavior is still caught indirectly (see BUG8 below).

Bug runs (failing assertions out of 29):

| Bug | Fault | Fails | Main failing assertions |
|---|---|---|---|
| BUG1 | write not gated by full | 21 | `ast_wptr_stable_when_full`, all `ast_mem_stable_when_full`, scoreboard |
| BUG2 | read not gated by empty | 14 | `ast_rptr_stable_when_empty`, `ast_dout_stable_when_empty` |
| BUG3 | full flag off by one | 1 | `ast_full_iff_count_max` |
| BUG4 | wptr stuck at address 3 | 13 | `ast_wptr_incr_on_push`, `ast_count_matches_ptrs` |
| BUG5 | dout read from rptr + 1 | 2 | `ast_scoreboard_data1`, `ast_scoreboard_data2` |
| BUG6 | data bit 0 stuck at 0 | 4 | scoreboard, `ast_tracked_entry_in_mem` |
| BUG7 | dout changes on an empty read | 1 | `ast_dout_stable_when_empty` |
| BUG8 | rptr not reset | 12 | `ast_empty_iff_count_zero`, `ast_count_matches_ptrs` |

The full per-property results for every run are in `Outputs and screesnhots/results_*.txt`.

## Notes

- The FIFO keeps one slot empty to tell full from empty, so it holds DEPTH - 1 = 7 entries.
- Memory and `dout` are not reset. Data checks only look at `dout` after a valid read.
- The scoreboard address arithmetic assumes DEPTH is a power of two.

## Author

Lokarjun Ramesh
