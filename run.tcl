clear -all

# Analyze RTL + formal side module
analyze -sv "/u/rbharadw/Desktop/Formal_scoreboarding/RTL/syncfifo.sv"
analyze -sv "/u/rbharadw/Desktop/Formal_scoreboarding/RTL/syncfifo_sidemodule.sv"

# Elaborate top-level DUT
elaborate -top sync_fifo

# Clock
clock clk

# Active-low reset
reset -expression {!rstn}

# Prove all assertions
prove -all
