class usb_packet extends uvm_sequence_item;
  `uvm_object_utils(usb_packet)
  byte unsigned data[$];
  speed_t speed;
  longint unsigned accept_cycle, last_accept_cycle, present_cycle;
  bit sof;
  int unsigned gap_clks;
  function new(string name="usb_packet"); super.new(name); endfunction
endclass

class usb_wire_frame extends uvm_sequence_item;
  `uvm_object_utils(usb_wire_frame)
  logic [1:0] samples[$];
  longint unsigned start_cycle, end_cycle;
  speed_t speed;
  logic [2:0] test_sel; // selector captured when this frame starts; 4=Test_Packet
  function new(string name="usb_wire_frame"); super.new(name); endfunction
endclass



// Raw host-side line-state item for reset/chirp/suspend/resume stimulus.
class usb_line_item extends uvm_sequence_item;
  `uvm_object_utils(usb_line_item)
  usb_line_state_e state;
  int unsigned duration_clks;

  function new(string name = "usb_line_item");
    super.new(name);
    state = USB_LINE_J;
    duration_clks = 0;
  endfunction
endclass

class usb_line_seq extends uvm_sequence #(usb_line_item);
  `uvm_object_utils(usb_line_seq)
  usb_line_state_e state;
  int unsigned duration_clks;

  function new(string name = "usb_line_seq");
    super.new(name);
    state = USB_LINE_J;
    duration_clks = 0;
  endfunction

  task body();
    usb_line_item req;
    req = usb_line_item::type_id::create("req");
    start_item(req);
    req.state = state;
    req.duration_clks = duration_clks;
    finish_item(req);
  endtask
endclass
