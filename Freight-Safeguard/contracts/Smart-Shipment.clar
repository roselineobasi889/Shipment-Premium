;; Adaptive Cargo Insurance Protocol Smart Contract
;; A parametric insurance system that dynamically adjusts premiums based on real-time environmental sensor data from cargo shipments

;; Authorization and validation error codes
(define-constant ERR-UNAUTHORIZED-ACCESS (err u100))
(define-constant ERR-POLICY-NOT-FOUND (err u101))
(define-constant ERR-POLICY-EXPIRED (err u102))
(define-constant ERR-INVALID-PREMIUM (err u103))
(define-constant ERR-INSUFFICIENT-PAYMENT (err u104))
(define-constant ERR-CLAIM-ALREADY-PROCESSED (err u105))
(define-constant ERR-INVALID-CONDITION-VALUE (err u106))
(define-constant ERR-POLICY-ALREADY-EXISTS (err u107))
(define-constant ERR-INVALID-DURATION (err u108))
(define-constant ERR-CARGO-NOT-FOUND (err u109))
(define-constant ERR-SENSOR-NOT-AUTHORIZED (err u110))
(define-constant ERR-INVALID-INPUT (err u111))

;; Contract administration
(define-constant contract-deployer tx-sender)

;; Risk adjustment multipliers (basis points: 100 = 1.00x)
(define-constant optimal-temperature-factor u80)
(define-constant extreme-temperature-factor u150)
(define-constant low-humidity-factor u90)
(define-constant high-humidity-factor u130)
(define-constant normal-shock-factor u100)
(define-constant severe-shock-factor u200)

;; Environmental thresholds for cargo safety
(define-constant min-safe-temperature u15)
(define-constant max-safe-temperature u25)
(define-constant max-safe-humidity u60)
(define-constant shock-tolerance-limit u50)

;; Premium calculation parameters
(define-constant base-rate-per-thousand u50)

;; Policy lifecycle states
(define-constant status-active u1)
(define-constant status-expired u2)
(define-constant status-claimed u3)

;; Input boundary constraints
(define-constant max-cargo-identifier u1000000)
(define-constant max-policy-identifier u1000000)

;; Core data storage for insurance policies
(define-map policies 
    { policy-id: uint }
    {
        policyholder: principal,
        insured-value: uint,
        baseline-premium: uint,
        adjusted-premium: uint,
        inception-block: uint,
        expiration-block: uint,
        current-status: uint,
        premium-payments: uint,
        approved-claim: uint,
        associated-cargo: uint
    }
)

;; Environmental monitoring data for cargo shipments
(define-map shipment-telemetry
    { cargo-id: uint }
    {
        ambient-temperature: uint,
        relative-humidity: uint,
        impact-severity: uint,
        last-sensor-update: uint,
        cargo-owner: principal
    }
)

;; Registry of authorized IoT sensors and monitoring devices
(define-map sensor-registry { sensor: principal } { authorized: bool })

;; Sequential identifiers for policies and cargo
(define-data-var next-policy-id uint u0)
(define-data-var next-cargo-id uint u0)

