(ns tape.engine-test
  (:require [clojure.test :refer [deftest is are]]
            [tape.engine :as e]))

(defn value
  ([s] (value s :deg))
  ([s mode] (e/calculate (e/parse s) mode 42)))

(deftest arithmetic
  (are [s expected] (== expected (value s))
    "2+3*4" 14 "(2+3)*4" 20 "2^3^2" 512 "-2^2" -4
    "2^-3" 0.125 "1e-3*1000" 1 "-.5E+2" -50 "0!" 1 "5!" 120
    "square(sqrt(9))" 9 "inv(4)+1/4" 1/2 "Ans−3×2÷6" 41
    "(-2)^2" 4 "3!^2" 36 "fact(5)" 120 "+.5" 0.5)
  (is (= 1/3 (value "1/3")))
  (is (= "(* (+ 2 3) 4)" (e/prefix (e/parse "(2+3)*4")))))

(deftest science
  (are [s mode expected] (< (abs (- expected (value s mode))) 1e-12)
    "sin(30)" :deg 0.5 "cos(π)" :rad -1 "asin(.5)" :deg 30
    "tan(45)" :deg 1 "atan(1)" :deg 45 "acos(0)" :deg 90
    "asin(1)" :rad (/ Math/PI 2)
    "sin(1e308)" :deg (Math/sin (Math/toRadians -64.0))
    "log10(1000)" :rad 3 "ln(e)" :deg 1 "exp(ln(10))" :rad 10))

(deftest diagnostics
  (doseq [s ["" "1+1 trash" "1+2)" "((1)" "1..2" "." "*2" "2+" "1e"
             "(+ 1 2)" "2(3)" "1/0" "inv(0)" "0^-1" "sqrt(-1)" "(-1)^.5"
             "asin(1.2)" "acos(-2)" "ln(0)" "log(-3)" "(-2)!" "0.5!" "171!"
             "exp(900)" "1e999" "10^900" "1e308*10" "tan(90)" "tan(-270)" "tan(3600090)"
             "1e-999" "exp(-900)" "1e-200*1e-200" "1e-200/1e200" "10^-900"
             (apply str (repeat 257 "1")) (apply str (repeat 35 "-1^"))]]
    (is (thrown? clojure.lang.ExceptionInfo (value s)) s))
  (is (thrown? clojure.lang.ExceptionInfo (value "tan(3*pi/2)" :rad))))

(deftest formatting
  (are [s rendered] (= rendered (e/display (value s)))
    "-0.0" "0" "1/3" "1/3" "1e-10" "1e-10" "pi" "3.14159265359"
    "1.2e30" "1.2e30" "ln(e)" "1"))
