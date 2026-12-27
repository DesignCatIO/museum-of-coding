(require :asdf)
(let ((root (uiop:pathname-directory-pathname *load-truename*)))
  (asdf:initialize-source-registry
   `(:source-registry (:directory ,root) (:tree ,(merge-pathnames ".build/source/" root))
     :ignore-inherited-configuration)))
(asdf:load-system "mcclim-clx")
