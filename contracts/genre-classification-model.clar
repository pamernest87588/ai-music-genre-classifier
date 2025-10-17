;; title: genre-classification-model
;; version: 1.0
;; summary: AI-based music genre classification system
;; description: This contract implements a deep learning classification model to classify music into genres, subgenres, and identify cross-genre influences.

;; Error codes
(define-constant ERR-NOT-AUTHORIZED (err u2001))
(define-constant ERR-INVALID-PARAMETERS (err u2002))
(define-constant ERR-AUDIO-NOT-FOUND (err u2003))
(define-constant ERR-GENRE-NOT-FOUND (err u2004))
(define-constant ERR-CLASSIFICATION-NOT-FOUND (err u2005))
(define-constant ERR-INSUFFICIENT-FUNDS (err u2006))
(define-constant ERR-FEATURE-DATA-REQUIRED (err u2007))

;; Configuration settings
(define-constant CLASSIFICATION-FEE u500) ;; fee in microSTX
(define-constant CONFIDENCE-THRESHOLD u70) ;; minimum confidence threshold (70%)
(define-constant MAX-GENRES-PER-TRACK u5) ;; maximum number of genres per track
(define-constant MIN-CONFIDENCE-SCORE u10) ;; minimum confidence score to include (10%)

;; Admin principal who can manage the contract
(define-data-var contract-owner principal tx-sender)

;; Audio feature extraction contract principal
(define-data-var feature-extractor-principal principal tx-sender)

;; List of supported music genres
(define-data-var supported-genres (list 100 (string-ascii 30)) 
  (list 
    "alternative" "ambient" "blues" "children" "classical" 
    "country" "dance" "disco" "electronic" "folk" 
    "funk" "gospel" "hip-hop" "indie" "jazz" 
    "latin" "metal" "new-age" "opera" "pop" 
    "punk" "r&b" "rap" "reggae" "rock" 
    "soul" "soundtrack" "techno" "trance" "world"
  )
)

;; List of supported subgenres
(define-data-var supported-subgenres (list 200 (string-ascii 30))
  (list 
    "acid-house" "alternative-rock" "baroque" "bebop" "bluegrass" 
    "blues-rock" "bossa-nova" "breakbeat" "chamber-music" "chillout" 
    "chiptune" "christian-rock" "classic-rock" "contemporary-classical" "country-pop" 
    "dance-pop" "dark-ambient" "death-metal" "deep-house" "disco-house" 
    "drum-and-bass" "dubstep" "edm" "electro" "electro-pop" 
    "emo" "experimental" "folk-rock" "free-jazz" "future-bass" 
    "garage" "glitch" "goth" "grunge" "hard-rock" 
    "hardcore" "hardstyle" "heavy-metal" "house" "industrial" 
    "instrumental" "j-pop" "k-pop" "lofi" "melodic-metal" 
    "minimal" "modern-classical" "neo-soul" "new-wave" "noise" 
    "nu-metal" "piano" "pop-punk" "post-rock" "power-metal" 
    "progressive" "psychedelic" "punk-rock" "reggaeton" "rnb" 
    "romantic" "salsa" "samba" "screamo" "ska" 
    "smooth-jazz" "soft-rock" "synthwave" "trap" "trip-hop"
  )
)

;; Counter for total classifications
(define-data-var total-classifications-count uint u0)

;; Structure for storing genre classifications
(define-map genre-classifications
  { audio-id: (string-ascii 36) }
  {
    owner: principal,
    primary-genre: (string-ascii 30),
    primary-genre-confidence: uint,  ;; 0-100 scale
    genres: (list 5 { genre: (string-ascii 30), confidence: uint }), ;; list of genres with confidence scores
    subgenres: (list 10 { subgenre: (string-ascii 30), confidence: uint }), ;; list of subgenres
    cross-genre-influences: (list 5 { genre: (string-ascii 30), influence-strength: uint }), ;; cross-genre influences
    created-at: uint,
    last-updated: uint,
    classification-version: uint
  }
)

