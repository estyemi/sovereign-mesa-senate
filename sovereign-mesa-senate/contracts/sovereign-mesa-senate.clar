;; Sovereign Mesa Senate - Stake-Weighted Republic Governance
;; A revolutionary governance model with dynamic representation and expertise-based delegation

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-invalid-amount (err u103))
(define-constant err-already-exists (err u104))
(define-constant err-insufficient-balance (err u105))
(define-constant err-voting-closed (err u106))
(define-constant err-voting-active (err u107))
(define-constant err-already-voted (err u108))
(define-constant err-invalid-expertise (err u109))

;; Data Variables
(define-data-var total-citizen-supply uint u0)
(define-data-var proposal-nonce uint u0)
(define-data-var mesa-nonce uint u0)

;; Token Balances Maps
;; CITIZEN tokens - basic membership
(define-map citizen-balances principal uint)

;; EXPERTISE tokens - domain-specific voting weight (mesa-id -> principal -> amount)
(define-map expertise-balances {mesa-id: uint, holder: principal} uint)

;; VETO tokens - absolute veto power
(define-map veto-balances principal uint)

;; Mesa (Council) Definitions
(define-map mesas 
  uint 
  {
    name: (string-ascii 50),
    description: (string-ascii 200),
    active: bool,
    total-expertise: uint
  }
)

;; Delegation System
(define-map delegations 
  {delegator: principal, mesa-id: uint}
  {
    delegate: principal,
    delegated-at: uint
  }
)

;; Reputation Scores
(define-map reputation-scores 
  {member: principal, mesa-id: uint}
  {
    score: uint,
    votes-participated: uint,
    successful-votes: uint
  }
)

;; Proposals
(define-map proposals
  uint
  {
    proposer: principal,
    mesa-id: uint,
    title: (string-ascii 100),
    description: (string-ascii 500),
    voting-ends: uint,
    executed: bool,
    vetoed: bool,
    votes-for: uint,
    votes-against: uint,
    total-expertise-voted: uint
  }
)

;; Vote Records
(define-map votes
  {proposal-id: uint, voter: principal}
  {
    vote-weight: uint,
    support: bool,
    voted-at: uint
  }
)

;; Veto Records
(define-map vetoes
  {proposal-id: uint, vetoer: principal}
  bool
)

;; Read-only functions

(define-read-only (get-citizen-balance (account principal))
  (default-to u0 (map-get? citizen-balances account))
)

(define-read-only (get-expertise-balance (mesa-id uint) (account principal))
  (default-to u0 (map-get? expertise-balances {mesa-id: mesa-id, holder: account}))
)

(define-read-only (get-veto-balance (account principal))
  (default-to u0 (map-get? veto-balances account))
)

(define-read-only (get-mesa (mesa-id uint))
  (map-get? mesas mesa-id)
)

(define-read-only (get-delegation (delegator principal) (mesa-id uint))
  (map-get? delegations {delegator: delegator, mesa-id: mesa-id})
)

(define-read-only (get-reputation (member principal) (mesa-id uint))
  (map-get? reputation-scores {member: member, mesa-id: mesa-id})
)

(define-read-only (get-proposal (proposal-id uint))
  (map-get? proposals proposal-id)
)

(define-read-only (get-vote (proposal-id uint) (voter principal))
  (map-get? votes {proposal-id: proposal-id, voter: voter})
)

(define-read-only (has-vetoed (proposal-id uint) (vetoer principal))
  (default-to false (map-get? vetoes {proposal-id: proposal-id, vetoer: vetoer}))
)

(define-read-only (get-total-citizen-supply)
  (ok (var-get total-citizen-supply))
)

(define-read-only (get-voting-power (member principal) (mesa-id uint))
  (let
    (
      (citizen-tokens (get-citizen-balance member))
      (expertise-tokens (get-expertise-balance mesa-id member))
    )
    (ok (+ citizen-tokens expertise-tokens))
  )
)

;; Public functions

;; Mint CITIZEN tokens (membership)
(define-public (mint-citizen-tokens (recipient principal) (amount uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> amount u0) err-invalid-amount)
    (let
      (
        (current-balance (get-citizen-balance recipient))
      )
      (map-set citizen-balances recipient (+ current-balance amount))
      (var-set total-citizen-supply (+ (var-get total-citizen-supply) amount))
      (ok true)
    )
  )
)

;; Mint EXPERTISE tokens for specific mesa
(define-public (mint-expertise-tokens (recipient principal) (mesa-id uint) (amount uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (is-some (get-mesa mesa-id)) err-not-found)
    (let
      (
        (current-balance (get-expertise-balance mesa-id recipient))
        (mesa-data (unwrap! (get-mesa mesa-id) err-not-found))
      )
      (map-set expertise-balances {mesa-id: mesa-id, holder: recipient} (+ current-balance amount))
      (map-set mesas mesa-id (merge mesa-data {total-expertise: (+ (get total-expertise mesa-data) amount)}))
      (ok true)
    )
  )
)

;; Mint VETO tokens
(define-public (mint-veto-tokens (recipient principal) (amount uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> amount u0) err-invalid-amount)
    (let
      (
        (current-balance (get-veto-balance recipient))
      )
      (map-set veto-balances recipient (+ current-balance amount))
      (ok true)
    )
  )
)

