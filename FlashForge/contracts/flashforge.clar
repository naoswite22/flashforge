;; Flash Forge - Advanced Flash Loan Protocol with Arbitrage Detection
;; Features: Collateral-free loans, automated arbitrage, liquidation protection, fee optimization

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-unauthorized (err u100))
(define-constant err-insufficient-liquidity (err u101))
(define-constant err-loan-active (err u102))
(define-constant err-repayment-failed (err u103))
(define-constant err-invalid-amount (err u104))
(define-constant err-pool-exists (err u105))
(define-constant err-pool-not-found (err u106))
(define-constant err-max-utilization (err u107))
(define-constant err-callback-failed (err u108))
(define-constant err-insufficient-fee (err u109))
(define-constant err-arbitrage-failed (err u110))
(define-constant err-deadline-passed (err u111))
(define-constant err-paused (err u112))

;; Protocol Parameters
(define-constant base-fee u30) ;; 0.3% base fee (in basis points)
(define-constant premium-fee u50) ;; 0.5% premium fee for high utilization
(define-constant max-loan-duration u10) ;; Maximum 10 blocks for repayment
(define-constant min-liquidity u1000000) ;; 1 STX minimum liquidity
(define-constant max-utilization-rate u9000) ;; 90% max utilization
(define-constant liquidation-threshold u9500) ;; 95% liquidation trigger
(define-constant arbitrage-share u2000) ;; 20% profit share for arbitrage
(define-constant emergency-withdrawal-delay u144) ;; ~24 hours delay

;; Data Variables
(define-data-var total-liquidity uint u0)
(define-data-var total-borrowed uint u0)
(define-data-var total-fees-earned uint u0)
(define-data-var loan-counter uint u0)
(define-data-var pool-counter uint u0)
(define-data-var protocol-paused bool false)
(define-data-var arbitrage-enabled bool true)
(define-data-var total-arbitrage-profit uint u0)

;; Data Maps
(define-map liquidity-pools
    uint ;; pool-id
    {
        token: principal,
        total-liquidity: uint,
        available-liquidity: uint,
        total-borrowed: uint,
        fee-rate: uint,
        is-active: bool,
        created-at: uint,
        last-update: uint
    })

(define-map liquidity-providers
    { pool-id: uint, provider: principal }
    {
        amount-provided: uint,
        rewards-earned: uint,
        last-deposit: uint,
        share-percentage: uint
    })

(define-map active-loans
    uint ;; loan-id
    {
        borrower: principal,
        pool-id: uint,
        amount: uint,
        fee: uint,
        borrowed-at: uint,
        deadline: uint,
        is-repaid: bool,
        callback-contract: (optional principal)
    })

(define-map borrower-history
    principal
    {
        total-borrowed: uint,
        total-repaid: uint,
        successful-loans: uint,
        failed-loans: uint,
        total-fees-paid: uint,
        credit-score: uint
    })

(define-map arbitrage-opportunities
    uint ;; opportunity-id
    {
        pool-from: uint,
        pool-to: uint,
        amount: uint,
        expected-profit: uint,
        executor: (optional principal),
        executed-at: uint,
        is-successful: bool
    })

(define-map pool-statistics
    uint ;; pool-id
    {
        total-loans: uint,
        successful-repayments: uint,
        liquidations: uint,
        average-utilization: uint,
        total-fees-generated: uint
    })

;; Private Functions
(define-private (calculate-fee (amount uint) (utilization uint))
    (let ((base (/ (* amount base-fee) u10000))
          (premium (if (> utilization u7000)
                      (/ (* amount premium-fee) u10000)
                      u0)))
        (+ base premium)))

(define-private (calculate-utilization (pool-id uint))
    (match (map-get? liquidity-pools pool-id)
        pool (if (is-eq (get total-liquidity pool) u0)
                u0
                (/ (* (get total-borrowed pool) u10000) (get total-liquidity pool)))
        u0))

(define-private (calculate-share (provider-amount uint) (total-amount uint))
    (if (is-eq total-amount u0)
        u0
        (/ (* provider-amount u10000) total-amount)))

(define-private (update-credit-score (borrower principal) (is-successful bool))
    (match (map-get? borrower-history borrower)
        history (let ((current-score (get credit-score history))
                     (new-score (if is-successful
                                   (+ current-score u10)
                                   (- current-score u50))))
            (map-set borrower-history borrower
                    (merge history { credit-score: new-score }))
            new-score)
        u5000))

(define-private (distribute-fees (pool-id uint) (fee-amount uint))
    (match (map-get? liquidity-pools pool-id)
        pool (begin
            (map-set liquidity-pools pool-id
                    (merge pool { 
                        available-liquidity: (+ (get available-liquidity pool) fee-amount)
                    }))
            (var-set total-fees-earned (+ (var-get total-fees-earned) fee-amount))
            true)
        false))

