;; DonorDAO - Transparent Election Donations Smart Contract
;; A blockchain-based system for verifiable campaign funding

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-CAMPAIGN-NOT-FOUND (err u101))
(define-constant ERR-INVALID-AMOUNT (err u102))
(define-constant ERR-CAMPAIGN-INACTIVE (err u103))
(define-constant ERR-INSUFFICIENT-FUNDS (err u104))
(define-constant ERR-CAMPAIGN-ALREADY-EXISTS (err u105))
(define-constant ERR-INVALID-CAMPAIGN-ID (err u106))
(define-constant ERR-REFUND-NOT-AVAILABLE (err u107))
(define-constant ERR-WITHDRAWAL-FAILED (err u108))

;; Minimum amounts
(define-constant MIN-DONATION-AMOUNT u1000) ;; 1000 microSTX minimum donation
(define-constant MIN-CAMPAIGN-GOAL u10000) ;; 10000 microSTX minimum campaign goal
(define-constant REGISTRATION-FEE u5000) ;; 5000 microSTX registration fee

;; Data Variables
(define-data-var next-campaign-id uint u1)
(define-data-var contract-balance uint u0)
(define-data-var total-donations uint u0)
(define-data-var total-campaigns uint u0)

;; Data Maps
;; Campaign storage with comprehensive metadata
(define-map campaigns
    uint ;; campaign-id
    {
        name: (string-ascii 100),
        description: (string-ascii 500),
        organizer: principal,
        goal-amount: uint,
        total-raised: uint,
        is-active: bool,
        created-at: uint,
        donor-count: uint,
        withdrawal-amount: uint
    }
)

;; Individual donation records for transparency
(define-map donations
    { campaign-id: uint, donation-id: uint }
    {
        donor: principal,
        amount: uint,
        timestamp: uint,
        block-height: uint
    }
)

;; Track donation counts per campaign
(define-map campaign-donation-count uint uint)

;; Track total donations per donor
(define-map donor-totals principal uint)

;; Track donations per donor per campaign
(define-map donor-campaign-donations
    { donor: principal, campaign-id: uint }
    uint
)

;; Campaign organizer verification
(define-map verified-organizers principal bool)

;; Withdrawal tracking
(define-map campaign-withdrawals
    uint ;; campaign-id
    {
        total-withdrawn: uint,
        last-withdrawal: uint,
        withdrawal-count: uint
    }
)

;; Public Functions

;; Register a new campaign
(define-public (register-campaign (name (string-ascii 100)) (description (string-ascii 500)) (goal-amount uint))
    (let (
        (campaign-id (var-get next-campaign-id))
        (organizer tx-sender)
    )
        (asserts! (>= goal-amount MIN-CAMPAIGN-GOAL) ERR-INVALID-AMOUNT)
        (asserts! (> (len name) u0) ERR-INVALID-AMOUNT)
        (asserts! (> (len description) u0) ERR-INVALID-AMOUNT)
        
        ;; Transfer registration fee
        (try! (stx-transfer? REGISTRATION-FEE tx-sender (as-contract tx-sender)))
        
        ;; Create campaign record
        (map-set campaigns campaign-id {
            name: name,
            description: description,
            organizer: organizer,
            goal-amount: goal-amount,
            total-raised: u0,
            is-active: true,
            created-at: stacks-block-height,
            donor-count: u0,
            withdrawal-amount: u0
        })
        
        ;; Initialize campaign data
        (map-set campaign-donation-count campaign-id u0)
        (map-set campaign-withdrawals campaign-id {
            total-withdrawn: u0,
            last-withdrawal: u0,
            withdrawal-count: u0
        })
        
        ;; Update counters
        (var-set next-campaign-id (+ campaign-id u1))
        (var-set total-campaigns (+ (var-get total-campaigns) u1))
        (var-set contract-balance (+ (var-get contract-balance) REGISTRATION-FEE))
        
        (print {
            event: "campaign-registered",
            campaign-id: campaign-id,
            organizer: organizer,
            name: name,
            goal: goal-amount
        })
        
        (ok campaign-id)
    )
)

