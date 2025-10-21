# WorkStack

A decentralized project-based invoicing system built on the Stacks blockchain that enables deliverable verification and multi-party payment splits.

## Overview

WorkStack is a Clarity smart contract that facilitates transparent project management and payments between clients and contractors. The system enforces deliverable-based workflows where payments are only released after deliverables are approved, ensuring accountability for both parties.

## Features

- **Project Management**: Create and manage projects with defined clients, contractors, and total amounts
- **Deliverable Tracking**: Add, submit, approve, or reject project deliverables with full audit trails
- **Invoice System**: Create and process invoices linked to specific projects
- **Multi-Party Payment Splits**: Distribute payments among multiple recipients with customizable percentages
- **Role-Based Access Control**: Strict permission system ensuring only authorized parties can perform actions
- **Status Tracking**: Monitor project and deliverable states throughout their lifecycle
- **Participant Management**: Track all parties involved in a project
- **Deliverable Verification**: Enforce approval requirements before payment processing

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity
- **Clarity Version**: 2
- **Epoch**: 2.5
- **Contract Name**: WorkStack

### Data Structures

#### Projects
- `project-id`: Unique identifier
- `client`: Principal address of the client
- `contractor`: Principal address of the contractor
- `description`: Project description (max 256 characters)
- `total-amount`: Total project budget in microSTX
- `status`: Project status (active, completed, or cancelled)
- `created-at`: Block height when created

#### Deliverables
- `project-id`: Associated project
- `deliverable-id`: Unique deliverable identifier within the project
- `description`: Deliverable description (max 256 characters)
- `status`: Deliverable status (pending, submitted, approved, or rejected)
- `submitted-by`: Principal who submitted (optional)
- `approved-by`: Principal who approved (optional)
- `submitted-at`: Block height of submission (optional)
- `approved-at`: Block height of approval (optional)

#### Invoices
- `invoice-id`: Unique identifier
- `project-id`: Associated project
- `amount`: Invoice amount in microSTX
- `paid`: Payment status (boolean)
- `created-at`: Block height when created
- `paid-at`: Block height when paid (optional)

#### Payment Splits
- `project-id`: Associated project
- `recipient`: Principal address of the recipient
- `percentage`: Payment percentage (0-100)

### Status Constants

**Project Status:**
- `status-active` (1): Project is ongoing
- `status-completed` (2): Project is completed
- `status-cancelled` (3): Project is cancelled

**Deliverable Status:**
- `deliverable-pending` (1): Awaiting submission
- `deliverable-submitted` (2): Submitted for review
- `deliverable-approved` (3): Approved by client
- `deliverable-rejected` (4): Rejected by client

### Error Codes

- `err-owner-only` (100): Action restricted to contract owner
- `err-not-found` (101): Resource not found
- `err-unauthorized` (102): Unauthorized action
- `err-already-exists` (103): Resource already exists
- `err-invalid-status` (104): Invalid status for operation
- `err-insufficient-funds` (105): Insufficient funds
- `err-already-paid` (106): Invoice already paid
- `err-invalid-splits` (107): Invalid payment split configuration
- `err-deliverable-not-approved` (108): Deliverable not approved
- `err-project-not-completed` (109): Project not completed

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Node.js (for package management)
- Stacks wallet for deployment

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd WorkStack
```

2. Install dependencies:
```bash
cd WorkStack_contract
npm install
```

3. Run tests:
```bash
clarinet test
```

4. Check contract syntax:
```bash
clarinet check
```

## Usage Examples

### Creating a Project

```clarity
(contract-call? .WorkStack create-project
    'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM  ;; client
    'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG  ;; contractor
    "Website Redesign Project"                    ;; description
    u10000000000)                                  ;; total amount (10000 STX)
```

### Adding a Deliverable

```clarity
(contract-call? .WorkStack add-deliverable
    u1                                ;; project-id
    "Homepage mockup and wireframes") ;; description
```

### Submitting a Deliverable

```clarity
(contract-call? .WorkStack submit-deliverable
    u1  ;; project-id
    u0) ;; deliverable-id
```

### Approving a Deliverable

```clarity
(contract-call? .WorkStack approve-deliverable
    u1  ;; project-id
    u0) ;; deliverable-id
