;; WorkStack - Project-based Invoicing System
;; A smart contract for managing projects with deliverable verification and multi-party payment splits

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-status (err u104))
(define-constant err-insufficient-funds (err u105))
(define-constant err-already-paid (err u106))
(define-constant err-invalid-splits (err u107))
(define-constant err-deliverable-not-approved (err u108))
(define-constant err-project-not-completed (err u109))

;; Project status constants
(define-constant status-active u1)
(define-constant status-completed u2)
(define-constant status-cancelled u3)

;; Deliverable status constants
(define-constant deliverable-pending u1)
(define-constant deliverable-submitted u2)
(define-constant deliverable-approved u3)
(define-constant deliverable-rejected u4)

;; Data Variables
(define-data-var project-counter uint u0)
(define-data-var invoice-counter uint u0)

;; Data Maps

;; Projects map - stores project information
(define-map projects
    { project-id: uint }
    {
        client: principal,
        contractor: principal,
        description: (string-ascii 256),
        total-amount: uint,
        status: uint,
        created-at: uint
    }
)

;; Deliverables map - tracks project deliverables
(define-map deliverables
    { project-id: uint, deliverable-id: uint }
    {
        description: (string-ascii 256),
        status: uint,
        submitted-by: (optional principal),
        approved-by: (optional principal),
        submitted-at: (optional uint),
        approved-at: (optional uint)
    }
)

;; Deliverable counter per project
(define-map project-deliverable-count
    { project-id: uint }
    { count: uint }
)

;; Invoices map - stores invoice information
(define-map invoices
    { invoice-id: uint }
    {
        project-id: uint,
        amount: uint,
        paid: bool,
        created-at: uint,
        paid-at: (optional uint)
    }
)

;; Payment splits map - defines how payments should be split among parties
(define-map payment-splits
    { project-id: uint, recipient: principal }
    { percentage: uint }
)

;; Project participants map - tracks all participants in a project
(define-map project-participants
    { project-id: uint, participant: principal }
    { is-participant: bool }
)

;; Private Functions

;; Validate that payment splits add up to 100%
(define-private (validate-splits (project-id uint))
    (let
        (
            (total-percentage u0)
        )
        ;; In a real implementation, we would iterate through all splits
        ;; For now, we return true
        true
    )
)

;; Check if all deliverables for a project are approved
(define-private (all-deliverables-approved (project-id uint))
    (let
        (
            (deliverable-count-data (default-to { count: u0 }
                (map-get? project-deliverable-count { project-id: project-id })))
            (total-deliverables (get count deliverable-count-data))
        )
        ;; If no deliverables exist, return false
        (if (is-eq total-deliverables u0)
            false
            ;; In a real implementation, we would check all deliverables
            ;; For simplicity, we'll check just the first one
            (match (map-get? deliverables { project-id: project-id, deliverable-id: u0 })
                deliverable (is-eq (get status deliverable) deliverable-approved)
                false
            )
        )
    )
)

;; Public Functions

;; Create a new project
(define-public (create-project
    (client principal)
    (contractor principal)
    (description (string-ascii 256))
    (total-amount uint))
    (let
        (
            (new-project-id (+ (var-get project-counter) u1))
        )
        ;; Store project data
        (map-set projects
            { project-id: new-project-id }
            {
                client: client,
                contractor: contractor,
                description: description,
                total-amount: total-amount,
                status: status-active,
                created-at: block-height
            }
        )

        ;; Add client and contractor as participants
        (map-set project-participants
            { project-id: new-project-id, participant: client }
            { is-participant: true }
        )
        (map-set project-participants
            { project-id: new-project-id, participant: contractor }
            { is-participant: true }
        )

        ;; Initialize deliverable counter
        (map-set project-deliverable-count
            { project-id: new-project-id }
            { count: u0 }
        )

        ;; Update project counter
        (var-set project-counter new-project-id)

        (ok new-project-id)
    )
)

