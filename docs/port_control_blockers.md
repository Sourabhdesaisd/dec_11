# PHY integration ownership / scope boundaries

The latest `phy_top` RTL includes the digital speed/power-control interface. The earlier blocker status for PHY-22 through PHY-24 is superseded by the updated RTL and new UVM scenarios.

| Feature | Digital PHY interface / tests now present | Still outside `phy_top` or requiring additional verification |
|---|---|---|
| HS reset and chirp | `connect_en`, raw analog line inputs, `chirp_k_en`, `phy_speed`, `pu_en`, `hs_term_en`, `rx_bus_reset`; positive K-J-K-J-K-J handshake and no-hub-chirp fallback tests | Hub generation compliance across every allowed chirp duration/response window; analog chirp amplitude/current; broader malformed/partial chirp tests |
| Suspend, resume, remote wakeup | `suspended`, `resume_k_en`, `wakeup_req`, `phy_speed`, `pu_en`, `hs_term_en`; LS/FS/HS suspend, host-resume and remote-wakeup scenarios | Clock-gating / restart implementation and analog low-power detector behavior; broader boundary and interrupted-resume tests |
| Connect / termination control | `connect_en`, `pu_en`, `hs_term_en`, `hs_squelch`; LS/FS/HS connect/disconnect checks | Analog comparator thresholds, cable detection, pull-up impedance and HS termination electrical compliance |
| HS test modes | `test_sel` and digital TX test-mode waveforms; suspend-inhibit check | SET_FEATURE(TEST_MODE) protocol request, host frame generator, hub TEST_FORCE_ENABLE and repeater behavior |
| HS receiver / transmitter electrical characteristics | Digital interface observes `hs_squelch`, line states and digital drive controls | Squelch threshold/hysteresis, eye pattern, output voltage, output impedance, rise/fall time, PLL jitter/phase and analog sensitivity |
| Inter-packet delay / turnaround | Digital PHY sends/receives packets and exposes ready/status | PHY does not enforce protocol-layer inter-packet / turnaround scheduling; verify at SIE/protocol layer or system integration |

A top-level digital PHY test must not claim analog electrical compliance or protocol-layer scheduling coverage merely because it toggles the corresponding interface pins. See `docs/CONTROL_FSM_TESTS.md` for the exact added control-FSM test commands and current limitations.
