# UART RS-485 direction timing

Set `rs485_enable` on the controller and responder interfaces to enable active-high `rs485_de` for a digital half-duplex model. The default is disabled. Configure lead time before transmission and guard time after the end of the frame. The UART controller tasks, UVM sequences and automatic TX queue use `rs485_lead_ticks` and `rs485_guard_ticks`, in reference-clock ticks. The responder uses `rs485_lead` and `rs485_guard` SystemVerilog time values.

The controller acquires drive after any configured flow-control and queue-release conditions allow the next character. Direction stays asserted across a scheduled BREAK, its idle mark, the following character and all stop bits. The guard starts after the final stop interval or the recovery mark for an injected low stop bit. The stream and automatic queue run their configured post-character idle with drive released. One and a half stop bits are included before the guard when selected. Responder data, flow-control characters and queued BREAKs use the same direction policy. Reset and the controller's idle cleanup release drive enable.

The responder waits for the optional `rs485_peer_de` signal to leave logic 1 before enabling its output. Tie it low for standalone direction generation, or connect it to the other transmitters' combined drive enables for reply turnaround. Connect each local receive input to the resolved bus. Gate local receive to idle mark during transmission if the transceiver has receive disabled while driving.

~~~systemverilog
tri1 serial_bus;
wire responder_tx, responder_rx, cts_n, rts_n;
uart_if host(clk, rst_n);
uart_responder_if device(clk, rst_n, responder_rx, cts_n, responder_tx, rts_n);

assign serial_bus = host.rs485_de ? host.tx : 1'bz;
assign serial_bus = device.rs485_de ? responder_tx : 1'bz;
assign host.rx = host.rs485_de ? 1'b1 : serial_bus;
assign responder_rx = device.rs485_de ? 1'b1 : serial_bus;
assign device.rs485_peer_de = host.rs485_de;

initial begin
  host.rs485_enable = 1;
  host.rs485_lead_ticks = 2;
  host.rs485_guard_ticks = 2;
  device.rs485_enable = 1;
  device.rs485_guard = 1us;
end
~~~

Choose one transaction owner for the link. This feature controls digital drive timing. Electrical differential levels, arbitration and collision recovery are separate from direction timing. The basic transfer, block and duplex tasks, flow-controlled and XON/XOFF transfers, character streams and automatic queue share this direction policy. Automatic XON/XOFF control characters also assert direction. For a block containing only a BREAK, the driver covers the BREAK, mark and guard.

[Microchip USART reference, RS-485 transmit enable and guard time](https://onlinedocs.microchip.com/oxy/GUID-23E87D1E-D394-4999-8B0C-DC4246E39160-en-US-8/GUID-9AA4A9A4-390D-440C-92C9-9CE577ABA8C4.html)
