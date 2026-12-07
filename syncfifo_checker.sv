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
    input                   full
);

    wire push;
    wire pop;

    assign push = wr_en && !full;
    assign pop  = rd_en && !empty;

    wire wptr;
    wire rptr;

    assign wptr = sync_fifo.wptr;
    assign rptr = sync_fifo.rptr;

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

endmodule

bind sync_fifo
    sync_fifo_sidemodule sync_fifo_sidemodule_inst (.*);
