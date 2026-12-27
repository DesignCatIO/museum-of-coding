(load "backend.lisp")
(asdf:load-system "lambda-stack")
(setf *read-eval* nil)
(lambda-stack::start)
