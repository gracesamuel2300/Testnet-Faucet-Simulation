(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_OWNER_ONLY (err u100))
(define-constant ERR_INSUFFICIENT_BALANCE (err u101))
(define-constant ERR_ALREADY_CLAIMED (err u102))
(define-constant ERR_INVALID_AMOUNT (err u103))
(define-constant ERR_FAUCET_EMPTY (err u104))
(define-constant ERR_TRANSFER_FAILED (err u105))
(define-constant ERR_FAUCET_DISABLED (err u106))
(define-constant ERR_COOLDOWN_ACTIVE (err u107))
(define-constant ERR_AMOUNT_TOO_HIGH (err u108))
(define-constant ERR_NOT_WHITELISTED (err u112))
(define-constant ERR_ALREADY_WHITELISTED (err u113))
(define-constant ERR_EMPTY_BATCH (err u114))
(define-constant ERR_BATCH_TOO_LARGE (err u115))
(define-constant ERR_USER_BLACKLISTED (err u116))
(define-constant ERR_NOT_BLACKLISTED (err u117))

(define-data-var faucet-amount uint u1000000)
(define-data-var max-claims uint u1000)
(define-data-var total-claims uint u0)
(define-data-var faucet-enabled bool true)
(define-data-var cooldown-period uint u144)
(define-data-var max-claim-amount uint u5000000)
(define-data-var min-reserve-balance uint u0)



(define-constant ERR_INVALID_REFERRER (err u109))
(define-constant ERR_SELF_REFERRAL (err u110))
(define-constant ERR_ALREADY_REFERRED (err u111))


(define-data-var referral-bonus-percentage uint u10)
(define-data-var referrer-bonus-percentage uint u5)
(define-data-var max-referral-bonus uint u500000)
(define-data-var whitelist-enabled bool false)
(define-data-var max-batch-size uint u20)


(define-public (claim-tokens)
  (let (
    (claimer tx-sender)
    (current-block stacks-block-height)
    (claim-amount (var-get faucet-amount))
    (contract-balance (stx-get-balance (as-contract tx-sender)))
  )
    (asserts! (var-get faucet-enabled) ERR_FAUCET_DISABLED)
    (asserts! (is-none (map-get? blacklisted-users claimer)) ERR_USER_BLACKLISTED)
    (asserts! (if (var-get whitelist-enabled) (is-some (map-get? whitelist claimer)) true) ERR_NOT_WHITELISTED)
    (asserts! (< (var-get total-claims) (var-get max-claims)) ERR_FAUCET_EMPTY)
    (asserts! (>= contract-balance (+ claim-amount (var-get min-reserve-balance))) ERR_INSUFFICIENT_BALANCE)
    (asserts! (is-none (map-get? user-claims claimer)) ERR_ALREADY_CLAIMED)
    
    (match (stx-transfer? claim-amount (as-contract tx-sender) claimer)
      success (begin
        (map-set user-claims claimer claim-amount)
        (map-set user-last-claim claimer current-block)
        (map-set claim-history (var-get total-claims) {
          claimer: claimer,
          amount: claim-amount,
          stacks-block-height: current-block
        })
        (var-set total-claims (+ (var-get total-claims) u1))
        (ok claim-amount)
      )
      error ERR_TRANSFER_FAILED
    )
  )
)

(define-public (claim-tokens-with-cooldown)
  (let (
    (claimer tx-sender)
    (current-block stacks-block-height)
    (claim-amount (var-get faucet-amount))
    (contract-balance (stx-get-balance (as-contract tx-sender)))
    (last-claim-block (default-to u0 (map-get? user-last-claim claimer)))
    (blocks-since-last-claim (- current-block last-claim-block))
  )
    (asserts! (var-get faucet-enabled) ERR_FAUCET_DISABLED)
    (asserts! (is-none (map-get? blacklisted-users claimer)) ERR_USER_BLACKLISTED)
    (asserts! (if (var-get whitelist-enabled) (is-some (map-get? whitelist claimer)) true) ERR_NOT_WHITELISTED)
    (asserts! (< (var-get total-claims) (var-get max-claims)) ERR_FAUCET_EMPTY)
    (asserts! (>= contract-balance (+ claim-amount (var-get min-reserve-balance))) ERR_INSUFFICIENT_BALANCE)
    (asserts! (>= blocks-since-last-claim (var-get cooldown-period)) ERR_COOLDOWN_ACTIVE)
    
    (match (stx-transfer? claim-amount (as-contract tx-sender) claimer)
      success (begin
        (map-set user-claims claimer 
          (+ claim-amount (default-to u0 (map-get? user-claims claimer))))
        (map-set user-last-claim claimer current-block)
        (map-set claim-history (var-get total-claims) {
          claimer: claimer,
          amount: claim-amount,
          stacks-block-height: current-block
        })
        (var-set total-claims (+ (var-get total-claims) u1))
        (ok claim-amount)
      )
      error ERR_TRANSFER_FAILED
    )
  )
)