(define-private (check-arbitrage (amount uint) (from-pool uint) (to-pool uint))
    (match (map-get? liquidity-pools from-pool)
        pool-from (match (map-get? liquidity-pools to-pool)
                    pool-to (let ((from-utilization (calculate-utilization from-pool))
                                 (to-utilization (calculate-utilization to-pool)))
                              (> from-utilization to-utilization))
                    false)
        false))

;; Read-only Functions
(define-read-only (get-pool-info (pool-id uint))
    (ok (map-get? liquidity-pools pool-id)))

(define-read-only (get-loan-info (loan-id uint))
    (ok (map-get? active-loans loan-id)))

(define-read-only (get-provider-info (pool-id uint) (provider principal))
    (ok (map-get? liquidity-providers { pool-id: pool-id, provider: provider })))

(define-read-only (get-borrower-history (borrower principal))
    (ok (map-get? borrower-history borrower)))

(define-read-only (get-pool-statistics (pool-id uint))
    (ok (map-get? pool-statistics pool-id)))

(define-read-only (calculate-loan-fee (pool-id uint) (amount uint))
    (let ((utilization (calculate-utilization pool-id)))
        (ok (calculate-fee amount utilization))))

(define-read-only (get-available-liquidity (pool-id uint))
    (match (map-get? liquidity-pools pool-id)
        pool (ok (get available-liquidity pool))
        (err err-pool-not-found)))

(define-read-only (get-protocol-stats)
    (ok {
        total-liquidity: (var-get total-liquidity),
        total-borrowed: (var-get total-borrowed),
        total-fees: (var-get total-fees-earned),
        total-arbitrage: (var-get total-arbitrage-profit),
        is-paused: (var-get protocol-paused)
    }))

;; Public Functions
(define-public (create-pool (token principal) (initial-liquidity uint))
    (let ((pool-id (+ (var-get pool-counter) u1)))
        ;; Validations
        (asserts! (>= initial-liquidity min-liquidity) err-invalid-amount)
        (asserts! (not (var-get protocol-paused)) err-paused)
        
        ;; Transfer initial liquidity
        (try! (stx-transfer? initial-liquidity tx-sender (as-contract tx-sender)))
        
        ;; Create pool
        (map-set liquidity-pools pool-id {
            token: token,
            total-liquidity: initial-liquidity,
            available-liquidity: initial-liquidity,
            total-borrowed: u0,
            fee-rate: base-fee,
            is-active: true,
            created-at: burn-block-height,
            last-update: burn-block-height
        })
        
        ;; Record provider
        (map-set liquidity-providers 
                { pool-id: pool-id, provider: tx-sender }
                {
                    amount-provided: initial-liquidity,
                    rewards-earned: u0,
                    last-deposit: burn-block-height,
                    share-percentage: u10000
                })
        
        ;; Initialize statistics
        (map-set pool-statistics pool-id {
            total-loans: u0,
            successful-repayments: u0,
            liquidations: u0,
            average-utilization: u0,
            total-fees-generated: u0
        })
        
        ;; Update globals
        (var-set pool-counter pool-id)
        (var-set total-liquidity (+ (var-get total-liquidity) initial-liquidity))
        
        (ok pool-id)))

