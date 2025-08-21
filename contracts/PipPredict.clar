;; PipPredict - Forex Prediction Market
;; Users stake STX on currency pair price movements with timeframes

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-insufficient-funds (err u103))
(define-constant err-market-closed (err u104))
(define-constant err-market-resolved (err u105))
(define-constant err-invalid-prediction (err u106))
(define-constant err-invalid-timeframe (err u107))
(define-constant err-invalid-stake (err u108))
(define-constant err-market-active (err u109))
(define-constant err-invalid-price (err u110))

;; Data Variables
(define-data-var next-market-id uint u1)
(define-data-var platform-fee-rate uint u200) ;; 2% in basis points
(define-data-var min-stake-amount uint u100000) ;; 0.1 STX minimum
(define-data-var max-timeframe uint u10080) ;; 1 week in minutes

;; Market status constants
(define-constant market-active u1)
(define-constant market-closed u2)
(define-constant market-resolved u3)

;; Prediction direction constants
(define-constant direction-up u1)
(define-constant direction-down u2)

;; Data Maps
(define-map markets
  { market-id: uint }
  {
    currency-pair: (string-ascii 10),
    creator: principal,
    start-price: uint,
    end-price: uint,
    start-block: uint,
    end-block: uint,
    timeframe-minutes: uint,
    status: uint,
    total-up-stakes: uint,
    total-down-stakes: uint,
    winning-direction: uint,
    created-at: uint
  }
)

(define-map predictions
  { market-id: uint, user: principal }
  {
    direction: uint,
    stake-amount: uint,
    predicted-at: uint,
    claimed: bool
  }
)

(define-map user-stats
  { user: principal }
  {
    total-predictions: uint,
    correct-predictions: uint,
    total-staked: uint,
    total-winnings: uint
  }
)

(define-map market-participants
  { market-id: uint, user: principal }
  { participated: bool }
)

;; Input validation functions
(define-private (is-valid-currency-pair (pair (string-ascii 10)))
  (or (is-eq pair "EURUSD")
      (is-eq pair "GBPUSD")
      (is-eq pair "USDJPY")
      (is-eq pair "USDCHF")
      (is-eq pair "AUDUSD")
      (is-eq pair "USDCAD")
      (is-eq pair "NZDUSD"))
)

(define-private (is-valid-direction (direction uint))
  (or (is-eq direction direction-up)
      (is-eq direction direction-down))
)

(define-private (is-valid-timeframe (minutes uint))
  (and (>= minutes u5) (<= minutes (var-get max-timeframe)))
)

(define-private (is-valid-price (price uint))
  (and (> price u0) (< price u1000000000))
)

(define-private (is-valid-stake (amount uint))
  (>= amount (var-get min-stake-amount))
)

;; Read-only functions
(define-read-only (get-market (market-id uint))
  (map-get? markets { market-id: market-id })
)

(define-read-only (get-prediction (market-id uint) (user principal))
  (map-get? predictions { market-id: market-id, user: user })
)

(define-read-only (get-user-stats (user principal))
  (default-to 
    { total-predictions: u0, correct-predictions: u0, total-staked: u0, total-winnings: u0 }
    (map-get? user-stats { user: user })
  )
)

(define-read-only (get-next-market-id)
  (var-get next-market-id)
)

(define-read-only (get-platform-fee-rate)
  (var-get platform-fee-rate)
)

(define-read-only (get-min-stake-amount)
  (var-get min-stake-amount)
)

(define-read-only (is-market-active (market-id uint))
  (match (map-get? markets { market-id: market-id })
    market (and (is-eq (get status market) market-active)
                (< block-height (get end-block market)))
    false
  )
)

(define-read-only (calculate-potential-winnings (market-id uint) (stake-amount uint) (direction uint))
  (match (map-get? markets { market-id: market-id })
    market 
      (let
        (
          (total-up (get total-up-stakes market))
          (total-down (get total-down-stakes market))
          (total-pool (+ total-up total-down))
          (opposing-pool (if (is-eq direction direction-up) total-down total-up))
          (platform-fee (/ (* total-pool (var-get platform-fee-rate)) u10000))
          (net-pool (- total-pool platform-fee))
        )
        (if (> opposing-pool u0)
          (+ stake-amount (/ (* stake-amount opposing-pool) 
                            (if (is-eq direction direction-up) total-up total-down)))
          stake-amount
        )
      )
    u0
  )
)

;; Public functions
(define-public (create-market 
  (currency-pair (string-ascii 10))
  (start-price uint)
  (timeframe-minutes uint)
)
  (let
    (
      (market-id (var-get next-market-id))
      (end-block (+ block-height timeframe-minutes))
    )
    (asserts! (is-valid-currency-pair currency-pair) err-invalid-prediction)
    (asserts! (is-valid-price start-price) err-invalid-price)
    (asserts! (is-valid-timeframe timeframe-minutes) err-invalid-timeframe)

    (map-set markets
      { market-id: market-id }
      {
        currency-pair: currency-pair,
        creator: tx-sender,
        start-price: start-price,
        end-price: u0,
        start-block: block-height,
        end-block: end-block,
        timeframe-minutes: timeframe-minutes,
        status: market-active,
        total-up-stakes: u0,
        total-down-stakes: u0,
        winning-direction: u0,
        created-at: block-height
      }
    )

    (var-set next-market-id (+ market-id u1))
    (ok market-id)
  )
)

