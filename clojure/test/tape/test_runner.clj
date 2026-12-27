(ns tape.test-runner
  (:require [clojure.test :as test]
            [tape.engine-test]
            [tape.model-test]))

(defn -main []
  (let [{:keys [fail error]} (test/run-tests 'tape.engine-test 'tape.model-test)]
    (when (pos? (+ fail error)) (System/exit 1))))
