(ns tape.ui-test
  (:require [clojure.test :refer [deftest is run-tests]]
            [seesaw.core :as s]
            [tape.ui :as ui])
  (:import [java.awt Container]
           [javax.swing AbstractButton JLabel KeyStroke]))

(defn- controls [frame]
  (filter #(or (instance? AbstractButton %) (instance? JLabel %))
          (tree-seq #(instance? Container %) #(.getComponents %) frame)))

(defn- check-layout [frame]
  (.validate frame)
  (doseq [label (controls frame)
          :let [text (.getText label)]
          :when (seq text)]
    (is (= -1 (.canDisplayUpTo (.getFont label) text)) text)
    (is (<= (.width (.getPreferredSize label)) (.getWidth label)) text)
    (is (<= (.height (.getPreferredSize label)) (.getHeight label)) text)))

(defn- key! [widget key]
  (let [action (.get (.getInputMap widget) (KeyStroke/getKeyStroke key))]
    (.actionPerformed (.get (.getActionMap widget) action)
                      (java.awt.event.ActionEvent. widget 0 key))))

(defn- exercise! [{:keys [field state frame answer prefix entries]}]
  (let [buttons (into {} (for [b (controls frame) :when (instance? AbstractButton b)]
                           [(.getText b) b]))
        click! #(.doClick (get buttons %) 0)]
    (check-layout frame)
    (.setSize frame (.getMinimumSize frame))
    (doseq [k ["(" "2" "+" "3" ")" "×" "4" "="]] (click! k))
    (is (= "20" (.getText answer)))
    (is (= "(* (+ 2 3) 4)" (.getText prefix)))
    (.setSelectedIndex entries 0)
    (key! entries "ENTER")
    (.select field 3 4)
    (.replaceSelection field "8")
    (.postActionEvent field)
    (is (= [20 40] (mapv :value (:tape @state))))
    (click! "RAD")
    (is (= :rad (:mode @state)))
    (doseq [k ["1" "÷" "0" "="]] (click! k))
    (is (= "Division by zero" (.getText answer)))
    (is (= 40 (:ans @state)))
    (click! "⌫")
    (click! "2")
    (.postActionEvent field)
    (is (= "1/2" (.getText answer)))
    (click! "Prefix")
    (is (empty? (.getText prefix)))
    (key! field "ESCAPE")
    (is (empty? (.getText field)))
    (doseq [k ["cos" "π" ")" "="]] (click! k))
    (is (= "-1" (.getText answer)))
    (click! "C")
    (.replaceSelection field "-1.23456789123e-100")
    (.postActionEvent field)
    (check-layout frame)
    (is (= 5 (.getSize (.getModel entries))))
    (click! "+")
    (is (= "Ans+" (.getText field)))
    (key! field "ctrl W")
    (is (not (.isDisplayable frame)))))

(deftest swing-interactions
  (let [exercise (bound-fn []
                   (let [app (ui/window)]
                     (try (exercise! app)
                          (finally (.dispose (:frame app))))))]
    (s/invoke-now (exercise))))

(defn -main []
  (let [{:keys [fail error]} (run-tests 'tape.ui-test)]
    (when (pos? (+ fail error)) (System/exit 1))))
