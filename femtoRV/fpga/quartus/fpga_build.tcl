package require ::quartus::project
package require ::quartus::flow
set half_div [lindex $quartus(args) 0]
if {![string is integer -strict $half_div] || $half_div < 1 || $half_div > 25000000} {
    error "CPU_HALF_DIV debe ser un entero entre 1 y 25000000."
}
set build_dir [file normalize ../../build/fpga/quartus]
set source_dir [pwd]
file mkdir $build_dir
set generated_sdc [file join $build_dir fpga_top.sdc]
set input [open fpga_top.sdc r]
set constraints [read $input]
close $input
set output [open $generated_sdc w]
puts $output $constraints
close $output

# El proyecto compilado vive en build/. No se reescriben los QSF/QPF fuente.
set input [open fpga_top.qsf r]
set settings [read $input]
close $input
set settings [string map [list \
    ../rtl/ [file normalize ../rtl]/ \
    ../../OpenLane/src/ [file normalize ../../OpenLane/src]/ \
    ../../build/fpga/ [file normalize ../../build/fpga]/ \
    {source pins.tcl} "source [file join $source_dir pins.tcl]"] $settings]
cd $build_dir
project_new fpga_top -overwrite
eval $settings
set_parameter -name CPU_HALF_DIV $half_div
remove_all_global_assignments -name SDC_FILE
set_global_assignment -name SDC_FILE $generated_sdc
execute_flow -compile
project_close

# Quartus puede terminar el flujo con código 0 aun si hay violaciones temporales.
set input [open [file join $build_dir output_files fpga_top.sta.summary] r]
set summary [read $input]
close $input
set slacks [regexp -all -inline {Slack\s*:\s*(-?[0-9.]+)} $summary]
if {[llength $slacks] == 0} {error "No se encontraron resultados de timing."}
foreach {label slack} $slacks {
    if {$slack < 0} {error "No cumple timing: slack=$slack ns; revisar fpga_top.sta.summary."}
}
set input [open [file join $build_dir output_files fpga_top.sta.rpt] r]
set timing_report [read $input]
close $input
foreach category {
    {Illegal Clocks} {Unconstrained Clocks} {Unconstrained Input Ports}
    {Unconstrained Input Port Paths} {Unconstrained Output Ports}
    {Unconstrained Output Port Paths}
} {
    set pattern [format {;\s*%s\s*;\s*([0-9]+)\s*;\s*([0-9]+)} $category]
    if {![regexp $pattern $timing_report matched setup hold] || $setup != 0 || $hold != 0} {
        error "Revisar cobertura temporal: $category no es cero o falta en el informe."
    }
}
