// -----------------------------------------------------------------------------
// axis_skid_buffer_props.svh
//
// Formal properties for rtl/common/axis_skid_buffer.sv, run with SymbiYosys.
// Included into the RTL only when FORMAL is defined (yosys `read -formal`),
// because the open-source Yosys front end has no `bind` or hierarchical
// references. Simulation and synthesis never see this file.
//
// A shadow FIFO records every accepted input beat. The proof shows that:
//   1. No beat is lost, duplicated or reordered (output == shadow head).
//   2. The buffer never holds more than two beats.
//   3. m_valid is high exactly when a beat is stored (no bubbles).
//   4. s_ready is high whenever there is room (full throughput).
//   5. The output obeys AXI4-Stream: valid/data hold until accepted.
// The input side is constrained to obey the same AXI4-Stream rule.
// -----------------------------------------------------------------------------

  // ---------------------------------------------------------------------------
  // Reset at the start of every trace
  // ---------------------------------------------------------------------------
  logic f_past_valid = 1'b0;  // initial value is legal in formal only
  always_ff @(posedge clk_i) f_past_valid <= 1'b1;

  always_comb begin
    if (!f_past_valid) assume (!rst_ni);
  end

  // ---------------------------------------------------------------------------
  // Shadow FIFO (reference model)
  // ---------------------------------------------------------------------------
  logic [DataWidth-1:0] f_shadow[4];
  logic [1:0]           f_wr_ptr;
  logic [1:0]           f_rd_ptr;
  logic [2:0]           f_count;

  wire f_s_fire = s_valid_i && s_ready_o;
  wire f_m_fire = m_valid_o && m_ready_i;

  always_ff @(posedge clk_i) begin
    if (!rst_ni) begin
      f_wr_ptr <= '0;
      f_rd_ptr <= '0;
      f_count  <= '0;
    end else begin
      if (f_s_fire) begin
        f_shadow[f_wr_ptr] <= s_data_i;
        f_wr_ptr             <= f_wr_ptr + 1'b1;
      end
      if (f_m_fire) f_rd_ptr <= f_rd_ptr + 1'b1;
      f_count <= f_count + {2'b0, f_s_fire} - {2'b0, f_m_fire};
    end
  end

  // ---------------------------------------------------------------------------
  // Assumptions on the upstream master (AXI4-Stream source rules)
  // ---------------------------------------------------------------------------
  always_ff @(posedge clk_i) begin
    if (f_past_valid && rst_ni && $past(rst_ni) && $past(s_valid_i && !s_ready_o)) begin
      assume (s_valid_i);
      assume (s_data_i == $past(s_data_i));
    end
  end

  // ---------------------------------------------------------------------------
  // Assertions
  // ---------------------------------------------------------------------------
  always_comb begin
    if (f_past_valid && rst_ni) begin
      assert (f_count <= 3'd2);
      assert (m_valid_o == (f_count != 3'd0));
      assert (s_ready_o == (f_count < 3'd2));
      if (m_valid_o) assert (m_data_o == f_shadow[f_rd_ptr]);
      // Inductive invariants: pointer bookkeeping and the parked beat.
      assert (f_wr_ptr == f_rd_ptr + f_count[1:0]);
      if (f_count == 3'd2) assert (skid_data_q == f_shadow[f_rd_ptr+2'd1]);
    end
  end

  always_ff @(posedge clk_i) begin
    if (f_past_valid && rst_ni && $past(rst_ni) && $past(m_valid_o && !m_ready_i)) begin
      assert (m_valid_o);
      assert (m_data_o == $past(m_data_o));
    end
  end

  // ---------------------------------------------------------------------------
  // Cover: reach the full state, and stream back-to-back at full rate
  // ---------------------------------------------------------------------------
  always_ff @(posedge clk_i) begin
    if (f_past_valid && rst_ni) begin
      cover (f_count == 3'd2);
      cover ($past(f_s_fire) && $past(f_m_fire) && f_s_fire && f_m_fire);
    end
  end
