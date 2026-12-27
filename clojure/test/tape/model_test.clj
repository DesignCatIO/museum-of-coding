(ns tape.model-test
  (:require [clojure.test :refer [deftest is]]
            [tape.model :as model]))

(defn perform [state & events] (reduce model/transition state events))

(deftest snapshots
  (let [first-answer (perform model/initial [:edit 0 0 "(2+3)*4"] [:commit])
        next-answer (perform first-answer [:recall 0] [:edit 3 1 "8"] [:commit])]
    (is (= [20 40] (mapv :value (:tape next-answer))))
    (is (= ["(* (+ 2 3) 4)" "(* (+ 2 8) 4)"] (mapv :prefix (:tape next-answer))))
    (is (= (first (:tape first-answer)) (first (:tape next-answer))))))

(deftest continuation
  (let [third (perform model/initial [:edit 0 0 "1/3"] [:commit])
        cont (perform third [:edit 3 0 "*"] [:edit 4 0 "3"] [:commit])]
    (is (= "Ans*3" (:input cont)))
    (is (= 1 (:ans cont)))
    (is (= 1 (:ans (perform cont [:mode :rad] [:recall 1] [:commit]))))
    (is (= :deg (:mode (perform cont [:mode :rad] [:recall 1]))))
    (is (= "4" (:input (perform cont [:edit 5 0 "4"]))))
    (is (= "2/3" (:input (perform third [:edit 0 1 "2"]))))
    (is (= 1/3 (:ans (perform third [:clear]))))
    (is (false? (:show-prefix? (perform cont [:toggle-prefix]))))))

(deftest recovery
  (let [state (atom (perform model/initial [:edit 0 0 "42"] [:commit]))]
    (doseq [bad ["1+" "sqrt(-3)" "1/0" "exp(710)"]]
      (swap! state perform [:clear] [:edit 0 0 bad] [:commit])
      (is (= 42 (:ans @state)))
      (is (= 1 (count (:tape @state))))
      (is (= bad (:input @state)))
      (is (seq (:error @state))))
    (swap! state perform [:edit 4 3 "0"] [:commit])
    (is (nil? (:error @state)))
    (is (== 1 (:ans @state)))))
