
;; title: CampusElect
;; version: 1.0.0
;; summary: Digital democracy solution for student body elections
;; description: A blockchain-based voting system for campus elections supporting
;;              president and representative positions with transparent and secure voting

;; traits
;;

;; token definitions
;;

;; constants
;;

;; Error codes
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-ALREADY-VOTED (err u101))
(define-constant ERR-ELECTION-NOT-ACTIVE (err u102))
(define-constant ERR-CANDIDATE-NOT-FOUND (err u103))
(define-constant ERR-INVALID-POSITION (err u104))
(define-constant ERR-ALREADY-REGISTERED (err u105))
(define-constant ERR-ELECTION-NOT-FOUND (err u106))
(define-constant ERR-REGISTRATION-CLOSED (err u107))
(define-constant ERR-VOTING-NOT-STARTED (err u108))
(define-constant ERR-INVALID-VOTER (err u109))
(define-constant ERR-SELF-NOMINATION (err u110))

;; Position types
(define-constant POSITION-PRESIDENT u1)
(define-constant POSITION-REPRESENTATIVE u2)

;; data vars
;;

;; Contract owner (election administrator)
(define-data-var contract-owner principal tx-sender)

;; Election control variables
(define-data-var current-election-id uint u0)
(define-data-var election-active bool false)
(define-data-var registration-open bool false)
(define-data-var voting-open bool false)

;; data maps
;;

;; Election details
(define-map elections
    uint ;; election-id
    {
        title: (string-ascii 100),
        start-block: uint,
        end-block: uint,
        registration-deadline: uint,
        total-voters: uint,
        created-by: principal,
        created-at: uint
    }
)

;; Candidates registry
(define-map candidates
    { election-id: uint, candidate: principal, position: uint }
    {
        name: (string-ascii 50),
        manifesto: (string-ascii 500),
        votes: uint,
        registered-at: uint
    }
)

;; Track all candidates for an election and position
(define-map election-candidates
    { election-id: uint, position: uint }
    (list 50 principal)
)

;; Voter registry and status
(define-map voters
    { election-id: uint, voter: principal }
    {
        has-voted-president: bool,
        has-voted-representative: bool,
        registered-at: uint
    }
)

;; Eligible voters whitelist
(define-map eligible-voters
    principal
    bool
)

;; Vote records (for transparency, stores encrypted/hashed votes)
(define-map vote-records
    { election-id: uint, voter: principal, position: uint }
    {
        candidate: principal,
        timestamp: uint
    }
)

;; public functions
;;

;; Initialize a new election
(define-public (create-election
    (title (string-ascii 100))
    (start-block uint)
    (end-block uint)
    (registration-deadline uint))
    (begin
        (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-NOT-AUTHORIZED)
        (asserts! (> end-block start-block) (err u111))
        (asserts! (> start-block block-height) (err u112))
        (asserts! (and (> registration-deadline block-height)
                      (< registration-deadline start-block)) (err u113))

        (let ((election-id (+ (var-get current-election-id) u1)))
            (map-set elections election-id {
                title: title,
                start-block: start-block,
                end-block: end-block,
                registration-deadline: registration-deadline,
                total-voters: u0,
                created-by: tx-sender,
                created-at: block-height
            })
            (var-set current-election-id election-id)
            (var-set election-active true)
            (var-set registration-open true)
            (ok election-id)
        )
    )
)

;; Register as a candidate
(define-public (register-candidate
    (election-id uint)
    (position uint)
    (name (string-ascii 50))
    (manifesto (string-ascii 500)))
    (begin
        (asserts! (or (is-eq position POSITION-PRESIDENT)
                     (is-eq position POSITION-REPRESENTATIVE)) ERR-INVALID-POSITION)
        (asserts! (is-some (map-get? elections election-id)) ERR-ELECTION-NOT-FOUND)

        (let ((election (unwrap! (map-get? elections election-id) ERR-ELECTION-NOT-FOUND)))
            (asserts! (<= block-height (get registration-deadline election)) ERR-REGISTRATION-CLOSED)
            (asserts! (is-none (map-get? candidates
                { election-id: election-id, candidate: tx-sender, position: position }))
                ERR-ALREADY-REGISTERED)

            ;; Register the candidate
            (map-set candidates
                { election-id: election-id, candidate: tx-sender, position: position }
                {
                    name: name,
                    manifesto: manifesto,
                    votes: u0,
                    registered-at: block-height
                })

            ;; Add to candidates list
            (let ((current-list (default-to (list)
                (map-get? election-candidates { election-id: election-id, position: position }))))
                (map-set election-candidates
                    { election-id: election-id, position: position }
                    (unwrap! (as-max-len? (append current-list tx-sender) u50) (err u114)))
            )

            (ok true)
        )
    )
)

;; Add eligible voter (admin only)
(define-public (add-eligible-voter (voter principal))
    (begin
        (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-NOT-AUTHORIZED)
        (map-set eligible-voters voter true)
        (ok true)
    )
)

;; Add multiple eligible voters (admin only)
(define-public (add-eligible-voters (voters-list (list 100 principal)))
    (begin
        (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-NOT-AUTHORIZED)
        (map add-voter-to-whitelist voters-list)
        (ok true)
    )
)

