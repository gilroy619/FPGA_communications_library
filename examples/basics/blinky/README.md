# Blinky
Blinking the onboard LED using the built-in 16 MHz clock.

Purpose
--------
Demonstrates:
- Use of the 16 MHz clock signal
- Clocked sequential logic
- Registers and always blocks
- Non-blocking assignments
- LED output  

Hardware
--------
TinyFPGA BX

Connections
-----------
No external connections required.

Operation
---------
The onboard LED toggles every approximately 4.19 seconds, resulting in a complete blink period of approximately 8.39 seconds.

Explanation
-----------
The counter increases by 1 at every positive edge of the 16 MHz clock.

Onboard LED turns on, only when the 26th bit of the counter is 1, as:

onboard_led = counter[26]

Hence, the LED is off for 2^(26) cycles, and on for 2^(26) cycles.

The duration is:

2^26 / 16 MHz = 4.194304 seconds

Build
-----
```
apio build
```

Upload
------
```
apio upload
```
