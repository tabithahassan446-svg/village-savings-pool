;; Village Savings Pool Smart Contract
;; A transparent blockchain implementation of traditional rotating savings associations (ROSCA)

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-not-member (err u103))
(define-constant err-invalid-amount (err u104))
(define-constant err-pool-not-active (err u105))
(define-constant err-already-contributed (err u106))
(define-constant err-cycle-not-complete (err u107))
(define-constant err-already-received-payout (err u108))
(define-constant err-invalid-pool-params (err u109))
(define-constant err-pool-full (err u110))
(define-constant err-pool-complete (err u111))
(define-constant err-insufficient-contributions (err u112))
(define-constant err-unauthorized (err u113))

;; Data Variables
(define-data-var pool-counter uint u0)

;; Data Maps

;; Main pool configuration and state
(define-map pools
    { pool-id: uint }
    {
        owner: principal,
        contribution-amount: uint,
        total-members: uint,
        current-members: uint,
        current-cycle: uint,
        total-cycles: uint,
        pool-balance: uint,
        is-active: bool,
        created-at: uint,
        cycle-contributions-count: uint
    }
)

;; Member details for each pool
(define-map pool-members
    { pool-id: uint, member: principal }
    {
        member-index: uint,
        has-received-payout: bool,
        total-contributed: uint,
        joined-at: uint,
        is-active: bool
    }
)

;; Track contributions per cycle per member
(define-map cycle-contributions
    { pool-id: uint, cycle: uint, member: principal }
    {
        amount: uint,
        contributed-at: uint,
        is-complete: bool
    }
)

;; Track payout recipients for each cycle
(define-map cycle-recipients
    { pool-id: uint, cycle: uint }
    {
        recipient: principal,
        payout-amount: uint,
        payout-completed: bool,
        payout-at: uint
    }
)

;; Track member order in pool
(define-map member-queue
    { pool-id: uint, position: uint }
    { member: principal }
)

;; Read-only functions

;; Get pool information
(define-read-only (get-pool-info (pool-id uint))
    (map-get? pools { pool-id: pool-id })
)

;; Get member information for a specific pool
(define-read-only (get-member-info (pool-id uint) (member principal))
    (map-get? pool-members { pool-id: pool-id, member: member })
)

;; Get contribution details for a specific cycle
(define-read-only (get-cycle-contribution (pool-id uint) (cycle uint) (member principal))
    (map-get? cycle-contributions { pool-id: pool-id, cycle: cycle, member: member })
)

;; Get recipient for a specific cycle
(define-read-only (get-cycle-recipient (pool-id uint) (cycle uint))
    (map-get? cycle-recipients { pool-id: pool-id, cycle: cycle })
)

;; Get member at specific position in queue
(define-read-only (get-member-at-position (pool-id uint) (position uint))
    (map-get? member-queue { pool-id: pool-id, position: position })
)

;; Get current pool counter
(define-read-only (get-pool-counter)
    (ok (var-get pool-counter))
)

;; Check if member is in pool
(define-read-only (is-pool-member (pool-id uint) (member principal))
    (match (map-get? pool-members { pool-id: pool-id, member: member })
        member-data (ok (get is-active member-data))
        (ok false)
    )
)

;; Calculate total pool amount for current cycle
(define-read-only (calculate-cycle-pool-amount (pool-id uint))
    (match (map-get? pools { pool-id: pool-id })
        pool-data (ok (* (get contribution-amount pool-data) (get current-members pool-data)))
        err-not-found
    )
)

;; Private functions

;; Validate pool parameters
(define-private (validate-pool-params (contribution-amount uint) (total-cycles uint))
    (and (> contribution-amount u0)
         (> total-cycles u0)
         (<= total-cycles u50))
)

;; Check if caller is pool owner
(define-private (is-pool-owner (pool-id uint) (caller principal))
    (match (map-get? pools { pool-id: pool-id })
        pool-data (is-eq caller (get owner pool-data))
        false
    )
)