;; Track mood and tempo analysis
(define-map mood-and-tempo-analysis
  { audio-id: (string-ascii 36) }
  {
    energy: uint,      ;; 0-100 scale for energy level
    valence: uint,     ;; 0-100 scale for positivity/negativity
    danceability: uint, ;; 0-100 scale for danceability
    acoustic: uint,    ;; 0-100 scale for acoustic vs. electronic
    instrumental: uint, ;; 0-100 scale for instrumental vs. vocal
    tempo-bpm: uint,   ;; beats per minute
    mood-tags: (list 5 (string-ascii 20)) ;; descriptive mood tags
  }
)

;; Mapping to track similarity between audios
(define-map audio-similarity
  { audio-id-1: (string-ascii 36), audio-id-2: (string-ascii 36) }
  {
    similarity-score: uint, ;; 0-100 scale
    common-genres: (list 5 (string-ascii 30)),
    created-at: uint
  }
)

;; Track classification jobs
(define-map classification-jobs
  { job-id: (string-ascii 40) }
  {
    audio-id: (string-ascii 36),
    owner: principal,
    status: (string-ascii 20), ;; pending, processing, completed, failed
    created-at: uint,
    completed-at: (optional uint),
    classification-methods: (list 3 (string-ascii 30)) ;; methods used for classification
  }
)

;; Track user feedback on classifications to improve the model
(define-map user-feedback
  { feedback-id: (string-ascii 36) }
  {
    audio-id: (string-ascii 36),
    user: principal,
    submitted-genre: (string-ascii 30),
    original-genre: (string-ascii 30),
    confidence: uint, ;; User's confidence in their suggestion (0-100)
    created-at: uint,
    status: (string-ascii 20) ;; pending, approved, rejected
  }
)

;; Function to classify an audio file by its features
(define-public (classify-audio (audio-id (string-ascii 36)) (job-id (string-ascii 40)))
  (let (
    ;; Generate a unique classification ID
    (classification-id (concat audio-id "-class"))
  )
    ;; Ensure the caller has sufficient funds for classification fee
    (asserts! (>= (stx-get-balance tx-sender) CLASSIFICATION-FEE) ERR-INSUFFICIENT-FUNDS)
    
    ;; Collect the classification fee
    (try! (stx-transfer? CLASSIFICATION-FEE tx-sender (as-contract tx-sender)))
    
    ;; Create a classification job
    (map-set classification-jobs
      { job-id: job-id }
      {
        audio-id: audio-id,
        owner: tx-sender,
        status: "processing",
        created-at: burn-block-height,
        completed-at: none,
        classification-methods: (list "spectral-analysis" "pattern-recognition" "neural-network")
      }
    )
    
    ;; Process the classification (in a real implementation this would involve complex ML logic)
    (process-classification audio-id job-id (tuple (spectral none) (rhythmic none) (harmonic none) (timbral none)))
    
    ;; Increment the counter for total classifications
    (var-set total-classifications-count (+ (var-get total-classifications-count) u1))
    
    ;; Return success with the job ID
    (ok { audio-id: audio-id, job-id: job-id, status: "processing" })
  )
)

;; Function to store classification results
(define-public (store-classification-results 
    (audio-id (string-ascii 36))
    (primary-genre (string-ascii 30))
    (primary-genre-confidence uint)
    (genres (list 5 { genre: (string-ascii 30), confidence: uint }))
    (subgenres (list 10 { subgenre: (string-ascii 30), confidence: uint }))
    (cross-genre-influences (list 5 { genre: (string-ascii 30), influence-strength: uint }))
  )
  (let (
    (job-id (concat audio-id "-job"))
  )
    ;; Only the contract owner can store classification results
    (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-NOT-AUTHORIZED)
    
    ;; Ensure primary genre is valid
    (asserts! (is-valid-genre primary-genre) ERR-INVALID-PARAMETERS)
    
    ;; Ensure confidence score is within range
    (asserts! (<= primary-genre-confidence u100) ERR-INVALID-PARAMETERS)
    
    ;; Store the classification results
    (map-set genre-classifications
      { audio-id: audio-id }
      {
        owner: tx-sender,
        primary-genre: primary-genre,
        primary-genre-confidence: primary-genre-confidence,
        genres: genres,
        subgenres: subgenres,
        cross-genre-influences: cross-genre-influences,
        created-at: burn-block-height,
        last-updated: burn-block-height,
        classification-version: u1
      }
    )
    
    ;; Complete the classification job
    (complete-classification-job audio-id job-id)
    
    (ok true)
  )
)

