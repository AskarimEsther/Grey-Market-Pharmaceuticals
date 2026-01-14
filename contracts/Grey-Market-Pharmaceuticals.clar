(define-constant CONTRACT_OWNER tx-sender)

(define-constant ERR_NOT_AUTHORIZED (err u401))
(define-constant ERR_NOT_FOUND (err u404))
(define-constant ERR_ALREADY_EXISTS (err u409))
(define-constant ERR_INVALID_PARAMS (err u400))
(define-constant ERR_PRESCRIPTION_EXPIRED (err u410))
(define-constant ERR_ALREADY_DISPENSED (err u411))
(define-constant ERR_INVALID_BATCH (err u412))
(define-constant ERR_BATCH_RECALLED (err u413))

(define-data-var next-prescription-id uint u1)
(define-data-var next-batch-id uint u1)
(define-data-var next-recall-id uint u1)

(define-map registered-doctors principal bool)
(define-map registered-manufacturers principal bool)
(define-map registered-pharmacies principal bool)

(define-map prescriptions
  uint
  {
    doctor: principal,
    patient: principal,
    medication: (string-ascii 100),
    dosage: (string-ascii 50),
    quantity: uint,
    issued-at: uint,
    expires-at: uint,
    dispensed: bool,
    pharmacy: (optional principal)
  }
)

(define-map medicine-batches
  uint
  {
    manufacturer: principal,
    medication: (string-ascii 100),
    batch-number: (string-ascii 50),
    manufacturing-date: uint,
    expiry-date: uint,
    quantity: uint,
    distributed-quantity: uint,
    active: bool
  }
)

(define-map supply-chain-events
  { batch-id: uint, event-id: uint }
  {
    event-type: (string-ascii 20),
    actor: principal,
    location: (string-ascii 100),
    timestamp: uint,
    verified: bool
  }
)

(define-map batch-event-counters uint uint)

(define-map medicine-recalls
  uint
  {
    batch-id: uint,
    manufacturer: principal,
    reason: (string-ascii 200),
    severity: (string-ascii 20),
    recalled-at: uint,
    affected-quantity: uint,
    active: bool
  }
)

(define-map batch-recall-status uint uint)
(define-map patient-prescription-counts principal uint)
(define-map patient-prescriptions {patient: principal, index: uint} uint)

(define-public (register-doctor (doctor principal))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_NOT_AUTHORIZED)
    (ok (map-set registered-doctors doctor true))
  )
)

(define-public (register-manufacturer (manufacturer principal))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_NOT_AUTHORIZED)
    (ok (map-set registered-manufacturers manufacturer true))
  )
)

(define-public (register-pharmacy (pharmacy principal))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_NOT_AUTHORIZED)
    (ok (map-set registered-pharmacies pharmacy true))
  )
)

(define-public (issue-prescription 
  (patient principal)
  (medication (string-ascii 100))
  (dosage (string-ascii 50))
  (quantity uint)
  (validity-days uint)
)
  (let 
    (
      (prescription-id (var-get next-prescription-id))
      (current-time stacks-block-height)
      (expiry-time (+ current-time (* validity-days u86400)))
    )
    (asserts! (default-to false (map-get? registered-doctors tx-sender)) ERR_NOT_AUTHORIZED)
    (asserts! (> quantity u0) ERR_INVALID_PARAMS)
    (asserts! (> validity-days u0) ERR_INVALID_PARAMS)
    
    (map-set prescriptions prescription-id {
      doctor: tx-sender,
      patient: patient,
      medication: medication,
      dosage: dosage,
      quantity: quantity,
      issued-at: current-time,
      expires-at: expiry-time,
      dispensed: false,
      pharmacy: none
    })

    (let ((current-count (default-to u0 (map-get? patient-prescription-counts patient))))
      (map-set patient-prescriptions {patient: patient, index: current-count} prescription-id)
      (map-set patient-prescription-counts patient (+ current-count u1))
    )

    (var-set next-prescription-id (+ prescription-id u1))
    (ok prescription-id)
  )
)

(define-public (create-medicine-batch
  (medication (string-ascii 100))
  (batch-number (string-ascii 50))
  (manufacturing-date uint)
  (expiry-date uint)
  (quantity uint)
)
  (let 
    (
      (batch-id (var-get next-batch-id))
    )
    (asserts! (default-to false (map-get? registered-manufacturers tx-sender)) ERR_NOT_AUTHORIZED)
    (asserts! (> quantity u0) ERR_INVALID_PARAMS)
    (asserts! (> expiry-date manufacturing-date) ERR_INVALID_PARAMS)
    
    (map-set medicine-batches batch-id {
      manufacturer: tx-sender,
      medication: medication,
      batch-number: batch-number,
      manufacturing-date: manufacturing-date,
      expiry-date: expiry-date,
      quantity: quantity,
      distributed-quantity: u0,
      active: true
    })
    
    (map-set batch-event-counters batch-id u0)
    (var-set next-batch-id (+ batch-id u1))
    (ok batch-id)
  )
)

