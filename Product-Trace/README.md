# Supply Chain Authentication Contract

A Clarity smart contract for product authentication and supply chain tracking on the Stacks blockchain.

## Overview

This contract provides a comprehensive solution for tracking products throughout their supply chain lifecycle. It enables product registration, authentication verification, and transaction recording to ensure product authenticity and maintain a transparent supply chain history.

## Core Features

### Product Registration
- Register products with unique identifiers and serial numbers
- Store product information including batch numbers and expiration dates
- Prevent duplicate registrations through serial number validation
- Track product ownership from registration

### Authentication Verification
- Verify product authenticity by product ID or serial number
- Maintain verification history with consumer and timestamp data
- Track verification counts per product
- Support multiple verification events per product

### Supply Chain Tracking
- Record transaction events throughout the product lifecycle
- Support multiple transaction types: produced, shipped, received, inspected, transferred
- Maintain complete transaction history per product
- Validate product movement through the supply chain

### Data Management
- Update product information including serial numbers, batch numbers, expiration dates, and product info
- Owner-only update permissions for data modifications
- Serial number to product ID mapping for quick lookups

## Data Structures

### Products Map
Stores core product information indexed by product-id.

Fields:
- is-authentic: boolean indicating product authenticity status
- product-info: descriptive information about the product (max 256 characters)
- serial-number: unique serial identifier (max 64 characters)
- batch-number: manufacturing batch identifier (max 64 characters)
- expiration-date: product expiration date (max 10 characters)
- owner: principal address of the product owner
- registered-at: block height at registration time

### Serial to Product ID Map
Maps serial numbers to product IDs for reverse lookups.

### Verification History Map
Stores individual verification events indexed by verification-id.

Fields:
- product-id: associated product identifier
- consumer-id: principal of the consumer performing verification
- timestamp: verification event timestamp
- verified-by: principal who recorded the verification

### Transaction History Map
Stores supply chain transaction events indexed by transaction-id.

Fields:
- product-id: associated product identifier
- transaction-type: type of transaction event
- timestamp: transaction event timestamp
- executor: principal who executed the transaction

### Count Maps
- product-verification-count: tracks total verifications per product
- product-transaction-count: tracks total transactions per product

## Error Codes

- ERR-PRODUCT-EXISTS (u100): Product ID already registered
- ERR-PRODUCT-NOT-FOUND (u101): Product ID does not exist
- ERR-INVALID-FIELD (u102): Invalid or empty field provided
- ERR-CANNOT-UPDATE (u103): Update operation not permitted
- ERR-INVALID-TRANSACTION-TYPE (u104): Transaction type not recognized
- ERR-SERIAL-EXISTS (u105): Serial number already in use
- ERR-UNAUTHORIZED (u106): Caller not authorized for this operation
- ERR-INVALID-EXPIRATION-DATE (u107): Invalid expiration date format
- ERR-INVALID-PRODUCT-ID (u108): Product ID must be greater than zero
- ERR-INVALID-TIMESTAMP (u109): Timestamp must be greater than zero
- ERR-INVALID-PRINCIPAL (u110): Invalid principal address provided

## Read-Only Functions

### get-product
Retrieves product information by product ID.

Parameters:
- product-id: uint

Returns:
- Product data tuple or ERR-PRODUCT-NOT-FOUND

### get-product-by-serial
Retrieves product information by serial number.

Parameters:
- serial-number: string-ascii 64

Returns:
- Product data tuple or ERR-PRODUCT-NOT-FOUND

### get-verification-history
Returns verification count summary for a product.

Parameters:
- product-id: uint

Returns:
- Tuple containing product-id and total-verifications count

### get-verification-details
Retrieves details of a specific verification event.

Parameters:
- verification-id: uint

Returns:
- Verification data tuple or ERR-PRODUCT-NOT-FOUND

### validate-movement
Validates whether a product has authentic status and transaction history.

Parameters:
- product-id: uint

Returns:
- Boolean indicating validity or ERR-PRODUCT-NOT-FOUND

