;; utility-mapper
;; Infrastructure management platform for mapping underground utilities,
;; preventing dig-ins, and coordinating excavation permits

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-UTILITY-NOT-FOUND (err u101))
(define-constant ERR-PERMIT-NOT-FOUND (err u102))
(define-constant ERR-LOCATE-NOT-FOUND (err u103))
(define-constant ERR-INVALID-COORDINATES (err u104))
(define-constant ERR-CONFLICT-DETECTED (err u105))
(define-constant ERR-PERMIT-EXPIRED (err u106))
(define-constant ERR-ALREADY-APPROVED (err u107))
(define-constant ERR-INVALID-STATUS (err u108))
(define-constant ERR-INVALID-DEPTH (err u109))
(define-constant ERR-INVALID-DURATION (err u110))

;; Utility type constants
(define-constant UTILITY-TYPE-WATER "water")
(define-constant UTILITY-TYPE-GAS "gas")
(define-constant UTILITY-TYPE-ELECTRIC "electric")
(define-constant UTILITY-TYPE-TELECOM "telecommunications")
(define-constant UTILITY-TYPE-SEWER "sewer")

;; Status constants
(define-constant STATUS-PENDING "pending")
(define-constant STATUS-APPROVED "approved")
(define-constant STATUS-DENIED "denied")
(define-constant STATUS-COMPLETED "completed")
(define-constant STATUS-IN-PROGRESS "in-progress")

;; Data Variables
(define-data-var utility-id-counter uint u0)
(define-data-var permit-id-counter uint u0)
(define-data-var locate-id-counter uint u0)
(define-data-var conflict-id-counter uint u0)

;; Data Maps

;; Utilities map - stores underground utility information
(define-map utilities
  uint
  {
    location-x: uint,
    location-y: uint,
    depth: uint,
    utility-type: (string-ascii 20),
    operator: principal,
    installation-date: uint,
    installation-block: uint,
    specifications: (string-ascii 200),
    is-active: bool
  }
)

;; Dig permits map - stores excavation permit information
(define-map permits
  uint
  {
    requester: principal,
    area-x-start: uint,
    area-x-end: uint,
    area-y-start: uint,
    area-y-end: uint,
    start-date: uint,
    duration-days: uint,
    expiration-block: uint,
    purpose: (string-ascii 200),
    status: (string-ascii 20),
    approved-by: (optional principal),
    approval-block: (optional uint),
    has-conflicts: bool
  }
)

;; Locate requests map - utility locate coordination
(define-map locate-requests
  uint
  {
    permit-id: uint,
    requester: principal,
    area-x-start: uint,
    area-x-end: uint,
    area-y-start: uint,
    area-y-end: uint,
    is-emergency: bool,
    status: (string-ascii 20),
    requested-block: uint,
    completed-block: (optional uint),
    utilities-found: (list 20 uint)
  }
)

;; Conflicts log - detected conflicts between utilities and permits
(define-map conflicts
  uint
  {
    permit-id: uint,
    utility-id: uint,
    detected-block: uint,
    severity: (string-ascii 20),
    resolution: (string-ascii 200),
    is-resolved: bool
  }
)

;; Authorized operators map
(define-map authorized-operators principal bool)

;; Permit approvers map
(define-map permit-approvers principal bool)

;; Read-only functions

;; Get utility details by ID
(define-read-only (get-utility (utility-id uint))
  (map-get? utilities utility-id)
)

;; Get permit details by ID
(define-read-only (get-permit (permit-id uint))
  (map-get? permits permit-id)
)

;; Get locate request details by ID
(define-read-only (get-locate-request (locate-id uint))
  (map-get? locate-requests locate-id)
)

;; Get conflict details by ID
(define-read-only (get-conflict (conflict-id uint))
  (map-get? conflicts conflict-id)
)

;; Get current counters
(define-read-only (get-utility-counter)
  (var-get utility-id-counter)
)

(define-read-only (get-permit-counter)
  (var-get permit-id-counter)
)

(define-read-only (get-locate-counter)
  (var-get locate-id-counter)
)

(define-read-only (get-conflict-counter)
  (var-get conflict-id-counter)
)

;; Check if operator is authorized
(define-read-only (is-authorized-operator (operator principal))
  (default-to false (map-get? authorized-operators operator))
)

;; Check if principal can approve permits
(define-read-only (is-permit-approver (approver principal))
  (default-to false (map-get? permit-approvers approver))
)

;; Private functions

;; Check if coordinates are valid
(define-private (are-coordinates-valid (x uint) (y uint) (depth uint))
  (and (> x u0) (> y u0) (> depth u0))
)