(define-public (add-supply-chain-event
  (batch-id uint)
  (event-type (string-ascii 20))
  (location (string-ascii 100))
)
  (let 
    (
      (batch-info (unwrap! (map-get? medicine-batches batch-id) ERR_NOT_FOUND))
      (event-counter (default-to u0 (map-get? batch-event-counters batch-id)))
      (current-time stacks-block-height)
    )
    (asserts! (get active batch-info) ERR_INVALID_BATCH)
    
    (map-set supply-chain-events 
      { batch-id: batch-id, event-id: event-counter }
      {
        event-type: event-type,
        actor: tx-sender,
        location: location,
        timestamp: current-time,
        verified: false
      }
    )
    
    (map-set batch-event-counters batch-id (+ event-counter u1))
    (ok event-counter)
  )
)

(define-public (verify-supply-chain-event (batch-id uint) (event-id uint))
  (let 
    (
      (event-key { batch-id: batch-id, event-id: event-id })
      (event-info (unwrap! (map-get? supply-chain-events event-key) ERR_NOT_FOUND))
    )
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_NOT_AUTHORIZED)
    
    (map-set supply-chain-events event-key
      (merge event-info { verified: true })
    )
    (ok true)
  )
)

(define-public (dispense-prescription 
  (prescription-id uint)
  (batch-id uint)
  (dispensed-quantity uint)
)
  (let 
    (
      (prescription (unwrap! (map-get? prescriptions prescription-id) ERR_NOT_FOUND))
      (batch (unwrap! (map-get? medicine-batches batch-id) ERR_NOT_FOUND))
      (current-time stacks-block-height)
    )
    (asserts! (default-to false (map-get? registered-pharmacies tx-sender)) ERR_NOT_AUTHORIZED)
    (asserts! (not (get dispensed prescription)) ERR_ALREADY_DISPENSED)
    (asserts! (< current-time (get expires-at prescription)) ERR_PRESCRIPTION_EXPIRED)
    (asserts! (is-eq (get medication prescription) (get medication batch)) ERR_INVALID_PARAMS)
    (asserts! (<= dispensed-quantity (get quantity prescription)) ERR_INVALID_PARAMS)
    (asserts! (get active batch) ERR_INVALID_BATCH)
    (asserts! (is-none (map-get? batch-recall-status batch-id)) ERR_BATCH_RECALLED)
    (asserts! (<= (+ (get distributed-quantity batch) dispensed-quantity) (get quantity batch)) ERR_INVALID_PARAMS)
    
    (map-set prescriptions prescription-id
      (merge prescription { 
        dispensed: true,
        pharmacy: (some tx-sender)
      })
    )
    
    (map-set medicine-batches batch-id
      (merge batch { 
        distributed-quantity: (+ (get distributed-quantity batch) dispensed-quantity)
      })
    )
    
    (ok true)
  )
)

(define-public (revoke-prescription (prescription-id uint))
  (let 
    (
      (prescription (unwrap! (map-get? prescriptions prescription-id) ERR_NOT_FOUND))
    )
    (asserts! (is-eq tx-sender (get doctor prescription)) ERR_NOT_AUTHORIZED)
    (asserts! (not (get dispensed prescription)) ERR_ALREADY_DISPENSED)
    
    (map-delete prescriptions prescription-id)
    (ok true)
  )
)

(define-public (deactivate-batch (batch-id uint))
  (let
    (
      (batch (unwrap! (map-get? medicine-batches batch-id) ERR_NOT_FOUND))
    )
    (asserts! (is-eq tx-sender (get manufacturer batch)) ERR_NOT_AUTHORIZED)

    (map-set medicine-batches batch-id
      (merge batch { active: false })
    )
    (ok true)
  )
)

(define-public (initiate-medicine-recall
  (batch-id uint)
  (reason (string-ascii 200))
  (severity (string-ascii 20))
  (affected-quantity uint)
)
  (let
    (
      (batch (unwrap! (map-get? medicine-batches batch-id) ERR_NOT_FOUND))
      (recall-id (var-get next-recall-id))
      (current-time stacks-block-height)
    )
    (asserts! (is-eq tx-sender (get manufacturer batch)) ERR_NOT_AUTHORIZED)
    (asserts! (> affected-quantity u0) ERR_INVALID_PARAMS)
    (asserts! (<= affected-quantity (get quantity batch)) ERR_INVALID_PARAMS)

    (map-set medicine-recalls recall-id {
      batch-id: batch-id,
      manufacturer: tx-sender,
      reason: reason,
      severity: severity,
      recalled-at: current-time,
      affected-quantity: affected-quantity,
      active: true
    })

    (map-set batch-recall-status batch-id recall-id)
    (var-set next-recall-id (+ recall-id u1))
    (ok recall-id)
  )
)

