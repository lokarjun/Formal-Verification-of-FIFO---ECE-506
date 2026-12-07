clear -all

# Folder with the .sv files, relative to where jg is started
set SRC_DIR .

# Bug injection: set BUG=BUG1 ... BUG8 in the shell before starting jg.
# Leave it unset to run the original design.
set DEFINES ""
if {[info exists ::env(BUG)]} {
    set DEFINES "+define+$::env(BUG)"
    puts "Running with $::env(BUG)"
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

# Prove all assertions
prove -all
