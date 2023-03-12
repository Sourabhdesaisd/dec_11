// Samples the digital speed/power-control boundary introduced by the updated RTL.
// This monitor deliberately covers only signals exposed at phy_top. Analog
// thresholds/electrical characteristics and protocol-layer packet scheduling
// are outside this digital PHY monitor's scope.
class usb_phy_ctrl_monitor extends uvm_monitor;
  `uvm_component_utils(usb_phy_ctrl_monitor)

  virtual usb_if vif;

  covergroup ctrl_cg with function sample(
    int capability,
    int active_speed,
    int state_code,
    bit squelch
  );
    option.per_instance = 1;

    cp_capability: coverpoint capability {
      bins ls_capable = {0};
      bins fs_capable = {1};
      bins hs_capable = {2};
    }

    cp_active_speed: coverpoint active_speed {
      bins ls_active = {0};
      bins fs_active = {1};
      bins hs_active = {2};
    }

    cp_state: coverpoint state_code {
      bins disconnected = {0};
      bins fs_ls_active = {1};
      bins hs_active = {2};
      bins device_chirp_k = {3};
      bins reset_or_chirp_wait = {4};
      bins suspended = {5};
      bins remote_wakeup_k = {6};
      bins other = {7};
    }

    cp_hs_squelch: coverpoint squelch {
      bins signal_present = {0};
      bins no_signal = {1};
    }

    capability_to_active_speed: cross cp_capability, cp_active_speed;
    capability_to_control_state: cross cp_capability, cp_state;
  endgroup

  function new(string name, uvm_component parent);
    super.new(name, parent);
    ctrl_cg = new();
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if (!uvm_config_db#(virtual usb_if)::get(this, "", "vif", vif))
      `uvm_fatal("NOVIF", "PHY control monitor has no virtual interface")
  endfunction

  function int get_state_code();
    if (!vif.connect_en) return 0;
    if (vif.chirp_k_en) return 3;
    if (vif.resume_k_en) return 6;
    if (vif.suspended) return 5;
    if (vif.hs_term_en) return 2;
    if (vif.pu_en && vif.rx_bus_reset) return 4;
    if (vif.pu_en) return 1;
    return 7;
  endfunction

  task run_phase(uvm_phase phase);
    forever begin
      @(posedge vif.clk);
      if (vif.rst_n === 1'b1) begin
        ctrl_cg.sample(
          int'(vif.speed),
          int'(vif.active_speed),
          get_state_code(),
          vif.hs_squelch
        );
      end
    end
  endtask

  function void report_phase(uvm_phase phase);
    super.report_phase(phase);
    `uvm_info("PHY_CTRL_COV", $sformatf("speed/power-control functional coverage = %0.2f%%", ctrl_cg.get_coverage()), UVM_LOW)
  endfunction
endclass
