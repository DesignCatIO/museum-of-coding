scalaVersion := "2.13.18"
libraryDependencies += "org.scala-lang.modules" %% "scala-swing" % "3.0.0"
name := "typed-worksheet"
scalacOptions ++= Seq("-deprecation", "-feature", "-unchecked")
Test / test := (Test / runMain).toTask(" worksheet.Checks").value

lazy val stage = taskKey[Unit]("Package the worksheet with its runtime libraries")
stage := {
  val lib = baseDirectory.value / "bin" / "lib"
  val jars = (Compile / packageBin).value +: (Runtime / externalDependencyClasspath).value.files
  IO.delete(lib)
  IO.createDirectory(lib)
  jars.foreach(jar => IO.copyFile(jar, lib / jar.getName))
}

Test / packageBin / packageOptions += Package.ManifestAttributes("Premain-Class" -> "worksheet.SwingChecks")
Test / packageBin / artifactPath := target.value / "swing-checks.jar"
