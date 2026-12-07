package require ::quartus::project
package require ::quartus::flow
set step_ms [lindex $quartus(args) 0]
if {![string is integer -strict $step_ms] || $step_ms<1 || $step_ms>1000} {
    error "STEP_MS debe ser un entero entre 1 y 1000."
}
set source_dir [pwd]
set build_dir [file normalize ../../build/cpu_debug/quartus]
file mkdir $build_dir
set input [open cpu_debug.qsf r]
set settings [read $input]
close $input
set settings [string map [list \
    ../rtl/ [file normalize ../rtl]/ \
    ../../OpenLane/src/ [file normalize ../../OpenLane/src]/ \
    ../../build/cpu_debug/ [file normalize ../../build/cpu_debug]/ \
    {source pins.tcl} "source [file join $source_dir pins.tcl]"] $settings]
cd $build_dir
project_new cpu_debug -overwrite
eval $settings
set_parameter -name STEP_CYCLES [expr {25000*$step_ms}]
remove_all_global_assignments -name SDC_FILE
set_global_assignment -name SDC_FILE [file join $source_dir cpu_debug.sdc]
execute_flow -compile
project_close

# No aceptar un .sof sin cierre temporal y cobertura de los dos dominios.
set input [open [file join $build_dir output_files cpu_debug.sta.summary] r]
set summary [read $input]
close $input
set slacks [regexp -all -inline {Slack\s*:\s*(-?[0-9.]+)} $summary]
if {[llength $slacks]==0} {error "Falta resumen de timing."}
foreach {label slack} $slacks {
    if {$slack<0} {error "No cumple timing: $slack ns."}
}
set input [open [file join $build_dir output_files cpu_debug.sta.rpt] r]
set report [read $input]
close $input
foreach category {
    {Illegal Clocks} {Unconstrained Clocks} {Unconstrained Input Ports}
    {Unconstrained Input Port Paths} {Unconstrained Output Ports}
    {Unconstrained Output Port Paths}
} {
    set pattern [format {;\s*%s\s*;\s*([0-9]+)\s*;\s*([0-9]+)} $category]
    if {![regexp $pattern $report matched setup hold] || $setup!=0 || $hold!=0} {
        error "Falta cobertura temporal: $category."
    }
}
