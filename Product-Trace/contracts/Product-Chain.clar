;; supply-chain-auth-contract
;; Product authentication and supply chain tracking system

;; Data Variables
(define-data-var next-verification-id uint u0)
(define-data-var next-transaction-id uint u0)

;; Data Maps
(define-map products
    { product-id: uint }
    {
        is-authentic: bool,
        product-info: (string-ascii 256),
        serial-number: (string-ascii 64),
        batch-number: (string-ascii 64),
        expiration-date: (string-ascii 10),
        owner: principal,
        registered-at: uint
    }
)

(define-map serial-to-product-id
    { serial-number: (string-ascii 64) }
    { product-id: uint }
)

(define-map verification-history
    { verification-id: uint }
    {
        product-id: uint,
        consumer-id: principal,
        timestamp: uint,
        verified-by: principal
    }
)

(define-map product-verification-count
    { product-id: uint }
    { count: uint }
)

(define-map transaction-history
    { transaction-id: uint }
    {
        product-id: uint,
        transaction-type: (string-ascii 32),
        timestamp: uint,
        executor: principal
    }
)

(define-map product-transaction-count
    { product-id: uint }
    { count: uint }
)

;; Error Constants
(define-constant ERR-PRODUCT-EXISTS (err u100))
(define-constant ERR-PRODUCT-NOT-FOUND (err u101))
(define-constant ERR-INVALID-FIELD (err u102))
(define-constant ERR-CANNOT-UPDATE (err u103))
(define-constant ERR-INVALID-TRANSACTION-TYPE (err u104))
(define-constant ERR-SERIAL-EXISTS (err u105))
(define-constant ERR-UNAUTHORIZED (err u106))
(define-constant ERR-INVALID-EXPIRATION-DATE (err u107))
(define-constant ERR-INVALID-PRODUCT-ID (err u108))
(define-constant ERR-INVALID-TIMESTAMP (err u109))
(define-constant ERR-INVALID-PRINCIPAL (err u110))

;; Read-Only Functions
(define-read-only (get-product (product-id uint))
    (ok (unwrap! (map-get? products { product-id: product-id }) ERR-PRODUCT-NOT-FOUND))
)

(define-read-only (get-verification-history (product-id uint))
    (let
        (
            (verification-count-data (default-to { count: u0 } (map-get? product-verification-count { product-id: product-id })))
            (count (get count verification-count-data))
        )
        (ok { product-id: product-id, total-verifications: count })
    )
)

(define-read-only (get-verification-details (verification-id uint))
    (ok (unwrap! (map-get? verification-history { verification-id: verification-id }) ERR-PRODUCT-NOT-FOUND))
)

(define-read-only (validate-movement (product-id uint))
    (let
        (
            (product-data (unwrap! (map-get? products { product-id: product-id }) ERR-PRODUCT-NOT-FOUND))
            (transaction-count-data (default-to { count: u0 } (map-get? product-transaction-count { product-id: product-id })))
            (transaction-count (get count transaction-count-data))
        )
        (ok (and (get is-authentic product-data) (> transaction-count u0)))
    )
)

(define-read-only (get-transaction-history (product-id uint))
    (let
        (
            (transaction-count-data (default-to { count: u0 } (map-get? product-transaction-count { product-id: product-id })))
            (count (get count transaction-count-data))
        )
        (ok { product-id: product-id, total-transactions: count })
    )
)

(define-read-only (get-transaction-details (transaction-id uint))
    (ok (unwrap! (map-get? transaction-history { transaction-id: transaction-id }) ERR-PRODUCT-NOT-FOUND))
)

(define-read-only (get-product-by-serial (serial-number (string-ascii 64)))
    (let
        (
            (product-id-data (unwrap! (map-get? serial-to-product-id { serial-number: serial-number }) ERR-PRODUCT-NOT-FOUND))
            (product-id (get product-id product-id-data))
        )
        (ok (unwrap! (map-get? products { product-id: product-id }) ERR-PRODUCT-NOT-FOUND))
    )
)

