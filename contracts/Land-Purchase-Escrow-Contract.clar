(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-INVALID-AMOUNT (err u101))
(define-constant ERR-ESCROW-EXISTS (err u102))
(define-constant ERR-ESCROW-NOT-FOUND (err u103))
(define-constant ERR-INSUFFICIENT-FUNDS (err u104))
(define-constant ERR-ESCROW-NOT-ACTIVE (err u105))
(define-constant ERR-ESCROW-EXPIRED (err u106))
(define-constant ERR-INVALID-PARTICIPANT (err u107))
(define-constant ERR-ALREADY-SIGNED (err u108))
(define-constant ERR-NOT-SIGNED (err u109))
(define-constant ERR-FUNDS-NOT-DEPOSITED (err u110))
(define-constant ERR-CANNOT-CANCEL (err u111))
(define-constant ERR-ALREADY-COMPLETED (err u112))

(define-data-var contract-owner principal tx-sender)
(define-data-var escrow-fee uint u10000)

(define-map escrows
    uint
    {
        seller: principal,
        buyer: principal,
        land-id: uint,
        purchase-price: uint,
        earnest-money: uint,
        inspection-period: uint,
        closing-date: uint,
        created-at: uint,
        status: (string-ascii 20),
        seller-signed: bool,
        buyer-signed: bool,
        funds-deposited: bool,
        inspection-approved: bool,
    }
)

(define-map land-details
    uint
    {
        address: (string-ascii 200),
        size-acres: uint,
        property-type: (string-ascii 50),
        zoning: (string-ascii 50),
        owner: principal,
    }
)

(define-map escrow-funds
    uint
    {
        earnest-deposited: uint,
        purchase-deposited: uint,
        total-deposited: uint,
    }
)

(define-data-var next-escrow-id uint u1)
(define-data-var next-land-id uint u1)

(define-read-only (get-contract-owner)
    (var-get contract-owner)
)

(define-read-only (get-escrow-fee)
    (var-get escrow-fee)
)

(define-read-only (get-escrow (escrow-id uint))
    (map-get? escrows escrow-id)
)

(define-read-only (get-land-details (land-id uint))
    (map-get? land-details land-id)
)

(define-read-only (get-escrow-funds (escrow-id uint))
    (map-get? escrow-funds escrow-id)
)

(define-read-only (get-next-escrow-id)
    (var-get next-escrow-id)
)

(define-read-only (get-next-land-id)
    (var-get next-land-id)
)

(define-public (set-contract-owner (new-owner principal))
    (begin
        (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-NOT-AUTHORIZED)
        (ok (var-set contract-owner new-owner))
    )
)

(define-public (set-escrow-fee (new-fee uint))
    (begin
        (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-NOT-AUTHORIZED)
        (ok (var-set escrow-fee new-fee))
    )
)

(define-public (register-land
        (address (string-ascii 200))
        (size-acres uint)
        (property-type (string-ascii 50))
        (zoning (string-ascii 50))
    )
    (let ((land-id (var-get next-land-id)))
        (map-set land-details land-id {
            address: address,
            size-acres: size-acres,
            property-type: property-type,
            zoning: zoning,
            owner: tx-sender,
        })
        (var-set next-land-id (+ land-id u1))
        (ok land-id)
    )
)

(define-public (create-escrow
        (seller principal)
        (buyer principal)
        (land-id uint)
        (purchase-price uint)
        (earnest-money uint)
        (inspection-period uint)
        (closing-date uint)
    )
    (let (
            (escrow-id (var-get next-escrow-id))
            (current-block stacks-block-height)
        )
        (asserts! (> purchase-price u0) ERR-INVALID-AMOUNT)
        (asserts! (> earnest-money u0) ERR-INVALID-AMOUNT)
        (asserts! (> closing-date current-block) ERR-INVALID-AMOUNT)
        (asserts! (is-some (get-land-details land-id)) ERR-ESCROW-NOT-FOUND)

        (map-set escrows escrow-id {
            seller: seller,
            buyer: buyer,
            land-id: land-id,
            purchase-price: purchase-price,
            earnest-money: earnest-money,
            inspection-period: inspection-period,
            closing-date: closing-date,
            created-at: current-block,
            status: "created",
            seller-signed: false,
            buyer-signed: false,
            funds-deposited: false,
            inspection-approved: false,
        })

        (map-set escrow-funds escrow-id {
            earnest-deposited: u0,
            purchase-deposited: u0,
            total-deposited: u0,
        })

        (var-set next-escrow-id (+ escrow-id u1))
        (ok escrow-id)
    )
)