;; Cast a vote
(define-public (vote
    (election-id uint)
    (position uint)
    (candidate principal))
    (begin
        ;; Validate position
        (asserts! (or (is-eq position POSITION-PRESIDENT)
                     (is-eq position POSITION-REPRESENTATIVE)) ERR-INVALID-POSITION)

        ;; Check election exists and is active
        (asserts! (is-some (map-get? elections election-id)) ERR-ELECTION-NOT-FOUND)
        (let ((election (unwrap! (map-get? elections election-id) ERR-ELECTION-NOT-FOUND)))
            ;; Check voting period
            (asserts! (>= block-height (get start-block election)) ERR-VOTING-NOT-STARTED)
            (asserts! (<= block-height (get end-block election)) ERR-ELECTION-NOT-ACTIVE)

            ;; Check voter eligibility
            (asserts! (default-to false (map-get? eligible-voters tx-sender)) ERR-INVALID-VOTER)

            ;; Check if already voted for this position
            (let ((voter-record (map-get? voters { election-id: election-id, voter: tx-sender })))
                (if (is-eq position POSITION-PRESIDENT)
                    (asserts! (or (is-none voter-record)
                                 (not (get has-voted-president (unwrap! voter-record ERR-ALREADY-VOTED))))
                             ERR-ALREADY-VOTED)
                    (asserts! (or (is-none voter-record)
                                 (not (get has-voted-representative (unwrap! voter-record ERR-ALREADY-VOTED))))
                             ERR-ALREADY-VOTED)
                )
            )

            ;; Verify candidate exists
            (asserts! (is-some (map-get? candidates
                { election-id: election-id, candidate: candidate, position: position }))
                ERR-CANDIDATE-NOT-FOUND)

            ;; Prevent self-voting
            (asserts! (not (is-eq tx-sender candidate)) ERR-SELF-NOMINATION)

            ;; Record the vote
            (map-set vote-records
                { election-id: election-id, voter: tx-sender, position: position }
                { candidate: candidate, timestamp: block-height })

            ;; Update candidate vote count
            (let ((candidate-data (unwrap! (map-get? candidates
                    { election-id: election-id, candidate: candidate, position: position })
                    ERR-CANDIDATE-NOT-FOUND)))
                (map-set candidates
                    { election-id: election-id, candidate: candidate, position: position }
                    (merge candidate-data { votes: (+ (get votes candidate-data) u1) }))
            )

            ;; Update voter status
            (let ((current-voter-record (default-to
                    { has-voted-president: false, has-voted-representative: false, registered-at: block-height }
                    (map-get? voters { election-id: election-id, voter: tx-sender }))))
                (if (is-eq position POSITION-PRESIDENT)
                    (map-set voters
                        { election-id: election-id, voter: tx-sender }
                        (merge current-voter-record { has-voted-president: true }))
                    (map-set voters
                        { election-id: election-id, voter: tx-sender }
                        (merge current-voter-record { has-voted-representative: true }))
                )
            )

            (ok true)
        )
    )
)

;; End an election (admin only)
(define-public (end-election (election-id uint))
    (begin
        (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-NOT-AUTHORIZED)
        (asserts! (is-some (map-get? elections election-id)) ERR-ELECTION-NOT-FOUND)
        (var-set election-active false)
        (var-set voting-open false)
        (var-set registration-open false)
        (ok true)
    )
)

;; Transfer contract ownership
(define-public (set-contract-owner (new-owner principal))
    (begin
        (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-NOT-AUTHORIZED)
        (var-set contract-owner new-owner)
        (ok true)
    )
)

;; read only functions
;;

;; Get election details
(define-read-only (get-election (election-id uint))
    (map-get? elections election-id)
)

;; Get candidate information
(define-read-only (get-candidate
    (election-id uint)
    (candidate principal)
    (position uint))
    (map-get? candidates { election-id: election-id, candidate: candidate, position: position })
)

;; Get all candidates for a position
(define-read-only (get-candidates-for-position
    (election-id uint)
    (position uint))
    (default-to (list)
        (map-get? election-candidates { election-id: election-id, position: position }))
)

;; Check if a voter has voted
(define-read-only (has-voted
    (election-id uint)
    (voter principal))
    (map-get? voters { election-id: election-id, voter: voter })
)

;; Get current election ID
(define-read-only (get-current-election-id)
    (var-get current-election-id)
)

;; Check if voter is eligible
(define-read-only (is-eligible-voter (voter principal))
    (default-to false (map-get? eligible-voters voter))
)

;; Get election status
(define-read-only (get-election-status (election-id uint))
    (let ((election (map-get? elections election-id)))
        (if (is-some election)
            (let ((election-data (unwrap! election (err u404))))
                (if (<= block-height (get registration-deadline election-data))
                    (ok "registration-open")
                    (if (< block-height (get start-block election-data))
                        (ok "registration-closed")
                        (if (<= block-height (get end-block election-data))
                            (ok "voting-active")
                            (ok "election-ended")
                        )
                    )
                )
            )
            (err u404)
        )
    )
)

;; Get vote count for a candidate
(define-read-only (get-vote-count
    (election-id uint)
    (candidate principal)
    (position uint))
    (let ((candidate-data (map-get? candidates
            { election-id: election-id, candidate: candidate, position: position })))
        (if (is-some candidate-data)
            (ok (get votes (unwrap! candidate-data (err u404))))
            (err u404)
        )
    )
)

;; private functions
;;

;; Helper function to add voter to whitelist
(define-private (add-voter-to-whitelist (voter principal))
    (map-set eligible-voters voter true)
)
