# FPGA Communications Library
A collection of reusable Verilog modules, testbenches, and hardware validation projects developed while learning and working with FPGA-based digital design.

The primary goal of this repository is to provide well-documented implementations of commonly used digital design building blocks and communication interfaces. Each module is designed to be easy to understand, simulate, modify, and integrate into larger FPGA projects.

Modules and examples include:

### Digital Logic Fundamentals
- LED and button interfacing
- Logic gate and vector operations
- Full adder implementation
- Binary counters
- Up-down counters

### Finite State Machines (FSMs)
- Moore machine examples
- Mealy machine examples
- FSM design and verification

### Timing and Synchronization
- Clock dividers and clock-enable tick generators
- Baud-rate and SPI timing generators
- Two-stage synchronizers
- Edge detection and button debouncing
- Serial Phase Tick Generator

### Memory
- RAM
- FIFO

### Communication Interfaces
- UART transmitter and receiver
- SPI master and slave
- I2C master and slave

### Hardware Validation Projects
- FPGA-to-ESP32 UART communication
- FPGA-to-ESP32 SPI communication
- FPGA-to-ESP32 I2C communication
- Simulation and hardware verification examples

This repository is intended for educational use, experimentation, and as a starting point for future FPGA projects.

## 1. Features
- Written in synthesizable Verilog
- Includes simulation testbenches
- Designed for the TinyFPGA BX platform
- Hardware validation examples using external devices
- Includes hardware-tested communication interfaces
- Clear project structure and documentation
- Open-source and permissively licensed

## 2. Requirements
### Hardware

**Required:**
- TinyFPGA BX FPGA development board
- USB cable for programming

**Optional (used for hardware validation):**
- ESP32 development board
- Breadboard and jumper wires
- Push buttons
- LEDs
- Logic analyzer
- Oscilloscope

### Software

**Required:**
- Python 3.x
- Apio (Tested on version 0.9.5)
- TinyProg (Tested on version 1.0.21)

**Recommended:**
- GTKWave
- Visual Studio Code
- Git

## 3. Repository Structure
```
fpga-communications/ 
│ 
├── uart/ 
│   ├── tx/ 
│   └── rx/ 
│   
├── spi/ 
│   ├── master/ 
│   └── slave/ 
│ 
├── i2c/ 
│   ├── master/ 
│   └── slave/ 
│ 
├── common_modules/ 
│   ├── clk_divider/
│   ├── two_stage_sync/
│   ├── button_debounce/
│   ├── clk_tick_gen/ 
│   ├── memory/ 
│   ├── edge_detector/ 
│   ├── sync_fifo/
│   ├── baud_rate_generator/ 
│   ├── spi_tick_generator/ 
│   └── serial_phase_tick_gen/
│ 
├── examples/ 
│   ├── uart_loopback/ 
│   ├── spi_validation/ 
│   ├── i2c_validation/ 
│   └── basics/ 
│       ├── blinky/
│       ├── led_button/
│       ├── gate_vectors/
│       ├── full_adder/
│       ├── up_counter_using_clk_divider/
│       ├── moore_fsm/
│       ├── mealy_fsm/
│       └── up_down_counter_using_clk_tick_gen/
│ 
├── LICENSE 
│ 
└── README.md
```

### Folder Description
- ```uart/``` – Reusable UART transmitter and receiver implementations and related documentation.
- ```spi/``` – Reusable SPI master and slave implementations and related documentation.
- ```i2c/``` – Reusable I2C master and slave implementations and related documentation.
- ```common_modules/``` – Reusable timing, synchronization, memory, and other utility modules.
- ```examples/``` – Basic projects and complete designs that integrate modules into practical demonstrations or hardware-validation setups.
- ```docs/``` – Additional documentation, setup instructions, and notes.

## 4. Installing Apio (Windows)
1. Install [Python 3.x](https://www.python.org/downloads/) and ensure it is available in your system PATH.
2. Install Apio via pip:
```
pip install -U apio
```
3. Install TinyProg:
```
pip install tinyprog
```
4. Verify the installation:
```
apio --version
pip show tinyprog
```
5. Install the required FPGA toolchain and drivers:
```
apio install --all
apio install drivers
```
6. Verify the toolchain:
```
apio system
```

## 5. Building and Programming

Navigate to the desired project directory.
Build the project:
```
apio build
```
Upload the generated bitstream:
```
apio upload
```
Clean generated files:
```
apio clean
```
Additional project-specific instructions can be found in the corresponding module documentation.

## 6. License
This repository is licensed under the **MIT License**. See the [LICENSE](./LICENSE) file for details. 

Some files are adapted from third-party open-source projects and retain their original licenses.

### Third-party components
- TinyFPGA BX constraint files (`*.pcf`) are adapted from the official TinyFPGA BX
  project by Luke Valenty and are licensed under the BSD 2-Clause License.
  See [TinyFPGA-BX-PCF-license](./third_party_licenses/TinyFPGA-BX-PCF-license.txt) for details.

## 7. Disclaimer
This repository was created primarily for learning, experimentation, and portfolio development purposes.

Although the designs have been tested in simulation and validated on hardware, they are provided as-is without warranty of any kind. Users are encouraged to review, verify, and adapt the designs for their specific applications.
