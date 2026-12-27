;;; lambda-rpn-mode-test.el --- Interactive mode tests  -*- lexical-binding: t; -*-
(require 'ert)
(require 'lambda-rpn-mode)

(ert-deftest lambda-rpn-mode-keys ()
  (save-window-excursion
    (let ((buffer (progn (lambda-rpn) (current-buffer))))
      (unwind-protect
          (progn
            (execute-kbd-macro (kbd "3 RET 4 RET +"))
            (should (equal lambda-rpn-stack '(7.0)))
            (execute-kbd-macro (kbd "C-/"))
            (should (equal lambda-rpn-stack '(4.0 3.0)))
            (execute-kbd-macro (kbd "k 3 2 DEL 0 TAB TAB <backtab>"))
            (should (eq (button-get (button-at (point)) 'op) 'sin))
            (should (equal (overlay-start lambda-rpn--focus) (point)))
            (execute-kbd-macro (kbd "RET"))
            (should (< (abs (- (car lambda-rpn-stack) 0.5)) 1e-12))
            (should (= (point) lambda-rpn--input-pos))
            (execute-kbd-macro (kbd "<backtab>"))
            (should (eq (button-get (button-at (point)) 'op) 'enter))
            (execute-kbd-macro (kbd "TAB"))
            (should (= (point) lambda-rpn--input-pos))
            (should (eq (key-binding (kbd "C-g")) 'keyboard-quit)))
        (kill-buffer buffer)))))

(ert-deftest lambda-rpn-mode-two-buffers ()
  (save-window-excursion
    (let ((first (progn (lambda-rpn) (current-buffer))))
      (unwind-protect
          (progn
            (execute-kbd-macro (kbd "a 2 RET"))
            (lambda-rpn)
            (unwind-protect
                (progn
                  (execute-kbd-macro (kbd "3 RET"))
                  (should (eq lambda-rpn-angle 'deg))
                  (should (equal lambda-rpn-stack '(3.0))))
              (kill-buffer (current-buffer)))
            (switch-to-buffer first)
            (should (eq lambda-rpn-angle 'rad))
            (should (equal lambda-rpn-stack '(2.0))))
        (kill-buffer first)))))

;;; lambda-rpn-mode-test.el ends here
