🛡️ Blockchain-based prescription & pharmaceutical tracking system to combat counterfeit medicines

## 🌟 Overview

Grey Market Pharmaceuticals is a Clarity smart contract that creates an immutable, transparent system for tracking pharmaceutical supply chains from manufacturer to patient. By leveraging blockchain technology, we provide tamper-proof prescription management and authentic medicine verification.

## ✨ Features

- 🩺 **Doctor-issued Digital Prescriptions**: Secure NFT-based prescriptions that prevent forgery
- 🏭 **Authenticated Supply Chain**: Track medicines from manufacturer to pharmacy
- 🔍 **Counterfeit Detection**: Verify authenticity of medicines and prescriptions
- ⏰ **Expiration Management**: Automatic validation of medicine and prescription expiry
- 👥 **Role-based Access**: Separate permissions for doctors, manufacturers, and pharmacies
- 🚨 **Adverse Event Reporting**: Pharmacies can report medication side effects for enhanced safety monitoring

## 🚀 Quick Start

### Prerequisites
- Clarinet CLI installed
- Stacks wallet for testing

### Installation
```bash
git clone https://github.com/AskarimEsther/Grey-Market-Pharmaceuticals
cd Grey-Market-Pharmaceuticals
clarinet check
```

### Testing
```bash
clarinet test
```

## 📋 Usage

### 1. 👨‍⚕️ Register Healthcare Providers

Only contract owner can register participants:

```clarity
;; Register a doctor
(contract-call? .Grey-Market-Pharmaceuticals register-doctor 'SP1DOCTOR123...)

;; Register a manufacturer  
(contract-call? .Grey-Market-Pharmaceuticals register-manufacturer 'SP1MANUFACTURER123...)

;; Register a pharmacy
(contract-call? .Grey-Market-Pharmaceuticals register-pharmacy 'SP1PHARMACY123...)
```

### 2. 💊 Create Medicine Batches

Manufacturers create trackable medicine batches:

```clarity
(contract-call? .Grey-Market-Pharmaceuticals create-medicine-batch
  "Paracetamol 500mg"
  "BATCH001"
  u1640995200  ;; Manufacturing date (timestamp)
  u1672531200  ;; Expiry date (timestamp)
  u1000        ;; Quantity
)
```

### 3. 📝 Issue Prescriptions

Doctors issue digital prescriptions:

```clarity
(contract-call? .Grey-Market-Pharmaceuticals issue-prescription
  'SP1PATIENT123...     ;; Patient address
  "Paracetamol 500mg"   ;; Medication
  "2 tablets daily"     ;; Dosage
  u20                   ;; Quantity
  u30                   ;; Validity in days
)
```

### 4. 🚚 Track Supply Chain

Add events to trace medicine movement:

```clarity
(contract-call? .Grey-Market-Pharmaceuticals add-supply-chain-event
  u1                    ;; Batch ID
  "SHIPPED"            ;; Event type
  "Mumbai Warehouse"    ;; Location
)
```

### 5. 🏥 Dispense Medicine

Pharmacies dispense prescriptions against verified batches:

```clarity
(contract-call? .Grey-Market-Pharmaceuticals dispense-prescription
  u1   ;; Prescription ID
  u1   ;; Batch ID
  u20  ;; Dispensed quantity
)
```

### 6. 🚨 Report Adverse Events

Pharmacies can report adverse events for dispensed medications:

```clarity
(contract-call? .Grey-Market-Pharmaceuticals report-adverse-event
  u1                          ;; Prescription ID
  u1                          ;; Batch ID
  "Severe allergic reaction"  ;; Description
  "High"                      ;; Severity
)
```

## � Verification Functions

### Check Prescription Authenticity
```clarity
(contract-call? .Grey-Market-Pharmaceuticals verify-prescription-authenticity u1)
```

### Verify Medicine Batch
```clarity
(contract-call? .Grey-Market-Pharmaceuticals verify-batch-authenticity u1)
```

