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