(define-public (claim-custom-amount (amount uint))
  (let (
    (claimer tx-sender)
    (current-block stacks-block-height)
    (contract-balance (stx-get-balance (as-contract tx-sender)))
  )
    (asserts! (var-get faucet-enabled) ERR_FAUCET_DISABLED)
    (asserts! (is-none (map-get? blacklisted-users claimer)) ERR_USER_BLACKLISTED)
    (asserts! (if (var-get whitelist-enabled) (is-some (map-get? whitelist claimer)) true) ERR_NOT_WHITELISTED)
    (asserts! (> amount u0) ERR_INVALID_AMOUNT)
    (asserts! (<= amount (var-get max-claim-amount)) ERR_AMOUNT_TOO_HIGH)
    (asserts! (< (var-get total-claims) (var-get max-claims)) ERR_FAUCET_EMPTY)
    (asserts! (>= contract-balance (+ amount (var-get min-reserve-balance))) ERR_INSUFFICIENT_BALANCE)
    (asserts! (is-none (map-get? user-claims claimer)) ERR_ALREADY_CLAIMED)
    
    (match (stx-transfer? amount (as-contract tx-sender) claimer)
      success (begin
        (map-set user-claims claimer amount)
        (map-set user-last-claim claimer current-block)
        (map-set claim-history (var-get total-claims) {
          claimer: claimer,
          amount: amount,
          stacks-block-height: current-block
        })
        (var-set total-claims (+ (var-get total-claims) u1))
        (ok amount)
      )
      error ERR_TRANSFER_FAILED
    )
  )
)

(define-public (fund-faucet (amount uint))
  (begin
    (asserts! (> amount u0) ERR_INVALID_AMOUNT)
    (stx-transfer? amount tx-sender (as-contract tx-sender))
  )
)

(define-public (set-faucet-amount (new-amount uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_OWNER_ONLY)
    (asserts! (> new-amount u0) ERR_INVALID_AMOUNT)
    (var-set faucet-amount new-amount)
    (ok new-amount)
  )
)

(define-public (set-max-claims (new-max uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_OWNER_ONLY)
    (asserts! (> new-max u0) ERR_INVALID_AMOUNT)
    (var-set max-claims new-max)
    (ok new-max)
  )
)

(define-public (toggle-faucet)
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_OWNER_ONLY)
    (var-set faucet-enabled (not (var-get faucet-enabled)))
    (ok (var-get faucet-enabled))
  )
)

(define-public (set-cooldown-period (blocks uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_OWNER_ONLY)
    (var-set cooldown-period blocks)
    (ok blocks)
  )
)

(define-public (set-max-claim-amount (amount uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_OWNER_ONLY)
    (asserts! (> amount u0) ERR_INVALID_AMOUNT)
    (var-set max-claim-amount amount)
    (ok amount)
  )
)

(define-public (set-min-reserve-balance (amount uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_OWNER_ONLY)
    (var-set min-reserve-balance amount)
    (ok amount)
  )
)

(define-public (emergency-withdraw (amount uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_OWNER_ONLY)
    (asserts! (> amount u0) ERR_INVALID_AMOUNT)
    (as-contract (stx-transfer? amount tx-sender CONTRACT_OWNER))
  )
)

(define-public (add-to-whitelist (user principal))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_OWNER_ONLY)
    (asserts! (is-none (map-get? whitelist user)) ERR_ALREADY_WHITELISTED)
    (map-set whitelist user true)
    (ok true)
  )
)

(define-public (remove-from-whitelist (user principal))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_OWNER_ONLY)
    (map-delete whitelist user)
    (ok true)
  )
)

