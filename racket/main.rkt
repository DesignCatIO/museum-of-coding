#lang racket/gui

(require "engine.rkt" "session.rkt" "surface.rkt")

(define state initial)
(define copied? #f)
(define page 0)
(define history-offset 0)
(define focused? #f)

(define (header dc w h key)
  (fill dc plum 0 0 w h)
  (fill dc gold 22 14 40 40 13)
  (label dc "λ" 22 33 30 plum sans 'bold #:center 40)
  (label dc "Lambda Lab" 75 34 24 "#FFFFFF" sans 'bold)
  (label dc "RACKET" 223 35 14 "#C8BCE8" mono)
  (define (pair x width first second l r active?)
    (fill dc "#483B69" x 14 (* 2 width) 40 10)
    (for ([action (list first second)] [text (list l r)]
          [enabled? (list active? (not active?))] [i (in-naturals)])
      (key action text (+ x 3 (* width i)) 17 (- width 6) 34
           (if enabled? "#FFFFFF" "#483B69")
           (if enabled? plum "#EAE4FA") 15)))
  (pair (- w 366) 70 'deg 'rad "DEG" "RAD" (session-degrees? state))
  (pair (- w 211) 94 'exact 'decimal "Exact" "Decimal" (session-exact? state)))

(define (expression-title dc w h _key)
  (fill dc "#FFFFFF" 0 0 w h)
  (label dc "Expression" 24 31 19 ink sans 'bold)
  (label dc "Shift + Enter for a new line" (- w 202) 31 14 muted))

(define (status dc w h _key)
  (define problem (session-error state))
  (define signal (cond [problem "#B02842"] [focused? violet] [else muted]))
  (fill dc "#FFFFFF" 0 0 w h)
  (fill dc signal 24 0 (- w 48) 2)
  (label dc (cond [problem problem]
                  [(session-committed? state) "Evaluated"]
                  [else "Enter to run"])
         24 24 15 signal sans 'bold)
  (fill dc "#DAD4E9" 0 (- h 1) w 1))

(define (current-text)
  (represented (answer state) (session-exact? state)))

(define (transcript dc w h key)
  (fill dc "#FCFBFF" 0 0 w h)
  (label dc "Interactions" 24 31 19 ink sans 'bold)
  (define result (answer state))
  (cond
    [result
     (key 'copy (if copied? "Copied" "Copy") (- w 101) 16 77 30 "#EBE6FA" violet 14)
     (define rows (session-history state))
     (define latest (car rows))
     (define (prompt row y)
       (label dc ">" 24 y 18 violet mono 'bold)
       (define text (string-normalize-spaces (entry-expression row)))
       (label dc (fit dc text (- w 129) 16) 45 y 16 muted mono)
       (label dc (if (entry-degrees? row) "DEG" "RAD") (- w 61) y 13 muted mono))
     (prompt latest 71)
     (define exact-mode? (and (session-exact? state) (exact? result)))
     (define str (current-text))
     (define size (if (> (string-length str) 12) 23 34))
     (define capacity (floor (/ (- w 90) (* size 68/100))))
     (define pages (ceiling (/ (string-length str) capacity)))
     (set! page (min page (sub1 pages)))
     (define start (* page capacity))
     (label dc (if exact-mode? "=" "≈") 23 113 23 violet mono 'bold)
     (label dc (substring str start (min (+ start capacity) (string-length str)))
            52 112 size ink mono 'bold)
     (cond
       [(> pages 1)
        (key 'previous "‹" 24 142 32 27 "#EBE6FA" violet 20)
        (label dc (format "~a / ~a" (add1 page) pages) 66 155 14 muted mono)
        (key 'next "›" 149 142 32 27 "#EBE6FA" violet 20)
        (label dc (string-append "≈ " (decimal-text result)) 195 155 14 muted mono)]
       [(and (exact? result) (not (integer? result)))
        (define alternate (represented result (not exact-mode?)))
        (label dc (if exact-mode? "≈" "=") 24 152 18 muted mono)
        (label dc (fit dc alternate (- w 76) 17) 52 152 17 muted mono)]
       [(not (exact? result)) (label dc "Approximate value" 52 152 15 muted)])
     (fill dc "#E0DCEF" 24 183 (- w 48) 1)
     (when (> (length rows) 1)
       (label dc "Previous" 24 210 15 muted sans 'bold)
       (define older (cdr rows))
       (when (> (length older) 1)
         (key 'newer "↑" (- w 94) 196 31 26 "#EBE6FA" violet)
         (key 'older "↓" (- w 55) 196 31 26 "#EBE6FA" violet))
       (for ([row (drop older history-offset)] [y (in-range 248 (- h 14) 37)])
         (define previous (represented (entry-value row) (session-exact? state)))
         (label dc (fit dc (string-normalize-spaces (entry-expression row)) (- (/ w 2) 30) 15)
                24 y 15 muted mono)
         (define exact-row? (and (session-exact? state) (exact? (entry-value row))))
         (label dc (fit dc (string-append (if exact-row? "= " "≈ ") previous)
                           (- (/ w 2) 27) 15) (/ w 2) y 15 violet mono)))]
    [else
     (label dc ">" 24 76 22 violet mono 'bold)
     (label dc "Run an expression to see its value." 50 76 16 muted)
     (label dc "Try  1/3 + 1/6" 50 112 17 violet mono)]))

;; Each row mixes language primitives on the left with a familiar number pad.
(define rows
  '((("sin" "sin(") ("cos" "cos(") ("tan" "tan(") "(" ")" ("⌫" erase) ("C" clear))
    (("asin" "asin(") ("acos" "acos(") ("atan" "atan(") "7" "8" "9" "÷")
    (("ln" "ln(") ("log₁₀" "log10(") ("exp" "exp(") "4" "5" "6" "×")
    (("x²" "^2") ("√x" "sqrt(") ("1/x" "inv(") "1" "2" "3" "−")
    ("π" "e" ("x!" "!") "0" "." "±" "+")
    (("xʸ" "^") "Ans" ("EE" "E") ("▶   Run" run))))

(define (keypad dc w h key)
  (fill dc pale 0 0 w h)
  (fill dc "#DAD4E9" 0 0 1 h)
  (label dc "Keypad" 21 31 19 ink sans 'bold)
  (define dx (/ (- w 32) 7))
  (define dy (/ (- h 67) 6))
  (for* ([(row r) (in-indexed rows)] [(item c) (in-indexed row)])
    (define-values (caption id) (if (pair? item) (apply values item) (values item item)))
    (define run? (eq? id 'run))
    (define function? (< c 3))
    (define-values (bg fg)
      (cond [run? (values violet "#FFFFFF")]
            [(memq id '(clear erase)) (values "#FFE0DE" "#A03746")]
            [function? (values "#E7E1F8" "#513591")]
            [(= c 6) (values gold plum)]
            [else (values "#FFFFFF" ink)]))
    (define x (+ 20 (round (* dx c))))
    (define y (+ 56 (round (* dy r))))
    (fill dc "#DAD5E5" x (+ 2 y) (- (round (* dx (if run? 4 1))) 8) (- (round dy) 10) 10)
    (key id caption x y (- (round (* dx (if run? 4 1))) 8) (- (round dy) 10)
         bg fg (cond [run? 20] [function? 17] [else 22]) sans 'bold 10)))

(define (redraw!)
  (for ([area (list top message interactions pad)]) (send area refresh)))

(define (editing!)
  (set! state (edited state))
  (set! copied? #f)
  (redraw!))

(define editor
  (new (class text%
         (define/augment (after-insert at len)
           (inner (void) after-insert at len)
           (editing!))
         (define/augment (after-delete at len)
           (inner (void) after-delete at len)
           (editing!))
         (super-new))))
(send editor set-max-undo-history 80)
(define font-delta (new style-delta%))
(send font-delta set-face mono)
(void (send font-delta set-delta 'change-size 24))
(send font-delta set-size-in-pixels-on #t)
(void (send font-delta set-delta-foreground (make-color 39 33 61)))
(send editor change-style font-delta)

(define (dispatch id)
  (set! copied? #f)
  (case id
    [(run)
     (set! state (submit state (send editor get-text)))
     (unless (session-error state) (set! page 0) (set! history-offset 0))]
    [(copy)
     (when (answer state)
       (send the-clipboard set-clipboard-string (current-text) 0)
       (set! copied? #t))]
    [(next) (set! page (add1 page))]
    [(previous) (set! page (max 0 (sub1 page)))]
    [(older) (set! history-offset (min (- (length (session-history state)) 2)
                                       (add1 history-offset)))]
    [(newer) (set! history-offset (max 0 (sub1 history-offset)))]
    [(deg rad exact decimal)
     (set! state (mode state id))
     (set! page 0)]
    [(clear) (send editor erase) (editing!)]
    [(erase)
     (if (= (send editor get-start-position) (send editor get-end-position))
         (send editor delete 'start 'back)
         (send editor delete))]
    [else
     (define-values (from to str)
       (insertion state (send editor get-text)
                  (send editor get-start-position) (send editor get-end-position) id))
     (send editor insert str from to)])
  (send input focus)
  (redraw!))

(define pad-codes
  (hash 'add "+" 'subtract "-" 'multiply "*" 'divide "/" 'decimal "."))
(define input%
  (class editor-canvas%
    (define/override (on-focus on?)
      (super on-focus on?)
      (set! focused? on?)
      (send message refresh))
    (define/override (on-event event)
      (when (send event button-down?) (editing!))
      (super on-event event))
    (define/override (on-char event)
      (define k (send event get-key-code))
      (define shift? (send event get-shift-down))
      (cond
        [(memq k '(release shift rshift control rcontrol menu meta alt capslock)) (void)]
        [(send event get-control-down)
         (case k
           [(#\a) (editing!) (send editor select-all)]
           [(#\c) (send editor copy)]
           [(#\x) (send editor cut)]
           [(#\v) (dispatch (send the-clipboard get-clipboard-string 0))]
           [(#\z) (send editor undo)]
           [(#\y) (send editor redo)]
           [(#\q) (send window show #f)]
           [else (super on-char event)])]
        [(memv k '(#\return #\newline numpad-enter)) (dispatch (if shift? "\n" 'run))]
        [(eqv? k #\=) (dispatch 'run)]
        [(memv k '(escape #\u001B)) (dispatch 'clear)]
        [(hash-has-key? pad-codes k) (dispatch (hash-ref pad-codes k))]
        [(and (symbol? k) (regexp-match? #rx"^numpad[0-9]$" (symbol->string k)))
         (dispatch (substring (symbol->string k) 6))]
        [(and (char? k) (char-graphic? k) (not (eqv? k #\rubout))) (dispatch (string k))]
        [else (editing!) (super on-char event)]))
    (super-new)))

(define window (new frame% [label "Lambda Lab · Racket"] [width 992] [height 580]))
(define top (new surface% [parent window] [min-height 68] [stretchable-height #f]
                 [paint header] [dispatch dispatch]))
(define body (new horizontal-panel% [parent window]))
(define left (new vertical-panel% [parent body] [min-width 390]))
(define title (new surface% [parent left] [min-height 56] [stretchable-height #f]
                   [paint expression-title] [dispatch dispatch]))
(define input (new input% [parent left] [editor editor] [min-height 78]
                   [stretchable-height #f] [vertical-inset 5] [horizontal-inset 24]
                   [style '(no-border no-hscroll hide-vscroll)]))
(define message (new surface% [parent left] [min-height 49] [stretchable-height #f]
                     [paint status] [dispatch dispatch]))
(define interactions
  (new surface% [parent left] [min-height 278] [paint transcript] [dispatch dispatch]
       [wheel (λ (d) (when (> (length (session-history state)) 2)
                       (dispatch (if (negative? d) 'newer 'older))))]))
(define pad (new surface% [parent body] [min-width 528] [paint keypad] [dispatch dispatch]))
(send window show #t)
(send input focus)
