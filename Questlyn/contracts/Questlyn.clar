;; Questlyn Smart Contract
;; A decentralized mission and achievement tracking system for the Stacks blockchain

;; Constants
(define-constant guild-master tx-sender)
(define-constant err-master-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-invalid-quest (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-quest-exists (err u104))
(define-constant err-invalid-checkpoint (err u105))

;; Data Variables
(define-data-var next-quest-id uint u1)
(define-data-var registry-operational bool true)

;; Data Maps
(define-map quests 
  { quest-id: uint }
  {
    quest-giver: principal,
    title: (string-ascii 64),
    objective: (string-ascii 256),
    posted-at: uint,
    is-available: bool,
    adventurer-count: uint
  }
)

(define-map quest-progress
  { quest-id: uint, checkpoint: uint }
  {
    milestone: (string-ascii 512),
    recorded-height: uint,
    progress-proof: (buff 32)
  }
)

(define-map quest-adventurers
  { quest-id: uint, adventurer: principal }
  { joined-at: uint, is-participating: bool }
)

(define-map giver-quests
  { quest-giver: principal, quest-id: uint }
  { posted-at: uint }
)

;; Private Functions
(define-private (is-guild-master)
  (is-eq tx-sender guild-master)
)

(define-private (is-quest-giver (quest-id uint))
  (match (map-get? quests { quest-id: quest-id })
    quest-info (is-eq tx-sender (get quest-giver quest-info))
    false
  )
)

(define-private (quest-exists (quest-id uint))
  (is-some (map-get? quests { quest-id: quest-id }))
)

(define-private (generate-progress-proof (milestone (string-ascii 512)) (checkpoint uint))
  (sha256 (concat (unwrap-panic (to-consensus-buff? milestone)) 
                  (unwrap-panic (to-consensus-buff? checkpoint))))
)

;; Public Functions

;; Post a new quest
(define-public (post-quest (title (string-ascii 64)) (objective (string-ascii 256)))
  (let (
    (quest-id (var-get next-quest-id))
    (current-height burn-block-height)
  )
    (asserts! (var-get registry-operational) err-unauthorized)
    (asserts! (> (len title) u0) err-invalid-quest)
    
    (map-set quests 
      { quest-id: quest-id }
      {
        quest-giver: tx-sender,
        title: title,
        objective: objective,
        posted-at: current-height,
        is-available: true,
        adventurer-count: u0
      }
    )
    
    (map-set giver-quests
      { quest-giver: tx-sender, quest-id: quest-id }
      { posted-at: current-height }
    )
    
    (var-set next-quest-id (+ quest-id u1))
    (ok quest-id)
  )
)

;; Record quest progress
(define-public (record-progress (quest-id uint) (milestone (string-ascii 512)) (checkpoint uint))
  (let (
    (current-height burn-block-height)
    (progress-proof (generate-progress-proof milestone checkpoint))
  )
    (asserts! (var-get registry-operational) err-unauthorized)
    (asserts! (quest-exists quest-id) err-not-found)
    (asserts! (is-quest-giver quest-id) err-unauthorized)
    (asserts! (> checkpoint u0) err-invalid-checkpoint)
    (asserts! (> (len milestone) u0) err-invalid-quest)
    
    (asserts! (is-some (map-get? quests { quest-id: quest-id })) err-not-found)
    (asserts! (get is-available (unwrap-panic (map-get? quests { quest-id: quest-id }))) err-unauthorized)
    
    (map-set quest-progress
      { quest-id: quest-id, checkpoint: checkpoint }
      {
        milestone: milestone,
        recorded-height: burn-block-height,
        progress-proof: progress-proof
      }
    )
    
    (ok true)
  )
)

;; Join quest as adventurer
(define-public (join-quest (quest-id uint))
  (let (
    (current-height burn-block-height)
  )
    (asserts! (var-get registry-operational) err-unauthorized)
    (asserts! (quest-exists quest-id) err-not-found)
    (asserts! (is-none (map-get? quest-adventurers { quest-id: quest-id, adventurer: tx-sender })) err-quest-exists)
    
    (map-set quest-adventurers
      { quest-id: quest-id, adventurer: tx-sender }
      { joined-at: current-height, is-participating: true }
    )
    
    (let (
      (quest-info (unwrap! (map-get? quests { quest-id: quest-id }) err-not-found))
    )
      (map-set quests
        { quest-id: quest-id }
        (merge quest-info { adventurer-count: (+ (get adventurer-count quest-info) u1) }))
    )
    
    (ok true)
  )
)

;; Abandon quest
(define-public (abandon-quest (quest-id uint))
  (begin
    (asserts! (var-get registry-operational) err-unauthorized)
    (asserts! (quest-exists quest-id) err-not-found)
    (asserts! (is-some (map-get? quest-adventurers { quest-id: quest-id, adventurer: tx-sender })) err-not-found)
    
    (map-delete quest-adventurers { quest-id: quest-id, adventurer: tx-sender })
    
    (let (
      (quest-info (unwrap! (map-get? quests { quest-id: quest-id }) err-not-found))
    )
      (map-set quests
        { quest-id: quest-id }
        (merge quest-info { adventurer-count: (- (get adventurer-count quest-info) u1) }))
    )
    
    (ok true)
  )
)

;; Toggle quest availability (only quest giver)
(define-public (toggle-quest-availability (quest-id uint))
  (let (
    (quest-info (unwrap! (map-get? quests { quest-id: quest-id }) err-not-found))
    (new-availability (not (get is-available quest-info)))
  )
    (asserts! (var-get registry-operational) err-unauthorized)
    (asserts! (quest-exists quest-id) err-not-found)
    (asserts! (is-quest-giver quest-id) err-unauthorized)
    
    (map-set quests
      { quest-id: quest-id }
      (merge quest-info { is-available: new-availability }))
    (ok new-availability)
  )
)

;; Guild master function to toggle registry status
(define-public (toggle-registry-status)
  (begin
    (asserts! (is-guild-master) err-master-only)
    (var-set registry-operational (not (var-get registry-operational)))
    (ok (var-get registry-operational))
  )
)

;; Read-only Functions

;; Get quest information
(define-read-only (get-quest-info (quest-id uint))
  (map-get? quests { quest-id: quest-id })
)

;; Get quest progress at checkpoint
(define-read-only (get-quest-progress (quest-id uint) (checkpoint uint))
  (map-get? quest-progress { quest-id: quest-id, checkpoint: checkpoint })
)

;; Check if user is participating in quest
(define-read-only (is-participating (quest-id uint) (adventurer principal))
  (match (map-get? quest-adventurers { quest-id: quest-id, adventurer: adventurer })
    adv-info (get is-participating adv-info)
    false
  )
)

;; Get adventurer participation info
(define-read-only (get-adventurer-info (quest-id uint) (adventurer principal))
  (map-get? quest-adventurers { quest-id: quest-id, adventurer: adventurer })
)

;; Get current quest ID counter
(define-read-only (get-next-quest-id)
  (var-get next-quest-id)
)

;; Get registry status
(define-read-only (get-registry-status)
  (var-get registry-operational)
)

;; Get guild master
(define-read-only (get-guild-master)
  guild-master
)

;; Check if caller is quest giver
(define-read-only (check-quest-giver (quest-id uint) (caller principal))
  (match (map-get? quests { quest-id: quest-id })
    quest-info (is-eq caller (get quest-giver quest-info))
    false
  )
)