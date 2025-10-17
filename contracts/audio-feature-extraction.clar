
;; title: audio-feature-extraction
;; version: 1.0
;; summary: Extract audio features from music files for genre classification
;; description: This contract processes audio data to extract spectral features, rhythmic patterns, harmonic content, and timbral characteristics for use in genre classification.

;; Constants for feature extraction configuration
(define-constant ERR-NOT-AUTHORIZED (err u1001))
(define-constant ERR-INVALID-PARAMETERS (err u1002))
(define-constant ERR-AUDIO-NOT-FOUND (err u1003))
(define-constant ERR-FEATURE-NOT-FOUND (err u1004))
(define-constant ERR-INSUFFICIENT-FUNDS (err u1005))

;; Configuration settings for feature extraction
(define-constant MAX-AUDIO-DURATION u600) ;; 10 minutes in seconds
(define-constant MAX-FEATURES-PER-AUDIO u50)
(define-constant EXTRACTION-FEE u1000) ;; fee in microSTX

;; Admin principal who can manage the contract
(define-data-var contract-owner principal tx-sender)

;; Data structures for audio feature management

;; Store audio metadata
(define-map audio-files
  { audio-id: (string-ascii 36) } ;; UUID format
  {
    owner: principal,
    title: (string-utf8 100),
    duration-seconds: uint,
    sample-rate: uint,
    channels: uint,
    created-at: uint,
    feature-extraction-status: (string-ascii 20) ;; pending, processing, completed, failed
  }
)

;; Store extracted spectral features
(define-map spectral-features
  { audio-id: (string-ascii 36) }
  {
    mfcc: (list 13 int),           ;; Mel-frequency cepstral coefficients
    spectral-centroid: uint,      ;; Weighted mean of the frequencies
    spectral-bandwidth: uint,     ;; Variance around the spectral centroid
    spectral-contrast: (list 7 int), ;; Energy contrast between bands
    spectral-rolloff: uint        ;; Frequency below which 85% of energy is contained
  }
)

;; Store extracted rhythmic features
(define-map rhythmic-features
  { audio-id: (string-ascii 36) }
  {
    tempo: uint,                   ;; Beats per minute
    beat-positions: (list 100 uint), ;; Timestamps of detected beats
    rhythm-strength: uint,        ;; Strength of rhythmic pattern
    rhythm-regularity: uint,      ;; How regular the rhythm is
    onset-frequency: uint         ;; Frequency of note onsets
  }
)

;; Store extracted harmonic features
(define-map harmonic-features
  { audio-id: (string-ascii 36) }
  {
    key: (string-ascii 10),        ;; Musical key (e.g., "C_MAJOR")
    chroma-features: (list 12 int), ;; Distribution across the 12 pitch classes
    harmonic-energy: uint,        ;; Energy in harmonic components
    tuning-frequency: uint,       ;; Estimated tuning frequency in Hz*100
    chord-sequence: (string-utf8 500) ;; Simplified chord sequence
  }
)

;; Store extracted timbral features
(define-map timbral-features
  { audio-id: (string-ascii 36) }
  {
    instrument-probabilities: (list 20 uint), ;; Probability scores for instruments
    vocal-characteristics: (list 10 uint),  ;; Voice type and characteristics
    brightness: uint,              ;; Timbral brightness measure
    roughness: uint,               ;; Sensory dissonance measure
    zero-crossing-rate: uint       ;; Rate of sign-changes in the signal
  }
)

;; Track feature extraction jobs
(define-map extraction-jobs
  { job-id: (string-ascii 40) }
  {
    audio-id: (string-ascii 36),
    owner: principal,
    status: (string-ascii 20),
    created-at: uint,
    completed-at: (optional uint),
    feature-types: (list 4 (string-ascii 20)) ;; Types of features to extract
  }
)

;; Counter for total processed audio files
(define-data-var total-audio-processed uint u0)