;; Private Functions
(define-private (is-valid-transaction-type (transaction-type (string-ascii 32)))
    (or 
        (is-eq transaction-type "produced")
        (is-eq transaction-type "shipped")
        (is-eq transaction-type "received")
        (is-eq transaction-type "inspected")
        (is-eq transaction-type "transferred")
    )
)

;; Public Functions
(define-public (register-product 
    (product-id uint)
    (serial-number (string-ascii 64))
    (batch-number (string-ascii 64))
    (expiration-date (string-ascii 10))
    (product-info (string-ascii 256))
)
    (let
        (
            (existing-product (map-get? products { product-id: product-id }))
            (existing-serial (map-get? serial-to-product-id { serial-number: serial-number }))
            (validated-product-id (asserts! (> product-id u0) ERR-INVALID-PRODUCT-ID))
            (validated-serial (asserts! (> (len serial-number) u0) ERR-INVALID-FIELD))
            (validated-batch (asserts! (> (len batch-number) u0) ERR-INVALID-FIELD))
            (validated-expiration (asserts! (> (len expiration-date) u0) ERR-INVALID-EXPIRATION-DATE))
            (validated-info (asserts! (> (len product-info) u0) ERR-INVALID-FIELD))
        )
        (asserts! (is-none existing-product) ERR-PRODUCT-EXISTS)
        (asserts! (is-none existing-serial) ERR-SERIAL-EXISTS)
        
        (map-set products
            { product-id: product-id }
            {
                is-authentic: true,
                product-info: product-info,
                serial-number: serial-number,
                batch-number: batch-number,
                expiration-date: expiration-date,
                owner: tx-sender,
                registered-at: stacks-block-height
            }
        )
        
        (map-set serial-to-product-id
            { serial-number: serial-number }
            { product-id: product-id }
        )
        
        (map-set product-verification-count
            { product-id: product-id }
            { count: u0 }
        )
        
        (map-set product-transaction-count
            { product-id: product-id }
            { count: u0 }
        )
        
        (ok true)
    )
)

(define-public (update-serial-number (product-id uint) (new-serial (string-ascii 64)))
    (let
        (
            (validated-product-id (asserts! (> product-id u0) ERR-INVALID-PRODUCT-ID))
            (product-data (unwrap! (map-get? products { product-id: product-id }) ERR-PRODUCT-NOT-FOUND))
            (product-owner (get owner product-data))
        )
        (asserts! (is-eq tx-sender product-owner) ERR-UNAUTHORIZED)
        (asserts! (> (len new-serial) u0) ERR-INVALID-FIELD)
        
        (map-set products
            { product-id: product-id }
            (merge product-data { serial-number: new-serial })
        )
        (ok true)
    )
)

(define-public (update-batch-number (product-id uint) (new-batch (string-ascii 64)))
    (let
        (
            (validated-product-id (asserts! (> product-id u0) ERR-INVALID-PRODUCT-ID))
            (product-data (unwrap! (map-get? products { product-id: product-id }) ERR-PRODUCT-NOT-FOUND))
            (product-owner (get owner product-data))
        )
        (asserts! (is-eq tx-sender product-owner) ERR-UNAUTHORIZED)
        (asserts! (> (len new-batch) u0) ERR-INVALID-FIELD)
        
        (map-set products
            { product-id: product-id }
            (merge product-data { batch-number: new-batch })
        )
        (ok true)
    )
)

(define-public (update-expiration-date (product-id uint) (new-date (string-ascii 10)))
    (let
        (
            (validated-product-id (asserts! (> product-id u0) ERR-INVALID-PRODUCT-ID))
            (product-data (unwrap! (map-get? products { product-id: product-id }) ERR-PRODUCT-NOT-FOUND))
            (product-owner (get owner product-data))
        )
        (asserts! (is-eq tx-sender product-owner) ERR-UNAUTHORIZED)
        (asserts! (> (len new-date) u0) ERR-INVALID-EXPIRATION-DATE)
        
        (map-set products
            { product-id: product-id }
            (merge product-data { expiration-date: new-date })
        )
        (ok true)
    )
)

