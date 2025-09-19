# 🎓 On-chain Education Badges & Employer Verification

## 📋 Overview

A Clarity smart contract that enables educational institutions to issue verifiable digital badges and certificates on the Stacks blockchain. Employers can easily verify the authenticity of education credentials without relying on intermediaries.

## ✨ Features

- 🏫 **Institution Registration** - Educational institutions can register and get verified
- 👨‍🎓 **Student Enrollment** - Track enrolled students per institution  
- 🏆 **Badge Issuance** - Issue tamper-proof course completion badges
- ✅ **Verification System** - Instant verification of badges by employers
- 🔒 **Access Control** - Role-based permissions for institution admins
- 📚 **Course Tracking** - Store course details, grades, and credits
- 🗂️ **IPFS Integration** - Link to off-chain certificate documents

## 🚀 Usage

### Institution Setup

1. **Register Institution**
```clarity
(contract-call? .On-chain-Education-Badges register-institution "University Name" 'SP1EXAMPLE...)
```

2. **Get Verified** (Contract owner only)
```clarity
(contract-call? .On-chain-Education-Badges verify-institution u1)
```

3. **Add Admin**
```clarity
(contract-call? .On-chain-Education-Badges add-institution-admin u1 'SP1ADMIN...)
```

### Student Management

**Enroll Student**
```clarity
(contract-call? .On-chain-Education-Badges enroll-student u1 'SP1STUDENT...)
```

### Badge Issuance

**Issue Badge**
```clarity
(contract-call? .On-chain-Education-Badges issue-badge 
  u1                                    ;; institution-id
  'SP1STUDENT...                       ;; student wallet
  "Computer Science 101"               ;; course name
  "CS101"                             ;; course code
  u20230501                           ;; completion date
  "A"                                 ;; grade
  u3                                  ;; credits
  "QmHash123..."                      ;; IPFS hash
)
```

### Verification

**Verify Badge**
```clarity
(contract-call? .On-chain-Education-Badges verify-badge u1)
```

**Get Badge Details**
```clarity
(contract-call? .On-chain-Education-Badges get-badge u1)
```

## 🏗️ Contract Structure

### Data Maps
- `institutions` - Store institution details and verification status
- `badges` - Store all issued education badges
- `institution-admins` - Manage admin permissions
- `student-badges` - Track student-badge relationships
- `institution-students` - Track enrollment status

### Key Functions
- `register-institution` - Register new educational institution
- `verify-institution` - Verify institution authenticity (owner only)
- `issue-badge` - Issue new education badge
- `verify-badge` - Check badge authenticity
- `revoke-badge` - Revoke invalid badges

## 👥 Roles

- **Contract Owner** - Verifies institutions
- **Institution Admin** - Manages students and issues badges  
- **Students** - Receive and own badges
- **Employers** - Verify badge authenticity

## 🔧 Development

### Prerequisites
- Clarinet CLI
- Node.js
- Stacks Wallet

### Setup
```bash
clarinet new education-badges
cd education-badges
# Replace contracts/On-chain-Education-Badges.clar with this implementation
```

### Testing
```bash
clarinet test
```

### Deployment
```bash
clarinet deploy --network testnet
```

## 📊 Example Workflow

1. 🏫 University registers on-chain
2. ✅ Contract owner verifies university
3. 👨‍🎓 University enrolls students
4. 🎓 Student completes course
5. 🏆 University issues verified badge
6. 💼 Employer instantly verifies credentials

## 🤝 Contributing

Feel free to submit issues and pull requests to improve the contract functionality and security.

## 📄 License

MIT License - see LICENSE file for details.
