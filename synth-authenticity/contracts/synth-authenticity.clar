;; SynthAuthenticity - Blockchain Supply Chain Authentication Platform
;; A revolutionary platform for tamper-proof product genealogy and authenticity verification

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-invalid-status (err u104))
(define-constant err-expired (err u105))

;; Data Variables
(define-data-var platform-fee uint u100) ;; Fee in microstacks
(define-data-var total-products uint u0)
(define-data-var total-verifications uint u0)

;; Product Status Types
(define-constant status-authentic u1)
(define-constant status-pending u2)
(define-constant status-flagged u3)
(define-constant status-counterfeit u4)

;; Data Maps

;; Product Registry - Core product information
(define-map products
    { product-id: uint }
    {
        manufacturer: principal,
        product-hash: (buff 32),
        timestamp: uint,
        status: uint,
        category: (string-ascii 50),
        verification-count: uint,
        authenticity-score: uint
    }
)

;; Product Genealogy - Supply chain tracking
(define-map product-genealogy
    { product-id: uint, sequence: uint }
    {
        handler: principal,
        location: (string-ascii 100),
        timestamp: uint,
        action: (string-ascii 50),
        verified: bool
    }
)

;; Manufacturer Registry
(define-map manufacturers
    { manufacturer: principal }
    {
        registered: bool,
        reputation-score: uint,
        products-registered: uint,
        verification-accuracy: uint
    }
)

;; Validator Registry - For Proof-of-Authenticity consensus
(define-map validators
    { validator: principal }
    {
        active: bool,
        stake: uint,
        successful-validations: uint,
        failed-validations: uint,
        reputation: uint
    }
)

;; Authenticity Tokens - Tradeable verification tokens
(define-map authenticity-tokens
    { token-id: uint }
    {
        product-id: uint,
        owner: principal,
        issued-at: uint,
        expires-at: uint,
        transferable: bool
    }
)

;; Verification Records
(define-map verifications
    { verification-id: uint }
    {
        product-id: uint,
        validator: principal,
        timestamp: uint,
        result: bool,
        confidence-score: uint
    }
)

;; Read-only functions

(define-read-only (get-product (product-id uint))
    (map-get? products { product-id: product-id })
)

(define-read-only (get-product-genealogy (product-id uint) (sequence uint))
    (map-get? product-genealogy { product-id: product-id, sequence: sequence })
)

(define-read-only (get-manufacturer (manufacturer principal))
    (map-get? manufacturers { manufacturer: manufacturer })
)

(define-read-only (get-validator (validator principal))
    (map-get? validators { validator: validator })
)

(define-read-only (get-authenticity-token (token-id uint))
    (map-get? authenticity-tokens { token-id: token-id })
)

(define-read-only (get-verification (verification-id uint))
    (map-get? verifications { verification-id: verification-id })
)

(define-read-only (get-total-products)
    (ok (var-get total-products))
)

(define-read-only (get-total-verifications)
    (ok (var-get total-verifications))
)

(define-read-only (get-platform-fee)
    (ok (var-get platform-fee))
)

(define-read-only (is-authentic (product-id uint))
    (match (map-get? products { product-id: product-id })
        product (ok (is-eq (get status product) status-authentic))
        (err err-not-found)
    )
)

;; Public functions

;; Register a new manufacturer
(define-public (register-manufacturer)
    (let
        (
            (caller tx-sender)
        )
        (asserts! (is-none (map-get? manufacturers { manufacturer: caller })) err-already-exists)
        (ok (map-set manufacturers
            { manufacturer: caller }
            {
                registered: true,
                reputation-score: u100,
                products-registered: u0,
                verification-accuracy: u100
            }
        ))
    )
)

;; Register a new product
(define-public (register-product 
    (product-hash (buff 32))
    (category (string-ascii 50)))
    (let
        (
            (caller tx-sender)
            (new-product-id (+ (var-get total-products) u1))
        )
        ;; Verify manufacturer is registered
        (asserts! (is-some (map-get? manufacturers { manufacturer: caller })) err-unauthorized)
        
        ;; Register the product
        (map-set products
            { product-id: new-product-id }
            {
                manufacturer: caller,
                product-hash: product-hash,
                timestamp: block-height,
                status: status-pending,
                category: category,
                verification-count: u0,
                authenticity-score: u0
            }
        )
        
        ;; Initialize genealogy
        (map-set product-genealogy
            { product-id: new-product-id, sequence: u0 }
            {
                handler: caller,
                location: "ORIGIN",
                timestamp: block-height,
                action: "MANUFACTURED",
                verified: true
            }
        )
        
        ;; Update manufacturer stats
        (match (map-get? manufacturers { manufacturer: caller })
            manufacturer-data
                (map-set manufacturers
                    { manufacturer: caller }
                    (merge manufacturer-data { products-registered: (+ (get products-registered manufacturer-data) u1) })
                )
            false
        )
        
        ;; Update total products
        (var-set total-products new-product-id)
        
        (ok new-product-id)
    )
)