(define-public (update-product-info (product-id uint) (new-info (string-ascii 256)))
    (let
        (
            (validated-product-id (asserts! (> product-id u0) ERR-INVALID-PRODUCT-ID))
            (product-data (unwrap! (map-get? products { product-id: product-id }) ERR-PRODUCT-NOT-FOUND))
            (product-owner (get owner product-data))
        )
        (asserts! (is-eq tx-sender product-owner) ERR-UNAUTHORIZED)
        (asserts! (> (len new-info) u0) ERR-INVALID-FIELD)
        
        (map-set products
            { product-id: product-id }
            (merge product-data { product-info: new-info })
        )
        (ok true)
    )
)

(define-public (verify-product (product-id uint))
    (let
        (
            (product-data (unwrap! (map-get? products { product-id: product-id }) ERR-PRODUCT-NOT-FOUND))
        )
        (asserts! (get is-authentic product-data) ERR-PRODUCT-NOT-FOUND)
        (ok product-data)
    )
)

(define-public (verify-by-serial (serial-number (string-ascii 64)))
    (let
        (
            (product-id-data (unwrap! (map-get? serial-to-product-id { serial-number: serial-number }) ERR-PRODUCT-NOT-FOUND))
            (product-id (get product-id product-id-data))
            (product-data (unwrap! (map-get? products { product-id: product-id }) ERR-PRODUCT-NOT-FOUND))
        )
        (asserts! (get is-authentic product-data) ERR-PRODUCT-NOT-FOUND)
        (ok product-data)
    )
)

(define-public (update-verification-history 
    (product-id uint)
    (consumer-id principal)
    (timestamp uint)
)
    (let
        (
            (validated-product-id (asserts! (> product-id u0) ERR-INVALID-PRODUCT-ID))
            (validated-timestamp (asserts! (> timestamp u0) ERR-INVALID-TIMESTAMP))
            (validated-consumer (asserts! (not (is-eq consumer-id tx-sender)) ERR-INVALID-PRINCIPAL))
            (product-data (unwrap! (map-get? products { product-id: product-id }) ERR-PRODUCT-NOT-FOUND))
            (verification-id (var-get next-verification-id))
            (verification-count-data (default-to { count: u0 } (map-get? product-verification-count { product-id: product-id })))
            (current-count (get count verification-count-data))
        )
        (asserts! (get is-authentic product-data) ERR-PRODUCT-NOT-FOUND)
        
        (map-set verification-history
            { verification-id: verification-id }
            {
                product-id: product-id,
                consumer-id: consumer-id,
                timestamp: timestamp,
                verified-by: tx-sender
            }
        )
        
        (map-set product-verification-count
            { product-id: product-id }
            { count: (+ current-count u1) }
        )
        
        (var-set next-verification-id (+ verification-id u1))
        (ok verification-id)
    )
)

(define-public (record-transaction 
    (product-id uint)
    (transaction-type (string-ascii 32))
    (timestamp uint)
)
    (let
        (
            (validated-product-id (asserts! (> product-id u0) ERR-INVALID-PRODUCT-ID))
            (validated-timestamp (asserts! (> timestamp u0) ERR-INVALID-TIMESTAMP))
            (product-data (unwrap! (map-get? products { product-id: product-id }) ERR-PRODUCT-NOT-FOUND))
            (transaction-id (var-get next-transaction-id))
            (transaction-count-data (default-to { count: u0 } (map-get? product-transaction-count { product-id: product-id })))
            (current-count (get count transaction-count-data))
        )
        (asserts! (is-valid-transaction-type transaction-type) ERR-INVALID-TRANSACTION-TYPE)
        
        (map-set transaction-history
            { transaction-id: transaction-id }
            {
                product-id: product-id,
                transaction-type: transaction-type,
                timestamp: timestamp,
                executor: tx-sender
            }
        )
        
        (map-set product-transaction-count
            { product-id: product-id }
            { count: (+ current-count u1) }
        )
        
        (var-set next-transaction-id (+ transaction-id u1))
        (ok transaction-id)
    )
)