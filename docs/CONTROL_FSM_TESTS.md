# Updated control-FSM tests (latest RTL)

The following PHY-22 through PHY-25 test entry points are now implemented at the updated `phy_top` boundary. All commands require Cadence Xcelium/UVM and remain **uncompiled and unrun in this environment**.

## PHY-22 — HS reset and chirp negotiation

```bash
make run TEST=usb_phy_hs_reset_chirp_gap_test USB_SPEED=2 SEED=1
make run TEST=usb_phy_hs_reset_chirp_fallback_test USB_SPEED=2 SEED=1
```

The positive case starts with an HS-capable device attached at FS, drives SE0 reset, observes device Chirp K, then supplies six hub K/J chirp states and checks HS entry, pull-up disable and HS termination enable. The fallback case withholds hub chirps until the two-millisecond response window expires and checks the FS fallback state. The BFM uses a legal 40 us nominal hub K/J duration; minimum/maximum boundary sweeps and all malformed chirp subcases remain to be expanded.

## PHY-23 — Suspend, host resume and remote wakeup

```bash
make run TEST=usb_phy_suspend_resume_gap_test USB_SPEED=0 SEED=1
make run TEST=usb_phy_suspend_resume_gap_test USB_SPEED=1 SEED=1
make run TEST=usb_phy_suspend_resume_gap_test USB_SPEED=2 SEED=1
```

Checks LS/FS idle-to-suspend behavior, HS-to-FS termination reversion and J sampling, host K resume, return to the pre-suspend speed, and `wakeup_req`-initiated remote K. The HS restore wait is bounded to two low-speed bit times (1.333 us). The test also checks that `hs_squelch=0` (signal present) prevents a false HS idle/suspend timeout. Clock gating/restart behavior is not modeled by this top-level test.

## PHY-24 — Connect/disconnect and analog control outputs

```bash
make run TEST=usb_phy_port_detect_gap_test USB_SPEED=0 SEED=1
make run TEST=usb_phy_port_detect_gap_test USB_SPEED=1 SEED=1
make run TEST=usb_phy_port_detect_gap_test USB_SPEED=2 SEED=1
```

Checks `connect_en` attach/detach effects on pull-up, HS termination and forced-K controls, and verifies reattach returns to the correct initial LS/FS state. The HS-capable device is expected to start at FS. The test does not model cable attach analog thresholds or the analog squelch comparator's threshold/hysteresis.

## PHY-25 — HS test-mode-related PHY behavior

```bash
make run TEST=usb_phy_testmode_hub_gap_test USB_SPEED=2 SEED=1
make run TEST=usb_phy_test_j_mode_test USB_SPEED=2 SEED=1
make run TEST=usb_phy_test_k_mode_test USB_SPEED=2 SEED=1
make run TEST=usb_phy_test_packet_mode_test USB_SPEED=2 SEED=1
make run TEST=usb_phy_test_se0_nak_phy_transparent_test USB_SPEED=2 SEED=1
make run TEST=usb_phy_test_modes_non_hs_ignored_test USB_SPEED=0 SEED=1
make run TEST=usb_phy_test_modes_non_hs_ignored_test USB_SPEED=1 SEED=1
```

Checks that an HS test-mode selector inhibits automatic HS idle reversion/suspend. The individual Test_J, Test_K, Test_SE0_NAK and Test_Packet waveforms are covered by the existing `usb_testmode_test.sv` classes, each of which should be run separately. Test-mode entry via SET_FEATURE, host frame scheduling and hub repeater behavior are protocol/host/hub responsibilities and are not verified by `phy_top` alone.

## Control regression matrix

```bash
make control_regression SEED=1
```

This runs the two HS chirp tests, suspend/resume for LS/FS/HS, connect/disconnect for LS/FS/HS, HS suspend-inhibit, Test_J, Test_K, Test_Packet, Test_SE0_NAK PHY transparency, and selector-ignore checks at LS/FS as independent simulations. `usb_speed` is static for each run; do not randomize it per packet.

## PHY-level verification boundary

The digital PHY uses the `hs_squelch` status from the analog transceiver and exports control outputs such as `pu_en`, `hs_term_en`, `chirp_k_en` and `resume_k_en`. It does not own analog squelch thresholds, eye/impedance/output-voltage/rise-fall compliance, PLL jitter characterization, USB host/hub behavior, or the SIE/protocol-layer inter-packet/turnaround scheduler. Those are tracked as external integration/analog verification responsibilities, not pass/fail claims of these PHY tests.
