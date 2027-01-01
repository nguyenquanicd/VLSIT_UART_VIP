# UART BREAK and idle timing in automatic flow mode

Supply p_break_ticks and p_idle_ticks on uart_enqueue_auto_flow_seq. The direct enqueue_auto_flow task accepts the same optional queues after release_ticks. Each nonempty queue has one entry for each outgoing word. Durations are reference clock ticks. An empty queue or zero entry omits that interval. The format and optional release offset remain attached to the same entry.

```systemverilog
import uart_vip_pkg::*;

task automatic train_and_send(virtual uart_if bus);
  int unsigned free_slots,status;
  bus.enqueue_auto_flow('{32'h55,32'h68}, free_slots,status,
                       '{'{16,8,0,2},'{16,8,0,2}}, {},
                       '{224,0}, '{0,32});
  if(status) $error("UART automatic enqueue returned %0d",status);
endtask
```

Start continuous reception and the automatic transmitter before calling the example. A payload entry waits for its release time, software resume and, when enabled, CTS. A nonzero BREAK is followed by one mark bit using that word's format and then the queued character. The worker completes this unit before sending any new automatic flow control characters. Align the peer's BREAK threshold and optional training format with the queued prefix and training character. The peer responder can use detect_break with retrain_on_break.

The optional trailing idle interval keeps TX high and the queue entry busy until the interval ends. The drain sent count advances when the full entry retires. A reset cancels the entry and restores the idle line. Automatic XON/XOFF retains the startup format.

Runtime qualification remains NOT_RUN.