### get-transaction-history
Returns transaction count summary for a product.

Parameters:
- product-id: uint

Returns:
- Tuple containing product-id and total-transactions count

### get-transaction-details
Retrieves details of a specific transaction event.

Parameters:
- transaction-id: uint

Returns:
- Transaction data tuple or ERR-PRODUCT-NOT-FOUND

## Public Functions

### register-product
Registers a new product in the system.

Parameters:
- product-id: uint
- serial-number: string-ascii 64
- batch-number: string-ascii 64
- expiration-date: string-ascii 10
- product-info: string-ascii 256

Returns:
- ok true on success
- Error if product-id or serial-number already exists
- Error if any field is invalid

Validations:
- Product ID must be greater than zero
- Serial number must not already exist
- All string fields must be non-empty

### update-serial-number
Updates the serial number of an existing product. Owner-only function.

Parameters:
- product-id: uint
- new-serial: string-ascii 64

Returns:
- ok true on success
- ERR-PRODUCT-NOT-FOUND if product does not exist
- ERR-UNAUTHORIZED if caller is not the product owner
- ERR-INVALID-FIELD if new serial is empty

### update-batch-number
Updates the batch number of an existing product. Owner-only function.

Parameters:
- product-id: uint
- new-batch: string-ascii 64

Returns:
- ok true on success
- ERR-PRODUCT-NOT-FOUND if product does not exist
- ERR-UNAUTHORIZED if caller is not the product owner
- ERR-INVALID-FIELD if new batch is empty

### update-expiration-date
Updates the expiration date of an existing product. Owner-only function.

Parameters:
- product-id: uint
- new-date: string-ascii 10

Returns:
- ok true on success
- ERR-PRODUCT-NOT-FOUND if product does not exist
- ERR-UNAUTHORIZED if caller is not the product owner
- ERR-INVALID-EXPIRATION-DATE if new date is empty

### update-product-info
Updates the product information of an existing product. Owner-only function.

Parameters:
- product-id: uint
- new-info: string-ascii 256

Returns:
- ok true on success
- ERR-PRODUCT-NOT-FOUND if product does not exist
- ERR-UNAUTHORIZED if caller is not the product owner
- ERR-INVALID-FIELD if new info is empty

### verify-product
Verifies product authenticity by product ID.

Parameters:
- product-id: uint

Returns:
- Product data tuple if authentic
- ERR-PRODUCT-NOT-FOUND if product does not exist or is not authentic

### verify-by-serial
Verifies product authenticity by serial number.

Parameters:
- serial-number: string-ascii 64

Returns:
- Product data tuple if authentic
- ERR-PRODUCT-NOT-FOUND if product does not exist or is not authentic

### update-verification-history
Records a new verification event for a product.

Parameters:
- product-id: uint
- consumer-id: principal
- timestamp: uint

Returns:
- ok verification-id on success
- ERR-PRODUCT-NOT-FOUND if product does not exist or is not authentic
- ERR-INVALID-PRODUCT-ID if product-id is zero
- ERR-INVALID-TIMESTAMP if timestamp is zero
- ERR-INVALID-PRINCIPAL if consumer-id equals tx-sender

Notes:
- Increments the verification count for the product
- Generates a unique verification-id for the event
- Consumer-id must differ from the transaction sender

### record-transaction
Records a new supply chain transaction event for a product.

Parameters:
- product-id: uint
- transaction-type: string-ascii 32
- timestamp: uint

Returns:
- ok transaction-id on success
- ERR-PRODUCT-NOT-FOUND if product does not exist
- ERR-INVALID-TRANSACTION-TYPE if transaction type is not valid
- ERR-INVALID-PRODUCT-ID if product-id is zero
- ERR-INVALID-TIMESTAMP if timestamp is zero

Valid Transaction Types:
- produced
- shipped
- received
- inspected
- transferred

Notes:
- Increments the transaction count for the product
- Generates a unique transaction-id for the event
- Records the executor as tx-sender