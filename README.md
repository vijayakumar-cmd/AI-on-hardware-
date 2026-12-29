# FPGA-Based Tiny CNN for Plant Disease Detection (Artix-7/Edge A7)

This project implements an end-to-end hardware-software co-design for a **Tiny Convolutional Neural Network (CNN)** on the **Edge A7 (Artix-7 XC7A35T)** development board to perform real-time diagnostic classification of plant leaf diseases.

---

## 1. Project Directory Structure

When deployed or cloned, the key project files are organized as follows:

```bash
├── README.md               # Detailed project guide and system architecture specifications
├── cnn_elements.v          # Synthesizable 16-bit Q8.8 fixed-point Multiplier and ReLU
├── cnn_accelerator.v       # Top-Level 2D sliding-window convolution spatial processor
├── camera_capture.v        # Parallel camera controller for OV7670 (RGB565 to Q8.8)
├── esp32_spi_receiver.v    # SPI Slave receiver for intelligent ESP32-CAM coprocessor
├── cnn_accelerator_tb.v    # Simulation testbench for testing isolated CNN core pipeline
└── camera_to_cnn_tb.v      # Real-time simulation testing camera streaming logic
```

---

## 2. Neural Network Architecture & Quantization

### Model Architecture (`TinyPlantCNN`)
We designed a compact feedforward spatial architecture with parameters optimized to fit into low-resource Artix-7 slices:
* **Input Size:** 32x32 RGB image pixels.
* **Layer 1:** 2D Convolution (3x3 kernel, 8 channels, stride=1, bias=True) -> ReLU -> Max Pooling (2x2, stride=2).
* **Layer 2:** 2D Convolution (3x3 kernel, 16 channels, stride=1, bias=True) -> ReLU -> Max Pooling (2x2, stride=2).
* **Fully Connected Layer:** Linear layer mapping 576 flattened neurons to 4 target disease classes:
  1. **Class 0:** Healthy Leaf
  2. **Class 1:** Early Blight
  3. **Class 2:** Late Blight
  4. **Class 3:** Septoria Leaf Spot

### Q8.8 Fixed-Point Quantization Scheme
To avoid using expensive, high-latency Floating-Point IP blocks, the model uses a uniform **Q8.8 Fixed-Point System**:
* **Data Width:** 16-bit signed values.
* **Integer Bits:** 8 bits (including 1 sign bit representing values from -128 to +127.996).
* **Fractional Bits:** 8 bits (providing a fractional resolution of $2^{-8} pprox 0.0039$).
* **Formula:** $\text{Integer Value} = \text{round}(\text{Float} \times 256)$ representation with standard Two's Complement encoding for negative numbers.

---

## 3. Deep Dive System Architecture

The hardware architecture operates as an **on-the-fly streaming spatial filter pipeline**. Unlike standard GPU-based processing that stores complete input frames in heavy DRAM modules, this Artix-7 accelerator uses custom localized Line Buffers to perform calculations dynamically.

```
                    [ Physical CMOS Camera Sensor ]
                                  │ (Parallel DVP 8-bit bus or SPI Slave)
                                  ▼
                 [ Input Sync & Unpacking Engine ]
                                  │
            ┌─────────────────────┴─────────────────────┐
            ▼ (Row 0)                                   ▼ (Row 1)
   [ Line Buffer Row 0 ]                       [ Line Buffer Row 1 ]
   (32 x 16-bit registers)                    (32 x 16-bit registers)
            │                                           │
            └─────────────────────┬─────────────────────┘
                                  ▼
                  [ 3x3 Spatial Sliding Window Cache ]
                   win[0][0]  win[0][1]  win[0][2]
                   win[1][0]  win[1][1]  win[1][2]
                   win[2][0]  win[2][1]  win[2][2]
                                  │
                                  ▼ (9 Parallel Pipelines)
                   [ Parallel DSP Math Matrix ]
                   (Instantiates 9 x fixed_point_mul)
                                  │
                                  ▼
                     [ Combinational Sum Tree ]
                                  │
                                  ▼
                   [ Non-Linear ReLU Activation ]
                                  │
                                  ▼
                        [ Result Registers ]
```

---

## 4. Educational Guide for Beginners: AI on FPGAs

### What is an FPGA and how is it different from a normal computer?
* **Normal Computer (CPU/GPU):** Follows a list of instructions line-by-line sequentially.
* **FPGA (Field Programmable Gate Array):** Instead of running pre-compiled software instructions, you are configuring **physical digital hardware circuits** (logic gates, multiplexers, registers) directly on silicon. It is highly efficient because it does many computations in parallel at the same time.

### Verilog RTL Implementation Details
* **`cnn_elements.v`**: Contains the basic math operations (`fixed_point_mul` and `relu_activation`). It performs signed $16 \times 16$ multiplication and shifts the output right by 8 bits to preserve the decimal position.
* **`cnn_accelerator.v`**: The main spatial processor. It maintains row history registers and updates the sliding window cache on every valid input pixel clock transition.

---

## 5. Integration and Compilation Workflow in Xilinx Vivado

### Step A: Setup your Project
1. Open **Vivado** and click **Create Project**.
2. Choose **RTL Project** and select your FPGA device part number: **`xc7a35tftg256-1`**.
3. Add all `.v` files from your clone directory as design sources.

### Step B: Run Simulations
1. Add `camera_to_cnn_tb.v` as a simulation source.
2. Click **Run Simulation** -> **Run Behavioral Simulation** to observe pixel packing and spatial summation waveforms.

### Step C: Physical Constraints (Pin Mapping)
To map physical board ports to the Edge A7 headers, create a physical constraints file (`.xdc`) and map your IO pins:
```xdc
set_property -dict { PACKAGE_PIN L16   IOSTANDARD LVCMOS33 } [get_ports { clk }];
create_clock -add -name sys_clk_pin -period 10.00 -waveform {0 5} [get_ports { clk }];
```

### Step D: Program your Board
1. Run **Synthesis** and **Implementation** in Vivado.
2. Click **Generate Bitstream** and flash the generated `.bit` file to your board via the Hardware Manager.
