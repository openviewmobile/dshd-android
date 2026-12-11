pluginManagement {
  repositories {
    // Local builds default to CN mirrors; GitHub Actions stays on upstream.
    if (System.getenv("GITHUB_ACTIONS") != "true" && System.getenv("DSHD_CN_MIRRORS") != "0") {
      maven { url = uri("https://maven.aliyun.com/repository/google") }
      maven { url = uri("https://maven.aliyun.com/repository/central") }
      maven { url = uri("https://maven.aliyun.com/repository/gradle-plugin") }
    }
    google()
    mavenCentral()
    gradlePluginPortal()
  }
}

dependencyResolutionManagement {
  repositoriesMode.set(RepositoriesMode.FAIL_ON_PROJECT_REPOS)
  repositories {
    if (System.getenv("GITHUB_ACTIONS") != "true" && System.getenv("DSHD_CN_MIRRORS") != "0") {
      maven { url = uri("https://maven.aliyun.com/repository/google") }
      maven { url = uri("https://maven.aliyun.com/repository/central") }
    }
    google()
    mavenCentral()
  }
}

rootProject.name = "dshd-android"
include(":app")