(define-read-only (get-prescription (prescription-id uint))
  (map-get? prescriptions prescription-id)
)

(define-read-only (get-medicine-batch (batch-id uint))
  (map-get? medicine-batches batch-id)
)

(define-read-only (get-medicine-recall (recall-id uint))
  (map-get? medicine-recalls recall-id)
)

(define-read-only (get-supply-chain-event (batch-id uint) (event-id uint))
  (map-get? supply-chain-events { batch-id: batch-id, event-id: event-id })
)

(define-read-only (is-doctor-registered (doctor principal))
  (default-to false (map-get? registered-doctors doctor))
)

(define-read-only (is-manufacturer-registered (manufacturer principal))
  (default-to false (map-get? registered-manufacturers manufacturer))
)

(define-read-only (is-pharmacy-registered (pharmacy principal))
  (default-to false (map-get? registered-pharmacies pharmacy))
)

(define-read-only (verify-prescription-authenticity (prescription-id uint))
  (let
    (
      (prescription (unwrap! (map-get? prescriptions prescription-id) ERR_NOT_FOUND))
      (current-time stacks-block-height)
    )
    (ok {
      valid: (and
        (< current-time (get expires-at prescription))
        (not (get dispensed prescription))
      ),
      doctor-verified: (default-to false (map-get? registered-doctors (get doctor prescription))),
      expired: (>= current-time (get expires-at prescription)),
      dispensed: (get dispensed prescription)
    })
  )
)

(define-read-only (verify-batch-authenticity (batch-id uint))
  (let
    (
      (batch (unwrap! (map-get? medicine-batches batch-id) ERR_NOT_FOUND))
      (current-time stacks-block-height)
    )
    (ok {
      valid: (and
        (get active batch)
        (< current-time (get expiry-date batch))
      ),
      manufacturer-verified: (default-to false (map-get? registered-manufacturers (get manufacturer batch))),
      expired: (>= current-time (get expiry-date batch)),
      available-quantity: (- (get quantity batch) (get distributed-quantity batch))
    })
  )
)

(define-read-only (get-batch-supply-chain (batch-id uint))
  (let
    (
      (event-count (default-to u0 (map-get? batch-event-counters batch-id)))
    )
    (ok {
      batch-id: batch-id,
      total-events: event-count,
      exists: (is-some (map-get? medicine-batches batch-id))
    })
  )
)
(define-read-only (get-patient-prescription-count (patient principal))
  (default-to u0 (map-get? patient-prescription-counts patient))
)

(define-read-only (get-patient-prescription-by-index (patient principal) (index uint))
  (map-get? patient-prescriptions {patient: patient, index: index})
)

(define-read-only (get-next-prescription-id)
  (var-get next-prescription-id)
)

(define-read-only (get-next-batch-id)
  (var-get next-batch-id)
)

(define-data-var next-adverse-event-id uint u1)
(define-data-var next-refill-request-id uint u1)

(define-map adverse-events
  uint
  {
    prescription-id: uint,
    batch-id: uint,
    pharmacy: principal,
    description: (string-ascii 200),
    severity: (string-ascii 20),
    reported-at: uint
  }
)

(define-map refill-requests
  uint
  {
    patient: principal,
    original-prescription-id: uint,
    requested-quantity: uint,
    status: (string-ascii 20),
    requested-at: uint
  }
)

(define-public (report-adverse-event
  (prescription-id uint)
  (batch-id uint)
  (description (string-ascii 200))
  (severity (string-ascii 20))
)
  (let
    (
      (event-id (var-get next-adverse-event-id))
      (prescription (unwrap! (map-get? prescriptions prescription-id) ERR_NOT_FOUND))
      (batch (unwrap! (map-get? medicine-batches batch-id) ERR_NOT_FOUND))
      (current-time stacks-block-height)
    )
    (asserts! (default-to false (map-get? registered-pharmacies tx-sender)) ERR_NOT_AUTHORIZED)
    (asserts! (get dispensed prescription) ERR_INVALID_PARAMS)
    (asserts! (is-eq (some tx-sender) (get pharmacy prescription)) ERR_NOT_AUTHORIZED)
    (asserts! (is-eq (get medication prescription) (get medication batch)) ERR_INVALID_PARAMS)

    (map-set adverse-events event-id {
      prescription-id: prescription-id,
      batch-id: batch-id,
      pharmacy: tx-sender,
      description: description,
      severity: severity,
      reported-at: current-time
    })

    (var-set next-adverse-event-id (+ event-id u1))
    (ok event-id)
  )
)

