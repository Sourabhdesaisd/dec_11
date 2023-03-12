# USB 2.0 Digital PHY UVM Testbench

This repository contains the UVM environment for the supplied USB 2.0 digital PHY RTL. The RTL in `rtl/` has been synchronized with the latest RTL archive, including the speed/power-control FSM and its helper modules. This testbench update adds stimulus and checking for attach/detach, HS reset/chirp negotiation, failed-chirp FS fallback, suspend, host resume, remote wakeup, and the test-mode suspend-inhibit behavior.

**Validation status:** this package was statically inspected and the source lists were checked in this environment. No HDL simulator (`xrun`, `iverilog`, `verilator`, or `vcs`) is installed here, so the updated SystemVerilog has not been simulator-compiled or run. Treat the first Xcelium compile as the next integration checkpoint; any compile or runtime errors must be fixed against the actual simulator diagnostics.

## Updated PHY control model

- `usb_speed` is the static device capability and is set once before reset release: `0=LS`, `1=FS`, `2=HS-capable`.
- `phy_speed` (`vif.active_speed` in the testbench) is the actual registered operating speed. An HS-capable device attaches at FS and reaches HS only after reset plus the hub `K-J-K-J-K-J` chirp sequence.
- The external host/hub line BFM drives `analog_d_plus` / `analog_d_minus`. It does not force internal DUT state.
- `hs_squelch=1` means no HS envelope/signal; `hs_squelch=0` means signal present. It is a modeled analog-side input, not a digital squelch threshold checker.
- `pu_en`, `hs_term_en`, `chirp_k_en`, `resume_k_en` and `suspended` are observed at the top-level boundary.
- The TX wire monitor excludes the forced Chirp K and remote-wakeup K waveforms from normal packet decoding.

## Verification scope boundaries

The architecture assigns receiver squelch thresholds, eye/impedance, output amplitude, rise/fall time and PLL characteristics to the analog transceiver. The digital PHY consumes `hs_squelch` and line inputs and drives analog-control outputs; it does not verify analog thresholds or eye compliance. Inter-packet delay and bus turnaround are controlled by the SIE/protocol layer, not enforced by this PHY. Hub repeater behavior, host reset generation and protocol-layer TEST_MODE entry are also outside this device-PHY top. See the architecture document supplied with the RTL for detailed signal ownership and timing.

## Run commands

Run from `sim/` using Cadence Xcelium with UVM enabled:

```sh
# Existing packet datapath tests
make run TEST=usb_phy_tx_test USB_SPEED=1 SEED=1
make run TEST=usb_phy_rx_test USB_SPEED=1 SEED=1

# Updated speed/power-control FSM tests
make run TEST=usb_phy_hs_reset_chirp_gap_test USB_SPEED=2 SEED=1
make run TEST=usb_phy_hs_reset_chirp_fallback_test USB_SPEED=2 SEED=1
make run TEST=usb_phy_suspend_resume_gap_test USB_SPEED=1 SEED=1
make run TEST=usb_phy_suspend_resume_gap_test USB_SPEED=2 SEED=1
make run TEST=usb_phy_port_detect_gap_test USB_SPEED=2 SEED=1
make run TEST=usb_phy_testmode_hub_gap_test USB_SPEED=2 SEED=1
make run TEST=usb_phy_test_j_mode_test USB_SPEED=2 SEED=1
make run TEST=usb_phy_test_k_mode_test USB_SPEED=2 SEED=1
make run TEST=usb_phy_test_packet_mode_test USB_SPEED=2 SEED=1
make run TEST=usb_phy_test_se0_nak_phy_transparent_test USB_SPEED=2 SEED=1

# Run the complete added control-FSM matrix
make control_regression SEED=1

# Existing standalone units
make eb_unit
make eb_sweep
make cdr_unit
```

`make run` passes the selected profile to xrun as `+USB_SPEED=<0|1|2>` and checks the final UVM error/fatal summary. `make control_regression` invokes separate simulations per static capability. A clean UVM summary is not proof of full USB specification coverage; review the test's checks and coverage report.

## Testbench structure

- `rtl/`: RTL source copied from the newest supplied RTL archive.
- `env/`: virtual interface, packet model, wire decoder, scoreboard, assertions, coverage, and PHY control monitor.
- `sie_agent/`: SIE-facing driver and monitor.
- `usb_agent/`: independent USB peer packet BFM, raw host/hub line-state BFM, and TX wire monitor.
- `tests/`: packet datapath, error/recovery, speed-control FSM and test-mode tests.
- `sim/`: Xcelium file list, Makefile, and log checker.

The scoreboard compares requested SIE TX bytes with accepted SIE bytes and independently decoded TX wire data. It also checks peer-generated RX packets against the SIE-visible receive stream. Control-FSM tests check the state transitions using only top-level pins; analog electrical limits and protocol-layer timing are intentionally not misrepresented as PHY checks.