### Track Supply Chain
```clarity
(contract-call? .Grey-Market-Pharmaceuticals get-batch-supply-chain u1)
```

## 🛡️ Security Features

- **Role-based Access Control**: Only registered participants can perform operations
- **Prescription Expiry**: Automatic validation prevents use of expired prescriptions
- **Batch Tracking**: Complete audit trail from manufacturing to dispensing
- **Quantity Controls**: Prevents over-dispensing beyond available stock
- **Immutable Records**: All transactions are permanently recorded on blockchain

## 📊 Data Structures

### Prescription NFT
- Doctor and patient information
- Medication details and dosage
- Quantity and validity period
- Dispensing status and pharmacy

### Medicine Batch
- Manufacturer information
- Batch number and dates
- Quantity tracking
- Active status

### Supply Chain Events
- Event type and actor
- Location and timestamp
- Verification status

## 🔧 Error Codes

- `u401`: Not authorized
- `u404`: Not found
- `u409`: Already exists
- `u400`: Invalid parameters
- `u410`: Prescription expired
- `u411`: Already dispensed
- `u412`: Invalid batch

## 🤝 Contributing

1. Fork the repository
2. Create your feature branch
3. Commit your changes
4. Push to the branch
5. Create a Pull Request

## 📄 License

This project is licensed under the MIT License.

---

*Fighting counterfeit medicines, one block at a time* 💪

## 🛡️ Patient Consent Management

Empower patients with control over their prescription data privacy. This feature allows patients to grant or revoke consent for third parties to access their prescription information, ensuring compliance with data protection regulations and enhancing trust in the system.

### Grant Consent
Patients can authorize third parties to access their data:

```clarity
(contract-call? .Grey-Market-Pharmaceuticals grant-patient-consent 'SP1THIRDPARTY123...)
```

### Revoke Consent
Patients can withdraw access permissions at any time:

```clarity
(contract-call? .Grey-Market-Pharmaceuticals revoke-patient-consent 'SP1THIRDPARTY123...)
```

### Check Consent Status
Verify if a patient has granted consent to a specific third party:

```clarity
(contract-call? .Grey-Market-Pharmaceuticals check-patient-consent 'SP1PATIENT123... 'SP1THIRDPARTY123...)
```

## 🔄 Patient Refill Request System

Streamline prescription management with an automated refill request workflow. Patients can submit refill requests directly through the blockchain, enabling doctors to efficiently review and approve or reject requests, reducing administrative overhead and improving medication adherence.

### Request Refill
Patients initiate refill requests for their existing prescriptions:

```clarity
(contract-call? .Grey-Market-Pharmaceuticals request-prescription-refill
  u1   ;; Original prescription ID
  u10  ;; Requested quantity
)
```

### Approve Refill Request
Doctors review and approve pending refill requests:

```clarity
(contract-call? .Grey-Market-Pharmaceuticals approve-refill-request u1)
```

### Reject Refill Request
Doctors can reject refill requests when medically inappropriate:

```clarity
(contract-call? .Grey-Market-Pharmaceuticals reject-refill-request u1)
```

### Check Refill Request Status
Query the status of any refill request:

```clarity
(contract-call? .Grey-Market-Pharmaceuticals get-refill-request u1)
```

## 💬 Patient Medication Feedback System

Elevate healthcare quality through direct patient insights with our innovative feedback mechanism. Patients can now share their experiences with dispensed medications, providing critical data for continuous improvement and proactive safety measures.

### Submit Feedback
Patients rate and comment on their medication experiences:

```clarity
(contract-call? .Grey-Market-Pharmaceuticals submit-medication-feedback
  u1                          ;; Prescription ID
  u5                          ;; Rating (1-5)
  "Effective and well-tolerated" ;; Comment
)
```

### Retrieve Feedback
Access detailed feedback entries for analysis:

```clarity
(contract-call? .Grey-Market-Pharmaceuticals get-medication-feedback u1)
```
