package require ::quartus::project
package require ::quartus::flow
set variant [file normalize [file join [file dirname [info script]] ..]]
set root [file dirname $variant]
set shared [file join $variant rtl shared]
set build [file join $root build memoria_v4 quartus]
file mkdir $build
cd $build
project_new memoria_v4 -overwrite
set_global_assignment -name FAMILY "Cyclone IV E"
set_global_assignment -name DEVICE EP4CE10E22C8
set_global_assignment -name TOP_LEVEL_ENTITY femto_flash_irq_top
set_global_assignment -name PROJECT_OUTPUT_DIRECTORY output_files
set_global_assignment -name NUM_PARALLEL_PROCESSORS 2
set_global_assignment -name RESERVE_ALL_UNUSED_PINS_WEAK_PULLUP "AS INPUT TRI-STATED"
set_global_assignment -name VERILOG_MACRO "FPGA_M9K=1"
foreach name {M9KMacros RegisterFiles SmallDataMemories femto_flash_irq_top FemtoFlashSoc FlashFirmwareLoader BootReporter FirmwareImage peripheral_uart_rx_tx_irq Unified_SPI_Controller femtorv32_quark_un_irq} {
 set_global_assignment -name VERILOG_FILE [file join $variant rtl $name.v]
}
foreach name {Clock22m5 FlashTestSPI ResetSynchronizer SevenSegmentDisplay UartActivityLED MappedDataMemory DataRAM uart} {
 set_global_assignment -name VERILOG_FILE [file join $shared $name.v]
}
set input [open [file join $root build memoria_v4 image_blocks.txt] r]
set blocks [string trim [read $input]]
close $input
if {![string is integer -strict $blocks] || $blocks<1 || $blocks>256} {error "Invalid firmware size"}
set_parameter -name IMAGE_BLOCKS $blocks
set_parameter -name IMAGE_FILE [file join $root build memoria_v4 firmware_blocks.hex]
set_global_assignment -name SDC_FILE [file join $variant quartus femto_flash_irq.sdc]
source [file join $variant quartus pins.tcl]
execute_flow -compile
project_close
set input [open output_files/memoria_v4.sta.summary r]
set summary [read $input]
close $input
set slacks [regexp -all -inline {Slack\s*:\s*(-?[0-9.]+)} $summary]
if {[llength $slacks]==0} {error "Faltan resultados de timing"}
foreach {label slack} $slacks {if {$slack<0} {error "No cumple timing: $slack ns"}}

set input [open output_files/memoria_v4.sta.rpt r]
set report [read $input]
close $input
foreach category {{Illegal Clocks} {Unconstrained Clocks} {Unconstrained Input Ports} {Unconstrained Input Port Paths} {Unconstrained Output Ports} {Unconstrained Output Port Paths}} {
 set pattern [format {;\s*%s\s*;\s*([0-9]+)\s*;\s*([0-9]+)} $category]
 if {![regexp $pattern $report matched setup hold] || $setup!=0 || $hold!=0} {
  error "Cobertura temporal incompleta: $category"
 }
}
