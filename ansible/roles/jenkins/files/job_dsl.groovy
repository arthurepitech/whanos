import java.nio.file.*

def repoPath = Paths.get('/tmp/whanos')
def imagesPath = repoPath.resolve("images")
def availableLanguages = []

try {
    if (Files.exists(imagesPath) && Files.isDirectory(imagesPath)) {
        availableLanguages = Files.list(imagesPath)
            .filter { Files.isDirectory(it) }
            .map { it.fileName.toString() }
            .collect()
        println "Discovered languages: ${availableLanguages ?: 'None'}"
    } else {
        println "WARNING: Images directory not found at ${imagesPath}"
    }
} catch (IOException e) {
    println "ERROR: Failed to access images directory: ${e.message}"
}

// Create folders for organization
folder("Whanos Base Images") {
    description("Folder containing Whanos base and standalone image build jobs.")
}

folder("Projects") {
    description("Folder for individual project build and deployment jobs.")
}

// Generate jobs for building Whanos base images
availableLanguages.each { lang ->
    println "Generating jobs for: $lang"

    // Base image build job
    job("Whanos Base Images/build-$lang-base") {
        description("Builds the base Whanos image for $lang")
        steps {
            shell("""
                set -e
                echo "Building base image for $lang"
                docker build -t whanos-${lang}:base -f /tmp/whanos_repo/images/${lang}/Dockerfile.base .
            """.stripIndent())
        }
    }

    // Standalone image build job
    job("Whanos Base Images/build-$lang-standalone") {
        description("Builds the standalone Whanos image for $lang")
        steps {
            shell("""
                set -e
                echo "Building standalone image for $lang"
                docker build -t whanos-${lang}:standalone -f /tmp/whanos_repo/images/${lang}/Dockerfile.standalone .
            """.stripIndent())
        }
    }
}

// Job to build all base images
job("Whanos Base Images/Build All Base Images") {
    description("Builds all available Whanos base images")
    steps {
        availableLanguages.each { lang ->
            shell("""
                set -e
                echo "Building base image for $lang"
                docker build -t whanos-${lang}:base -f /tmp/whanos_repo/images/${lang}/Dockerfile.base .
            """.stripIndent())
        }
    }
}

// Job to create project-specific build and deployment jobs
job("link-project") {
    description("Creates a new project job based on a GitHub repository")
    parameters {
        stringParam("REPO", "", "GitHub repository in the format owner/repo")
        stringParam("PROJECT_NAME", "", "Name for the project job (lowercase only)")
    }
    steps {
        dsl {
            text('''
                job("Projects/$PROJECT_NAME") {
                    description("Build and deploy job for $PROJECT_NAME")
                    wrappers {
                        preBuildCleanup()
                    }
                    scm {
                        git {
                            remote {
                                github("$REPO", "ssh")
                                credentials('jenkins-ssh-key')
                            }
                            branches('*/main', '*/master')
                        }
                    }
                    triggers {
                        scm("H/5 * * * *")
                    }
                    steps {
                        shell("""
                            set -e
                            echo "Building and deploying project $PROJECT_NAME"
                            ./whanos.sh "$PROJECT_NAME"
                        """.stripIndent())
                    }
                }
            '''.stripIndent())
        }
    }
}
