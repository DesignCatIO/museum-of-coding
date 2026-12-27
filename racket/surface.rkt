#lang racket/gui

(provide surface% fill label fit ink plum violet gold pale muted mono sans)

(define ink "#27213D")
(define plum "#2F2450")
(define violet "#6544BC")
(define gold "#FFCE68")
(define pale "#F3F1F8")
(define muted "#675F79")
(define sans "Fira Sans")
(define mono "Fira Mono")

(define colors (make-hash))
(define (color hex)
  (hash-ref! colors hex
             (λ () (apply make-color
                          (for/list ([i '(1 3 5)])
                            (string->number (substring hex i (+ i 2)) 16))))))

(define (fill dc bg x y w h [radius 0])
  (send dc set-pen "black" 0 'transparent)
  (send dc set-brush (color bg) 'solid)
  (if (zero? radius)
      (send dc draw-rectangle x y w h)
      (send dc draw-rounded-rectangle x y w h radius)))

(define fonts (make-hash))
(define (style! dc size face weight)
  (send dc set-font
        (hash-ref! fonts (list size face weight)
                   (λ () (make-font #:size size #:size-in-pixels? #t
                                    #:face face #:weight weight)))))

(define (label dc str x center-y size [fg ink] [face sans] [weight 'normal]
               #:center [width #f])
  (style! dc size face weight)
  (define-values (w h _d _s) (send dc get-text-extent str))
  (when (and width (> w width))
    (eprintf "Label ~a exceeds key width (~a > ~a)\n" str w width))
  (send dc set-text-foreground (color fg))
  (send dc draw-text str (round (if width (+ x (/ (- width w) 2)) x))
        (round (- center-y (/ h 2)))))

(define (fit dc str limit size)
  (style! dc size mono 'normal)
  (define (fits? s) (define-values (w _h _d _s) (send dc get-text-extent s)) (<= w limit))
  (cond [(fits? str) str]
        [else
         (let loop ([start 0] [end (string-length str)])
           (define middle (quotient (+ start end) 2))
           (define prefix (string-append (substring str 0 middle) "…"))
           (cond [(= middle start) prefix]
                 [(fits? prefix) (loop middle end)]
                 [else (loop start middle)]))]))

;; Use the same rectangles for painting, hover feedback and click routing.
(struct target (id x y w h) #:transparent)
(define surface%
  (class canvas%
    (init-field paint dispatch [wheel void])
    (inherit get-dc get-client-size refresh set-cursor)
    (define hover #f)
    (define pressed #f)
    (define targets '())
    (define hand (make-object cursor% 'hand))
    (define/private (hit x y)
      (for/first ([r targets]
                  #:when (and (<= 0 (- x (target-x r)) (target-w r))
                              (<= 0 (- y (target-y r)) (target-h r))))
        (target-id r)))
    (define/override (on-event event)
      (define id (hit (send event get-x) (send event get-y)))
      (case (send event get-event-type)
        [(leave) (set! hover #f) (set! pressed #f)]
        [(left-down) (set! pressed id)]
        [(left-up)
         (when (and id (equal? id pressed)) (dispatch id))
         (set! pressed #f)]
        [else (set! hover id)])
      (set-cursor (and hover hand))
      (refresh))
    (define/override (on-char event)
      (case (send event get-key-code)
        [(wheel-up) (wheel -1)]
        [(wheel-down) (wheel 1)]))
    (define/override (on-paint)
      (define dc (get-dc))
      (define-values (w h) (get-client-size))
      (send dc set-smoothing 'aligned)
      (set! targets '())
      (define (key id caption x y width height bg fg
                   [size 16] [face sans] [weight 'bold] [radius 8])
        (set! targets (cons (target id x y width height) targets))
        (fill dc bg x y width height radius)
        (when (or (equal? id hover) (equal? id pressed))
          (send dc set-alpha (if (equal? id pressed) .21 .09))
          (fill dc ink x y width height radius)
          (send dc set-alpha 1))
        (label dc caption x (+ y (/ height 2)) size fg face weight #:center width))
      (paint dc w h key))
    (super-new [style '(no-focus no-autoclear)])))
