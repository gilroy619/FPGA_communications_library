# UART Loopback
Demonstrates a simple UART loopback system on the TinyFPGA BX. Bytes received from an external serial device are passed from the UART receiver to the UART transmitter and echoed back at the same baud rate.

Purpose
--------
Demonstrates:
- Integrating the reusable `uart_rx` and `uart_tx` modules.
- Passing received data between independent UART modules.
- Using an FSM to coordinate reception and retransmission.
- Interfacing the FPGA with an external serial device.

Hardware
--------
- TinyFPGA BX
- Microcontroller, SBC, etc. (Tested on ESP32)

Connections
-----------
| TinyFPGA BX Pin | Connected To                           | Description           |
|-----------------|----------------------------------------|-----------------------|
| J1              | External TX (e.g. ESP32 TX2 / GPIO 17) | Serial data into FPGA |
| H2              | External RX (e.g. ESP32 RX2 / GPIO 16) | Serial data from FPGA |
| GND             | External GND                           | Common ground         |
The FPGA and ESP32 must share a common ground.

Operation
---------
The FPGA is configured for 9600 baud, 8N1 UART communication.

When a byte is received:
1. `uart_rx` assembles the incoming serial frame and asserts `rx_done` for one clock cycle.
2. `top.v` captures the received byte.
3. The controller waits for `uart_tx` to become idle.
4. `tx_start` is pulsed to begin transmission.
5. `uart_tx` sends the same byte back through `uart_tx_pin`.

The result is a simple hardware UART echo:
ESP32 TX ──► FPGA RX ──► UART RX ──► top.v ──► UART TX ──► FPGA TX ──► ESP32 RX

Explanation
-----------
The loopback itself is handled by `top.v`.

### 1. UART Receiver (```uart_rx```)
Receives the serial data from the external device and produces:
- `rx_data` — received byte
- `rx_done` — single-cycle indication that a byte has been received
- `rx_error` — indicates an invalid received frame

### 2. UART Transmitter (```uart_tx```)
Accepts the received byte and serializes it back onto the FPGA TX pin.

The transmitter provides `tx_busy` so that `top.v` can ensure a new transmission is only started when the transmitter is idle.

### 3. Top-Level Loopback FSM (```top.v```)
Contains the small FSM that connects the receiver and transmitter together. It does not implement UART timing itself; that functionality remains inside the reusable UART modules.

ESP32 Test
----------
An ESP32 can be used as a convenient external UART test device.

Connect:  
ESP32 GPIO 17 (TX2) ──► TinyFPGA BX J1 (RX)  
ESP32 GPIO 16 (RX2) ◄── TinyFPGA BX H2 (TX)  
ESP32 GND            ── TinyFPGA BX GND

A simple Arduino sketch can configure `Serial2` for 9600 baud and send characters or strings through the ESP32's TX pin while reading the returned data from its RX pin.

The ESP32 therefore acts as both the **input source** and **receiver of the echoed data**. Typing or sending a character should result in the same character being returned by the FPGA. A working demonstration can be seen in the image below.
![UART Loopback Demo](./images/uart_loopback_demo.jpeg)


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
