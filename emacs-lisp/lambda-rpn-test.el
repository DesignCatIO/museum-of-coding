;;; lambda-rpn-test.el --- Tests of stack behavior  -*- lexical-binding: t; -*-
(require 'ert)
(require 'lambda-rpn)

(defun lambda-rpn-test-keys (&rest keys)
  (dolist (key keys)
    (lambda-rpn-step key)
    (should-not lambda-rpn-error))
  lambda-rpn-stack)

(defun lambda-rpn-test-reject (op)
  (let ((stack lambda-rpn-stack)
        (entry lambda-rpn-entry))
    (lambda-rpn-step op)
    (should lambda-rpn-error)
    (should (equal lambda-rpn-stack stack))
    (should (equal lambda-rpn-entry entry))))

(ert-deftest lambda-rpn-examples ()
  (with-temp-buffer
    (should (equal (lambda-rpn-test-keys "2" 'enter "3" 'enter "4" 'mul 'add) '(14.0)))
    (should (equal (lambda-rpn-test-keys 'clear "7" 'enter "2" 'sub) '(5.0)))
    (should (equal (lambda-rpn-test-keys 'clear "2" 'enter "3" 'pow) '(8.0)))
    (should (equal (lambda-rpn-test-keys "2" 'swap 'div) '(0.25)))))

(ert-deftest lambda-rpn-undo ()
  (with-temp-buffer
    (should (equal (lambda-rpn-test-keys "3" 'enter "4" 'enter 'add) '(7.0)))
    (should (equal (lambda-rpn-test-keys 'undo) '(4.0 3.0)))
    (lambda-rpn-test-reject 'undo)
    (lambda-rpn-test-keys "5" 'mul 'undo)
    (should (equal lambda-rpn-entry "5"))
    (should (equal lambda-rpn-stack '(4.0 3.0)))))

(ert-deftest lambda-rpn-science ()
  (dolist (example '((("3" "0" sin) 0.5) (("." "5" asin) 30)
                     (("0" acos) 90) (("1" atan) 45) (("4" "5" tan) 1)
                     ((angle pi cos) -1) ((angle "1" asin) 1.5707963267948966)
                     (("1" "0" "0" "0" log) 3) ((e ln) 1)
                     (("1" exp) 2.718281828459045) (("0" fact) 1) (("5" fact) 120)
                     (("9" sqrt square inv) 0.1111111111111111)
                     (("2" sign enter "3" pow) -8)))
    (with-temp-buffer
      (let ((x (car (apply #'lambda-rpn-test-keys (car example)))))
        (should (< (abs (- x (cadr example))) 1e-12))))))

(ert-deftest lambda-rpn-errors ()
  (with-temp-buffer
    (lambda-rpn-test-reject 'add)
    (lambda-rpn-test-keys "1")
    (lambda-rpn-test-reject 'sub)
    (lambda-rpn-test-keys 'enter "0")
    (lambda-rpn-test-reject 'div)
    (lambda-rpn-test-keys 'back "2" 'div)
    (should (equal lambda-rpn-stack '(0.5)))
    (lambda-rpn-test-keys 'sign)
    (dolist (op '(sqrt ln log fact)) (lambda-rpn-test-reject op))
    (lambda-rpn-test-keys 'sign 'sqrt 'square)
    (should (< (abs (- (car lambda-rpn-stack) 0.5)) 1e-12)))
  (dolist (example '((("1" "." "1") fact asin acos) (("0" enter) inv log ln)
                     (("9" "0") tan) (("2" "7" "0" sign enter) tan)
                     ((angle pi "2" div) tan) (("0" enter "0") pow div)
                     (("2" sign enter "." "5") pow)
                     (("1" "7" "1") fact) (("1" "0" enter "3" "0" "9") pow)))
    (with-temp-buffer
      (apply #'lambda-rpn-test-keys (car example))
      (mapc #'lambda-rpn-test-reject (cdr example))))
  (with-temp-buffer
    (lambda-rpn-test-keys "2" 'enter "9" "9" "9")
    (lambda-rpn-test-reject 'exp)
    (should (equal (lambda-rpn-test-keys 'back 'back 'add) '(11.0)))))

(ert-deftest lambda-rpn-entry-and-stack ()
  (with-temp-buffer
    (lambda-rpn-test-reject "(kill-emacs)")
    (lambda-rpn-test-keys 'sign "." "3")
    (lambda-rpn-test-reject ".")
    (lambda-rpn-test-keys 'back "4" 'enter)
    (should (equal lambda-rpn-stack '(-0.4)))
    (dotimes (_ (1- lambda-rpn-capacity)) (lambda-rpn-test-keys 'enter))
    (lambda-rpn-test-reject 'enter)
    (lambda-rpn-test-keys "1" 'add 'drop)
    (should (= (length lambda-rpn-stack) (1- lambda-rpn-capacity)))
    (dotimes (_ lambda-rpn-entry-limit) (lambda-rpn-test-keys "2"))
    (lambda-rpn-test-reject "3")
    (lambda-rpn-test-keys 'clear)
    (should-not lambda-rpn-stack)
    (should (equal lambda-rpn-entry ""))))

(ert-deftest lambda-rpn-display ()
  (with-temp-buffer
    (lambda-rpn-test-keys "1" 'enter "3" 'div)
    (should (equal (lambda-rpn-format (car lambda-rpn-stack)) "0.333333333333"))
    (should (equal (lambda-rpn-test-keys "3" 'mul) '(1.0)))
    (should (equal (lambda-rpn-format -0.0) "0"))
    (should (string-match-p "e" (lambda-rpn-format 1e100)))))

(ert-deftest lambda-rpn-independent ()
  (with-temp-buffer
    (lambda-rpn-test-keys "2" 'enter 'angle "5")
    (with-temp-buffer
      (should (eq lambda-rpn-angle 'deg))
      (should-not lambda-rpn-stack)
      (lambda-rpn-test-reject 'undo)
      (lambda-rpn-test-keys "8" 'enter))
    (should (eq lambda-rpn-angle 'rad))
    (should (equal lambda-rpn-entry "5"))
    (should (equal lambda-rpn-stack '(2.0)))))
;;; lambda-rpn-test.el ends here
