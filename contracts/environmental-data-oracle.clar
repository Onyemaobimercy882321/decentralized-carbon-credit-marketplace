
;; Environmental Data Oracle Contract
;; Validates and stores environmental data from IoT sensors and satellite imagery

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-invalid-data (err u101))
(define-constant err-invalid-project (err u102))
(define-constant err-unauthorized-source (err u103))
(define-constant err-invalid-timestamp (err u104))

;; Data variables
(define-data-var last-update-height uint u0)
(define-data-var verification-threshold uint u80)  ;; 80% confidence threshold

;; Data maps
(define-map authorized-data-sources
    principal
    {
        name: (string-ascii 64),
        source-type: (string-ascii 16),  ;; "IoT" or "Satellite"
        active: bool,
        last-update: uint
    }
)

(define-map project-data
    {
        project-id: (string-ascii 36),
        timestamp: uint
    }
    {
        carbon-captured: uint,
        verification-score: uint,
        data-source: principal,
        sensor-readings: (list 10 uint),
        satellite-confirmation: bool,
        alert-level: (string-ascii 16)
    }
)

(define-map cumulative-project-metrics
    (string-ascii 36)  ;; project-id
    {
        total-carbon-captured: uint,
        average-verification-score: uint,
        last-verified: uint,
        consecutive-validations: uint,
        risk-score: uint
    }
)

;; Private functions
(define-private (is-owner)
    (is-eq tx-sender contract-owner)
)

(define-private (is-authorized-source (source principal))
    (match (map-get? authorized-data-sources source)
        source-data (get active source-data)
        false
    )
)

(define-private (calculate-verification-score 
        (sensor-readings (list 10 uint))
        (satellite-confirmed bool)
    )
    (let (
        (sensor-avg (/ (fold + sensor-readings u0) (len sensor-readings)))
        (satellite-bonus (if satellite-confirmed u20 u0))
    )
        (+ (/ sensor-avg u100) satellite-bonus)  ;; Base score from sensors plus satellite bonus
    )
)

(define-private (update-project-metrics 
        (project-id (string-ascii 36))
        (new-carbon uint)
        (verification-score uint)
    )
    (let (
        (current-metrics (default-to 
            {
                total-carbon-captured: u0,
                average-verification-score: u0,
                last-verified: u0,
                consecutive-validations: u0,
                risk-score: u50
            }
            (map-get? cumulative-project-metrics project-id)))
        
        (new-consecutive-validations (if (>= verification-score (var-get verification-threshold))
            (+ (get consecutive-validations current-metrics) u1)
            u0))
        
        (new-risk-score (- u100 (/ (* verification-score new-consecutive-validations) u100)))
    )
        (map-set cumulative-project-metrics project-id
            {
                total-carbon-captured: (+ (get total-carbon-captured current-metrics) new-carbon),
                average-verification-score: (/ (+ (get average-verification-score current-metrics) verification-score) u2),
last-verified: u0,
                consecutive-validations: new-consecutive-validations,
                risk-score: new-risk-score
            }
        )
        (ok true)
    )
)

;; Public functions
(define-public (register-data-source 
        (source principal)
        (name (string-ascii 64))
        (source-type (string-ascii 16))
    )
    (begin
        (asserts! (is-owner) err-owner-only)
        (asserts! (or (is-eq source-type "IoT") (is-eq source-type "Satellite")) err-invalid-data)
        
        (map-set authorized-data-sources
            source
            {
                name: name,
                source-type: source-type,
                active: true,
last-update: u0,
            }
        )
        (ok true)
    )
)

(define-public (deactivate-data-source (source principal))
    (begin
        (asserts! (is-owner) err-owner-only)
        (let ((source-data (unwrap! (map-get? authorized-data-sources source) err-unauthorized-source)))
            (map-set authorized-data-sources
                source
                (merge source-data {active: false}))
            (ok true)
        )
    )
)

(define-public (submit-environmental-data
        (project-id (string-ascii 36))
        (carbon-captured uint)
        (sensor-readings (list 10 uint))
        (satellite-confirmed bool)
    )
    (begin
        (asserts! (is-authorized-source tx-sender) err-unauthorized-source)
        (asserts! (> carbon-captured u0) err-invalid-data)
        
        (let (
            (verification-score (calculate-verification-score sensor-readings satellite-confirmed))
            (alert-level (if (>= verification-score (var-get verification-threshold))
                "normal"
                "warning"))
            (result-metrics (update-project-metrics project-id carbon-captured verification-score))
        )
            ;; Store the environmental data
            (begin
                (map-set project-data
                    {
                        project-id: project-id,
                        timestamp: u0
                    }
                    {
                        carbon-captured: carbon-captured,
                        verification-score: verification-score,
                        data-source: tx-sender,
                        sensor-readings: sensor-readings,
                        satellite-confirmation: satellite-confirmed,
                        alert-level: alert-level
                    }
                )
                
                ;; Update last update height
                (var-set last-update-height u0)
                
                ;; Return verification score
                (ok verification-score)
            )
        )
    )
)

(define-public (update-verification-threshold (new-threshold uint))
    (begin
        (asserts! (is-owner) err-owner-only)
        (asserts! (<= new-threshold u100) err-invalid-data)
        (var-set verification-threshold new-threshold)
        (ok true)
    )
)

;; Read-only functions
(define-read-only (get-data-source (source principal))
    (map-get? authorized-data-sources source)
)

(define-read-only (get-project-data (project-id (string-ascii 36)) (timestamp uint))
    (map-get? project-data {project-id: project-id, timestamp: timestamp})
)

(define-read-only (get-project-metrics (project-id (string-ascii 36)))
    (map-get? cumulative-project-metrics project-id)
)

(define-read-only (get-verification-threshold)
    (var-get verification-threshold)
)

(define-read-only (get-last-update)
    (var-get last-update-height))

