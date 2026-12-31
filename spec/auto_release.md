# Automatic payload release

Set `p_release_ticks` on `uart_enqueue_auto_flow_seq` to one unsigned offset for each payload in `p_outgoing`. For direct interface calls, pass the queue after the formats argument of `enqueue_auto_flow`. All offsets in a batch start at that batch's admission cycle. An empty queue selects zero offsets. A partial schedule or an unknown offset rejects the complete batch.

A released payload can start when it reaches the FIFO head, software flow permits it, and CTS permits it in hardware flow mode. Reference cycles continue to count during pauses and other characters. Automatic XON and XOFF keep priority and use the session's startup format. Payload order and per-character formats are preserved across batches.

Deferred payload occupies queue capacity immediately. Allow for the release offsets in drain budgets. A drain that times out can be retried while leaving the queue and session active. Configure the receiver and decoder to follow the actual transmitted character formats, including any intervening controls.


~~~systemverilog

  import uart_vip_pkg::*;
  task automatic timed_auto_payload(uart_agent agent);
    uart_enqueue_auto_flow_seq seq=new();
    seq.command.p_outgoing='{32'h55,32'h39,32'h180};
    seq.command.p_formats='{ '{16,8,1,2}, '{24,7,2,3}, '{16,9,0,4} };
    seq.command.p_release_ticks='{0,480,960};
    seq.start(agent.sequencer);
  endtask

~~~


Runtime qualification remains NOT_RUN.
