;; Neural Health Protocol Implementation
;; Advanced medical data management system on blockchain infrastructure

;; Primary system administrator designation
(define-constant nexus-controller tx-sender)

;; Operational response code definitions
(define-constant ERR_PAYLOAD_EXCESSIVE (err u404))
(define-constant ERR_AUTH_TOKEN_FAILED (err u405)) 
(define-constant ERR_MEDICAL_ENTITY_UNKNOWN (err u406))
(define-constant ERR_RECORD_ID_CORRUPT (err u403))
(define-constant ERR_TAXONOMY_VIOLATION (err u407))
(define-constant ERR_PERMISSION_BREACH (err u408))
(define-constant ERR_SUPERVISOR_ONLY (err u400))
(define-constant ERR_RECORD_NOT_FOUND (err u401))
(define-constant ERR_RECORD_EXISTS (err u402))

;; Global registry tracking mechanism
(define-data-var nexus-entry-sequence uint u0)

;; Core medical record storage architecture
(define-map neural-health-registry
  { entry-sequence-id: uint }
  {
    patient-code: (string-ascii 64),
    medical-authority: principal,
    data-payload-bytes: uint,
    blockchain-height: uint,
    diagnosis-notes: (string-ascii 128),
    classification-tags: (list 10 (string-ascii 32))
  }
)

;; Access control permission matrix
(define-map nexus-access-grants
  { entry-sequence-id: uint, accessor-principal: principal }
  { granted-permission: bool }
)

;; Category tag structure validation helper
(define-private (tag-format-valid (single-tag (string-ascii 32)))
  (and 
    (> (len single-tag) u0)
    (< (len single-tag) u33)
  )
)

;; Complete tag collection validation processor
(define-private (tag-collection-valid (tag-list (list 10 (string-ascii 32))))
  (and
    (> (len tag-list) u0)
    (<= (len tag-list) u10)
    (is-eq (len (filter tag-format-valid tag-list)) (len tag-list))
  )
)

;; Record existence verification utility
(define-private (record-exists-check (entry-sequence-id uint))
  (is-some (map-get? neural-health-registry { entry-sequence-id: entry-sequence-id }))
)

;; Medical authority ownership validation
(define-private (authority-ownership-check (entry-sequence-id uint) (authority-principal principal))
  (match (map-get? neural-health-registry { entry-sequence-id: entry-sequence-id })
    record-data (is-eq (get medical-authority record-data) authority-principal)
    false
  )
)

;; Data payload size retrieval function
(define-private (fetch-payload-size (entry-sequence-id uint))
  (default-to u0
    (get data-payload-bytes
      (map-get? neural-health-registry { entry-sequence-id: entry-sequence-id })
    )
  )
)

;; Primary medical record creation interface
(define-public (create-medical-entry 
  (patient-code (string-ascii 64))
  (data-payload-bytes uint)
  (diagnosis-notes (string-ascii 128))
  (classification-tags (list 10 (string-ascii 32)))
)
  (let
    (
      (entry-sequence-id (+ (var-get nexus-entry-sequence) u1))
    )
    (asserts! (> (len patient-code) u0) ERR_RECORD_ID_CORRUPT)
    (asserts! (< (len patient-code) u65) ERR_RECORD_ID_CORRUPT)
    (asserts! (> data-payload-bytes u0) ERR_PAYLOAD_EXCESSIVE)
    (asserts! (< data-payload-bytes u1000000000) ERR_PAYLOAD_EXCESSIVE)
    (asserts! (> (len diagnosis-notes) u0) ERR_RECORD_ID_CORRUPT)
    (asserts! (< (len diagnosis-notes) u129) ERR_RECORD_ID_CORRUPT)
    (asserts! (tag-collection-valid classification-tags) ERR_TAXONOMY_VIOLATION)

    (map-insert neural-health-registry
      { entry-sequence-id: entry-sequence-id }
      {
        patient-code: patient-code,
        medical-authority: tx-sender,
        data-payload-bytes: data-payload-bytes,
        blockchain-height: block-height,
        diagnosis-notes: diagnosis-notes,
        classification-tags: classification-tags
      }
    )

    (map-insert nexus-access-grants
      { entry-sequence-id: entry-sequence-id, accessor-principal: tx-sender }
      { granted-permission: true }
    )

    (var-set nexus-entry-sequence entry-sequence-id)
    (ok entry-sequence-id)
  )
)

