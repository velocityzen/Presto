#include "PrestoBSP.h"

#include <stdio.h>
#include <string.h>

#include "hardware/timer.h"
#include "pico/error.h"
#include "pico/time.h"

extern "C" {
#include "cyw43.h"
#include "lwip/ip4_addr.h"
#include "lwip/netif.h"
}

#include "drivers/st7701/st7701.hpp"
#include "drivers/plasma/ws2812.hpp"

#include "pimoroni_compat.hpp"

extern "C" {
int cyw43_arch_init(void);
void cyw43_arch_enable_sta_mode(void);
void cyw43_arch_poll(void);
int cyw43_arch_wifi_connect_async(const char *ssid, const char *pw, uint32_t auth);
}

namespace {

constexpr uint16_t kDisplayWidth = 240;
constexpr uint16_t kDisplayHeight = 240;
constexpr uint8_t kLEDCount = 7;

constexpr uint kBacklightPin = 45;
constexpr uint kDisplayClockPin = 26;
constexpr uint kDisplayChipSelectPin = 28;
constexpr uint kDisplayDataPin = 27;
constexpr uint kDisplayDataStartPin = 1;

constexpr uint kLEDDataPin = 33;

constexpr uint kSpeakerPin = 43;

constexpr uint kTouchInterruptPin = 32;
constexpr uint kTouchSDAPin = 30;
constexpr uint kTouchSCLPin = 31;
constexpr uint8_t kTouchAddress = 0x48;
constexpr uint kTouchScale = 2;
constexpr uint32_t kWiFiAuthOpen = 0;
constexpr uint32_t kWiFiAuthWPA2AESPSK = 0x00400004;
constexpr int kWiFiStationInterface = 0;
constexpr size_t kWiFiSSIDCapacity = 33;
constexpr size_t kWiFiPasswordCapacity = 65;
constexpr int32_t kWiFiLinkDown = 0;
constexpr int32_t kWiFiLinkJoin = 1;
constexpr int32_t kWiFiLinkNoIP = 2;
constexpr int32_t kWiFiLinkUp = 3;
constexpr int32_t kWiFiLinkFail = -1;
constexpr int32_t kWiFiLinkNoNetwork = -2;
constexpr int32_t kWiFiLinkBadAuth = -3;
constexpr int32_t kWiFiConnectTimeout = -20;

alignas(4) uint16_t gFramebuffer[kDisplayWidth * kDisplayHeight] = {};
alignas(4) plasma::WS2812::RGB gLEDBuffer[kLEDCount] = {};

bool gInitialized = false;
bool gWiFiInitialized = false;
bool gWiFiConnectPending = false;
int32_t gWiFiLinkStatus = kWiFiLinkDown;
absolute_time_t gWiFiConnectDeadline = nil_time;
char gWiFiSSID[kWiFiSSIDCapacity] = {};
char gWiFiPassword[kWiFiPasswordCapacity] = {};
pimoroni::ST7701 *gDisplay = nullptr;
plasma::WS2812 *gLEDs = nullptr;
uint gSpeakerSlice = 0;

void init_touch() {
    i2c_init(i2c1, 400000);
    gpio_set_function(kTouchSDAPin, GPIO_FUNC_I2C);
    gpio_set_function(kTouchSCLPin, GPIO_FUNC_I2C);
    gpio_pull_up(kTouchSDAPin);
    gpio_pull_up(kTouchSCLPin);

    gpio_init(kTouchInterruptPin);
    gpio_set_dir(kTouchInterruptPin, GPIO_IN);
    gpio_pull_up(kTouchInterruptPin);
}

void init_speaker() {
    gpio_set_function(kSpeakerPin, GPIO_FUNC_PWM);
    gSpeakerSlice = pwm_gpio_to_slice_num(kSpeakerPin);
    pwm_set_enabled(gSpeakerSlice, true);
}

void fill_framebuffer(uint16_t color) {
    for (uint32_t index = 0; index < (kDisplayWidth * kDisplayHeight); ++index) {
        gFramebuffer[index] = color;
    }
}

void update_leds() {
    if (gLEDs != nullptr) {
        gLEDs->update(true);
    }
}

void silence_speaker() {
    pwm_set_gpio_level(kSpeakerPin, 0);
}

int32_t read_wifi_link_status() {
    if (!gWiFiInitialized) {
        return kWiFiLinkDown;
    }

    return cyw43_tcpip_link_status(&cyw43_state, kWiFiStationInterface);
}

const char *wifi_link_status_name(int32_t status) {
    switch (status) {
    case kWiFiLinkJoin:
        return "CYW43_LINK_JOIN";
    case kWiFiLinkNoIP:
        return "CYW43_LINK_NOIP";
    case kWiFiLinkUp:
        return "CYW43_LINK_UP";
    case kWiFiLinkFail:
        return "CYW43_LINK_FAIL";
    case kWiFiLinkNoNetwork:
        return "CYW43_LINK_NONET";
    case kWiFiLinkBadAuth:
        return "CYW43_LINK_BADAUTH";
    case kWiFiConnectTimeout:
        return "CONNECT_TIMEOUT";
    default:
        return "CYW43_LINK_DOWN";
    }
}

const char *wifi_connect_result_name(int32_t result) {
    switch (result) {
    case PICO_OK:
        return "PICO_OK";
    case PICO_ERROR_GENERIC:
        return "PICO_ERROR_GENERIC";
    case PICO_ERROR_TIMEOUT:
        return "PICO_ERROR_TIMEOUT";
    case PICO_ERROR_NOT_PERMITTED:
        return "PICO_ERROR_NOT_PERMITTED";
    case PICO_ERROR_INVALID_ARG:
        return "PICO_ERROR_INVALID_ARG";
    case PICO_ERROR_IO:
        return "PICO_ERROR_IO";
    case PICO_ERROR_BADAUTH:
        return "PICO_ERROR_BADAUTH";
    case PICO_ERROR_CONNECT_FAILED:
        return "PICO_ERROR_CONNECT_FAILED";
    default:
        return "PICO_ERROR_UNKNOWN";
    }
}

void log_wifi_connect_diagnostics(int32_t connect_result, int32_t link_status) {
    printf(
        "WIFI CONNECT RESULT %ld %s, LINK %ld %s\n",
        static_cast<long>(connect_result),
        wifi_connect_result_name(connect_result),
        static_cast<long>(link_status),
        wifi_link_status_name(link_status)
    );
    fflush(stdout);
}

void log_wifi_up_status() {
    if (!gWiFiInitialized) {
        printf("WIFI UP\n");
        fflush(stdout);
        return;
    }

    char ip_buffer[16] = {0};
    const ip4_addr_t *address = netif_ip4_addr(&cyw43_state.netif[kWiFiStationInterface]);
    if (address != nullptr && ip4addr_ntoa_r(address, ip_buffer, sizeof(ip_buffer)) != nullptr) {
        printf("WIFI UP %s\n", ip_buffer);
    } else {
        printf("WIFI UP\n");
    }
    fflush(stdout);
}

int32_t wifi_connect_result_for_link_status(int32_t link_status) {
    switch (link_status) {
    case kWiFiLinkBadAuth:
        return PICO_ERROR_BADAUTH;
    case kWiFiLinkNoNetwork:
    case kWiFiLinkFail:
        return PICO_ERROR_CONNECT_FAILED;
    case kWiFiConnectTimeout:
        return PICO_ERROR_TIMEOUT;
    default:
        return PICO_ERROR_GENERIC;
    }
}

void clear_wifi_connect_state() {
    gWiFiConnectPending = false;
    gWiFiConnectDeadline = nil_time;
}

bool copy_wifi_credential(const char *source, char *destination, size_t capacity) {
    if (source == nullptr) {
        destination[0] = '\0';
        return true;
    }

    const size_t length = strnlen(source, capacity);
    if (length >= capacity) {
        destination[0] = '\0';
        return false;
    }

    memcpy(destination, source, length);
    destination[length] = '\0';
    return true;
}

void update_wifi_connection_state() {
    const int32_t observed_link_status = read_wifi_link_status();
    if (!gWiFiConnectPending) {
        gWiFiLinkStatus = observed_link_status;
        return;
    }

    if (observed_link_status == kWiFiLinkUp) {
        clear_wifi_connect_state();
        gWiFiLinkStatus = kWiFiLinkUp;
        return;
    }

    if (observed_link_status == kWiFiLinkBadAuth || observed_link_status == kWiFiLinkNoNetwork
        || observed_link_status == kWiFiLinkFail) {
        clear_wifi_connect_state();
        gWiFiLinkStatus = observed_link_status;
        log_wifi_connect_diagnostics(
            wifi_connect_result_for_link_status(observed_link_status),
            gWiFiLinkStatus
        );
        return;
    }

    if (time_reached(gWiFiConnectDeadline)) {
        clear_wifi_connect_state();
        gWiFiLinkStatus = kWiFiConnectTimeout;
        log_wifi_connect_diagnostics(
            PICO_ERROR_TIMEOUT,
            observed_link_status == kWiFiLinkDown ? kWiFiLinkJoin : observed_link_status
        );
        return;
    }

    if (observed_link_status == kWiFiLinkNoIP) {
        gWiFiLinkStatus = kWiFiLinkNoIP;
        return;
    }

    gWiFiLinkStatus = kWiFiLinkJoin;
}

void set_speaker_frequency(uint32_t frequency_hz) {
    if (frequency_hz == 0) {
        silence_speaker();
        return;
    }

    const uint32_t clock_hz = clock_get_hz(clk_sys);
    uint32_t divider16 = clock_hz / frequency_hz / 4096;
    if (divider16 < 16) {
        divider16 = 16;
    }

    uint32_t wrap = (clock_hz * 16) / divider16 / frequency_hz;
    if (wrap == 0) {
        wrap = 1;
    }
    wrap -= 1;

    pwm_set_clkdiv_int_frac(gSpeakerSlice, divider16 / 16, divider16 & 0x0F);
    pwm_set_wrap(gSpeakerSlice, wrap);
    pwm_set_gpio_level(kSpeakerPin, wrap / 2);
}

PrestoTouchPoint read_touch() {
    PrestoTouchPoint point = {0, 0, 0, false};

    if (gpio_get(kTouchInterruptPin)) {
        return point;
    }

    uint8_t reg = 0x00;
    uint8_t buffer[15] = {0};

    const int write_result = i2c_write_blocking(i2c1, kTouchAddress, &reg, 1, true);
    if (write_result < 0) {
        return point;
    }

    const int read_result = i2c_read_blocking(i2c1, kTouchAddress, buffer, sizeof(buffer), false);
    if (read_result < 0) {
        return point;
    }

    const uint8_t touches = buffer[2] & 0x0F;
    if (touches == 0) {
        return point;
    }

    const uint8_t *data = &buffer[3];
    const uint8_t event = data[0] >> 6;
    const bool touching = event != 0b01 && event != 0b11;

    if (!touching) {
        return point;
    }

    const uint16_t raw_x = static_cast<uint16_t>(((data[0] & 0x0F) << 8) | data[1]);
    const uint16_t raw_y = static_cast<uint16_t>(((data[2] & 0x0F) << 8) | data[3]);

    point.x = raw_x / kTouchScale;
    point.y = raw_y / kTouchScale;
    point.pressure = 255;
    point.isTouching = true;
    return point;
}

} // namespace

