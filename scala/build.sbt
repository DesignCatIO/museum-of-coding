scalaVersion := "2.13.18"
libraryDependencies += "org.scala-lang.modules" %% "scala-swing" % "3.0.0"
name := "typed-worksheet"
scalacOptions ++= Seq("-deprecation", "-feature", "-unchecked")
Test / test := (Test / runMain).toTask(" worksheet.Checks").value
