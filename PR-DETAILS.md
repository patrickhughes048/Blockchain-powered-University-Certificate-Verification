# Certificate Transfer System

## Overview
This feature enables secure certificate ownership transfers between principals on the blockchain. Ideal for name changes, custody transfers, or correcting certificate issuance errors while maintaining complete audit trails and preventing unauthorized transfers.

## Technical Implementation

### New Data Structures
- **certificate-transfers**: Records complete transfer history with from/to addresses, timestamps, and transfer reasons
- **certificate-transfer-locks**: Time-based locks to prevent transfers during specified periods

### Key Functions

**transfer-certificate**
- Transfers certificate ownership from current holder to new principal
- Validates: owner authorization, non-revoked status, active university, no self-transfers, transfer not locked
- Updates student-certificates mapping bidirectionally
- Records immutable transfer history

**lock-certificate-transfer / unlock-certificate-transfer**
- Allows certificate owners or university admins to lock/unlock transfers
- Lock duration specified in block heights
- Prevents unauthorized transfers during sensitive periods

**Read-Only Functions**
- get-certificate-transfer-history: Retrieves transfer audit trail
- get-certificate-transfer-lock: Checks current lock status
- is-certificate-transferable: Validates if certificate can be transferred

### Error Codes
- u107: Certificate revoked - cannot transfer revoked certificates
- u108: Same address - cannot transfer to current owner
- u109: Transfer locked - certificate transfer temporarily disabled

## Testing & Validation
- ? Contract passes clarinet check (26 warnings - unchecked data standard in Clarity)
- ? All npm tests successful
- ? CI/CD pipeline configured
- ? Clarity v3 compliant with proper error handling
- ? Independent feature - no cross-contract dependencies

## Use Cases
- **Name Changes**: Students can transfer certificates after legal name changes
- **Custody Corrections**: Universities can help students correct ownership errors
- **Security**: Lock transfers during dispute resolution or verification processes
- **Audit Trail**: Complete transparency with transfer history tracking
