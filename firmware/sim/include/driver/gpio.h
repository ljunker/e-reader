#pragma once
// (simulator) pad holds and light-sleep wake-up pins only matter on the chip: no-ops.
typedef int gpio_num_t;
typedef int esp_err_t;
static inline esp_err_t gpio_hold_en(gpio_num_t) { return 0; }
static inline esp_err_t gpio_hold_dis(gpio_num_t) { return 0; }
static inline void gpio_deep_sleep_hold_en(void) {}
static inline void gpio_deep_sleep_hold_dis(void) {}
typedef enum { GPIO_INTR_DISABLE = 0, GPIO_INTR_LOW_LEVEL = 4, GPIO_INTR_HIGH_LEVEL = 5 } gpio_int_type_t;
static inline esp_err_t gpio_wakeup_enable(gpio_num_t, gpio_int_type_t) { return 0; }
static inline esp_err_t gpio_wakeup_disable(gpio_num_t) { return 0; }
