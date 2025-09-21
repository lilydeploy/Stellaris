;; Stellaris - Decentralized Space Colony Management Protocol
;; A sophisticated smart contract system for managing succession protocols 
;; and resource allocation in space colony operations on the Stacks blockchain

;; Error codes
(define-constant ERR-ACCESS-DENIED (err u100))
(define-constant ERR-COLONY-ALREADY-ESTABLISHED (err u101))
(define-constant ERR-COLONY-NOT-FOUND (err u102))
(define-constant ERR-INVALID-COLONIST (err u103))
(define-constant ERR-PROTOCOL-ACTIVATED (err u104))
(define-constant ERR-INSUFFICIENT-RESOURCES (err u105))
(define-constant ERR-INVALID-ORBIT-DURATION (err u106))
(define-constant ERR-ZERO-ALLOCATION (err u107))
(define-constant ERR-INVALID-COMMANDER (err u108))
(define-constant ERR-INVALID-RESOURCE-TYPE (err u109))
(define-constant ERR-INVALID-MISSION-LOG (err u110))
(define-constant ERR-INVALID-ALLOCATION-RATIO (err u111))

;; Constants for validation
(define-constant VALID-RESOURCE-TYPES (list 
    "RARE-MINERALS"
    "TECH-MODULES"
    "ENERGY-CRYSTALS"
    "BIO-SAMPLES"
    "QUANTUM-CORES"
    "STELLAR-DATA"
))

(define-constant MAX-ALLOCATION-RATIO u100)
(define-constant MIN-ALLOCATION-RATIO u1)
(define-constant MAX-ORBIT-DURATION u31536000) ;; 365 days in seconds
(define-constant MIN-ORBIT-DURATION u2592000) ;; 30 days in seconds

;; Data Maps - Core storage structures for Stellaris operations
(define-map stellaris-colonies
    principal
    {
        operational: bool,
        mission-commander: principal,
        last-protocol-scan: uint,
        protocol-activated: bool,
        total-allocations: uint
    }
)

(define-map stellaris-beneficiaries
    { colony-leader: principal, beneficiary: principal }
    {
        resource-allocation: uint,
        resource-type: (string-ascii 14),
        mission-log: (optional (string-utf8 256))
    }
)

(define-map stellaris-leader-metrics
    principal
    {
        last-earth-contact: uint,
        orbit-cycle: uint
    }
)

;; Define data variables
(define-data-var fleet-admiral principal tx-sender)
(define-data-var minimum-orbit-cycle uint MIN-ORBIT-DURATION)
(define-data-var maximum-orbit-cycle uint MAX-ORBIT-DURATION)

;; Private validation functions
(define-private (validate-mission-log (log (optional (string-utf8 256))))
    (match log
        mission-entry (and 
            (is-some log)
            (< (len mission-entry) u256)
            (> (len mission-entry) u0)
            (not (is-eq mission-entry u""))
        )
        true
    )
)

(define-private (validate-resource-type (resource (string-ascii 14)))
    (and
        (not (is-eq resource ""))
        (is-some (index-of VALID-RESOURCE-TYPES resource))
    )
)

(define-private (validate-allocation-ratio (allocation uint))
    (and 
        (>= allocation MIN-ALLOCATION-RATIO)
        (<= allocation MAX-ALLOCATION-RATIO)
    )
)

(define-private (validate-orbit-duration (orbit uint))
    (and 
        (>= orbit MIN-ORBIT-DURATION)
        (<= orbit MAX-ORBIT-DURATION)
        (> orbit u0)
    )
)

(define-private (sanitize-log (input (string-utf8 256)))
    (let 
        (
            (default-log u"INVALID")
        )
        (if (> (len input) u0)
            input
            default-log
        )
    )
)

(define-private (sanitize-orbit (orbit uint))
    (if (and (>= orbit MIN-ORBIT-DURATION) (<= orbit MAX-ORBIT-DURATION))
        orbit
        MIN-ORBIT-DURATION
    )
)

(define-private (sanitize-allocation (allocation uint))
    (if (and (>= allocation MIN-ALLOCATION-RATIO) (<= allocation MAX-ALLOCATION-RATIO))
        allocation
        MIN-ALLOCATION-RATIO
    )
)

;; Public functions - Core Stellaris functionality

;; Establish new space colony with Stellaris protocol
(define-public (establish-colony (mission-commander principal))
    (let
        (
            (leader tx-sender)
        )
        (asserts! (not (is-eq mission-commander leader)) ERR-INVALID-COMMANDER)
        (asserts! (is-none (map-get? stellaris-colonies leader)) ERR-COLONY-ALREADY-ESTABLISHED)
        (ok (map-set stellaris-colonies
            leader
            {
                operational: true,
                mission-commander: mission-commander,
                last-protocol-scan: block-height,
                protocol-activated: false,
                total-allocations: u0
            }
        ))
    )
)

