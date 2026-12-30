// SPDX-License-Identifier: Apache-2.0
package uart_responder_pkg;
  timeunit 1ns; timeprecision 1ps;
  class packet;
    bit [63:0] address;
    bit [31:0] id,meta,code;
    bit write;
    int unsigned delay_cycles,count;
    logic [31:0] data[$],mask[$],side[$];
    function logic [31:0] word(int unsigned i);
      return i<data.size()?data[i]:0;
    endfunction
    function logic [31:0] strobe(int unsigned i);
      return i<mask.size()?mask[i]:'1;
    endfunction
    function logic [31:0] aux(int unsigned i);
      return i<side.size()?side[i]:0;
    endfunction
  endclass
endpackage

interface uart_responder_if  (
  input logic clk,rst_n,
  input logic tx,cts_n,output logic rx,rts_n
);
  timeunit 1ns; timeprecision 1ps;
  import uart_responder_pkg::*;
  mailbox #(packet) requests=new();
  mailbox #(packet) replies=new();
  bit blocking_reply=0;
  bit running=0;
  int unsigned reset_epoch=0;
  task automatic next_reply(output packet p);
    if(blocking_reply) replies.get(p);
    else if(!replies.try_get(p)) p=new();
  endtask

  int unsigned rx_limit=16;
  bit flow_control,autobaud;
  int unsigned bits_per_word=8, parity=0, stops=1;
  realtime period_ns=8680.55556;
  function automatic logic parity_bit(input logic [31:0] x);
    bit p;
    p=0;
    for(int j=0;j<bits_per_word;j++) p^=x[j];
    return parity==1?p:parity==2?!p:parity==3;
  endfunction

  task automatic idle();
    rx=1; rts_n=1;
  endtask

  task automatic respond();
    fork
      forever begin
        packet q; logic [31:0] v;
        rts_n=0;
        if(autobaud) begin
          realtime t;
          @(negedge tx); t=$realtime; @(posedge tx);
          period_ns=$realtime-t; #(period_ns*8.5); autobaud=0;
        end
        @(negedge tx); #(period_ns/2);
        if(tx!==0) continue;
        q=new(); v=0;
        for(int i=0;i<bits_per_word;i++) begin #(period_ns); v[i]=tx; end
        if(parity) begin #(period_ns); q.code[0]=tx!==parity_bit(v); end
        repeat(stops) begin #(period_ns); if(tx!==1) q.code[1]=1; end
        q.data.push_back(v); requests.put(q);
        if(flow_control && rx_limit && requests.num()>=rx_limit) begin
          rts_n=1; do @(posedge clk); while(requests.num()>=rx_limit);
        end
      end
      forever begin
        packet r;
        replies.get(r); repeat(r.delay_cycles) @(posedge clk);
        foreach(r.data[i]) begin
          if(flow_control) wait(cts_n===0);
          rx=0; #(period_ns);
          for(int j=0;j<bits_per_word;j++) begin rx=r.data[i][j]; #(period_ns); end
          if(parity) begin rx=parity_bit(r.data[i]); #(period_ns); end
          rx=1; repeat(stops) #(period_ns);
        end
      end
    join
  endtask

  task automatic serve();
    if(running) $fatal(1,"Responder already active");
    running=1;
    idle();
    forever begin
      wait(rst_n===1);
      fork
        begin forever respond(); end
        wait(rst_n!==1);
      join_any
      disable fork;
      idle();
      reset_epoch++;
    end
  endtask
endinterface
