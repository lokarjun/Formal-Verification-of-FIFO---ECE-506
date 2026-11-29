# Formal Verification of a Synchronous FIFO

ECE 506 course project, Portland State University.

Formal verification of a parameterized synchronous FIFO (DEPTH = 8, DWIDTH = 16) using SystemVerilog Assertions and Cadence JasperGold. The checker is attached to the RTL with `bind`, so the design is not modified.

What is checked:

- Reset values, full/empty flags, pointer updates, overflow and underflow
- Data integrity using a formal scoreboard (symbolic tracking of one entry)
- FIFO ordering using a second tracker
- Helper invariants (occupancy model, tracker position, tracked entry in memory) to get full proofs
- Cover properties and formal coverage (reachability, COI, proof core)
- Bug injection to confirm the assertions catch real RTL bugs

## Files

```
rtl/sync_fifo.sv            FIFO RTL
formal/sync_fifo_checker.sv Checker module and bind (assertions, covers, scoreboard)
scripts/run.tcl             JasperGold script
docs/                       Proposal and final report
```

## Running

```
cd scripts
jg run.tcl
```

The script analyzes the RTL and checker, sets `clk` as the clock and `!rstn` as the reset, and runs `prove -all`.

## Notes

- The FIFO keeps one slot empty to tell full from empty, so it holds DEPTH - 1 entries.
- Memory and `dout` are not reset. Data checks only look at `dout` after a valid read.

## Results

Proof status for each property is tracked in the behavior table in `docs/`. Updated weekly.

## Author

Lokarjun Ramesh
