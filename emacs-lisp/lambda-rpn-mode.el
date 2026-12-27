;;; lambda-rpn-mode.el --- A live RPN calculator  -*- lexical-binding: t; -*-

;;; Code:

(require 'button)
(require 'face-remap)
(require 'lambda-rpn)

(defconst lambda-rpn--rows
  ;; Each key specifies label, command, shortcut, help, color and optional span.
  '((("sin" sin "s" "Sine" trig) ("cos" cos "c" "Cosine" trig)
     ("tan" tan "t" "Tangent" trig) ("asin" asin "S" "Inverse sine" inverse)
     ("acos" acos "C" "Inverse cosine" inverse) ("atan" atan "T" "Inverse tangent" inverse))
    (("x²" square "r" "Square") ("√x" sqrt "v" "Square root")
     ("y^x" pow "^" "Raise Y to X") ("1/x" inv "i" "Reciprocal")
     ("x!" fact "!" "Factorial") ("π" pi "p" "Push pi"))
    (("ln" ln "l" "Natural logarithm") ("log" log "L" "Base 10 logarithm")
     ("exp" exp "E" "Exponential") ("e" e "e" "Push Euler’s number")
     (nil angle "a" "Switch angle unit" trig 2))
    (("7" "7" "7" nil digit) ("8" "8" "8" nil digit) ("9" "9" "9" nil digit)
     ("÷" div "/" "Divide Y by X" op) ("swap" swap "x" "Exchange X and Y")
     ("drop" drop "d" "Remove X"))
    (("4" "4" "4" nil digit) ("5" "5" "5" nil digit) ("6" "6" "6" nil digit)
     ("×" mul "*" "Multiply" op) ("undo" undo "u" "Undo one change")
     ("clear" clear "k" "Clear stack and entry" danger))
    (("1" "1" "1" nil digit) ("2" "2" "2" nil digit) ("3" "3" "3" nil digit)
     ("−" sub "-" "Subtract X from Y" op) ("DEL" back "DEL" "Backspace")
     ("±" sign "_" "Change sign"))
    (("0" "0" "0" nil digit 2) ("." "." "." "Decimal point" digit)
     ("+" add "+" "Add" op) ("ENTER" enter "RET" "Push entry or duplicate X" enter 2))))

(defconst lambda-rpn--palette
  '((digit "#343748" "#ffffff") (op "#524238" "#ffd19a")
    (enter "#87e4cd" "#152b2d") (danger "#472f40" "#ffadbc")
    (trig "#203b41" "#8ce5d0") (inverse "#302e48" "#c7bcff")
    (nil "#282b39" "#d8d9ed")))

(defvar-local lambda-rpn--input-pos nil)
(defvar-local lambda-rpn--focus nil)

