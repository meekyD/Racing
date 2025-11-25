;; RacingLegends - Elite Vehicle Marketplace Contract

;; This contract manages the creation, sale, and transfer of racing vehicles as NFTs.
;; It includes features for a garage boss to oversee operations, manufacturers to build vehicles,
;; and buyers to purchase vehicles with royalty distributions to the original builders.

;; Error constants
(define-constant access-denied (err u100))
(define-constant ownership-mismatch (err u101))
(define-constant dealership-closed (err u102))
(define-constant underbid (err u103))
(define-constant vehicle-unavailable (err u104))
(define-constant spec-error (err u105))
(define-constant cut-overflow (err u106))
(define-constant invalid-address (err u107))

;; NFT declaration
(define-non-fungible-token racing-vehicle uint)

;; State variables
(define-data-var garage-boss principal tx-sender)
(define-data-var vehicle-index uint u1)

;; Storage maps
(define-map garage-inventory
  { vehicle-serial: uint }
  { driver: principal, manufacturer: principal, specs: (string-ascii 256), commission: uint })

(define-map dealership
  { vehicle-serial: uint }
  { asking-price: uint, dealer: principal })

;; Permission validator
(define-private (is-boss)
  (is-eq tx-sender (var-get garage-boss)))

;; Principal validator
(define-private (is-real-address (addr principal))
  (not (is-eq addr 'SP000000000000000000002Q6VF78)))

;; Transfer ownership
(define-public (crown-new-boss (incoming-boss principal))
  (begin
    (asserts! (is-boss) access-denied)
    (asserts! (is-real-address incoming-boss) invalid-address)
    (ok (var-set garage-boss incoming-boss))
  ))

;; Get boss
(define-read-only (who-is-boss)
  (ok (var-get garage-boss)))

;; Build vehicle
(define-public (manufacture (specs (string-ascii 256)) (commission uint))
  (let ((vehicle-serial (var-get vehicle-index)))
    (asserts! (> (len specs) u0) spec-error)
    (asserts! (<= commission u1000) cut-overflow)
    (try! (nft-mint? racing-vehicle vehicle-serial tx-sender))
    (map-set garage-inventory
      { vehicle-serial: vehicle-serial }
      { driver: tx-sender, manufacturer: tx-sender, specs: specs, commission: commission }
    )
    (var-set vehicle-index (+ vehicle-serial u1))
    (ok vehicle-serial)
  ))

;; Put up for sale
(define-public (put-on-lot (vehicle-serial uint) (asking-price uint))
  (let ((owner-check (unwrap! (nft-get-owner? racing-vehicle vehicle-serial) vehicle-unavailable)))
    (asserts! (> asking-price u0) underbid)
    (asserts! (is-eq tx-sender owner-check) ownership-mismatch)
    (map-set dealership
      { vehicle-serial: vehicle-serial }
      { asking-price: asking-price, dealer: tx-sender }
    )
    (ok true)
  ))

;; Remove from sale
(define-public (pull-from-lot (vehicle-serial uint))
  (let ((deal-info (unwrap! (map-get? dealership { vehicle-serial: vehicle-serial }) dealership-closed)))
    (asserts! (< vehicle-serial (var-get vehicle-index)) vehicle-unavailable)
    (asserts! (is-eq tx-sender (get dealer deal-info)) ownership-mismatch)
    (map-delete dealership { vehicle-serial: vehicle-serial })
    (ok true)
  ))

;; Purchase vehicle
(define-public (purchase-vehicle (vehicle-serial uint))
  (let
    (
      (deal-info (unwrap! (map-get? dealership { vehicle-serial: vehicle-serial }) dealership-closed))
      (total-cost (get asking-price deal-info))
      (current-dealer (get dealer deal-info))
      (vehicle-info (unwrap! (map-get? garage-inventory { vehicle-serial: vehicle-serial }) vehicle-unavailable))
      (builder (get manufacturer vehicle-info))
      (builder-cut (get commission vehicle-info))
      (royalty-amount (/ (* total-cost builder-cut) u10000))
      (dealer-amount (- total-cost royalty-amount))
    )
    (asserts! (< vehicle-serial (var-get vehicle-index)) vehicle-unavailable)
    (try! (stx-transfer? royalty-amount tx-sender builder))
    (try! (stx-transfer? dealer-amount tx-sender current-dealer))
    (try! (nft-transfer? racing-vehicle vehicle-serial current-dealer tx-sender))
    (map-set garage-inventory
      { vehicle-serial: vehicle-serial }
      (merge vehicle-info { driver: tx-sender })
    )
    (map-delete dealership { vehicle-serial: vehicle-serial })
    (ok true)
  ))

;; Get vehicle details
(define-read-only (check-vehicle (vehicle-serial uint))
  (ok (unwrap! (map-get? garage-inventory { vehicle-serial: vehicle-serial }) vehicle-unavailable)))

;; Get deal details
(define-read-only (check-deal (vehicle-serial uint))
  (ok (unwrap! (map-get? dealership { vehicle-serial: vehicle-serial }) dealership-closed)))