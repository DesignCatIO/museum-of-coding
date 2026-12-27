(in-package #:lambda-stack)

(defun ink (hex)
  (clim:make-rgb-color (/ (ldb (byte 8 16) hex) 255.0)
                       (/ (ldb (byte 8 8) hex) 255.0)
                       (/ (ldb (byte 8 0) hex) 255.0)))

(defparameter *shell* (ink #x1c3034))
(defparameter *well* (ink #x102225))
(defparameter *rail* (ink #x2c4649))
(defparameter *paper* (ink #xe8e5d2))
(defparameter *muted* (ink #xadc5bc))
(defparameter *mint* (ink #x99e5c4))
(defparameter *amber* (ink #xffbc65))
(defparameter *warning* (ink #xff9883))
(defparameter *probe* (equal "1" (uiop:getenv "LAMBDA_STACK_TEST")))

(clim:define-application-frame listener ()
  ((state :initform (make-session) :accessor state))
  (:panes (terminal :application :display-function 'paint
                    :width 840 :min-width 840 :max-width 840
                    :height 640 :min-height 640 :max-height 640
                    :background *shell* :foreground *paper*
                    :scroll-bars nil :borders nil :display-time :command-loop))
  (:layouts (default terminal))
  (:menu-bar
   (("Stack" :menu (("Enter / duplicate" :command (com-use :enter))
                    ("Drop" :command (com-use :drop))
                    ("Swap" :command (com-use :swap))
                    ("Clear all" :command (com-use :clear))))
    ("Angle" :menu (("Degrees" :command (com-use :deg))
                    ("Radians" :command (com-use :rad))))
    ("Session" :menu (("Clear entry" :command (com-use :erase))
                      ("Quit" :command com-quit))))))

(define-listener-command com-use ((action 't))
  (let ((frame clim:*application-frame*))
    (setf (state frame) (advance (state frame) action))))

(define-listener-command (com-quit :keystroke (#\q :control)) ()
  (clim:frame-exit clim:*application-frame*))

(clim:define-presentation-type output-number ())
(clim:define-presentation-type keycap ())

(clim:define-presentation-to-command-translator push-copy
    (output-number com-use listener :gesture :select :documentation "Push a copy")
    (object)
  (list object))

(clim:define-presentation-to-command-translator activate-key
    (keycap com-use listener :gesture :select :documentation "Apply")
    (object)
  (list object))

(loop for char across "0123456789."
      do (clim:add-keystroke-to-command-table 'listener char :command
                                             (list 'com-use char) :errorp nil))
(loop for (key action) in '((#\Return :enter) (#\Backspace :backspace)
                            (:kp-enter :enter) (:kp-decimal #\.)
                            (:kp-add :add) (:kp-subtract :subtract)
                            (:kp-multiply :multiply) (:kp-divide :divide)
                            (:kp-0 #\0) (:kp-1 #\1) (:kp-2 #\2) (:kp-3 #\3)
                            (:kp-4 #\4) (:kp-5 #\5) (:kp-6 #\6)
                            (:kp-7 #\7) (:kp-8 #\8) (:kp-9 #\9)
                            ;; CLX may report keypad navigation names with Num Lock on.
                            (:kp-insert #\0) (:kp-end #\1) (:kp-down #\2)
                            (:kp-next #\3) (:kp-page-down #\3) (:kp-left #\4)
                            (:kp-begin #\5) (:kp-right #\6) (:kp-home #\7)
                            (:kp-up #\8) (:kp-prior #\9) (:kp-page-up #\9)
                            (:kp-delete #\.)
                            (:escape :clear) ((#\u :control) :erase)
                            (#\+ :add) (#\- :subtract) (#\* :multiply)
                            (#\/ :divide) (#\^ :power) (#\! :factorial)
                            (#\n :sign) (#\d :drop) (#\s :swap)
                            (#\p :pi) (#\e :e) (#\r :rad) (#\g :deg))
      do (clim:add-keystroke-to-command-table 'listener key :command
                                             (list 'com-use action) :errorp nil))

(defun rect (pane x y w h color)
  (clim:draw-rectangle* pane x y (+ x w) (+ y h) :ink color :filled t))

(defun lettering (pane text x y size color &optional (align :left) (face :roman))
  (let ((style (clim:make-text-style :fix face size)))
    (when *probe*
      (multiple-value-bind (width height) (clim:text-size pane text :text-style style)
        (let ((left (- x (ecase align (:left 0) (:right width) (:center (/ width 2))))))
          (assert (and (<= 0 left (+ left width) 840)
                       (<= (/ height 2) y (- 640 (/ height 2)))) ()
                  "Label outside pane: ~S" text))))
    (clim:draw-text* pane text x y :text-style style :ink color
                     :align-x align :align-y :center)))

(defun keycap (pane action label x y width height fill color &optional (size 16))
  (when *probe*
    (multiple-value-bind (w h)
        (clim:text-size pane label :text-style (clim:make-text-style :fix :bold size))
      (assert (and (< w width) (< h height) (<= (+ x width) 840) (<= (+ y height) 640))
              () "Key too small for ~S" label)))
  (clim:with-output-as-presentation (pane action 'keycap)
    (rect pane x y width height fill)
    (lettering pane label (+ x (floor width 2)) (+ y (floor height 2))
               size color :center :bold)))

(defun presented-number (pane number x y color &optional (size 17))
  (clim:with-output-as-presentation (pane number 'output-number)
    (lettering pane (display-value number) x y size color :right :bold)))

(defun render-records (pane session)
  (rect pane 18 56 396 254 *well*)
  (rect pane 426 56 396 254 *well*)
  (lettering pane "TRANSCRIPT" 32 76 13 *mint* :left :bold)
  (lettering pane "click a value to push" 398 76 12 *muted* :right)
  (lettering pane "STACK" 440 76 13 *mint* :left :bold)
  (lettering pane (format nil "~D / ~D" (length (session-stack session)) +capacity+)
             806 76 13 *muted* :right)
  (rect pane 32 92 366 1 *rail*)
  (rect pane 440 92 366 1 *rail*)
  (rect pane 431 275 386 30 *rail*)
  (loop for i below +capacity+ for y downfrom 290 by 26
        for entry = (nth i (session-history session))
        for value = (nth i (session-stack session))
        do (lettering pane (if (zerop i) "X" (princ-to-string (1+ i)))
                      440 y 15 (if (zerop i) *amber* *muted*))
           (when value
             (presented-number pane value 806 y (if (zerop i) *amber* *paper*)
                               (if (zerop i) 20 16)))
           (when entry
             (lettering pane (format nil "(~(~A~))" (car entry)) 32 y 14 *muted*)
             (presented-number pane (cdr entry) 398 y *mint* 16)))
  (unless (session-history session)
    (lettering pane ";; Type a number, then press Enter." 32 111 14 *muted*)
    (lettering pane ";; Try    2  Enter  3  ^" 32 137 14 *muted*))
  (unless (session-stack session)
    (lettering pane "empty" 806 290 16 *muted* :right)))

(defun render-prompt (pane session)
  (let* ((entry (session-entry session))
         (problem (session-problem session))
         (color (if problem *warning* *mint*)))
    (rect pane 18 318 804 52 *well*)
    (rect pane 18 318 4 52 color)
    (lettering pane "λ>" 32 344 20 color :left :bold)
    (lettering pane (concatenate 'string entry "▏") 72 344 22 *paper*)
    (lettering pane (or problem "Enter pushes   ·   Backspace edits") 806 344
               13 (if problem *warning* *muted*) :right)))

(defun render-keyboard (pane)
  (lettering pane "ENTRY  /  ARITHMETIC" 18 392 13 *muted* :left :bold)
  (lettering pane "SCIENCE  /  INVERSE TRIG" 426 392 13 *muted* :left :bold)
  (loop for digit across "789 456 123  0. " for i from 0
        unless (char= digit #\Space)
          do (keycap pane digit (string digit) (+ 18 (* 101 (mod i 4)))
                     (+ 410 (* 43 (floor i 4))) 93 37 *paper* *well* 19))
  (keycap pane :sign "±" 18 539 93 37 *paper* *well* 19)
  (loop for (op label) in '((:divide "÷") (:multiply "×") (:subtract "−") (:add "+"))
        for y from 410 by 43 do (keycap pane op label 321 y 93 37 *mint* *well* 20))
  (loop for (op label) in '((:square "x²") (:sqrt "√x") (:inverse "1/x") (:power "y^x")
                            (:ln "ln") (:log "log10") (:exp "exp") (:factorial "x!")
                            (:sin "sin") (:cos "cos") (:tan "tan") (:pi "π")
                            (:asin "asin") (:acos "acos") (:atan "atan") (:e "e"))
        for i from 0 do
          (keycap pane op label (+ 426 (* 101 (mod i 4))) (+ 410 (* 43 (floor i 4)))
                  93 37 *rail* (if (<= 12 i 14) *mint* *paper*)))
  (keycap pane :clear "Clear" 18 586 93 38 *rail* *warning*)
  (keycap pane :backspace "⌫" 119 586 93 38 *rail* *paper* 19)
  (keycap pane :enter "Enter  ↵" 220 586 194 38 *amber* *well*)
  (keycap pane :drop "Drop" 426 586 194 38 *rail* *paper*)
  (keycap pane :swap "Swap" 628 586 194 38 *rail* *paper*))

(defun paint (frame pane)
  (let ((session (state frame)))
    (lettering pane "λ  STACK" 18 28 21 *mint* :left :bold)
    (lettering pane "RPN   /   Numeric listener" 158 28 15 *paper*)
    (lettering pane "ANGLE" 610 28 13 *muted* :left :bold)
    (loop for mode in '(:deg :rad) for x from 674 by 76
          for active = (eq mode (session-mode session))
          do (keycap pane mode (symbol-name mode) x 12 72 32
                     (if active *mint* *rail*) (if active *well* *paper*) 14))
    (render-records pane session)
    (render-prompt pane session)
    (render-keyboard pane)
    (when *probe*
      (format *error-output* "~&VIEW ~D ~D ~A ~S ~S ~A~%"
              (clim:bounding-rectangle-width pane) (clim:bounding-rectangle-height pane)
              (session-mode session) (session-entry session)
              (mapcar #'display-value (session-stack session)) (session-problem session))
      (finish-output *error-output*))))

(defun start ()
  (clim:run-frame-top-level
   (clim:make-application-frame 'listener :pretty-name "Lambda Stack")))