```

### Adding Payment Splits

```clarity
;; Give contractor 70% of payments
(contract-call? .WorkStack add-payment-split
    u1                                            ;; project-id
    'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG  ;; recipient (contractor)
    u70)                                          ;; percentage

;; Give designer 30% of payments
(contract-call? .WorkStack add-payment-split
    u1                                            ;; project-id
    'ST3NBRSFKX28FQ2ZJ1MAKX58HKHSDGNV5N7R21XCP  ;; recipient (designer)
    u30)                                          ;; percentage
```

### Creating an Invoice

```clarity
(contract-call? .WorkStack create-invoice
    u1           ;; project-id
    u5000000000) ;; amount (5000 STX)
```

### Paying an Invoice

```clarity
(contract-call? .WorkStack pay-invoice
    u1) ;; invoice-id
```

### Completing a Project

```clarity
(contract-call? .WorkStack complete-project
    u1) ;; project-id
```

## Contract Functions Documentation

### Public Functions

#### `create-project`
Creates a new project with specified client, contractor, description, and budget.

**Parameters:**
- `client` (principal): Client's principal address
- `contractor` (principal): Contractor's principal address
- `description` (string-ascii 256): Project description
- `total-amount` (uint): Total project budget

**Returns:** `(response uint uint)` - Project ID on success

**Access:** Anyone can create a project

---

#### `add-deliverable`
Adds a new deliverable to an existing project.

**Parameters:**
- `project-id` (uint): Target project ID
- `description` (string-ascii 256): Deliverable description

**Returns:** `(response uint uint)` - Deliverable ID on success

**Access:** Client or contractor of the project

**Requirements:** Project must be active

---

#### `submit-deliverable`
Marks a deliverable as submitted for review.

**Parameters:**
- `project-id` (uint): Target project ID
- `deliverable-id` (uint): Target deliverable ID

**Returns:** `(response bool uint)`

**Access:** Contractor only

**Requirements:** Deliverable must be in pending status

---

#### `approve-deliverable`
Approves a submitted deliverable.

**Parameters:**
- `project-id` (uint): Target project ID
- `deliverable-id` (uint): Target deliverable ID

**Returns:** `(response bool uint)`

**Access:** Client only

**Requirements:** Deliverable must be in submitted status

---

#### `reject-deliverable`
Rejects a submitted deliverable and resets it to pending status.

**Parameters:**
- `project-id` (uint): Target project ID
- `deliverable-id` (uint): Target deliverable ID

**Returns:** `(response bool uint)`

**Access:** Client only

**Requirements:** Deliverable must be in submitted status

---

#### `add-payment-split`
Defines payment distribution for a project participant.

**Parameters:**
- `project-id` (uint): Target project ID
- `recipient` (principal): Recipient's principal address
- `percentage` (uint): Payment percentage (0-100)

**Returns:** `(response bool uint)`

**Access:** Client only

**Requirements:** Percentage must be <= 100

---

#### `create-invoice`
Creates an invoice for a project.

**Parameters:**
- `project-id` (uint): Target project ID
- `amount` (uint): Invoice amount

**Returns:** `(response uint uint)` - Invoice ID on success

**Access:** Contractor only

**Requirements:**
- Project must be active
- Amount must not exceed project total

---

#### `pay-invoice`
Processes payment for an invoice with automatic split distribution.

**Parameters:**
- `invoice-id` (uint): Target invoice ID

**Returns:** `(response bool uint)`

**Access:** Client only

**Requirements:**
- Invoice must not be already paid
- All project deliverables must be approved

---

#### `complete-project`
Marks a project as completed.

**Parameters:**
- `project-id` (uint): Target project ID

**Returns:** `(response bool uint)`

**Access:** Client only

**Requirements:**
- Project must be active
- All deliverables must be approved

---

#### `cancel-project`
Cancels an active project.

**Parameters:**
- `project-id` (uint): Target project ID

**Returns:** `(response bool uint)`

**Access:** Client only

**Requirements:** Project must be active

---

### Read-Only Functions

#### `get-project`
Retrieves project details.

**Parameters:**
- `project-id` (uint): Project ID

**Returns:** `(response (optional project-data) none)`

---

#### `get-deliverable`
Retrieves deliverable details.

**Parameters:**
- `project-id` (uint): Project ID
- `deliverable-id` (uint): Deliverable ID

**Returns:** `(response (optional deliverable-data) none)`

---

#### `get-invoice`
Retrieves invoice details.

**Parameters:**
- `invoice-id` (uint): Invoice ID

**Returns:** `(response (optional invoice-data) none)`

---

#### `get-payment-split`
Retrieves payment split for a recipient.

**Parameters:**
- `project-id` (uint): Project ID
- `recipient` (principal): Recipient address

**Returns:** `(response (optional split-data) none)`

---

#### `get-project-counter`
Returns the total number of projects created.

**Returns:** `(response uint none)`

---

#### `get-invoice-counter`
Returns the total number of invoices created.

**Returns:** `(response uint none)`

---

#### `is-project-participant`
Checks if a principal is a project participant.

**Parameters:**
- `project-id` (uint): Project ID
- `participant` (principal): Principal to check

**Returns:** `(response bool none)`

---

#### `get-deliverable-count`
Returns the number of deliverables for a project.

**Parameters:**
- `project-id` (uint): Project ID

**Returns:** `(response uint none)`

---

## Deployment Guide

### Devnet Deployment

1. Start local devnet:
```bash
clarinet integrate
```

2. Deploy contract in console:
```clarity
(contract-call? .WorkStack get-project-counter)
```

### Testnet Deployment

1. Configure testnet settings in `settings/Testnet.toml`

2. Deploy using Clarinet:
```bash
clarinet deploy --testnet
```

3. Verify deployment:
```bash
clarinet console --testnet
```

### Mainnet Deployment

1. Review and audit contract thoroughly

2. Configure mainnet settings in `settings/Mainnet.toml`

3. Deploy with production wallet:
```bash
clarinet deploy --mainnet
```

4. Verify contract on Stacks Explorer

## Workflow

### Typical Project Lifecycle

1. **Project Creation**: Client creates a project with contractor and budget
2. **Setup Payment Splits**: Client defines how payments should be distributed
3. **Add Deliverables**: Client or contractor adds deliverables to track
4. **Deliverable Submission**: Contractor submits completed deliverables
5. **Deliverable Review**: Client approves or rejects submissions
6. **Invoice Creation**: Contractor creates invoice for completed work
7. **Payment Processing**: Client pays invoice (requires approved deliverables)
8. **Project Completion**: Client marks project as completed

## Security Notes

### Access Control

- **Client Privileges**:
  - Approve/reject deliverables
  - Add payment splits
  - Pay invoices
  - Complete or cancel projects

- **Contractor Privileges**:
  - Submit deliverables
  - Create invoices

- **Shared Privileges**:
  - Add deliverables (client or contractor)

### Important Considerations

1. **Payment Verification**: Invoices can only be paid after all deliverables are approved
2. **Status Validation**: All state transitions are validated to prevent invalid operations
3. **Role Enforcement**: Strict role-based access control prevents unauthorized actions
4. **Immutable Records**: All actions are recorded on-chain with block heights for auditability
5. **Payment Split Validation**: While the contract accepts payment splits, full validation logic should be implemented before production use

### Known Limitations

1. **Payment Distribution**: The current implementation marks invoices as paid but does not implement actual STX transfer and distribution logic
2. **Split Validation**: The `validate-splits` function is a placeholder and should be fully implemented to ensure splits total 100%
3. **Deliverable Checking**: The `all-deliverables-approved` function currently only checks the first deliverable; full iteration logic should be implemented

### Recommendations for Production

1. Implement complete STX transfer logic in `pay-invoice`
2. Add comprehensive payment split validation
3. Implement full deliverable approval checking across all deliverables
4. Add emergency pause functionality
5. Implement dispute resolution mechanisms
6. Add time-based milestones and deadlines
7. Consider adding escrow functionality for larger projects
8. Implement comprehensive test coverage
9. Conduct professional security audit before mainnet deployment

## Contributing

Contributions are welcome! Please ensure:

1. All tests pass: `clarinet test`
2. Code follows Clarity best practices
3. Functions are well-documented
4. Security implications are considered

## License

Specify your license here.

## Support

For issues, questions, or contributions, please open an issue in the repository.
