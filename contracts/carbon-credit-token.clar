
;; Carbon Credit Token Contract
;; Handles the minting, transfer, and retirement of carbon credits

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-token-owner (err u101))
(define-constant err-invalid-amount (err u102))
(define-constant err-token-retired (err u103))
(define-constant err-invalid-project (err u104))

;; Data variables
(define-data-var token-id-nonce uint u0)
(define-data-var total-supply uint u0)

;; Data maps
(define-map tokens 
    {token-id: uint} 
    {
        owner: principal,
        amount: uint,
        project-id: (string-ascii 36),
        retired: bool,
        retirement-beneficiary: (optional principal),
        created-at: uint,
        retirement-date: (optional uint)
    }
)

(define-map project-details
    {project-id: (string-ascii 36)}
    {
        name: (string-ascii 64),
        location: (string-ascii 64),
        verification-status: bool,
        total-credits: uint,
        issued-credits: uint
    }
)

(define-map balance principal uint)

;; Private functions
(define-private (is-owner)
    (is-eq tx-sender contract-owner)
)

(define-private (get-token-owner (token-id uint))
    (ok (get owner (unwrap! (map-get? tokens {token-id: token-id}) (err "Token not found"))))
)

(define-private (increase-balance (account principal) (amount uint))
    (let ((current-balance (default-to u0 (map-get? balance account))))
        (map-set balance account (+ current-balance amount))
    )
)

(define-private (decrease-balance (account principal) (amount uint))
    (let ((current-balance (default-to u0 (map-get? balance account))))
        (map-set balance account (- current-balance amount))
    )
)

;; Public functions
(define-public (mint-carbon-credits 
        (project-id (string-ascii 36))
        (amount uint)
        (recipient principal)
    )
    (begin
        (asserts! (is-owner) err-owner-only)
        (asserts! (> amount u0) err-invalid-amount)
        
        (let ((project (unwrap! (map-get? project-details {project-id: project-id}) err-invalid-project))
              (new-token-id (+ (var-get token-id-nonce) u1)))
            
            ;; Update project details
            (map-set project-details
                {project-id: project-id}
                (merge project {issued-credits: (+ (get issued-credits project) amount)})
            )
            
            ;; Create new token
            (map-set tokens
                {token-id: new-token-id}
                {
                    owner: recipient,
                    amount: amount,
                    project-id: project-id,
                    retired: false,
                    retirement-beneficiary: none,
created-at: u0,
                    retirement-date: none
                }
            )
            
            ;; Update balances and supply
            (var-set token-id-nonce new-token-id)
            (var-set total-supply (+ (var-get total-supply) amount))
            (increase-balance recipient amount)
            
            (ok new-token-id)
        )
    )
)

(define-public (register-project
        (project-id (string-ascii 36))
        (name (string-ascii 64))
        (location (string-ascii 64))
        (total-credits uint)
    )
    (begin
        (asserts! (is-owner) err-owner-only)
        (asserts! (> total-credits u0) err-invalid-amount)
        
        (map-set project-details
            {project-id: project-id}
            {
                name: name,
                location: location,
                verification-status: false,
                total-credits: total-credits,
                issued-credits: u0
            }
        )
        (ok true)
    )
)

(define-public (verify-project (project-id (string-ascii 36)))
    (begin
        (asserts! (is-owner) err-owner-only)
        (let ((project (unwrap! (map-get? project-details {project-id: project-id}) err-invalid-project)))
            (map-set project-details
                {project-id: project-id}
                (merge project {verification-status: true})
            )
            (ok true)
        )
    )
)

(define-public (transfer
        (token-id uint)
        (amount uint)
        (sender principal)
        (recipient principal)
    )
    (let ((token (unwrap! (map-get? tokens {token-id: token-id}) err-not-token-owner)))
        (asserts! (is-eq tx-sender sender) err-not-token-owner)
        (asserts! (>= (get amount token) amount) err-invalid-amount)
        (asserts! (not (get retired token)) err-token-retired)
        
        ;; Update token ownership
        (map-set tokens
            {token-id: token-id}
            (merge token {owner: recipient})
        )
        
        ;; Update balances
        (decrease-balance sender amount)
        (increase-balance recipient amount)
        
        (ok true)
    )
)

(define-public (retire-credits
        (token-id uint)
        (amount uint)
        (beneficiary (optional principal))
    )
    (let ((token (unwrap! (map-get? tokens {token-id: token-id}) err-not-token-owner)))
        (asserts! (is-eq tx-sender (get owner token)) err-not-token-owner)
        (asserts! (>= (get amount token) amount) err-invalid-amount)
        (asserts! (not (get retired token)) err-token-retired)
        
        ;; Update token status
        (map-set tokens
            {token-id: token-id}
            (merge token {
                retired: true,
                retirement-beneficiary: beneficiary,
retirement-date: (some u0)
            })
        )
        
        ;; Update balance
        (decrease-balance tx-sender amount)
        (var-set total-supply (- (var-get total-supply) amount))
        
        (ok true)
    )
)

;; Read-only functions
(define-read-only (get-token (token-id uint))
    (map-get? tokens {token-id: token-id})
)

(define-read-only (get-project (project-id (string-ascii 36)))
    (map-get? project-details {project-id: project-id})
)

(define-read-only (get-balance (account principal))
    (default-to u0 (map-get? balance account))
)

(define-read-only (get-total-supply)
    (var-get total-supply))

