class uart_agent extends uvm_agent;
  `uvm_component_utils(uart_agent)
  uart_cfg cfg;
  uart_monitor monitor;
  uart_coverage cov;
  uart_transfer_coverage transfer_cov;
  uart_driver driver;
  uvm_sequencer #(uart_item) sequencer;
  function new(string name,uvm_component parent); super.new(name,parent); endfunction
  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if(!uvm_config_db #(uart_cfg)::get(this,"","cfg",cfg))
      `uvm_fatal("UART_VIP_CFG","Missing configuration")
    if(cfg==null || cfg.vif==null) `uvm_fatal("UART_VIP_CFG","Missing interface")
    cfg.validate();
    is_active=cfg.mode;
    monitor=uart_monitor::type_id::create("monitor",this); monitor.cfg=cfg;
    if(cfg.en_cov) transfer_cov=uart_transfer_coverage::type_id::create("transfer_cov",this);
    if(cfg.en_cov) cov=uart_coverage::type_id::create("cov",this);
    if(is_active==UVM_ACTIVE) begin
      driver=uart_driver::type_id::create("driver",this); driver.cfg=cfg;
      uvm_config_db #(uart_cfg)::set(this,"sequencer","cfg",cfg);
      sequencer=uvm_sequencer #(uart_item)::type_id::create("sequencer",this);
    end
  endfunction
  function void connect_phase(uvm_phase phase);
    super.connect_phase(phase);
    if(transfer_cov!=null) monitor.internal_ap.connect(transfer_cov.analysis_export);
    if(cov!=null) monitor.samples.connect(cov.analysis_export);
    if(is_active==UVM_ACTIVE) driver.seq_item_port.connect(sequencer.seq_item_export);
  endfunction
endclass