;; Assign colony beneficiary with comprehensive input validation
(define-public (assign-beneficiary (beneficiary principal) (allocation uint) (resource (string-ascii 14)) (log (optional (string-utf8 256))))
    (let
        (
            (leader tx-sender)
            (colony-data (unwrap! (map-get? stellaris-colonies leader) ERR-COLONY-NOT-FOUND))
            (current-beneficiary-data (map-get? stellaris-beneficiaries { colony-leader: leader, beneficiary: beneficiary }))
            (current-allocation (default-to u0 (get resource-allocation current-beneficiary-data)))
            (sanitized-allocation (sanitize-allocation allocation))
            (is-valid-allocation (validate-allocation-ratio sanitized-allocation))
        )
        (asserts! (not (is-eq beneficiary leader)) ERR-INVALID-COLONIST)
        (asserts! (not (get protocol-activated colony-data)) ERR-PROTOCOL-ACTIVATED)
        (asserts! is-valid-allocation ERR-ZERO-ALLOCATION)
        (asserts! (validate-resource-type resource) ERR-INVALID-RESOURCE-TYPE)
        (asserts! (validate-mission-log log) ERR-INVALID-MISSION-LOG)
        (asserts! (<= (- (+ (get total-allocations colony-data) sanitized-allocation) current-allocation) MAX-ALLOCATION-RATIO) ERR-INVALID-ALLOCATION-RATIO)
        
        ;; Update total allocations in colony
        (map-set stellaris-colonies
            leader
            (merge colony-data { 
                total-allocations: (- (+ (get total-allocations colony-data) sanitized-allocation) current-allocation), 
                last-protocol-scan: block-height
            })
        )
        
        ;; Set beneficiary data
        (ok (map-set stellaris-beneficiaries
            { colony-leader: leader, beneficiary: beneficiary }
            {
                resource-allocation: sanitized-allocation,
                resource-type: resource,
                mission-log: log
            }
        ))
    )
)

;; Submit Earth contact report with enhanced cycle validation
(define-public (submit-earth-report (optional-cycle (optional uint)))
    (let
        (
            (leader tx-sender)
            (current-time block-height)
            (raw-cycle (match optional-cycle
                cycle cycle
                (var-get minimum-orbit-cycle)
            ))
            (sanitized-cycle (sanitize-orbit raw-cycle))
        )
        (asserts! (validate-orbit-duration sanitized-cycle) ERR-INVALID-ORBIT-DURATION)
        
        (ok (map-set stellaris-leader-metrics
            leader
            {
                last-earth-contact: current-time,
                orbit-cycle: sanitized-cycle
            }
        ))
    )
)

;; Execute Stellaris succession protocol
(define-public (execute-succession-protocol (colony-leader principal))
    (let
        (
            (commander tx-sender)
            (colony-data (unwrap! (map-get? stellaris-colonies colony-leader) ERR-COLONY-NOT-FOUND))
            (metrics-data (unwrap! (map-get? stellaris-leader-metrics colony-leader) ERR-COLONY-NOT-FOUND))
        )
        (asserts! (is-eq commander (get mission-commander colony-data)) ERR-ACCESS-DENIED)
        (asserts! (get operational colony-data) ERR-ACCESS-DENIED)
        (asserts! (not (get protocol-activated colony-data)) ERR-PROTOCOL-ACTIVATED)
        (asserts! (> block-height (+ (get last-earth-contact metrics-data) (get orbit-cycle metrics-data))) ERR-ACCESS-DENIED)
        (asserts! (> (get total-allocations colony-data) u0) ERR-INVALID-COLONIST)
        
        (ok (map-set stellaris-colonies
            colony-leader
            (merge colony-data { 
                protocol-activated: true,
                operational: false,
                last-protocol-scan: block-height
            })
        ))
    )
)

;; Deactivate colony from Stellaris network
(define-public (deactivate-colony)
    (let
        (
            (leader tx-sender)
            (colony-data (unwrap! (map-get? stellaris-colonies leader) ERR-COLONY-NOT-FOUND))
        )
        (asserts! (not (get protocol-activated colony-data)) ERR-PROTOCOL-ACTIVATED)
        (ok (map-set stellaris-colonies
            leader
            (merge colony-data { 
                operational: false,
                last-protocol-scan: block-height
            })
        ))
    )
)

;; Update mission commander in Stellaris system
(define-public (update-mission-commander (new-commander principal))
    (let
        (
            (leader tx-sender)
            (colony-data (unwrap! (map-get? stellaris-colonies leader) ERR-COLONY-NOT-FOUND))
        )
        (asserts! (not (is-eq new-commander leader)) ERR-INVALID-COMMANDER)
        (asserts! (not (get protocol-activated colony-data)) ERR-PROTOCOL-ACTIVATED)
        (ok (map-set stellaris-colonies
            leader
            (merge colony-data { 
                mission-commander: new-commander,
                last-protocol-scan: block-height
            })
        ))
    )
)

;; Read-only functions - Stellaris data access

;; Get colony details from Stellaris registry
(define-read-only (get-colony (leader principal))
    (map-get? stellaris-colonies leader)
)

;; Get beneficiary details from Stellaris system
(define-read-only (get-beneficiary (colony-leader principal) (beneficiary principal))
    (map-get? stellaris-beneficiaries { colony-leader: colony-leader, beneficiary: beneficiary })
)

;; Check if colony is operational in Stellaris network
(define-read-only (is-colony-operational (leader principal))
    (match (map-get? stellaris-colonies leader)
        colony-data (and (get operational colony-data) (not (get protocol-activated colony-data)))
        false
    )
)

;; Get leader metrics from Stellaris monitoring
(define-read-only (get-leader-metrics (leader principal))
    (map-get? stellaris-leader-metrics leader)
)

;; Get valid resource types supported by Stellaris
(define-read-only (get-valid-resource-types)
    VALID-RESOURCE-TYPES
)

;; Calculate time since last Earth contact
(define-private (time-since-last-earth-contact (leader principal))
    (match (map-get? stellaris-leader-metrics leader)
        metrics-data (- block-height  (get last-earth-contact metrics-data))
        u0
    )
)