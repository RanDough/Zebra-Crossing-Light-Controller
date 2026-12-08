# STM32 Bare-Metal Zebra Crossing Light Controller

A real-time, bare-metal pedestrian crossing control system engineered in **ARM Thumb Assembly** on an **STM32F446RE (ARM Cortex-M4)** microcontroller. Designed without high-level HAL abstractions, the system manages synchronized multi-directional traffic signals, multiplexed 7-segment countdown displays, acoustic alerts and a safety-gated timer reset mechanism.

> **Coursework:** *KIE2010 Microprocessors & Microcontroller* — Department of Electrical Engineering, Universiti Malaya  
> **Author:** Saran Kumar

[![Demo Video](https://img.shields.io/badge/YouTube-Hardware_Demo-red?style=for-the-badge&logo=youtube)](https://youtu.be/AdMRRTx3-2c?si=heLpJ8tY3gag6iy3)

<img width="1280" height="630" alt="telegram-cloud-photo-size-5-6102561899967878623-y" src="https://github.com/user-attachments/assets/23251160-1f65-4d4b-8579-666276648ad3" />

---

## Key Features & Engineering Highlights

* **Bare-Metal ARM Assembly Architecture:** Direct memory-mapped register manipulation (`RCC`, `GPIOA`, `GPIOB`, `GPIOC`) for deterministic execution and minimal memory footprint.
* **6-State Deterministic Finite State Machine (FSM):** Governs transitions across idle, pre-crossing warning, yellow clearance, active crossing, final warning, and reset phases.
* **Anti-Ghosting Display Multiplexing:** Drives four 2-digit common-cathode 7-segment displays simultaneously using time-division multiplexing (2ms per digit) with inter-digit blanking stabilization loops to eliminate LED ghosting.
* **Safety-Gated Timer Reset Logic:** Allows pedestrians to extend the 60-second crossing window back to 60s *only* within the first 30 seconds (`t > 30s`). Late button presses (`t ≤ 30s`) are masked to prevent indefinite traffic starvation.
* **Dual-Rate Acoustic & Visual Alerts:** Generates frequency-modulated square waves via GPIO toggling to drive passive buzzers, escalating from a slow warning pulse to a rapid blink/beep cadence during the final 10 seconds of crossing.

---

## System State Machine

| State | Phase Name | Duration | Vehicle Signal | Pedestrian Signal | 7-Segment Display | Buzzer & Input Logic |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| **0** | `IDLE` | Indefinite | Solid Green | Solid Red | `--` | Buzzers OFF; polls `PC7` for pedestrian request. |
| **1** | `INITIAL_COUNTDOWN` | 15s | Solid Green (15–11s)<br>Blinking Green (10–1s) | Solid Red (15–11s)<br>Blinking Red (10–1s) | `15` → `00` | Visual countdown warning before traffic halt. |
| **2** | `YELLOW_WARNING` | 5s | Solid Yellow | OFF | `--` | Traffic clearance buffer; crossing prohibited. |
| **3** | `CROSSING_ACTIVE` | 50s | Solid Red | Solid Green | `60` → `11` | Slow acoustic pulse; one-time reset active while `t > 30s`. |
| **4** | `CROSSING_BLINKING` | 10s | Blinking Red | Blinking Green | `10` → `00` | Fast acoustic/visual warning; button inputs ignored. |
| **5** | `CROSSING_END` | Immediate | Solid Green | Solid Red | `--` | Resets flags and returns to `IDLE`.|

---

## Hardware Architecture & Pinout

### Bill of Materials
* **Microcontroller:** STMicroelectronics Nucleo-F446RE (STM32F446RET6)
* **Indicators:** 4× Traffic Light Modules (2× Vehicle, 2× Pedestrian — 12 LEDs total)
* **Displays:** 4× 2-Digit Common-Cathode 7-Segment Displays (wired in parallel bus)
* **Audio:** 2× Passive Buzzers driven via NPN transistors (`1kΩ` base resistors)
* **Inputs & Passives:** 2× Tactile Push Buttons, `220Ω` current-limiting resistors, `10kΩ` pull-down resistors

### GPIO Register Mapping

| Peripheral | STM32 Pin(s) | Mode / Configuration | Function |
| :--- | :--- | :--- | :--- |
| **Pedestrian Push Buttons (L/R)** | `PC7` | Input (`GPIOC_PUPDR` Pull-Down) | Triggers crossing sequence / conditional reset |
| **Vehicle Traffic Lights (Dir 1 & 2)** | `PA5`, `PA6`, `PA7` | Push-Pull Output (`GPIOA_ODR`) | Red (`PA5`), Yellow (`PA6`), Green (`PA7`) |
| **Pedestrian Signals (L/R)** | `PA5`, `PA7` | Push-Pull Output (`GPIOA_ODR`) | Green (`PA5`), Red (`PA7`) — hardware-inverted sync |
| **7-Segment Data Bus (A–G)** | `PC0` – `PC6` | Push-Pull Output (`GPIOC_ODR`) | Lookup-table (`Digit_Table`) segment bitmasks |
| **7-Segment Digit Select** | `PC8`, `PC9` | Push-Pull Output (`GPIOC_ODR`) | Tens (`PC8`) and Ones (`PC9`) multiplex switching |
| **Acoustic Buzzers (L/R)** | `PB6` | Push-Pull Output (`GPIOB_ODR`) | Software-generated PWM square-wave tones |

---
## Documentation

A more detailed version of the project is available in the [Complete Report](Report.pdf).

## License

MIT License - see LICENSE file for details
