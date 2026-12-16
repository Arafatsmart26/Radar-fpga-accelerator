// -----------------------------------------------------------------------------
// axis_skid_buffer.sv
//
// Two-entry AXI4-Stream style register slice (a.k.a. skid buffer).
//
// * Breaks the combinational path on both valid/data (forward) and ready
//   (backward), so ready never sits on a long path between blocks.
// * Sustains 1 transfer per clock when the sink never stalls.
// * Latency: 1 cycle from s_valid to m_valid.
// * Data registers are deliberately not reset (saves routing and reset
//   fan-out); only the valid flags are reset.
//
// Handshake rules follow AXI4-Stream: a transfer happens on a rising clock
// edge where valid && ready. Once valid is asserted it must stay asserted,
// with stable data, until the transfer completes. These rules are proven in
// formal/axis_skid_buffer/.
// -----------------------------------------------------------------------------

module axis_skid_buffer #(
    parameter int unsigned DataWidth = 32
) (
    input  logic                 clk_i,
    input  logic                 rst_ni,     // synchronous, active-low

    // Upstream (slave) interface
    input  logic [DataWidth-1:0] s_data_i,
    input  logic                 s_valid_i,
    output logic                 s_ready_o,

    // Downstream (master) interface
    output logic [DataWidth-1:0] m_data_o,
    output logic                 m_valid_o,
    input  logic                 m_ready_i
);

  logic [DataWidth-1:0] out_data_q;
  logic                 out_valid_q;
  logic [DataWidth-1:0] skid_data_q;
  logic                 skid_valid_q;

  logic out_load;  // output register may accept a new beat this cycle
  logic s_fire;

  // Ready is a pure register output: high whenever the skid slot is empty.
  assign s_ready_o = ~skid_valid_q;
  assign s_fire    = s_valid_i & s_ready_o;
  assign out_load  = ~out_valid_q | m_ready_i;

  // Control path (reset)
  always_ff @(posedge clk_i) begin
    if (!rst_ni) begin
      out_valid_q  <= 1'b0;
      skid_valid_q <= 1'b0;
    end else if (out_load) begin
      // Output slot frees up: drain the skid slot first, else take input.
      out_valid_q  <= skid_valid_q | s_valid_i;
      skid_valid_q <= 1'b0;
    end else if (s_fire) begin
      // Output is stalled and a new beat arrives: park it in the skid slot.
      skid_valid_q <= 1'b1;
    end
  end

  // Data path (no reset)
  always_ff @(posedge clk_i) begin
    if (out_load) begin
      out_data_q <= skid_valid_q ? skid_data_q : s_data_i;
    end
    if (!out_load && s_fire) begin
      skid_data_q <= s_data_i;
    end
  end

  assign m_data_o  = out_data_q;
  assign m_valid_o = out_valid_q;

`ifdef FORMAL
  `include "axis_skid_buffer_props.svh"
`endif

endmodule : axis_skid_buffer
