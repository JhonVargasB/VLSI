# Causa confirmada del carácter extra después del prompt

La captura física muestra femto_23k256_v5.sof. La salida UART indica CALC 23K256 IRQ, que pertenece al firmware base. Son mapas de memoria distintos.

El firmware base usa RX_BYTE=0x10000, RX_READY=0x10004 y DEC_BUFFER=0x10040. En hardware V5 la ventana 0x0001xxxx es una pila interna de sólo 64 bytes: 0x10040 vuelve a 0x10000. Al convertir 15 en decimal, se escribe ASCII 5 sobre RX_BYTE y ASCII 1 sobre RX_READY. Como RX_READY queda distinto de cero, getchar considera que llegó otro dato y transmite el 5 después del prompt. En 105, ASCII 0 también es distinto de cero y provoca lo mismo.

Se reprodujo el fallo exacto mediante sim/layout_mismatch_tb.v: firmware base sobre hardware V5 produce '= 15\n> 5'. El firmware V5 sobre el mismo hardware produce '= 15\n> ' sin datos adicionales. Los dos casos pasaron sus comprobaciones.

Solución para V5: cargar entrega_23k256/flash_programmer_v5.sof, esperar FLASH READY (display600D), y después cargar entrega_23k256/femto_23k256_v5.sof. La identificación del firmware correcto es CALC V5 SPI IRQ. El firmware V5 coloca buzón y buffer decimal en 0x00410000 y 0x00410020, y SP=0x10040.

No se cambió el RTL ni se programó hardware durante este diagnóstico. La Pico detectó correctamente un byte sobrante y no debe ignorarlo.
