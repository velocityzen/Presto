#ifndef PRESTO_BSP_H
#define PRESTO_BSP_H

#include <stdbool.h>
#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

typedef struct {
    uint16_t x;
    uint16_t y;
    uint8_t pressure;
    bool isTouching;
} PrestoTouchPoint;

void presto_init(void);
uint16_t presto_display_width(void);
uint16_t presto_display_height(void);
uint8_t presto_led_count(void);
void presto_display_fill_rgb565(uint16_t color);
uint16_t *presto_framebuffer(void);
void presto_backlight_set(uint8_t value);
void presto_led_set_all_rgb(uint8_t red, uint8_t green, uint8_t blue);
void presto_led_set_rgb(uint8_t index, uint8_t red, uint8_t green, uint8_t blue);
PrestoTouchPoint presto_touch_read(void);
void presto_speaker_tone(uint32_t frequency_hz, uint32_t duration_ms);
void presto_delay_ms(uint32_t duration_ms);
void presto_debug_write(const char *message, uint32_t length);
void presto_debug_write_line(const char *message, uint32_t length);
int32_t presto_wifi_init(void);
void presto_wifi_poll(void);
int32_t presto_wifi_connect(const char *ssid, const char *password, uint32_t timeout_ms);
int32_t presto_wifi_link_status(void);
void presto_wifi_log_up_status(void);

#ifdef __cplusplus
}
#endif

#endif
