#lang racket

(provide calculate decimal-text max-input)

(define max-input 512)
(define (fail message) (raise-user-error message))

;; Keep exact intermediates bounded, including the numerator and denominator
;; of a fraction whose magnitude is small. Also require a usable flonum view.
(define (bits n)
  (max (integer-length (abs (numerator n))) (integer-length (denominator n))))

(define (checked n)
  (unless (real? n) (fail "Outside the real domain"))
  (when (and (exact? n) (> (bits n) 4096))
    (fail "Fraction exceeds the exact size limit"))
  (define f (exact->inexact n))
  (when (or (infinite? f) (nan? f)) (fail "Numeric overflow"))
  (when (and (zero? f) (not (zero? n))) (fail "Numeric underflow"))
  (if (zero? n) 0 n))

(define (divide x y)
  (when (zero? y) (fail "Cannot divide by zero"))
  (/ x y))

(define (power x y)
  (when (and (zero? x) (<= y 0)) (fail "Undefined power of zero"))
  (when (and (negative? x) (not (integer? y)))
    (fail "Negative base needs an integer power"))
  (when (> (abs y) 10000) (fail "Power exceeds the limit of 10000"))
  ;; Bound allocation before asking expt to construct any large integers.
  (when (and (exact? x) (exact-integer? y) (> (* (sub1 (bits x)) (abs y)) 4096))
    (fail "Power exceeds the exact size limit"))
  (expt x (if (integer? y) y (exact->inexact y))))

(define (factorial n)
  (unless (and (integer? n) (<= 0 n 170))
    (fail "Factorial requires an integer from 0 to 170"))
  (for/product ([i (in-range 1 (add1 (inexact->exact n)))]) i))

(define (trig name x deg?)
  (define quarter (/ x (if deg? 90 (/ pi 2))))
  (when (> (abs quarter) 1e10) (fail "Angle exceeds the supported range"))
  (define a (if deg? (* (/ x 180) pi) x))
  ;; Dividing a rounded odd multiple of pi/2 back by pi/2 can be a few
  ;; ulps off the integer. Preserve exact comparisons for degree fractions.
  (define nearest (round quarter))
  (when (and (equal? name "tan") (odd? nearest)
             (<= (abs (- nearest quarter))
                 (if (exact? quarter) 0 (* 5e-16 (abs nearest)))))
    (fail "Tangent is undefined at this angle"))
  (match name
    ["sin" (sin a)]
    ["cos" (cos a)]
    ["tan" (tan a)]))

(define (function name x deg?)
  (match name
    ["sqrt" (when (< x 0) (fail "Square root needs a nonnegative input")) (sqrt x)]
    [(or "square" "sqr") (* x x)]
    [(or "inv" "recip") (divide 1 x)]
    [(or "fact" "factorial") (factorial x)]
    [(or "ln" "log10" "log")
     (when (<= x 0) (fail "Logarithms need a positive input"))
     (if (equal? name "ln") (log x) (log x 10))]
    ["exp" (exp x)]
    [(or "sin" "cos" "tan") (trig name x deg?)]
    [(or "asin" "acos" "atan")
     (when (and (not (equal? name "atan")) (> (abs x) 1))
       (fail "Inverse sine and cosine need −1 to 1"))
     (define result ((match name ["asin" asin] ["acos" acos] ["atan" atan]) x))
     (if deg? (* (/ result pi) 180) result)]
    [_ (fail "Unknown function")]))

;; Tokenize the complete input first. Only a matched decimal token reaches
;; string->number. 'decimal-as-exact preserves decimal literals as rationals.
(define token-rx
  #px"[0-9]+(?:[.][0-9]*)?(?:[eE][+-]?[0-9]+)?|[.][0-9]+(?:[eE][+-]?[0-9]+)?|[a-zA-Z][a-zA-Z0-9]*|[π+*/^()!-]|\\s+")
(define (tokens source)
  (when (> (string-length source) max-input) (fail "Limit of 512 characters"))
  (define normalized (string-translate-operators source))
  (define parts (regexp-match* token-rx normalized))
  (unless (equal? normalized (string-join parts ""))
    (fail "Unsupported character or decimal point"))
  (filter-not (λ (s) (regexp-match? #px"^\\s" s)) parts))

(define (string-translate-operators s)
  (for/fold ([s s]) ([from '("−" "×" "÷")] [to '("-" "*" "/")])
    (string-replace s from to)))

(define (literal s)
  (match (regexp-match #px"[eE]([+-]?[0-9]+)$" s)
    [(list _ e)
     (when (> (abs (string->number e)) 324) (fail "Decimal exponent exceeds 324"))]
    [#f (void)])
  (checked (string->number s 10 'number-or-false 'decimal-as-exact)))

(define (calculate source [deg? #t] [ans #f])
  (define rest (tokens source))
  (define (peek) (and (pair? rest) (car rest)))
  (define (pop!)
    (unless (pair? rest) (fail "Expected a number or function"))
    (begin0 (car rest) (set! rest (cdr rest))))
  (define (take? s) (and (equal? s (peek)) (pop!)))
  (define (group depth)
    (define x (sum (add1 depth)))
    (unless (take? ")") (fail "Expected a closing parenthesis"))
    x)
  (define (primary depth)
    (match (string-downcase (pop!))
      ["(" (group depth)]
      [(or "π" "pi") pi]
      ["e" (exp 1)]
      ["ans" (or ans (fail "No previous answer yet"))]
      [(and n (regexp #px"^[0-9.]")) (literal n)]
      [(and name (regexp #px"^[a-z]"))
       (unless (take? "(") (fail "Expected a function with parentheses"))
       (checked (function name (group depth) deg?))]
      [_ (fail "Expected a number or function")]))
  ;; A power consumes a signed power on its right, so -2^2 and 2^-2
  ;; both follow ordinary algebraic precedence.
  (define (signed depth)
    (when (> depth 48) (fail "Nesting exceeds 48 levels"))
    (cond
      [(take? "-") (- (signed (add1 depth)))]
      [(take? "+") (signed (add1 depth))]
      [else
       (define x (let loop ([x (primary depth)])
                   (if (take? "!") (loop (factorial x)) x)))
       (if (take? "^") (checked (power x (signed (add1 depth)))) x)]))
  (define (product depth)
    (let loop ([x (signed depth)])
      (cond
        [(take? "*") (loop (checked (* x (signed depth))))]
        [(take? "/") (loop (checked (divide x (signed depth))))]
        [else x])))
  (define (sum depth)
    (let loop ([x (product depth)])
      (cond
        [(take? "+") (loop (checked (+ x (product depth))))]
        [(take? "-") (loop (checked (- x (product depth))))]
        [else x])))
  (define result (sum 0))
  (when (peek) (fail "Unexpected input after the expression"))
  (checked result))

(define (decimal-text x)
  (define a (abs x))
  (cond
    [(zero? a) "0"]
    [(or (>= a 1e12) (< a 1e-6)) (~r x #:notation 'exponential #:precision 11)]
    [else (~r x #:precision (max 0 (- 11 (order-of-magnitude a))))]))