;; Make a donation to a campaign
(define-public (donate (campaign-id uint) (amount uint))
    (let (
        (campaign (unwrap! (map-get? campaigns campaign-id) ERR-CAMPAIGN-NOT-FOUND))
        (donor tx-sender)
        (donation-id (default-to u0 (map-get? campaign-donation-count campaign-id)))
        (new-donation-id (+ donation-id u1))
    )
        (asserts! (>= amount MIN-DONATION-AMOUNT) ERR-INVALID-AMOUNT)
        (asserts! (get is-active campaign) ERR-CAMPAIGN-INACTIVE)
        
        ;; Transfer donation amount
        (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
        
        ;; Record donation
        (map-set donations 
            { campaign-id: campaign-id, donation-id: new-donation-id }
            {
                donor: donor,
                amount: amount,
                timestamp: stacks-block-height,
                block-height: stacks-block-height
            }
        )
        
        ;; Update campaign totals
        (map-set campaigns campaign-id (merge campaign {
            total-raised: (+ (get total-raised campaign) amount),
            donor-count: (if (is-eq (default-to u0 (map-get? donor-campaign-donations { donor: donor, campaign-id: campaign-id })) u0)
                (+ (get donor-count campaign) u1)
                (get donor-count campaign)
            )
        }))
        
        ;; Update donation tracking
        (map-set campaign-donation-count campaign-id new-donation-id)
        
        ;; Update donor totals
        (map-set donor-totals donor (+ (default-to u0 (map-get? donor-totals donor)) amount))
        (map-set donor-campaign-donations 
            { donor: donor, campaign-id: campaign-id }
            (+ (default-to u0 (map-get? donor-campaign-donations { donor: donor, campaign-id: campaign-id })) amount)
        )
        
        ;; Update global counters
        (var-set total-donations (+ (var-get total-donations) amount))
        (var-set contract-balance (+ (var-get contract-balance) amount))
        
        (print {
            event: "donation-made",
            campaign-id: campaign-id,
            donor: donor,
            amount: amount,
            total-raised: (+ (get total-raised campaign) amount)
        })
        
        (ok new-donation-id)
    )
)

;; Withdraw funds from campaign (only organizer)
(define-public (withdraw-funds (campaign-id uint) (amount uint))
    (let (
        (campaign (unwrap! (map-get? campaigns campaign-id) ERR-CAMPAIGN-NOT-FOUND))
        (organizer (get organizer campaign))
        (available-amount (get total-raised campaign))
        (withdrawal-data (default-to { total-withdrawn: u0, last-withdrawal: u0, withdrawal-count: u0 }
                                   (map-get? campaign-withdrawals campaign-id)))
        (total-withdrawn (get total-withdrawn withdrawal-data))
        (withdrawable-amount (- available-amount total-withdrawn))
    )
        (asserts! (is-eq tx-sender organizer) ERR-NOT-AUTHORIZED)
        (asserts! (> amount u0) ERR-INVALID-AMOUNT)
        (asserts! (<= amount withdrawable-amount) ERR-INSUFFICIENT-FUNDS)
        
        ;; Transfer funds to organizer
        (try! (as-contract (stx-transfer? amount tx-sender organizer)))
        
        ;; Update withdrawal tracking
        (map-set campaign-withdrawals campaign-id {
            total-withdrawn: (+ total-withdrawn amount),
            last-withdrawal: stacks-block-height,
            withdrawal-count: (+ (get withdrawal-count withdrawal-data) u1)
        })
        
        ;; Update campaign withdrawal amount
        (map-set campaigns campaign-id (merge campaign {
            withdrawal-amount: (+ (get withdrawal-amount campaign) amount)
        }))
        
        ;; Update contract balance
        (var-set contract-balance (- (var-get contract-balance) amount))
        
        (print {
            event: "funds-withdrawn",
            campaign-id: campaign-id,
            organizer: organizer,
            amount: amount,
            remaining: (- withdrawable-amount amount)
        })
        
        (ok amount)
    )
)

;; Toggle campaign active status (only organizer)
(define-public (toggle-campaign-status (campaign-id uint))
    (let (
        (campaign (unwrap! (map-get? campaigns campaign-id) ERR-CAMPAIGN-NOT-FOUND))
    )
        (asserts! (is-eq tx-sender (get organizer campaign)) ERR-NOT-AUTHORIZED)
        
        (map-set campaigns campaign-id (merge campaign {
            is-active: (not (get is-active campaign))
        }))
        
        (print {
            event: "campaign-status-toggled",
            campaign-id: campaign-id,
            new-status: (not (get is-active campaign))
        })
        
        (ok (not (get is-active campaign)))
    )
)

;; Read-only functions for transparency

;; Get campaign information
(define-read-only (get-campaign-info (campaign-id uint))
    (map-get? campaigns campaign-id)
)

;; Get donation information
(define-read-only (get-donation-info (campaign-id uint) (donation-id uint))
    (map-get? donations { campaign-id: campaign-id, donation-id: donation-id })
)

;; Get campaign donation count
(define-read-only (get-campaign-donation-count (campaign-id uint))
    (default-to u0 (map-get? campaign-donation-count campaign-id))
)

;; Get donor's total donations
(define-read-only (get-donor-total (donor principal))
    (default-to u0 (map-get? donor-totals donor))
)

;; Get donor's donations to specific campaign
(define-read-only (get-donor-campaign-total (donor principal) (campaign-id uint))
    (default-to u0 (map-get? donor-campaign-donations { donor: donor, campaign-id: campaign-id }))
)

;; Get withdrawal information
(define-read-only (get-withdrawal-info (campaign-id uint))
    (map-get? campaign-withdrawals campaign-id)
)

;; Get contract statistics
(define-read-only (get-contract-stats)
    {
        total-campaigns: (var-get total-campaigns),
        total-donations: (var-get total-donations),
        contract-balance: (var-get contract-balance),
        next-campaign-id: (var-get next-campaign-id)
    }
)

;; Get campaign progress percentage (scaled by 100)
(define-read-only (get-campaign-progress (campaign-id uint))
    (match (map-get? campaigns campaign-id)
        campaign
        (let (
            (raised (get total-raised campaign))
            (goal (get goal-amount campaign))
        )
            (if (> goal u0)
                (some (/ (* raised u10000) goal)) ;; Return percentage * 100
                none
            )
        )
        none
    )
)

;; Check if campaign exists
(define-read-only (campaign-exists (campaign-id uint))
    (is-some (map-get? campaigns campaign-id))
)

;; Get available withdrawal amount
(define-read-only (get-available-withdrawal (campaign-id uint))
    (match (map-get? campaigns campaign-id)
        campaign
        (let (
            (total-raised (get total-raised campaign))
            (withdrawal-data (default-to { total-withdrawn: u0, last-withdrawal: u0, withdrawal-count: u0 }
                                       (map-get? campaign-withdrawals campaign-id)))
            (total-withdrawn (get total-withdrawn withdrawal-data))
        )
            (some (- total-raised total-withdrawn))
        )
        none
    )
)

;; Get campaigns by organizer (helper for UI)
(define-read-only (is-campaign-organizer (campaign-id uint) (organizer principal))
    (match (map-get? campaigns campaign-id)
        campaign
        (is-eq (get organizer campaign) organizer)
        false
    )
)

;; Utility function to check if amount is valid donation
(define-read-only (is-valid-donation-amount (amount uint))
    (>= amount MIN-DONATION-AMOUNT)
)

;; Get minimum values
(define-read-only (get-min-donation-amount)
    MIN-DONATION-AMOUNT
)

(define-read-only (get-min-campaign-goal)
    MIN-CAMPAIGN-GOAL
)

(define-read-only (get-registration-fee)
    REGISTRATION-FEE
)

;; title: donor-dao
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