;; Function to register a new audio file for feature extraction
(define-public (register-audio (audio-id (string-ascii 36)) (title (string-utf8 100)) 
                               (duration-seconds uint) (sample-rate uint) (channels uint))
  (begin
    ;; Ensure the audio duration is within allowed limits
    (asserts! (<= duration-seconds MAX-AUDIO-DURATION) ERR-INVALID-PARAMETERS)
    
    ;; Ensure caller has sufficient funds for extraction fee
    (asserts! (>= (stx-get-balance tx-sender) EXTRACTION-FEE) ERR-INSUFFICIENT-FUNDS)
    
    ;; Register the audio metadata
    (map-set audio-files
      { audio-id: audio-id }
      {
        owner: tx-sender,
        title: title,
        duration-seconds: duration-seconds,
        sample-rate: sample-rate,
        channels: channels,
        created-at: burn-block-height,
        feature-extraction-status: "pending"
      }
    )
    
    ;; Create a new extraction job
    (map-set extraction-jobs
      { job-id: (concat audio-id "-job") }
      {
        audio-id: audio-id,
        owner: tx-sender,
        status: "pending",
        created-at: burn-block-height,
        completed-at: none,
        feature-types: (list "spectral" "rhythmic" "harmonic" "timbral")
      }
    )
    
    ;; Collect the processing fee
    (try! (stx-transfer? EXTRACTION-FEE tx-sender (as-contract tx-sender)))
    
    ;; Return the job details
    (ok { audio-id: audio-id, job-id: (concat audio-id "-job"), status: "pending" })
  )
)

;; Function to store spectral features for an audio
(define-public (store-spectral-features (audio-id (string-ascii 36)) 
                                      (mfcc (list 13 int))
                                      (spectral-centroid uint)
                                      (spectral-bandwidth uint)
                                      (spectral-contrast (list 7 int))
                                      (spectral-rolloff uint))
  (let (
    (audio-info (unwrap! (map-get? audio-files { audio-id: audio-id }) ERR-AUDIO-NOT-FOUND))
  )
    ;; Only the contract owner or audio owner can store features
    (asserts! (or (is-eq tx-sender (var-get contract-owner))
                 (is-eq tx-sender (get owner audio-info))) ERR-NOT-AUTHORIZED)
    
    ;; Store the features
    (map-set spectral-features
      { audio-id: audio-id }
      {
        mfcc: mfcc,
        spectral-centroid: spectral-centroid,
        spectral-bandwidth: spectral-bandwidth,
        spectral-contrast: spectral-contrast,
        spectral-rolloff: spectral-rolloff
      }
    )
    
    ;; Update extraction job status if needed
    (update-extraction-progress audio-id "spectral" "completed")
    
    (ok true)
  )
)

;; Function to store rhythmic features for an audio
(define-public (store-rhythmic-features (audio-id (string-ascii 36)) 
                                      (tempo uint)
                                      (beat-positions (list 100 uint))
                                      (rhythm-strength uint)
                                      (rhythm-regularity uint)
                                      (onset-frequency uint))
  (let (
    (audio-info (unwrap! (map-get? audio-files { audio-id: audio-id }) ERR-AUDIO-NOT-FOUND))
  )
    ;; Only the contract owner or audio owner can store features
    (asserts! (or (is-eq tx-sender (var-get contract-owner))
                 (is-eq tx-sender (get owner audio-info))) ERR-NOT-AUTHORIZED)
    
    ;; Store the features
    (map-set rhythmic-features
      { audio-id: audio-id }
      {
        tempo: tempo,
        beat-positions: beat-positions,
        rhythm-strength: rhythm-strength,
        rhythm-regularity: rhythm-regularity,
        onset-frequency: onset-frequency
      }
    )
    
    ;; Update extraction job status if needed
    (update-extraction-progress audio-id "rhythmic" "completed")
    
    (ok true)
  )
)

;; Function to store harmonic features for an audio
(define-public (store-harmonic-features (audio-id (string-ascii 36)) 
                                      (key (string-ascii 10))
                                      (chroma-features (list 12 int))
                                      (harmonic-energy uint)
                                      (tuning-frequency uint)
                                      (chord-sequence (string-utf8 500)))
  (let (
    (audio-info (unwrap! (map-get? audio-files { audio-id: audio-id }) ERR-AUDIO-NOT-FOUND))
  )
    ;; Only the contract owner or audio owner can store features
    (asserts! (or (is-eq tx-sender (var-get contract-owner))
                 (is-eq tx-sender (get owner audio-info))) ERR-NOT-AUTHORIZED)
    
    ;; Store the features
    (map-set harmonic-features
      { audio-id: audio-id }
      {
        key: key,
        chroma-features: chroma-features,
        harmonic-energy: harmonic-energy,
        tuning-frequency: tuning-frequency,
        chord-sequence: chord-sequence
      }
    )
    
    ;; Update extraction job status if needed
    (update-extraction-progress audio-id "harmonic" "completed")
    
    (ok true)
  )
)