(define-public (sign-escrow (escrow-id uint))
    (let (
            (escrow (unwrap! (get-escrow escrow-id) ERR-ESCROW-NOT-FOUND))
            (is-seller (is-eq tx-sender (get seller escrow)))
            (is-buyer (is-eq tx-sender (get buyer escrow)))
        )
        (asserts! (or is-seller is-buyer) ERR-INVALID-PARTICIPANT)
        (asserts! (is-eq (get status escrow) "created") ERR-ESCROW-NOT-ACTIVE)

        (if is-seller
            (begin
                (asserts! (not (get seller-signed escrow)) ERR-ALREADY-SIGNED)
                (map-set escrows escrow-id (merge escrow { seller-signed: true }))
            )
            (begin
                (asserts! (not (get buyer-signed escrow)) ERR-ALREADY-SIGNED)
                (map-set escrows escrow-id (merge escrow { buyer-signed: true }))
            )
        )

        (let ((updated-escrow (unwrap! (get-escrow escrow-id) ERR-ESCROW-NOT-FOUND)))
            (if (and (get seller-signed updated-escrow) (get buyer-signed updated-escrow))
                (map-set escrows escrow-id
                    (merge updated-escrow { status: "active" })
                )
                true
            )
        )
        (ok true)
    )
)

(define-public (deposit-earnest-money (escrow-id uint))
    (let (
            (escrow (unwrap! (get-escrow escrow-id) ERR-ESCROW-NOT-FOUND))
            (funds (unwrap! (get-escrow-funds escrow-id) ERR-ESCROW-NOT-FOUND))
            (earnest-amount (get earnest-money escrow))
        )
        (asserts! (is-eq tx-sender (get buyer escrow)) ERR-NOT-AUTHORIZED)
        (asserts! (is-eq (get status escrow) "active") ERR-ESCROW-NOT-ACTIVE)
        (asserts! (not (get funds-deposited escrow)) ERR-ALREADY-COMPLETED)

        (try! (stx-transfer? earnest-amount tx-sender (as-contract tx-sender)))

        (map-set escrow-funds escrow-id
            (merge funds {
                earnest-deposited: earnest-amount,
                total-deposited: (+ (get total-deposited funds) earnest-amount),
            })
        )

        (map-set escrows escrow-id
            (merge escrow {
                funds-deposited: true,
                status: "funded",
            })
        )
        (ok true)
    )
)

(define-public (approve-inspection (escrow-id uint))
    (let (
            (escrow (unwrap! (get-escrow escrow-id) ERR-ESCROW-NOT-FOUND))
            (current-block stacks-block-height)
            (inspection-deadline (+ (get created-at escrow) (get inspection-period escrow)))
        )
        (asserts! (is-eq tx-sender (get buyer escrow)) ERR-NOT-AUTHORIZED)
        (asserts! (is-eq (get status escrow) "funded") ERR-ESCROW-NOT-ACTIVE)
        (asserts! (< current-block inspection-deadline) ERR-ESCROW-EXPIRED)
        (asserts! (get funds-deposited escrow) ERR-FUNDS-NOT-DEPOSITED)

        (map-set escrows escrow-id
            (merge escrow {
                inspection-approved: true,
                status: "inspection-approved",
            })
        )
        (ok true)
    )
)

