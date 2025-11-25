# RacingLegends - Elite Vehicle Marketplace

A Clarity smart contract for managing racing vehicles as NFTs on the Stacks blockchain. This contract enables vehicle creation, marketplace listings, and automated royalty distributions.

## Overview

RacingLegends provides a complete NFT marketplace system where manufacturers can build unique racing vehicles, list them for sale, and earn royalties on secondary sales. The contract includes role-based access control with a garage boss administrator.

## Features

- **NFT Vehicle Creation**: Manufacturers can mint unique racing vehicles with custom specifications
- **Marketplace Functionality**: List vehicles for sale and manage dealership inventory
- **Royalty System**: Automatic commission payments to original manufacturers on all sales
- **Access Control**: Garage boss role for contract administration
- **Owner Management**: Transfer vehicle ownership securely

## Contract Functions

### Administrative Functions

#### `crown-new-boss`
```clarity
(crown-new-boss (incoming-boss principal))
```
Transfers garage boss privileges to a new principal. Only callable by current boss.

#### `who-is-boss`
```clarity
(who-is-boss)
```
Returns the current garage boss principal.

### Vehicle Management

#### `manufacture`
```clarity
(manufacture (specs (string-ascii 256)) (commission uint))
```
Mints a new racing vehicle NFT with specifications and commission rate.
- `specs`: Vehicle description (max 256 characters)
- `commission`: Royalty percentage in basis points (max 1000 = 10%)
- Returns: Vehicle serial number

#### `check-vehicle`
```clarity
(check-vehicle (vehicle-serial uint))
```
Retrieves vehicle details including owner, manufacturer, specs, and commission.

### Marketplace Functions

#### `put-on-lot`
```clarity
(put-on-lot (vehicle-serial uint) (asking-price uint))
```
Lists a vehicle for sale. Only the current owner can list their vehicle.

#### `pull-from-lot`
```clarity
(pull-from-lot (vehicle-serial uint))
```
Removes a vehicle from the marketplace. Only the dealer can delist.

#### `purchase-vehicle`
```clarity
(purchase-vehicle (vehicle-serial uint))
```
Purchases a listed vehicle. Automatically distributes payment between the seller and original manufacturer based on the commission rate.

#### `check-deal`
```clarity
(check-deal (vehicle-serial uint))
```
Returns marketplace listing details including price and dealer.

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | access-denied | Caller lacks required permissions |
| u101 | ownership-mismatch | Caller doesn't own the vehicle |
| u102 | dealership-closed | Vehicle not listed for sale |
| u103 | underbid | Price must be greater than zero |
| u104 | vehicle-unavailable | Vehicle doesn't exist |
| u105 | spec-error | Invalid specifications |
| u106 | cut-overflow | Commission exceeds 10% limit |
| u107 | invalid-address | Invalid principal address |

## Usage Example

```clarity
;; Manufacture a new vehicle with 5% commission
(contract-call? .racing-legends manufacture "Turbo-X 3000, Red, V8 Engine" u500)

;; List vehicle for 1000 STX
(contract-call? .racing-legends put-on-lot u1 u1000000000)

;; Purchase the vehicle (as different user)
(contract-call? .racing-legends purchase-vehicle u1)
```

## Commission Calculation

Commissions are calculated in basis points (1 basis point = 0.01%):
- Commission of u500 = 5%
- Maximum allowed: u1000 = 10%
- On a 1000 STX sale with 5% commission: 50 STX to manufacturer, 950 STX to seller

## Security Features

- Principal validation to prevent zero address usage
- Ownership verification for all transfer operations
- Commission cap to prevent excessive fees
- NFT standard compliance for secure transfers

