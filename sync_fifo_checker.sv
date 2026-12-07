module sync_fifo_sidemodule #(
    parameter DEPTH  = 8,
    parameter DWIDTH = 16
)(
    input                   rstn,
    input                   clk,
    input                   wr_en,
    input                   rd_en,
    input      [DWIDTH-1:0] din,
    input      [DWIDTH-1:0] dout,
    input                   empty,
    input                   full,
    input      [$clog2(DEPTH)-1:0] wptr,
    input      [$clog2(DEPTH)-1:0] rptr,
    input      [DWIDTH-1:0] fifo [DEPTH]
);

    localparam PW = $clog2(DEPTH);

    wire push;
    wire pop;

    assign push = wr_en && !full;
    assign pop  = rd_en && !empty;

    wire symbolic_select;
    wire symbolic_select2;

    logic tracking;
    logic tracking2;

    logic selected1;
    logic selected2;

    logic [DWIDTH-1:0] tracked_data;
    logic [DWIDTH-1:0] tracked_data2;

    logic [$clog2(DEPTH):0] count;
    logic [$clog2(DEPTH):0] position;
    logic [$clog2(DEPTH):0] position2;

    always_ff @(posedge clk) begin

        if (!rstn) begin
            count <= '0;
        end
        else begin

            case ({push, pop})

                2'b10:
                    count <= count + 1'b1;

                2'b01:
                    count <= count - 1'b1;

                default:
                    count <= count;

            endcase
        end
    end

    always_ff @(posedge clk) begin

        if (!rstn) begin

            selected1    <= 1'b0;
            tracking     <= 1'b0;
            tracked_data <= '0;
            position     <= '0;

        end
        else begin

            if (!selected1 && push && symbolic_select) begin

                selected1    <= 1'b1;
                tracking     <= 1'b1;
                tracked_data <= din;

                if (pop)
                    position <= count - 1'b1;
                else
                    position <= count;

            end

            else if (tracking && pop) begin

                if (position != 0) begin

                    position <= position - 1'b1;

                end
                else begin

                    tracking <= 1'b0;

                end

            end

        end

    end

    always_ff @(posedge clk) begin

        if (!rstn) begin

            selected2     <= 1'b0;
            tracking2     <= 1'b0;
            tracked_data2 <= '0;
            position2     <= '0;

        end
        else begin

            if (!selected2 &&
                tracking &&
                push &&
                symbolic_select2) begin

                selected2     <= 1'b1;
                tracking2     <= 1'b1;
                tracked_data2 <= din;

                if (pop)
                    position2 <= count - 1'b1;
                else
                    position2 <= count;

            end

            else if (tracking2 && pop) begin

                if (position2 != 0) begin

                    position2 <= position2 - 1'b1;

                end
                else begin

                    tracking2 <= 1'b0;

                end

            end

        end

    end

    ast_scoreboard_data1: assert property (
        @(posedge clk)
        disable iff (!rstn)

        (tracking &&
         (position == 0) &&
         pop)

        |=>

        (dout == tracked_data)
    );

    ast_scoreboard_data2: assert property (
        @(posedge clk)
        disable iff (!rstn)

        (tracking2 &&
         (position2 == 0) &&
         pop)

        |=>

        (dout == tracked_data2)
    );

    ast_scoreboard_ordering: assert property (
        @(posedge clk)
        disable iff (!rstn)

        (tracking2 &&
         (position2 == 0) &&
         pop)

        |->

        (!tracking)
    );

    ast_full_empty_mutex: assert property (
        @(posedge clk)
        disable iff (!rstn)
        !(full && empty)
    );

    ast_wptr_stable_when_full: assert property (
        @(posedge clk)
        disable iff (!rstn)
        (full && wr_en)
        |=> $stable(wptr)
    );

    ast_rptr_stable_when_empty: assert property (
        @(posedge clk)
        disable iff (!rstn)
        (empty && rd_en)
        |=> $stable(rptr)
    );

    ast_wptr_change_only_on_write: assert property (
        @(posedge clk)
        disable iff (!rstn)
        $changed(wptr)
        |->
        $past(wr_en && !full)
    );

    ast_rptr_change_only_on_read: assert property (
        @(posedge clk)
        disable iff (!rstn)
        $changed(rptr)
        |->
        $past(rd_en && !empty)
    );

    c_reach_full: cover property (
        @(posedge clk)
        disable iff (!rstn)
        full
    );

    c_reach_empty: cover property (
        @(posedge clk)
        disable iff (!rstn)
        empty
    );

    c_full_to_empty: cover property (
        @(posedge clk)
        disable iff (!rstn)
        full ##[1:$] empty
    );

    c_empty_to_full: cover property (
        @(posedge clk)
        disable iff (!rstn)
        empty ##[1:$] full
    );

    // ------------------------------------------------------------
    // Helper signals
    // ------------------------------------------------------------

    logic [PW-1:0] ptr_diff;
    logic [PW-1:0] track_addr;
    logic [PW-1:0] track_addr2;

    assign ptr_diff    = wptr - rptr;          // occupancy from pointers, mod DEPTH
    assign track_addr  = rptr + position;      // address of tracked entry 1
    assign track_addr2 = rptr + position2;     // address of tracked entry 2

    // ------------------------------------------------------------
    // Reset, flags and pointers
    // ------------------------------------------------------------

    ast_reset_values: assert property (
        @(posedge clk)
        !rstn
        |=>
        (empty && !full && (wptr == '0) && (rptr == '0))
    );

    ast_empty_iff_count_zero: assert property (
        @(posedge clk)
        disable iff (!rstn)
        empty == (count == 0)
    );

    ast_full_iff_count_max: assert property (
        @(posedge clk)
        disable iff (!rstn)
        full == (count == DEPTH-1)
    );

    ast_wptr_incr_on_push: assert property (
        @(posedge clk)
        disable iff (!rstn)
        push
        |=>
        (wptr == PW'($past(wptr) + 1'b1))
    );

    ast_rptr_incr_on_pop: assert property (
        @(posedge clk)
        disable iff (!rstn)
        pop
        |=>
        (rptr == PW'($past(rptr) + 1'b1))
    );

    genvar i;
    generate
        for (i = 0; i < DEPTH; i++) begin : gen_mem_stable
            ast_mem_stable_when_full: assert property (
                @(posedge clk)
                disable iff (!rstn)
                (full && wr_en)
                |=>
                $stable(fifo[i])
            );
        end
    endgenerate

    ast_dout_stable_when_empty: assert property (
        @(posedge clk)
        disable iff (!rstn)
        (empty && rd_en)
        |=>
        $stable(dout)
    );

    ast_push_pop_count_stable: assert property (
        @(posedge clk)
        disable iff (!rstn)
        (push && pop)
        |=>
        ((ptr_diff == $past(ptr_diff)) && $stable(full) && $stable(empty))
    );

    // ------------------------------------------------------------
    // Helper invariants
    // ------------------------------------------------------------

    ast_count_matches_ptrs: assert property (
        @(posedge clk)
        disable iff (!rstn)
        count == ptr_diff
    );

    ast_count_in_range: assert property (
        @(posedge clk)
        disable iff (!rstn)
        count <= DEPTH-1
    );

    ast_position_in_range: assert property (
        @(posedge clk)
        disable iff (!rstn)
        tracking
        |->
        (position < count)
    );

    ast_tracker_order: assert property (
        @(posedge clk)
        disable iff (!rstn)
        (tracking && tracking2)
        |->
        (position < position2)
    );

    ast_tracked_entry_in_mem: assert property (
        @(posedge clk)
        disable iff (!rstn)
        tracking
        |->
        (fifo[track_addr] == tracked_data)
    );

    ast_tracked_entry2_in_mem: assert property (
        @(posedge clk)
        disable iff (!rstn)
        tracking2
        |->
        (fifo[track_addr2] == tracked_data2)
    );

    // ------------------------------------------------------------
    // Additional covers
    // ------------------------------------------------------------

    c_wptr_wrap: cover property (
        @(posedge clk)
        disable iff (!rstn)
        push && (wptr == DEPTH-1)
    );

    c_rptr_wrap: cover property (
        @(posedge clk)
        disable iff (!rstn)
        pop && (rptr == DEPTH-1)
    );

    c_write_when_full: cover property (
        @(posedge clk)
        disable iff (!rstn)
        full && wr_en
    );

    c_read_when_empty: cover property (
        @(posedge clk)
        disable iff (!rstn)
        empty && rd_en
    );

    genvar k;
    generate
        for (k = 1; k <= DEPTH-2; k++) begin : gen_push_pop
            c_push_pop_at_count: cover property (
                @(posedge clk)
                disable iff (!rstn)
                push && pop && (count == k)
            );
        end
    endgenerate

    c_track_deepest: cover property (
        @(posedge clk)
        disable iff (!rstn)
        (tracking && (position == DEPTH-2))
        ##[1:$]
        (tracking && (position == 0) && pop)
    );

    c_track_after_wrap: cover property (
        @(posedge clk)
        disable iff (!rstn)
        (tracking && (track_addr < rptr))
        ##[1:$]
        (tracking && (position == 0) && pop)
    );

    // Vacuity checks for the scoreboard
    c_tracking: cover property (
        @(posedge clk)
        disable iff (!rstn)
        tracking
    );

    c_tracking2: cover property (
        @(posedge clk)
        disable iff (!rstn)
        tracking2
    );

    c_track1_read: cover property (
        @(posedge clk)
        disable iff (!rstn)
        tracking && (position == 0) && pop
    );

    c_track2_read: cover property (
        @(posedge clk)
        disable iff (!rstn)
        tracking2 && (position2 == 0) && pop
    );

endmodule

bind sync_fifo
    sync_fifo_sidemodule #(.DEPTH(DEPTH), .DWIDTH(DWIDTH)) sync_fifo_sidemodule_inst (.*);
