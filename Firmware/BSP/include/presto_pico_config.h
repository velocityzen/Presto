#ifndef PRESTO_PICO_CONFIG_H
#define PRESTO_PICO_CONFIG_H

#define PICO_RP2040 0
#define PICO_RP2350 1
#define PICO_ON_DEVICE 1
#define PICO_NO_FLASH 0
#define PICO_USE_SW_SPIN_LOCKS 0

#define LIB_PICO_STDIO_SEMIHOSTING 0
#define LIB_PICO_STDIO_UART 0
#define LIB_PICO_STDIO_USB 1

#include "boards/pimoroni_pico_plus2_w_rp2350.h"

#endif
