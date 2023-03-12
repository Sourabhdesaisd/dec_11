class usb_sequencer extends uvm_sequencer #(usb_packet);
  `uvm_component_utils(usb_sequencer)
  function new(string n,uvm_component p); super.new(n,p); endfunction
endclass

// External peer: drives the top's actual analog input pins. No forced or
// hierarchical DUT connections. Stimulus changes on falling PHY clock edges.
class usb_peer extends uvm_driver #(usb_packet);
  `uvm_component_utils(usb_peer)
  virtual usb_if vif;
  uvm_analysis_port #(usb_packet) sent_ap;
  function new(string n,uvm_component p); super.new(n,p); sent_ap=new("sent_ap",this); endfunction
  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if(!uvm_config_db#(virtual usb_if)::get(this,"","vif",vif)) `uvm_fatal("NOVIF","USB peer has no interface")
  endfunction
  task run_phase(uvm_phase phase);
    usb_packet p; logic [1:0] bits[$], idle; int cpb;
    forever begin
      seq_item_port.get_next_item(p);
      if(p.data.size()==0) `uvm_fatal("EMPTY","RX source needs at least a PID")
      if (vif.host_line_busy)
        `uvm_fatal("USB_BUS_COLLISION","USB packet peer cannot start while raw line BFM owns the bus")
      // Claim the shared host-side line until packet drive and idle recovery
      // complete. The reset/chirp/resume BFM uses the same ownership flag.
      vif.host_line_busy = 1'b1;
      usb_model::encode(p,bits); cpb=usb_model::clocks_per_bit(p.speed);
      idle=(p.speed==HS) ? 2'b00 : usb_model::symbol(p.speed,1);
      sent_ap.write(p);
      if (p.speed == HS) vif.hs_squelch = 1'b0;
      foreach(bits[i]) begin
        @(negedge vif.clk); {vif.analog_dp,vif.analog_dm}=bits[i];
        repeat(cpb-1) @(negedge vif.clk);
      end
      @(negedge vif.clk); {vif.analog_dp,vif.analog_dm}=idle;
      if (p.speed == HS) vif.hs_squelch = 1'b1;
      repeat(cpb*8+32) @(negedge vif.clk);
      vif.host_line_busy = 1'b0;
      seq_item_port.item_done();
    end
  endtask
endclass

class usb_wire_monitor extends uvm_monitor;
  `uvm_component_utils(usb_wire_monitor)
  virtual usb_if vif;
  uvm_analysis_port #(usb_wire_frame) ap;
  function new(string n,uvm_component p); super.new(n,p); ap=new("ap",this); endfunction
  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if(!uvm_config_db#(virtual usb_if)::get(this,"","vif",vif)) `uvm_fatal("NOVIF","wire monitor has no interface")
  endfunction
  task run_phase(uvm_phase phase);
    usb_wire_frame f;
    longint unsigned cycle=0;
    logic [1:0] pin_now;
    bit first_eight_same;
    bit static_mode_ignored;

    f=null;
    static_mode_ignored=0;

    forever begin
      @(negedge vif.clk);
      cycle++;
      pin_now={vif.dp,vif.dm};

      if(!vif.rst_n || vif.diag_mode) begin
        f=null;
        static_mode_ignored=0;
      end
      else if ((vif.tx_valid === 1'b1) &&
               ((vif.chirp_k_en === 1'b1) || (vif.resume_k_en === 1'b1))) begin
        // PHY control signaling is not an SIE packet: do not send chirp or
        // remote-wakeup K into the packet decoder/scoreboard.
        f = null;
        static_mode_ignored = 1'b1;
      end
      else if(vif.tx_valid === 1'b1) begin
        if(!static_mode_ignored) begin
          if(f==null) begin
            f=usb_wire_frame::type_id::create("frame");
            f.speed=vif.active_speed;
            f.test_sel=(vif.active_speed==HS) ? vif.test_sel : 3'd0;
            f.start_cycle=cycle;
          end

          f.samples.push_back(pin_now);
          f.end_cycle=cycle;

          // Test_J/Test_K are continuous HS levels, not packets. A real USB
          // packet begins with a changing SYNC sequence, so the first eight
          // equal samples only identify the static test-mode drive. This check
          // is deliberately limited to the first eight samples: HS EOP itself
          // is also a run of eight equal symbols and must not be discarded.
          if(vif.active_speed==HS && f.samples.size()==8 &&
             ((vif.test_sel==3'd1) || (vif.test_sel==3'd2))) begin
            first_eight_same=1'b1;
            for(int n=1;n<8;n++) begin
              if(f.samples[n] !== f.samples[0])
                first_eight_same=1'b0;
            end
            if(first_eight_same) begin
              f=null;
              static_mode_ignored=1'b1;
            end
          end
        end
      end
      else if(vif.tx_valid === 1'b0) begin
        if(f!=null) begin
          // A Test_J/Test_K request can be made during an ordinary packet. If
          // the first eight samples were SYNC, it remains a normal TX frame.
          if(f.test_sel==3'd1 || f.test_sel==3'd2)
            f.test_sel=3'd0;
          ap.write(f);
          f=null;
        end
        static_mode_ignored=0;
      end
      else begin
        `uvm_error("TX_X","tx_valid is unknown")
      end
    end
  endtask
endclass


class usb_line_sequencer extends uvm_sequencer #(usb_line_item);
  `uvm_component_utils(usb_line_sequencer)
  function new(string n, uvm_component p); super.new(n,p); endfunction
endclass

// Host-side control-line BFM. It drives only the external analog receiver pins;
// it never forces internal DUT signals. Packet traffic and line-control traffic
// must not overlap on the shared external bus.
class usb_line_driver extends uvm_driver #(usb_line_item);
  `uvm_component_utils(usb_line_driver)
  virtual usb_if vif;

  function new(string n, uvm_component p); super.new(n,p); endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if (!uvm_config_db#(virtual usb_if)::get(this,"","vif",vif))
      `uvm_fatal("NOVIF","USB line driver has no interface")
  endfunction

  task run_phase(uvm_phase phase);
    usb_line_item item;
    logic [1:0] line;
    forever begin
      seq_item_port.get_next_item(item);
      if (vif.host_line_busy)
        `uvm_fatal("USB_LINE_BUSY","A packet or second raw-line command already owns the host-side bus")
      // Claim ownership before waiting for the drive edge so another BFM
      // cannot start a packet in the same cycle.
      vif.host_line_busy = 1'b1;

      case (item.state)
        USB_LINE_SE0: line = 2'b00;
        USB_LINE_J:   line = usb_model::symbol(vif.speed,1'b1);
        USB_LINE_K:   line = usb_model::symbol(vif.speed,1'b0);
        USB_LINE_SE1: line = 2'b11;
        default:      line = 2'b00;
      endcase

      @(negedge vif.clk);
      {vif.analog_dp,vif.analog_dm} = line;
      repeat (item.duration_clks) @(negedge vif.clk);
      vif.host_line_busy = 1'b0;
      seq_item_port.item_done();
    end
  endtask
endclass


class usb_agent extends uvm_agent;
  `uvm_component_utils(usb_agent)
  usb_sequencer sqr; usb_peer peer; usb_wire_monitor mon;
  usb_line_sequencer line_sqr; usb_line_driver line_drv;
  function new(string n,uvm_component p); super.new(n,p); endfunction
  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    sqr=usb_sequencer::type_id::create("sqr",this);
    peer=usb_peer::type_id::create("peer",this);
    mon=usb_wire_monitor::type_id::create("mon",this);
    line_sqr=usb_line_sequencer::type_id::create("line_sqr",this);
    line_drv=usb_line_driver::type_id::create("line_drv",this);
  endfunction
  function void connect_phase(uvm_phase phase);
    peer.seq_item_port.connect(sqr.seq_item_export);
    line_drv.seq_item_port.connect(line_sqr.seq_item_export);
  endfunction
endclass

