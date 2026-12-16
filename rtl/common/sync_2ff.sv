// -----------------------------------------------------------------------------
// sync_2ff.sv
//
// Two-flop synchronizer for single-bit, level signals crossing into clk_i.
// Never use it for multi-bit buses: use an async FIFO or a handshake instead.
// Every instance must appear in docs/spec/cdc_table.md.
// -----------------------------------------------------------------------------

module sync_2ff #(
    parameter bit ResetValue = 1'b0
) (
    input  logic clk_i,
    input  logic rst_ni,  // synchronous, active-low, in the destination domain
    input  logic d_i,     // asynchronous input
    output logic q_o
);

  (* ASYNC_REG = "TRUE" *) logic [1:0] sync_q;

  always_ff @(posedge clk_i) begin
    if (!rst_ni) begin
      sync_q <= {2{ResetValue}};
    end else begin
      sync_q <= {sync_q[0], d_i};
    end
  end

  assign q_o = sync_q[1];

endmodule : sync_2ff
