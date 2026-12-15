allprojects {
    repositories {
        google()
        mavenCentral()
    }
}

val newBuildDir: Directory =
    rootProject.layout.buildDirectory
        .dir("../../build")
        .get()
rootProject.layout.buildDirectory.value(newBuildDir)

subprojects {
    val newSubprojectBuildDir: Directory = newBuildDir.dir(project.name)
    project.layout.buildDirectory.value(newSubprojectBuildDir)
}
subprojects {
    afterEvaluate {
        if (project.name != "app") {
            project.tasks
                .withType(org.jetbrains.kotlin.gradle.tasks.KotlinCompile::class.java)
                .configureEach {
                    val javaTaskName = "${name.removeSuffix("Kotlin")}JavaWithJavac"
                    compilerOptions.jvmTarget.set(
                        project.provider {
                            val javaTarget = project.tasks
                                .withType(JavaCompile::class.java)
                                .findByName(javaTaskName)
                                ?.targetCompatibility
                                ?: "17"
                            org.jetbrains.kotlin.gradle.dsl.JvmTarget.fromTarget(javaTarget)
                        }
                    )
                }
        }
    }
}
subprojects {
    project.evaluationDependsOn(":app")
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