(define-read-only (get-adverse-event (event-id uint))
  (map-get? adverse-events event-id)
)

(define-read-only (get-next-adverse-event-id)
  (var-get next-adverse-event-id)
)

(define-map patient-consents {patient: principal, third-party: principal} bool)

(define-public (grant-patient-consent (third-party principal))
  (ok (map-set patient-consents {patient: tx-sender, third-party: third-party} true))
)

(define-public (revoke-patient-consent (third-party principal))
  (ok (map-delete patient-consents {patient: tx-sender, third-party: third-party}))
)

(define-read-only (check-patient-consent (patient principal) (third-party principal))
  (default-to false (map-get? patient-consents {patient: patient, third-party: third-party}))
)

(define-public (request-prescription-refill
  (original-prescription-id uint)
  (requested-quantity uint)
)
  (let
    (
      (prescription (unwrap! (map-get? prescriptions original-prescription-id) ERR_NOT_FOUND))
      (request-id (var-get next-refill-request-id))
      (current-time stacks-block-height)
    )
    (asserts! (is-eq tx-sender (get patient prescription)) ERR_NOT_AUTHORIZED)
    (asserts! (> requested-quantity u0) ERR_INVALID_PARAMS)
    (asserts! (<= requested-quantity (get quantity prescription)) ERR_INVALID_PARAMS)

    (map-set refill-requests request-id {
      patient: tx-sender,
      original-prescription-id: original-prescription-id,
      requested-quantity: requested-quantity,
      status: "pending",
      requested-at: current-time
    })

    (var-set next-refill-request-id (+ request-id u1))
    (ok request-id)
  )
)

(define-public (approve-refill-request (request-id uint))
  (let
    (
      (request (unwrap! (map-get? refill-requests request-id) ERR_NOT_FOUND))
      (prescription (unwrap! (map-get? prescriptions (get original-prescription-id request)) ERR_NOT_FOUND))
    )
    (asserts! (is-eq tx-sender (get doctor prescription)) ERR_NOT_AUTHORIZED)
    (asserts! (is-eq (get status request) "pending") ERR_INVALID_PARAMS)

    (map-set refill-requests request-id
      (merge request { status: "approved" })
    )
    (ok true)
  )
)

(define-public (reject-refill-request (request-id uint))
  (let
    (
      (request (unwrap! (map-get? refill-requests request-id) ERR_NOT_FOUND))
      (prescription (unwrap! (map-get? prescriptions (get original-prescription-id request)) ERR_NOT_FOUND))
    )
    (asserts! (is-eq tx-sender (get doctor prescription)) ERR_NOT_AUTHORIZED)
    (asserts! (is-eq (get status request) "pending") ERR_INVALID_PARAMS)

    (map-set refill-requests request-id
      (merge request { status: "rejected" })
    )
    (ok true)
  )
)

(define-read-only (get-refill-request (request-id uint))
  (map-get? refill-requests request-id)
)

(define-read-only (get-next-refill-request-id)
  (var-get next-refill-request-id)
)

(define-data-var next-feedback-id uint u1)

(define-map medication-feedbacks
  uint
  {
    prescription-id: uint,
    patient: principal,
    rating: uint,
    comment: (string-ascii 200),
    submitted-at: uint
  }
)

(define-public (submit-medication-feedback
  (prescription-id uint)
  (rating uint)
  (comment (string-ascii 200))
)
  (let
    (
      (feedback-id (var-get next-feedback-id))
      (prescription (unwrap! (map-get? prescriptions prescription-id) ERR_NOT_FOUND))
      (current-time stacks-block-height)
    )
    (asserts! (is-eq tx-sender (get patient prescription)) ERR_NOT_AUTHORIZED)
    (asserts! (get dispensed prescription) ERR_INVALID_PARAMS)
    (asserts! (<= rating u5) ERR_INVALID_PARAMS)
    (asserts! (> rating u0) ERR_INVALID_PARAMS)
    (map-set medication-feedbacks feedback-id {
      prescription-id: prescription-id,
      patient: tx-sender,
      rating: rating,
      comment: comment,
      submitted-at: current-time
    })
    (var-set next-feedback-id (+ feedback-id u1))
    (ok feedback-id)
  )
)

(define-read-only (get-medication-feedback (feedback-id uint))
  (map-get? medication-feedbacks feedback-id)
)

(define-read-only (get-next-feedback-id)
  (var-get next-feedback-id)
)
