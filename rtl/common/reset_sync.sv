// -----------------------------------------------------------------------------
// reset_sync.sv
//
// Reset bridge: asynchronous assertion, synchronous de-assertion.
// One instance per clock domain turns a raw reset source (push button, MMCM
// not-locked) into a clean active-low reset for that domain.
// -----------------------------------------------------------------------------

module reset_sync #(
    parameter int unsigned Stages = 3
) (
    input  logic clk_i,
    input  logic arst_i,   // asynchronous, active-high reset request
    output logic rst_no    // synchronized, active-low reset
);

  (* ASYNC_REG = "TRUE" *) logic [Stages-1:0] rst_q;

  always_ff @(posedge clk_i or posedge arst_i) begin
    if (arst_i) begin
      rst_q <= '0;
    end else begin
      rst_q <= {rst_q[Stages-2:0], 1'b1};
    end
  end

  assign rst_no = rst_q[Stages-1];

endmodule : reset_sync