;; Create a new Mesa (governance council)
(define-public (create-mesa (name (string-ascii 50)) (description (string-ascii 200)))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (let
      (
        (new-mesa-id (var-get mesa-nonce))
      )
      (map-set mesas new-mesa-id {
        name: name,
        description: description,
        active: true,
        total-expertise: u0
      })
      (var-set mesa-nonce (+ new-mesa-id u1))
      (ok new-mesa-id)
    )
  )
)

;; Delegate voting power to an expert
(define-public (delegate-to (delegate principal) (mesa-id uint))
  (begin
    (asserts! (is-some (get-mesa mesa-id)) err-not-found)
    (asserts! (> (get-citizen-balance tx-sender) u0) err-unauthorized)
    (map-set delegations 
      {delegator: tx-sender, mesa-id: mesa-id}
      {
        delegate: delegate,
        delegated-at: block-height
      }
    )
    (ok true)
  )
)

;; Remove delegation
(define-public (remove-delegation (mesa-id uint))
  (begin
    (asserts! (is-some (get-delegation tx-sender mesa-id)) err-not-found)
    (map-delete delegations {delegator: tx-sender, mesa-id: mesa-id})
    (ok true)
  )
)

;; Create a proposal
(define-public (create-proposal 
    (mesa-id uint) 
    (title (string-ascii 100)) 
    (description (string-ascii 500))
    (voting-duration uint))
  (begin
    (asserts! (is-some (get-mesa mesa-id)) err-not-found)
    (asserts! (> (get-citizen-balance tx-sender) u0) err-unauthorized)
    (let
      (
        (proposal-id (var-get proposal-nonce))
      )
      (map-set proposals proposal-id {
        proposer: tx-sender,
        mesa-id: mesa-id,
        title: title,
        description: description,
        voting-ends: (+ block-height voting-duration),
        executed: false,
        vetoed: false,
        votes-for: u0,
        votes-against: u0,
        total-expertise-voted: u0
      })
      (var-set proposal-nonce (+ proposal-id u1))
      (ok proposal-id)
    )
  )
)

;; Cast a vote on a proposal
(define-public (cast-vote (proposal-id uint) (support bool))
  (let
    (
      (proposal (unwrap! (get-proposal proposal-id) err-not-found))
      (voter-power (unwrap! (get-voting-power tx-sender (get mesa-id proposal)) err-unauthorized))
    )
    (asserts! (> voter-power u0) err-unauthorized)
    (asserts! (< block-height (get voting-ends proposal)) err-voting-closed)
    (asserts! (is-none (get-vote proposal-id tx-sender)) err-already-voted)
    
    ;; Record the vote
    (map-set votes 
      {proposal-id: proposal-id, voter: tx-sender}
      {
        vote-weight: voter-power,
        support: support,
        voted-at: block-height
      }
    )
    
    ;; Update proposal totals
    (map-set proposals proposal-id 
      (merge proposal {
        votes-for: (if support (+ (get votes-for proposal) voter-power) (get votes-for proposal)),
        votes-against: (if support (get votes-against proposal) (+ (get votes-against proposal) voter-power)),
        total-expertise-voted: (+ (get total-expertise-voted proposal) voter-power)
      })
    )
    
    ;; Update reputation
    (update-reputation tx-sender (get mesa-id proposal))
    
    (ok true)
  )
)

;; Exercise VETO power
(define-public (veto-proposal (proposal-id uint))
  (let
    (
      (proposal (unwrap! (get-proposal proposal-id) err-not-found))
      (veto-tokens (get-veto-balance tx-sender))
    )
    (asserts! (> veto-tokens u0) err-unauthorized)
    (asserts! (< block-height (get voting-ends proposal)) err-voting-closed)
    (asserts! (not (has-vetoed proposal-id tx-sender)) err-already-voted)
    
    ;; Record veto
    (map-set vetoes {proposal-id: proposal-id, vetoer: tx-sender} true)
    
    ;; Mark proposal as vetoed
    (map-set proposals proposal-id (merge proposal {vetoed: true}))
    
    (ok true)
  )
)

;; Execute a successful proposal
(define-public (execute-proposal (proposal-id uint))
  (let
    (
      (proposal (unwrap! (get-proposal proposal-id) err-not-found))
    )
    (asserts! (>= block-height (get voting-ends proposal)) err-voting-active)
    (asserts! (not (get executed proposal)) err-already-exists)
    (asserts! (not (get vetoed proposal)) err-unauthorized)
    (asserts! (> (get votes-for proposal) (get votes-against proposal)) err-unauthorized)
    
    ;; Mark as executed
    (map-set proposals proposal-id (merge proposal {executed: true}))
    
    (ok true)
  )
)

;; Private functions

(define-private (update-reputation (member principal) (mesa-id uint))
  (let
    (
      (current-rep (default-to 
        {score: u0, votes-participated: u0, successful-votes: u0}
        (get-reputation member mesa-id)
      ))
    )
    (map-set reputation-scores 
      {member: member, mesa-id: mesa-id}
      {
        score: (+ (get score current-rep) u1),
        votes-participated: (+ (get votes-participated current-rep) u1),
        successful-votes: (get successful-votes current-rep)
      }
    )
    true
  )
)

;; Initialize contract
(begin
  (var-set total-citizen-supply u0)
  (var-set proposal-nonce u0)
  (var-set mesa-nonce u0)
)