;; Check if all members have contributed for current cycle
(define-private (check-cycle-complete (pool-id uint) (cycle uint) (total-members uint))
    (match (map-get? pools { pool-id: pool-id })
        pool-data (is-eq (get cycle-contributions-count pool-data) total-members)
        false
    )
)

;; Public functions

;; Create a new savings pool
(define-public (create-pool (contribution-amount uint) (total-cycles uint))
    (let
        (
            (pool-id (+ (var-get pool-counter) u1))
            (creator tx-sender)
        )
        (asserts! (validate-pool-params contribution-amount total-cycles) err-invalid-pool-params)
        
        (map-set pools
            { pool-id: pool-id }
            {
                owner: creator,
                contribution-amount: contribution-amount,
                total-members: total-cycles,
                current-members: u0,
                current-cycle: u1,
                total-cycles: total-cycles,
                pool-balance: u0,
                is-active: true,
                created-at: stacks-block-height,
                cycle-contributions-count: u0
            }
        )
        
        (var-set pool-counter pool-id)
        (ok pool-id)
    )
)

;; Add a member to the pool
(define-public (add-member (pool-id uint) (new-member principal))
    (let
        (
            (pool-data (unwrap! (map-get? pools { pool-id: pool-id }) err-not-found))
            (current-member-count (get current-members pool-data))
            (caller tx-sender)
        )
        (asserts! (is-pool-owner pool-id caller) err-owner-only)
        (asserts! (get is-active pool-data) err-pool-not-active)
        (asserts! (< current-member-count (get total-members pool-data)) err-pool-full)
        (asserts! (is-none (map-get? pool-members { pool-id: pool-id, member: new-member })) err-already-exists)
        
        (map-set pool-members
            { pool-id: pool-id, member: new-member }
            {
                member-index: current-member-count,
                has-received-payout: false,
                total-contributed: u0,
                joined-at: stacks-block-height,
                is-active: true
            }
        )
        
        (map-set member-queue
            { pool-id: pool-id, position: current-member-count }
            { member: new-member }
        )
        
        (map-set pools
            { pool-id: pool-id }
            (merge pool-data { current-members: (+ current-member-count u1) })
        )
        
        (ok true)
    )
)

;; Member contributes to current cycle
(define-public (contribute (pool-id uint))
    (let
        (
            (pool-data (unwrap! (map-get? pools { pool-id: pool-id }) err-not-found))
            (member-data (unwrap! (map-get? pool-members { pool-id: pool-id, member: tx-sender }) err-not-member))
            (current-cycle (get current-cycle pool-data))
            (contribution-amt (get contribution-amount pool-data))
            (existing-contribution (map-get? cycle-contributions 
                { pool-id: pool-id, cycle: current-cycle, member: tx-sender }))
        )
        (asserts! (get is-active pool-data) err-pool-not-active)
        (asserts! (get is-active member-data) err-not-member)
        (asserts! (is-none existing-contribution) err-already-contributed)
        (asserts! (> contribution-amt u0) err-invalid-amount)
        
        (try! (stx-transfer? contribution-amt tx-sender (as-contract tx-sender)))
        
        (map-set cycle-contributions
            { pool-id: pool-id, cycle: current-cycle, member: tx-sender }
            {
                amount: contribution-amt,
                contributed-at: stacks-block-height,
                is-complete: true
            }
        )
        
        (map-set pool-members
            { pool-id: pool-id, member: tx-sender }
            (merge member-data { 
                total-contributed: (+ (get total-contributed member-data) contribution-amt) 
            })
        )
        
        (map-set pools
            { pool-id: pool-id }
            (merge pool-data { 
                pool-balance: (+ (get pool-balance pool-data) contribution-amt),
                cycle-contributions-count: (+ (get cycle-contributions-count pool-data) u1)
            })
        )
        
        (ok true)
    )
)

