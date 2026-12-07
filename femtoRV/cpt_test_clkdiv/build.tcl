package require ::quartus::project
package require ::quartus::flow
set cpu_hz [lindex $quartus(args) 0]
if {![string is integer -strict $cpu_hz] || $cpu_hz<1 || $cpu_hz>1000} {
    error "CPU_HZ debe ser un entero entre 1 y 1000."
}
set source_dir [pwd]
set build_dir [file normalize ../build/cpt_test_clkdiv/quartus]
file mkdir $build_dir
set input [open cpt_test_clkdiv.qsf r]
set settings [read $input]
close $input
set rewritten ""
foreach line [split $settings \n] {
    if {[regexp {^set_global_assignment -name (VERILOG_FILE|SDC_FILE) (.+)$} $line matched name file]} {
        append rewritten [list set_global_assignment -name $name [file normalize [file join $source_dir $file]]] \n
    } elseif {[string match {set_global_assignment -name PROJECT_OUTPUT_DIRECTORY *} $line]} {
        append rewritten [list set_global_assignment -name PROJECT_OUTPUT_DIRECTORY output_files] \n
    } elseif {[string match {set_parameter -name PROGRAM_FILE *} $line]} {
        append rewritten [list set_parameter -name PROGRAM_FILE [file normalize ../build/cpt_test_clkdiv/program_words.hex]] \n
    } elseif {$line eq "source pins.tcl"} {
        append rewritten [list source [file join $source_dir pins.tcl]] \n
    } else {append rewritten $line \n}
}
cd $build_dir
project_new cpt_test_clkdiv -overwrite
eval $rewritten
set_parameter -name CPU_HALF_DIV [expr {25000000/$cpu_hz}]
execute_flow -compile
project_close

# No aceptar un .sof sin cierre temporal y cobertura de los dos dominios.
set input [open [file join $build_dir output_files cpt_test_clkdiv.sta.summary] r]
set summary [read $input]
close $input
set slacks [regexp -all -inline {Slack\s*:\s*(-?[0-9.]+)} $summary]
if {[llength $slacks]==0} {error "Falta resumen de timing."}
foreach {label slack} $slacks {
    if {$slack<0} {error "No cumple timing: $slack ns."}
}
set input [open [file join $build_dir output_files cpt_test_clkdiv.sta.rpt] r]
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
