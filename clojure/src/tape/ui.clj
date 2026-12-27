(ns tape.ui
  (:require [seesaw.core :as s]
            [tape.engine :as engine]
            [tape.model :as model])
  (:import [java.awt Color Dimension Font]
           [javax.swing AbstractAction BorderFactory DefaultListModel JList
            KeyStroke ListCellRenderer ListSelectionModel SwingConstants]
           [javax.swing.plaf.basic BasicButtonUI]
           [javax.swing.text DefaultEditorKit DocumentFilter]))

(def paper "#F5F5FB")
(def ink "#242144")
(def purple "#5541AD")
(def lavender "#E5E1F9")
(def muted "#666086")
(def white "#FFFFFF")
(def coral "#B74228")

(defn- font [size] (Font. Font/MONOSPACED Font/PLAIN size))
(defn- strong [size] (Font. Font/SANS_SERIF Font/BOLD size))
(defn- pad [v h] (BorderFactory/createEmptyBorder v h v h))

(defn- bind! [component key action]
  (.put (.getInputMap component) (KeyStroke/getKeyStroke key) key)
  (.put (.getActionMap component) key
        (proxy [AbstractAction] [] (actionPerformed [_] (action)))))

(defn- button [label bg fg size handler]
  (let [b (s/button :text label :font (strong size))]
    (.setUI b (BasicButtonUI.))
    (.setRequestFocusEnabled b false)
    (s/config! b :background bg :foreground fg)
    (.setContentAreaFilled b false)
    (.setOpaque b true)
    (letfn [(paint []
              (let [active (or (.hasFocus b) (.isPressed (.getModel b)))]
                (.setBorder b (BorderFactory/createLineBorder
                               (Color/decode (if active coral "#D0CBE5"))
                               (if active 3 1)))))]
      (paint)
      (s/listen b :focus-gained (fn [_] (paint)) :focus-lost (fn [_] (paint))
                :action (fn [_] (handler)))
      (.addChangeListener (.getModel b)
                          (reify javax.swing.event.ChangeListener
                            (stateChanged [_ _] (paint)))))
    b))

(defn- install-editor! [field state]
  ;; One filter handles keyboard input, paste and keypad edits. Update the
  ;; document first so a watch never tries to rewrite it during notification.
  (letfn [(edit! [fb offset length text attrs]
            (let [old @state
                  new (model/transition old [:edit offset length (or text "")])]
              (when-not (:error new)
                (if (and (:committed? old) (= offset (count (:input old))) (seq text))
                  (.replace fb 0 offset (:input new) attrs)
                  (.replace fb offset length text attrs)))
              (reset! state new)))]
    (.setDocumentFilter (.getDocument field)
      (proxy [DocumentFilter] []
        (insertString [fb offset text attrs] (edit! fb offset 0 text attrs))
        (remove [fb offset length] (edit! fb offset length "" nil))
        (replace [fb offset length text attrs] (edit! fb offset length text attrs))))))

(defn- sync-editor! [field input]
  (when (not= input (.getText field))
    (let [doc (.getDocument field)
          filter (.getDocumentFilter doc)]
      (try
        (.setDocumentFilter doc nil)
        (.setText field input)
        (finally (.setDocumentFilter doc filter))))))

(def keyspecs
  [["sin" "sin("] ["cos" "cos("] ["tan" "tan("]
   ["ln" "ln("] ["log₁₀" "log10("] ["exp" "exp("]
   ["asin" "asin("] ["acos" "acos("] ["atan" "atan("]
   ["x²" "square("] ["√x" "sqrt("] ["1/x" "inv("]
   ["("] [")"] ["7"] ["8"] ["9"] ["÷"]
   ["π"] ["e"] ["4"] ["5"] ["6"] ["×"]
   ["x!" "!"] ["xʸ" "^"] ["1"] ["2"] ["3"] ["−"]
   ["Ans"] ["⌫" :back] ["0"] ["."] ["=" :commit] ["+"]])

