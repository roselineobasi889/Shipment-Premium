# Adaptive Cargo Insurance Protocol

## Overview

The Adaptive Cargo Insurance Protocol is a parametric insurance smart contract built on the Stacks blockchain that dynamically adjusts insurance premiums based on real-time environmental sensor data from cargo shipments. This contract enables automated, transparent, and data-driven insurance coverage for goods in transit.

## Key Features

- **Dynamic Premium Adjustment**: Insurance premiums automatically adjust based on real-time environmental conditions
- **IoT Sensor Integration**: Authorized sensors can submit telemetry data for cargo monitoring
- **Parametric Claims**: Automated claim processing based on environmental thresholds
- **Transparent Risk Assessment**: On-chain risk calculation using temperature, humidity, and shock metrics

## Core Components

### Environmental Monitoring

The system tracks three critical environmental parameters:

- **Temperature**: Optimal range 15-25 degrees (configurable units)
- **Humidity**: Safe threshold up to 60%
- **Shock/Impact**: Tolerance limit at 50 units

### Risk Adjustment Multipliers

Premium adjustments are calculated using basis points (100 = 1.00x):

- Optimal Temperature: 0.80x multiplier
- Extreme Temperature: 1.50x multiplier
- Low Humidity: 0.90x multiplier
- High Humidity: 1.30x multiplier
- Normal Shock: 1.00x multiplier
- Severe Shock: 2.00x multiplier

### Policy Lifecycle States

1. **Active**: Policy is in force and monitoring cargo
2. **Expired**: Policy duration has ended
3. **Claimed**: Claim has been submitted and approved

## Main Functions

### Administrative Functions

**add-authorized-sensor**
```clarity
(add-authorized-sensor (sensor-address principal))
```
Grants authorization to IoT sensors or monitoring devices. Only callable by contract deployer.

**remove-authorized-sensor**
```clarity
(remove-authorized-sensor (sensor-address principal))
```
Revokes sensor authorization. Only callable by contract deployer.

### Cargo Monitoring

**create-cargo-monitoring**
```clarity
(create-cargo-monitoring (starting-temperature uint) (starting-humidity uint) (starting-shock uint))
```
Initializes cargo monitoring with baseline environmental readings. Returns unique cargo ID.

**record-telemetry**
```clarity
(record-telemetry (cargo-identifier uint) (temperature uint) (humidity uint) (shock uint))
```
Records new environmental readings from authorized sensors. Only callable by authorized sensors.

### Insurance Operations

**initiate-coverage**
```clarity
(initiate-coverage (coverage-amount uint) (coverage-duration uint) (cargo-identifier uint))
```
Creates a new insurance policy for a cargo shipment. Automatically calculates risk-adjusted premium based on current environmental conditions.

**adjust-premium**
```clarity
(adjust-premium (policy-identifier uint))
```
Recalculates premium based on current environmental conditions. Can be called to update premium during policy lifecycle.

**submit-premium-payment**
```clarity
(submit-premium-payment (policy-identifier uint))
```
Submits premium payment for an active policy. Transfers STX tokens from policyholder to contract.

**submit-claim**
```clarity
(submit-claim (policy-identifier uint) (requested-amount uint))
```
Submits an insurance claim for damaged or lost cargo. Only callable by policyholder.

**execute-payout**
```clarity
(execute-payout (policy-identifier uint))
```
Executes approved claim payout. Only callable by contract deployer.

### Read-Only Functions

**fetch-policy-details**
```clarity
(fetch-policy-details (policy-identifier uint))
```
Returns complete policy information including coverage amount, premiums, and status.

**fetch-cargo-telemetry**
```clarity
(fetch-cargo-telemetry (cargo-identifier uint))
```
Returns current environmental data for a cargo shipment.

**fetch-active-premium**
```clarity
(fetch-active-premium (policy-identifier uint))
```
Returns the current adjusted premium amount for a policy.

**check-sensor-authorization**
```clarity
(check-sensor-authorization (sensor-address principal))
```
Checks if a sensor address is authorized to submit telemetry data.

**calculate-risk-score**
```clarity
(calculate-risk-score (temperature uint) (humidity uint) (shock uint))
```
Calculates risk multiplier for given environmental parameters without creating a policy.

**fetch-policy-count**
```clarity
(fetch-policy-count)
```
Returns total number of policies issued.

**fetch-cargo-count**
```clarity
(fetch-cargo-count)
```
Returns total number of monitored cargo shipments.

## Usage Workflow

### 1. Setup Phase

1. Deploy the contract
2. Authorize IoT sensors using `add-authorized-sensor`

### 2. Cargo Registration

1. Create cargo monitoring with `create-cargo-monitoring`
2. Receive unique cargo ID for tracking

### 3. Insurance Purchase

1. Initiate coverage with `initiate-coverage` linking to cargo ID
2. System calculates risk-adjusted premium based on current conditions
3. Submit premium payment with `submit-premium-payment`

### 4. Ongoing Monitoring

1. Authorized sensors continuously record telemetry with `record-telemetry`
2. Premium can be adjusted during policy term with `adjust-premium`
3. Monitor environmental conditions via `fetch-cargo-telemetry`

### 5. Claims Process

1. Policyholder submits claim with `submit-claim`
2. Contract deployer reviews and executes payout with `execute-payout`

## Error Codes

- **u100**: Unauthorized access
- **u101**: Policy not found
- **u102**: Policy expired
- **u103**: Invalid premium
- **u104**: Insufficient payment
- **u105**: Claim already processed
- **u106**: Invalid condition value
- **u107**: Policy already exists
- **u108**: Invalid duration
- **u109**: Cargo not found
- **u110**: Sensor not authorized
- **u111**: Invalid input

## Premium Calculation

Base premium is calculated as:
```
base_premium = (coverage_amount * 50) / 1000
```

Risk-adjusted premium incorporates environmental factors:
```
adjusted_premium = (base_premium * risk_multiplier) / 100
```

Risk multiplier is computed from:
```
risk_multiplier = (temp_factor * humidity_factor * shock_factor) / 10000
```

## Security Considerations

- Only contract deployer can authorize sensors and execute payouts
- Policyholders can only interact with their own policies
- All environmental values are validated against maximum thresholds
- Principal addresses are validated to prevent null values
- Cargo and policy identifiers have upper bounds to prevent overflow.