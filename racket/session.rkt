#lang racket

(require "engine.rkt")
(provide (struct-out entry) (struct-out session) initial submit edited
         mode answer represented insertion)

(struct entry (expression value degrees?) #:transparent)
(struct session (history degrees? exact? committed? error) #:transparent)
(define initial (session '() #t #t #f #f))

(define (answer s)
  (and (pair? (session-history s)) (entry-value (first (session-history s)))))

(define (represented x prefer-exact?)
  (if (and prefer-exact? (exact? x)) (number->string x) (decimal-text x)))

(define (mode s option)
  (case option
    [(deg rad) (struct-copy session s [degrees? (eq? 'deg option)])]
    [(exact decimal) (struct-copy session s [exact? (eq? 'exact option)])]))

(define (edited s)
  (struct-copy session s [committed? #f] [error #f]))

(define (submit s expression)
  (with-handlers ([exn:fail:user?
                   (λ (e) (struct-copy session (edited s) [error (exn-message e)]))])
    (define result (calculate expression (session-degrees? s) (answer s)))
    (define record (entry expression result (session-degrees? s)))
    (define previous (session-history s))
    (struct-copy session s
                 [history (cons record (take previous (min 19 (length previous))))]
                 [committed? #t] [error #f])))

;; Compute a single replacement for the native editor's selected range.
;; A fresh keystroke after a run replaces the complete expression.
(define (insertion s text start end key)
  (define fresh? (session-committed? s))
  (define operator? (regexp-match? #px"^[+*/^!×÷−-]" key))
  (values (if fresh? 0 start)
          (if fresh? (string-length text) end)
          (cond
            [(equal? key "±")
             (cond [fresh? "-Ans"]
                   [(< start end) (string-append "-(" (substring text start end) ")")]
                   [else "-"])]
            [(and fresh? operator?) (string-append "Ans" key)]
            [else key])))