(defn- keypad [field state dispatch!]
  (letfn [(press! [key]
            (case key
              :commit (dispatch! [:commit])
              :back (.actionPerformed
                     (.get (.getActionMap field) DefaultEditorKit/deletePrevCharAction)
                     (java.awt.event.ActionEvent. field 0 "delete"))
              (let [arg (or (.getSelectedText field) (when (:committed? @state) "Ans"))]
                (.replaceSelection field (if (and arg (.endsWith key "(") (> (count key) 1))
                                           (str key arg ")") key))))
            (.requestFocusInWindow field))
          (make-key [[label key]]
            (let [[bg fg size] (cond
                                 (= "=" label) [purple white 22]
                                 (= "⌫" label) ["#FCE5DD" coral 18]
                                 (#{"+" "−" "×" "÷"} label) [lavender purple 22]
                                 (re-matches #"[0-9.]" label) [white ink 19]
                                 :else ["#EEECF8" ink 15])
                  b (button label bg fg size #(press! (or key label)))]
              (when key (.setToolTipText b (case key :commit "Enter" :back "Backspace" key)))
              b))]
    (s/grid-panel :rows 6 :columns 6 :hgap 6 :vgap 6 :background paper
                  :items (map make-key keyspecs))))

(defn- tape-renderer []
  (let [id (s/label :font (strong 12) :foreground purple)
        expr (s/label :font (font 14) :foreground ink)
        result (s/label :font (strong 18) :foreground ink :halign :right)
        row (s/border-panel :north id :center expr :south result :border (pad 8 14))]
    (reify ListCellRenderer
      (getListCellRendererComponent [_ _ item index selected _]
        (s/text! id (format "%02d   ·   %s" (inc index) (if (= :deg (:mode item)) "DEG" "RAD")))
        (s/text! expr (:input item))
        (s/text! result (str "=  " (engine/display (:value item))))
        (s/config! row :background (cond selected lavender (odd? index) paper :else white))
        row))))

(defn- tape-panel [entries heading dispatch!]
  (let [restore! #(when (>= (.getSelectedIndex entries) 0)
                    (dispatch! [:recall (.getSelectedIndex entries)]))
        scroll (s/scrollable entries :border (pad 0 0))]
    (doto entries
      (.setSelectionMode ListSelectionModel/SINGLE_SELECTION)
      (.setCellRenderer (tape-renderer))
      (.setFixedCellHeight 84)
      (.setFixedCellWidth 242))
    (s/listen entries :mouse-clicked
              (fn [event]
                (let [i (.locationToIndex entries (.getPoint event))]
                  (when (and (>= i 0) (.contains (.getCellBounds entries i i) (.getPoint event)))
                    (restore!)))))
    (bind! entries "ENTER" restore!)
    (s/border-panel :preferred-size [262 :by 500] :background white
                    :north heading :center scroll
                    :south (s/label :text "Select an entry to edit" :foreground muted
                                    :border (pad 13 16) :font (strong 12)))))

(defn window []
  (let [state (atom model/initial)
        field (s/text :font (font 19) :background white :foreground ink)
        dispatch! (fn [event]
                    (swap! state model/transition event)
                    (.requestFocusInWindow field))
        answer (s/label :halign :right :foreground ink :font (font 34))
        caption (s/label :font (strong 12) :foreground muted)
        prefix (s/text :editable? false :font (font 14) :foreground purple
                       :background paper :border (pad 0 0))
        toggle (s/checkbox :text "Prefix" :selected? true :font (strong 13)
                           :foreground ink :background paper)
        degrees (button "DEG" purple white 13 #(dispatch! [:mode :deg]))
        radians (button "RAD" lavender purple 13 #(dispatch! [:mode :rad]))
        history (DefaultListModel.)
        entries (JList. history)
        heading (s/label :font (strong 16) :border (pad 18 16) :foreground ink)
        bar (s/border-panel
             :background paper :hgap 14 :preferred-size [400 :by 32]
             :west (s/label :text "( λ )   Ratio" :font (strong 19) :foreground purple)
             :center toggle
             :east (s/grid-panel :rows 1 :columns 2 :hgap 3 :background paper
                                 :preferred-size [128 :by 32] :items [degrees radians]))
        editor (s/border-panel :background paper :hgap 6 :preferred-size [400 :by 40]
                               :center field
                               :east (doto (button "C" "#FCE5DD" coral 16 #(dispatch! [:clear]))
                                       (.setPreferredSize (Dimension. 52 40))
                                       (.setToolTipText "Clear input (Esc)")))
        display (s/border-panel
                 :background paper :vgap 6
                 :north (s/border-panel :background paper :north bar :south editor :vgap 14)
                 :center (s/border-panel :background paper :west caption :center answer
                                         :preferred-size [400 :by 48])
                 :south (doto prefix (.setPreferredSize (Dimension. 400 24))))
        panel (s/border-panel :north display :center (keypad field state dispatch!)
                              :border (pad 18 18) :background paper :vgap 14)
        frame (s/frame :title "Ratio — Scientific calculator" :on-close :dispose
                       :content (s/border-panel :center panel
                                                :east (tape-panel entries heading dispatch!))
                       :width 786 :height 534)]
    (letfn [(focus-border [focused]
              (.setBorder field (BorderFactory/createCompoundBorder
                                 (BorderFactory/createLineBorder
                                  (Color/decode (if focused purple muted)) 2)
                                 (pad 3 8))))
            (render! [{:keys [ans input error show-prefix? mode
                              tape committed?] :as current}]
              (sync-editor! field input)
              (s/text! caption (cond error "Error" committed? "=" :else "Ans"))
              (s/config! answer :text (or error (engine/display (:base current ans)))
                         :font (if error (strong 16) (font 34))
                         :foreground (if error coral ink))
              (s/text! prefix (if show-prefix? (or (:prefix current) "") ""))
              (.setCaretPosition prefix 0)
              (doseq [[b active?] [[degrees (= mode :deg)] [radians (= mode :rad)]]]
                (s/config! b :foreground (if active? white purple)
                           :background (if active? purple lavender)))
              (s/text! heading (str "Tape   [" (count tape) "]"))
              (when (< (.getSize history) (count tape))
                (.setCaretPosition field (count input))
                (.addElement history (peek tape))
                (.clearSelection entries)
                (.ensureIndexIsVisible entries (dec (count tape)))))]
      (.setMinimumSize frame (Dimension. 748 492))
      (.setLocationRelativeTo frame nil)
      (install-editor! field state)
      (s/listen toggle :action (fn [_] (dispatch! [:toggle-prefix])))
      (s/listen field :action (fn [_] (dispatch! [:commit]))
                :focus-gained (fn [_] (focus-border true))
                :focus-lost (fn [_] (focus-border false)))
      (bind! field "ESCAPE" #(dispatch! [:clear]))
      (bind! field "ctrl W" #(.dispose frame))
      (focus-border false)
      (add-watch state :paint (fn [_ _ _ current] (render! current)))
      (render! @state)
      (s/show! frame)
      (.requestFocusInWindow field)
      {:frame frame :field field :answer answer :prefix prefix :state state :entries entries})))

(defn -main []
  (s/invoke-now (window)))
