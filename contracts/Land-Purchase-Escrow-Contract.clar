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
(define-constant ERR-DISPUTE-EXISTS (err u113))
(define-constant ERR-DISPUTE-NOT-FOUND (err u114))
(define-constant ERR-NOT-ARBITER (err u115))
(define-constant ERR-ALREADY-VOTED (err u116))
(define-constant ERR-VOTING-PERIOD-ENDED (err u117))
(define-constant ERR-INSUFFICIENT-ARBITERS (err u118))
(define-constant ERR-NOT-CERTIFIED-APPRAISER (err u119))
(define-constant ERR-VALUATION-EXISTS (err u120))
(define-constant ERR-VALUATION-NOT-FOUND (err u121))
(define-constant ERR-VALUATION-EXPIRED (err u122))
(define-constant ERR-INVALID-VALUATION (err u123))

(define-data-var contract-owner principal tx-sender)
(define-data-var escrow-fee uint u10000)
(define-data-var voting-period uint u1008)
(define-data-var min-arbiters uint u3)
(define-data-var active-arbiter-count uint u0)
(define-data-var valuation-validity-period uint u4320)
(define-data-var next-valuation-id uint u1)
(define-data-var fee-recipient (optional principal) none)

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
        status: (string-ascii 25),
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
(define-data-var next-dispute-id uint u1)

(define-map arbiters
    principal
    bool
)

(define-map disputes
    uint
    {
        escrow-id: uint,
        initiator: principal,
        created-at: uint,
        voting-deadline: uint,
        total-arbiters: uint,
        votes-for-buyer: uint,
        votes-for-seller: uint,
        resolved: bool,
        outcome: (string-ascii 20),
    }
)

(define-map dispute-votes
    {
        dispute-id: uint,
        arbiter: principal,
    }
    {
        vote: (string-ascii 10),
        voted-at: uint,
    }
)

(define-map certified-appraisers
    principal
    {
        active: bool,
        certification-date: uint,
        total-valuations: uint,
    }
)

(define-map property-valuations
    uint
    {
        land-id: uint,
        appraiser: principal,
        valuation-amount: uint,
        valuation-date: uint,
        expiry-date: uint,
        valuation-type: (string-ascii 30),
        market-conditions: (string-ascii 100),
        comparable-properties: uint,
        confidence-score: uint,
        verified: bool,
    }
)

(define-map valuation-history
    {
        land-id: uint,
        valuation-id: uint,
    }
    bool
)

(define-read-only (get-contract-owner)
    (var-get contract-owner)
)

