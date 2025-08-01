# 🏡 Land Purchase Escrow Contract

A secure and decentralized smart contract for handling real estate transactions on the Stacks blockchain. This contract provides a trustless escrow service for land purchases, ensuring safe transactions between buyers and sellers.

## ✨ Features

- 🔐 **Secure Escrow System**: Holds funds safely until all conditions are met
- 🏠 **Land Registry**: Register and track property ownership
- ✍️ **Digital Signatures**: Both parties must sign before funds are released
- 💰 **Earnest Money**: Secure deposit system for serious buyers
- 🔍 **Inspection Period**: Built-in time for property inspection
- ⏰ **Time-based Protection**: Automatic refunds for expired contracts
- 🚨 **Emergency Controls**: Admin controls for dispute resolution
- 💸 **Fee Structure**: Configurable transaction fees

## 🚀 Getting Started

### Prerequisites

- [Clarinet](https://docs.hiro.so/stacks/clarinet) installed
- Basic understanding of Clarity smart contracts
- Stacks wallet for testing

### Installation

1. Clone the repository:
```bash
git clone https://github.com/goodnessgrace304/Land-Purchase-Escrow-Contract.git
cd Land-Purchase-Escrow-Contract
```

2. Check contract syntax:
```bash
clarinet check
```

3. Run tests:
```bash
npm install
npm test
```

## 📋 Contract Functions

### 🏗️ Setup Functions

#### `register-land`
Register a new property in the system.

**Parameters:**
- `address`: Property address (string-ascii 200)
- `size-acres`: Property size in acres (uint)
- `property-type`: Type of property (string-ascii 50)
- `zoning`: Zoning classification (string-ascii 50)

#### `create-escrow`
Create a new escrow agreement.

**Parameters:**
- `seller`: Seller's principal address
- `buyer`: Buyer's principal address
- `land-id`: Registered land ID
- `purchase-price`: Total purchase price in STX
- `earnest-money`: Earnest money deposit amount
- `inspection-period`: Inspection period in blocks
- `closing-date`: Target closing date in blocks

### ✍️ Transaction Functions

#### `sign-escrow`
Sign the escrow agreement (both buyer and seller must sign).

**Parameters:**
- `escrow-id`: The escrow ID to sign

#### `deposit-earnest-money`
Buyer deposits earnest money to activate the escrow.

**Parameters:**
- `escrow-id`: The escrow ID for deposit

#### `approve-inspection`
Buyer approves the property after inspection.

**Parameters:**
- `escrow-id`: The escrow ID to approve

#### `deposit-remaining-funds`
Buyer deposits the remaining purchase amount.

**Parameters:**
- `escrow-id`: The escrow ID for final deposit

#### `complete-sale`
Complete the sale and transfer ownership.

**Parameters:**
- `escrow-id`: The escrow ID to complete

### 🔧 Management Functions

#### `cancel-escrow`
Cancel an escrow agreement (conditions apply).

**Parameters:**
- `escrow-id`: The escrow ID to cancel

#### `emergency-cancel`
Admin function to cancel escrow in disputes.

**Parameters:**
- `escrow-id`: The escrow ID to emergency cancel

### 📊 Read-Only Functions

- `get-escrow`: Get escrow details
- `get-land-details`: Get property information
- `get-escrow-funds`: Get fund deposit status
- `get-contract-owner`: Get contract owner
- `get-escrow-fee`: Get current fee rate

## 🔄 Workflow

1. **🏠 Register Land**: Property owner registers the land
2. **📝 Create Escrow**: Either party creates an escrow agreement
3. **✍️ Sign Agreement**: Both buyer and seller sign the escrow
4. **💰 Deposit Earnest**: Buyer deposits earnest money
5. **🔍 Inspection**: Buyer has time to inspect the property
6. **✅ Approve**: Buyer approves the property
7. **💸 Final Payment**: Buyer deposits remaining funds
8. **🎉 Complete Sale**: Transfer ownership and funds

## ⚙️ Configuration

### Fee Structure
Default fee: 1% (10000 / 1000000)
- Configurable by contract owner
- Fees go to contract owner

### Error Codes

| Code | Description |
|------|-------------|
| 100  | Not authorized |
| 101  | Invalid amount |
| 102  | Escrow exists |
| 103  | Escrow not found |
| 104  | Insufficient funds |
| 105  | Escrow not active |
| 106  | Escrow expired |
| 107  | Invalid participant |
| 108  | Already signed |
| 109  | Not signed |
| 110  | Funds not deposited |
| 111  | Cannot cancel |
| 112  | Already completed |

## 🧪 Testing

Run the test suite:
```bash
npm test
```

Tests cover:
- Land registration
- Escrow creation and signing
- Fund deposits and withdrawals
- Property transfer
- Error conditions
- Edge cases

## 🔒 Security Features

- **Time-based Protection**: Automatic refunds for expired contracts
- **Multi-signature**: Both parties must sign
- **Inspection Period**: Buyer protection mechanism
- **Emergency Controls**: Admin dispute resolution
- **Input Validation**: All parameters are validated

## 🤝 Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Add tests for new functionality
5. Ensure all tests pass
6. Submit a pull request

## 📄 License

This project is licensed under the MIT License - see the LICENSE file for details.

## 🆘 Support

For questions, issues, or contributions:
- Open an issue on GitHub
- Contact the development team
- Check the documentation

## 🎯 Roadmap

- [ ] Multi-currency support
- [ ] Partial payment capabilities
- [ ] Insurance integration
- [ ] Mobile app interface
- [ ] Advanced dispute resolution

---

**⚠️ Important**: This is a smart contract handling financial transactions. Always test thoroughly on testnet before mainnet deployment.
