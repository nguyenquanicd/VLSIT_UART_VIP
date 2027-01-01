// SPDX-License-Identifier: Apache-2.0
// Commands execute in the active driver under its reset and timeout policy.
virtual class uart_service_item extends uart_item;
  function new(string name="uart_service_item");
    super.new(name);
    extended_mode=1;
  endfunction
  virtual function bit accepts_auto_flow(); return 0; endfunction
  pure virtual task execute(virtual uart_if bus);
endclass

class uart_service_seq #(type CMD=uart_item) extends uvm_sequence #(uart_item);
  typedef uart_service_seq #(CMD) self_t;
  `uvm_object_param_utils(self_t)
  CMD command;
  function new(string name="uart_service_seq");
    super.new(name);
    command=CMD::type_id::create("command");
  endfunction
  virtual task body();
    if(command==null) `uvm_fatal("SERVICE","Missing command")
    start_item(command);
    finish_item(command);
  endtask
endclass

class uart_duplex_cmd extends uart_service_item;
  `uvm_object_utils(uart_duplex_cmd)
  int unsigned p_tx_ticks; // input
  int unsigned p_tx_bits; // input
  int unsigned p_tx_parity; // input
  int unsigned p_tx_stops; // input
  int unsigned p_break_length; // input
  logic [31:0] p_outgoing[$]; // input
  int unsigned p_rx_ticks; // input
  int unsigned p_rx_bits; // input
  int unsigned p_rx_parity; // input
  int unsigned p_rx_stops; // input
  int unsigned p_rx_count; // input
  logic [31:0] p_incoming[$]; // output
  logic [31:0] p_errors[$]; // output
  int unsigned p_status; // output
  function new(string name="uart_duplex_cmd");
    super.new(name);
  endfunction
  virtual function void do_copy(uvm_object rhs);
    uart_duplex_cmd src;
    if(!$cast(src,rhs) || src==null) `uvm_fatal("COPY","Unexpected service item")
    super.do_copy(rhs);
    p_tx_ticks=src.p_tx_ticks;
    p_tx_bits=src.p_tx_bits;
    p_tx_parity=src.p_tx_parity;
    p_tx_stops=src.p_tx_stops;
    p_break_length=src.p_break_length;
    p_outgoing=src.p_outgoing;
    p_rx_ticks=src.p_rx_ticks;
    p_rx_bits=src.p_rx_bits;
    p_rx_parity=src.p_rx_parity;
    p_rx_stops=src.p_rx_stops;
    p_rx_count=src.p_rx_count;
    p_incoming=src.p_incoming;
    p_errors=src.p_errors;
    p_status=src.p_status;
  endfunction
  virtual function bit do_compare(uvm_object rhs,uvm_comparer comparer);
    uart_duplex_cmd other;
    if(!$cast(other,rhs) || other==null) return 0;
    if(p_tx_ticks!==other.p_tx_ticks) return 0;
    if(p_tx_bits!==other.p_tx_bits) return 0;
    if(p_tx_parity!==other.p_tx_parity) return 0;
    if(p_tx_stops!==other.p_tx_stops) return 0;
    if(p_break_length!==other.p_break_length) return 0;
    if(p_outgoing!==other.p_outgoing) return 0;
    if(p_rx_ticks!==other.p_rx_ticks) return 0;
    if(p_rx_bits!==other.p_rx_bits) return 0;
    if(p_rx_parity!==other.p_rx_parity) return 0;
    if(p_rx_stops!==other.p_rx_stops) return 0;
    if(p_rx_count!==other.p_rx_count) return 0;
    if(p_incoming!==other.p_incoming) return 0;
    if(p_errors!==other.p_errors) return 0;
    if(p_status!==other.p_status) return 0;
    return super.do_compare(rhs,comparer);
  endfunction
  virtual task execute(virtual uart_if bus);
    bus.duplex(p_tx_ticks,
      p_tx_bits,
      p_tx_parity,
      p_tx_stops,
      p_break_length,
      p_outgoing,
      p_rx_ticks,
      p_rx_bits,
      p_rx_parity,
      p_rx_stops,
      p_rx_count,
      p_incoming,
      p_errors,
      p_status);
    status=p_status;
  endtask
endclass
typedef uart_service_seq #(uart_duplex_cmd) uart_duplex_seq;

