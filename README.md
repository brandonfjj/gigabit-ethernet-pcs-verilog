# PCS — Physical Coding Sublayer en Verilog (Codificación 8b/10b)

Implementamos y verificamos en RTL la Physical Coding Sublayer de Gigabit Ethernet (IEEE 802.3, Cláusula 36). Este bloque convierte bytes de datos en símbolos de línea codificados en 8b/10b, y viceversa, para permitir transmisión serial confiable, con detección de errores y sincronización de símbolo integradas en el propio código.

## De qué se trata

Un enlace serial de alta velocidad (Ethernet, PCIe, SATA) enfrenta tres problemas que no son obvios a primera vista: cómo distinguir bits consecutivos idénticos sin flancos en la señal, cómo saber dónde empieza cada símbolo dentro del flujo continuo de bits que llega, y cómo detectar errores de transmisión sin el overhead de un CRC por símbolo.

El esquema 8b/10 resuelve los tres a la vez, pues cada byte de 8 bits se mapea a un símbolo de 10 bits elegido para mantener el balance de disparidad (mismo número de 1s y 0s en promedio) y para que ciertos patrones, como el símbolo especial K28.5 ("la coma"), sean imposibles de confundir con datos, sirviendo como ancla de sincronización. El reto de este proyecto fue implementar ese esquema completo en hardware descrito en Verilog, dado que se trabajó en la codificación, decodificación, y la máquina de estados que adquiere y mantiene sincronía sobre un canal que puede fallar.

## Arquitectura

El sistema se divide en tres módulos que se comunican en cadena:

| Módulo | Función |
|---|---|
| **Transmisor** | Codifica bytes de datos a code-groups 8b/10b, maneja disparidad corrida (running disparity) y genera ordered sets especiales (IDLE, `/S/`, `/T/`, `/R/`) para delimitar paquetes. |
| **Sincronizador** | Detecta la coma K28.5 en el flujo entrante, valida code-groups consecutivos y declara `sync_status` cuando el enlace está alineado, con lógica de recuperación ante errores esporádicos sin perder sincronía por completo. |
| **Receptor** | Decodifica 10b → 8b, reconoce comandos especiales (K, S, T, R, IDLE) y ensambla el flujo de datos recibido, detectando el fin de paquete mediante la secuencia `/T/-/R/`. |


## Qué se verificó

Se validó con testbenches dirigidos que cubren:

- Adquisición de sincronía desde `LOSS_OF_SYNC` a partir de la detección de comas consecutivas.
- Recuperación de sincronía ante code-groups inválidos esporádicos, sin caer de inmediato a `LOSS_OF_SYNC`.
- Codificación y decodificación correcta de bytes de datos (round-trip 8b→10b→8b).
- Detección de inicio (`/S/`) y fin de paquete (`/T/-/R/`), incluyendo la secuencia extendida `TRR_EXTEND`.

## Estructura del repo

```
gigabit-ethernet-pcs-verilog/
├── README.md
├── docs/
│   └── Proyecto_Final.pdf              # Enunciado del proyecto
├── src/
│   ├── PCS.v                      # Wrapper de integración
│   ├── transmisor.v
│   ├── transmisor_code_group.v
│   ├── transmisor_ordered_set.v
│   ├── receptor.v
│   ├── sincronizador.v
│   ├── validation_module.v
│   ├── codes.vh
│   └── decode.vh
├── sim/
│   ├── testbench.v
│   ├── tester.v
│   └── ONDAS_GTKWAVE.gtkw
└── Makefile
```

## Cómo correrlo

Requiere [Icarus Verilog](http://iverilog.icarus.com/) y, opcionalmente, [GTKWave](http://gtkwave.sourceforge.net/) para inspeccionar las formas de onda.

```bash
make                              # compila y corre el testbench
gtkwave sim/ONDAS_GTKWAVE.gtkw    # inspecciona las señales
```

## Mi contribución

Desarrollé el módulo **transmisor** (`transmisor.v`, `transmisor_code_group.v`, `transmisor_ordered_set.v`): codificación 8b/10b de bytes a code-groups, manejo de disparidad corrida y generación de ordered sets especiales. También participé en la integración final del sistema completo (`PCS.v`).

## Lo que este proyecto muestra

- Diseño de una máquina de estados finitos con recuperación de errores sobre un canal no confiable.
- Codificación de línea 8b/10b tal como se usa en Gigabit Ethernet real (IEEE 802.3, Cláusula 36).
- Verificación funcional mediante testbenches dirigidos y simulación de formas de onda.
- Integración de módulos desarrollados de forma independiente por distintos miembros de un equipo en un solo sistema coherente.

> **Nota:** Este repositorio corresponde a un proyecto académico. El proyecto fue realizado en equipo; este repositorio documenta mi contribución específica (transmisor) dentro del sistema integrado, y se comparte con fines educativos y de portafolio personal.

## Referencias

- IEEE Std 802.3, Clause 36 — Physical Coding Sublayer (PCS) for 1000BASE-X.
- Widmer, A. X., & Franaszek, P. A. "A DC-Balanced, Partitioned-Block, 8B/10B Transmission Code," IBM Journal of Research and Development, 1983.