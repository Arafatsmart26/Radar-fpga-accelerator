// -----------------------------------------------------------------------------
// basys3_top.sv
//
// Board top level for the Digilent Basys 3 (XC7A35T-1CPG236C).
//
// Milestone M0 bring-up: proves the pin constraints, reset bridge and build
// flow with a heartbeat LED and switch read-back. The processing chain
// (scene generator -> window -> range FFT -> corner turn -> Doppler FFT ->
// magnitude -> CFAR -> VGA/UART) is added block by block behind this top.
//
// Port names match syn/constraints/basys3.xdc.
// -----------------------------------------------------------------------------

module basys3_top (
    input  logic        clk,        // 100 MHz board oscillator
    input  logic        btnC,       // centre button, used as reset
    input  logic [15:0] sw,
    output logic [15:0] led,

    // Seven-segment display (active-low)
    output logic [6:0]  seg,
    output logic        dp,
    output logic [3:0]  an,

    // VGA (12-bit colour)
    output logic [3:0]  vgaRed,
    output logic [3:0]  vgaGreen,
    output logic [3:0]  vgaBlue,
    output logic        Hsync,
    output logic        Vsync,

    // USB-UART
    input  logic        RsRx,
    output logic        RsTx
);

  localparam int unsigned HeartbeatBit = 26;  // ~1.5 Hz blink at 100 MHz

  logic                  rst_n;
  logic [HeartbeatBit:0] heartbeat_q;
  logic [15:0]           sw_sync;
  logic                  rx_sync;

  reset_sync u_reset_sync (
      .clk_i (clk),
      .arst_i(btnC),
      .rst_no(rst_n)
  );

  // Switches are asynchronous to clk: synchronize every bit.
  for (genvar i = 0; i < 16; i++) begin : g_sw_sync
    sync_2ff u_sync_sw (
        .clk_i (clk),
        .rst_ni(rst_n),
        .d_i   (sw[i]),
        .q_o   (sw_sync[i])
    );
  end

  sync_2ff #(
      .ResetValue(1'b1)  // UART idles high
  ) u_sync_rx (
      .clk_i (clk),
      .rst_ni(rst_n),
      .d_i   (RsRx),
      .q_o   (rx_sync)
  );

  always_ff @(posedge clk) begin
    if (!rst_n) begin
      heartbeat_q <= '0;
    end else begin
      heartbeat_q <= heartbeat_q + 1'b1;
    end
  end

  // LED 15 blinks, LEDs 14..0 mirror the switches.
  assign led = {heartbeat_q[HeartbeatBit], sw_sync[14:0]};

  // Unused outputs are driven to their idle levels.
  assign seg      = '1;
  assign dp       = 1'b1;
  assign an       = '1;
  assign vgaRed   = '0;
  assign vgaGreen = '0;
  assign vgaBlue  = '0;
  assign Hsync    = 1'b1;
  assign Vsync    = 1'b1;
  assign RsTx     = rx_sync;  // UART loopback for bring-up

  // sw[15] is reserved; keep lint quiet until it is used.
  logic unused_sw15;
  assign unused_sw15 = sw_sync[15];

endmodule : basys3_top
