# GTKWave

make sim_gtkwave genera calculator.fst. make wave muestra CPU, registros, IRQ y los buses. make wave_programmer muestra el cargador Flash. make wave_ram muestra sólo la configuración inicial de 23K256.

runtime_selected=0: programador separado de Flash. runtime_selected=1 y cpu_resetn=0: configuración 01 40 / 05. cpu_resetn=1: el programa ASM empieza con Hola mundo y ejecuta la calculadora. La configuración no recorre la RAM.

Los estados de CPU y del controlador SPI pertenecen a módulos distintos. En las variantes síncronas, observe_* representa el valor escrito en el banco, sin puertos de lectura adicionales. Los tiempos de las vistas corresponden a esta captura.