// Keep a dependent series on one sequencer. Results are independent copies.
class uart_chain_seq extends uvm_sequence #(uart_item);
  `uvm_object_utils(uart_chain_seq)
  uart_item requests[$],results[$];
  bit stop_on_error=1;
  int first_error;
  function new(string name="uart_chain_seq");
    super.new(name);
  endfunction
  virtual function void prepare_step(int unsigned index_in_chain,uart_item q);
  endfunction
  virtual task body();
    uart_item q;
    first_error=-1;
    results.delete();
    foreach(requests[i]) if(requests[i]==null) `uvm_fatal("CHAIN","Null request")
    if(!requests.size()) return;
    lock();
    foreach(requests[i]) begin
      if(!$cast(q,requests[i].clone()) || q==null)
        `uvm_fatal("CHAIN","Clone failed")
      prepare_step(i,q);
      start_item(q);
      finish_item(q);
      results.push_back(q);
      if(q.completion!=uart_item::OK) begin
        if(first_error<0) first_error=i;
        if(stop_on_error || q.aborted) break;
      end
    end
    unlock();
  endtask
endclass

class uart_flow_duplex_cmd extends uart_service_item;
  `uvm_object_utils(uart_flow_duplex_cmd)
  int unsigned p_tx_ticks; // input
  int unsigned p_tx_bits; // input
  int unsigned p_tx_parity; // input
  int unsigned p_tx_stop_halves; // input
  logic [31:0] p_outgoing[$]; // input
  int unsigned p_rx_ticks; // input
  int unsigned p_rx_bits; // input
  int unsigned p_rx_parity; // input
  int unsigned p_rx_stop_halves; // input
  int unsigned p_rx_count; // input
  int unsigned p_cts_budget; // input
  int unsigned p_start_budget; // input
  logic [31:0] p_incoming[$]; // output
  logic [31:0] p_errors[$]; // output
  int unsigned p_sent; // output
  int unsigned p_tx_status; // output
  int unsigned p_rx_status; // output
  bit p_reuse_capture;
  int unsigned p_status; // output
  function new(string name="uart_flow_duplex_cmd");
    super.new(name);
  endfunction
  virtual function void do_copy(uvm_object rhs);
    uart_flow_duplex_cmd src;
    if(!$cast(src,rhs) || src==null) `uvm_fatal("COPY","Unexpected service item")
    super.do_copy(rhs);
    p_tx_ticks=src.p_tx_ticks;
    p_tx_bits=src.p_tx_bits;
    p_tx_parity=src.p_tx_parity;
    p_tx_stop_halves=src.p_tx_stop_halves;
    p_outgoing=src.p_outgoing;
    p_rx_ticks=src.p_rx_ticks;
    p_rx_bits=src.p_rx_bits;
    p_rx_parity=src.p_rx_parity;
    p_rx_stop_halves=src.p_rx_stop_halves;
    p_rx_count=src.p_rx_count;
    p_cts_budget=src.p_cts_budget;
    p_start_budget=src.p_start_budget;
    p_incoming=src.p_incoming;
    p_errors=src.p_errors;
    p_sent=src.p_sent;
    p_tx_status=src.p_tx_status;
    p_rx_status=src.p_rx_status;
    p_reuse_capture=src.p_reuse_capture;
    p_status=src.p_status;
  endfunction
  virtual function bit do_compare(uvm_object rhs,uvm_comparer comparer);
    uart_flow_duplex_cmd other;
    if(!$cast(other,rhs) || other==null) return 0;
    if(p_tx_ticks!==other.p_tx_ticks) return 0;
    if(p_tx_bits!==other.p_tx_bits) return 0;
    if(p_tx_parity!==other.p_tx_parity) return 0;
    if(p_tx_stop_halves!==other.p_tx_stop_halves) return 0;
    if(p_outgoing!==other.p_outgoing) return 0;
    if(p_rx_ticks!==other.p_rx_ticks) return 0;
    if(p_rx_bits!==other.p_rx_bits) return 0;
    if(p_rx_parity!==other.p_rx_parity) return 0;
    if(p_rx_stop_halves!==other.p_rx_stop_halves) return 0;
    if(p_rx_count!==other.p_rx_count) return 0;
    if(p_cts_budget!==other.p_cts_budget) return 0;
    if(p_start_budget!==other.p_start_budget) return 0;
    if(p_incoming!==other.p_incoming) return 0;
    if(p_errors!==other.p_errors) return 0;
    if(p_sent!==other.p_sent) return 0;
    if(p_tx_status!==other.p_tx_status) return 0;
    if(p_rx_status!==other.p_rx_status || p_reuse_capture!==other.p_reuse_capture) return 0;
    if(p_status!==other.p_status) return 0;
    return super.do_compare(rhs,comparer);
  endfunction
  virtual task execute(virtual uart_if bus);
    bus.flow_duplex(p_tx_ticks,
      p_tx_bits,
      p_tx_parity,
      p_tx_stop_halves,
      p_outgoing,
      p_rx_ticks,
      p_rx_bits,
      p_rx_parity,
      p_rx_stop_halves,
      p_rx_count,
      p_cts_budget,
      p_start_budget,
      p_incoming,
      p_errors,
      p_sent,
      p_tx_status,
      p_rx_status,
      p_status,p_reuse_capture);
    status=p_status;
  endtask
endclass
typedef uart_service_seq #(uart_flow_duplex_cmd) uart_flow_duplex_seq;

class uart_xon_duplex_cmd extends uart_service_item;
  `uvm_object_utils(uart_xon_duplex_cmd)
  int unsigned p_tx_ticks; // input
  int unsigned p_tx_bits; // input
  int unsigned p_tx_parity; // input
  int unsigned p_tx_stop_halves; // input
  logic [31:0] p_outgoing[$]; // input
  int unsigned p_rx_ticks; // input
  int unsigned p_rx_bits; // input
  int unsigned p_rx_parity; // input
  int unsigned p_rx_stop_halves; // input
  int unsigned p_rx_count; // input
  int unsigned p_wait_budget; // input
  int unsigned p_tail_ticks; // input
  bit p_hardware_flow; // input
  byte unsigned p_xon=8'h11; // input
  byte unsigned p_xoff=8'h13; // input
  logic [31:0] p_incoming[$]; // output
  logic [31:0] p_errors[$]; // output
  logic [31:0] p_controls[$]; // output
  int unsigned p_sent; // output
  int unsigned p_paused_ticks; // output
  int unsigned p_status; // output
  function new(string name="uart_xon_duplex_cmd");
    super.new(name);
  endfunction
  virtual function void do_copy(uvm_object rhs);
    uart_xon_duplex_cmd src;
    if(!$cast(src,rhs) || src==null) `uvm_fatal("COPY","Unexpected service item")
    super.do_copy(rhs);
    p_tx_ticks=src.p_tx_ticks;
    p_tx_bits=src.p_tx_bits;
    p_tx_parity=src.p_tx_parity;
    p_tx_stop_halves=src.p_tx_stop_halves;
    p_outgoing=src.p_outgoing;
    p_rx_ticks=src.p_rx_ticks;
    p_rx_bits=src.p_rx_bits;
    p_rx_parity=src.p_rx_parity;
    p_rx_stop_halves=src.p_rx_stop_halves;
    p_rx_count=src.p_rx_count;
    p_wait_budget=src.p_wait_budget;
    p_tail_ticks=src.p_tail_ticks;
    p_hardware_flow=src.p_hardware_flow;
    p_xon=src.p_xon;
    p_xoff=src.p_xoff;
    p_incoming=src.p_incoming;
    p_errors=src.p_errors;
    p_controls=src.p_controls;
    p_sent=src.p_sent;
    p_paused_ticks=src.p_paused_ticks;
    p_status=src.p_status;
  endfunction
  virtual function bit do_compare(uvm_object rhs,uvm_comparer comparer);
    uart_xon_duplex_cmd other;
    if(!$cast(other,rhs) || other==null) return 0;
    if(p_tx_ticks!==other.p_tx_ticks) return 0;
    if(p_tx_bits!==other.p_tx_bits) return 0;
    if(p_tx_parity!==other.p_tx_parity) return 0;
    if(p_tx_stop_halves!==other.p_tx_stop_halves) return 0;
    if(p_outgoing!==other.p_outgoing) return 0;
    if(p_rx_ticks!==other.p_rx_ticks) return 0;
    if(p_rx_bits!==other.p_rx_bits) return 0;
    if(p_rx_parity!==other.p_rx_parity) return 0;
    if(p_rx_stop_halves!==other.p_rx_stop_halves) return 0;
    if(p_rx_count!==other.p_rx_count) return 0;
    if(p_wait_budget!==other.p_wait_budget) return 0;
    if(p_tail_ticks!==other.p_tail_ticks) return 0;
    if(p_hardware_flow!==other.p_hardware_flow) return 0;
    if(p_xon!==other.p_xon) return 0;
    if(p_xoff!==other.p_xoff) return 0;
    if(p_incoming!==other.p_incoming) return 0;
    if(p_errors!==other.p_errors) return 0;
    if(p_controls!==other.p_controls) return 0;
    if(p_sent!==other.p_sent) return 0;
    if(p_paused_ticks!==other.p_paused_ticks) return 0;
    if(p_status!==other.p_status) return 0;
    return super.do_compare(rhs,comparer);
  endfunction
  virtual task execute(virtual uart_if bus);
    bus.xon_duplex(p_tx_ticks,
      p_tx_bits,
      p_tx_parity,
      p_tx_stop_halves,
      p_outgoing,
      p_rx_ticks,
      p_rx_bits,
      p_rx_parity,
      p_rx_stop_halves,
      p_rx_count,
      p_wait_budget,
      p_tail_ticks,
      p_hardware_flow,
      p_xon,
      p_xoff,
      p_incoming,
      p_errors,
      p_controls,
      p_sent,
      p_paused_ticks,
      p_status);
    status=p_status;
  endtask
endclass
typedef uart_service_seq #(uart_xon_duplex_cmd) uart_xon_duplex_seq;

class uart_start_xon_capture_cmd extends uart_service_item;
  `uvm_object_utils(uart_start_xon_capture_cmd)
  int unsigned p_rx_ticks; // input
  int unsigned p_rx_bits; // input
  int unsigned p_rx_parity; // input
  int unsigned p_rx_stop_halves; // input
  byte unsigned p_xon=8'h11; // input
  byte unsigned p_xoff=8'h13; // input
  int unsigned p_depth; // input
  int unsigned p_high_mark; // input
  int unsigned p_low_mark; // input
  int unsigned p_status; // output
  uart_chk_pkg::format_t p_formats[$];
  uart_chk_pkg::address_filter_t p_address_filter;
  bit p_detect_idle;
  function new(string name="uart_start_xon_capture_cmd");
    super.new(name);
  endfunction
  virtual function void do_copy(uvm_object rhs);
    uart_start_xon_capture_cmd src;
    if(!$cast(src,rhs) || src==null) `uvm_fatal("COPY","Unexpected service item")
    super.do_copy(rhs);
    p_rx_ticks=src.p_rx_ticks;
    p_rx_bits=src.p_rx_bits;
    p_rx_parity=src.p_rx_parity;
    p_rx_stop_halves=src.p_rx_stop_halves;
    p_xon=src.p_xon;
    p_xoff=src.p_xoff;
    p_depth=src.p_depth;
    p_high_mark=src.p_high_mark;
    p_low_mark=src.p_low_mark;
    p_formats=src.p_formats;
    p_address_filter=src.p_address_filter;
    p_detect_idle=src.p_detect_idle;
    p_status=src.p_status;
  endfunction
  virtual function bit do_compare(uvm_object rhs,uvm_comparer comparer);
    uart_start_xon_capture_cmd other;
    if(!$cast(other,rhs) || other==null) return 0;
    if(p_rx_ticks!==other.p_rx_ticks) return 0;
    if(p_rx_bits!==other.p_rx_bits) return 0;
    if(p_rx_parity!==other.p_rx_parity) return 0;
    if(p_rx_stop_halves!==other.p_rx_stop_halves) return 0;
    if(p_xon!==other.p_xon) return 0;
    if(p_xoff!==other.p_xoff) return 0;
    if(p_depth!==other.p_depth) return 0;
    if(p_high_mark!==other.p_high_mark) return 0;
    if(p_low_mark!==other.p_low_mark) return 0;
    if(p_formats!==other.p_formats || p_address_filter!==other.p_address_filter ||
       p_detect_idle!=other.p_detect_idle) return 0;
    if(p_status!==other.p_status) return 0;
    return super.do_compare(rhs,comparer);
  endfunction
  virtual task execute(virtual uart_if bus);
    bus.start_xon_capture(p_rx_ticks,
      p_rx_bits,
      p_rx_parity,
      p_rx_stop_halves,
      p_xon,
      p_xoff,
      p_depth,
      p_high_mark,
      p_low_mark,
      p_status,p_formats,p_address_filter,p_detect_idle);
    status=p_status;
  endtask
endclass
typedef uart_service_seq #(uart_start_xon_capture_cmd) uart_start_xon_capture_seq;

class uart_read_xon_capture_cmd extends uart_service_item;
  virtual function bit accepts_auto_flow(); return 1; endfunction
  `uvm_object_utils(uart_read_xon_capture_cmd)
  int unsigned p_minimum; // input
  int unsigned p_maximum; // input
  int unsigned p_wait_budget; // input
  logic [31:0] p_values[$]; // output
  logic [31:0] p_flags[$]; // output
  longint unsigned p_stamps[$]; // output
  longint unsigned p_lost; // output
  bit p_paused; // output
  int unsigned p_status; // output
  uart_chk_pkg::format_t p_formats[$];
  function new(string name="uart_read_xon_capture_cmd");
    super.new(name);
  endfunction
  virtual function void do_copy(uvm_object rhs);
    uart_read_xon_capture_cmd src;
    if(!$cast(src,rhs) || src==null) `uvm_fatal("COPY","Unexpected service item")
    super.do_copy(rhs);
    p_minimum=src.p_minimum;
    p_maximum=src.p_maximum;
    p_wait_budget=src.p_wait_budget;
    p_values=src.p_values;
    p_flags=src.p_flags;
    p_stamps=src.p_stamps;
    p_lost=src.p_lost;
    p_paused=src.p_paused;
    p_formats=src.p_formats;
    p_status=src.p_status;
  endfunction
  virtual function bit do_compare(uvm_object rhs,uvm_comparer comparer);
    uart_read_xon_capture_cmd other;
    if(!$cast(other,rhs) || other==null) return 0;
    if(p_minimum!==other.p_minimum) return 0;
    if(p_maximum!==other.p_maximum) return 0;
    if(p_wait_budget!==other.p_wait_budget) return 0;
    if(p_values!==other.p_values) return 0;
    if(p_flags!==other.p_flags) return 0;
    if(p_stamps!==other.p_stamps) return 0;
    if(p_lost!==other.p_lost) return 0;
    if(p_paused!==other.p_paused) return 0;
    if(p_formats!==other.p_formats) return 0;
    if(p_status!==other.p_status) return 0;
    return super.do_compare(rhs,comparer);
  endfunction
  virtual task execute(virtual uart_if bus);
    bus.read_xon_capture_detailed(p_minimum,
      p_maximum,
      p_wait_budget,
      p_values,
      p_flags,
      p_stamps,
      p_lost,
      p_paused,
      p_status,p_formats);
    status=p_status;
  endtask
endclass
typedef uart_service_seq #(uart_read_xon_capture_cmd) uart_read_xon_capture_seq;

class uart_stop_xon_capture_cmd extends uart_service_item;
  virtual function bit accepts_auto_flow(); return 1; endfunction
  `uvm_object_utils(uart_stop_xon_capture_cmd)
  bit p_discard; // input
  int unsigned p_status; // output
  function new(string name="uart_stop_xon_capture_cmd");
    super.new(name);
  endfunction
  virtual function void do_copy(uvm_object rhs);
    uart_stop_xon_capture_cmd src;
    if(!$cast(src,rhs) || src==null) `uvm_fatal("COPY","Unexpected service item")
    super.do_copy(rhs);
    p_discard=src.p_discard;
    p_status=src.p_status;
  endfunction
  virtual function bit do_compare(uvm_object rhs,uvm_comparer comparer);
    uart_stop_xon_capture_cmd other;
    if(!$cast(other,rhs) || other==null) return 0;
    if(p_discard!==other.p_discard) return 0;
    if(p_status!==other.p_status) return 0;
    return super.do_compare(rhs,comparer);
  endfunction
  virtual task execute(virtual uart_if bus);
    bus.stop_xon_capture(p_discard,
      p_status);
    status=p_status;
  endtask
endclass
typedef uart_service_seq #(uart_stop_xon_capture_cmd) uart_stop_xon_capture_seq;

class uart_send_xon_capture_cmd extends uart_service_item;
  `uvm_object_utils(uart_send_xon_capture_cmd)
  int unsigned p_tx_ticks; // input
  int unsigned p_tx_bits; // input
  int unsigned p_tx_parity; // input
  int unsigned p_tx_stop_halves; // input
  logic [31:0] p_outgoing[$]; // input
  int unsigned p_wait_budget; // input
  bit p_hardware_flow; // input
  int unsigned p_sent; // output
  int unsigned p_paused_ticks; // output
  int unsigned p_status; // output
  function new(string name="uart_send_xon_capture_cmd");
    super.new(name);
  endfunction
  virtual function void do_copy(uvm_object rhs);
    uart_send_xon_capture_cmd src;
    if(!$cast(src,rhs) || src==null) `uvm_fatal("COPY","Unexpected service item")
    super.do_copy(rhs);
    p_tx_ticks=src.p_tx_ticks;
    p_tx_bits=src.p_tx_bits;
    p_tx_parity=src.p_tx_parity;
    p_tx_stop_halves=src.p_tx_stop_halves;
    p_outgoing=src.p_outgoing;
    p_wait_budget=src.p_wait_budget;
    p_hardware_flow=src.p_hardware_flow;
    p_sent=src.p_sent;
    p_paused_ticks=src.p_paused_ticks;
    p_status=src.p_status;
  endfunction
  virtual function bit do_compare(uvm_object rhs,uvm_comparer comparer);
    uart_send_xon_capture_cmd other;
    if(!$cast(other,rhs) || other==null) return 0;
    if(p_tx_ticks!==other.p_tx_ticks) return 0;
    if(p_tx_bits!==other.p_tx_bits) return 0;
    if(p_tx_parity!==other.p_tx_parity) return 0;
    if(p_tx_stop_halves!==other.p_tx_stop_halves) return 0;
    if(p_outgoing!==other.p_outgoing) return 0;
    if(p_wait_budget!==other.p_wait_budget) return 0;
    if(p_hardware_flow!==other.p_hardware_flow) return 0;
    if(p_sent!==other.p_sent) return 0;
    if(p_paused_ticks!==other.p_paused_ticks) return 0;
    if(p_status!==other.p_status) return 0;
    return super.do_compare(rhs,comparer);
  endfunction
  virtual task execute(virtual uart_if bus);
    bus.send_xon_capture(p_tx_ticks,
      p_tx_bits,
      p_tx_parity,
      p_tx_stop_halves,
      p_outgoing,
      p_wait_budget,
      p_hardware_flow,
      p_sent,
      p_paused_ticks,
      p_status);
    status=p_status;
  endtask
endclass
typedef uart_service_seq #(uart_send_xon_capture_cmd) uart_send_xon_capture_seq;


class uart_start_auto_flow_cmd extends uart_service_item;
  `uvm_object_utils(uart_start_auto_flow_cmd)
  int unsigned p_tx_ticks; // input
  int unsigned p_tx_bits; // input
  int unsigned p_tx_parity; // input
  int unsigned p_tx_stop_halves; // input
  bit p_hardware_flow; // input
  int unsigned p_capacity; // input
  int unsigned p_status; // output
  function new(string name="uart_start_auto_flow_cmd");
    super.new(name);
  endfunction
  virtual function void do_copy(uvm_object rhs);
    uart_start_auto_flow_cmd src;
    if(!$cast(src,rhs) || src==null) `uvm_fatal("COPY","Unexpected service item")
    super.do_copy(rhs);
    p_tx_ticks=src.p_tx_ticks;
    p_tx_bits=src.p_tx_bits;
    p_tx_parity=src.p_tx_parity;
    p_tx_stop_halves=src.p_tx_stop_halves;
    p_hardware_flow=src.p_hardware_flow;
    p_capacity=src.p_capacity;
    p_status=src.p_status;
  endfunction
  virtual function bit do_compare(uvm_object rhs,uvm_comparer comparer);
    uart_start_auto_flow_cmd other;
    if(!$cast(other,rhs) || other==null) return 0;
    if(p_tx_ticks!==other.p_tx_ticks) return 0;
    if(p_tx_bits!==other.p_tx_bits) return 0;
    if(p_tx_parity!==other.p_tx_parity) return 0;
    if(p_tx_stop_halves!==other.p_tx_stop_halves) return 0;
    if(p_hardware_flow!==other.p_hardware_flow) return 0;
    if(p_capacity!==other.p_capacity) return 0;
    if(p_status!==other.p_status) return 0;
    return super.do_compare(rhs,comparer);
  endfunction
  virtual task execute(virtual uart_if bus);
    bus.start_auto_flow(p_tx_ticks,
      p_tx_bits,
      p_tx_parity,
      p_tx_stop_halves,
      p_hardware_flow,
      p_capacity,
      p_status);
    status=p_status;
  endtask
endclass
typedef uart_service_seq #(uart_start_auto_flow_cmd) uart_start_auto_flow_seq;


class uart_enqueue_auto_flow_cmd extends uart_service_item;
  virtual function bit accepts_auto_flow(); return 1; endfunction
  `uvm_object_utils(uart_enqueue_auto_flow_cmd)
  uart_chk_pkg::format_t p_formats[$];
  int unsigned p_release_ticks[$],p_break_ticks[$],p_idle_ticks[$];
  logic [31:0] p_outgoing[$]; // input
  int unsigned p_free_slots; // output
  int unsigned p_status; // output
  function new(string name="uart_enqueue_auto_flow_cmd");
    super.new(name);
  endfunction
  virtual function void do_copy(uvm_object rhs);
    uart_enqueue_auto_flow_cmd src;
    if(!$cast(src,rhs) || src==null) `uvm_fatal("COPY","Unexpected service item")
    super.do_copy(rhs);
    p_outgoing=src.p_outgoing;
    p_formats=src.p_formats;
    p_release_ticks=src.p_release_ticks;
    p_break_ticks=src.p_break_ticks;
    p_idle_ticks=src.p_idle_ticks;
    p_free_slots=src.p_free_slots;
    p_status=src.p_status;
  endfunction
  virtual function bit do_compare(uvm_object rhs,uvm_comparer comparer);
    uart_enqueue_auto_flow_cmd other;
    if(!$cast(other,rhs) || other==null) return 0;
    if(p_formats!==other.p_formats || p_release_ticks!==other.p_release_ticks ||
       p_break_ticks!==other.p_break_ticks || p_idle_ticks!==other.p_idle_ticks) return 0;
    if(p_outgoing!==other.p_outgoing) return 0;
    if(p_free_slots!==other.p_free_slots) return 0;
    if(p_status!==other.p_status) return 0;
    return super.do_compare(rhs,comparer);
  endfunction
  virtual task execute(virtual uart_if bus);
    bus.enqueue_auto_flow(p_outgoing,
      p_free_slots,
      p_status,p_formats,p_release_ticks,p_break_ticks,p_idle_ticks);
    status=p_status;
  endtask
endclass
typedef uart_service_seq #(uart_enqueue_auto_flow_cmd) uart_enqueue_auto_flow_seq;


class uart_drain_auto_flow_cmd extends uart_service_item;
  virtual function bit accepts_auto_flow(); return 1; endfunction
  `uvm_object_utils(uart_drain_auto_flow_cmd)
  int unsigned p_wait_budget; // input
  bit p_stop_after; // input
  longint unsigned p_sent; // output
  longint unsigned p_xons; // output
  longint unsigned p_xoffs; // output
  int unsigned p_queued; // output
  bit p_remote_stopped; // output
  bit p_local_paused; // output
  bit p_busy; // output
  int unsigned p_status; // output
  function new(string name="uart_drain_auto_flow_cmd");
    super.new(name);
  endfunction
  virtual function void do_copy(uvm_object rhs);
    uart_drain_auto_flow_cmd src;
    if(!$cast(src,rhs) || src==null) `uvm_fatal("COPY","Unexpected service item")
    super.do_copy(rhs);
    p_wait_budget=src.p_wait_budget;
    p_stop_after=src.p_stop_after;
    p_sent=src.p_sent;
    p_xons=src.p_xons;
    p_xoffs=src.p_xoffs;
    p_queued=src.p_queued;
    p_remote_stopped=src.p_remote_stopped;
    p_local_paused=src.p_local_paused;
    p_busy=src.p_busy;
    p_status=src.p_status;
  endfunction
  virtual function bit do_compare(uvm_object rhs,uvm_comparer comparer);
    uart_drain_auto_flow_cmd other;
    if(!$cast(other,rhs) || other==null) return 0;
    if(p_wait_budget!==other.p_wait_budget) return 0;
    if(p_stop_after!==other.p_stop_after) return 0;
    if(p_sent!==other.p_sent) return 0;
    if(p_xons!==other.p_xons) return 0;
    if(p_xoffs!==other.p_xoffs) return 0;
    if(p_queued!==other.p_queued) return 0;
    if(p_remote_stopped!==other.p_remote_stopped) return 0;
    if(p_local_paused!==other.p_local_paused) return 0;
    if(p_busy!==other.p_busy) return 0;
    if(p_status!==other.p_status) return 0;
    return super.do_compare(rhs,comparer);
  endfunction
  virtual task execute(virtual uart_if bus);
    bus.drain_auto_flow(p_wait_budget,
      p_stop_after,
      p_sent,
      p_xons,
      p_xoffs,
      p_queued,
      p_remote_stopped,
      p_local_paused,
      p_busy,
      p_status);
    status=p_status;
  endtask
endclass
typedef uart_service_seq #(uart_drain_auto_flow_cmd) uart_drain_auto_flow_seq;



class uart_character_stream_cmd extends uart_service_item;
  `uvm_object_utils(uart_character_stream_cmd)
  logic [31:0] p_outgoing[$]; // input
  int unsigned p_periods[$]; // input
  int unsigned p_widths[$]; // input
  int unsigned p_parities[$]; // input
  int unsigned p_stop_halves[$]; // input
  int unsigned p_break_ticks[$]; // input
  int unsigned p_idle_ticks[$]; // input
  int unsigned p_faults[$]; // input
  int unsigned p_flip_data[$]; // input
  bit p_use_cts; // input
  bit p_honor_pause; // input
  int unsigned p_cts_budget; // input
  int unsigned p_rx_ticks; // input
  int unsigned p_rx_bits; // input
  int unsigned p_rx_parity; // input
  int unsigned p_rx_stop_halves; // input
  int unsigned p_rx_count; // input
  int unsigned p_start_budget; // input
  logic [31:0] p_incoming[$]; // output
  logic [31:0] p_errors[$]; // output
  int unsigned p_cts_waits[$]; // output
  int unsigned p_sent; // output
  int unsigned p_tx_status; // output
  int unsigned p_rx_status; // output
  int unsigned p_status; // output
  uart_chk_pkg::format_t p_rx_formats[$];
  function new(string name="uart_character_stream_cmd");
    super.new(name);
  endfunction
  virtual function void do_copy(uvm_object rhs);
    uart_character_stream_cmd src;
    if(!$cast(src,rhs) || src==null) `uvm_fatal("COPY","Unexpected service item")
    super.do_copy(rhs);
    p_rx_formats=src.p_rx_formats;
    p_outgoing=src.p_outgoing;
    p_periods=src.p_periods;
    p_widths=src.p_widths;
    p_parities=src.p_parities;
    p_stop_halves=src.p_stop_halves;
    p_break_ticks=src.p_break_ticks;
    p_idle_ticks=src.p_idle_ticks;
    p_faults=src.p_faults;
    p_flip_data=src.p_flip_data;
    p_use_cts=src.p_use_cts;
    p_honor_pause=src.p_honor_pause;
    p_cts_budget=src.p_cts_budget;
    p_rx_ticks=src.p_rx_ticks;
    p_rx_bits=src.p_rx_bits;
    p_rx_parity=src.p_rx_parity;
    p_rx_stop_halves=src.p_rx_stop_halves;
    p_rx_count=src.p_rx_count;
    p_start_budget=src.p_start_budget;
    p_incoming=src.p_incoming;
    p_errors=src.p_errors;
    p_cts_waits=src.p_cts_waits;
    p_sent=src.p_sent;
    p_tx_status=src.p_tx_status;
    p_rx_status=src.p_rx_status;
    p_status=src.p_status;
  endfunction
  virtual function bit do_compare(uvm_object rhs,uvm_comparer comparer);
    uart_character_stream_cmd other;
    if(!$cast(other,rhs) || other==null) return 0;
    if(p_rx_formats!==other.p_rx_formats) return 0;
    if(p_outgoing!==other.p_outgoing) return 0;
    if(p_periods!==other.p_periods) return 0;
    if(p_widths!==other.p_widths) return 0;
    if(p_parities!==other.p_parities) return 0;
    if(p_stop_halves!==other.p_stop_halves) return 0;
    if(p_break_ticks!==other.p_break_ticks) return 0;
    if(p_idle_ticks!==other.p_idle_ticks) return 0;
    if(p_faults!==other.p_faults) return 0;
    if(p_flip_data!==other.p_flip_data) return 0;
    if(p_use_cts!==other.p_use_cts) return 0;
    if(p_honor_pause!==other.p_honor_pause) return 0;
    if(p_cts_budget!==other.p_cts_budget) return 0;
    if(p_rx_ticks!==other.p_rx_ticks) return 0;
    if(p_rx_bits!==other.p_rx_bits) return 0;
    if(p_rx_parity!==other.p_rx_parity) return 0;
    if(p_rx_stop_halves!==other.p_rx_stop_halves) return 0;
    if(p_rx_count!==other.p_rx_count) return 0;
    if(p_start_budget!==other.p_start_budget) return 0;
    if(p_incoming!==other.p_incoming) return 0;
    if(p_errors!==other.p_errors) return 0;
    if(p_cts_waits!==other.p_cts_waits) return 0;
    if(p_sent!==other.p_sent) return 0;
    if(p_tx_status!==other.p_tx_status) return 0;
    if(p_rx_status!==other.p_rx_status) return 0;
    if(p_status!==other.p_status) return 0;
    return super.do_compare(rhs,comparer);
  endfunction
  virtual task execute(virtual uart_if bus);
    bus.character_stream(p_outgoing,
      p_periods,
      p_widths,
      p_parities,
      p_stop_halves,
      p_break_ticks,
      p_idle_ticks,
      p_faults,
      p_flip_data,
      p_use_cts,
      p_honor_pause,
      p_cts_budget,
      p_rx_ticks,
      p_rx_bits,
      p_rx_parity,
      p_rx_stop_halves,
      p_rx_count,
      p_start_budget,
      p_incoming,
      p_errors,
      p_cts_waits,
      p_sent,
      p_tx_status,
      p_rx_status,
      p_status,p_rx_formats);
    status=p_status;
  endtask
endclass
typedef uart_service_seq #(uart_character_stream_cmd) uart_character_stream_seq;
