# 🎓 Blockchain-Powered University Certificate Verification

A secure, decentralized smart contract system for issuing and verifying university certificates on the Stacks blockchain.

## 🌟 Features

- 🏛️ **University Registration**: Register universities with designated administrators
- 👨‍🎓 **Certificate Issuance**: Issue tamper-proof digital certificates
- ✅ **Certificate Verification**: Instantly verify certificate authenticity
- 🔐 **Authorization Management**: Control who can issue certificates
- 🚫 **Certificate Revocation**: Revoke certificates when necessary
- 📊 **Batch Operations**: Verify multiple certificates simultaneously
- 🔍 **Hash-Based Lookup**: Verify certificates using cryptographic hashes

## 🚀 Quick Start

### Prerequisites
- [Clarinet](https://docs.hiro.so/stacks/clarinet) installed
- Stacks wallet for transactions

### Installation
```bash
git clone <repository-url>
cd Blockchain-powered-University-Certificate-Verification
clarinet check
```

### Running Tests
```bash
npm install
npm test
```

## 📖 Contract Functions

### 🏛️ University Management

#### `register-university`
Register a new university in the system.
```clarity
(register-university "Harvard University" 'SP1ABC...)
```

#### `add-university-authorizer`
Add an authorized certificate issuer for a university.
```clarity
(add-university-authorizer u1 'SP2DEF...)
```

#### `remove-university-authorizer`
Remove authorization from a certificate issuer.
```clarity
(remove-university-authorizer u1 'SP2DEF...)
```

### 📜 Certificate Operations

#### `issue-certificate`
Issue a new certificate to a student.
```clarity
(issue-certificate 
  u1                          ;; university-id
  'SP3GHI...                 ;; student-address
  "John Doe"                 ;; student-name
  "Bachelor of Science"      ;; degree
  u2024                      ;; graduation-date
  0x1234...                  ;; certificate-hash
)
```

#### `revoke-certificate`
Revoke an existing certificate.
```clarity
(revoke-certificate u1)
```

### 🔍 Verification Functions

#### `verify-certificate`
Verify if a certificate is valid and not revoked.
```clarity
(verify-certificate u1)
```

#### `verify-certificate-by-hash`
Verify a certificate using its cryptographic hash.
```clarity
(verify-certificate-by-hash 0x1234...)
```

#### `batch-verify-certificates`
Verify multiple certificates at once.
```clarity
(batch-verify-certificates (list u1 u2 u3))
```

### 📊 Query Functions

#### `get-university`
Get university details by ID.
```clarity
(get-university u1)
```

#### `get-certificate`
Get certificate details by ID.
```clarity
(get-certificate u1)
```

#### `get-certificate-by-hash`
Get certificate details using hash.
```clarity
(get-certificate-by-hash 0x1234...)
```

#### `get-student-certificates`
Get all certificates for a student from a specific university.
```clarity
(get-student-certificates 'SP3GHI... u1)
```

#### `get-contract-info`
Get general contract statistics.
```clarity
(get-contract-info)
```

## 🔐 Access Control

### Contract Owner
- Register universities
- Update university status
- Transfer university admin rights

### University Admin
- Add/remove certificate authorizers
- Transfer admin rights
- Issue certificates (if authorized)

### Certificate Authorizers
- Issue certificates for their assigned university
- Revoke certificates they issued

## 🎯 Use Cases

### 🏫 For Universities
1. Register your institution on the blockchain
2. Add trusted staff members as certificate authorizers
3. Issue tamper-proof digital certificates to graduates
4. Maintain control over certificate validity

### 👨‍💼 For Employers
1. Instantly verify candidate credentials
2. Check certificate authenticity using hash verification
3. Ensure certificates haven't been revoked
4. Verify issuing university legitimacy

### 🎓 For Students
1. Receive permanent, tamper-proof certificates
2. Share verifiable credentials with employers
3. Maintain ownership of academic records
4. Access certificates from multiple institutions

## 🛡️ Security Features

- **Immutable Records**: Certificates cannot be altered once issued
- **Cryptographic Verification**: Each certificate has a unique hash
- **Access Control**: Only authorized personnel can issue certificates
- **Revocation Support**: Invalid certificates can be revoked
- **University Validation**: Only active universities can issue certificates

## 📋 Error Codes

- `u100`: Unauthorized - Only contract owner allowed
- `u101`: Not found - Requested resource doesn't exist
- `u102`: Unauthorized - Insufficient permissions
- `u103`: Already exists - Duplicate entry
- `u104`: Invalid university - University not found or inactive
- `u105`: Certificate revoked - Certificate is no longer valid
- `u106`: Invalid student - Student data error

## 🔄 Contract Events

The contract emits events for:
- University registration
- Certificate issuance
- Certificate revocation
- Authorization changes

## 📄 License

This project is open source and available under the MIT License.

---

Built with ❤️ for secure, verifiable education credentials on the blockchain 🚀
