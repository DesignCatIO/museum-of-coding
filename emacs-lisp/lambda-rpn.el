;;; lambda-rpn.el --- A buffer-local scientific stack  -*- lexical-binding: t; -*-

;; Version: 1.0
;; Package-Requires: ((emacs "29.1"))

;;; Commentary:
;; Stack values are floats, with X at the head.  Operations construct a new
;; list without changing the previous one, so a failed operation costs nothing.

;;; Code:

(defconst lambda-rpn-capacity 16)
(defconst lambda-rpn-entry-limit 18)
(defvar-local lambda-rpn-stack nil)
(defvar-local lambda-rpn-entry "")
(defvar-local lambda-rpn-angle 'deg)
(defvar-local lambda-rpn-error nil)
(defvar-local lambda-rpn--previous nil)

(defun lambda-rpn--checked (x)
  "Reject non-finite X and normalize zero."
  (cond ((not (< (abs x) 1.0e+INF)) (user-error "Overflow or invalid result"))
        ((zerop x) 0.0)
        (t x)))

(defun lambda-rpn-format (x)
  "Render X without reducing the precision used for calculations."
  (format "%.12g" (lambda-rpn--checked x)))

(defun lambda-rpn--factorial (x)
  (unless (and (<= 0 x) (= x (floor x)))
    (user-error "Factorial needs a whole number ≥ 0"))
  (when (> x 170) (user-error "Overflow above 170!"))
  (let ((value 1.0))
    (dotimes (index (truncate x))
      (setq value (* value (1+ index))))
    value))

(defun lambda-rpn--trig (op x)
  (if (eq lambda-rpn-angle 'rad)
      (progn
        (when (and (eq op 'tan) (< (abs (cos x)) 1e-14))
          (user-error "Tangent undefined at this angle"))
        (funcall op x))
    ;; Reduce the magnitude first to retain small negative angles.
    (let* ((magnitude (mod (abs x) 360.0))
           (degrees (if (< x 0) (- magnitude) magnitude)))
      (cond ((or (= magnitude 90) (= magnitude 270))
             (pcase op
               ('tan (user-error "Tangent undefined at this angle"))
               ('cos 0.0)
               ('sin (if (or (= degrees 90) (= degrees -270)) 1.0 -1.0))))
            ((or (zerop magnitude) (= magnitude 180))
             (if (eq op 'cos) (if (zerop magnitude) 1.0 -1.0) 0.0))
            (t (funcall op (* degrees (/ float-pi 180))))))))

(defun lambda-rpn--nonzero (result)
  "Reject a RESULT rounded to zero when the real result cannot be zero."
  (when (zerop result) (user-error "Underflow to zero"))
  result)

(defun lambda-rpn--unary (op x)
  (pcase op
    ('sign (- x))
    ('square (if (zerop x) 0.0 (lambda-rpn--nonzero (* x x))))
    ('sqrt (when (< x 0) (user-error "Square root needs x ≥ 0"))
           (sqrt x))
    ('inv (when (zerop x) (user-error "Cannot divide by zero"))
          (/ 1.0 x))
    ('fact (lambda-rpn--factorial x))
    ((or 'ln 'log)
     (unless (> x 0) (user-error "Logarithm needs x > 0"))
     (if (eq op 'ln) (log x) (log x 10)))
    ('exp (lambda-rpn--nonzero (exp x)))
    ((or 'sin 'cos 'tan) (lambda-rpn--trig op x))
    ((or 'asin 'acos 'atan)
     (when (and (not (eq op 'atan)) (> (abs x) 1))
       (user-error "Input must be between −1 and 1"))
     (* (funcall op x) (if (eq lambda-rpn-angle 'deg) (/ 180 float-pi) 1)))
    (_ (user-error "Unknown operation"))))

(defun lambda-rpn--binary (op y x)
  (pcase op
    ('add (+ y x))
    ('sub (- y x))
    ('mul (if (or (zerop y) (zerop x)) 0.0 (lambda-rpn--nonzero (* y x))))
    ('div (when (zerop x) (user-error "Cannot divide by zero"))
          (if (zerop y) 0.0 (lambda-rpn--nonzero (/ y x))))
    ('pow (when (and (zerop y) (<= x 0))
            (user-error "Zero needs a positive exponent"))
          (when (and (< y 0) (/= x (truncate x)))
            (user-error "Negative base needs integer power"))
          (if (zerop y) 0.0 (lambda-rpn--nonzero (expt y x))))))

(defun lambda-rpn--apply (op)
  "Return the proposed stack for OP, leaving the buffer state alone."
  (let* ((pending (not (equal lambda-rpn-entry "")))
         (stack (cond ((or (not pending) (eq op 'clear)) lambda-rpn-stack)
                      ((equal lambda-rpn-entry "-") (user-error "Enter digits first"))
                      (t (cons (lambda-rpn--checked
                                (float (string-to-number lambda-rpn-entry)))
                               lambda-rpn-stack))))
         (x (car stack)) (y (cadr stack)))
    (pcase op
      ('clear nil)
      ('pi (cons float-pi stack))
      ('e (cons (exp 1.0) stack))
      ('enter (unless x (user-error "Enter a number"))
              (if pending stack (cons x stack)))
      ((or 'swap 'add 'sub 'mul 'div 'pow)
       (unless y (user-error "Need two values"))
       (if (eq op 'swap)
           (cons y (cons x (cddr stack)))
         (cons (lambda-rpn--checked (lambda-rpn--binary op y x))
               (cddr stack))))
      (_ (unless x (user-error "Stack empty"))
         (if (eq op 'drop) (cdr stack)
           (cons (lambda-rpn--checked (lambda-rpn--unary op x)) (cdr stack)))))))

(defun lambda-rpn--edit (key)
  (let ((new (pcase key
               ('back (substring lambda-rpn-entry 0 (max 0 (1- (length lambda-rpn-entry)))))
               ('sign (if (string-prefix-p "-" lambda-rpn-entry)
                          (substring lambda-rpn-entry 1)
                        (concat "-" lambda-rpn-entry)))
               ("." (when (string-match-p "\\." lambda-rpn-entry)
                      (user-error "Only one decimal point"))
                (concat lambda-rpn-entry
                        (if (member lambda-rpn-entry '("" "-")) "0." ".")))
               ((pred stringp)
                (unless (string-match-p "\\`[0-9]\\'" key)
                  (user-error "Enter decimal digits"))
                (concat lambda-rpn-entry key)))))
    (when (> (length new) lambda-rpn-entry-limit)
      (user-error "Entry limit is %d characters" lambda-rpn-entry-limit))
    (setq lambda-rpn-entry new)))

(defun lambda-rpn-step (key)
  "Process one calculator KEY in this buffer, recording any diagnostic."
  (setq lambda-rpn-error nil)
  (condition-case err
      (cond
       ((or (stringp key) (eq key 'back)
            (and (eq key 'sign) (or (not lambda-rpn-stack)
                                     (not (equal lambda-rpn-entry "")))))
        (lambda-rpn--edit key))
       ((eq key 'angle)
        (setq lambda-rpn-angle (if (eq lambda-rpn-angle 'deg) 'rad 'deg)))
       ((eq key 'undo)
        (unless lambda-rpn--previous (user-error "Nothing to undo"))
        (setq lambda-rpn-stack (car lambda-rpn--previous)
              lambda-rpn-entry (cdr lambda-rpn--previous)
              lambda-rpn--previous nil))
       (t
        (let ((result (lambda-rpn--apply key)))
          (when (> (length result) lambda-rpn-capacity)
            (user-error "Stack full · drop a value"))
          (setq lambda-rpn--previous (cons lambda-rpn-stack lambda-rpn-entry)
                lambda-rpn-stack result
                lambda-rpn-entry ""))))
    (user-error (setq lambda-rpn-error (error-message-string err)))
    (arith-error (setq lambda-rpn-error "Arithmetic out of range"))))

(provide 'lambda-rpn)
;;; lambda-rpn.el ends here
