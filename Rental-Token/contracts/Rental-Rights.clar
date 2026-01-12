;; Equipment Lease Marketplace - Decentralized P2P Equipment Sharing Platform Contract
;; 
;; A blockchain-based marketplace that enables peer-to-peer equipment leasing with automated
;; payments, NFT-based lease certificates, comprehensive maintenance tracking, and transparent
;; governance. This platform eliminates intermediaries while ensuring trust through smart
;; contract automation and immutable record-keeping on the Stacks blockchain.

;; Error codes for validation and authorization failures
(define-constant ERR-UNAUTHORIZED-ACCESS (err u100))
(define-constant ERR-NOT-FOUND (err u101))
(define-constant ERR-ALREADY-EXISTS (err u102))
(define-constant ERR-INVALID-AMOUNT (err u103))
(define-constant ERR-INSUFFICIENT-FUNDS (err u104))
(define-constant ERR-LEASE-EXPIRED (err u105))
(define-constant ERR-LEASE-INACTIVE (err u106))
(define-constant ERR-INVALID-DURATION (err u107))
(define-constant ERR-EQUIPMENT-UNAVAILABLE (err u108))
(define-constant ERR-PAYMENT-FAILED (err u109))
(define-constant ERR-INVALID-PRINCIPAL (err u110))
(define-constant ERR-MAINTENANCE-REQUIRED (err u111))
(define-constant ERR-INVALID-INPUT (err u112))

;; Equipment classification system for marketplace categorization
(define-constant CATEGORY-CONSTRUCTION "construction")
(define-constant CATEGORY-MEDICAL "medical")
(define-constant CATEGORY-INDUSTRIAL "industrial")
(define-constant CATEGORY-TECHNOLOGY "technology")
(define-constant CATEGORY-AUTOMOTIVE "automotive")

;; Standard equipment condition ratings
(define-constant CONDITION-NEW "new")
(define-constant CONDITION-EXCELLENT "excellent")
(define-constant CONDITION-GOOD "good")
(define-constant CONDITION-FAIR "fair")

;; Payment transaction categorization
(define-constant PAYMENT-TYPE-MONTHLY "monthly")
(define-constant PAYMENT-TYPE-DEPOSIT "deposit")
(define-constant PAYMENT-TYPE-PENALTY "penalty")
(define-constant PAYMENT-TYPE-MAINTENANCE "maintenance")

;; Blockchain timing constants for scheduling
(define-constant BLOCKS-PER-MONTH u4320)
(define-constant BLOCKS-PER-QUARTER u8640)

;; Platform fee configuration (basis points)
(define-constant MAX-PLATFORM-FEE u1000)
(define-constant BASIS-POINTS-DIVISOR u10000)

;; Platform governance variables
(define-data-var contract-owner principal tx-sender)
(define-data-var platform-fee-basis-points uint u250)
(define-data-var is-marketplace-paused bool false)

;; Global entity counters
(define-data-var equipment-count uint u0)
(define-data-var lease-count uint u0)
(define-data-var payment-count uint u0)
(define-data-var maintenance-log-count uint u0)

;; Equipment registry with comprehensive asset information
(define-map equipment-registry
  { equipment-id: uint }
  {
    name: (string-ascii 256),
    description: (string-ascii 512),
    owner: principal,
    value-estimate: uint,
    category: (string-ascii 64),
    condition: (string-ascii 32),
    is-available: bool,
    maintenance-due-at-block: uint,
    registered-at-block: uint
  }
)

;; Lease agreement database with complete contract terms
(define-map lease-agreements
  { lease-id: uint }
  {
    equipment-id: uint,
    lessor: principal,
    lessee: principal,
    start-block: uint,
    end-block: uint,
    monthly-rate: uint,
    deposit-amount: uint,
    is-active: bool,
    total-paid: uint,
    payment-due-at-block: uint,
    created-at-block: uint
  }
)

;; NFT token representing transferable lease rights
(define-non-fungible-token lease-certificate uint)

;; Financial transaction history for audit trail
(define-map payment-history
  { lease-id: uint, payment-id: uint }
  {
    amount: uint,
    paid-at-block: uint,
    payment-type: (string-ascii 32),
    payer: principal
  }
)

;; Equipment maintenance tracking for lifecycle management
(define-map maintenance-logs
  { equipment-id: uint, log-id: uint }
  {
    service-type: (string-ascii 64),
    cost: uint,
    performed-by: principal,
    completed-at-block: uint,
    notes: (string-ascii 256)
  }
)

;; Validates equipment category against allowed values
(define-private (is-valid-category (category (string-ascii 64)))
  (or (is-eq category CATEGORY-CONSTRUCTION)
      (is-eq category CATEGORY-MEDICAL)
      (is-eq category CATEGORY-INDUSTRIAL)
      (is-eq category CATEGORY-TECHNOLOGY)
      (is-eq category CATEGORY-AUTOMOTIVE))
)

