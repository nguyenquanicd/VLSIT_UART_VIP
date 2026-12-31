// item_done releases the completed, reset-aborted or timed-out request.
class uart_driver extends uvm_driver #(uart_item);
  `uvm_component_utils(uart_driver)
  uart_cfg cfg;
  function new(string name,uvm_component parent); super.new(name,parent); endfunction
  virtual function void pre_drive(uart_item item);
  endfunction
  virtual function void post_drive(uart_item item);
  endfunction
  task run_phase(uvm_phase phase);
    uart_service_item service;
    bit done,reset_seen;
    cfg.vif.idle();
    forever begin
      seq_item_port.get_next_item(req);
      done=0; reset_seen=0; req.started=$time; req.aborted=0;
      req.result='0;
      req.status=0;
      req.responses.delete();
      pre_drive(req);
      fork
        begin
          do cfg.vif.tick(); while(cfg.vif.rst_n!==1);
          fork
            begin
              if(cfg.vif.auto_tx) begin
                if(req.inj!=uart_item::NO_FAULT || !$cast(service,req)) req.status=7;
                else if(!service.accepts_auto_flow()) req.status=7;
                else service.execute(cfg.vif);
              end else if(req.inj!=uart_item::NO_FAULT) begin
                cfg.vif.idle();
                req.exp_chk_id=uart_chk_pkg::CHECK_ID;
                cfg.vif.tx='x;
                cfg.vif.tick();
                cfg.vif.idle();
              end else if($cast(service,req)) service.execute(cfg.vif);
              else if(req.extended_mode)
                cfg.vif.transfer_block(req.opt_receive_en, req.opt_divisor, req.opt_bits_per_word, req.opt_parity, req.opt_stops, req.opt_break_bits,
                                       req.words,req.masks,req.responses,req.status);
              else cfg.vif.transfer(req.data, req.parity_en, req.odd, req.two_stop, req.divisor, req.result);
              done=1;
            end
            begin wait(cfg.vif.rst_n!==1); reset_seen=1; end
          join_any
          disable fork;
        end
        repeat(cfg.max_cycles) cfg.vif.sample_edge();
      join_any
      disable fork;
      req.finished=$time;
      req.aborted=!done;
      if(!done) req.completion=reset_seen?uart_item::ABORTED_BY_RESET:uart_item::TIMEOUT;
      else req.completion=req.status?uart_item::ERROR:uart_item::OK;
      if(!done) begin
        req.status=4;
        cfg.vif.idle();
        if(!reset_seen) `uvm_error("TIMEOUT","Transaction watchdog expired")
      end
      post_drive(req);
      seq_item_port.item_done();
    end
  endtask
endclass
