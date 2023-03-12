# Current status — updated speed/power-control RTL integration

- `rtl/` now contains the latest supplied RTL, including `usb2_phy_spd_ctrl.sv`, `usb2_phy_us_tick.sv`, and `usb_chirp_det.sv`.
- `phy_top` testbench connections include `connect_en`, `hs_squelch`, `wakeup_req`, `phy_speed`, `pu_en`, `hs_term_en`, `chirp_k_en`, `resume_k_en`, and `suspended`.
- The UVM environment includes a raw external host/hub line-state BFM, a speed/power-control coverage monitor, and checks for the updated TX force-K behavior.
- PHY-22: positive HS chirp and no-hub-chirp FS fallback tests added.
- PHY-23: LS/FS/HS suspend, host resume and remote-wakeup test added.
- PHY-24: LS/FS/HS connect/disconnect test added.
- PHY-25: test-mode suspend-inhibit smoke test added; individual PHY test-mode waveform classes remain in `usb_testmode_test.sv`.
- Random traffic uses one static `+USB_SPEED=0/1/2` capability per simulation. For an HS-capable device, the active operating speed is checked through `phy_speed` after the chirp handshake.
- Analog electrical compliance and protocol-layer inter-packet/turnaround timing remain outside the digital PHY verification boundary described in the architecture document.

## Validation limitation

No `xrun`, `iverilog`, `verilator`, or `vcs` executable is available in the authoring environment. Therefore these updates have not been simulator-compiled or executed. Run `make control_regression` and the datapath regressions in the project Xcelium environment, then fix any tool-reported compile or runtime issues before treating the TB as integrated.