;; Process payout for current cycle recipient
(define-public (process-payout (pool-id uint))
    (let
        (
            (pool-data (unwrap! (map-get? pools { pool-id: pool-id }) err-not-found))
            (current-cycle (get current-cycle pool-data))
            (current-members (get current-members pool-data))
            (contribution-amt (get contribution-amount pool-data))
            (payout-amount (* contribution-amt current-members))
            (recipient-position (- current-cycle u1))
            (recipient-data (unwrap! (map-get? member-queue 
                { pool-id: pool-id, position: recipient-position }) err-not-found))
            (recipient (get member recipient-data))
            (recipient-member-data (unwrap! (map-get? pool-members 
                { pool-id: pool-id, member: recipient }) err-not-member))
        )
        (asserts! (get is-active pool-data) err-pool-not-active)
        (asserts! (check-cycle-complete pool-id current-cycle current-members) err-cycle-not-complete)
        (asserts! (not (get has-received-payout recipient-member-data)) err-already-received-payout)
        (asserts! (>= (get pool-balance pool-data) payout-amount) err-insufficient-contributions)
        
        (try! (as-contract (stx-transfer? payout-amount tx-sender recipient)))
        
        (map-set cycle-recipients
            { pool-id: pool-id, cycle: current-cycle }
            {
                recipient: recipient,
                payout-amount: payout-amount,
                payout-completed: true,
                payout-at: stacks-block-height
            }
        )
        
        (map-set pool-members
            { pool-id: pool-id, member: recipient }
            (merge recipient-member-data { has-received-payout: true })
        )
        
        (let
            (
                (new-cycle (+ current-cycle u1))
                (pool-complete (>= new-cycle (+ (get total-cycles pool-data) u1)))
            )
            (map-set pools
                { pool-id: pool-id }
                (merge pool-data { 
                    pool-balance: (- (get pool-balance pool-data) payout-amount),
                    current-cycle: new-cycle,
                    is-active: (not pool-complete),
                    cycle-contributions-count: u0
                })
            )
        )
        
        (ok payout-amount)
    )
)

;; Emergency: Pool owner can deactivate pool
(define-public (deactivate-pool (pool-id uint))
    (let
        (
            (pool-data (unwrap! (map-get? pools { pool-id: pool-id }) err-not-found))
            (caller tx-sender)
        )
        (asserts! (is-pool-owner pool-id caller) err-owner-only)
        (asserts! (get is-active pool-data) err-pool-not-active)
        
        (map-set pools
            { pool-id: pool-id }
            (merge pool-data { is-active: false })
        )
        
        (ok true)
    )
)

;; Get pool statistics
(define-read-only (get-pool-stats (pool-id uint))
    (match (map-get? pools { pool-id: pool-id })
        pool-data (ok {
            total-contributed: (* (get contribution-amount pool-data) 
                                 (get current-members pool-data) 
                                 (- (get current-cycle pool-data) u1)),
            cycles-completed: (- (get current-cycle pool-data) u1),
            cycles-remaining: (- (get total-cycles pool-data) (- (get current-cycle pool-data) u1)),
            current-pool-balance: (get pool-balance pool-data),
            active-members: (get current-members pool-data)
        })
        err-not-found
    )
)

;; Check if member has contributed for current cycle
(define-read-only (has-contributed-current-cycle (pool-id uint) (member principal))
    (match (map-get? pools { pool-id: pool-id })
        pool-data 
            (match (map-get? cycle-contributions 
                { pool-id: pool-id, cycle: (get current-cycle pool-data), member: member })
                contribution-data (ok true)
                (ok false)
            )
        err-not-found
    )
)

;; title: village-savings-pool
;; version:
;; summary:
;; description:

;; traits
;;

;; token definitions
;;

;; constants
;;

;; data vars
;;

;; data maps
;;

;; public functions
;;

;; read only functions
;;

;; private functions
;;

