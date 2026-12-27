(ns tape.engine
  (:require [clojure.string :as str])
  (:import [java.math BigDecimal MathContext RoundingMode]))

(def max-length 256)
(defn- fail [message] (throw (ex-info message {})))

;; The syntax tree doubles as an immutable prefix representation. Only the
;; evaluator interprets these strings, including numbers and function names.
(def ^:private functions
  #{"sin" "cos" "tan" "asin" "acos" "atan" "ln" "log" "log10"
    "exp" "sqrt" "square" "inv" "fact"})
(def ^:private precedence {"+" 1 "-" 1 "*" 2 "/" 2 "^" 4 "!" 5})
(def ^:private decimal #"(?:\d+(?:\.\d*)?|\.\d+)(?:e[+-]?\d+)?")

(defn- tokenize [input]
  (when (> (count input) max-length) (fail "Limit input to 256 characters"))
  (-> input
      (.toLowerCase java.util.Locale/ROOT)
      (str/escape {\π "pi" \× "*" \÷ "/" \− "-"})
      (->> (re-seq #"(?:\d+(?:\.\d*)?|\.\d+)(?:e[+-]?\d+)?|[a-z]+\d*|\S"))))

(declare expression)

(defn- primary [[token & more] depth]
  (cond
    (nil? token) (fail "Expected an operand")
    (#{"+" "-"} token)
    (let [[arg remaining] (expression more 3 (inc depth))]
      [[token arg] remaining])

    (or (= token "(") (functions token))
    (let [call? (functions token)]
      (when (and call? (not= "(" (first more))) (fail "Expected ( after function"))
      (let [[arg remaining] (expression (if call? (next more) more) 0 (inc depth))]
        (when (not= ")" (first remaining)) (fail "Missing closing parenthesis"))
        [(if call? [token arg] arg) (next remaining)]))

    (or (#{"pi" "e" "ans"} token) (re-matches decimal token)) [token more]
    :else (fail "Unexpected token or missing operand")))

(defn- expression [tokens minimum depth]
  (when (> depth 32) (fail "Expression nested too deeply"))
  (loop [[left [op & more :as remaining]] (primary tokens depth)]
    (let [p (precedence op -1)]
      (cond
        (< p minimum) [left remaining]
        (= op "!") (recur [[op left] more])
        :else
        (let [[right tail] (expression more (if (= op "^") p (inc p)) (inc depth))]
          (recur [[op left right] tail]))))))

(defn parse [input]
  (let [[tree tail] (expression (tokenize input) 0 0)]
    (when (seq tail) (fail "Unexpected trailing input"))
    tree))

(defn prefix [tree]
  (if (vector? tree)
    (str "(" (str/join " " (map prefix tree)) ")")
    tree))

(defn- checked [x]
  (when (and (ratio? x)
             (some #(> (.bitLength (biginteger %)) 1024)
                   [(numerator x) (denominator x)]))
    (fail "Ratio exceeds precision limit"))
  (let [d (double x)]
    (cond
      (Double/isNaN d) (fail "Outside the real domain")
      (Double/isInfinite d) (fail "Numeric overflow")
      (and (double? x) (zero? d)) 0.0
      :else x)))

(defn- nonzero-result [x]
  (when (zero? x) (fail "Numeric underflow"))
  x)

(defn- divide [x y]
  (when (zero? y) (fail "Division by zero"))
  (if (zero? x) 0 (nonzero-result (/ x y))))

(defn- factorial [x]
  (when (or (neg? x) (ratio? x) (not= (double x) (Math/rint (double x))))
    (fail "Factorial needs a nonnegative integer"))
  (when (> x 170) (fail "Factorial limit is 170"))
  (reduce *' 1 (range 2 (inc (long x)))))

(defn- radians [x]
  ;; Floating rem can lose the entire remainder for large degree inputs.
  (Math/toRadians (if (double? x)
                    (Math/IEEEremainder x 360.0)
                    (double (rem x 360)))))

(defn- multiply [x y]
  (if (or (zero? x) (zero? y)) 0 (nonzero-result (*' x y))))

(defn- unary [op x mode]
  (let [d (double x)
        deg? (= :deg mode)
        inverse #(if deg? (Math/toDegrees %) %)]
    (case op
      "+" x
      "-" (-' x)
      "square" (multiply x x)
      "sqrt" (Math/sqrt d)
      "inv" (divide 1 x)
      ("fact" "!") (factorial x)
      ("ln" "log10" "log")
      (cond
        (not (pos? x)) (fail "Logarithms need a positive number")
        (= op "ln") (Math/log d)
        :else (Math/log10 d))
      "exp" (nonzero-result (Math/exp d))
      ("sin" "cos" "tan")
      (let [angle (if deg? (radians x) d)]
        (case op
          "sin" (Math/sin angle)
          "cos" (Math/cos angle)
          "tan" (if (<= (abs (Math/cos angle)) (max 1e-14 (* 2 (Math/ulp angle))))
                  (fail "Tangent undefined at a quarter-turn")
                  (Math/tan angle))))
      "asin" (inverse (Math/asin d))
      "acos" (inverse (Math/acos d))
      "atan" (inverse (Math/atan d)))))

(defn- binary [op x y]
  (case op
    "+" (+' x y)
    "-" (-' x y)
    "*" (multiply x y)
    "/" (divide x y)
    "^" (cond
          (and (zero? x) (neg? y)) (fail "Division by zero")
          (zero? x) (if (zero? y) 1 0)
          :else (nonzero-result (Math/pow (double x) (double y))))))

(defn- literal [token]
  (if (re-matches #"\d+" token)
    (bigint token)
    (let [x (Double/parseDouble token)]
      (if (re-find #"[1-9]" (first (str/split token #"e")))
        (nonzero-result x)
        x))))

(defn calculate [tree mode ans]
  (checked
   (if (vector? tree)
     (let [[op a b] tree
           x (calculate a mode ans)]
       (if b
         (binary op x (calculate b mode ans))
         (unary op x mode)))
     (case tree
       "pi" Math/PI
       "e" Math/E
       "ans" ans
       (literal tree)))))

(defn display [x]
  (if (and (rational? x) (<= (count (str x)) 16))
    (str x)
    (let [n (-> (BigDecimal/valueOf (double x))
                (.round (MathContext. 12 RoundingMode/HALF_EVEN))
                .stripTrailingZeros)
          exponent (- (.precision n) (.scale n) 1)]
      (if (<= -5 exponent 11)
        (.toPlainString n)
        (str (.toPlainString (.movePointLeft n exponent)) "e" exponent)))))
