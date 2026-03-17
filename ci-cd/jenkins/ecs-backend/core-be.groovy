/*
 * Deployment pipeline for Backend API
 * Organisation: Vauld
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
            customWorkspace "/var/lib/jenkins/workspace/vauld-bank-backend-test/${env.BUILD_ID}/"
        }
    }

    environment {
        // AWS account details
        aws_account_id = "984327465504"
        aws_default_region = "us-east-1"
        
        // App related information
        app_org = "${params.APP_ORG}"
        app_env = "${params.APP_ENV}" // prod, uat, dev
        app_service = "${params.APP_SERVICE}"
        app_name = "${params.APP_NAME}" // backend
        app_source_branch = "${params.APP_BRANCH}"
        
        // Jenkins credentials
        jenkins_codecommit_https_creds = "github-https-credential"
        jenkins_codecommit_ssh_creds = "github-ssh-credential"

        // ECS, ECR and Docker variables
        ecr_url = "${aws_account_id}.dkr.ecr.${aws_default_region}.amazonaws.com"
        ecr_credentials = "ecr:${aws_default_region}:AWS_CodeCommit_Credentials"
        ecr_image = "${app_org}-${app_env}-${app_service}-${app_name}"
        ecr_image_tag = "${env.BUILD_ID}"
        docker_image = "${ecr_image}:${ecr_image_tag}"
        ecs_cluster = "${app_org}-${params.APP_ENV}-${app_service}-${app_name}".toString().toUpperCase()
        new_ecr_image = "${ecr_url}/${ecr_image}:${ecr_image_tag}"
    }

    stages {
        stage('Getting ready') {
            steps {
                script {
                    currentBuild.displayName = "#${app_service}-${app_name}-${env.BUILD_ID}"
                }
            }
        }

        stage('Version Bump') {
            steps {
                script {
                    withCredentials([string(credentialsId: '<JENKINS_GIT_USER>', variable: 'CI_TOKEN')]) {
                        sh """
                            curl -s -X POST -H "Accept: application/vnd.github.v3+json" \
                            -u <JENKINS_GIT_USER>:<GITHUB_PAT_TOKEN> \
                            https://api.github.com/repos/Vauld/core-be/actions/workflows/gracy.yml/dispatches \
                            -d '{"ref":"${app_source_branch}"}'
                        """
                        sleep(30)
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
                            url: 'git@github.com:Vauld/core-be.git'
                    }
                    sh "rm -rfv code/.git/; rm -rfv code/.DS_Store"
                }
            }
        }

        stage('Docker build') {
            steps {
                script {
                    sh "pwd"
                    echo "Running docker build: ${docker_image}"
                    sh "docker build -t ${docker_image} -f ./vauld-bank-backend/Dockerfile ."
                    sh "docker image ls"
                }
            }
        }

        stage('Docker Push to ECR') {
            steps {
                script {
                    sh '''#!/bin/bash
                        docker image ls
                        echo ${aws_default_region}
                        echo ${docker_image}
                        echo ${ecr_url}
                        echo ${ecr_image_tag}

                        docker tag ${docker_image} ${ecr_url}/vauld-prod-bank-be:${ecr_image_tag}

                        aws ecr get-login-password --region ${aws_default_region} | docker login --username AWS --password-stdin ${ecr_url}

                        docker image ls
                        docker push ${ecr_url}/vauld-prod-bank-be:${ecr_image_tag}
                    '''
                }
            }
        }

        stage('Deploy Vauld Bank BE') {
            parallel {
                stage('Bank BE') {
                    agent { label 'master' }
                    steps {
                        sh '''#!/bin/bash
                            echo "..............Gathering current task definition..............."
                            current_taskdefinition_arn=$(aws ecs describe-services --services ${ecr_image} --cluster ${ecs_cluster} --region ${aws_default_region} --query "services[:1].deployments[:1].taskDefinition" --output text)

                            echo "++++++++current task definition arn++++++++++"
                            echo "$current_taskdefinition_arn"
                            
                            current_task_def_detail=$(aws ecs describe-task-definition --task-definition ${current_taskdefinition_arn} --output json)
                            
                            echo "---------------current_task_def_detail-----------------------"
                            echo "$current_task_def_detail"
                            echo "Creating new task definition"
                            
                            echo "$current_task_def_detail" | jq --arg new_ecr_image "$new_ecr_image" '.taskDefinition | del(.status,.compatibilities,.taskDefinitionArn,.requiresAttributes,.revision,.registeredAt,.registeredBy)| .containerDefinitions[].image = $new_ecr_image' > new_taskdefinition.json
                            
                            echo "--------------------registering new task definition------------"
                            
                            new_registered_task_def=$(aws ecs register-task-definition --family ${ecr_image} --cli-input-json file://new_taskdefinition.json --region ${aws_default_region} --output json)
                            echo "+++++++++ new registered task++++++++++++++++"
                            new_registered_task_arn=$(jq -r '.taskDefinition| .taskDefinitionArn' <<< "${new_registered_task_def}")
                            echo "$new_registered_task_arn"

                            echo "--------------------updating the service with new task definition revision------------"
                            update_service_status=$(aws ecs update-service --service ${ecr_image} --cluster ${ecs_cluster} --task-definition ${new_registered_task_arn} --region ${aws_default_region} --output json)
                            echo "$update_service_status"
                        '''
                    }
                }
            }
        }

        stage('Deploy Vauld Bank CRONS') {
            parallel {
                stage('CRON LR-01') {
                    agent { label 'master' }
                    when {
                        allOf {
                            expression { env.APP_ENV == 'prod' || env.APP_ENV == 'dev' || env.APP_ENV == 'beta' || env.APP_ENV == 'qa' }
                            expression { env.CronEnabled == 'Yes' }
                        }
                    }
                    steps {
                        sh '''#!/bin/bash
                            echo "Deploying CronEnabled service in ${ecs_cluster}CRON"
                            
                            echo "..............Gathering current task definition_cron_lr01..............."
                            current_taskdefinition_arn_cron_lr01=$(aws ecs describe-services --services ${ecr_image}cron-lr01 --cluster ${ecs_cluster}CRON --region us-east-1 --query "services[:1].deployments[:1].taskDefinition" --output text)

                            echo "$current_taskdefinition_arn_cron_lr01"
                            echo "+++++++++++"
                            current_task_def_detail_cron_lr01=$(aws ecs describe-task-definition --task-definition ${current_taskdefinition_arn_cron_lr01} --output json)
                            
                            echo "---------------current_task_def_detail_cron_lr01-----------------------"
                            echo "Creating new task definition"
                            
                            echo "$current_task_def_detail_cron_lr01" | jq --arg new_ecr_image "$new_ecr_image" '.taskDefinition | del(.status,.compatibilities,.taskDefinitionArn,.requiresAttributes,.revision,.registeredAt,.registeredBy)| .containerDefinitions[].image = $new_ecr_image' > new_taskdefinition_cron_lr01.json
                            
                            echo "--------------------registering new task definition_cron_lr01------------"
                            
                            new_registered_task_def_cron_lr01=$(aws ecs register-task-definition --family ${ecr_image}cron-lr01 --cli-input-json file://new_taskdefinition_cron_lr01.json --region ${aws_default_region} --output json)
                            echo "+++++++++ new registered task++++++++++++++++"
                            new_registered_task_arn_cron_lr01=$(jq -r '.taskDefinition| .taskDefinitionArn' <<< "${new_registered_task_def_cron_lr01}")
                            echo "$new_registered_task_arn_cron_lr01"

                            echo "--------------------updating the service with new task definition revision_cron_lr01------------"
                            update_service_status_cronlr01=$(aws ecs update-service --service ${ecr_image}cron-lr01 --cluster ${ecs_cluster}CRON --task-definition ${new_registered_task_arn_cron_lr01} --region us-east-1 --output json)
                            echo "$update_service_status_cronlr01"

                            aws ecs wait services-stable --cluster ${ecs_cluster}CRON --services ${ecr_image}cron-lr01
                            echo "${ecr_image}cron-lr01 service is stable now"
                        '''
                    }
                }

                stage('CRON LR-02') {
                    agent { label 'master' }
                    when {
                        allOf {
                            expression { env.APP_ENV == 'prod' || env.APP_ENV == 'dev' || env.APP_ENV == 'beta' || env.APP_ENV == 'qa' }
                            expression { env.CronEnabled == 'Yes' }
                        }
                    }
                    steps {
                        sh '''#!/bin/bash
                            echo "Deploying CronEnabled service in ${ecs_cluster}CRON"
                            
                            echo "..............Gathering current task definition_cron_lr02..............."
                            current_taskdefinition_arn_cron_lr02=$(aws ecs describe-services --services ${ecr_image}cron-lr02 --cluster ${ecs_cluster}CRON --region us-east-1 --query "services[:1].deployments[:1].taskDefinition" --output text)

                            echo "+++++++++++"
                            current_task_def_detail_cron_lr02=$(aws ecs describe-task-definition --task-definition ${current_taskdefinition_arn_cron_lr02} --output json)
                            
                            echo "---------------current_task_def_detail_cron_lr02-----------------------"
                            echo "Creating new task definition"
                            
                            echo "$current_task_def_detail_cron_lr02" | jq --arg new_ecr_image "$new_ecr_image" '.taskDefinition | del(.status,.compatibilities,.taskDefinitionArn,.requiresAttributes,.revision,.registeredAt,.registeredBy)| .containerDefinitions[].image = $new_ecr_image' > new_taskdefinition_cron_lr02.json
                            
                            echo "--------------------registering new task definition------------"
                            
                            new_registered_task_def_cron_lr02=$(aws ecs register-task-definition --family ${ecr_image}cron-lr02 --cli-input-json file://new_taskdefinition_cron_lr02.json --region ${aws_default_region} --output json)
                            echo "+++++++++ new registered task++++++++++++++++"
                            new_registered_task_arn_cron_lr02=$(jq -r '.taskDefinition| .taskDefinitionArn' <<< "${new_registered_task_def_cron_lr02}")
                            echo "$new_registered_task_arn_cron_lr02"

                            echo "--------------------updating the service with new task definition revision------------"
                            update_service_status_cronlr02=$(aws ecs update-service --service ${ecr_image}cron-lr02 --cluster ${ecs_cluster}CRON --task-definition ${new_registered_task_arn_cron_lr02} --region us-east-1 --output json)
                            echo "$update_service_status_cronlr02"

                            aws ecs wait services-stable --cluster ${ecs_cluster}CRON --services ${ecr_image}cron-lr02
                            echo "${ecr_image}cron-lr02 service is stable now"
                        '''
                    }
                }

                stage('CRON LR-03') {
                    agent { label 'master' }
                    when {
                        allOf {
                            expression { env.APP_ENV == 'prod' || env.APP_ENV == 'dev' || env.APP_ENV == 'beta' || env.APP_ENV == 'qa' }
                            expression { env.CronEnabled == 'Yes' }
                        }
                    }
                    steps {
                        sh '''#!/bin/bash
                            echo "Deploying CronEnabled service in ${ecs_cluster}CRON"
                            
                            echo "..............Gathering current task definition..............."
                            current_taskdefinition_arn_cron_lr03=$(aws ecs describe-services --services ${ecr_image}cron-lr03 --cluster ${ecs_cluster}CRON --region us-east-1 --query "services[:1].deployments[:1].taskDefinition" --output text)

                            echo "+++++++++++"
                            current_task_def_detail_cron_lr03=$(aws ecs describe-task-definition --task-definition ${current_taskdefinition_arn_cron_lr03} --output json)
                            
                            echo "---------------current_task_def_detail_cron_lr03-----------------------"
                            echo "Creating new task definition"
                            
                            echo "$current_task_def_detail_cron_lr03" | jq --arg new_ecr_image "$new_ecr_image" '.taskDefinition | del(.status,.compatibilities,.taskDefinitionArn,.requiresAttributes,.revision,.registeredAt,.registeredBy)| .containerDefinitions[].image = $new_ecr_image' > new_taskdefinition_cron_lr03.json
                            
                            echo "--------------------registering new task definition------------"
                            
                            new_registered_task_def_cron_lr03=$(aws ecs register-task-definition --family ${ecr_image}cron-lr03 --cli-input-json file://new_taskdefinition_cron_lr03.json --region ${aws_default_region} --output json)
                            echo "+++++++++ new registered task++++++++++++++++"
                            new_registered_task_arn_cron_lr03=$(jq -r '.taskDefinition| .taskDefinitionArn' <<< "${new_registered_task_def_cron_lr03}")
                            echo "$new_registered_task_arn_cron_lr03"

                            echo "--------------------updating the service with new task definition revision------------"
                            update_service_status_cronlr03=$(aws ecs update-service --service ${ecr_image}cron-lr03 --cluster ${ecs_cluster}CRON --task-definition ${new_registered_task_arn_cron_lr03} --region us-east-1 --output json)
                            echo "$update_service_status_cronlr03"

                            aws ecs wait services-stable --cluster ${ecs_cluster}CRON --services ${ecr_image}cron-lr03
                            echo "${ecr_image}cron-lr03 service is stable now"
                        '''
                    }
                }

                stage('CRON BATCH-01') {
                    agent { label 'master' }
                    when {
                        allOf {
                            expression { env.APP_ENV == 'prod' || env.APP_ENV == 'dev' || env.APP_ENV == 'beta' || env.APP_ENV == 'qa' }
                            expression { env.CronEnabled == 'Yes' }
                        }
                    }
                    steps {
                        sh '''#!/bin/bash
                            echo "Deploying CronEnabled service in ${ecs_cluster}CRON"
                            
                            echo "..............Gathering current task definition..............."
                            current_taskdefinition_arn_cron_batch01=$(aws ecs describe-services --services ${ecr_image}cron-batch01 --cluster ${ecs_cluster}CRON --region us-east-1 --query "services[:1].deployments[:1].taskDefinition" --output text)

                            echo "------------------------------------"
                            current_task_def_detail_cron_batch01=$(aws ecs describe-task-definition --task-definition ${current_taskdefinition_arn_cron_batch01} --output json)
                            
                            echo "---------------current_task_def_detail_cron_batch01-----------------------"
                            echo "Creating new task definition"
                            
                            echo "$current_task_def_detail_cron_batch01" | jq --arg new_ecr_image "$new_ecr_image" '.taskDefinition | del(.status,.compatibilities,.taskDefinitionArn,.requiresAttributes,.revision,.registeredAt,.registeredBy)| .containerDefinitions[].image = $new_ecr_image' > new_taskdefinition_cron_batch01.json
                            
                            echo "--------------------registering new task definition------------"
                            
                            new_registered_task_def_cron_batch01=$(aws ecs register-task-definition --family ${ecr_image}cron-batch01 --cli-input-json file://new_taskdefinition_cron_batch01.json --region ${aws_default_region} --output json)
                            echo "------------- new registered task----------------"
                            new_registered_task_arn_cron_batch01=$(jq -r '.taskDefinition| .taskDefinitionArn' <<< "${new_registered_task_def_cron_batch01}")
                            echo "$new_registered_task_arn_cron_batch01"

                            echo "--------------------updating the service with new task definition revision------------"
                            update_service_status_cronbatch01=$(aws ecs update-service --service ${ecr_image}cron-batch01 --cluster ${ecs_cluster}CRON --task-definition ${new_registered_task_arn_cron_batch01} --region us-east-1 --output json)
                            echo "$update_service_status_cronbatch01"

                            aws ecs wait services-stable --cluster ${ecs_cluster}CRON --services ${ecr_image}cron-batch01
                            echo "${ecr_image}cron-batch01 service is stable now"
                        '''
                    }
                }

                stage('CRON BATCH-02') {
                    agent { label 'master' }
                    when {
                        allOf {
                            expression { env.APP_ENV == 'prod' || env.APP_ENV == 'dev' || env.APP_ENV == 'beta' || env.APP_ENV == 'qa' }
                            expression { env.CronEnabled == 'Yes' }
                        }
                    }
                    steps {
                        sh '''#!/bin/bash
                            echo "Deploying CronEnabled service in ${ecs_cluster}CRON"
                            
                            echo "..............Gathering current task definition..............."
                            current_taskdefinition_arn_cron_batch02=$(aws ecs describe-services --services ${ecr_image}cron-batch02 --cluster ${ecs_cluster}CRON --region us-east-1 --query "services[:1].deployments[:1].taskDefinition" --output text)

                            echo "------------------------------------"
                            current_task_def_detail_cron_batch02=$(aws ecs describe-task-definition --task-definition ${current_taskdefinition_arn_cron_batch02} --output json)
                            
                            echo "---------------current_task_def_detail_cron_batch02-----------------------"
                            echo "Creating new task definition"
                            
                            echo "$current_task_def_detail_cron_batch02" | jq --arg new_ecr_image "$new_ecr_image" '.taskDefinition | del(.status,.compatibilities,.taskDefinitionArn,.requiresAttributes,.revision,.registeredAt,.registeredBy)| .containerDefinitions[].image = $new_ecr_image' > new_taskdefinition_cron_batch02.json
                            
                            echo "--------------------registering new task definition------------"
                            
                            new_registered_task_def_cron_batch02=$(aws ecs register-task-definition --family ${ecr_image}cron-batch02 --cli-input-json file://new_taskdefinition_cron_batch02.json --region ${aws_default_region} --output json)
                            echo "------------- new registered task----------------"
                            new_registered_task_arn_cron_batch02=$(jq -r '.taskDefinition| .taskDefinitionArn' <<< "${new_registered_task_def_cron_batch02}")
                            echo "$new_registered_task_arn_cron_batch02"

                            echo "--------------------updating the service with new task definition revision------------"
                            update_service_status_cronbatch02=$(aws ecs update-service --service ${ecr_image}cron-batch02 --cluster ${ecs_cluster}CRON --task-definition ${new_registered_task_arn_cron_batch02} --region us-east-1 --output json)
                            echo "$update_service_status_cronbatch02"

                            aws ecs wait services-stable --cluster ${ecs_cluster}CRON --services ${ecr_image}cron-batch02
                            echo "${ecr_image}cron-batch02 service is stable now"
                        '''
                    }
                }

                stage('CRON QC-01') {
                    agent { label 'master' }
                    when {
                        allOf {
                            expression { env.APP_ENV == 'prod' || env.APP_ENV == 'dev' || env.APP_ENV == 'beta' || env.APP_ENV == 'qa' }
                            expression { env.CronEnabled == 'Yes' }
                        }
                    }
                    steps {
                        sh '''#!/bin/bash
                            echo "Deploying CronEnabled service in ${ecs_cluster}CRON"
                            
                            echo "..............Gathering current task definition..............."
                            current_taskdefinition_arn_cron_qc01=$(aws ecs describe-services --services ${ecr_image}cron-qc01 --cluster ${ecs_cluster}CRON --region us-east-1 --query "services[:1].deployments[:1].taskDefinition" --output text)

                            echo "------------------------------------"
                            current_task_def_detail_cron_qc01=$(aws ecs describe-task-definition --task-definition ${current_taskdefinition_arn_cron_qc01} --output json)
                            
                            echo "---------------current_task_def_detail_cron_qc01-----------------------"
                            echo "Creating new task definition"
                            
                            echo "$current_task_def_detail_cron_qc01" | jq --arg new_ecr_image "$new_ecr_image" '.taskDefinition | del(.status,.compatibilities,.taskDefinitionArn,.requiresAttributes,.revision,.registeredAt,.registeredBy)| .containerDefinitions[].image = $new_ecr_image' > new_taskdefinition_cron_qc01.json
                            
                            echo "--------------------registering new task definition------------"
                            
                            new_registered_task_def_cron_qc01=$(aws ecs register-task-definition --family ${ecr_image}cron-qc01 --cli-input-json file://new_taskdefinition_cron_qc01.json --region ${aws_default_region} --output json)
                            echo "------------- new registered task----------------"
                            new_registered_task_arn_cron_qc01=$(jq -r '.taskDefinition| .taskDefinitionArn' <<< "${new_registered_task_def_cron_qc01}")
                            echo "$new_registered_task_arn_cron_qc01"

                            echo "--------------------updating the service with new task definition revision------------"
                            update_service_status_cronqc01=$(aws ecs update-service --service ${ecr_image}cron-qc01 --cluster ${ecs_cluster}CRON --task-definition ${new_registered_task_arn_cron_qc01} --region us-east-1 --output json)
                            echo "$update_service_status_cronqc01"

                            aws ecs wait services-stable --cluster ${ecs_cluster}CRON --services ${ecr_image}cron-qc01
                            echo "${ecr_image}cron-qc01 service is stable now"
                        '''
                    }
                }

                stage('CRON QC-02') {
                    agent { label 'master' }
                    when {
                        allOf {
                            expression { env.APP_ENV == 'prod' || env.APP_ENV == 'dev' || env.APP_ENV == 'beta' || env.APP_ENV == 'qa' }
                            expression { env.CronEnabled == 'Yes' }
                        }
                    }
                    steps {
                        sh '''#!/bin/bash
                            echo "Deploying CronEnabled service in ${ecs_cluster}CRON"
                            
                            echo "..............Gathering current task definition..............."
                            current_taskdefinition_arn_cron_qc02=$(aws ecs describe-services --services ${ecr_image}cron-qc02 --cluster ${ecs_cluster}CRON --region us-east-1 --query "services[:1].deployments[:1].taskDefinition" --output text)

                            echo "------------------------------------"
                            current_task_def_detail_cron_qc02=$(aws ecs describe-task-definition --task-definition ${current_taskdefinition_arn_cron_qc02} --output json)
                            
                            echo "---------------current_task_def_detail_cron_qc02-----------------------"
                            echo "Creating new task definition"
                            
                            echo "$current_task_def_detail_cron_qc02" | jq --arg new_ecr_image "$new_ecr_image" '.taskDefinition | del(.status,.compatibilities,.taskDefinitionArn,.requiresAttributes,.revision,.registeredAt,.registeredBy)| .containerDefinitions[].image = $new_ecr_image' > new_taskdefinition_cron_qc02.json
                            
                            echo "--------------------registering new task definition------------"
                            
                            new_registered_task_def_cron_qc02=$(aws ecs register-task-definition --family ${ecr_image}cron-qc02 --cli-input-json file://new_taskdefinition_cron_qc02.json --region ${aws_default_region} --output json)
                            echo "------------- new registered task----------------"
                            new_registered_task_arn_cron_qc02=$(jq -r '.taskDefinition| .taskDefinitionArn' <<< "${new_registered_task_def_cron_qc02}")
                            echo "$new_registered_task_arn_cron_qc02"

                            echo "--------------------updating the service with new task definition revision------------"
                            update_service_status_cronqc02=$(aws ecs update-service --service ${ecr_image}cron-qc02 --cluster ${ecs_cluster}CRON --task-definition ${new_registered_task_arn_cron_qc02} --region us-east-1 --output json)
                            echo "$update_service_status_cronqc02"

                            aws ecs wait services-stable --cluster ${ecs_cluster}CRON --services ${ecr_image}cron-qc02
                            echo "${ecr_image}cron-qc02 service is stable now"
                        '''
                    }
                }

                stage('CRON QC-03') {
                    agent { label 'master' }
                    when {
                        allOf {
                            expression { env.APP_ENV == 'prod' || env.APP_ENV == 'dev' || env.APP_ENV == 'beta' || env.APP_ENV == 'qa' }
                            expression { env.CronEnabled == 'Yes' }
                        }
                    }
                    steps {
                        sh '''#!/bin/bash
                            echo "Deploying CronEnabled service in ${ecs_cluster}CRON"
                            
                            echo "..............Gathering current task definition..............."
                            current_taskdefinition_arn_cron_qc03=$(aws ecs describe-services --services ${ecr_image}cron-qc03 --cluster ${ecs_cluster}CRON --region us-east-1 --query "services[:1].deployments[:1].taskDefinition" --output text)

                            echo "------------------------------------"
                            current_task_def_detail_cron_qc03=$(aws ecs describe-task-definition --task-definition ${current_taskdefinition_arn_cron_qc03} --output json)
                            
                            echo "---------------current_task_def_detail_cron_qc03-----------------------"
                            echo "Creating new task definition"
                            
                            echo "$current_task_def_detail_cron_qc03" | jq --arg new_ecr_image "$new_ecr_image" '.taskDefinition | del(.status,.compatibilities,.taskDefinitionArn,.requiresAttributes,.revision,.registeredAt,.registeredBy)| .containerDefinitions[].image = $new_ecr_image' > new_taskdefinition_cron_qc03.json
                            
                            echo "--------------------registering new task definition------------"
                            
                            new_registered_task_def_cron_qc03=$(aws ecs register-task-definition --family ${ecr_image}cron-qc03 --cli-input-json file://new_taskdefinition_cron_qc03.json --region ${aws_default_region} --output json)
                            echo "------------- new registered task----------------"
                            new_registered_task_arn_cron_qc03=$(jq -r '.taskDefinition| .taskDefinitionArn' <<< "${new_registered_task_def_cron_qc03}")
                            echo "$new_registered_task_arn_cron_qc03"

                            echo "--------------------updating the service with new task definition revision------------"
                            update_service_status_cronqc03=$(aws ecs update-service --service ${ecr_image}cron-qc03 --cluster ${ecs_cluster}CRON --task-definition ${new_registered_task_arn_cron_qc03} --region us-east-1 --output json)
                            echo "$update_service_status_cronqc03"

                            aws ecs wait services-stable --cluster ${ecs_cluster}CRON --services ${ecr_image}cron-qc03
                            echo "${ecr_image}cron-qc03 service is stable now"
                        '''
                    }
                }
            }
        }
    }

    post {
        always {
            echo "🧹 Cleaning workspace on agent"
            cleanWs()

            // Lấy status một lần để dùng trong shell
            script { env.BUILD_STATUS = currentBuild.currentResult ?: 'SUCCESS' }

            withCredentials([string(credentialsId: 'google-chat-webhook', variable: 'GCHAT_WEBHOOK_URL')]) {
                sh '''
                    set -e
                    STATUS="${BUILD_STATUS}"
                    
                    # Xác định icon và màu sắc theo status
                    if [ "$STATUS" = "SUCCESS" ]; then
                        ICON="✅"
                        MSG_HEADER="Deploy Success"
                        COLOR="#0f9d58"
                    else
                        ICON="❌" 
                        MSG_HEADER="Deploy Failed"
                        COLOR="#ea4335"
                    fi

                    # Override BUILD_URL với domain đúng
                    JENKINS_DOMAIN="https://build.vauld.com"
                    CORRECT_BUILD_URL="${JENKINS_DOMAIN}/job/${JOB_NAME}/${BUILD_NUMBER}"

                    # Tạo message JSON với format đẹp cho Google Chat
                    cat > gchat.json << EOF
{
    "cards": [{
        "header": {
            "title": "$ICON $MSG_HEADER",
            "subtitle": "VAULD-PROD-CORE-BE"
        },
        "sections": [{
            "widgets": [
                {
                    "keyValue": {
                        "topLabel": "Job",
                        "content": "${JOB_NAME} #${BUILD_NUMBER}",
                        "contentMultiline": false
                    }
                },
                {
                    "keyValue": {
                        "topLabel": "Branch",
                        "content": "${app_source_branch}",
                        "contentMultiline": false
                    }
                },
                {
                    "keyValue": {
                        "topLabel": "Image",
                        "content": "${ecr_image}:${ecr_image_tag}",
                        "contentMultiline": false
                    }
                },
                {
                    "keyValue": {
                        "topLabel": "Cluster",
                        "content": "${ecs_cluster}",
                        "contentMultiline": false
                    }
                },
                {
                    "buttons": [
                        {
                            "textButton": {
                                "text": "View Build Logs",
                                "onClick": {
                                    "openLink": {
                                        "url": "${CORRECT_BUILD_URL}/console"
                                    }
                                }
                            }
                        }
                    ]
                }
            ]
        }]
    }]
}
EOF

                    # Gửi message tới Google Chat
                    curl -sS -X POST \
                         -H "Content-Type: application/json; charset=UTF-8" \
                         -d @gchat.json \
                         "$GCHAT_WEBHOOK_URL" || echo "Failed to send notification to Google Chat"
                '''
            }
        }
        success {
            echo "✅ Deployed ${ecr_image}:${ecr_image_tag} (branch ${app_source_branch}) successfully"
        }
        failure {
            echo "❌ Deploy failed — check stage logs"
        }
    }
} 