(define-public (place-prediction (market-id uint) (direction uint) (stake-amount uint))
  (let
    (
      (market (unwrap! (map-get? markets { market-id: market-id }) err-not-found))
      (existing-prediction (map-get? predictions { market-id: market-id, user: tx-sender }))
      (current-stats (get-user-stats tx-sender))
    )
    (asserts! (is-none existing-prediction) err-unauthorized)
    (asserts! (is-market-active market-id) err-market-closed)
    (asserts! (is-valid-direction direction) err-invalid-prediction)
    (asserts! (is-valid-stake stake-amount) err-invalid-stake)

    ;; Transfer stake to contract
    (try! (stx-transfer? stake-amount tx-sender (as-contract tx-sender)))

    ;; Record prediction
    (map-set predictions
      { market-id: market-id, user: tx-sender }
      {
        direction: direction,
        stake-amount: stake-amount,
        predicted-at: block-height,
        claimed: false
      }
    )

    ;; Fix type mismatch by updating stakes separately based on direction
    (if (is-eq direction direction-up)
      (map-set markets
        { market-id: market-id }
        (merge market { total-up-stakes: (+ (get total-up-stakes market) stake-amount) })
      )
      (map-set markets
        { market-id: market-id }
        (merge market { total-down-stakes: (+ (get total-down-stakes market) stake-amount) })
      )
    )

    ;; Update user stats
    (map-set user-stats
      { user: tx-sender }
      (merge current-stats
        {
          total-predictions: (+ (get total-predictions current-stats) u1),
          total-staked: (+ (get total-staked current-stats) stake-amount)
        }
      )
    )

    ;; Mark participation
    (map-set market-participants
      { market-id: market-id, user: tx-sender }
      { participated: true }
    )

    (ok true)
  )
)

(define-public (resolve-market (market-id uint) (end-price uint))
  (let
    (
      ;; Add validation for market-id before using in map operations
      (validated-market-id (begin
        (asserts! (> market-id u0) err-not-found)
        (asserts! (< market-id (var-get next-market-id)) err-not-found)
        market-id))
      (market (unwrap! (map-get? markets { market-id: validated-market-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender (get creator market)) err-unauthorized)
    (asserts! (>= block-height (get end-block market)) err-market-active)
    (asserts! (is-eq (get status market) market-active) err-market-resolved)
    (asserts! (is-valid-price end-price) err-invalid-price)

    (let
      (
        (start-price (get start-price market))
        (winning-direction (if (> end-price start-price) direction-up direction-down))
      )
      (map-set markets
        { market-id: validated-market-id }
        (merge market
          {
            end-price: end-price,
            status: market-resolved,
            winning-direction: winning-direction
          }
        )
      )
      (ok winning-direction)
    )
  )
)

(define-public (claim-winnings (market-id uint))
  (let
    (
      ;; Add validation for market-id before using in map operations
      (validated-market-id (begin
        (asserts! (> market-id u0) err-not-found)
        (asserts! (< market-id (var-get next-market-id)) err-not-found)
        market-id))
      (market (unwrap! (map-get? markets { market-id: validated-market-id }) err-not-found))
      (prediction (unwrap! (map-get? predictions { market-id: validated-market-id, user: tx-sender }) err-not-found))
      (current-stats (get-user-stats tx-sender))
    )
    (asserts! (is-eq (get status market) market-resolved) err-market-active)
    (asserts! (not (get claimed prediction)) err-unauthorized)

    (let
      (
        (user-direction (get direction prediction))
        (winning-direction (get winning-direction market))
        (stake-amount (get stake-amount prediction))
        (total-up (get total-up-stakes market))
        (total-down (get total-down-stakes market))
        (total-pool (+ total-up total-down))
        (platform-fee (/ (* total-pool (var-get platform-fee-rate)) u10000))
        (net-pool (- total-pool platform-fee))
      )

      ;; Mark as claimed
      (map-set predictions
        { market-id: validated-market-id, user: tx-sender }
        (merge prediction { claimed: true })
      )

      (if (is-eq user-direction winning-direction)
        ;; User won - calculate winnings
        (let
          (
            (winning-pool (if (is-eq winning-direction direction-up) total-up total-down))
            (losing-pool (if (is-eq winning-direction direction-up) total-down total-up))
            (user-share (/ (* stake-amount losing-pool) winning-pool))
            (total-winnings (+ stake-amount user-share))
          )
          ;; Transfer winnings
          (try! (as-contract (stx-transfer? total-winnings tx-sender tx-sender)))

          ;; Update user stats
          (map-set user-stats
            { user: tx-sender }
            (merge current-stats
              {
                correct-predictions: (+ (get correct-predictions current-stats) u1),
                total-winnings: (+ (get total-winnings current-stats) total-winnings)
              }
            )
          )
          (ok total-winnings)
        )
        ;; User lost - no payout
        (ok u0)
      )
    )
  )
)

;; Admin functions
(define-public (set-platform-fee-rate (new-rate uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= new-rate u1000) err-invalid-prediction) ;; Max 10%
    (var-set platform-fee-rate new-rate)
    (ok true)
  )
)

(define-public (set-min-stake-amount (new-amount uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> new-amount u0) err-invalid-stake)
    (var-set min-stake-amount new-amount)
    (ok true)
  )
)

(define-public (withdraw-platform-fees)
  (let
    (
      (contract-balance (stx-get-balance (as-contract tx-sender)))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> contract-balance u0) err-insufficient-funds)

    (try! (as-contract (stx-transfer? contract-balance tx-sender contract-owner)))
    (ok contract-balance)
  )
)