;; Validates equipment condition rating
(define-private (is-valid-condition (condition (string-ascii 32)))
  (or (is-eq condition CONDITION-NEW)
      (is-eq condition CONDITION-EXCELLENT)
      (is-eq condition CONDITION-GOOD)
      (is-eq condition CONDITION-FAIR))
)

;; Validates payment transaction type
(define-private (is-valid-payment-type (payment-type (string-ascii 32)))
  (or (is-eq payment-type PAYMENT-TYPE-MONTHLY)
      (is-eq payment-type PAYMENT-TYPE-DEPOSIT)
      (is-eq payment-type PAYMENT-TYPE-PENALTY)
      (is-eq payment-type PAYMENT-TYPE-MAINTENANCE))
)

;; Checks if equipment ID exists in registry
(define-private (equipment-exists (equipment-id uint))
  (and (> equipment-id u0) 
       (<= equipment-id (var-get equipment-count)))
)

;; Checks if lease ID exists in database
(define-private (lease-exists (lease-id uint))
  (and (> lease-id u0) 
       (<= lease-id (var-get lease-count)))
)

;; Validates standard string is not empty
(define-private (has-content (text (string-ascii 256)))
  (> (len text) u0)
)

;; Validates extended description is not empty
(define-private (has-description (text (string-ascii 512)))
  (> (len text) u0)
)

;; Validates medium string is not empty
(define-private (has-label (text (string-ascii 64)))
  (> (len text) u0)
)

;; Verifies caller is contract administrator
(define-private (is-contract-owner)
  (is-eq tx-sender (var-get contract-owner))
)

;; Checks if marketplace is operational
(define-private (is-marketplace-active)
  (not (var-get is-marketplace-paused))
)

;; Registers new equipment in the marketplace
;; Creates a new equipment listing with validated metadata
;; Returns the unique equipment identifier
(define-public (register-equipment 
    (equipment-name (string-ascii 256)) 
    (equipment-description (string-ascii 512))
    (estimated-value uint)
    (equipment-category (string-ascii 64))
    (equipment-condition (string-ascii 32)))
  (let ((new-equipment-id (+ (var-get equipment-count) u1)))
    (asserts! (is-marketplace-active) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (> estimated-value u0) ERR-INVALID-AMOUNT)
    (asserts! (has-content equipment-name) ERR-INVALID-INPUT)
    (asserts! (has-description equipment-description) ERR-INVALID-INPUT)
    (asserts! (is-valid-category equipment-category) ERR-INVALID-INPUT)
    (asserts! (is-valid-condition equipment-condition) ERR-INVALID-INPUT)
    
    (map-set equipment-registry
      { equipment-id: new-equipment-id }
      {
        name: equipment-name,
        description: equipment-description,
        owner: tx-sender,
        value-estimate: estimated-value,
        category: equipment-category,
        condition: equipment-condition,
        is-available: true,
        maintenance-due-at-block: (+ block-height BLOCKS-PER-QUARTER),
        registered-at-block: block-height
      }
    )
    
    (var-set equipment-count new-equipment-id)
    (ok new-equipment-id)
  )
)

;; Updates availability status of registered equipment
;; Only the equipment owner can modify availability
(define-public (set-equipment-availability (equipment-id uint) (available bool))
  (let ((equipment (unwrap! (map-get? equipment-registry { equipment-id: equipment-id }) ERR-NOT-FOUND)))
    (asserts! (is-marketplace-active) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (equipment-exists equipment-id) ERR-INVALID-INPUT)
    (asserts! (is-eq tx-sender (get owner equipment)) ERR-UNAUTHORIZED-ACCESS)
    
    (map-set equipment-registry
      { equipment-id: equipment-id }
      (merge equipment { is-available: available })
    )
    (ok true)
  )
)

