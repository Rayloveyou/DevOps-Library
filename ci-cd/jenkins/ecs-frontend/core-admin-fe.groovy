/*
    Jenkinsfile for Worldcash Admin Dashboard Build
    Organisation : Bank of Hodlers
*/

pipeline {

    options {
        buildDiscarder(logRotator(numToKeepStr: '10'))
        ansiColor('xterm')
        timestamps()
    }

    agent {
        label {
            label "master"
            customWorkspace "/var/lib/jenkins/workspace/wc-admin-build/${env.BUILD_ID}/"
        }
    }

    environment {
        // AWS account details
        aws_account_id  = "984327465504"
        aws_default_region = "us-east-1"

        // App related information
        app_org = "${params.APP_ORG}"
        app_env = "${params.APP_ENV}" // prod / uat / dev
        app_service = "${params.APP_SERVICE}"
        // app_name = "${params.APP_NAME}"
        app_source_branch = "${params.APP_BRANCH}"
        build_env = ""

        // Jenkins credentials
        jenkins_codecommit_https_creds = "f3db67a0-e972-410e-b347-900df4f58509"
        jenkins_codecommit_ssh_creds = "github-ssh-credential"

        // ECS, ECR, and Docker variables
        ecr_url = "${aws_account_id}.dkr.ecr.${aws_default_region}.amazonaws.com"
        ecr_credentials = "ecr:${aws_default_region}:ecr-login-credentials"
        ecr_image = "${app_org}-${app_env}-${app_service}"
        ecr_image_tag = "${env.BUILD_ID}"
        docker_image = "${ecr_image}:${ecr_image_tag}"
        ecs_cluster = "WC-AdminDashboard"
        ecs_service = "${params.APP_SERVICE}"
    }

    stages {

        stage('Getting ready') {
            steps {
                script {
                    // currentBuild.displayName = "#${app_service}-${app_name}-${env.BUILD_ID}"
                    currentBuild.displayName = "#${app_service}-${env.BUILD_ID}"
                    if (params.APP_ENV == 'prod') {
                        build_env = "buildProd"
                    }else if (params.APP_ENV == 'uat') {
                        build_env = "buildUAT"
                    } else if (params.APP_ENV == 'qa') {
                        build_env = "buildQA"
                    } else if (params.APP_ENV == 'beta') {
                        build_env = "buildBeta"
                    } else if (params.APP_ENV == 'dev'){
                        build_env = "buildDev"
                    }
                }
            }
        }

        stage('Code checkout') {
            steps {
                script {
                    dir('code') {
                        git branch: "${app_source_branch}",
                            credentialsId: "${jenkins_codecommit_ssh_creds}",
                            url: 'git@github.com:Vauld/core-fe-admin.git'
                    }
                }
            }
        }

        stage('Docker build') {
            steps {
                script {
                    echo "Listing admin-fe directory:"
                    sh 'ls -la code'
        
                    echo "Running docker build:  ${docker_image} with argument ${build_env}"
                    sh 'pwd'
        
                    
                    sh "docker build -t ${docker_image} --progress=plain -f ./vauld-enterpriseadmin-frontend/Dockerfile ."
                    sh "docker image ls"
                }
            }
        }

        stage('Docker Push') {
            steps {
                script {
                    sh '''#!/bin/bash
                        docker image ls
                        echo ${aws_default_region}
                        echo ${docker_image}
                        echo ${ecr_url}
                        echo ${ecr_image_tag}
                        which aws

                        docker tag ${docker_image} ${ecr_url}/worldcash-prod-exchangeadmin:${ecr_image_tag}
                        aws ecr get-login-password --region ${aws_default_region} | docker login --username AWS --password-stdin ${ecr_url}
                        docker image ls
                        docker push ${ecr_url}/worldcash-prod-exchangeadmin:${ecr_image_tag}
                        docker system prune -a -f
                    '''
                }
            }
        }

        stage('Creating task definitions') {
            when { environment name: 'APP_ENV', value: 'prod' }
            agent { label 'master' }
            steps {
                sh '''#!/bin/bash
                    new_ecr_image=${ecr_url}/${ecr_image}:${ecr_image_tag}
                    echo "New Image : $new_ecr_image"

                    echo "Gathering old task definition"
                    old_taskdefinition=$(aws ecs describe-task-definition --task-definition ${ecr_image} --output json --region ${aws_default_region})
                    echo "$old_taskdefinition"

                    echo $old_taskdefinition | jq --arg new_ecr_image "$new_ecr_image" \
                        '.taskDefinition | del(.status,.compatibilities,.taskDefinitionArn,.requiresAttributes,.revision) | .containerDefinitions[].image = $new_ecr_image' > new_taskdefinition.json

                    taskdefinition_arn=$(echo $old_taskdefinition | jq -r '.taskDefinition.taskDefinitionArn' | rev | cut -d":" -f2- | rev )

                    echo "Registering new task definition"
                    aws ecs register-task-definition --family ${ecr_image} --cli-input-json file://new_taskdefinition.json --region ${aws_default_region} --output table
                    echo "${ecr_image} taskDefinition deployment completed."
                '''
            }
        }

        stage('Depl Vauld EnterpriseAdmin FE') {
            when { environment name: 'APP_ENV', value: 'prod' }
            agent { label 'master' }
            steps {
                sh '''#!/bin/bash
                    echo "Deploying Frontend service in ${app_org}-${app_env}"
                    ecs deploy ${ecs_cluster} ${ecs_service} -t ${ecr_image_tag} --region us-east-1 --timeout 1000 || true
                '''
            }
        }

    }
}