;; Function to store mood and tempo analysis
(define-public (store-mood-and-tempo 
    (audio-id (string-ascii 36))
    (energy uint)
    (valence uint)
    (danceability uint)
    (acoustic uint)
    (instrumental uint)
    (tempo-bpm uint)
    (mood-tags (list 5 (string-ascii 20)))
  )
  (begin
    ;; Only the contract owner can store mood and tempo data
    (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-NOT-AUTHORIZED)
    
    ;; Ensure values are within range
    (asserts! (and (<= energy u100) (<= valence u100) 
                  (<= danceability u100) (<= acoustic u100) 
                  (<= instrumental u100)) ERR-INVALID-PARAMETERS)
    
    ;; Store the mood and tempo data
    (map-set mood-and-tempo-analysis
      { audio-id: audio-id }
      {
        energy: energy,
        valence: valence,
        danceability: danceability,
        acoustic: acoustic,
        instrumental: instrumental,
        tempo-bpm: tempo-bpm,
        mood-tags: mood-tags
      }
    )
    
    (ok true)
  )
)

;; Function to record similarity between two audio tracks
(define-public (record-audio-similarity 
    (audio-id-1 (string-ascii 36))
    (audio-id-2 (string-ascii 36))
    (similarity-score uint)
    (common-genres (list 5 (string-ascii 30)))
  )
  (begin
    ;; Only the contract owner can record similarity data
    (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-NOT-AUTHORIZED)
    
    ;; Ensure audio IDs are different
    (asserts! (not (is-eq audio-id-1 audio-id-2)) ERR-INVALID-PARAMETERS)
    
    ;; Ensure similarity score is within range
    (asserts! (<= similarity-score u100) ERR-INVALID-PARAMETERS)
    
    ;; Store the similarity data
    (map-set audio-similarity
      { audio-id-1: audio-id-1, audio-id-2: audio-id-2 }
      {
        similarity-score: similarity-score,
        common-genres: common-genres,
        created-at: burn-block-height
      }
    )
    
    (ok true)
  )
)

;; Function to submit feedback on a genre classification
(define-public (submit-feedback 
    (audio-id (string-ascii 36))
    (feedback-id (string-ascii 36))
    (suggested-genre (string-ascii 30))
    (confidence uint)
  )
  (let (
    (classification (match (map-get? genre-classifications { audio-id: audio-id })
                     info (ok info)
                     (err ERR-CLASSIFICATION-NOT-FOUND)))
    (original-genre (get primary-genre (unwrap! classification ERR-CLASSIFICATION-NOT-FOUND)))
  )
    ;; Ensure suggested genre is valid
    (asserts! (is-valid-genre suggested-genre) ERR-INVALID-PARAMETERS)
    
    ;; Ensure confidence score is within range
    (asserts! (<= confidence u100) ERR-INVALID-PARAMETERS)
    
    ;; Store the feedback
    (map-set user-feedback
      { feedback-id: feedback-id }
      {
        audio-id: audio-id,
        user: tx-sender,
        submitted-genre: suggested-genre,
        original-genre: original-genre,
        confidence: confidence,
        created-at: burn-block-height,
        status: "pending"
      }
    )
    
    (ok { feedback-id: feedback-id, status: "pending" })
  )
)