;; Creates a new lease agreement between owner and renter
;; Issues an NFT certificate to represent lease ownership
;; Returns the unique lease agreement identifier
(define-public (create-lease 
    (equipment-id uint)
    (renter principal)
    (duration-blocks uint)
    (monthly-payment uint)
    (security-deposit uint))
  (let (
    (equipment (unwrap! (map-get? equipment-registry { equipment-id: equipment-id }) ERR-NOT-FOUND))
    (new-lease-id (+ (var-get lease-count) u1))
  )
    (asserts! (is-marketplace-active) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (equipment-exists equipment-id) ERR-INVALID-INPUT)
    (asserts! (is-eq tx-sender (get owner equipment)) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (get is-available equipment) ERR-EQUIPMENT-UNAVAILABLE)
    (asserts! (> duration-blocks u0) ERR-INVALID-DURATION)
    (asserts! (> monthly-payment u0) ERR-INVALID-AMOUNT)
    (asserts! (>= security-deposit u0) ERR-INVALID-AMOUNT)
    (asserts! (is-standard renter) ERR-INVALID-PRINCIPAL)
    
    (map-set lease-agreements
      { lease-id: new-lease-id }
      {
        equipment-id: equipment-id,
        lessor: tx-sender,
        lessee: renter,
        start-block: block-height,
        end-block: (+ block-height duration-blocks),
        monthly-rate: monthly-payment,
        deposit-amount: security-deposit,
        is-active: false,
        total-paid: u0,
        payment-due-at-block: (+ block-height BLOCKS-PER-MONTH),
        created-at-block: block-height
      }
    )
    
    (map-set equipment-registry
      { equipment-id: equipment-id }
      (merge equipment { is-available: false })
    )
    
    (try! (nft-mint? lease-certificate new-lease-id renter))
    
    (var-set lease-count new-lease-id)
    (ok new-lease-id)
  )
)

;; Processes a lease payment with automatic fee distribution
;; Splits payment between equipment owner and platform
;; Records transaction in payment history
(define-public (make-payment (lease-id uint) (payment-category (string-ascii 32)))
  (let (
    (lease (unwrap! (map-get? lease-agreements { lease-id: lease-id }) ERR-NOT-FOUND))
    (new-payment-id (+ (var-get payment-count) u1))
    (payment-amount (if (is-eq payment-category PAYMENT-TYPE-DEPOSIT)
                        (get deposit-amount lease)
                        (get monthly-rate lease)))
    (platform-fee (/ (* payment-amount (var-get platform-fee-basis-points)) BASIS-POINTS-DIVISOR))
    (owner-payment (- payment-amount platform-fee))
  )
    (asserts! (is-marketplace-active) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (lease-exists lease-id) ERR-INVALID-INPUT)
    (asserts! (is-valid-payment-type payment-category) ERR-INVALID-INPUT)
    (asserts! (or (is-eq tx-sender (get lessee lease)) 
                  (is-eq tx-sender (get lessor lease))) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (<= block-height (get end-block lease)) ERR-LEASE-EXPIRED)
    
    (try! (stx-transfer? owner-payment tx-sender (get lessor lease)))
    
    (if (> platform-fee u0)
      (try! (stx-transfer? platform-fee tx-sender (var-get contract-owner)))
      true
    )
    
    (map-set payment-history
      { lease-id: lease-id, payment-id: new-payment-id }
      {
        amount: payment-amount,
        paid-at-block: block-height,
        payment-type: payment-category,
        payer: tx-sender
      }
    )
    
    (let ((updated-lease (merge lease {
      is-active: true,
      total-paid: (+ (get total-paid lease) payment-amount),
      payment-due-at-block: (if (is-eq payment-category PAYMENT-TYPE-MONTHLY)
                             (+ block-height BLOCKS-PER-MONTH)
                             (get payment-due-at-block lease))
    })))
      (map-set lease-agreements { lease-id: lease-id } updated-lease)
    )
    
    (var-set payment-count new-payment-id)
    (ok new-payment-id)
  )
)

;; Terminates an active lease agreement
;; Burns the lease certificate NFT and releases equipment
(define-public (end-lease (lease-id uint))
  (let ((lease (unwrap! (map-get? lease-agreements { lease-id: lease-id }) ERR-NOT-FOUND)))
    (asserts! (is-marketplace-active) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (lease-exists lease-id) ERR-INVALID-INPUT)
    (asserts! (or (is-eq tx-sender (get lessor lease))
                  (is-eq tx-sender (get lessee lease))) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (get is-active lease) ERR-LEASE-INACTIVE)
    
    (map-set lease-agreements
      { lease-id: lease-id }
      (merge lease { is-active: false })
    )
    
    (let ((equipment (unwrap! (map-get? equipment-registry { equipment-id: (get equipment-id lease) }) ERR-NOT-FOUND)))
      (map-set equipment-registry
        { equipment-id: (get equipment-id lease) }
        (merge equipment { is-available: true })
      )
    )
    
    (try! (nft-burn? lease-certificate lease-id (get lessee lease)))
    
    (ok true)
  )
)

