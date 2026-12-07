clear -all

# Folder with the .sv files, relative to where jg is started
set SRC_DIR .

# Options (set in the shell, or in the jg console with: set ::env(BUG) BUG5):
#   BUG=BUG1 ... BUG8  run with one injected bug, unset for the original design
#   COV=1              also measure formal coverage
set DEFINES ""
set TAG     "clean"
if {[info exists ::env(BUG)] && $::env(BUG) != ""} {
    set DEFINES "+define+$::env(BUG)"
    set TAG     $::env(BUG)
}
set RUN_COV [expr {[info exists ::env(COV)] && $::env(COV) == 1}]
puts "Run: $TAG   coverage: $RUN_COV"

# Coverage setup has to come before analyze
if {$RUN_COV} {
    check_cov -init -model {branch statement functional} \
        -enable_prove_based_proof_core
}

# Analyze RTL + formal side module
analyze -sv {*}$DEFINES $SRC_DIR/syncfifo.sv
analyze -sv $SRC_DIR/syncfifo_sidemodule.sv

# Elaborate top-level DUT
elaborate -top sync_fifo

# Clock
clock clk

# Active-low reset
reset -expression {!rstn}

# Symbolic selects for the scoreboard are free inputs
stopat sync_fifo_sidemodule_inst.symbolic_select
stopat sync_fifo_sidemodule_inst.symbolic_select2

# Prove all assertions and covers
prove -all
report

# Formal coverage (reachability, COI, proof core)
if {$RUN_COV} {
    check_cov -measure
    check_cov -report -type all -no_return -report_file coverage_$TAG.html \
        -html -force -exclude { reset waived }
}
