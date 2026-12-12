pipeline {
    // Étape 1 : agent global et variables d'environnement
    agent any

    environment {
        CONTAINER_ID   = ''                                   // ID du conteneur lancé (rempli au stage Run)
        SUM_PY_PATH    = "${WORKSPACE}\\sum.py"                // chemin vers sum.py
        DIR_PATH       = "${WORKSPACE}"                        // répertoire contenant le Dockerfile
        TEST_FILE_PATH = "${WORKSPACE}\\test_variables.txt"    // fichier des valeurs de test
        IMAGE_NAME     = 'sum-python-app'
        DOCKERHUB_CREDENTIALS_ID = 'dockerhub-credentials'     // credentials Jenkins (Username/Password)
    }

    stages {
        // Étape 2 : construction de l'image
        stage('Build') {
            steps {
                bat "docker build -t ${IMAGE_NAME} \"${DIR_PATH}\""
            }
        }

        // Étape 3 : lancement du conteneur et récupération de son ID
        stage('Run') {
            steps {
                script {
                    def output = bat(script: "@docker run -d ${IMAGE_NAME}", returnStdout: true)
                    def lines = output.split('\n')
                    CONTAINER_ID = lines[-1].trim()
                    echo "Conteneur démarré : ${CONTAINER_ID}"
                }
            }
        }

        // Étape 4 : tests de sum.py dans le conteneur
        stage('Test') {
            steps {
                script {
                    def testLines = readFile(TEST_FILE_PATH).split('\n')
                    for (line in testLines) {
                        line = line.trim()
                        if (!line) { continue }            // ignore les lignes vides

                        def vars = line.split(' ')
                        def arg1 = vars[0]
                        def arg2 = vars[1]
                        def expectedSum = vars[2].toFloat()

                        def output = bat(script: "@docker exec ${CONTAINER_ID} python /app/sum.py ${arg1} ${arg2}", returnStdout: true)
                        def result = output.split('\n')[-1].trim().toFloat()

                        if (result == expectedSum) {
                            echo "Test réussi : ${arg1} + ${arg2} = ${result}"
                        } else {
                            error "Test échoué : ${arg1} + ${arg2} = ${result} (attendu : ${expectedSum})"
                        }
                    }
                }
            }
        }

        // Étape 6 : publication sur DockerHub
        stage('Deploy') {
            steps {
                withCredentials([usernamePassword(credentialsId: DOCKERHUB_CREDENTIALS_ID,
                                                  usernameVariable: 'DOCKER_USER',
                                                  passwordVariable: 'DOCKER_PASS')]) {
                    bat 'echo %DOCKER_PASS%| docker login -u %DOCKER_USER% --password-stdin'
                    bat "docker tag ${IMAGE_NAME} %DOCKER_USER%/${IMAGE_NAME}:latest"
                    bat "docker push %DOCKER_USER%/${IMAGE_NAME}:latest"
                }
            }
        }
    }

    // Étape 5 : toujours arrêter et supprimer le conteneur
    post {
        always {
            script {
                if (CONTAINER_ID) {
                    bat "docker stop ${CONTAINER_ID}"
                    bat "docker rm ${CONTAINER_ID}"
                }
            }
            bat 'docker logout'
        }
    }
}