;; Check if area coordinates are valid
(define-private (is-area-valid (x-start uint) (x-end uint) (y-start uint) (y-end uint))
  (and
    (> x-end x-start)
    (> y-end y-start)
    (> x-start u0)
    (> y-start u0)
  )
)

;; Check if utility is in excavation area
(define-private (is-utility-in-area (utility-x uint) (utility-y uint) (x-start uint) (x-end uint) (y-start uint) (y-end uint))
  (and
    (>= utility-x x-start)
    (<= utility-x x-end)
    (>= utility-y y-start)
    (<= utility-y y-end)
  )
)

;; Public functions

;; Initialize contract owner as authorized operator and approver
(begin
  (map-set authorized-operators CONTRACT-OWNER true)
  (map-set permit-approvers CONTRACT-OWNER true)
)

;; Register new utility
(define-public (register-utility
    (location-x uint)
    (location-y uint)
    (depth uint)
    (utility-type (string-ascii 20))
    (specifications (string-ascii 200))
  )
  (let
    (
      (new-utility-id (+ (var-get utility-id-counter) u1))
      (caller tx-sender)
    )
    ;; Validate caller is authorized operator
    (asserts! (is-authorized-operator caller) ERR-NOT-AUTHORIZED)
    ;; Validate coordinates
    (asserts! (are-coordinates-valid location-x location-y depth) ERR-INVALID-COORDINATES)
    (asserts! (> depth u0) ERR-INVALID-DEPTH)
    
    ;; Store utility information
    (map-set utilities new-utility-id
      {
        location-x: location-x,
        location-y: location-y,
        depth: depth,
        utility-type: utility-type,
        operator: caller,
        installation-date: block-height,
        installation-block: block-height,
        specifications: specifications,
        is-active: true
      }
    )
    
    ;; Increment counter
    (var-set utility-id-counter new-utility-id)
    (ok new-utility-id)
  )
)

;; Submit dig permit request
(define-public (submit-permit-request
    (area-x-start uint)
    (area-x-end uint)
    (area-y-start uint)
    (area-y-end uint)
    (start-date uint)
    (duration-days uint)
    (purpose (string-ascii 200))
  )
  (let
    (
      (new-permit-id (+ (var-get permit-id-counter) u1))
      (caller tx-sender)
      (expiration-block (+ block-height (* duration-days u144)))
    )
    ;; Validate area coordinates
    (asserts! (is-area-valid area-x-start area-x-end area-y-start area-y-end) ERR-INVALID-COORDINATES)
    (asserts! (> duration-days u0) ERR-INVALID-DURATION)
    
    ;; Store permit request
    (map-set permits new-permit-id
      {
        requester: caller,
        area-x-start: area-x-start,
        area-x-end: area-x-end,
        area-y-start: area-y-start,
        area-y-end: area-y-end,
        start-date: start-date,
        duration-days: duration-days,
        expiration-block: expiration-block,
        purpose: purpose,
        status: STATUS-PENDING,
        approved-by: none,
        approval-block: none,
        has-conflicts: false
      }
    )
    
    ;; Increment counter
    (var-set permit-id-counter new-permit-id)
    (ok new-permit-id)
  )
)

;; Approve dig permit
(define-public (approve-permit (permit-id uint))
  (let
    (
      (permit (unwrap! (map-get? permits permit-id) ERR-PERMIT-NOT-FOUND))
      (caller tx-sender)
    )
    ;; Validate caller can approve permits
    (asserts! (is-permit-approver caller) ERR-NOT-AUTHORIZED)
    ;; Check permit is pending
    (asserts! (is-eq (get status permit) STATUS-PENDING) ERR-ALREADY-APPROVED)
    
    ;; Update permit status
    (map-set permits permit-id
      (merge permit {
        status: STATUS-APPROVED,
        approved-by: (some caller),
        approval-block: (some block-height)
      })
    )
    (ok true)
  )
)

;; Deny dig permit
(define-public (deny-permit (permit-id uint))
  (let
    (
      (permit (unwrap! (map-get? permits permit-id) ERR-PERMIT-NOT-FOUND))
      (caller tx-sender)
    )
    ;; Validate caller can approve permits
    (asserts! (is-permit-approver caller) ERR-NOT-AUTHORIZED)
    ;; Check permit is pending
    (asserts! (is-eq (get status permit) STATUS-PENDING) ERR-ALREADY-APPROVED)
    
    ;; Update permit status
    (map-set permits permit-id
      (merge permit {
        status: STATUS-DENIED,
        approved-by: (some caller),
        approval-block: (some block-height)
      })
    )
    (ok true)
  )
)