extern "C" {

void presto_init(void) {
    if (gInitialized) {
        return;
    }

    // Keep the RP2350 at the SDK default clock; CYW43 startup is unreliable when overclocked.
    stdio_init_all();
    sleep_ms(1500);

    gpio_init(kDisplayChipSelectPin);
    gpio_put(kDisplayChipSelectPin, 1);
    gpio_set_dir(kDisplayChipSelectPin, GPIO_OUT);

    gDisplay = new pimoroni::ST7701(
        kDisplayWidth,
        kDisplayHeight,
        pimoroni::ROTATE_0,
        pimoroni::SPIPins{
            spi1,
            kDisplayChipSelectPin,
            kDisplayClockPin,
            kDisplayDataPin,
            pimoroni::PIN_UNUSED,
            pimoroni::PIN_UNUSED,
            kBacklightPin,
        },
        gFramebuffer,
        nullptr,
        kDisplayDataStartPin
    );

    fill_framebuffer(0);
    gDisplay->init();

    gLEDs = new plasma::WS2812(
        kLEDCount,
        pio0,
        3,
        kLEDDataPin,
        plasma::WS2812::DEFAULT_SERIAL_FREQ,
        false,
        plasma::WS2812::COLOR_ORDER::GRB,
        gLEDBuffer
    );
    gLEDs->clear();
    update_leds();

    init_touch();
    init_speaker();
    silence_speaker();

    gInitialized = true;
}

uint16_t presto_display_width(void) {
    return kDisplayWidth;
}

uint16_t presto_display_height(void) {
    return kDisplayHeight;
}

uint8_t presto_led_count(void) {
    return kLEDCount;
}

void presto_display_fill_rgb565(uint16_t color) {
    if (!gInitialized) {
        presto_init();
    }

    fill_framebuffer(color);
}

uint16_t *presto_framebuffer(void) {
    return gFramebuffer;
}

void presto_backlight_set(uint8_t value) {
    if (!gInitialized) {
        presto_init();
    }

    gDisplay->set_backlight(value);
}

void presto_led_set_all_rgb(uint8_t red, uint8_t green, uint8_t blue) {
    if (!gInitialized) {
        presto_init();
    }

    for (uint8_t index = 0; index < kLEDCount; ++index) {
        gLEDs->set_rgb(index, red, green, blue);
    }
    update_leds();
}

void presto_led_set_rgb(uint8_t index, uint8_t red, uint8_t green, uint8_t blue) {
    if (!gInitialized) {
        presto_init();
    }

    if (index >= kLEDCount) {
        return;
    }

    gLEDs->set_rgb(index, red, green, blue);
    update_leds();
}

PrestoTouchPoint presto_touch_read(void) {
    if (!gInitialized) {
        presto_init();
    }

    return read_touch();
}

void presto_speaker_tone(uint32_t frequency_hz, uint32_t duration_ms) {
    if (!gInitialized) {
        presto_init();
    }

    set_speaker_frequency(frequency_hz);
    sleep_ms(duration_ms);
    silence_speaker();
}

void presto_delay_ms(uint32_t duration_ms) {
    sleep_ms(duration_ms);
}

void presto_debug_write(const char *message, uint32_t length) {
    if (message == nullptr || length == 0) {
        return;
    }

    fwrite(message, 1, length, stdout);
    fflush(stdout);
}

void presto_debug_write_line(const char *message, uint32_t length) {
    presto_debug_write(message, length);
    fputc('\n', stdout);
    fflush(stdout);
}

int32_t presto_wifi_init(void) {
    if (gWiFiInitialized) {
        return 0;
    }

    const int init_result = cyw43_arch_init();
    if (init_result != 0) {
        return init_result;
    }

    cyw43_arch_enable_sta_mode();
    gWiFiInitialized = true;
    gWiFiLinkStatus = kWiFiLinkDown;
    return 0;
}

void presto_wifi_poll(void) {
    if (gWiFiInitialized) {
        cyw43_arch_poll();
        update_wifi_connection_state();
    }
}

int32_t presto_wifi_connect(const char *ssid, const char *password, uint32_t timeout_ms) {
    if (ssid == nullptr || ssid[0] == '\0') {
        clear_wifi_connect_state();
        gWiFiSSID[0] = '\0';
        gWiFiPassword[0] = '\0';
        return kWiFiLinkDown;
    }

    const int init_result = presto_wifi_init();
    if (init_result != 0) {
        clear_wifi_connect_state();
        gWiFiLinkStatus = kWiFiLinkFail;
        log_wifi_connect_diagnostics(init_result, gWiFiLinkStatus);
        return gWiFiLinkStatus;
    }

    // Reassert STA mode on each connect attempt in case the interface bit was dropped.
    cyw43_arch_enable_sta_mode();

    if (!copy_wifi_credential(ssid, gWiFiSSID, sizeof(gWiFiSSID))
        || !copy_wifi_credential(password, gWiFiPassword, sizeof(gWiFiPassword))) {
        clear_wifi_connect_state();
        gWiFiLinkStatus = kWiFiLinkFail;
        log_wifi_connect_diagnostics(PICO_ERROR_INVALID_ARG, gWiFiLinkStatus);
        return gWiFiLinkStatus;
    }

    const char *passphrase = gWiFiPassword[0] != '\0' ? gWiFiPassword : nullptr;
    const uint32_t auth = passphrase == nullptr ? kWiFiAuthOpen : kWiFiAuthWPA2AESPSK;

    const int connect_result = cyw43_arch_wifi_connect_async(
        gWiFiSSID,
        passphrase,
        auth
    );

    if (connect_result == PICO_OK) {
        gWiFiConnectPending = true;
        gWiFiConnectDeadline = make_timeout_time_ms(timeout_ms);
        gWiFiLinkStatus = kWiFiLinkJoin;
    } else if (connect_result == kWiFiLinkBadAuth || connect_result == -7) {
        clear_wifi_connect_state();
        gWiFiLinkStatus = kWiFiLinkBadAuth;
    } else if (connect_result == kWiFiLinkNoNetwork) {
        clear_wifi_connect_state();
        gWiFiLinkStatus = kWiFiLinkNoNetwork;
    } else {
        clear_wifi_connect_state();
        gWiFiLinkStatus = kWiFiLinkFail;
    }

    if (connect_result != PICO_OK) {
        log_wifi_connect_diagnostics(connect_result, gWiFiLinkStatus);
    }
    return gWiFiLinkStatus;
}

int32_t presto_wifi_link_status(void) {
    update_wifi_connection_state();
    return gWiFiLinkStatus;
}

void presto_wifi_log_up_status(void) {
    log_wifi_up_status();
}

} // extern "C"
