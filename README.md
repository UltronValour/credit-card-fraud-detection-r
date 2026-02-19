# 💳 Credit Card Fraud Detection

## 🔴 Live Demo (Run Locally)

### 1. Train Models
```bash
Rscript notebooks/fraud_detection.R
2. Start Backend API
Rscript backend/run_api.R
API will run at: http://127.0.0.1:8000

3. Launch Frontend
cd frontend
python -m http.server 3000
Open in browser: http://localhost:3000


---

## 👤 Author

```md
## 👤 Author

**Valour Moraes**  
🔗 LinkedIn: https://www.linkedin.com/in/valour-moraes-1240a02b7

[![R](https://img.shields.io/badge/R-4.5+-blue.svg)](https://www.r-project.org/)
[![License](https://img.shields.io/badge/License-MIT-green.svg)](LICENSE)
[![Status](https://img.shields.io/badge/Status-Production-brightgreen.svg)]()

A comprehensive machine learning system for detecting fraudulent credit card transactions using multiple algorithms in R, featuring a REST API backend and interactive web frontend.

## 📋 Table of Contents

- [Overview](#overview)
- [Features](#features)
- [Algorithms](#algorithms)
- [Dataset](#dataset)
- [Installation](#installation)
- [Quick Start](#quick-start)
- [Usage](#usage)
- [API Documentation](#api-documentation)
- [Results](#results)
- [Project Structure](#project-structure)
- [Technologies](#technologies)
- [Contributing](#contributing)
- [License](#license)

## 🎯 Overview

This project implements a production-ready fraud detection system that classifies credit card transactions as **fraudulent** or **genuine** using four different machine learning algorithms. The system includes:

- **ML Pipeline**: Complete training and evaluation workflow
- **REST API**: Plumber-based backend for real-time predictions
- **Web Interface**: Modern, responsive frontend for interactive testing
- **Model Comparison**: Comprehensive evaluation metrics and visualizations

## ✨ Features

- 🔍 **Multi-Model Ensemble**: Combines predictions from Decision Tree, Logistic Regression, ANN, and Gradient Boosting
- 📊 **Comprehensive Evaluation**: Accuracy, Sensitivity, Specificity, Precision, F1-Score, and AUC metrics
- 🚀 **Production-Ready API**: RESTful endpoints with CORS support
- 🎨 **Modern UI**: Clean, dark-themed web interface
- 📈 **Visualizations**: ROC curves and performance comparisons
- ⚡ **Fast Training**: Optimized with stratified sampling for quick iteration

## 🤖 Algorithms

The system implements four machine learning algorithms:

1. **Decision Tree** (`rpart`) - Interpretable tree-based classification
2. **Logistic Regression** (`glm`) - Linear probabilistic model
3. **Artificial Neural Network** (`nnet`) - Single hidden layer neural network
4. **Gradient Boosting** (`gbm`) - Ensemble boosting method

All models are trained on the same dataset and their predictions are combined using majority voting for the final ensemble result.

## 📊 Dataset

- **Source**: Credit Card Transactions dataset
- **Location**: `data/creditcard.csv`
- **Size**: ~285,000 transactions
- **Features**: 
  - `V1-V28`: Principal Component Analysis (PCA) transformed features
  - `Amount`: Transaction amount
  - `Time`: Seconds elapsed between transaction and first transaction
- **Target**: `Class` (0 = Genuine, 1 = Fraud)
- **Class Distribution**: Highly imbalanced (~0.17% fraud)

## 🚀 Installation

### Prerequisites

- **R** (version 4.0+) - [Download R](https://cran.r-project.org/)
- **RStudio** (optional but recommended) - [Download RStudio](https://posit.co/download/rstudio-desktop/)
- **Python** (for frontend server, optional) - [Download Python](https://www.python.org/downloads/)

### Step 1: Clone the Repository

```bash
git clone https://github.com/yourusername/credit-card-fraud-detection-r.git
cd credit-card-fraud-detection-r
```

### Step 2: Install R Packages

Open R or RStudio and run:

```r
install.packages(c(
  "readr", "dplyr", "rpart", "rpart.plot", 
  "nnet", "gbm", "caret", "pROC", "ggplot2",
  "plumber", "jsonlite"
))
```

Or install from the requirements file:

```r
packages <- readLines("requirements.txt")
install.packages(packages)
```

## 🏃 Quick Start

### 1. Train Models

From the project root directory:

```bash
Rscript notebooks/fraud_detection.R
```

This will:
- Load and preprocess the dataset
- Train all four models
- Evaluate performance
- Save models to `models/fraud_models.RData`
- Generate outputs in `output/` directory

**Note**: Training uses a stratified sample (35,000 rows) by default for faster execution. Set `USE_SAMPLE <- FALSE` in `fraud_detection.R` to use the full dataset.

### 2. Start Backend API

```bash
Rscript backend/run_api.R
```

The API will start at **http://127.0.0.1:8000**

### 3. Launch Frontend

**Option A**: Open directly in browser
```bash
# Windows
start frontend/index.html

# macOS
open frontend/index.html

# Linux
xdg-open frontend/index.html
```

**Option B**: Serve via HTTP (recommended)
```bash
cd frontend
python -m http.server 3000
```

Then open **http://localhost:3000** in your browser.

## 📖 Usage

### Training Script

```bash
# From project root
Rscript notebooks/fraud_detection.R

# Or from notebooks directory
cd notebooks
Rscript fraud_detection.R
```

**Outputs**:
- `models/fraud_models.RData` - Trained models
- `output/model_comparison.csv` - Performance metrics
- `output/roc_curves.png` - ROC curve visualization

### API Endpoints

#### GET `/`
API information and available endpoints.

**Response**:
```json
{
  "name": "Credit Card Fraud Detection API",
  "version": "1.0",
  "endpoints": {
    "health": "/health",
    "predict": "/predict"
  }
}
```

#### GET `/health`
Health check endpoint.

**Response**:
```json
{
  "status": "ok",
  "models_loaded": true
}
```

#### POST `/predict`
Predict fraud for a transaction.

**Request Body**:
```json
{
  "V1": -1.36,
  "V2": -0.07,
  "V3": 2.54,
  ...
  "V28": -0.02,
  "Amount": 149.62
}
```

**Response**:
```json
{
  "prediction": "Genuine",
  "fraud_probability": 0.0234,
  "models": {
    "DecisionTree": {
      "prediction": "Genuine",
      "probability": 0.0123
    },
    "LogisticRegression": {
      "prediction": "Genuine",
      "probability": 0.0234
    },
    "ANN": {
      "prediction": "Genuine",
      "probability": 0.0198
    },
    "GradientBoosting": {
      "prediction": "Genuine",
      "probability": 0.0276
    }
  }
}
```

**Example using cURL**:
```bash
curl -X POST http://127.0.0.1:8000/predict \
  -H "Content-Type: application/json" \
  -d '{"V1":-1.36,"V2":-0.07,"V3":2.54,"V4":1.38,"V5":-0.34,"V6":0.46,"V7":0.24,"V8":0.10,"V9":0.36,"V10":0.09,"V11":-0.55,"V12":-0.62,"V13":-0.99,"V14":-0.31,"V15":1.47,"V16":-0.47,"V17":0.21,"V18":0.03,"V19":0.40,"V20":0.25,"V21":-0.02,"V22":0.28,"V23":-0.11,"V24":0.07,"V25":0.13,"V26":-0.19,"V27":0.13,"V28":-0.02,"Amount":149.62}'
```

### Web Interface

1. Ensure the backend API is running
2. Open `frontend/index.html` in your browser
3. Click **"Load sample transaction"** to populate fields
4. Click **"Predict"** to get fraud detection results
5. View ensemble prediction and individual model outputs

## 📈 Results

### Model Performance

Performance metrics on stratified test set (35,000 rows):

| Model | Accuracy | Sensitivity | Specificity | Precision | F1 | AUC |
|-------|----------|-------------|-------------|-----------|----|----|
| **Gradient Boosting** | **99.77%** | **86.99%** | **99.95%** | **96.40%** | **91.45%** | **0.976** |
| Artificial Neural Network | 99.74% | 86.18% | 99.93% | 94.64% | 90.21% | 0.971 |
| Decision Tree | 99.73% | 85.37% | 99.93% | 94.59% | 89.74% | 0.941 |
| Logistic Regression | 99.71% | 82.93% | 99.95% | 96.23% | 89.08% | 0.977 |

### Key Findings

- ✅ **Gradient Boosting** achieved the best overall performance with highest F1 score (91.45%) and accuracy (99.77%)
- ✅ All models demonstrate excellent **specificity** (>99.9%), minimizing false positives
- ✅ **Sensitivity** ranges from 82.93% to 86.99%, indicating strong fraud detection capability
- ✅ **Logistic Regression** shows highest AUC (0.977), indicating strong discriminative power
- ⚠️ Dataset imbalance (~1.4% fraud) explains high accuracy but moderate sensitivity

### Confusion Matrix (Gradient Boosting)

```
          Reference
Prediction Genuine Fraud
   Genuine    8623    16
   Fraud         4   107
```

- **True Negatives**: 8,623 (correctly identified genuine transactions)
- **False Positives**: 4 (genuine transactions incorrectly flagged as fraud)
- **False Negatives**: 16 (fraudulent transactions missed)
- **True Positives**: 107 (correctly identified fraudulent transactions)

## 📁 Project Structure

```
credit-card-fraud-detection-r/
├── data/
│   └── creditcard.csv              # Dataset (not included in repo)
├── notebooks/
│   └── fraud_detection.R           # Main training script
├── backend/
│   ├── plumber.R                    # API endpoint definitions
│   └── run_api.R                    # API server launcher
├── frontend/
│   └── index.html                   # Web interface
├── models/                          # Generated after training
│   └── fraud_models.RData           # Saved trained models
├── output/                          # Generated after training
│   ├── model_comparison.csv         # Performance metrics
│   └── roc_curves.png               # ROC curve visualization
├── requirements.txt                 # R package dependencies
├── .gitignore                       # Git ignore rules
├── LICENSE                          # MIT License
└── README.md                        # This file
```

## 🛠 Technologies

- **Language**: R (4.5+)
- **ML Libraries**: 
  - `rpart` - Decision Trees
  - `nnet` - Neural Networks
  - `gbm` - Gradient Boosting
  - `caret` - Model training utilities
- **API**: `plumber` - REST API framework
- **Data Processing**: `readr`, `dplyr`
- **Visualization**: `ggplot2`, `pROC`
- **Frontend**: HTML5, CSS3, JavaScript (Vanilla)

## 🤝 Contributing

Contributions are welcome! Please feel free to submit a Pull Request. For major changes, please open an issue first to discuss what you would like to change.

1. Fork the repository
2. Create your feature branch (`git checkout -b feature/AmazingFeature`)
3. Commit your changes (`git commit -m 'Add some AmazingFeature'`)
4. Push to the branch (`git push origin feature/AmazingFeature`)
5. Open a Pull Request

## 📝 License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

## 🙏 Acknowledgments

- Credit Card Fraud Detection dataset
- R community for excellent ML packages
- Plumber team for the REST API framework

#🧑‍💻 Author

Valour Moraes
GitHub: https://github.com/UltronValour

LinkedIn: https://www.linkedin.com/in/valour-moraes-1240a02b7
---

**Note**: The dataset (`data/creditcard.csv`) is not included in this repository due to size constraints. Please obtain it from the original source or add it manually to the `data/` directory.
