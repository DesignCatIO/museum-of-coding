(ns tape.model
  (:require [tape.engine :as engine]))

(def initial
  {:input "" :mode :deg :show-prefix? true :ans 0 :tape []})

(defn- draft [state input]
  (assoc state :input input :committed? false :error nil
         :prefix (try (engine/prefix (engine/parse input))
                      (catch clojure.lang.ExceptionInfo _ nil))))

(defn- edit [{:keys [committed? input] :as state} offset length text]
  (let [fresh? (and committed? (= offset (count input)) (seq text))
        replacement (cond
                      (not fresh?) (str (subs input 0 offset) text
                                        (subs input (+ offset length)))
                      (re-matches #"[+*/^!×÷−-]" text) (str "Ans" text)
                      :else text)]
    (if (> (count replacement) engine/max-length)
      (assoc state :error "Limit input to 256 characters")
      (draft state replacement))))

(defn- commit-entry [{:keys [input mode ans tape] :as state}]
  (try
    (let [tree (engine/parse input)
          base (:base state ans)
          result (engine/calculate tree mode base)
          snapshot {:input input :mode mode :prefix (engine/prefix tree)
                    :value result :base base}]
      (-> state
          (dissoc :base)
          (assoc :ans result :committed? true :error nil
                 :tape (conj tape snapshot))))
    (catch clojure.lang.ExceptionInfo ex
      (assoc state :error (ex-message ex) :committed? false))))

(defn transition [state [action arg :as event]]
  (case action
    :edit (apply edit state (rest event))
    :clear (draft (dissoc state :base) "")
    :mode (assoc state :mode arg :error nil)
    :toggle-prefix (update state :show-prefix? not)
    :commit (commit-entry state)
    :recall (let [{:keys [input mode base]} (nth (:tape state) arg)]
              (draft (assoc state :mode mode :base base) input))))
