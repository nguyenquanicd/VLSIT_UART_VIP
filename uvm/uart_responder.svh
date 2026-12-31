// SPDX-License-Identifier: Apache-2.0
class uart_responder extends uvm_component;
  `uvm_component_utils(uart_responder)
  virtual uart_responder_if vif;
  uvm_analysis_port #(uart_responder_pkg::packet) observed;
  function new(string name,uvm_component parent);
    super.new(name,parent);
    observed=new("observed",this);
  endfunction
  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if(!uvm_config_db #(virtual uart_responder_if)::get(this,"","vif",vif))
      `uvm_fatal("VIF","Missing uart_responder_if")
  endfunction
  function bit queue_format(input uart_chk_pkg::format_t fmt);
    return vif.queue_format(fmt);
  endfunction
  function bit take_rx(output uart_responder_pkg::packet item);
    return vif.take_rx(item);
  endfunction
  task post(uart_responder_pkg::packet response);
    uart_responder_pkg::packet snapshot;
    if(response==null) `uvm_fatal("REPLY","Null policy packet")
    snapshot=new response;
    vif.replies.put(snapshot);
  endtask
  function void post_key(input bit [63:0] k,input uart_responder_pkg::packet response);
    vif.post_key(k,response);
  endfunction
  task run_phase(uvm_phase phase);
    uart_responder_pkg::packet p;
    fork
      vif.serve();
      forever begin
        vif.requests.get(p);
        observed.write(p);
      end
    join
  endtask
endclass
