class uart_cfg extends uvm_object;
  `uvm_object_utils(uart_cfg)
  virtual uart_if vif;
  uvm_active_passive_enum mode=UVM_PASSIVE;
  int unsigned max_cycles=200000;

  bit separate_rx_format=0;
  bit monitor_xon,majority_tx,majority_rx;
  bit monitor_idle;
  byte unsigned xon=8'h11,xoff=8'h13;
  bit monitor_half_stop,rx_half_stop;
  int unsigned rx_divisor=16,rx_bits=8,rx_parity=0,rx_stops=1;
  int unsigned monitor_divisor=16,monitor_bits=8,monitor_parity=0,monitor_stops=1;
  int unsigned drain_time_ns=0,decode_limit=200000;
  bit trace_en=0,en_monitor_ap=1,en_cov=1;
  uart_chk_pkg::format_t formats[2][$];
  bit flush_formats_on_reset;
  function bit queue_format(input bit receive,input uart_chk_pkg::format_t fmt);
    if(!uart_chk_pkg::valid_format(fmt,receive?majority_rx:majority_tx) ||
       (monitor_xon && ((xon>>fmt.width) || (xoff>>fmt.width)))) return 0;
    formats[receive].push_back(fmt);
    return 1;
  endfunction
  virtual function void validate();
    if(monitor_idle && (monitor_divisor>32'h7fffffff ||
       (separate_rx_format && rx_divisor>32'h7fffffff)))
      `uvm_fatal("UART_IDLE_CFG","Idle monitoring requires a signed-range divisor")
    if((majority_tx && monitor_divisor<8) ||
       (majority_rx && (separate_rx_format?rx_divisor:monitor_divisor)<8))
      `uvm_fatal("UART_SAMPLE","Voting requires at least eight reference ticks per bit")
    if(monitor_xon && (xon==xoff || (xon>>monitor_bits) || (xoff>>monitor_bits) ||
       (separate_rx_format && ((xon>>rx_bits) || (xoff>>rx_bits)))))
      `uvm_fatal("UART_FLOW","Invalid software flow characters")
    if((monitor_half_stop && (monitor_divisor<4 || monitor_divisor%2)) ||
       (separate_rx_format && rx_half_stop && (rx_divisor<4 || rx_divisor%2)))
      `uvm_fatal("UART_STOP","Fractional stop needs an even divisor of at least four")
    if(separate_rx_format && (rx_bits<1 || rx_bits>32 || !rx_divisor || rx_parity>4 || !rx_stops))
      `uvm_fatal("UART_RX_CFG","Invalid receive format")
    if(vif==null || !max_cycles || !(mode inside {UVM_ACTIVE,UVM_PASSIVE})
       || monitor_bits<1 || monitor_bits>32 || !monitor_divisor || monitor_parity>4 || !monitor_stops)
      `uvm_fatal("UART_VIP_CFG","Invalid interface, mode, watchdog or decoder format")
  endfunction
  function new(string name="uart_cfg"); super.new(name); endfunction
endclass
