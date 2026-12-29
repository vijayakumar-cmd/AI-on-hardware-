# FPGA-Based Tiny CNN for Plant Disease Detection (Artix-7/Edge A7)

This project implements an end-to-end hardware-software co-design for a **Tiny Convolutional Neural Network (CNN)** on the **Edge A7 (Artix-7 XC7A35T)** development board to perform real-time diagnostic classification of plant leaf diseases.

---

## 1. Project Directory Structure

When deployed or cloned, the key project files are organized as follows:

```bash
├── README.md               # This project documentation and architecture blueprint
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
  1. Class 0: Healthy Leaf
  2. Class 1: Early Blight
  3. Class 2: Late Blight
  4. Class 3: Septoria Leaf Spot

### Q8.8 Fixed-Point Quantization Scheme
To avoid using expensive, high-latency Floating-Point IP blocks, the model uses a uniform **Q8.8 Fixed-Point System**:
* **Data Width:** 16-bit signed values.
* **Integer Bits:** 8 bits.
* **Fractional Bits:** 8 bits.
