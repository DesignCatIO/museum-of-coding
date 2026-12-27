(ns tape.test-runner
  (:require [clojure.test :as test]
            [tape.engine-test]))

(defn -main []
  (let [{:keys [fail error]} (test/run-tests 'tape.engine-test)]
    (when (pos? (+ fail error)) (System/exit 1))))
