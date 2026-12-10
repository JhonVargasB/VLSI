package require ::quartus::project
package require ::quartus::flow
set variant [file normalize [file join [file dirname [info script]] ..]]
set root [file dirname $variant]
set shared [file join $variant rtl shared]
set target $env(FEMTO23_TARGET)
set ram_test [expr {$target eq "programmer_test"}]
if {$ram_test} {set target programmer}
if {$target eq "probe"} {set project sram23k256_probe;set top sram23k256_probe_top;set sdc probe.sdc} elseif {$target eq "programmer"} {set project flash_programmer_v4;set top flash_programmer_top;set sdc programmer.sdc} else {set project femto_23k256_v4;set top femto_23k256_top;set sdc femto_flash_irq.sdc}
if {$ram_test} {append project _ram_test}
set image_dir [file join $root build femto_23k256_v4]
if {$ram_test} {set image_dir [file join $image_dir ram_test]}
set build [file join $root build $project quartus]
file mkdir $build
cd $build
project_new $project -overwrite
set_global_assignment -name VERILOG_MACRO "FPGA_M9K=1"
set_global_assignment -name FAMILY "Cyclone IV E"
set_global_assignment -name DEVICE EP4CE10E22C8
set_global_assignment -name TOP_LEVEL_ENTITY $top
set_global_assignment -name PROJECT_OUTPUT_DIRECTORY output_files
set_global_assignment -name NUM_PARALLEL_PROCESSORS 2
set_global_assignment -name RESERVE_ALL_UNUSED_PINS_WEAK_PULLUP "AS INPUT TRI-STATED"
foreach source [glob [file join $variant rtl *.v]] {set_global_assignment -name VERILOG_FILE $source}
foreach source [glob [file join $shared *.v]] {set_global_assignment -name VERILOG_FILE $source}
if {$target eq "programmer"} {
 set input [open [file join $image_dir image_blocks.txt] r]
 set blocks [string trim [read $input]]
 close $input
 if {![string is integer -strict $blocks] || $blocks<1 || $blocks>256} {error "Invalid firmware size"}
 set_parameter -name IMAGE_BLOCKS $blocks
 set_parameter -name IMAGE_FILE [file join $image_dir firmware_blocks.hex]
}
set_global_assignment -name SDC_FILE [file join $variant quartus $sdc]
source [file join $variant quartus pins.tcl]
execute_flow -compile
project_close
set input [open output_files/${project}.sta.summary r]
set summary [read $input]
close $input
set slacks [regexp -all -inline {Slack\s*:\s*(-?[0-9.]+)} $summary]
if {[llength $slacks]==0} {error "Faltan resultados de timing"}
foreach {label slack} $slacks {if {$slack<0} {error "No cumple timing: $slack ns"}}

set input [open output_files/${project}.sta.rpt r]
set report [read $input]
close $input
foreach category {{Illegal Clocks} {Unconstrained Clocks} {Unconstrained Input Ports} {Unconstrained Input Port Paths} {Unconstrained Output Ports} {Unconstrained Output Port Paths}} {
 set pattern [format {;\s*%s\s*;\s*([0-9]+)\s*;\s*([0-9]+)} $category]
 if {![regexp $pattern $report matched setup hold] || $setup!=0 || $hold!=0} {
  error "Cobertura temporal incompleta: $category"
 }
}