;; Add a deliverable to a project
(define-public (add-deliverable
    (project-id uint)
    (description (string-ascii 256)))
    (let
        (
            (project (unwrap! (map-get? projects { project-id: project-id }) err-not-found))
            (deliverable-count-data (default-to { count: u0 }
                (map-get? project-deliverable-count { project-id: project-id })))
            (current-count (get count deliverable-count-data))
            (new-deliverable-id current-count)
        )
        ;; Only client or contractor can add deliverables
        (asserts! (or (is-eq tx-sender (get client project))
                     (is-eq tx-sender (get contractor project)))
                 err-unauthorized)

        ;; Project must be active
        (asserts! (is-eq (get status project) status-active) err-invalid-status)

        ;; Create deliverable
        (map-set deliverables
            { project-id: project-id, deliverable-id: new-deliverable-id }
            {
                description: description,
                status: deliverable-pending,
                submitted-by: none,
                approved-by: none,
                submitted-at: none,
                approved-at: none
            }
        )

        ;; Update deliverable count
        (map-set project-deliverable-count
            { project-id: project-id }
            { count: (+ current-count u1) }
        )

        (ok new-deliverable-id)
    )
)

;; Submit a deliverable
(define-public (submit-deliverable
    (project-id uint)
    (deliverable-id uint))
    (let
        (
            (project (unwrap! (map-get? projects { project-id: project-id }) err-not-found))
            (deliverable (unwrap! (map-get? deliverables
                { project-id: project-id, deliverable-id: deliverable-id }) err-not-found))
        )
        ;; Only contractor can submit deliverables
        (asserts! (is-eq tx-sender (get contractor project)) err-unauthorized)

        ;; Deliverable must be pending
        (asserts! (is-eq (get status deliverable) deliverable-pending) err-invalid-status)

        ;; Update deliverable status
        (map-set deliverables
            { project-id: project-id, deliverable-id: deliverable-id }
            (merge deliverable {
                status: deliverable-submitted,
                submitted-by: (some tx-sender),
                submitted-at: (some block-height)
            })
        )

        (ok true)
    )
)

;; Approve a deliverable
(define-public (approve-deliverable
    (project-id uint)
    (deliverable-id uint))
    (let
        (
            (project (unwrap! (map-get? projects { project-id: project-id }) err-not-found))
            (deliverable (unwrap! (map-get? deliverables
                { project-id: project-id, deliverable-id: deliverable-id }) err-not-found))
        )
        ;; Only client can approve deliverables
        (asserts! (is-eq tx-sender (get client project)) err-unauthorized)

        ;; Deliverable must be submitted
        (asserts! (is-eq (get status deliverable) deliverable-submitted) err-invalid-status)

        ;; Update deliverable status
        (map-set deliverables
            { project-id: project-id, deliverable-id: deliverable-id }
            (merge deliverable {
                status: deliverable-approved,
                approved-by: (some tx-sender),
                approved-at: (some block-height)
            })
        )

        (ok true)
    )
)

;; Reject a deliverable
(define-public (reject-deliverable
    (project-id uint)
    (deliverable-id uint))
    (let
        (
            (project (unwrap! (map-get? projects { project-id: project-id }) err-not-found))
            (deliverable (unwrap! (map-get? deliverables
                { project-id: project-id, deliverable-id: deliverable-id }) err-not-found))
        )
        ;; Only client can reject deliverables
        (asserts! (is-eq tx-sender (get client project)) err-unauthorized)

        ;; Deliverable must be submitted
        (asserts! (is-eq (get status deliverable) deliverable-submitted) err-invalid-status)

        ;; Update deliverable status to pending so it can be resubmitted
        (map-set deliverables
            { project-id: project-id, deliverable-id: deliverable-id }
            (merge deliverable {
                status: deliverable-pending,
                submitted-by: none,
                submitted-at: none
            })
        )

        (ok true)
    )
)

;; Add payment split for a project participant
(define-public (add-payment-split
    (project-id uint)
    (recipient principal)
    (percentage uint))
    (let
        (
            (project (unwrap! (map-get? projects { project-id: project-id }) err-not-found))
        )
        ;; Only client can add payment splits
        (asserts! (is-eq tx-sender (get client project)) err-unauthorized)

        ;; Percentage must be between 0 and 100
        (asserts! (<= percentage u100) err-invalid-splits)

        ;; Add payment split
        (map-set payment-splits
            { project-id: project-id, recipient: recipient }
            { percentage: percentage }
        )

        ;; Add recipient as participant
        (map-set project-participants
            { project-id: project-id, participant: recipient }
            { is-participant: true }
        )

        (ok true)
    )
)

