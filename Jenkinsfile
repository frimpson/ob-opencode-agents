pipeline {
    agent any

    environment {
        SLACK_CHANNEL = '#ci-cd-notifications'
    }

    stages {
        stage('Checkout') {
            steps {
                checkout scm
            }
        }

        stage('Trigger Railway Deploy') {
            steps {
                script {
                    // Railway auto-deploys on GitHub push when connected.
                    // Optional: trigger explicit redeploy (add RAILWAY_API_TOKEN, RAILWAY_PROJECT_ID to Jenkins credentials).
                    def branch = env.GIT_BRANCH?.replaceAll('origin/', '') ?: 'dev'
                    def targetBranch = (branch == 'main') ? 'main' : (branch == 'release') ? 'release' : 'dev'
                    withEnv(["TARGET_BRANCH=${targetBranch}"]) {
                        sh './scripts/trigger-deploy.sh'
                    }
                }
            }
        }
    }
}