;; Function to approve user feedback and update classification
(define-public (process-feedback (feedback-id (string-ascii 36)) (approve bool))
  (let (
    (feedback-info (match (map-get? user-feedback { feedback-id: feedback-id })
                     info (ok info)
                     (err ERR-GENRE-NOT-FOUND)))
    (feedback-data (unwrap! feedback-info ERR-GENRE-NOT-FOUND))
    (audio-id (get audio-id feedback-data))
    (submitted-genre (get submitted-genre feedback-data))
    (classification (match (map-get? genre-classifications { audio-id: audio-id })
                     info (ok info)
                     (err ERR-CLASSIFICATION-NOT-FOUND)))
    (class-data (unwrap! classification ERR-CLASSIFICATION-NOT-FOUND))
  )
    ;; Only the contract owner can process feedback
    (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-NOT-AUTHORIZED)
    
    ;; Update feedback status
    (map-set user-feedback
      { feedback-id: feedback-id }
      (merge feedback-data { status: (if approve "approved" "rejected") })
    )
    
    ;; If approved, update the classification with the new genre
    (if approve
      (map-set genre-classifications
        { audio-id: audio-id }
        (merge class-data { 
          primary-genre: submitted-genre, 
          last-updated: burn-block-height,
          classification-version: (+ (get classification-version class-data) u1)
        })
      )
      true
    )
    
    (ok { feedback-id: feedback-id, status: (if approve "approved" "rejected") })
  )
)

;; Read-only function to get genre classification for an audio
(define-read-only (get-genre-classification (audio-id (string-ascii 36)))
  (match (map-get? genre-classifications { audio-id: audio-id })
    info (ok info)
    (err ERR-CLASSIFICATION-NOT-FOUND)
  )
)

;; Read-only function to get mood and tempo analysis
(define-read-only (get-mood-and-tempo (audio-id (string-ascii 36)))
  (match (map-get? mood-and-tempo-analysis { audio-id: audio-id })
    info (ok info)
    (err ERR-CLASSIFICATION-NOT-FOUND)
  )
)

;; Read-only function to get similarity between two tracks
(define-read-only (get-similarity (audio-id-1 (string-ascii 36)) (audio-id-2 (string-ascii 36)))
  (match (map-get? audio-similarity { audio-id-1: audio-id-1, audio-id-2: audio-id-2 })
    info (ok info)
    (err ERR-CLASSIFICATION-NOT-FOUND)
  )
)

;; Read-only function to get user feedback
(define-read-only (get-feedback (feedback-id (string-ascii 36)))
  (match (map-get? user-feedback { feedback-id: feedback-id })
    info (ok info)
    (err ERR-GENRE-NOT-FOUND)
  )
)

;; Read-only function to get all supported genres
(define-read-only (get-supported-genres)
  (ok (var-get supported-genres))
)

;; Read-only function to get all supported subgenres
(define-read-only (get-supported-subgenres)
  (ok (var-get supported-subgenres))
)

;; Read-only function to check if a genre is valid
(define-read-only (is-valid-genre (genre (string-ascii 30)))
  (is-some (index-of (var-get supported-genres) genre))
)

;; Read-only function to check if a subgenre is valid
(define-read-only (is-valid-subgenre (subgenre (string-ascii 30)))
  (is-some (index-of (var-get supported-subgenres) subgenre))
)