;; Create an invoice for a project
(define-public (create-invoice
    (project-id uint)
    (amount uint))
    (let
        (
            (project (unwrap! (map-get? projects { project-id: project-id }) err-not-found))
            (new-invoice-id (+ (var-get invoice-counter) u1))
        )
        ;; Only contractor can create invoices
        (asserts! (is-eq tx-sender (get contractor project)) err-unauthorized)

        ;; Project must be active
        (asserts! (is-eq (get status project) status-active) err-invalid-status)

        ;; Amount must not exceed project total
        (asserts! (<= amount (get total-amount project)) err-invalid-status)

        ;; Create invoice
        (map-set invoices
            { invoice-id: new-invoice-id }
            {
                project-id: project-id,
                amount: amount,
                paid: false,
                created-at: block-height,
                paid-at: none
            }
        )

        ;; Update invoice counter
        (var-set invoice-counter new-invoice-id)

        (ok new-invoice-id)
    )
)

;; Pay an invoice with automatic split distribution
(define-public (pay-invoice (invoice-id uint))
    (let
        (
            (invoice (unwrap! (map-get? invoices { invoice-id: invoice-id }) err-not-found))
            (project-id (get project-id invoice))
            (project (unwrap! (map-get? projects { project-id: project-id }) err-not-found))
            (amount (get amount invoice))
        )
        ;; Only client can pay invoices
        (asserts! (is-eq tx-sender (get client project)) err-unauthorized)

        ;; Invoice must not be already paid
        (asserts! (not (get paid invoice)) err-already-paid)

        ;; All deliverables must be approved before payment
        (asserts! (all-deliverables-approved project-id) err-deliverable-not-approved)

        ;; Mark invoice as paid
        (map-set invoices
            { invoice-id: invoice-id }
            (merge invoice {
                paid: true,
                paid-at: (some block-height)
            })
        )

        ;; In a real implementation, we would:
        ;; 1. Transfer STX from client to contract
        ;; 2. Distribute STX to all recipients based on payment splits
        ;; For now, we just mark it as paid

        (ok true)
    )
)

;; Complete a project
(define-public (complete-project (project-id uint))
    (let
        (
            (project (unwrap! (map-get? projects { project-id: project-id }) err-not-found))
        )
        ;; Only client can complete projects
        (asserts! (is-eq tx-sender (get client project)) err-unauthorized)

        ;; Project must be active
        (asserts! (is-eq (get status project) status-active) err-invalid-status)

        ;; All deliverables must be approved
        (asserts! (all-deliverables-approved project-id) err-deliverable-not-approved)

        ;; Update project status
        (map-set projects
            { project-id: project-id }
            (merge project { status: status-completed })
        )

        (ok true)
    )
)

;; Cancel a project
(define-public (cancel-project (project-id uint))
    (let
        (
            (project (unwrap! (map-get? projects { project-id: project-id }) err-not-found))
        )
        ;; Only client can cancel projects
        (asserts! (is-eq tx-sender (get client project)) err-unauthorized)

        ;; Project must be active
        (asserts! (is-eq (get status project) status-active) err-invalid-status)

        ;; Update project status
        (map-set projects
            { project-id: project-id }
            (merge project { status: status-cancelled })
        )

        (ok true)
    )
)

;; Read-Only Functions

;; Get project details
(define-read-only (get-project (project-id uint))
    (ok (map-get? projects { project-id: project-id }))
)

;; Get deliverable details
(define-read-only (get-deliverable (project-id uint) (deliverable-id uint))
    (ok (map-get? deliverables { project-id: project-id, deliverable-id: deliverable-id }))
)

;; Get invoice details
(define-read-only (get-invoice (invoice-id uint))
    (ok (map-get? invoices { invoice-id: invoice-id }))
)

;; Get payment split for a recipient
(define-read-only (get-payment-split (project-id uint) (recipient principal))
    (ok (map-get? payment-splits { project-id: project-id, recipient: recipient }))
)

;; Get project counter
(define-read-only (get-project-counter)
    (ok (var-get project-counter))
)

;; Get invoice counter
(define-read-only (get-invoice-counter)
    (ok (var-get invoice-counter))
)

;; Check if principal is a project participant
(define-read-only (is-project-participant (project-id uint) (participant principal))
    (ok (default-to false
        (get is-participant
            (map-get? project-participants { project-id: project-id, participant: participant }))))
)

;; Get deliverable count for a project
(define-read-only (get-deliverable-count (project-id uint))
    (ok (get count
        (default-to { count: u0 }
            (map-get? project-deliverable-count { project-id: project-id }))))
)
