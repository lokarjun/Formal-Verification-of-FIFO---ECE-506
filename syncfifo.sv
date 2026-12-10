//Synchronous fifo RTL
//
// Bug injection: compile with +define+BUG1 ... +define+BUG8 to enable one bug.
// With no define, this is the original design.
//   BUG1 - write not gated by full
//   BUG2 - read not gated by empty
//   BUG3 - off-by-one in full flag (wptr + 2 == rptr)
//   BUG4 - wptr does not increment at address 3
//   BUG5 - dout loaded from fifo[rptr + 1]
//   BUG6 - bit 0 of write data stuck at 0
//   BUG7 - dout updated on every rd_en, even when empty
//   BUG8 - rptr not cleared on reset

module sync_fifo #(parameter DEPTH=8, DWIDTH=16)
(
    input                   rstn,
                            clk,
                            wr_en,
                            rd_en,
    input      [DWIDTH-1:0] din,
    output reg [DWIDTH-1:0] dout,
    output                  empty,full
);

    reg [$clog2(DEPTH)-1:0] wptr;
    reg [$clog2(DEPTH)-1:0] rptr;

    reg [DWIDTH-1:0] fifo [DEPTH];

    // Write logic
    always @(posedge clk) begin
        if (!rstn) begin
            wptr <= 1'b0;
        end
`ifdef BUG1
        else if (wr_en) begin
`else
        else if (wr_en && !full) begin
`endif
`ifdef BUG6
            fifo[wptr] <= {din[DWIDTH-1:1], 1'b0};
`else
            fifo[wptr] <= din;
`endif
`ifdef BUG4
            if (wptr != 3)
                wptr <= wptr + 1'b1;
`else
            wptr <= wptr + 1'b1;
`endif
        end
    end

    // Read logic
    always @(posedge clk) begin
        if (!rstn) begin
`ifndef BUG8
            rptr <= 1'b0;
`endif
        end
`ifdef BUG2
        else if (rd_en) begin
`elsif BUG7
        else if (rd_en) begin
`else
        else if (rd_en && !empty) begin
`endif
`ifdef BUG5
            dout <= fifo[rptr + 1'b1];
`else
            dout <= fifo[rptr];
`endif
`ifdef BUG7
            if (!empty)
                rptr <= rptr + 1'b1;
`else
            rptr <= rptr + 1'b1;
`endif
        end
    end

`ifdef BUG3
    assign full  = (wptr + 2'd2) == rptr;
`else
    assign full  = (wptr + 1'b1) == rptr;
`endif
    assign empty = (wptr == rptr);

endmodule
