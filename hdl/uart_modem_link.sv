// SPDX-License-Identifier: Apache-2.0
module uart_modem_status #(
    parameter bit SYNC_INPUTS=0
) (
    input  logic clk,rst_n,
    input  logic cts_n,dsr_n,ri_n,dcd_n,
    input  logic status_read,irq_enable,
    output wire [7:0] status,
    output logic [7:0] read_status,
    output logic read_valid,
    output wire irq,
    output wire sampled_cts_n
);
  timeunit 1ns; timeprecision 1ps;
  wire [3:0] inputs_n={dcd_n,ri_n,dsr_n,cts_n};
  wire [3:0] observed_n;
  logic [3:0] previous_n,known_before,delta;
  bit [3:0] changes,known_now;

  if(SYNC_INPUTS) begin : gen_sync
    logic [3:0] first_n,second_n;
    always_ff @(posedge clk or negedge rst_n) begin
      if(rst_n!==1'b1) begin first_n<='x; second_n<='x; end
      else begin first_n<=inputs_n; second_n<=first_n; end
    end
    assign observed_n=second_n;
  end else begin : gen_direct
    assign observed_n=inputs_n;
  end

  always_comb begin
    for(int i=0;i<4;i++) begin
      known_now[i]=!$isunknown(observed_n[i]);
      changes[i]=known_before[i] && known_now[i] &&
                 ((i==2) ? (previous_n[i]===1'b0 && observed_n[i]===1'b1)
                          : (previous_n[i]!==observed_n[i]));
    end
  end

  assign sampled_cts_n=observed_n[0];
  assign status={~observed_n,delta};
  assign irq=rst_n===1'b1 && irq_enable===1'b1 && (|delta);
  always_ff @(posedge clk or negedge rst_n) begin
    read_valid<=0;
    if(rst_n!==1'b1) begin
      previous_n<='x;
      known_before<=0;
      delta<=0;
      read_status<=0;
    end else begin
      known_before<=known_now;
      previous_n<=observed_n;
      delta<=(status_read===1'b1 ? 4'b0 : delta) | changes;
      if(status_read===1'b1) begin
        read_valid<=1;
        read_status<=status;
      end
    end
  end
endmodule

module uart_modem_link #(
    parameter bit SYNC_INPUTS=0
) (
    input  logic clk,rst_n,loopback,
    input  logic uart_tx,uart_rts_n,
    output wire uart_rx,uart_cts_n,
    input  logic external_rx,external_cts_n,external_dsr_n,external_ri_n,external_dcd_n,
    output wire external_tx,external_rts_n,external_dtr_n,external_out1_n,external_out2_n,
    input  logic dtr,out1,out2,
    input  logic status_read,irq_enable,
    output wire [7:0] status,read_status,
    output wire read_valid,irq
);
  timeunit 1ns; timeprecision 1ps;
  wire drive_connector=rst_n===1'b1 && loopback===1'b0;
  wire use_loopback=rst_n===1'b1 && loopback===1'b1;
  wire select_cts_n=use_loopback ? uart_rts_n : external_cts_n;
  wire select_dsr_n=use_loopback ? !dtr : external_dsr_n;
  wire select_ri_n=use_loopback ? !out1 : external_ri_n;
  wire select_dcd_n=use_loopback ? !out2 : external_dcd_n;

  assign uart_rx=use_loopback ? uart_tx : drive_connector ? external_rx : 1'b1;
  assign external_tx=drive_connector ? uart_tx : 1'b1;
  assign external_rts_n=drive_connector ? uart_rts_n : 1'b1;
  assign external_dtr_n=drive_connector ? !dtr : 1'b1;
  assign external_out1_n=drive_connector ? !out1 : 1'b1;
  assign external_out2_n=drive_connector ? !out2 : 1'b1;

  uart_modem_status #(.SYNC_INPUTS(SYNC_INPUTS)) observer (
    .clk(clk), .rst_n(rst_n),
    .cts_n(select_cts_n), .dsr_n(select_dsr_n), .ri_n(select_ri_n), .dcd_n(select_dcd_n),
    .status_read(status_read), .irq_enable(irq_enable),
    .status(status), .read_status(read_status), .read_valid(read_valid), .irq(irq),
    .sampled_cts_n(uart_cts_n)
  );
endmodule
