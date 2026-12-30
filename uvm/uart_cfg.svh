class uart_cfg extends uvm_object;
  `uvm_object_utils(uart_cfg)
  virtual uart_if vif;
  uvm_active_passive_enum mode=UVM_PASSIVE;
  int unsigned max_cycles=200000;

  bit separate_rx_format=0;
  int unsigned rx_divisor=16,rx_bits=8,rx_parity=0,rx_stops=1;
  int unsigned monitor_divisor=16,monitor_bits=8,monitor_parity=0,monitor_stops=1;
  int unsigned drain_time_ns=0,decode_limit=200000;
  bit trace_en=0,en_monitor_ap=1,en_cov=1;
  virtual function void validate();
    if(separate_rx_format && (rx_bits<1 || rx_bits>32 || !rx_divisor || rx_parity>4 || !rx_stops))
      `uvm_fatal("UART_RX_CFG","Invalid receive format")
    if(vif==null || !max_cycles || !(mode inside {UVM_ACTIVE,UVM_PASSIVE})
       || monitor_bits<1 || monitor_bits>32 || !monitor_divisor || monitor_parity>4 || !monitor_stops)
      `uvm_fatal("UART_VIP_CFG","Invalid interface, mode, watchdog or decoder format")
  endfunction
  function new(string name="uart_cfg"); super.new(name); endfunction
endclass