(define-public (toggle-whitelist)
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_OWNER_ONLY)
    (var-set whitelist-enabled (not (var-get whitelist-enabled)))
    (ok (var-get whitelist-enabled))
  )
)

(define-private (batch-whitelist-add-iter (user principal) (acc (response bool uint)))
  (if (is-err acc)
    acc
    (if (is-some (map-get? whitelist user))
      (ok true)
      (begin
        (map-set whitelist user true)
        (ok true)
      )
    )
  )
)

(define-public (batch-add-to-whitelist (users (list 20 principal)))
  (let (
    (batch-length (len users))
  )
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_OWNER_ONLY)
    (asserts! (> batch-length u0) ERR_EMPTY_BATCH)
    (asserts! (<= batch-length (var-get max-batch-size)) ERR_BATCH_TOO_LARGE)
    (fold batch-whitelist-add-iter users (ok true))
  )
)

(define-private (batch-whitelist-remove-iter (user principal) (acc (response bool uint)))
  (if (is-err acc)
    acc
    (begin
      (map-delete whitelist user)
      (ok true)
    )
  )
)

(define-public (batch-remove-from-whitelist (users (list 20 principal)))
  (let (
    (batch-length (len users))
  )
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_OWNER_ONLY)
    (asserts! (> batch-length u0) ERR_EMPTY_BATCH)
    (asserts! (<= batch-length (var-get max-batch-size)) ERR_BATCH_TOO_LARGE)
    (fold batch-whitelist-remove-iter users (ok true))
  )
)

(define-private (batch-distribute-iter (recipient principal) (acc (response uint uint)))
  (match acc
    success-val
      (let (
        (claim-amount (var-get faucet-amount))
        (contract-balance (stx-get-balance (as-contract tx-sender)))
        (current-block stacks-block-height)
      )
        (if (>= contract-balance claim-amount)
          (match (as-contract (stx-transfer? claim-amount tx-sender recipient))
            transfer-success (begin
              (map-set user-claims recipient 
                (+ claim-amount (default-to u0 (map-get? user-claims recipient))))
              (map-set user-last-claim recipient current-block)
              (map-set claim-history (var-get total-claims) {
                claimer: recipient,
                amount: claim-amount,
                stacks-block-height: current-block
              })
              (var-set total-claims (+ (var-get total-claims) u1))
              (ok (+ success-val claim-amount))
            )
            transfer-error (ok success-val)
          )
          (ok success-val)
        )
      )
    error-val (err error-val)
  )
)

(define-public (batch-distribute (recipients (list 20 principal)))
  (let (
    (batch-length (len recipients))
    (total-needed (* batch-length (var-get faucet-amount)))
    (contract-balance (stx-get-balance (as-contract tx-sender)))
  )
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_OWNER_ONLY)
    (asserts! (var-get faucet-enabled) ERR_FAUCET_DISABLED)
    (asserts! (> batch-length u0) ERR_EMPTY_BATCH)
    (asserts! (<= batch-length (var-get max-batch-size)) ERR_BATCH_TOO_LARGE)
    (asserts! (>= contract-balance (+ total-needed (var-get min-reserve-balance))) ERR_INSUFFICIENT_BALANCE)
    (fold batch-distribute-iter recipients (ok u0))
  )
)

(define-public (set-max-batch-size (size uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_OWNER_ONLY)
    (asserts! (> size u0) ERR_INVALID_AMOUNT)
    (asserts! (<= size u50) ERR_AMOUNT_TOO_HIGH)
    (var-set max-batch-size size)
    (ok size)
  )
)

(define-public (blacklist-user (user principal) (reason (string-ascii 256)))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_OWNER_ONLY)
    (map-set blacklisted-users user {
      blacklisted-at: stacks-block-height,
      reason: reason
    })
    (ok true)
  )
)

(define-public (unblacklist-user (user principal))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_OWNER_ONLY)
    (asserts! (is-some (map-get? blacklisted-users user)) ERR_NOT_BLACKLISTED)
    (map-delete blacklisted-users user)
    (ok true)
  )
)

(define-private (batch-blacklist-iter (user principal) (acc (response bool uint)))
  (if (is-err acc)
    acc
    (begin
      (map-set blacklisted-users user {
        blacklisted-at: stacks-block-height,
        reason: "Batch blacklist"
      })
      (ok true)
    )
  )
)

