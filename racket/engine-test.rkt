#lang racket

(require rackunit "engine.rkt")

(module+ test
  (for ([pair '(("2+3*4" 14) ("(2+3)*4" 20) ("2^3^2" 512)
                ("-2^2" -4) ("2^-2" 1/4) ("1e-3*1000" 1)
                ("−.2E+1 × 5 ÷ 4" -5/2) ("+5. + 0.03" 503/100)
                ("1/3+1/6" 1/2) ("sqrt(square(3/5))" 3/5)
                ("1.25 - .25" 1) ("inv(4)" 1/4)
                ("0!" 1) ("5!" 120) ("-3!" -6) ("fact(3)^2" 36))])
    (check-equal? (calculate (first pair)) (second pair) (first pair)))
  (check-equal? (calculate "Ans*6" #t 1/2) 3)
  (check-= (calculate "sin(30)") 0.5 1e-12)
  (check-= (calculate "cos(π)" #f) -1 1e-12)
  (check-= (calculate "asin(0.5)") 30 1e-12)
  (check-= (calculate "acos(0)" #f) (/ pi 2) 1e-12)
  (check-= (calculate "atan(1)") 45 1e-12)
  (check-= (calculate "tan(pi/4)" #f) 1 1e-12)
  (check-= (calculate "log10(1000)") 3 1e-12)
  (check-= (calculate "ln(e)") 1 1e-12)
  (check-= (calculate "exp(1)") (exp 1) 1e-12)
  (for ([s (list "1 garbage" "2(" "(2" "2)" "()" "3.14.15" "." "2/ " ""
                 "2e" "sin" "sin()" "foo(3)" "sin(2,3)" "4 5" "#lang racket"
                 "#reader foo" "(+ 2 3)" "2i" "Ans" "1/0" "inv(0)" "(-1)!"
                 "0.5!" "171!" "sqrt(-1)" "ln(0)" "log(-2)" "asin(-2)"
                 "acos(2)" "0^-1" "(-3)^.5" "exp(1000)" "1e99999999"
                 "1e309" "1e308*10" "2^2^30" "tan(-90)" "tan(270)"
                 (make-string 513 #\1) (make-string 51 #\-)
                 (string-append (make-string 49 #\() "1" (make-string 49 #\))))])
    (check-exn exn:fail:user? (λ () (calculate s)) s))
  (check-exn exn:fail:user? (λ () (calculate "tan(3*pi/2)" #f)))
  (check-exn exn:fail:user? (λ () (calculate "tan(-11*pi/2)" #f)))
  (check-true (positive? (calculate "tan(89.999999)")))
  (check-equal? (decimal-text 1/2) "0.5")
  (check-equal? (decimal-text 1/3) "0.333333333333")
  (check-equal? (decimal-text -0.0) "0")
  (check-equal? (decimal-text 1e-50) "1e-50"))