(define-read-only (get-fee-recipient)
    (default-to (var-get contract-owner) (var-get fee-recipient))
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

(define-read-only (get-dispute (dispute-id uint))
    (map-get? disputes dispute-id)
)

(define-read-only (is-arbiter (arbiter principal))
    (default-to false (map-get? arbiters arbiter))
)

(define-read-only (get-dispute-vote
        (dispute-id uint)
        (arbiter principal)
    )
    (map-get? dispute-votes {
        dispute-id: dispute-id,
        arbiter: arbiter,
    })
)

(define-read-only (count-active-arbiters)
    (var-get active-arbiter-count)
)

(define-read-only (is-certified-appraiser (appraiser principal))
    (match (map-get? certified-appraisers appraiser)
        appraiser-info (get active appraiser-info)
        false
    )
)

(define-read-only (get-appraiser-info (appraiser principal))
    (map-get? certified-appraisers appraiser)
)

(define-read-only (get-property-valuation (valuation-id uint))
    (map-get? property-valuations valuation-id)
)

(define-read-only (get-next-valuation-id)
    (var-get next-valuation-id)
)

(define-read-only (get-valuation-validity-period)
    (var-get valuation-validity-period)
)

(define-read-only (is-valuation-valid (valuation-id uint))
    (match (get-property-valuation valuation-id)
        valuation (< stacks-block-height (get expiry-date valuation))
        false
    )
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

(define-public (set-fee-recipient (who principal))
    (begin
        (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-NOT-AUTHORIZED)
        (var-set fee-recipient (some who))
        (ok who)
    )
)

(define-public (set-valuation-validity-period (new-period uint))
    (begin
        (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-NOT-AUTHORIZED)
        (asserts! (> new-period u0) ERR-INVALID-AMOUNT)
        (ok (var-set valuation-validity-period new-period))
    )
)

(define-public (manage-arbiter
        (arbiter principal)
        (active bool)
    )
    (let ((current-status (default-to false (map-get? arbiters arbiter))))
        (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-NOT-AUTHORIZED)
        (map-set arbiters arbiter active)

        (if (and active (not current-status))
            (var-set active-arbiter-count (+ (var-get active-arbiter-count) u1))
            (if (and (not active) current-status)
                (var-set active-arbiter-count
                    (- (var-get active-arbiter-count) u1)
                )
                true
            )
        )
        (ok true)
    )
)

(define-public (certify-appraiser
        (appraiser principal)
        (active bool)
    )
    (let (
            (current-info (map-get? certified-appraisers appraiser))
            (current-block stacks-block-height)
        )
        (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-NOT-AUTHORIZED)

        (match current-info
            existing-info (map-set certified-appraisers appraiser
                (merge existing-info { active: active })
            )
            (map-set certified-appraisers appraiser {
                active: active,
                certification-date: current-block,
                total-valuations: u0,
            })
        )
        (ok true)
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

(define-public (create-property-valuation
        (land-id uint)
        (valuation-amount uint)
        (valuation-type (string-ascii 30))
        (market-conditions (string-ascii 100))
        (comparable-properties uint)
        (confidence-score uint)
    )
    (let (
            (valuation-id (var-get next-valuation-id))
            (current-block stacks-block-height)
            (expiry-block (+ current-block (var-get valuation-validity-period)))
            (appraiser-info (unwrap! (get-appraiser-info tx-sender) ERR-NOT-CERTIFIED-APPRAISER))
        )
        (asserts! (is-certified-appraiser tx-sender) ERR-NOT-CERTIFIED-APPRAISER)
        (asserts! (is-some (get-land-details land-id)) ERR-ESCROW-NOT-FOUND)
        (asserts! (> valuation-amount u0) ERR-INVALID-VALUATION)
        (asserts! (<= confidence-score u100) ERR-INVALID-VALUATION)

        (map-set property-valuations valuation-id {
            land-id: land-id,
            appraiser: tx-sender,
            valuation-amount: valuation-amount,
            valuation-date: current-block,
            expiry-date: expiry-block,
            valuation-type: valuation-type,
            market-conditions: market-conditions,
            comparable-properties: comparable-properties,
            confidence-score: confidence-score,
            verified: false,
        })

        (map-set valuation-history {
            land-id: land-id,
            valuation-id: valuation-id,
        }
            true
        )

        (map-set certified-appraisers tx-sender
            (merge appraiser-info { total-valuations: (+ (get total-valuations appraiser-info) u1) })
        )

        (var-set next-valuation-id (+ valuation-id u1))
        (ok valuation-id)
    )
)

(define-public (verify-property-valuation (valuation-id uint))
    (let ((valuation (unwrap! (get-property-valuation valuation-id) ERR-VALUATION-NOT-FOUND)))
        (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-NOT-AUTHORIZED)
        (asserts! (< stacks-block-height (get expiry-date valuation))
            ERR-VALUATION-EXPIRED
        )

        (map-set property-valuations valuation-id
            (merge valuation { verified: true })
        )
        (ok true)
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
        (try! (as-contract (stx-transfer? fee-amount tx-sender (get-fee-recipient))))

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

(define-public (initiate-dispute (escrow-id uint))
    (let (
            (escrow (unwrap! (get-escrow escrow-id) ERR-ESCROW-NOT-FOUND))
            (current-block stacks-block-height)
            (dispute-id (var-get next-dispute-id))
            (active-arbiters (count-active-arbiters))
        )
        (asserts!
            (or (is-eq tx-sender (get seller escrow)) (is-eq tx-sender (get buyer escrow)))
            ERR-INVALID-PARTICIPANT
        )
        (asserts! (is-none (get-dispute dispute-id)) ERR-DISPUTE-EXISTS)
        (asserts! (>= active-arbiters (var-get min-arbiters))
            ERR-INSUFFICIENT-ARBITERS
        )
        (asserts! (not (is-eq (get status escrow) "completed"))
            ERR-ALREADY-COMPLETED
        )

        (map-set disputes dispute-id {
            escrow-id: escrow-id,
            initiator: tx-sender,
            created-at: current-block,
            voting-deadline: (+ current-block (var-get voting-period)),
            total-arbiters: active-arbiters,
            votes-for-buyer: u0,
            votes-for-seller: u0,
            resolved: false,
            outcome: "pending",
        })

        (var-set next-dispute-id (+ dispute-id u1))
        (ok dispute-id)
    )
)

(define-public (vote-on-dispute
        (dispute-id uint)
        (vote-for-buyer bool)
    )
    (let (
            (dispute (unwrap! (get-dispute dispute-id) ERR-DISPUTE-NOT-FOUND))
            (current-block stacks-block-height)
            (vote-key {
                dispute-id: dispute-id,
                arbiter: tx-sender,
            })
        )
        (asserts! (is-arbiter tx-sender) ERR-NOT-ARBITER)
        (asserts! (not (get resolved dispute)) ERR-ALREADY-COMPLETED)
        (asserts! (< current-block (get voting-deadline dispute))
            ERR-VOTING-PERIOD-ENDED
        )
        (asserts! (is-none (get-dispute-vote dispute-id tx-sender))
            ERR-ALREADY-VOTED
        )

        (let ((vote-choice (if vote-for-buyer
                "buyer"
                "seller"
            )))
            (map-set dispute-votes vote-key {
                vote: vote-choice,
                voted-at: current-block,
            })

            (let (
                    (new-buyer-votes (if vote-for-buyer
                        (+ (get votes-for-buyer dispute) u1)
                        (get votes-for-buyer dispute)
                    ))
                    (new-seller-votes (if vote-for-buyer
                        (get votes-for-seller dispute)
                        (+ (get votes-for-seller dispute) u1)
                    ))
                    (majority-threshold (/ (+ (get total-arbiters dispute) u1) u2))
                )
                (map-set disputes dispute-id
                    (merge dispute {
                        votes-for-buyer: new-buyer-votes,
                        votes-for-seller: new-seller-votes,
                    })
                )

                (if (or (>= new-buyer-votes majority-threshold) (>= new-seller-votes majority-threshold))
                    (try! (resolve-dispute dispute-id))
                    true
                )
            )
        )
        (ok true)
    )
)

(define-public (resolve-dispute (dispute-id uint))
    (let (
            (dispute (unwrap! (get-dispute dispute-id) ERR-DISPUTE-NOT-FOUND))
            (escrow (unwrap! (get-escrow (get escrow-id dispute)) ERR-ESCROW-NOT-FOUND))
            (funds (unwrap! (get-escrow-funds (get escrow-id dispute))
                ERR-ESCROW-NOT-FOUND
            ))
            (buyer-wins (> (get votes-for-buyer dispute) (get votes-for-seller dispute)))
        )
        (asserts! (not (get resolved dispute)) ERR-ALREADY-COMPLETED)

        (let ((outcome (if buyer-wins
                "buyer"
                "seller"
            )))
            (map-set disputes dispute-id
                (merge dispute {
                    resolved: true,
                    outcome: outcome,
                })
            )

            (if buyer-wins
                (begin
                    (if (> (get total-deposited funds) u0)
                        (try! (as-contract (stx-transfer? (get total-deposited funds) tx-sender
                            (get buyer escrow)
                        )))
                        true
                    )
                    (map-set escrows (get escrow-id dispute)
                        (merge escrow { status: "dispute-resolved-buyer" })
                    )
                )
                (begin
                    (if (> (get total-deposited funds) u0)
                        (try! (as-contract (stx-transfer? (get total-deposited funds) tx-sender
                            (get seller escrow)
                        )))
                        true
                    )
                    (map-set escrows (get escrow-id dispute)
                        (merge escrow { status: "dispute-resolved-seller" })
                    )
                )
            )
        )
        (ok true)
    )
)