(define-public (batch-blacklist-users (users (list 20 principal)))
  (let (
    (batch-length (len users))
  )
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_OWNER_ONLY)
    (asserts! (> batch-length u0) ERR_EMPTY_BATCH)
    (asserts! (<= batch-length (var-get max-batch-size)) ERR_BATCH_TOO_LARGE)
    (fold batch-blacklist-iter users (ok true))
  )
)

(define-private (batch-unblacklist-iter (user principal) (acc (response bool uint)))
  (if (is-err acc)
    acc
    (begin
      (map-delete blacklisted-users user)
      (ok true)
    )
  )
)

(define-public (batch-unblacklist-users (users (list 20 principal)))
  (let (
    (batch-length (len users))
  )
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_OWNER_ONLY)
    (asserts! (> batch-length u0) ERR_EMPTY_BATCH)
    (asserts! (<= batch-length (var-get max-batch-size)) ERR_BATCH_TOO_LARGE)
    (fold batch-unblacklist-iter users (ok true))
  )
)

(define-read-only (get-user-claim (user principal))
  (map-get? user-claims user)
)

(define-read-only (has-user-claimed (user principal))
  (is-some (map-get? user-claims user))
)

(define-read-only (get-faucet-balance)
  (stx-get-balance (as-contract tx-sender))
)

(define-read-only (get-faucet-amount)
  (var-get faucet-amount)
)

(define-read-only (get-total-claims)
  (var-get total-claims)
)

(define-read-only (get-max-claims)
  (var-get max-claims)
)

(define-read-only (is-faucet-enabled)
  (var-get faucet-enabled)
)

(define-read-only (get-cooldown-period)
  (var-get cooldown-period)
)

(define-read-only (get-max-claim-amount)
  (var-get max-claim-amount)
)

(define-read-only (get-user-last-claim (user principal))
  (map-get? user-last-claim user)
)

(define-read-only (can-claim-with-cooldown (user principal))
  (let (
    (last-claim-block (default-to u0 (map-get? user-last-claim user)))
    (blocks-since-last-claim (- stacks-block-height last-claim-block))
  )
    (>= blocks-since-last-claim (var-get cooldown-period))
  )
)

(define-read-only (get-claim-history (claim-id uint))
  (map-get? claim-history claim-id)
)

(define-read-only (is-whitelisted (user principal))
  (is-some (map-get? whitelist user))
)

(define-read-only (is-whitelist-enabled)
  (var-get whitelist-enabled)
)

(define-read-only (is-user-blacklisted (user principal))
  (is-some (map-get? blacklisted-users user))
)

(define-read-only (get-blacklist-info (user principal))
  (map-get? blacklisted-users user)
)

(define-read-only (get-max-batch-size)
  (var-get max-batch-size)
)

(define-read-only (get-faucet-stats)
  {
    balance: (get-faucet-balance),
    faucet-amount: (var-get faucet-amount),
    total-claims: (var-get total-claims),
    max-claims: (var-get max-claims),
    enabled: (var-get faucet-enabled),
    cooldown-period: (var-get cooldown-period),
    max-claim-amount: (var-get max-claim-amount),
    whitelist-enabled: (var-get whitelist-enabled),
    max-batch-size: (var-get max-batch-size)
  }
)

(define-read-only (get-min-reserve-balance)
  (var-get min-reserve-balance)
)



(define-map user-claims principal uint)
(define-map user-last-claim principal uint)
(define-map claim-history uint {claimer: principal, amount: uint, stacks-block-height: uint})
(define-map whitelist principal bool)
(define-map blacklisted-users principal {
  blacklisted-at: uint,
  reason: (string-ascii 256)
})

(define-map user-referrer principal principal)
(define-map referrer-stats principal {
  total-referrals: uint,
  total-bonus-earned: uint,
  active-referrals: uint
})
(define-map referral-claims principal uint)
(define-map user-referral-bonus principal uint)

(define-public (claim-tokens-with-referral (referrer principal))
  (let (
    (claimer tx-sender)
  )
    (asserts! (not (is-eq claimer referrer)) ERR_SELF_REFERRAL)
    (asserts! (is-none (map-get? user-referrer claimer)) ERR_ALREADY_REFERRED)
    (ok u0)
  )
)
