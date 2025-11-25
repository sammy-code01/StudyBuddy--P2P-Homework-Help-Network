;; StudyBuddy - Peer-to-Peer Homework Help with Blockchain Trust Scoring
;; Connect students for homework help with reputation-based trust system

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-invalid-rating (err u103))
(define-constant err-already-rated (err u104))
(define-constant err-not-completed (err u105))

;; Data Variables
(define-data-var request-nonce uint u0)
(define-data-var response-nonce uint u0)
(define-data-var rating-nonce uint u0)

;; Data Maps
(define-map help-requests
    uint
    {
        requester: principal,
        subject: (string-ascii 50),
        topic: (string-ascii 100),
        description: (string-ascii 256),
        timestamp: uint,
        status: (string-ascii 20),
        helper: (optional principal)
    }
)

(define-map help-responses
    uint
    {
        request-id: uint,
        helper: principal,
        response-text: (string-ascii 500),
        timestamp: uint,
        accepted: bool
    }
)

(define-map request-responses
    uint
    (list 20 uint)
)

(define-map user-trust-scores
    principal
    {
        total-helps: uint,
        positive-ratings: uint,
        negative-ratings: uint,
        trust-score: uint
    }
)

(define-map request-ratings
    uint
    {
        request-id: uint,
        rater: principal,
        helper: principal,
        rating: uint,
        comment: (string-ascii 200),
        timestamp: uint
    }
)

(define-map user-rating-given
    { rater: principal, request-id: uint }
    bool
)

(define-map user-requests
    principal
    (list 50 uint)
)

(define-map user-responses
    principal
    (list 100 uint)
)

;; Private Functions

;; Calculate trust score from ratings
(define-private (calculate-trust-score (positive uint) (negative uint) (total uint))
    (if (is-eq total u0)
        u50
        (let
            (
                (net-score (if (>= positive negative) (- positive negative) u0))
            )
            (+ u50 (/ (* net-score u50) total))
        )
    )
)

;; Public Functions

;; Create a help request
;; #[allow(unchecked_data)]
(define-public (create-request (subject (string-ascii 50)) (topic (string-ascii 100)) (description (string-ascii 256)))
    (let
        (
            (request-id (var-get request-nonce))
            (user-request-list (default-to (list) (map-get? user-requests tx-sender)))
        )
        (map-set help-requests request-id {
            requester: tx-sender,
            subject: subject,
            topic: topic,
            description: description,
            timestamp: stacks-block-height,
            status: "open",
            helper: none
        })
        (map-set user-requests tx-sender 
            (unwrap-panic (as-max-len? (append user-request-list request-id) u50)))
        (var-set request-nonce (+ request-id u1))
        (ok request-id)
    )
)

;; Submit a help response
;; #[allow(unchecked_data)]
(define-public (submit-response (request-id uint) (response-text (string-ascii 500)))
    (let
        (
            (request (unwrap! (map-get? help-requests request-id) err-not-found))
            (response-id (var-get response-nonce))
            (response-list (default-to (list) (map-get? request-responses request-id)))
            (user-response-list (default-to (list) (map-get? user-responses tx-sender)))
        )
        (asserts! (is-eq (get status request) "open") err-unauthorized)
        
        (map-set help-responses response-id {
            request-id: request-id,
            helper: tx-sender,
            response-text: response-text,
            timestamp: stacks-block-height,
            accepted: false
        })
        
        (map-set request-responses request-id 
            (unwrap-panic (as-max-len? (append response-list response-id) u20)))
        (map-set user-responses tx-sender 
            (unwrap-panic (as-max-len? (append user-response-list response-id) u100)))
        
        (var-set response-nonce (+ response-id u1))
        (ok response-id)
    )
)