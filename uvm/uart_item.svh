class uart_item extends uvm_sequence_item;
  `uvm_object_utils(uart_item)
  rand bit [7:0] data;
  rand bit parity_en;
  rand bit odd;
  rand bit two_stop;
  rand bit [11:0] divisor;
  logic [31:0] result;
  typedef enum {NO_FAULT,UNKNOWN_TX} injection_e;
   injection_e inj=NO_FAULT;
   string exp_chk_id;
   bit aborted;
  bit extended_mode;
  logic [31:0] words[$], masks[$], responses[$];
  int unsigned status;
  int unsigned opt_receive_en = 0;
  int unsigned opt_divisor = 16;
  int unsigned opt_bits_per_word = 8;
  int unsigned opt_parity = 0;
  int unsigned opt_stops = 1;
  int unsigned opt_break_bits = 0;
  typedef enum {OK,ERROR,ABORTED_BY_RESET,TIMEOUT} completion_e;
  completion_e completion;
  time started,finished;
  constraint legal_request { divisor inside {[2:4095]}; }
  virtual function void do_copy(uvm_object rhs);
    uart_item source;
    if(!$cast(source,rhs) || source==null) begin
      `uvm_fatal("COPY","Unexpected transaction type")
      return;
    end
    super.do_copy(rhs);
    inj=source.inj; exp_chk_id=source.exp_chk_id;
    data=source.data;
    parity_en=source.parity_en;
    odd=source.odd;
    two_stop=source.two_stop;
    divisor=source.divisor;
    result=source.result;
    aborted=source.aborted;
    extended_mode=source.extended_mode;
    words=source.words;
    masks=source.masks;
    responses=source.responses;
    status=source.status;
    opt_receive_en=source.opt_receive_en;
    opt_divisor=source.opt_divisor;
    opt_bits_per_word=source.opt_bits_per_word;
    opt_parity=source.opt_parity;
    opt_stops=source.opt_stops;
    opt_break_bits=source.opt_break_bits;
    completion=source.completion;
    started=source.started;
    finished=source.finished;
  endfunction
  virtual function bit do_compare(uvm_object rhs,uvm_comparer comparer);
    uart_item other;
    if(!$cast(other,rhs) || other==null) return 0;
    if(extended_mode!=other.extended_mode) return 0;
    if(extended_mode) begin
      if(words!==other.words) return 0;
      if(masks!==other.masks) return 0;
      if(responses!==other.responses) return 0;
      if(opt_receive_en!==other.opt_receive_en) return 0;
      if(opt_divisor!==other.opt_divisor) return 0;
      if(opt_bits_per_word!==other.opt_bits_per_word) return 0;
      if(opt_parity!==other.opt_parity) return 0;
      if(opt_stops!==other.opt_stops) return 0;
      if(opt_break_bits!==other.opt_break_bits) return 0;
    end else begin
      if(data!==other.data) return 0;
      if(parity_en!==other.parity_en) return 0;
      if(odd!==other.odd) return 0;
      if(two_stop!==other.two_stop) return 0;
      if(divisor!==other.divisor) return 0;
      if(result!==other.result) return 0;
    end
    return 1;
  endfunction
  virtual function string convert2string();
    string text; text="uart_item";
    text={text,$sformatf(" data=%0h",data)};
    text={text,$sformatf(" parity_en=%0h",parity_en)};
    text={text,$sformatf(" odd=%0h",odd)};
    text={text,$sformatf(" two_stop=%0h",two_stop)};
    text={text,$sformatf(" divisor=%0h",divisor)};
    text={text,$sformatf(" result=%0h",result)};
    text={text,$sformatf(" aborted=%0h",aborted)};
    text={text,$sformatf(" extended_mode=%0h",extended_mode)};
    foreach(words[i]) text={text,$sformatf(" words[%0d]=%0h",i,words[i])};
    foreach(masks[i]) text={text,$sformatf(" masks[%0d]=%0h",i,masks[i])};
    foreach(responses[i]) text={text,$sformatf(" responses[%0d]=%0h",i,responses[i])};
    text={text,$sformatf(" status=%0h",status)};
    text={text,$sformatf(" opt_receive_en=%0h",opt_receive_en)};
    text={text,$sformatf(" opt_divisor=%0h",opt_divisor)};
    text={text,$sformatf(" opt_bits_per_word=%0h",opt_bits_per_word)};
    text={text,$sformatf(" opt_parity=%0h",opt_parity)};
    text={text,$sformatf(" opt_stops=%0h",opt_stops)};
    text={text,$sformatf(" opt_break_bits=%0h",opt_break_bits)};
    text={text,$sformatf(" completion=%0h",completion)};
    text={text,$sformatf(" started=%0h",started)};
    text={text,$sformatf(" finished=%0h",finished)};
    return text;
  endfunction
  virtual function void do_record(uvm_recorder recorder);
    super.do_record(recorder);
    recorder.record_field("data",data,$bits(data),UVM_HEX);
    recorder.record_field("parity_en",parity_en,$bits(parity_en),UVM_HEX);
    recorder.record_field("odd",odd,$bits(odd),UVM_HEX);
    recorder.record_field("two_stop",two_stop,$bits(two_stop),UVM_HEX);
    recorder.record_field("divisor",divisor,$bits(divisor),UVM_HEX);
    recorder.record_field("result",result,$bits(result),UVM_HEX);
    recorder.record_field("aborted",aborted,$bits(aborted),UVM_HEX);
    recorder.record_field("extended_mode",extended_mode,$bits(extended_mode),UVM_HEX);
    foreach(words[i]) recorder.record_field($sformatf("words[%0d]",i),words[i],$bits(words[i]),UVM_HEX);
    foreach(masks[i]) recorder.record_field($sformatf("masks[%0d]",i),masks[i],$bits(masks[i]),UVM_HEX);
    foreach(responses[i]) recorder.record_field($sformatf("responses[%0d]",i),responses[i],$bits(responses[i]),UVM_HEX);
    recorder.record_field("status",status,$bits(status),UVM_HEX);
    recorder.record_field("opt_receive_en",opt_receive_en,$bits(opt_receive_en),UVM_HEX);
    recorder.record_field("opt_divisor",opt_divisor,$bits(opt_divisor),UVM_HEX);
    recorder.record_field("opt_bits_per_word",opt_bits_per_word,$bits(opt_bits_per_word),UVM_HEX);
    recorder.record_field("opt_parity",opt_parity,$bits(opt_parity),UVM_HEX);
    recorder.record_field("opt_stops",opt_stops,$bits(opt_stops),UVM_HEX);
    recorder.record_field("opt_break_bits",opt_break_bits,$bits(opt_break_bits),UVM_HEX);
    recorder.record_field("completion",completion,$bits(completion),UVM_HEX);
    recorder.record_field("started",started,$bits(started),UVM_HEX);
    recorder.record_field("finished",finished,$bits(finished),UVM_HEX);
  endfunction
  function new(string name="uart_item");
    super.new(name);
    data=85; divisor=16;
  endfunction
endclass

class uart_sample extends uvm_sequence_item;
  `uvm_object_utils(uart_sample)
  logic tx;
  logic rx;
  logic rts_n,cts_n;
  time stamp;
  function new(string name="uart_sample"); super.new(name); endfunction
endclass
