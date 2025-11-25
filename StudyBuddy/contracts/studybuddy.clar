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

;; Accept a help response
;; #[allow(unchecked_data)]
(define-public (accept-response (request-id uint) (response-id uint))
    (let
        (
            (request (unwrap! (map-get? help-requests request-id) err-not-found))
            (response (unwrap! (map-get? help-responses response-id) err-not-found))
        )
        (asserts! (is-eq tx-sender (get requester request)) err-unauthorized)
        (asserts! (is-eq request-id (get request-id response)) err-not-found)
        (asserts! (is-eq (get status request) "open") err-unauthorized)
        
        (map-set help-responses response-id (merge response { accepted: true }))
        (map-set help-requests request-id 
            (merge request { 
                status: "completed",
                helper: (some (get helper response))
            }))
        
        (let
            (
                (helper-stats (default-to 
                    { total-helps: u0, positive-ratings: u0, negative-ratings: u0, trust-score: u50 }
                    (map-get? user-trust-scores (get helper response))))
            )
            (map-set user-trust-scores (get helper response)
                (merge helper-stats { total-helps: (+ (get total-helps helper-stats) u1) }))
        )
        (ok true)
    )
)

;; Rate a helper
;; #[allow(unchecked_data)]
(define-public (rate-helper (request-id uint) (rating uint) (comment (string-ascii 200)))
    (let
        (
            (request (unwrap! (map-get? help-requests request-id) err-not-found))
            (helper (unwrap! (get helper request) err-not-completed))
            (already-rated (default-to false (map-get? user-rating-given { rater: tx-sender, request-id: request-id })))
            (helper-score (default-to 
                { total-helps: u0, positive-ratings: u0, negative-ratings: u0, trust-score: u50 }
                (map-get? user-trust-scores helper)))
            (rating-id (var-get rating-nonce))
        )
        (asserts! (is-eq tx-sender (get requester request)) err-unauthorized)
        (asserts! (is-eq (get status request) "completed") err-not-completed)
        (asserts! (not already-rated) err-already-rated)
        (asserts! (and (>= rating u1) (<= rating u5)) err-invalid-rating)
        
        (map-set request-ratings rating-id {
            request-id: request-id,
            rater: tx-sender,
            helper: helper,
            rating: rating,
            comment: comment,
            timestamp: stacks-block-height
        })
        
        (map-set user-rating-given { rater: tx-sender, request-id: request-id } true)
        
        (let
            (
                (new-positive (if (>= rating u4) 
                    (+ (get positive-ratings helper-score) u1) 
                    (get positive-ratings helper-score)))
                (new-negative (if (<= rating u2) 
                    (+ (get negative-ratings helper-score) u1) 
                    (get negative-ratings helper-score)))
                (new-total (get total-helps helper-score))
                (new-trust-score (calculate-trust-score new-positive new-negative new-total))
            )
            (map-set user-trust-scores helper {
                total-helps: new-total,
                positive-ratings: new-positive,
                negative-ratings: new-negative,
                trust-score: new-trust-score
            })
        )
        
        (var-set rating-nonce (+ rating-id u1))
        (ok rating-id)
    )
)

;; Close a request without accepting any response
;; #[allow(unchecked_data)]
(define-public (close-request (request-id uint))
    (let
        (
            (request (unwrap! (map-get? help-requests request-id) err-not-found))
        )
        (asserts! (is-eq tx-sender (get requester request)) err-unauthorized)
        (asserts! (is-eq (get status request) "open") err-unauthorized)
        
        (ok (map-set help-requests request-id (merge request { status: "closed" })))
    )
)

;; Update request description
;; #[allow(unchecked_data)]
(define-public (update-request-description (request-id uint) (new-description (string-ascii 256)))
    (let
        (
            (request (unwrap! (map-get? help-requests request-id) err-not-found))
        )
        (asserts! (is-eq tx-sender (get requester request)) err-unauthorized)
        (asserts! (is-eq (get status request) "open") err-unauthorized)
        
        (ok (map-set help-requests request-id (merge request { description: new-description })))
    )
)

;; Reopen a closed request
;; #[allow(unchecked_data)]
(define-public (reopen-request (request-id uint))
    (let
        (
            (request (unwrap! (map-get? help-requests request-id) err-not-found))
        )
        (asserts! (is-eq tx-sender (get requester request)) err-unauthorized)
        (asserts! (is-eq (get status request) "closed") err-unauthorized)
        
        (ok (map-set help-requests request-id (merge request { status: "open", helper: none })))
    )
)

;; Read-only Functions

;; Get help request details
(define-read-only (get-request (request-id uint))
    (map-get? help-requests request-id)
)

;; Get help response details
(define-read-only (get-response (response-id uint))
    (map-get? help-responses response-id)
)

;; Get all responses for a request
(define-read-only (get-request-responses (request-id uint))
    (default-to (list) (map-get? request-responses request-id))
)

;; Get user's help requests
(define-read-only (get-user-requests (user principal))
    (default-to (list) (map-get? user-requests user))
)

;; Get user's help responses
(define-read-only (get-user-responses (user principal))
    (default-to (list) (map-get? user-responses user))
)

;; Get user trust score
(define-read-only (get-trust-score (user principal))
    (default-to { total-helps: u0, positive-ratings: u0, negative-ratings: u0, trust-score: u50 }
        (map-get? user-trust-scores user))
)

;; Get rating details
(define-read-only (get-rating (rating-id uint))
    (map-get? request-ratings rating-id)
)

;; Check if user has rated a request
(define-read-only (has-rated (rater principal) (request-id uint))
    (default-to false (map-get? user-rating-given { rater: rater, request-id: request-id }))
)

;; Get total request count
(define-read-only (get-request-count)
    (ok (var-get request-nonce))
)

;; Get total response count
(define-read-only (get-response-count)
    (ok (var-get response-nonce))
)

;; Get total rating count
(define-read-only (get-rating-count)
    (ok (var-get rating-nonce))
)

;; Get user statistics summary
(define-read-only (get-user-stats (user principal))
    (let
        (
            (trust-data (default-to 
                { total-helps: u0, positive-ratings: u0, negative-ratings: u0, trust-score: u50 }
                (map-get? user-trust-scores user)))
            (request-count (len (default-to (list) (map-get? user-requests user))))
            (response-count (len (default-to (list) (map-get? user-responses user))))
        )
        (ok {
            total-helps: (get total-helps trust-data),
            positive-ratings: (get positive-ratings trust-data),
            negative-ratings: (get negative-ratings trust-data),
            trust-score: (get trust-score trust-data),
            total-requests: request-count,
            total-responses: response-count
        })
    )
)

;; Check if a request is open
(define-read-only (is-request-open (request-id uint))
    (match (map-get? help-requests request-id)
        request (ok (is-eq (get status request) "open"))
        (ok false)
    )
)

;; Get helper reputation level based on trust score
(define-read-only (get-reputation-level (user principal))
    (let
        (
            (trust-data (default-to 
                { total-helps: u0, positive-ratings: u0, negative-ratings: u0, trust-score: u50 }
                (map-get? user-trust-scores user)))
            (score (get trust-score trust-data))
        )
        (ok
            (if (>= score u90)
                "Expert"
                (if (>= score u75)
                    "Advanced"
                    (if (>= score u60)
                        "Intermediate"
                        (if (>= score u40)
                            "Beginner"
                            "Novice"
                        )
                    )
                )
            )
        )
    )
)