(define-public (deposit-remaining-funds (escrow-id uint))
    (let (
            (escrow (unwrap! (get-escrow escrow-id) ERR-ESCROW-NOT-FOUND))
            (funds (unwrap! (get-escrow-funds escrow-id) ERR-ESCROW-NOT-FOUND))
            (remaining-amount (- (get purchase-price escrow) (get earnest-money escrow)))
        )
        (asserts! (is-eq tx-sender (get buyer escrow)) ERR-NOT-AUTHORIZED)
        (asserts! (is-eq (get status escrow) "inspection-approved")
            ERR-ESCROW-NOT-ACTIVE
        )
        (asserts! (get inspection-approved escrow) ERR-NOT-SIGNED)

        (try! (stx-transfer? remaining-amount tx-sender (as-contract tx-sender)))

        (map-set escrow-funds escrow-id
            (merge funds {
                purchase-deposited: remaining-amount,
                total-deposited: (+ (get total-deposited funds) remaining-amount),
            })
        )

        (map-set escrows escrow-id (merge escrow { status: "ready-for-closing" }))
        (ok true)
    )
)

(define-public (complete-sale (escrow-id uint))
    (let (
            (escrow (unwrap! (get-escrow escrow-id) ERR-ESCROW-NOT-FOUND))
            (funds (unwrap! (get-escrow-funds escrow-id) ERR-ESCROW-NOT-FOUND))
            (current-block stacks-block-height)
            (fee-amount (/ (* (get purchase-price escrow) (var-get escrow-fee)) u1000000))
            (seller-payment (- (get purchase-price escrow) fee-amount))
        )
        (asserts!
            (or (is-eq tx-sender (get seller escrow)) (is-eq tx-sender (get buyer escrow)))
            ERR-INVALID-PARTICIPANT
        )
        (asserts! (is-eq (get status escrow) "ready-for-closing")
            ERR-ESCROW-NOT-ACTIVE
        )
        (asserts! (< current-block (get closing-date escrow)) ERR-ESCROW-EXPIRED)

        (try! (as-contract (stx-transfer? seller-payment tx-sender (get seller escrow))))
        (try! (as-contract (stx-transfer? fee-amount tx-sender (var-get contract-owner))))

        (let ((land (unwrap! (get-land-details (get land-id escrow)) ERR-ESCROW-NOT-FOUND)))
            (map-set land-details (get land-id escrow)
                (merge land { owner: (get buyer escrow) })
            )
        )

        (map-set escrows escrow-id (merge escrow { status: "completed" }))
        (ok true)
    )
)

(define-public (cancel-escrow (escrow-id uint))
    (let (
            (escrow (unwrap! (get-escrow escrow-id) ERR-ESCROW-NOT-FOUND))
            (funds (unwrap! (get-escrow-funds escrow-id) ERR-ESCROW-NOT-FOUND))
            (current-block stacks-block-height)
        )
        (asserts!
            (or (is-eq tx-sender (get seller escrow)) (is-eq tx-sender (get buyer escrow)))
            ERR-INVALID-PARTICIPANT
        )
        (asserts! (not (is-eq (get status escrow) "completed"))
            ERR-ALREADY-COMPLETED
        )

        (if (or
                (> current-block (get closing-date escrow))
                (and
                    (> current-block
                        (+ (get created-at escrow) (get inspection-period escrow))
                    )
                    (not (get inspection-approved escrow))
                )
            )
            (begin
                (if (> (get total-deposited funds) u0)
                    (try! (as-contract (stx-transfer? (get total-deposited funds) tx-sender
                        (get buyer escrow)
                    )))
                    true
                )
                (map-set escrows escrow-id (merge escrow { status: "cancelled" }))
                (ok true)
            )
            ERR-CANNOT-CANCEL
        )
    )
)

(define-public (emergency-cancel (escrow-id uint))
    (let (
            (escrow (unwrap! (get-escrow escrow-id) ERR-ESCROW-NOT-FOUND))
            (funds (unwrap! (get-escrow-funds escrow-id) ERR-ESCROW-NOT-FOUND))
        )
        (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-NOT-AUTHORIZED)
        (asserts! (not (is-eq (get status escrow) "completed"))
            ERR-ALREADY-COMPLETED
        )

        (if (> (get total-deposited funds) u0)
            (try! (as-contract (stx-transfer? (get total-deposited funds) tx-sender
                (get buyer escrow)
            )))
            true
        )

        (map-set escrows escrow-id
            (merge escrow { status: "emergency-cancelled" })
        )
        (ok true)
    )
)
