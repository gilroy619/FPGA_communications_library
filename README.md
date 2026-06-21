# FPGA Communications Library
A collection of reusable Verilog modules, testbenches, and hardware validation projects developed while learning and working with FPGA-based digital design.

The primary goal of this repository is to provide well-documented implementations of commonly used digital design building blocks and communication interfaces. Each module is designed to be easy to understand, simulate, modify, and integrate into larger FPGA projects.

Current and planned modules include:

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
- Clock dividers
- Timing utilities
- Two-stage synchronizers
- Clock domain crossing (CDC) examples

### Memory
- RAM implementations
- FIFO examples

### Communication Interfaces
- UART Transmitter (TX)
- UART Receiver (RX)
- SPI Master
- SPI Slave
- I2C Master
- I2C Slave

### Hardware Validation Projects
- FPGA-to-ESP32 UART communication
- FPGA-to-ESP32 SPI communication
- Simulation and hardware verification examples

This repository is intended for educational use, experimentation, and as a starting point for future FPGA projects.

## 1. Features
- Written in synthesizable Verilog
- Includes simulation testbenches
- Designed for the TinyFPGA BX platform
- Hardware validation examples using external devices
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
- Apio
- TinyProg

**Recommended:**
- GTKWave
- Visual Studio Code
- Git
- Python

## 3. Repository Structure
