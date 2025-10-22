;; HarvestShare - Cooperative Farm Yield Distribution
;; Splits harvest profits among farm stakeholders

(define-constant ERR-ACCESS-DENIED (err u400))
(define-constant ERR-INVALID-DATA (err u401))
(define-constant ERR-STAKEHOLDER-LIMIT (err u402))
(define-constant ERR-EMPTY-SILO (err u403))
(define-constant ERR-BAD-ALLOCATION (err u404))

(define-constant FARM-MANAGER tx-sender)
(define-constant MAX-STAKEHOLDERS u7)

(define-map stakeholders
  { stake-id: uint }
  {
    farmer: principal,
    allocation-bps: uint,
    harvest-limit: uint,
    lifetime-earnings: uint,
    participating: bool
  }
)

(define-data-var stake-count uint u0)
(define-data-var harvest-silo uint u0)
(define-data-var cumulative-harvest uint u0)
(define-data-var season-number uint u0)

(define-private (check-allocation (bps uint))
  (and (> bps u0) (<= bps u10000))
)

(define-read-only (lookup-stakeholder (stake-id uint))
  (map-get? stakeholders { stake-id: stake-id })
)

(define-private (determine-payout (stake-id uint) (silo-total uint))
  (match (map-get? stakeholders { stake-id: stake-id })
    stake
    (let
      (
        (bps (get allocation-bps stake))
        (limit (get harvest-limit stake))
        (amount (/ (* silo-total bps) u10000))
      )
      (if (> amount limit) limit amount)
    )
    u0
  )
)

(define-private (distribute-to-farmer (stake-id uint) (silo-total uint))
  (match (map-get? stakeholders { stake-id: stake-id })
    stake
    (let
      (
        (farmer (get farmer stake))
        (lifetime (get lifetime-earnings stake))
        (payout (determine-payout stake-id silo-total))
      )
      (if (and (get participating stake) (> payout u0))
        (begin
          (map-set stakeholders
            { stake-id: stake-id }
            (merge stake { lifetime-earnings: (+ lifetime payout) })
          )
          (match (as-contract (stx-transfer? payout tx-sender farmer))
            success (ok payout)
            error (err error)
          )
        )
        (ok u0)
      )
    )
    (ok u0)
  )
)

(define-private (cascade-distribution (silo-total uint))
  (let ((total-stakes (var-get stake-count)))
    (begin
      (if (> total-stakes u0) (try! (distribute-to-farmer u1 silo-total)) u0)
      (if (> total-stakes u1) (try! (distribute-to-farmer u2 silo-total)) u0)
      (if (> total-stakes u2) (try! (distribute-to-farmer u3 silo-total)) u0)
      (if (> total-stakes u3) (try! (distribute-to-farmer u4 silo-total)) u0)
      (if (> total-stakes u4) (try! (distribute-to-farmer u5 silo-total)) u0)
      (if (> total-stakes u5) (try! (distribute-to-farmer u6 silo-total)) u0)
      (if (> total-stakes u6) (try! (distribute-to-farmer u7 silo-total)) u0)
      (ok true)
    )
  )
)

(define-public (onboard-stakeholder (farmer principal) (allocation-bps uint) (harvest-limit uint))
  (let
    (
      (current (var-get stake-count))
      (next-id (+ current u1))
    )
    (asserts! (is-eq tx-sender FARM-MANAGER) ERR-ACCESS-DENIED)
    (asserts! (< current MAX-STAKEHOLDERS) ERR-STAKEHOLDER-LIMIT)
    (asserts! (check-allocation allocation-bps) ERR-BAD-ALLOCATION)
    (asserts! (> harvest-limit u0) ERR-INVALID-DATA)
    
    (map-set stakeholders
      { stake-id: next-id }
      {
        farmer: farmer,
        allocation-bps: allocation-bps,
        harvest-limit: harvest-limit,
        lifetime-earnings: u0,
        participating: true
      }
    )
    
    (var-set stake-count next-id)
    (ok next-id)
  )
)

(define-public (adjust-participation (stake-id uint) (participating bool))
  (match (map-get? stakeholders { stake-id: stake-id })
    stake
    (begin
      (asserts! (is-eq tx-sender FARM-MANAGER) ERR-ACCESS-DENIED)
      (map-set stakeholders
        { stake-id: stake-id }
        (merge stake { participating: participating })
      )
      (ok true)
    )
    ERR-INVALID-DATA
  )
)

(define-public (deposit-harvest (amount uint))
  (begin
    (asserts! (> amount u0) ERR-INVALID-DATA)
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    (var-set cumulative-harvest (+ (var-get cumulative-harvest) amount))
    (var-set harvest-silo (+ (var-get harvest-silo) amount))
    (ok amount)
  )
)

(define-public (settle-season)
  (let
    (
      (silo (var-get harvest-silo))
      (season (+ (var-get season-number) u1))
    )
    (asserts! (> silo u0) ERR-EMPTY-SILO)
    (try! (cascade-distribution silo))
    (var-set season-number season)
    (var-set harvest-silo u0)
    (ok season)
  )
)

(define-read-only (cooperative-stats)
  {
    stakeholders: (var-get stake-count),
    cumulative-harvest: (var-get cumulative-harvest),
    harvest-silo: (var-get harvest-silo),
    season-number: (var-get season-number)
  }
)

(define-read-only (all-stakeholders)
  (map lookup-stakeholder (list u1 u2 u3 u4 u5 u6 u7))
)