;; Medical authority transfer mechanism
(define-public (transfer-medical-authority (entry-sequence-id uint) (new-authority-principal principal))
  (let
    (
      (current-record (unwrap! (map-get? neural-health-registry { entry-sequence-id: entry-sequence-id }) ERR_RECORD_NOT_FOUND))
    )
    (asserts! (record-exists-check entry-sequence-id) ERR_RECORD_NOT_FOUND)
    (asserts! (is-eq (get medical-authority current-record) tx-sender) ERR_AUTH_TOKEN_FAILED)

    (map-set neural-health-registry
      { entry-sequence-id: entry-sequence-id }
      (merge current-record { medical-authority: new-authority-principal })
    )
    (ok true)
  )
)

;; Classification tag retrieval service
(define-public (get-classification-tags (entry-sequence-id uint))
  (let
    (
      (record-data (unwrap! (map-get? neural-health-registry { entry-sequence-id: entry-sequence-id }) ERR_RECORD_NOT_FOUND))
    )
    (ok (get classification-tags record-data))
  )
)

;; Medical authority query service
(define-public (get-medical-authority (entry-sequence-id uint))
  (let
    (
      (record-data (unwrap! (map-get? neural-health-registry { entry-sequence-id: entry-sequence-id }) ERR_RECORD_NOT_FOUND))
    )
    (ok (get medical-authority record-data))
  )
)

;; Blockchain timestamp retrieval service  
(define-public (get-creation-timestamp (entry-sequence-id uint))
  (let
    (
      (record-data (unwrap! (map-get? neural-health-registry { entry-sequence-id: entry-sequence-id }) ERR_RECORD_NOT_FOUND))
    )
    (ok (get blockchain-height record-data))
  )
)

;; Total system record count service
(define-public (get-total-record-count)
  (ok (var-get nexus-entry-sequence))
)

;; Data payload size query service
(define-public (get-payload-size (entry-sequence-id uint))
  (let
    (
      (record-data (unwrap! (map-get? neural-health-registry { entry-sequence-id: entry-sequence-id }) ERR_RECORD_NOT_FOUND))
    )
    (ok (get data-payload-bytes record-data))
  )
)

;; Diagnosis notes retrieval service
(define-public (get-diagnosis-summary (entry-sequence-id uint))
  (let
    (
      (record-data (unwrap! (map-get? neural-health-registry { entry-sequence-id: entry-sequence-id }) ERR_RECORD_NOT_FOUND))
    )
    (ok (get diagnosis-notes record-data))
  )
)

;; Access permission verification service
(define-public (check-access-permission (entry-sequence-id uint) (accessor-principal principal))
  (let
    (
      (permission-data (unwrap! (map-get? nexus-access-grants { entry-sequence-id: entry-sequence-id, accessor-principal: accessor-principal }) ERR_PERMISSION_BREACH))
    )
    (ok (get granted-permission permission-data))
  )
)

;; Comprehensive record metadata update interface
(define-public (modify-record-metadata 
  (entry-sequence-id uint)
  (updated-patient-code (string-ascii 64))
  (updated-payload-bytes uint)
  (updated-diagnosis-notes (string-ascii 128))
  (updated-classification-tags (list 10 (string-ascii 32)))
)
  (let
    (
      (existing-record (unwrap! (map-get? neural-health-registry { entry-sequence-id: entry-sequence-id }) ERR_RECORD_NOT_FOUND))
    )
    (asserts! (record-exists-check entry-sequence-id) ERR_RECORD_NOT_FOUND)
    (asserts! (is-eq (get medical-authority existing-record) tx-sender) ERR_AUTH_TOKEN_FAILED)
    (asserts! (> (len updated-patient-code) u0) ERR_RECORD_ID_CORRUPT)
    (asserts! (< (len updated-patient-code) u65) ERR_RECORD_ID_CORRUPT)
    (asserts! (> updated-payload-bytes u0) ERR_PAYLOAD_EXCESSIVE)
    (asserts! (< updated-payload-bytes u1000000000) ERR_PAYLOAD_EXCESSIVE)
    (asserts! (> (len updated-diagnosis-notes) u0) ERR_RECORD_ID_CORRUPT)
    (asserts! (< (len updated-diagnosis-notes) u129) ERR_RECORD_ID_CORRUPT)
    (asserts! (tag-collection-valid updated-classification-tags) ERR_TAXONOMY_VIOLATION)

    (map-set neural-health-registry
      { entry-sequence-id: entry-sequence-id }
      (merge existing-record { 
        patient-code: updated-patient-code, 
        data-payload-bytes: updated-payload-bytes, 
        diagnosis-notes: updated-diagnosis-notes, 
        classification-tags: updated-classification-tags 
      })
    )
    (ok true)
  )
)

