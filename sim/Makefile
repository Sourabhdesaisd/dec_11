XRUN ?= xrun
TEST ?= usb_phy_tx_test
USB_SPEED ?= 1
SEED ?= 1
PACKETS ?= 500
XRUN_FLAGS ?=
LOG ?= $(TEST)_speed$(USB_SPEED)_seed$(SEED).log
EB_LOG ?= eb_model.log
.PHONY: run clean eb_unit eb_model eb_sweep cdr_unit control_regression
run:
	$(XRUN) -64bit -uvm -sv -timescale 1ps/1fs -f files.f -top top_tb \
	  +UVM_TESTNAME=$(TEST) +USB_SPEED=$(USB_SPEED) +PACKETS=$(PACKETS) \
	  -svseed $(SEED) -access +rwc $(XRUN_FLAGS) -l $(LOG)
	./check_log.sh $(LOG) UVM

eb_unit:
	$(XRUN) -64bit -sv -timescale 1ps/1fs ../rtl/usb_elbuffer.sv ../unit/eb_overflow_tb.sv -top eb_overflow_tb -l eb_unit.log
	./check_log.sh eb_unit.log EB_OVERFLOW_UNIT_PASS

eb_model:
	$(XRUN) -64bit -sv ../rtl/usb_elbuffer.sv ../unit/eb_model_tb.sv -top eb_model_tb $(XRUN_FLAGS) -l $(EB_LOG)
	./check_log.sh $(EB_LOG) EB_MODEL_UNIT_PASS

eb_sweep:
	@set -e; for depth in 8 16 32; do \
	  for prefill in 1 2 4; do \
	    if [ $$prefill -lt $$((depth - 1)) ]; then \
	      $(MAKE) eb_model XRUN_FLAGS="+define+EB_TEST_DEPTH=$$depth +define+EB_TEST_PREFILL=$$prefill" EB_LOG="eb_model_depth$${depth}_prefill$${prefill}.log"; \
	    fi; \
	  done; \
	done

cdr_unit:
	$(XRUN) -64bit -sv ../rtl/pkg.sv ../rtl/bit_enable.sv ../rtl/phase_acc.sv ../rtl/over.sv ../rtl/sync_deglitch.sv ../rtl/ls_fs_top.sv ../rtl/hs.sv ../rtl/top_ls_fs_hs.sv ../unit/cdr_v8_tb.sv -top cdr_v8_tb -l cdr_unit.log
	./check_log.sh cdr_unit.log CDR_V8_UNIT_PASS

# Updated PHY speed/power-control FSM regression. usb_speed is a static
# capability input, so each speed profile is a separate xrun invocation.
control_regression:
	@set -e; \
	  $(MAKE) run TEST=usb_phy_hs_reset_chirp_gap_test USB_SPEED=2 SEED=$(SEED); \
	  $(MAKE) run TEST=usb_phy_hs_reset_chirp_fallback_test USB_SPEED=2 SEED=$(SEED); \
	  $(MAKE) run TEST=usb_phy_suspend_resume_gap_test USB_SPEED=0 SEED=$(SEED); \
	  $(MAKE) run TEST=usb_phy_suspend_resume_gap_test USB_SPEED=1 SEED=$(SEED); \
	  $(MAKE) run TEST=usb_phy_suspend_resume_gap_test USB_SPEED=2 SEED=$(SEED); \
	  $(MAKE) run TEST=usb_phy_port_detect_gap_test USB_SPEED=0 SEED=$(SEED); \
	  $(MAKE) run TEST=usb_phy_port_detect_gap_test USB_SPEED=1 SEED=$(SEED); \
	  $(MAKE) run TEST=usb_phy_port_detect_gap_test USB_SPEED=2 SEED=$(SEED); \
	  $(MAKE) run TEST=usb_phy_testmode_hub_gap_test USB_SPEED=2 SEED=$(SEED); \
	  $(MAKE) run TEST=usb_phy_test_j_mode_test USB_SPEED=2 SEED=$(SEED); \
	  $(MAKE) run TEST=usb_phy_test_k_mode_test USB_SPEED=2 SEED=$(SEED); \
	  $(MAKE) run TEST=usb_phy_test_packet_mode_test USB_SPEED=2 SEED=$(SEED); \
	  $(MAKE) run TEST=usb_phy_test_se0_nak_phy_transparent_test USB_SPEED=2 SEED=$(SEED); \
	  $(MAKE) run TEST=usb_phy_test_modes_non_hs_ignored_test USB_SPEED=0 SEED=$(SEED); \
	  $(MAKE) run TEST=usb_phy_test_modes_non_hs_ignored_test USB_SPEED=1 SEED=$(SEED)

clean:
	rm -rf xcelium.d *.log *.history xrun.key 