(defun lambda-rpn--line (gap)
  (insert (propertize "\n" 'line-spacing gap)))

(defun lambda-rpn--stack-row (index)
  (let* ((top (zerop index))
         (value (nth index lambda-rpn-stack))
         (text (propertize (if value (lambda-rpn-format value) "·")
                           'face (list :foreground (cond ((not value) "#797e97")
                                                         (top "#87e4cd") (t "#d8d9ed"))
                                       :height (if top 1.75 1.15)
                                       :weight (if top 'bold 'normal)))))
    (insert (propertize (format "   %s   %s" (1+ index) (nth index '("X" "Y" "Z" "T")))
                        'face (if top '(:foreground "#87e4cd" :weight bold)
                                '(:foreground "#a0a6c1")))
            (propertize " " 'display
                        `(space :align-to (- 56 (,(string-pixel-width text (current-buffer))))))
            text)
    (lambda-rpn--line (if top 12 4))))

(defun lambda-rpn--activate (button)
  (lambda-rpn--run (button-get button 'op)))

(defvar lambda-rpn--button-map
  (let ((map (make-sparse-keymap)))
    (define-key map [mouse-1] #'push-button)
    (define-key map [mouse-2] #'push-button)
    (define-key map (kbd "SPC") #'push-button)
    (define-key map (kbd "RET") #'push-button)
    map))

(defun lambda-rpn--key (spec)
  (pcase-let* ((`(,label ,op ,shortcut ,help ,kind ,span)
                (append spec (make-list (- 6 (length spec)) nil)))
               (title (or label (if (eq lambda-rpn-angle 'deg)
                                    "[DEG]   rad" "deg   [RAD]")))
               (padding (- (if span 17 8) (string-width title)))
               (colors (assq kind lambda-rpn--palette))
               (background (nth 1 colors)))
    (insert-text-button
     (concat (make-string (/ padding 2) ?\s) title
             (make-string (- padding (/ padding 2)) ?\s))
     'op op 'action #'lambda-rpn--activate 'keymap lambda-rpn--button-map
     'help-echo (format "%s  ·  %s" (or help label) shortcut)
     'face (list :background background :foreground (nth 2 colors)
                 :weight (if (memq kind '(digit op enter)) 'bold 'normal)
                 :box (list :line-width '(0 . 9) :color background))
     'mouse-face '(:background "#f5d6ab" :foreground "#171923"))))

(defun lambda-rpn--render ()
  (let ((inhibit-read-only t))
    (erase-buffer)
    (lambda-rpn--line 0)
    (dolist (index '(3 2 1 0)) (lambda-rpn--stack-row index))
    (let ((start (point)))
      (insert (propertize "   λ › " 'face '(:foreground "#ffd19a" :weight bold))
              lambda-rpn-entry)
      (setq lambda-rpn--input-pos (point))
      (insert (make-string (- 58 (current-column)) ?\s))
      (add-face-text-property start (point)
                              '(:background "#262938" :box (:line-width (0 . 7) :color "#262938"))
                              t))
    (lambda-rpn--line 10)
    (insert (if lambda-rpn-error
                (propertize (concat "   !  " lambda-rpn-error) 'face '(:foreground "#ffadbc"))
              (propertize "   RET push     TAB focus     u undo     k clear"
                          'face '(:foreground "#a0a6c1"))))
    (lambda-rpn--line 15)
    (dolist (row lambda-rpn--rows)
      (insert "   ")
      (dolist (spec row)
        (lambda-rpn--key spec)
        (insert " "))
      (lambda-rpn--line (if (eq row (nth 2 lambda-rpn--rows)) 24 14)))
    (goto-char lambda-rpn--input-pos)
    (when-let* ((window (get-buffer-window (current-buffer))))
      (set-window-start window (point-min)))
    (set-buffer-modified-p nil)
    (force-mode-line-update)))

(defun lambda-rpn--highlight ()
  (let ((button (button-at (point))))
    (if button
        (move-overlay lambda-rpn--focus (button-start button) (button-end button))
      (delete-overlay lambda-rpn--focus))))

(defun lambda-rpn--tab (&optional reverse)
  (interactive)
  (let ((target (if reverse
                    (if (= (point) lambda-rpn--input-pos)
                        (previous-button (point-max))
                      (previous-button (point)))
                  (next-button (point)))))
    (goto-char (if target (button-start target) lambda-rpn--input-pos))))

(defun lambda-rpn--backtab ()
  (interactive)
  (lambda-rpn--tab t))

(defun lambda-rpn--run (op)
  (lambda-rpn-step op)
  (lambda-rpn--render))

(defvar lambda-rpn-mode-map
  (let ((map (make-sparse-keymap)))
    (dolist (row lambda-rpn--rows)
      (dolist (spec row)
        (let ((op (nth 1 spec)))
          (define-key map (kbd (nth 2 spec))
                      (lambda () (interactive) (lambda-rpn--run op))))))
    (define-key map (kbd "TAB") #'lambda-rpn--tab)
    (define-key map [backtab] #'lambda-rpn--backtab)
    (define-key map (kbd "C-_") (lookup-key map "u"))
    (define-key map (kbd "C-/") (lookup-key map "u"))
    map))

(defun lambda-rpn--header ()
  (format "   λ  LAMBDA     /     Scientific RPN             %s"
          (upcase (symbol-name lambda-rpn-angle))))

(defun lambda-rpn--footer ()
  (format "   %%b    ·    %02d / %02d values    ·    RPN"
          (length lambda-rpn-stack) lambda-rpn-capacity))

(define-derived-mode lambda-rpn-mode special-mode "Lambda"
  "Scientific RPN.  Use TAB to visit keys, then RET to activate."
  (buffer-disable-undo)
  (setq-local truncate-lines t
              cursor-type '(bar . 3)
              header-line-format '(:eval (lambda-rpn--header))
              mode-line-format '(:eval (lambda-rpn--footer))
              lambda-rpn--focus (make-overlay 1 1))
  (overlay-put lambda-rpn--focus 'face '(:background "#ffd19a" :foreground "#181b26"))
  (face-remap-add-relative 'default :background "#171923" :foreground "#ffffff")
  (face-remap-add-relative 'header-line :background "#262938" :foreground "#87e4cd"
                           :weight 'bold :box '(:line-width (0 . 10) :color "#262938"))
  (dolist (face '(mode-line mode-line-inactive))
    (face-remap-add-relative face :background "#282b39" :foreground "#bcc2db"
                             :box '(:line-width (0 . 5) :color "#282b39")))
  (add-hook 'post-command-hook #'lambda-rpn--highlight nil t)
  (lambda-rpn--render))

;;;###autoload
(defun lambda-rpn ()
  "Open an independent calculator buffer."
  (interactive)
  (switch-to-buffer (generate-new-buffer "*Lambda*"))
  (lambda-rpn-mode))

(defun lambda-rpn-launch ()
  "Start the standalone graphical calculator."
  (unless (display-graphic-p)
    (error "Lambda needs graphical Emacs and a display"))
  (menu-bar-mode -1)
  (tool-bar-mode -1)
  (scroll-bar-mode -1)
  (set-fringe-mode 0)
  (set-cursor-color "#ffd19a")
  (set-frame-size nil 59 34)
  (lambda-rpn))

(provide 'lambda-rpn-mode)
;;; lambda-rpn-mode.el ends here
