(in-package #:lambda-stack)

(defconstant +capacity+ 8)
(defstruct session
  (entry "") (mode :deg) stack history problem)

(defun record-result (session label result)
  (let ((value (checked result)))
    (push value (session-stack session))
    (setf (session-history session)
          (loop for record in (cons (cons label value) (session-history session))
                repeat +capacity+ collect record))))

(defun need (session count)
  (when (< (length (session-stack session)) count)
    (reject (if (= count 2) "Need two operands" "The stack is empty"))))

(defun edit-entry (session action)
  (let* ((text (session-entry session))
         (n (length text))
         (new (case action
                (:backspace (subseq text 0 (max 0 (1- n))))
                (:erase "")
                (:sign (if (and (plusp n) (char= (char text 0) #\-))
                           (subseq text 1)
                           (concatenate 'string "-" text)))
                (otherwise
                 (unless (find action "0123456789.") (reject "Use decimal digits"))
                 (when (and (char= action #\.) (find #\. text))
                   (reject "Only one decimal point"))
                 (concatenate 'string text (string action))))))
    (when (> (length new) +entry-limit+) (reject "Entry limit: 16 characters"))
    (setf (session-entry session) new)))

(defun operate (session action)
  (let ((pending (plusp (length (session-entry session)))))
    (when pending
      (record-result session :push (decimal-value (session-entry session)))
      (setf (session-entry session) ""))
    (case action
      (:enter (unless pending
                (need session 1)
                (record-result session :duplicate (first (session-stack session)))))
      (:drop (need session 1) (pop (session-stack session)))
      (:swap (need session 2)
             ;; The tail may still be shared by a previous state.
             (destructuring-bind (x y &rest rest) (session-stack session)
               (setf (session-stack session) (list* y x rest))))
      (:pi (record-result session action pi))
      (:e (record-result session action (exp 1d0)))
      ((:add :subtract :multiply :divide :power)
       (need session 2)
       (let ((x (pop (session-stack session))) (y (pop (session-stack session))))
         (record-result session action (binary-value action y x))))
      (otherwise
       (if (numberp action)
           (record-result session :recall action)
           (progn
             (need session 1)
             (record-result session action
                            (unary-value action (pop (session-stack session))
                                         (session-mode session)))))))
    (when (> (length (session-stack session)) +capacity+)
      (reject "Stack full — drop a value first"))))

(defun advance (old action)
  "Return a fresh session. Roll back the entire command on a calculation error."
  (let ((next (copy-session old)))
    (flet ((failed (message)
             (let ((saved (copy-session old)))
               (setf (session-problem saved) message)
               saved)))
      (handler-case
          (progn
            (setf (session-problem next) nil)
            (cond ((eq action :clear) (setf next (make-session :mode (session-mode old))))
                  ((member action '(:deg :rad)) (setf (session-mode next) action))
                  ((and (eq action :sign) (equal "" (session-entry next))
                        (session-stack next))
                   (operate next :negate))
                  ((or (characterp action) (member action '(:sign :backspace :erase)))
                   (edit-entry next action))
                  (t (operate next action)))
            next)
        (calc-error (condition) (failed (reason condition)))
        (arithmetic-error () (failed "Numeric result out of range"))))))