;; Private function to process audio classification
(define-private (process-classification (audio-id (string-ascii 36)) (job-id (string-ascii 40)) (features (tuple (spectral (optional (tuple (mfcc (list 13 int)) (spectral-centroid uint) (spectral-bandwidth uint) (spectral-contrast (list 7 int)) (spectral-rolloff uint)))) (rhythmic (optional (tuple (tempo uint) (beat-positions (list 100 uint)) (rhythm-strength uint) (rhythm-regularity uint) (onset-frequency uint)))) (harmonic (optional (tuple (key (string-ascii 10)) (chroma-features (list 12 int)) (harmonic-energy uint) (tuning-frequency uint) (chord-sequence (string-utf8 500))))) (timbral (optional (tuple (instrument-probabilities (list 20 uint)) (vocal-characteristics (list 10 uint)) (brightness uint) (roughness uint) (zero-crossing-rate uint)))))))
  (let (
    ;; This would include complex genre classification logic in a real implementation
    ;; For this demo, we'll assign a random genre and confidence
    (primary-genre (unwrap-panic (element-at (var-get supported-genres) u5))) ;; Select "electronic"
    (primary-confidence u85) ;; 85% confidence
    
    ;; Create a list of genres with confidence scores
    (genres (list 
              { genre: primary-genre, confidence: primary-confidence } 
              { genre: "dance", confidence: u65 }
              { genre: "techno", confidence: u60 }
              { genre: "house", confidence: u45 }
              { genre: "ambient", confidence: u30 }
            ))
    
    ;; Create a list of subgenres
    (subgenres (list 
                { subgenre: "deep-house", confidence: u75 }
                { subgenre: "electro", confidence: u65 }
                { subgenre: "edm", confidence: u60 }
                { subgenre: "techno", confidence: u55 }
                { subgenre: "minimal", confidence: u50 }
                { subgenre: "house", confidence: u45 }
                { subgenre: "breakbeat", confidence: u40 }
                { subgenre: "drum-and-bass", confidence: u35 }
                { subgenre: "trance", confidence: u30 }
                { subgenre: "chillout", confidence: u25 }
              ))
    
    ;; Create a list of cross-genre influences
    (influences (list 
                 { genre: "techno", influence-strength: u70 }
                 { genre: "ambient", influence-strength: u50 }
                 { genre: "pop", influence-strength: u30 }
                 { genre: "experimental", influence-strength: u25 }
                 { genre: "jazz", influence-strength: u15 }
               ))
    
    ;; Call the function to store classification results
    (result (store-classification-results 
             audio-id 
             primary-genre 
             primary-confidence 
             genres 
             subgenres 
             influences))
    
    ;; Store mood and tempo analysis
    (mood-result (store-mood-and-tempo 
                  audio-id 
                  u75  ;; energy
                  u60  ;; valence
                  u80  ;; danceability
                  u30  ;; acoustic
                  u90  ;; instrumental
                  u128 ;; tempo-bpm
                  (list "energetic" "electronic" "upbeat" "driving" "nocturnal")
                ))
  )
    ;; Return true as we don't need the result
    true
  )
)

;; Private function to complete a classification job
(define-private (complete-classification-job (audio-id (string-ascii 36)) (job-id (string-ascii 40)))
  (let (
    (job-info (match (map-get? classification-jobs { job-id: job-id })
                info info
                { audio-id: audio-id, owner: tx-sender, status: "unknown", created-at: u0, completed-at: none, classification-methods: (list) }))
  )
    ;; Update job status to completed
    (map-set classification-jobs
      { job-id: job-id }
      (merge job-info { status: "completed", completed-at: (some burn-block-height) })
    )
    
    ;; Return true as we don't need the result
    true
  )
)

;; Admin function to add a new genre to the supported list
(define-public (add-genre (genre (string-ascii 30)))
  (begin
    ;; Only the contract owner can add new genres
    (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-NOT-AUTHORIZED)
    
    ;; Add the genre to the list if it's not already there
    (if (is-valid-genre genre)
      (ok false) ;; Already exists
      (begin
        (var-set supported-genres (unwrap-panic (as-max-len? (append (var-get supported-genres) genre) u100)))
        (ok true)
      )
    )
  )
)

;; Admin function to add a new subgenre to the supported list
(define-public (add-subgenre (subgenre (string-ascii 30)))
  (begin
    ;; Only the contract owner can add new subgenres
    (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-NOT-AUTHORIZED)
    
    ;; Add the subgenre to the list if it's not already there
    (if (is-valid-subgenre subgenre)
      (ok false) ;; Already exists
      (begin
        (var-set supported-subgenres (unwrap-panic (as-max-len? (append (var-get supported-subgenres) subgenre) u200)))
        (ok true)
      )
    )
  )
)

;; Admin function to set the feature extractor contract principal
(define-public (set-feature-extractor (new-extractor principal))
  (begin
    (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-NOT-AUTHORIZED)
    (var-set feature-extractor-principal new-extractor)
    (ok true)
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