(asdf:defsystem "lambda-stack"
  :description "RPN calculator and numeric listener"
  :version "1.0.0"
  :depends-on ("mcclim-clx")
  :serial t
  :components ((:file "arithmetic")
               (:file "session")
               (:file "listener")))
