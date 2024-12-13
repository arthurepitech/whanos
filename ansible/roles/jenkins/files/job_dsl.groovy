import java.io.File

// Logger to track actions
println("Initializing Whanos Job DSL")
def workspace = new File('/tmp/whanos')

if (!workspace.exists() || !workspace.isDirectory()) {
    println("ERROR: Workspace directory /tmp/whanos does not exist or is not a directory.")
    return
}

println("Workspace directory found: " + workspace.absolutePath)
def imagesDir = new File(workspace, "images")

def languages = []

if (imagesDir.exists() && imagesDir.isDirectory()) {
    def directories = imagesDir.listFiles().findAll { it.isDirectory() }
    languages = directories.collect { it.name }
    println("Available languages: " + languages)
} else {
    println("WARNING: Images directory not found or is not a directory, no languages available.")
}

// Create folder structure
folder("Whanos base images") {
    description("Whanos base images folder")
}

folder("Projects") {
    description("Projects folder")
}

// Create jobs for each language
languages.each { language ->
    println("Creating job for language: " + language)
    freeStyleJob("Whanos base images/whanos-$language") {
        steps {
            shell('''
                echo "Copying scripts to workspace"
                cp -r /tmp/whanos/scripts/install_dockercli.sh .
                chmod -R 777 install_dockercli.sh
                ls -la
                echo "Installing Docker CLI"
                sh -c "./install_dockercli.sh"
            ''')
            shell("docker build /tmp/whanos/images/$language -t whanos-$language -f /tmp/whanos/images/$language/Dockerfile.base")
        }
    }
}

// Job to build all base images
freeStyleJob("Whanos base images/Build all base images") {
    steps {
        shell('''
            echo "Copying scripts to workspace"
            cp -r /tmp/whanos/scripts/install_dockercli.sh .
            chmod -R 777 install_dockercli.sh
            ls -la
            echo "Installing Docker CLI"
            sh -c "./install_dockercli.sh"
        ''')
        languages.each { language ->
            shell("docker build /tmp/whanos/images/$language -t whanos-$language -f /tmp/whanos/images/$language/Dockerfile.base")
        }
    }
}

// Job to link a project repository
freeStyleJob("link-project") {
    parameters {
        stringParam("GITHUB_NAME", null, "GitHub repository owner/repo_name (e.g.: 'owner/repo')")
        stringParam("DISPLAY_NAME", null, "Display name for the job (MUST BE IN LOWERCASE)")
    }
    steps {
        dsl {
            text('''
                freeStyleJob("Projects/$DISPLAY_NAME") {
                    wrappers {
                        preBuildCleanup()
                    }
                    scm {
                        git {
                            remote {
                                github("$GITHUB_NAME", "ssh")
                                credentials('jenkins-ssh-key')
                            }
                        }
                    }
                    triggers {
                        scm('* * * * *')
                    }
                    wrappers {
                        preBuildCleanup()
                    }
                    steps {
                        shell('echo "Building project $JOB_BASE_NAME"')
                        shell('cp -r /tmp/whanos/* . && chmod -R 777 . && cd ./scripts && sh -c "./whanos.sh $JOB_BASE_NAME"')
                    }
                }
            ''')
        }
    }
}

println("Job DSL initialization complete.")