;; Function to store timbral features for an audio
(define-public (store-timbral-features (audio-id (string-ascii 36)) 
                                      (instrument-probabilities (list 20 uint))
                                      (vocal-characteristics (list 10 uint))
                                      (brightness uint)
                                      (roughness uint)
                                      (zero-crossing-rate uint))
  (let (
    (audio-info (unwrap! (map-get? audio-files { audio-id: audio-id }) ERR-AUDIO-NOT-FOUND))
  )
    ;; Only the contract owner or audio owner can store features
    (asserts! (or (is-eq tx-sender (var-get contract-owner))
                 (is-eq tx-sender (get owner audio-info))) ERR-NOT-AUTHORIZED)
    
    ;; Store the features
    (map-set timbral-features
      { audio-id: audio-id }
      {
        instrument-probabilities: instrument-probabilities,
        vocal-characteristics: vocal-characteristics,
        brightness: brightness,
        roughness: roughness,
        zero-crossing-rate: zero-crossing-rate
      }
    )
    
    ;; Update extraction job status if needed
    (update-extraction-progress audio-id "timbral" "completed")
    
    (ok true)
  )
)

;; Function to mark extraction as complete
(define-public (complete-extraction (audio-id (string-ascii 36)))
  (let (
    (audio-info (unwrap! (map-get? audio-files { audio-id: audio-id }) ERR-AUDIO-NOT-FOUND))
    (job-id (concat audio-id "-job"))
    (job-info (unwrap! (map-get? extraction-jobs { job-id: job-id }) ERR-FEATURE-NOT-FOUND))
  )
    ;; Only the contract owner or audio owner can complete extraction
    (asserts! (or (is-eq tx-sender (var-get contract-owner))
                 (is-eq tx-sender (get owner audio-info))) ERR-NOT-AUTHORIZED)
    
    ;; Update audio status
    (map-set audio-files
      { audio-id: audio-id }
      (merge audio-info { feature-extraction-status: "completed" })
    )
    
    ;; Update job status
    (map-set extraction-jobs
      { job-id: job-id }
      (merge job-info { status: "completed", completed-at: (some burn-block-height) })
    )
    
    ;; Increment the counter for processed audio
    (var-set total-audio-processed (+ (var-get total-audio-processed) u1))
    
    (ok true)
  )
)

;; Read-only function to get audio metadata
(define-read-only (get-audio-info (audio-id (string-ascii 36)))
  (match (map-get? audio-files { audio-id: audio-id })
    info (ok info)
    (err ERR-AUDIO-NOT-FOUND)
  )
)

;; Read-only function to get all features for an audio file
(define-read-only (get-all-features (audio-id (string-ascii 36)))
  (let (
    (spectral (map-get? spectral-features { audio-id: audio-id }))
    (rhythmic (map-get? rhythmic-features { audio-id: audio-id }))
    (harmonic (map-get? harmonic-features { audio-id: audio-id }))
    (timbral (map-get? timbral-features { audio-id: audio-id }))
  )
    (ok {
      spectral: spectral,
      rhythmic: rhythmic,
      harmonic: harmonic,
      timbral: timbral
    })
  )
)

;; Read-only function to get extraction job status
(define-read-only (get-extraction-job (job-id (string-ascii 36)))
  (match (map-get? extraction-jobs { job-id: job-id })
    info (ok info)
    (err ERR-FEATURE-NOT-FOUND)
  )
)

;; Read-only function to get total number of processed audio files
(define-read-only (get-total-processed)
  (ok (var-get total-audio-processed))
)

;; Internal function to update extraction progress
(define-private (update-extraction-progress (audio-id (string-ascii 36)) (feature-type (string-ascii 20)) (status (string-ascii 20)))
  (let (
    (job-id (concat audio-id "-job"))
    (job-info (match (map-get? extraction-jobs { job-id: job-id })
                info info
                { audio-id: audio-id, owner: tx-sender, status: "unknown", created-at: u0, completed-at: none, feature-types: (list) }))
  )
    ;; Update job status to processing if it was pending
    (if (is-eq (get status job-info) "pending")
      (map-set extraction-jobs
        { job-id: job-id }
        (merge job-info { status: "processing" })
      )
      true
    )
    
    ;; Return true as we don't need the result
    true
  )
)

;; Admin function to set the contract owner
(define-public (set-contract-owner (new-owner principal))
  (begin
    (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-NOT-AUTHORIZED)
    (var-set contract-owner new-owner)
    (ok true)
  )
)

;; Admin function to withdraw fees
(define-public (withdraw-fees (amount uint) (recipient principal))
  (begin
    (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-NOT-AUTHORIZED)
    (asserts! (<= amount (stx-get-balance (as-contract tx-sender))) ERR-INSUFFICIENT-FUNDS)
    (as-contract (stx-transfer? amount tx-sender recipient))
  )
)