;; Request utility locate
(define-public (request-locate
    (permit-id uint)
    (area-x-start uint)
    (area-x-end uint)
    (area-y-start uint)
    (area-y-end uint)
    (is-emergency bool)
  )
  (let
    (
      (new-locate-id (+ (var-get locate-id-counter) u1))
      (caller tx-sender)
      (permit (unwrap! (map-get? permits permit-id) ERR-PERMIT-NOT-FOUND))
    )
    ;; Validate area coordinates
    (asserts! (is-area-valid area-x-start area-x-end area-y-start area-y-end) ERR-INVALID-COORDINATES)
    ;; Check permit is approved
    (asserts! (is-eq (get status permit) STATUS-APPROVED) ERR-INVALID-STATUS)
    
    ;; Store locate request
    (map-set locate-requests new-locate-id
      {
        permit-id: permit-id,
        requester: caller,
        area-x-start: area-x-start,
        area-x-end: area-x-end,
        area-y-start: area-y-start,
        area-y-end: area-y-end,
        is-emergency: is-emergency,
        status: STATUS-PENDING,
        requested-block: block-height,
        completed-block: none,
        utilities-found: (list)
      }
    )
    
    ;; Increment counter
    (var-set locate-id-counter new-locate-id)
    (ok new-locate-id)
  )
)

;; Complete locate request
(define-public (complete-locate (locate-id uint) (utilities-found (list 20 uint)))
  (let
    (
      (locate (unwrap! (map-get? locate-requests locate-id) ERR-LOCATE-NOT-FOUND))
      (caller tx-sender)
    )
    ;; Validate caller is authorized operator
    (asserts! (is-authorized-operator caller) ERR-NOT-AUTHORIZED)
    ;; Check locate is pending
    (asserts! (is-eq (get status locate) STATUS-PENDING) ERR-INVALID-STATUS)
    
    ;; Update locate request
    (map-set locate-requests locate-id
      (merge locate {
        status: STATUS-COMPLETED,
        completed-block: (some block-height),
        utilities-found: utilities-found
      })
    )
    (ok true)
  )
)

;; Log conflict
(define-public (log-conflict
    (permit-id uint)
    (utility-id uint)
    (severity (string-ascii 20))
    (resolution (string-ascii 200))
  )
  (let
    (
      (new-conflict-id (+ (var-get conflict-id-counter) u1))
      (caller tx-sender)
      (permit (unwrap! (map-get? permits permit-id) ERR-PERMIT-NOT-FOUND))
      (utility (unwrap! (map-get? utilities utility-id) ERR-UTILITY-NOT-FOUND))
    )
    ;; Validate caller is authorized
    (asserts! (is-permit-approver caller) ERR-NOT-AUTHORIZED)
    
    ;; Store conflict
    (map-set conflicts new-conflict-id
      {
        permit-id: permit-id,
        utility-id: utility-id,
        detected-block: block-height,
        severity: severity,
        resolution: resolution,
        is-resolved: false
      }
    )
    
    ;; Update permit to reflect conflict
    (map-set permits permit-id
      (merge permit {has-conflicts: true})
    )
    
    ;; Increment counter
    (var-set conflict-id-counter new-conflict-id)
    (ok new-conflict-id)
  )
)

;; Resolve conflict
(define-public (resolve-conflict (conflict-id uint))
  (let
    (
      (conflict (unwrap! (map-get? conflicts conflict-id) ERR-CONFLICT-DETECTED))
      (caller tx-sender)
    )
    ;; Validate caller is authorized
    (asserts! (is-permit-approver caller) ERR-NOT-AUTHORIZED)
    
    ;; Update conflict status
    (map-set conflicts conflict-id
      (merge conflict {is-resolved: true})
    )
    (ok true)
  )
)

;; Deactivate utility
(define-public (deactivate-utility (utility-id uint))
  (let
    (
      (utility (unwrap! (map-get? utilities utility-id) ERR-UTILITY-NOT-FOUND))
      (caller tx-sender)
    )
    ;; Validate caller is utility operator or authorized
    (asserts! (or (is-eq caller (get operator utility)) (is-authorized-operator caller)) ERR-NOT-AUTHORIZED)
    
    ;; Deactivate utility
    (map-set utilities utility-id
      (merge utility {is-active: false})
    )
    (ok true)
  )
)

;; Add authorized operator
(define-public (add-authorized-operator (operator principal))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (map-set authorized-operators operator true)
    (ok true)
  )
)

;; Remove authorized operator
(define-public (remove-authorized-operator (operator principal))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (map-set authorized-operators operator false)
    (ok true)
  )
)

;; Add permit approver
(define-public (add-permit-approver (approver principal))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (map-set permit-approvers approver true)
    (ok true)
  )
)

;; Remove permit approver
(define-public (remove-permit-approver (approver principal))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (map-set permit-approvers approver false)
    (ok true)
  )
)

