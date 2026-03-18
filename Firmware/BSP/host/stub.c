#include "../include/PrestoBSP.h"

#if !defined(__arm__) && !defined(__thumb__)

static uint16_t g_presto_host_framebuffer[240 * 240];

void presto_init(void) {}

uint16_t presto_display_width(void) {
    return 240;
}

uint16_t presto_display_height(void) {
    return 240;
}

uint8_t presto_led_count(void) {
    return 7;
}

void presto_display_fill_rgb565(uint16_t color) {
    for (unsigned long index = 0; index < (sizeof(g_presto_host_framebuffer) / sizeof(uint16_t));
         ++index) {
        g_presto_host_framebuffer[index] = color;
    }
}

uint16_t *presto_framebuffer(void) {
    return g_presto_host_framebuffer;
}

void presto_backlight_set(uint8_t value) {
    (void)value;
}

void presto_led_set_all_rgb(uint8_t red, uint8_t green, uint8_t blue) {
    (void)red;
    (void)green;
    (void)blue;
}

void presto_led_set_rgb(uint8_t index, uint8_t red, uint8_t green, uint8_t blue) {
    (void)index;
    (void)red;
    (void)green;
    (void)blue;
}

PrestoTouchPoint presto_touch_read(void) {
    PrestoTouchPoint point = {0, 0, 0, false};
    return point;
}

void presto_speaker_tone(uint32_t frequency_hz, uint32_t duration_ms) {
    (void)frequency_hz;
    (void)duration_ms;
}

void presto_delay_ms(uint32_t duration_ms) {
    (void)duration_ms;
}

void presto_debug_write(const char *message, uint32_t length) {
    (void)message;
    (void)length;
}

void presto_debug_write_line(const char *message, uint32_t length) {
    (void)message;
    (void)length;
}

int32_t presto_wifi_init(void) {
    return 0;
}

void presto_wifi_poll(void) {}

int32_t presto_wifi_connect(const char *ssid, const char *password, uint32_t timeout_ms) {
    (void)ssid;
    (void)password;
    (void)timeout_ms;
    return 0;
}

int32_t presto_wifi_link_status(void) {
    return 0;
}

void presto_wifi_log_up_status(void) {}

#else

int presto_bsp_host_stub_placeholder = 0;

#endif