;; Add supply chain record to product genealogy
(define-public (add-genealogy-record
    (product-id uint)
    (location (string-ascii 100))
    (action (string-ascii 50)))
    (let
        (
            (caller tx-sender)
        )
        ;; Verify product exists
        (asserts! (is-some (map-get? products { product-id: product-id })) err-not-found)
        
        ;; Find next sequence number
        (let
            (
                (next-seq (get-next-sequence product-id))
            )
            (ok (map-set product-genealogy
                { product-id: product-id, sequence: next-seq }
                {
                    handler: caller,
                    location: location,
                    timestamp: block-height,
                    action: action,
                    verified: false
                }
            ))
        )
    )
)

;; Register as a validator
(define-public (register-validator (stake-amount uint))
    (let
        (
            (caller tx-sender)
        )
        (asserts! (is-none (map-get? validators { validator: caller })) err-already-exists)
        (asserts! (>= stake-amount u1000) err-unauthorized)
        
        (ok (map-set validators
            { validator: caller }
            {
                active: true,
                stake: stake-amount,
                successful-validations: u0,
                failed-validations: u0,
                reputation: u100
            }
        ))
    )
)

;; Verify product authenticity
(define-public (verify-product (product-id uint) (is-authentic-result bool) (confidence uint))
    (let
        (
            (caller tx-sender)
            (verification-id (+ (var-get total-verifications) u1))
        )
        ;; Check validator is registered
        (asserts! (is-some (map-get? validators { validator: caller })) err-unauthorized)
        
        ;; Check product exists
        (asserts! (is-some (map-get? products { product-id: product-id })) err-not-found)
        
        ;; Record verification
        (map-set verifications
            { verification-id: verification-id }
            {
                product-id: product-id,
                validator: caller,
                timestamp: block-height,
                result: is-authentic-result,
                confidence-score: confidence
            }
        )
        
        ;; Update product verification count and status
        (match (map-get? products { product-id: product-id })
            product-data
                (let
                    (
                        (new-count (+ (get verification-count product-data) u1))
                        (new-status (if is-authentic-result status-authentic status-flagged))
                    )
                    (map-set products
                        { product-id: product-id }
                        (merge product-data {
                            verification-count: new-count,
                            status: new-status,
                            authenticity-score: confidence
                        })
                    )
                )
            false
        )
        
        ;; Update validator stats
        (match (map-get? validators { validator: caller })
            validator-data
                (map-set validators
                    { validator: caller }
                    (merge validator-data {
                        successful-validations: (if is-authentic-result
                            (+ (get successful-validations validator-data) u1)
                            (get successful-validations validator-data)
                        ),
                        failed-validations: (if (not is-authentic-result)
                            (+ (get failed-validations validator-data) u1)
                            (get failed-validations validator-data)
                        )
                    })
                )
            false
        )
        
        (var-set total-verifications verification-id)
        
        (ok verification-id)
    )
)

;; Issue authenticity token
(define-public (issue-authenticity-token (product-id uint) (expiry-blocks uint))
    (let
        (
            (caller tx-sender)
            (token-id (+ (var-get total-verifications) (var-get total-products)))
            (product (unwrap! (map-get? products { product-id: product-id }) (err err-not-found)))
        )
        (asserts! (is-eq (get manufacturer product) caller) (err err-unauthorized))
        (asserts! (is-eq (get status product) status-authentic) (err err-invalid-status))
        
        (map-set authenticity-tokens
            { token-id: token-id }
            {
                product-id: product-id,
                owner: caller,
                issued-at: block-height,
                expires-at: (+ block-height expiry-blocks),
                transferable: true
            }
        )
        (ok token-id)
    )
)

;; Transfer authenticity token
(define-public (transfer-authenticity-token (token-id uint) (recipient principal))
    (let
        (
            (caller tx-sender)
            (token-data (unwrap! (map-get? authenticity-tokens { token-id: token-id }) (err err-not-found)))
        )
        (asserts! (is-eq (get owner token-data) caller) (err err-unauthorized))
        (asserts! (get transferable token-data) (err err-unauthorized))
        (asserts! (< block-height (get expires-at token-data)) (err err-expired))
        
        (map-set authenticity-tokens
            { token-id: token-id }
            (merge token-data { owner: recipient })
        )
        (ok true)
    )
)

;; Flag product as counterfeit
(define-public (flag-counterfeit (product-id uint))
    (let
        (
            (caller tx-sender)
            (product-data (unwrap! (map-get? products { product-id: product-id }) (err err-not-found)))
        )
        ;; Only validators can flag
        (asserts! (is-some (map-get? validators { validator: caller })) (err err-unauthorized))
        
        (map-set products
            { product-id: product-id }
            (merge product-data { status: status-counterfeit })
        )
        (ok true)
    )
)

;; Admin functions

(define-public (update-platform-fee (new-fee uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (ok (var-set platform-fee new-fee))
    )
)

;; Private functions

(define-private (get-next-sequence (product-id uint))
    (let
        (
            (check-seq u0)
        )
        ;; Simple increment - in production would iterate to find next available
        (+ check-seq u1)
    )
)