(define-public (add-liquidity (pool-id uint) (amount uint))
    (let ((pool (unwrap! (map-get? liquidity-pools pool-id) err-pool-not-found))
          (provider-info (default-to 
                         { amount-provided: u0, rewards-earned: u0, 
                           last-deposit: burn-block-height, share-percentage: u0 }
                         (map-get? liquidity-providers { pool-id: pool-id, provider: tx-sender }))))
        ;; Validations
        (asserts! (get is-active pool) err-unauthorized)
        (asserts! (> amount u0) err-invalid-amount)
        (asserts! (not (var-get protocol-paused)) err-paused)
        
        ;; Transfer liquidity
        (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
        
        ;; Update pool
        (map-set liquidity-pools pool-id
                (merge pool {
                    total-liquidity: (+ (get total-liquidity pool) amount),
                    available-liquidity: (+ (get available-liquidity pool) amount),
                    last-update: burn-block-height
                }))
        
        ;; Update provider
        (let ((new-amount (+ (get amount-provided provider-info) amount))
              (new-share (calculate-share new-amount (+ (get total-liquidity pool) amount))))
            (map-set liquidity-providers 
                    { pool-id: pool-id, provider: tx-sender }
                    (merge provider-info {
                        amount-provided: new-amount,
                        last-deposit: burn-block-height,
                        share-percentage: new-share
                    })))
        
        ;; Update global liquidity
        (var-set total-liquidity (+ (var-get total-liquidity) amount))
        
        (ok true)))

(define-public (flash-loan (pool-id uint) (amount uint) (callback-contract (optional principal)))
    (let ((pool (unwrap! (map-get? liquidity-pools pool-id) err-pool-not-found))
          (loan-id (+ (var-get loan-counter) u1))
          (utilization (calculate-utilization pool-id))
          (fee (calculate-fee amount utilization))
          (borrower-info (default-to 
                         { total-borrowed: u0, total-repaid: u0, successful-loans: u0,
                           failed-loans: u0, total-fees-paid: u0, credit-score: u5000 }
                         (map-get? borrower-history tx-sender))))
        
        ;; Validations
        (asserts! (get is-active pool) err-unauthorized)
        (asserts! (<= amount (get available-liquidity pool)) err-insufficient-liquidity)
        (asserts! (< utilization max-utilization-rate) err-max-utilization)
        (asserts! (not (var-get protocol-paused)) err-paused)
        (asserts! (>= (get credit-score borrower-info) u1000) err-unauthorized)
        
        ;; Create loan record
        (map-set active-loans loan-id {
            borrower: tx-sender,
            pool-id: pool-id,
            amount: amount,
            fee: fee,
            borrowed-at: burn-block-height,
            deadline: (+ burn-block-height max-loan-duration),
            is-repaid: false,
            callback-contract: callback-contract
        })
        
        ;; Update pool
        (map-set liquidity-pools pool-id
                (merge pool {
                    available-liquidity: (- (get available-liquidity pool) amount),
                    total-borrowed: (+ (get total-borrowed pool) amount)
                }))
        
        ;; Update borrower history
        (map-set borrower-history tx-sender
                (merge borrower-info {
                    total-borrowed: (+ (get total-borrowed borrower-info) amount)
                }))
        
        ;; Update statistics
        (match (map-get? pool-statistics pool-id)
            stats (map-set pool-statistics pool-id
                         (merge stats { total-loans: (+ (get total-loans stats) u1) }))
            true)
        
        ;; Update globals
        (var-set loan-counter loan-id)
        (var-set total-borrowed (+ (var-get total-borrowed) amount))
        
        ;; Transfer funds to borrower
        (try! (as-contract (stx-transfer? amount tx-sender tx-sender)))
        
        (ok loan-id)))

(define-public (repay-loan (loan-id uint))
    (let ((loan (unwrap! (map-get? active-loans loan-id) err-unauthorized))
          (repayment-amount (+ (get amount loan) (get fee loan)))
          (pool (unwrap! (map-get? liquidity-pools (get pool-id loan)) err-pool-not-found)))
        
        ;; Validations
        (asserts! (is-eq tx-sender (get borrower loan)) err-unauthorized)
        (asserts! (not (get is-repaid loan)) err-unauthorized)
        (asserts! (<= burn-block-height (get deadline loan)) err-deadline-passed)
        
        ;; Transfer repayment
        (try! (stx-transfer? repayment-amount tx-sender (as-contract tx-sender)))
        
        ;; Update loan status
        (map-set active-loans loan-id
                (merge loan { is-repaid: true }))
        
        ;; Update pool
        (map-set liquidity-pools (get pool-id loan)
                (merge pool {
                    available-liquidity: (+ (get available-liquidity pool) repayment-amount),
                    total-borrowed: (- (get total-borrowed pool) (get amount loan))
                }))
        
        ;; Distribute fees
        (distribute-fees (get pool-id loan) (get fee loan))
        
        ;; Update borrower history
        (match (map-get? borrower-history tx-sender)
            history (map-set borrower-history tx-sender
                           (merge history {
                               total-repaid: (+ (get total-repaid history) (get amount loan)),
                               successful-loans: (+ (get successful-loans history) u1),
                               total-fees-paid: (+ (get total-fees-paid history) (get fee loan))
                           }))
            true)
        
        ;; Update credit score
        (update-credit-score tx-sender true)
        
        ;; Update statistics
        (match (map-get? pool-statistics (get pool-id loan))
            stats (map-set pool-statistics (get pool-id loan)
                         (merge stats {
                             successful-repayments: (+ (get successful-repayments stats) u1),
                             total-fees-generated: (+ (get total-fees-generated stats) (get fee loan))
                         }))
            true)
        
        ;; Update globals
        (var-set total-borrowed (- (var-get total-borrowed) (get amount loan)))
        
        (ok true)))

(define-public (execute-arbitrage (from-pool uint) (to-pool uint) (amount uint))
    (let ((can-arbitrage (check-arbitrage amount from-pool to-pool)))
        
        ;; Validations
        (asserts! can-arbitrage err-arbitrage-failed)
        (asserts! (var-get arbitrage-enabled) err-unauthorized)
        (asserts! (not (var-get protocol-paused)) err-paused)
        
        ;; Execute flash loan for arbitrage
        (let ((loan-id (try! (flash-loan from-pool amount none))))
            
            ;; Simulate arbitrage execution
            ;; In production, this would interact with DEXs or other protocols
            (let ((profit (/ (* amount u100) u10000))) ;; 1% profit simulation
                
                ;; Repay loan with profit
                (try! (repay-loan loan-id))
                
                ;; Distribute arbitrage profit
                (let ((protocol-share (/ (* profit arbitrage-share) u10000))
                      (executor-share (- profit protocol-share)))
                    
                    ;; Transfer executor share
                    (try! (as-contract (stx-transfer? executor-share tx-sender tx-sender)))
                    
                    ;; Update protocol treasury
                    (var-set total-arbitrage-profit (+ (var-get total-arbitrage-profit) protocol-share))
                    
                    (ok profit))))))

(define-public (withdraw-liquidity (pool-id uint) (amount uint))
    (let ((pool (unwrap! (map-get? liquidity-pools pool-id) err-pool-not-found))
          (provider-info (unwrap! (map-get? liquidity-providers { pool-id: pool-id, provider: tx-sender })
                                 err-unauthorized)))
        
        ;; Validations
        (asserts! (<= amount (get amount-provided provider-info)) err-insufficient-liquidity)
        (asserts! (<= amount (get available-liquidity pool)) err-insufficient-liquidity)
        (asserts! (not (var-get protocol-paused)) err-paused)
        
        ;; Calculate proportional rewards
        (let ((rewards (/ (* (get rewards-earned provider-info) (get share-percentage provider-info)) u10000))
              (total-withdrawal (+ amount rewards)))
            
            ;; Transfer funds
            (try! (as-contract (stx-transfer? total-withdrawal tx-sender tx-sender)))
            
            ;; Update pool
            (map-set liquidity-pools pool-id
                    (merge pool {
                        total-liquidity: (- (get total-liquidity pool) amount),
                        available-liquidity: (- (get available-liquidity pool) amount)
                    }))
            
            ;; Update provider
            (map-set liquidity-providers 
                    { pool-id: pool-id, provider: tx-sender }
                    (merge provider-info {
                        amount-provided: (- (get amount-provided provider-info) amount),
                        rewards-earned: u0
                    }))
            
            ;; Update global liquidity
            (var-set total-liquidity (- (var-get total-liquidity) amount))
            
            (ok total-withdrawal))))

(define-public (liquidate-expired-loan (loan-id uint))
    (let ((loan (unwrap! (map-get? active-loans loan-id) err-unauthorized))
          (pool (unwrap! (map-get? liquidity-pools (get pool-id loan)) err-pool-not-found)))
        
        ;; Validations
        (asserts! (not (get is-repaid loan)) err-unauthorized)
        (asserts! (> burn-block-height (get deadline loan)) err-unauthorized)
        
        ;; Update loan status
        (map-set active-loans loan-id
                (merge loan { is-repaid: false }))
        
        ;; Update borrower history - mark as failed
        (match (map-get? borrower-history (get borrower loan))
            history (map-set borrower-history (get borrower loan)
                           (merge history {
                               failed-loans: (+ (get failed-loans history) u1)
                           }))
            true)
        
        ;; Update credit score negatively
        (update-credit-score (get borrower loan) false)
        
        ;; Update statistics
        (match (map-get? pool-statistics (get pool-id loan))
            stats (map-set pool-statistics (get pool-id loan)
                         (merge stats {
                             liquidations: (+ (get liquidations stats) u1)
                         }))
            true)
        
        ;; Liquidator receives small reward (0.1% of loan amount)
        (let ((reward (/ (get amount loan) u1000)))
            (try! (as-contract (stx-transfer? reward tx-sender tx-sender)))
            (ok reward))))

;; Admin Functions
(define-public (pause-protocol)
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-unauthorized)
        (var-set protocol-paused true)
        (ok true)))

(define-public (unpause-protocol)
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-unauthorized)
        (var-set protocol-paused false)
        (ok true)))

(define-public (toggle-arbitrage)
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-unauthorized)
        (var-set arbitrage-enabled (not (var-get arbitrage-enabled)))
        (ok (var-get arbitrage-enabled))))

(define-public (withdraw-protocol-fees (amount uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-unauthorized)
        (asserts! (<= amount (var-get total-fees-earned)) err-insufficient-liquidity)
        (var-set total-fees-earned (- (var-get total-fees-earned) amount))
        (as-contract (stx-transfer? amount tx-sender contract-owner))))