import java.io.File

println("Initializing Whanos Job DSL")
def workspace = new File('/tmp/whanos')

if (!workspace.exists() || !workspace.isDirectory()) {
    println("ERROR: Workspace directory /tmp/whanos does not exist or is not a directory.")
    return
}

def imagesDir = new File(workspace, "images")
def languages = []

if (imagesDir.exists() && imagesDir.isDirectory()) {
    languages = imagesDir.listFiles()
        .findAll { it.isDirectory() }
        .collect { it.name }
        .sort()
    println("Available languages: " + languages)
} else {
    println("WARNING: Images directory not found at " + imagesDir.absolutePath)
}

folder("Whanos base images") {
    description("Whanos base images folder")
}

folder("Projects") {
    description("Projects folder")
}

languages.each { language ->
    println("Creating base image job: Whanos base images/whanos-${language}")
    freeStyleJob("Whanos base images/whanos-${language}") {
        steps {
            shell("/tmp/whanos/scripts/install_dockercli.sh")
            shell("docker build -t whanos-${language} - < /tmp/whanos/images/${language}/Dockerfile.base")
        }
    }
}

freeStyleJob("Whanos base images/Build all base images") {
    publishers {
        downstream(languages.collect { "Whanos base images/whanos-${it}" }.join(', '), 'SUCCESS')
    }
}

freeStyleJob("link-project") {
    parameters {
        stringParam("REPOSITORY_URL", "", "Git repository URL (SSH or HTTPS, e.g. git@github.com:owner/repo.git)")
        stringParam("DISPLAY_NAME", "", "Display name for the job (lowercase, alphanumeric and hyphens)")
    }
    steps {
        dsl {
            text('''
                freeStyleJob("Projects/${DISPLAY_NAME}") {
                    wrappers {
                        preBuildCleanup()
                    }
                    scm {
                        git {
                            remote {
                                url("${REPOSITORY_URL}")
                                credentials('jenkins-ssh-key')
                            }
                        }
                    }
                    triggers {
                        scm('* * * * *')
                    }
                    steps {
                        shell('echo "Building project $JOB_BASE_NAME"')
                        shell('/tmp/whanos/scripts/whanos.sh "$JOB_BASE_NAME" "$WORKSPACE"')
                    }
                }
            '''.stripIndent())
        }
    }
}

println("Job DSL initialization complete.")
