# digital-forensics-cw
A MATLAB-based toolbox implementing digital forensic techniques to verify image authenticity, isolate localized image tamperings (splicing and copy-move forgery), and perform hardware origin attribution.

# Digital Image Forensics Toolbox

A MATLAB-based toolbox implementing digital forensic techniques to verify image authenticity, isolate localized image tamperings (splicing and copy-move forgery), and perform hardware origin attribution.

## Features

This toolbox covers three key pillars of passive image forensics:

### 1. Compression-Based Forensics (JPEG Ghosts Detection)
* **Concept:** Identifies if regions of an image have different compression histories, which strongly indicates that parts of the image were spliced from separate sources.
* [cite_start]**Implementation (`src/jpeg_ghosts.m`):** Iteratively re-compresses a target image across a quality spectrum ($Q \in [1, 100]$), analyzes squared difference variations across color channels, and applies spatial block-wise averaging to expose local anomalies ("ghosts").
* [cite_start]**Key Insights:** Successfully isolated localized tampering ranges (e.g., detected spliced elements on test sets within distinct quality brackets like $Q=[70,75][cite_start]$ and $Q=[92,100]$).

### 2. Spatial Domain Copy-Move Forgery Detection
* **Concept:** Detects cloning within the same image where a region is copied and pasted elsewhere to conceal objects or duplicate features.
* **Implementation (`src/blockMatch.m`):** Employs a spatial-domain block-matching algorithm. It extracts block vectors, performs lexicographical sorting for fast spatial comparison, computes average absolute differences against a tuned similarity threshold ($t$), and filters overlapping neighbor blocks using Euclidean distances.
* **Optimization:** Leverages morphological post-processing and binary area opening (`bwareaopen`) to minimize isolated false positives and stabilize detection masks.

### 3. Source Camera Identification via Sensor Pattern Noise (SPN)
* **Concept:** Links an image back to its specific physical hardware origin using unique manufacturing artifacts left on the sensor (Photo Response Non-Uniformity).
* **Implementation (`src/matchSPN.m`):** Extracts and saves reference SPN signatures for multiple camera architectures (e.g., AGFA and Canon variants) and maps test image residuals using correlation metrics against a ground-truth matrix.
* **Performance:** Achieved an accuracy of **90%** across the test suite. Misclassifications were minor and limited to cross-model sensor architectures within the same manufacturing line (e.g., AGFA Sensor 530s vs. 505-X), primarily due to overlapping sensor architectures and lossy JPEG compression artifacts obscuring subtle high-frequency signatures.

## Getting Started

### Prerequisites
* MATLAB (R2022a or newer recommended)
* Image Processing Toolbox

### Running the Code
1. **JPEG Ghost Analysis:**
   ```matlab
   % Computes normalized differences for a range of quality values
   diffImages = jpeg_ghosts('path_to_image.jpg', 5, 1, 100, 1);