;; Validate principal addresses to prevent null or invalid values
(define-private (valid-principal (address principal))
    (not (is-eq address 'SP000000000000000000002Q6VF78))
)

;; Ensure cargo identifier is within acceptable range
(define-private (valid-cargo-identifier (cargo-id uint))
    (and (> cargo-id u0) (<= cargo-id max-cargo-identifier))
)

;; Ensure policy identifier is within acceptable range
(define-private (valid-policy-identifier (policy-id uint))
    (and (> policy-id u0) (<= policy-id max-policy-identifier))
)

;; Grant sensor authorization to IoT devices or monitoring systems
(define-public (add-authorized-sensor (sensor-address principal))
    (begin
        (asserts! (is-eq tx-sender contract-deployer) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (valid-principal sensor-address) ERR-INVALID-INPUT)
        (ok (map-set sensor-registry { sensor: sensor-address } { authorized: true }))
    )
)

;; Revoke authorization from previously approved sensors
(define-public (remove-authorized-sensor (sensor-address principal))
    (begin
        (asserts! (is-eq tx-sender contract-deployer) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (valid-principal sensor-address) ERR-INVALID-INPUT)
        (ok (map-set sensor-registry { sensor: sensor-address } { authorized: false }))
    )
)

;; Initialize cargo monitoring with baseline environmental readings
(define-public (create-cargo-monitoring (starting-temperature uint) (starting-humidity uint) (starting-shock uint))
    (let (
        (new-cargo-identifier (+ (var-get next-cargo-id) u1))
    )
        (asserts! (<= starting-temperature u100) ERR-INVALID-CONDITION-VALUE)
        (asserts! (<= starting-humidity u100) ERR-INVALID-CONDITION-VALUE)
        (asserts! (<= starting-shock u200) ERR-INVALID-CONDITION-VALUE)
        
        (var-set next-cargo-id new-cargo-identifier)
        (map-set shipment-telemetry 
            { cargo-id: new-cargo-identifier }
            {
                ambient-temperature: starting-temperature,
                relative-humidity: starting-humidity,
                impact-severity: starting-shock,
                last-sensor-update: block-height,
                cargo-owner: tx-sender
            }
        )
        (ok new-cargo-identifier)
    )
)

;; Compute risk-based premium adjustment using environmental factors
(define-private (compute-risk-adjustment (temperature uint) (humidity uint) (shock uint))
    (let (
        (temperature-adjustment 
            (if (and (>= temperature min-safe-temperature) (<= temperature max-safe-temperature))
                optimal-temperature-factor
                extreme-temperature-factor
            )
        )
        (humidity-adjustment
            (if (<= humidity max-safe-humidity)
                low-humidity-factor
                high-humidity-factor
            )
        )
        (shock-adjustment
            (if (<= shock shock-tolerance-limit)
                normal-shock-factor
                severe-shock-factor
            )
        )
        (composite-multiplier (/ (* (* temperature-adjustment humidity-adjustment) shock-adjustment) u10000))
    )
        composite-multiplier
    )
)

;; Initiate insurance coverage for cargo shipment
(define-public (initiate-coverage (coverage-amount uint) (coverage-duration uint) (cargo-identifier uint))
    (let (
        (new-policy-identifier (+ (var-get next-policy-id) u1))
        (calculated-base-premium (/ (* coverage-amount base-rate-per-thousand) u1000))
        (validated-cargo cargo-identifier)
    )
        (asserts! (> coverage-amount u0) ERR-INVALID-PREMIUM)
        (asserts! (> coverage-duration u0) ERR-INVALID-DURATION)
        (asserts! (valid-cargo-identifier validated-cargo) ERR-INVALID-INPUT)
        
        (let (
            (telemetry-data (unwrap! (map-get? shipment-telemetry { cargo-id: validated-cargo }) ERR-CARGO-NOT-FOUND))
            (risk-factor (compute-risk-adjustment 
                (get ambient-temperature telemetry-data)
                (get relative-humidity telemetry-data)
                (get impact-severity telemetry-data)
            ))
            (risk-adjusted-premium (/ (* calculated-base-premium risk-factor) u100))
        )
            (asserts! (is-eq tx-sender (get cargo-owner telemetry-data)) ERR-UNAUTHORIZED-ACCESS)
            (asserts! (is-none (map-get? policies { policy-id: new-policy-identifier })) ERR-POLICY-ALREADY-EXISTS)
            
            (var-set next-policy-id new-policy-identifier)
            (map-set policies 
                { policy-id: new-policy-identifier }
                {
                    policyholder: tx-sender,
                    insured-value: coverage-amount,
                    baseline-premium: calculated-base-premium,
                    adjusted-premium: risk-adjusted-premium,
                    inception-block: block-height,
                    expiration-block: (+ block-height coverage-duration),
                    current-status: status-active,
                    premium-payments: u0,
                    approved-claim: u0,
                    associated-cargo: validated-cargo
                }
            )
            (ok new-policy-identifier)
        )
    )
)

;; Record new environmental readings from authorized sensors
(define-public (record-telemetry (cargo-identifier uint) (temperature uint) (humidity uint) (shock uint))
    (let (
        (validated-cargo cargo-identifier)
        (sensor-authorization (default-to { authorized: false } (map-get? sensor-registry { sensor: tx-sender })))
    )
        (asserts! (valid-cargo-identifier validated-cargo) ERR-INVALID-INPUT)
        (asserts! (get authorized sensor-authorization) ERR-SENSOR-NOT-AUTHORIZED)
        (asserts! (<= temperature u100) ERR-INVALID-CONDITION-VALUE)
        (asserts! (<= humidity u100) ERR-INVALID-CONDITION-VALUE)
        (asserts! (<= shock u200) ERR-INVALID-CONDITION-VALUE)
        
        (let (
            (existing-telemetry (unwrap! (map-get? shipment-telemetry { cargo-id: validated-cargo }) ERR-CARGO-NOT-FOUND))
        )
            (map-set shipment-telemetry 
                { cargo-id: validated-cargo }
                {
                    ambient-temperature: temperature,
                    relative-humidity: humidity,
                    impact-severity: shock,
                    last-sensor-update: block-height,
                    cargo-owner: (get cargo-owner existing-telemetry)
                }
            )
            (ok true)
        )
    )
)

;; Recalculate premium based on current environmental conditions
(define-public (adjust-premium (policy-identifier uint))
    (let (
        (validated-policy policy-identifier)
    )
        (asserts! (valid-policy-identifier validated-policy) ERR-INVALID-INPUT)
        
        (let (
            (policy-record (unwrap! (map-get? policies { policy-id: validated-policy }) ERR-POLICY-NOT-FOUND))
            (telemetry-data (unwrap! (map-get? shipment-telemetry { cargo-id: (get associated-cargo policy-record) }) ERR-CARGO-NOT-FOUND))
            (risk-factor (compute-risk-adjustment 
                (get ambient-temperature telemetry-data)
                (get relative-humidity telemetry-data)
                (get impact-severity telemetry-data)
            ))
            (recalculated-premium (/ (* (get baseline-premium policy-record) risk-factor) u100))
        )
            (asserts! (is-eq (get current-status policy-record) status-active) ERR-POLICY-EXPIRED)
            (asserts! (< block-height (get expiration-block policy-record)) ERR-POLICY-EXPIRED)
            
            (map-set policies 
                { policy-id: validated-policy }
                (merge policy-record { adjusted-premium: recalculated-premium })
            )
            (ok recalculated-premium)
        )
    )
)

;; Submit premium payment for active policy
(define-public (submit-premium-payment (policy-identifier uint))
    (let (
        (validated-policy policy-identifier)
    )
        (asserts! (valid-policy-identifier validated-policy) ERR-INVALID-INPUT)
        
        (let (
            (policy-record (unwrap! (map-get? policies { policy-id: validated-policy }) ERR-POLICY-NOT-FOUND))
            (payment-due (get adjusted-premium policy-record))
        )
            (asserts! (is-eq tx-sender (get policyholder policy-record)) ERR-UNAUTHORIZED-ACCESS)
            (asserts! (is-eq (get current-status policy-record) status-active) ERR-POLICY-EXPIRED)
            (asserts! (< block-height (get expiration-block policy-record)) ERR-POLICY-EXPIRED)
            
            (try! (stx-transfer? payment-due tx-sender (as-contract tx-sender)))
            
            (map-set policies 
                { policy-id: validated-policy }
                (merge policy-record { premium-payments: (+ (get premium-payments policy-record) payment-due) })
            )
            (ok payment-due)
        )
    )
)

;; Submit insurance claim for damaged or lost cargo
(define-public (submit-claim (policy-identifier uint) (requested-amount uint))
    (let (
        (validated-policy policy-identifier)
    )
        (asserts! (valid-policy-identifier validated-policy) ERR-INVALID-INPUT)
        (asserts! (> requested-amount u0) ERR-INVALID-PREMIUM)
        
        (let (
            (policy-record (unwrap! (map-get? policies { policy-id: validated-policy }) ERR-POLICY-NOT-FOUND))
        )
            (asserts! (is-eq tx-sender (get policyholder policy-record)) ERR-UNAUTHORIZED-ACCESS)
            (asserts! (is-eq (get current-status policy-record) status-active) ERR-POLICY-EXPIRED)
            (asserts! (is-eq (get approved-claim policy-record) u0) ERR-CLAIM-ALREADY-PROCESSED)
            (asserts! (<= requested-amount (get insured-value policy-record)) ERR-INVALID-PREMIUM)
            
            (map-set policies 
                { policy-id: validated-policy }
                (merge policy-record { 
                    approved-claim: requested-amount,
                    current-status: status-claimed
                })
            )
            (ok true)
        )
    )
)

;; Execute claim payout to policyholder
(define-public (execute-payout (policy-identifier uint))
    (let (
        (validated-policy policy-identifier)
    )
        (asserts! (valid-policy-identifier validated-policy) ERR-INVALID-INPUT)
        (asserts! (is-eq tx-sender contract-deployer) ERR-UNAUTHORIZED-ACCESS)
        
        (let (
            (policy-record (unwrap! (map-get? policies { policy-id: validated-policy }) ERR-POLICY-NOT-FOUND))
            (payout-amount (get approved-claim policy-record))
        )
            (asserts! (is-eq (get current-status policy-record) status-claimed) ERR-POLICY-NOT-FOUND)
            (asserts! (> payout-amount u0) ERR-INVALID-PREMIUM)
            
            (try! (as-contract (stx-transfer? payout-amount tx-sender (get policyholder policy-record))))
            (ok payout-amount)
        )
    )
)

;; Retrieve complete policy information
(define-read-only (fetch-policy-details (policy-identifier uint))
    (if (valid-policy-identifier policy-identifier)
        (map-get? policies { policy-id: policy-identifier })
        none
    )
)

;; Retrieve current cargo environmental data
(define-read-only (fetch-cargo-telemetry (cargo-identifier uint))
    (if (valid-cargo-identifier cargo-identifier)
        (map-get? shipment-telemetry { cargo-id: cargo-identifier })
        none
    )
)

;; Get current premium amount for specific policy
(define-read-only (fetch-active-premium (policy-identifier uint))
    (if (valid-policy-identifier policy-identifier)
        (match (map-get? policies { policy-id: policy-identifier })
            policy-record (some (get adjusted-premium policy-record))
            none
        )
        none
    )
)

;; Check authorization status of sensor device
(define-read-only (check-sensor-authorization (sensor-address principal))
    (if (valid-principal sensor-address)
        (match (map-get? sensor-registry { sensor: sensor-address })
            sensor-record (get authorized sensor-record)
            false
        )
        false
    )
)

;; Calculate risk multiplier for given environmental parameters
(define-read-only (calculate-risk-score (temperature uint) (humidity uint) (shock uint))
    (if (and (<= temperature u100) (<= humidity u100) (<= shock u200))
        (some (compute-risk-adjustment temperature humidity shock))
        none
    )
)

;; Get total number of policies issued
(define-read-only (fetch-policy-count)
    (var-get next-policy-id)
)

;; Get total number of monitored cargo shipments
(define-read-only (fetch-cargo-count)
    (var-get next-cargo-id)
)