;; Records maintenance service performed on equipment
;; Updates the next scheduled maintenance date
(define-public (log-maintenance 
    (equipment-id uint)
    (service-description (string-ascii 64))
    (service-cost uint)
    (service-notes (string-ascii 256)))
  (let (
    (equipment (unwrap! (map-get? equipment-registry { equipment-id: equipment-id }) ERR-NOT-FOUND))
    (new-log-id (+ (var-get maintenance-log-count) u1))
  )
    (asserts! (is-marketplace-active) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (equipment-exists equipment-id) ERR-INVALID-INPUT)
    (asserts! (has-label service-description) ERR-INVALID-INPUT)
    (asserts! (>= service-cost u0) ERR-INVALID-AMOUNT)
    (asserts! (has-content service-notes) ERR-INVALID-INPUT)
    (asserts! (is-eq tx-sender (get owner equipment)) ERR-UNAUTHORIZED-ACCESS)
    
    (map-set maintenance-logs
      { equipment-id: equipment-id, log-id: new-log-id }
      {
        service-type: service-description,
        cost: service-cost,
        performed-by: tx-sender,
        completed-at-block: block-height,
        notes: service-notes
      }
    )
    
    (map-set equipment-registry
      { equipment-id: equipment-id }
      (merge equipment { maintenance-due-at-block: (+ block-height BLOCKS-PER-QUARTER) })
    )
    
    (var-set maintenance-log-count new-log-id)
    (ok new-log-id)
  )
)

;; Transfers lease certificate to a new lessee
;; Updates lease agreement with new lessee information
(define-public (transfer-lease (lease-id uint) (new-lessee principal))
  (let ((lease (unwrap! (map-get? lease-agreements { lease-id: lease-id }) ERR-NOT-FOUND)))
    (asserts! (is-marketplace-active) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (lease-exists lease-id) ERR-INVALID-INPUT)
    (asserts! (is-eq tx-sender (get lessee lease)) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (get is-active lease) ERR-LEASE-INACTIVE)
    (asserts! (is-standard new-lessee) ERR-INVALID-PRINCIPAL)
    
    (try! (nft-transfer? lease-certificate lease-id tx-sender new-lessee))
    
    (map-set lease-agreements
      { lease-id: lease-id }
      (merge lease { lessee: new-lessee })
    )
    
    (ok true)
  )
)

;; Retrieves complete equipment information
(define-read-only (get-equipment-info (equipment-id uint))
  (map-get? equipment-registry { equipment-id: equipment-id })
)

;; Retrieves complete lease agreement details
(define-read-only (get-lease-info (lease-id uint))
  (map-get? lease-agreements { lease-id: lease-id })
)

;; Retrieves payment transaction details
(define-read-only (get-payment-info (lease-id uint) (payment-id uint))
  (map-get? payment-history { lease-id: lease-id, payment-id: payment-id })
)

;; Retrieves maintenance service record
(define-read-only (get-maintenance-info (equipment-id uint) (log-id uint))
  (map-get? maintenance-logs { equipment-id: equipment-id, log-id: log-id })
)

;; Checks if lease payment is overdue
(define-read-only (is-payment-overdue (lease-id uint))
  (match (map-get? lease-agreements { lease-id: lease-id })
    lease (and (get is-active lease) (> block-height (get payment-due-at-block lease)))
    false
  )
)

;; Checks if equipment maintenance is due
(define-read-only (is-maintenance-due (equipment-id uint))
  (match (map-get? equipment-registry { equipment-id: equipment-id })
    equipment (>= block-height (get maintenance-due-at-block equipment))
    false
  )
)

;; Returns the current holder of a lease certificate
(define-read-only (get-certificate-owner (lease-id uint))
  (nft-get-owner? lease-certificate lease-id)
)

;; Returns total number of registered equipment
(define-read-only (get-equipment-total)
  (var-get equipment-count)
)

;; Returns total number of lease agreements
(define-read-only (get-lease-total)
  (var-get lease-count)
)

;; Transfers contract ownership to new administrator
(define-public (transfer-ownership (new-owner principal))
  (begin
    (asserts! (is-contract-owner) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (is-standard new-owner) ERR-INVALID-PRINCIPAL)
    (var-set contract-owner new-owner)
    (ok true)
  )
)

;; Updates platform fee rate with maximum limit enforcement
(define-public (set-platform-fee (new-fee uint))
  (begin
    (asserts! (is-contract-owner) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (<= new-fee MAX-PLATFORM-FEE) ERR-INVALID-AMOUNT)
    (var-set platform-fee-basis-points new-fee)
    (ok true)
  )
)

;; Pauses or resumes marketplace operations
(define-public (toggle-marketplace-status)
  (begin
    (asserts! (is-contract-owner) ERR-UNAUTHORIZED-ACCESS)
    (var-set is-marketplace-paused (not (var-get is-marketplace-paused)))
    (ok (var-get is-marketplace-paused))
  )
)

;; Emergency withdrawal function for contract balance recovery
(define-public (emergency-withdraw (amount uint))
  (begin
    (asserts! (is-contract-owner) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (var-get is-marketplace-paused) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (> amount u0) ERR-INVALID-AMOUNT)
    (try! (stx-transfer? amount (as-contract tx-sender) (var-get contract-owner)))
    (ok true)
  )
)