
Edit
No lines are selected.
/*
    Deployment pipeline for Backend API
    Organisation : Vauld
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
   }//end agent

  environment {
    // aws account details
    aws_account_id  = "984327465504"
    aws_default_region = "us-east-1"
    // app related information
    app_org = "${params.APP_ORG}"
    app_env = "${params.APP_ENV}" //prod uat dev
    app_service = "${params.APP_SERVICE}"
    app_name = "${params.APP_NAME}" //backend
    app_source_branch = "${params.APP_BRANCH}"
    // jenkins credentials
    //jenkins_codecommit_https_creds = "f3db67a0-e972-410e-b347-900df4f58509"
    jenkins_codecommit_https_creds = "github-https-credential"
    jenkins_codecommit_ssh_creds = "github-ssh-credential"


    // ecs , ecr and docker variables
    //984327465504.dkr.ecr.us-east-1.amazonaws.com
    ecr_url = "${aws_account_id}.dkr.ecr.${aws_default_region}.amazonaws.com"
    ecr_credentials = "ecr:${aws_default_region}:AWS_CodeCommit_Credentials"
    ecr_image = "${app_org}-${app_env}-${app_service}-${app_name}"
    ecr_image_tag = "${env.BUILD_ID}" // or set to latest
    docker_image = "${ecr_image}:${ecr_image_tag}"
    ecs_cluster = "${app_org}-${params.APP_ENV}-${app_service}-${app_name}".toString().toUpperCase()
    new_ecr_image = "${ecr_url}/${ecr_image}:${ecr_image_tag}"

  }// end environment

  stages {

    stage ('Getting ready') {
      steps {
        script {
          currentBuild.displayName = "#${app_service}-${app_name}-${env.BUILD_ID}"
        }
      }
    }// end stage

    stage ('Version Bump') {
      steps {
        script {
          withCredentials([string(credentialsId: '<JENKINS_GIT_USER>', variable: 'CI_TOKEN')]) {
            sh """
              curl -s -X POST -H "Accept: application/vnd.github.v3+json" \
              -u <JENKINS_GIT_USER>:<GITHUB_PAT_TOKEN> \
              https://api.github.com/repos/Vauld/core-be/actions/workflows/gracy.yml/dispatches \
              -d \'{"ref":"${app_source_branch}"}\'
            """
            sleep(30)
          }
        }
      }
    }

        //slack notification
    stage ('Slack Alert') {
      steps {
        wrap([$class: 'BuildUser']) {
          slackSend message:"Build Started for ${ecs_cluster}  Build No.: ${env.BUILD_NUMBER} User : ${env.BUILD_USER_ID}  (<${env.BUILD_URL}|Open build URL>)"
        }
      }
    } //end stage


    stage ('Code checkout') {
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
    }// end stage

    stage('Docker build') {
      steps {
                        script {

                                sh "pwd"

                                echo "Running docker build :  ${docker_image}"
                                sh "docker build -t ${docker_image}  -f ./vauld-bank-backend/Dockerfile ."

                                sh "docker image ls"








                        }
                    }

    }// end stage
    stage('Docker Push to ECR') {
      steps {
                        
              script {

                  sh '''#!/bin/bash

                    docker image ls
                    echo ${aws_default_region}

                    echo ${docker_image}
                    echo ${ecr_url}
                    echo ${ecr_image_tag}

                    which aws

                    docker tag ${docker_image} ${ecr_url}/vauld-prod-bank-be:${ecr_image_tag}

                    //aws ecr get-login-password --region us-east-1

                    aws ecr get-login-password --region ${aws_default_region}  | docker login --username AWS --password-stdin ${ecr_url}


                    docker image ls

                    docker push ${ecr_url}/vauld-prod-bank-be:${ecr_image_tag}

                    echo "---------------Test devops-----------------------"
                    //aws ecr get-login-password --region us-east-1 | docker login --username AWS --password-stdin  984327465504.dkr.ecr.us-east-1.amazonaws.com/vauld-prod-bank-be



                   // docker push ${ecr_url}:${ecr_image_tag}


                   echo "---------------Test devops1-----------------------"

                  '''

              }
          }

    }// end stage

    // stage('Creating task definitions'){
    //   parallel {
    //     stage ('Vauld Bank BE') {
    //       agent { label 'master' }
    //       steps {
    //          sh '''#!/bin/bash

    //            new_ecr_image=${ecr_url}/${ecr_image}:${ecr_image_tag}
    //            echo "New Image : $new_ecr_image"

    //            echo "Gathering old taks definition"
    //                  old_taskdefinition=$(aws ecs describe-task-definition --task-definition ${ecr_image} --output json --region ${aws_default_region})

    //            echo "$old_taskdefinition"
    //            echo $old_taskdefinition | jq --arg new_ecr_image "$new_ecr_image" \
    //              '.taskDefinition | del(.status,.compatibilities,.taskDefinitionArn,.requiresAttributes,.revision) | .containerDefinitions[].image = $new_ecr_image' > new_taskdefinition.json

    //            taskdefinition_arn=$(echo $old_taskdefinition | jq -r '.taskDefinition.taskDefinitionArn' | rev | cut -d":" -f2- | rev )

    //            echo "registering new task definition"
    //            aws ecs register-task-definition --family ${ecr_image} --cli-input-json file://new_taskdefinition.json --region ${aws_default_region} --output table

    //        echo "${ecr_image} taskDefinition deployment completed."

    //          '''
    //        }
    //     }// end stage

    //     stage ('Vauld bank BE DataReceiver') {
    //       when {
    //         allOf {
    //            expression { env.APP_ENV == 'prod' || env.APP_ENV == 'pentest' || env.APP_ENV == 'beta' || env.APP_ENV == 'qa'}
    //         }
    //       }
    //       agent { label 'master' }
    //       steps {
    //         sh '''#!/bin/bash

    //           new_ecr_image=${ecr_url}/${ecr_image}:${ecr_image_tag}
    //           echo "New Image : $new_ecr_image"

    //           echo "Gathering old taks definition"
    //           old_taskdefinition=$(aws ecs describe-task-definition --task-definition vauld-prod-bank-bedatareceiver --output json --region ${aws_default_region})

    //           echo "$old_taskdefinition"
    //           echo $old_taskdefinition | jq --arg new_ecr_image "$new_ecr_image" \
    //             '.taskDefinition | del(.status,.compatibilities,.taskDefinitionArn,.requiresAttributes,.revision) | .containerDefinitions[].image = $new_ecr_image' > vauld-prod-bank-bedatareceiver.json

    //           taskdefinition_arn=$(echo $old_taskdefinition | jq -r '.taskDefinition.taskDefinitionArn' | rev | cut -d":" -f2- | rev )

    //           echo "registering new task definition"
    //           aws ecs register-task-definition --family vauld-prod-bank-bedatareceiver--cli-input-json file://vauld-prod-bank-bedatareceiver.json --region ${aws_default_region} --output table

    //           echo "vauld-prod-bank-bedatareceiver taskDefinition deployment completed."

    //         '''
    //       }
    //     }// end stage

    //     stage ('Vauld bank BE Websocket') {
    //       agent { label 'master' }
    //       steps {
    //         sh '''#!/bin/bash

    //           new_ecr_image=${ecr_url}/${ecr_image}:${ecr_image_tag}
    //           echo "New Image : $new_ecr_image"

    //           echo "Gathering old taks definition"
    //           old_taskdefinition=$(aws ecs describe-task-definition --task-definition vauld-prod-bank-bews --output json --region ${aws_default_region})

    //           echo "$old_taskdefinition"
    //           echo $old_taskdefinition | jq --arg new_ecr_image "$new_ecr_image" \
    //             '.taskDefinition | del(.status,.compatibilities,.taskDefinitionArn,.requiresAttributes,.revision) | .containerDefinitions[].image = $new_ecr_image' > vauld-prod-bank-bews.json

    //           taskdefinition_arn=$(echo $old_taskdefinition | jq -r '.taskDefinition.taskDefinitionArn' | rev | cut -d":" -f2- | rev )

    //           echo "registering new task definition"
    //           aws ecs register-task-definition --family vauld-prod-bank-bews --cli-input-json file://vauld-prod-bank-bews.json --region ${aws_default_region} --output table

    //           echo "vauld-prod-bank-bews taskDefinition deployment completed."

    //         '''
    //       }
    //     }// end stage

    //   }//end parallel
    // }//end stage



    stage('Deploy Vauld Bank BE') {
      parallel {
        stage('Bank BE') {
          agent { label 'master' }
          steps{
            sh '''#!/bin/bash
              echo "..............Gathering current taks definition..............."       
                current_taskdefinition_arn=$(aws ecs describe-services --services ${ecr_image} --cluster ${ecs_cluster} --region ${aws_default_region} --query "services[:1].deployments[:1].taskDefinition" --output text )

                echo "++++++++current task defenition arn++++++++++"
                echo "$current_taskdefinition_arn"
                #uncomment below code after fetching the correct task def
                current_task_def_detail=$(aws ecs describe-task-definition --task-definition ${current_taskdefinition_arn} --output json )
               
               #current_task_def_detail=$(aws ecs describe-task-definition --task-definition "arn:aws:ecs:us-east-1:984327465504:task-definition/vauld-prod-bank-be:1265" --output json )
                
                echo "---------------current_task_def_detail-----------------------"
                echo "$current_task_def_detail"
                echo "Creating new task defenition"
                
                echo "$current_task_def_detail" |jq --arg new_ecr_image "$new_ecr_image" '.taskDefinition | del(.status,.compatibilities,.taskDefinitionArn,.requiresAttributes,.revision,.registeredAt,.registeredBy)| .containerDefinitions[].image = $new_ecr_image ' > new_taskdefinition.json
                
                
                echo "--------------------registering new task definition------------"
                
                new_registered_task_def=$(aws ecs register-task-definition --family ${ecr_image} --cli-input-json file://new_taskdefinition.json --region ${aws_default_region}  --output json)
                echo "+++++++++ new registered task++++++++++++++++"
                new_registered_task_arn=$( jq -r  '.taskDefinition| .taskDefinitionArn' <<< "${new_registered_task_def}" )
                echo "$new_registered_task_arn"



                echo "--------------------updating the service with new task defenotion revision------------"

                update_service_status = $(aws ecs update-service --service ${ecr_image} --cluster ${ecs_cluster} --task-definition ${new_registered_task_arn} --region ${aws_default_region} --output json)
                echo "$update_service_status"
                #//aws ecs wait services-stable --cluster ${ecs_cluster} --services ${ecr_image}
                
            '''
          }
        }//stage Bank BE
      }//end parallel clause
    }//end parallel stages

  

    stage('Deploy Vauld Bank CRONS') {
      parallel {

          stage('CRON LR-01') {
              agent { label 'master' }
              when {
                allOf {
                    expression { env.APP_ENV == 'prod' || env.APP_ENV == 'dev' || env.APP_ENV == 'beta' || env.APP_ENV == 'qa'}
                    expression { env.CronEnabled == 'Yes' }
                }
              }
              steps{
                sh '''#!/bin/bash
                  #echo "Deploying CronEnabled service in ${ecs_cluster}CRON"
                  #ecs deploy ${ecs_cluster}CRON ${ecr_image}cron-lr01 -t ${ecr_image_tag} --region us-east-1 --timeout 1000 || true
                  echo "Deploying CronEnabled service in ${ecs_cluster}CRON"
                  #ecs deploy ${ecs_cluster}CRON ${ecr_image}cron-lr01 -t ${ecr_image_tag} --region us-east-1 --timeout 1000 || true
                  #ecs deploy my-cluster my-service -t 1.2.3
                  
                  echo "..............Gathering current taks definition_cron_lr01..............."       
                  current_taskdefinition_arn_cron_lr01=$(aws ecs describe-services --services ${ecr_image}cron-lr01 --cluster ${ecs_cluster}CRON --region us-east-1 --query "services[:1].deployments[:1].taskDefinition" --output text )

                  echo "$current_taskdefinition_arn_cron_lr01"
                  echo "+++++++++++"
                  current_task_def_detail_cron_lr01=$(aws ecs describe-task-definition --task-definition ${current_taskdefinition_arn_cron_lr01} --output json )
                  
                  echo "---------------current_task_def_detail_cron_lr01-----------------------"
                  #echo "$current_task_def_detail_cron_lr01"
                  echo "Creating new task defenition"
                  
                  
                  echo "$current_task_def_detail_cron_lr01" |jq --arg new_ecr_image "$new_ecr_image" '.taskDefinition | del(.status,.compatibilities,.taskDefinitionArn,.requiresAttributes,.revision,.registeredAt,.registeredBy)| .containerDefinitions[].image = $new_ecr_image ' > new_taskdefinition_cron_lr01.json
                  
                  
                  
                  echo "--------------------registering new task definition_cron_lr01------------"
                  
                  new_registered_task_def_cron_lr01=$(aws ecs register-task-definition --family ${ecr_image}cron-lr01 --cli-input-json file://new_taskdefinition_cron_lr01.json --region ${aws_default_region}  --output json)
                  echo "+++++++++ new registered task++++++++++++++++"
                  new_registered_task_arn_cron_lr01=$( jq -r  '.taskDefinition| .taskDefinitionArn' <<< "${new_registered_task_def_cron_lr01}" )
                  echo "$new_registered_task_arn_cron_lr01"



                  echo "--------------------updating the service with new task defenotion revision_cron_lr01------------"

                  update_service_status_cronlr01=$(aws ecs update-service --service ${ecr_image}cron-lr01 --cluster ${ecs_cluster}CRON --task-definition ${new_registered_task_arn_cron_lr01} --region us-east-1 --output json)
                  
                  
                  echo "$update_service_status_cronlr01"

                  aws ecs wait services-stable --cluster ${ecs_cluster}CRON --services ${ecr_image}cron-lr01

                  echo "${ecr_image}cron-lr01 service is stable now"
                '''
              }
          }//stage
          
          stage('CRON LR-02') {
              agent { label 'master' }
              when {
                allOf {
                    expression { env.APP_ENV == 'prod' || env.APP_ENV == 'dev' || env.APP_ENV == 'beta' || env.APP_ENV == 'qa'}
                    expression { env.CronEnabled == 'Yes' }
                }
              }
              steps{
                sh '''#!/bin/bash
                  echo "Deploying CronEnabled service in ${ecs_cluster}CRON"
                  #ecs deploy ${ecs_cluster}CRON ${ecr_image}cron-lr02 -t ${ecr_image_tag} --region us-east-1 --timeout 1000 || true

                  
                  echo "..............Gathering current taks definition_cron_lr02..............."       
                  current_taskdefinition_arn_cron_lr02=$(aws ecs describe-services --services ${ecr_image}cron-lr02 --cluster ${ecs_cluster}CRON --region us-east-1 --query "services[:1].deployments[:1].taskDefinition" --output text )

                  #echo "$current_taskdefinition_arn_cron_lr02"
                  echo "+++++++++++"
                  #uncomment below code after fetching the correct task def
                  current_task_def_detail_cron_lr02=$(aws ecs describe-task-definition --task-definition ${current_taskdefinition_arn_cron_lr02} --output json )
                  #current_task_def_detail_cron_lr02=$(aws ecs describe-task-definition --task-definition "arn:aws:ecs:us-east-1:984327465504:task-definition/vauld-prod-bank-be:1265" --output json )
                  
                  echo "---------------current_task_def_detail_cron_lr02-----------------------"
                  #echo "$current_task_def_detail_cron_lr02"
                  echo "Creating new task defenition"
                  
                  
                  echo "$current_task_def_detail_cron_lr02" |jq --arg new_ecr_image "$new_ecr_image" '.taskDefinition | del(.status,.compatibilities,.taskDefinitionArn,.requiresAttributes,.revision,.registeredAt,.registeredBy)| .containerDefinitions[].image = $new_ecr_image ' > new_taskdefinition_cron_lr02.json
                  
                  
                  
                  echo "--------------------registering new task definition------------"
                  
                  new_registered_task_def_cron_lr02=$(aws ecs register-task-definition --family ${ecr_image}cron-lr02 --cli-input-json file://new_taskdefinition_cron_lr02.json --region ${aws_default_region}  --output json)
                  echo "+++++++++ new registered task++++++++++++++++"
                  new_registered_task_arn_cron_lr02=$( jq -r  '.taskDefinition| .taskDefinitionArn' <<< "${new_registered_task_def_cron_lr02}" )
                  echo "$new_registered_task_arn_cron_lr02"



                  echo "--------------------updating the service with new task defenotion revision------------"

                  update_service_status_cronlr02=$(aws ecs update-service --service ${ecr_image}cron-lr02 --cluster ${ecs_cluster}CRON --task-definition ${new_registered_task_arn_cron_lr02} --region us-east-1 --output json)
                  
                  
                  echo "$update_service_status_cronlr02"

                  aws ecs wait services-stable --cluster ${ecs_cluster}CRON --services ${ecr_image}cron-lr02

                  echo "${ecr_image}cron-lr02 service is stable now"
                '''
              }
          }//stage
          
          stage('CRON LR-03') {
            agent { label 'master' }
            when {
              allOf {
                  expression { env.APP_ENV == 'prod' || env.APP_ENV == 'dev' || env.APP_ENV == 'beta' || env.APP_ENV == 'qa'}
                  expression { env.CronEnabled == 'Yes' }
              }
            }
            steps{
              sh '''#!/bin/bash
                echo "Deploying CronEnabled service in ${ecs_cluster}CRON"
                #ecs deploy ${ecs_cluster}CRON ${ecr_image}cron-lr03 -t ${ecr_image_tag} --region us-east-1 --timeout 1000 || true

                  #ecs deploy my-cluster my-service -t 1.2.3
                  
                  echo "..............Gathering current taks definition..............."       
                  current_taskdefinition_arn_cron_lr03=$(aws ecs describe-services --services ${ecr_image}cron-lr03 --cluster ${ecs_cluster}CRON --region us-east-1 --query "services[:1].deployments[:1].taskDefinition" --output text )

                  #echo "$current_taskdefinition_arn_cron_lr03"
                  echo "+++++++++++"
                  #uncomment below code after fetching the correct task def
                  current_task_def_detail_cron_lr03=$(aws ecs describe-task-definition --task-definition ${current_taskdefinition_arn_cron_lr03} --output json )
                  #current_task_def_detail_cron_lr03=$(aws ecs describe-task-definition --task-definition "arn:aws:ecs:us-east-1:984327465504:task-definition/vauld-prod-bank-be:1265" --output json )
                  
                  echo "---------------current_task_def_detail_cron_lr03-----------------------"
                  #echo "$current_task_def_detail_cron_lr03"
                  echo "Creating new task defenition"
                  
                  
                  echo "$current_task_def_detail_cron_lr03" |jq --arg new_ecr_image "$new_ecr_image" '.taskDefinition | del(.status,.compatibilities,.taskDefinitionArn,.requiresAttributes,.revision,.registeredAt,.registeredBy)| .containerDefinitions[].image = $new_ecr_image ' > new_taskdefinition_cron_lr03.json
                  
                  
                  
                  echo "--------------------registering new task definition------------"
                  
                  new_registered_task_def_cron_lr03=$(aws ecs register-task-definition --family ${ecr_image}cron-lr03 --cli-input-json file://new_taskdefinition_cron_lr03.json --region ${aws_default_region}  --output json)
                  echo "+++++++++ new registered task++++++++++++++++"
                  new_registered_task_arn_cron_lr03=$( jq -r  '.taskDefinition| .taskDefinitionArn' <<< "${new_registered_task_def_cron_lr03}" )
                  echo "$new_registered_task_arn_cron_lr03"



                  echo "--------------------updating the service with new task defenotion revision------------"

                  update_service_status_cronlr03=$(aws ecs update-service --service ${ecr_image}cron-lr03 --cluster ${ecs_cluster}CRON --task-definition ${new_registered_task_arn_cron_lr03} --region us-east-1 --output json)
                  
                  
                  echo "$update_service_status_cronlr03"

                  aws ecs wait services-stable --cluster ${ecs_cluster}CRON --services ${ecr_image}cron-lr03

                  echo "${ecr_image}cron-lr03 service is stable now"
              '''
            }
          }//stage

          
         stage('CRON BATCH-01') {
            agent { label 'master' }
            when {
              allOf {
                  expression { env.APP_ENV == 'prod' || env.APP_ENV == 'dev' || env.APP_ENV == 'beta' || env.APP_ENV == 'qa'}
                  expression { env.CronEnabled == 'Yes' }
              }
            }
            steps{
              sh '''#!/bin/bash
                #echo "Deploying CronEnabled service in ${ecs_cluster}CRON"
                #ecs deploy ${ecs_cluster}CRON ${ecr_image}cron-batch01 -t ${ecr_image_tag} --region us-east-1 --timeout 1000 || true
                ##------------------------------------------------------------------------
                  
                   echo "Deploying CronEnabled service in ${ecs_cluster}CRON"
                  #ecs deploy ${ecs_cluster}CRON ${ecr_image}cron-batch01 -t ${ecr_image_tag} --region us-east-1 --timeout 1000 || true
                  #ecs deploy my-cluster my-service -t 1.2.3
                  
                  echo "..............Gathering current taks definition..............."       
                  current_taskdefinition_arn_cron_batch01=$(aws ecs describe-services --services ${ecr_image}cron-batch01 --cluster ${ecs_cluster}CRON --region us-east-1 --query "services[:1].deployments[:1].taskDefinition" --output text )

                  #echo "$current_taskdefinition_arn_cron_batch01"
                  echo "------------------------------------"
                  #uncomment below code after fetching the correct task def
                  current_task_def_detail_cron_batch01=$(aws ecs describe-task-definition --task-definition ${current_taskdefinition_arn_cron_batch01} --output json )
                  #current_task_def_detail_cron_batch01=$(aws ecs describe-task-definition --task-definition "arn:aws:ecs:us-east-1:984327465504:task-definition/vauld-prod-bank-be:1265" --output json )
                  
                  echo "---------------current_task_def_detail_cron_batch01-----------------------"
                  #echo "$current_task_def_detail_cron_batch01"
                  echo "Creating new task defenition"
                  
                  
                  echo "$current_task_def_detail_cron_batch01" |jq --arg new_ecr_image "$new_ecr_image" '.taskDefinition | del(.status,.compatibilities,.taskDefinitionArn,.requiresAttributes,.revision,.registeredAt,.registeredBy)| .containerDefinitions[].image = $new_ecr_image ' > new_taskdefinition_cron_batch01.json
                  
                  
                  
                  echo "--------------------registering new task definition------------"
                  
                  new_registered_task_def_cron_batch01=$(aws ecs register-task-definition --family ${ecr_image}cron-batch01 --cli-input-json file://new_taskdefinition_cron_batch01.json --region ${aws_default_region}  --output json)
                  echo "------------- new registered task----------------"
                  new_registered_task_arn_cron_batch01=$( jq -r  '.taskDefinition| .taskDefinitionArn' <<< "${new_registered_task_def_cron_batch01}" )
                  echo "$new_registered_task_arn_cron_batch01"



                  echo "--------------------updating the service with new task defenotion revision------------"

                  update_service_status_cronbatch01=$(aws ecs update-service --service ${ecr_image}cron-batch01 --cluster ${ecs_cluster}CRON --task-definition ${new_registered_task_arn_cron_batch01} --region us-east-1 --output json)
                  
                  
                  echo "$update_service_status_cronbatch01"

                  aws ecs wait services-stable --cluster ${ecs_cluster}CRON --services ${ecr_image}cron-batch01

                  echo "${ecr_image}cron-batch01 service is stable now"

                  ##-------------------------------------------------------------------------------------------
              '''
            }
         }//stage

         stage('CRON BATCH-02') {
           agent { label 'master' }
           when {
             allOf {
                 expression { env.APP_ENV == 'prod' || env.APP_ENV == 'dev' || env.APP_ENV == 'beta' || env.APP_ENV == 'qa'}
                 expression { env.CronEnabled == 'Yes' }
             }
           }
           steps{
             sh '''#!/bin/bash
               #echo "Deploying CronEnabled service in ${ecs_cluster}CRON"
               #ecs deploy ${ecs_cluster}CRON ${ecr_image}cron-batch02 -t ${ecr_image_tag} --region us-east-1 --timeout 1000 || true
               ##------------------------------------------------------------------------
                  
                   echo "Deploying CronEnabled service in ${ecs_cluster}CRON"
                  #ecs deploy ${ecs_cluster}CRON ${ecr_image}cron-batch02 -t ${ecr_image_tag} --region us-east-1 --timeout 1000 || true
                  #ecs deploy my-cluster my-service -t 1.2.3
                  
                  echo "..............Gathering current taks definition..............."       
                  current_taskdefinition_arn_cron_batch02=$(aws ecs describe-services --services ${ecr_image}cron-batch02 --cluster ${ecs_cluster}CRON --region us-east-1 --query "services[:1].deployments[:1].taskDefinition" --output text )

                  #echo "$current_taskdefinition_arn_cron_batch02"
                  echo "------------------------------------"
                  #uncomment below code after fetching the correct task def
                  current_task_def_detail_cron_batch02=$(aws ecs describe-task-definition --task-definition ${current_taskdefinition_arn_cron_batch02} --output json )
                  #current_task_def_detail_cron_batch02=$(aws ecs describe-task-definition --task-definition "arn:aws:ecs:us-east-1:984327465504:task-definition/vauld-prod-bank-be:1265" --output json )
                  
                  echo "---------------current_task_def_detail_cron_batch02-----------------------"
                  #echo "$current_task_def_detail_cron_batch02"
                  echo "Creating new task defenition"
                  
                  
                  echo "$current_task_def_detail_cron_batch02" |jq --arg new_ecr_image "$new_ecr_image" '.taskDefinition | del(.status,.compatibilities,.taskDefinitionArn,.requiresAttributes,.revision,.registeredAt,.registeredBy)| .containerDefinitions[].image = $new_ecr_image ' > new_taskdefinition_cron_batch02.json
                  
                  
                  
                  echo "--------------------registering new task definition------------"
                  
                  new_registered_task_def_cron_batch02=$(aws ecs register-task-definition --family ${ecr_image}cron-batch02 --cli-input-json file://new_taskdefinition_cron_batch02.json --region ${aws_default_region}  --output json)
                  echo "------------- new registered task----------------"
                  new_registered_task_arn_cron_batch02=$( jq -r  '.taskDefinition| .taskDefinitionArn' <<< "${new_registered_task_def_cron_batch02}" )
                  echo "$new_registered_task_arn_cron_batch02"



                  echo "--------------------updating the service with new task defenotion revision------------"

                  update_service_status_cronbatch02=$(aws ecs update-service --service ${ecr_image}cron-batch02 --cluster ${ecs_cluster}CRON --task-definition ${new_registered_task_arn_cron_batch02} --region us-east-1 --output json)
                  
                  
                  echo "$update_service_status_cronbatch02"

                  aws ecs wait services-stable --cluster ${ecs_cluster}CRON --services ${ecr_image}cron-batch02

                  echo "${ecr_image}cron-batch02 service is stable now"

                  ##-------------------------------------------------------------------------------------------
             '''
           }
         }//stage
          stage('CRON QC-01') {
               agent { label 'master' }
               when {
                 allOf {
                     expression { env.APP_ENV == 'prod' || env.APP_ENV == 'dev' || env.APP_ENV == 'beta' || env.APP_ENV == 'qa'}
                     expression { env.CronEnabled == 'Yes' }
                 }
               }
               steps{
                 sh '''#!/bin/bash
                   #echo "Deploying CronEnabled service in ${ecs_cluster}CRON"
                   #ecs deploy ${ecs_cluster}CRON ${ecr_image}cron-qc01 -t ${ecr_image_tag} --region us-east-1 --timeout 1000 || true
                   ##------------------------------------------------------------------------
                  
                   echo "Deploying CronEnabled service in ${ecs_cluster}CRON"
                  #ecs deploy ${ecs_cluster}CRON ${ecr_image}cron-qc01 -t ${ecr_image_tag} --region us-east-1 --timeout 1000 || true
                  #ecs deploy my-cluster my-service -t 1.2.3
                  
                  echo "..............Gathering current taks definition..............."       
                  current_taskdefinition_arn_cron_qc01=$(aws ecs describe-services --services ${ecr_image}cron-qc01 --cluster ${ecs_cluster}CRON --region us-east-1 --query "services[:1].deployments[:1].taskDefinition" --output text )

                  #echo "$current_taskdefinition_arn_cron_qc01"
                  echo "------------------------------------"
                  #uncomment below code after fetching the correct task def
                  current_task_def_detail_cron_qc01=$(aws ecs describe-task-definition --task-definition ${current_taskdefinition_arn_cron_qc01} --output json )
                  #current_task_def_detail_cron_qc01=$(aws ecs describe-task-definition --task-definition "arn:aws:ecs:us-east-1:984327465504:task-definition/vauld-prod-bank-be:1265" --output json )
                  
                  echo "---------------current_task_def_detail_cron_qc01-----------------------"
                  #echo "$current_task_def_detail_cron_qc01"
                  echo "Creating new task defenition"
                  
                  
                  echo "$current_task_def_detail_cron_qc01" |jq --arg new_ecr_image "$new_ecr_image" '.taskDefinition | del(.status,.compatibilities,.taskDefinitionArn,.requiresAttributes,.revision,.registeredAt,.registeredBy)| .containerDefinitions[].image = $new_ecr_image ' > new_taskdefinition_cron_qc01.json
                  
                  
                  
                  echo "--------------------registering new task definition------------"
                  
                  new_registered_task_def_cron_qc01=$(aws ecs register-task-definition --family ${ecr_image}cron-qc01 --cli-input-json file://new_taskdefinition_cron_qc01.json --region ${aws_default_region}  --output json)
                  echo "------------- new registered task----------------"
                  new_registered_task_arn_cron_qc01=$( jq -r  '.taskDefinition| .taskDefinitionArn' <<< "${new_registered_task_def_cron_qc01}" )
                  echo "$new_registered_task_arn_cron_qc01"



                  echo "--------------------updating the service with new task defenotion revision------------"

                  update_service_status_cronqc01=$(aws ecs update-service --service ${ecr_image}cron-qc01 --cluster ${ecs_cluster}CRON --task-definition ${new_registered_task_arn_cron_qc01} --region us-east-1 --output json)
                  
                  
                  echo "$update_service_status_cronqc01"

                  aws ecs wait services-stable --cluster ${ecs_cluster}CRON --services ${ecr_image}cron-qc01

                  echo "${ecr_image}cron-qc01 service is stable now"

                  ##-------------------------------------------------------------------------------------------
                 '''
               }
          }//stage

          stage('CRON QC-02') {
               agent { label 'master' }
               when {
                 allOf {
                     expression { env.APP_ENV == 'prod' || env.APP_ENV == 'dev' || env.APP_ENV == 'beta' || env.APP_ENV == 'qa'}
                     expression { env.CronEnabled == 'Yes' }
                 }
               }
               steps{
                 sh '''#!/bin/bash
                   #echo "Deploying CronEnabled service in ${ecs_cluster}CRON"
                   #ecs deploy ${ecs_cluster}CRON ${ecr_image}cron-qc02 -t ${ecr_image_tag} --region us-east-1 --timeout 1000 || true
                   ##------------------------------------------------------------------------
                  
                   echo "Deploying CronEnabled service in ${ecs_cluster}CRON"
                  #ecs deploy ${ecs_cluster}CRON ${ecr_image}cron-qc02 -t ${ecr_image_tag} --region us-east-1 --timeout 1000 || true
                  #ecs deploy my-cluster my-service -t 1.2.3
                  
                  echo "..............Gathering current taks definition..............."       
                  current_taskdefinition_arn_cron_qc02=$(aws ecs describe-services --services ${ecr_image}cron-qc02 --cluster ${ecs_cluster}CRON --region us-east-1 --query "services[:1].deployments[:1].taskDefinition" --output text )

                  #echo "$current_taskdefinition_arn_cron_qc02"
                  echo "------------------------------------"
                  #uncomment below code after fetching the correct task def
                  current_task_def_detail_cron_qc02=$(aws ecs describe-task-definition --task-definition ${current_taskdefinition_arn_cron_qc02} --output json )
                  #current_task_def_detail_cron_qc02=$(aws ecs describe-task-definition --task-definition "arn:aws:ecs:us-east-1:984327465504:task-definition/vauld-prod-bank-be:1265" --output json )
                  
                  echo "---------------current_task_def_detail_cron_qc02-----------------------"
                  #echo "$current_task_def_detail_cron_qc02"
                  echo "Creating new task defenition"
                  
                  
                  echo "$current_task_def_detail_cron_qc02" |jq --arg new_ecr_image "$new_ecr_image" '.taskDefinition | del(.status,.compatibilities,.taskDefinitionArn,.requiresAttributes,.revision,.registeredAt,.registeredBy)| .containerDefinitions[].image = $new_ecr_image ' > new_taskdefinition_cron_qc02.json
                  
                  
                  
                  echo "--------------------registering new task definition------------"
                  
                  new_registered_task_def_cron_qc02=$(aws ecs register-task-definition --family ${ecr_image}cron-qc02 --cli-input-json file://new_taskdefinition_cron_qc02.json --region ${aws_default_region}  --output json)
                  echo "------------- new registered task----------------"
                  new_registered_task_arn_cron_qc02=$( jq -r  '.taskDefinition| .taskDefinitionArn' <<< "${new_registered_task_def_cron_qc02}" )
                  echo "$new_registered_task_arn_cron_qc02"



                  echo "--------------------updating the service with new task defenotion revision------------"

                  update_service_status_cronqc02=$(aws ecs update-service --service ${ecr_image}cron-qc02 --cluster ${ecs_cluster}CRON --task-definition ${new_registered_task_arn_cron_qc02} --region us-east-1 --output json)
                  
                  
                  echo "$update_service_status_cronqc02"

                  aws ecs wait services-stable --cluster ${ecs_cluster}CRON --services ${ecr_image}cron-qc02

                  echo "${ecr_image}cron-qc02 service is stable now"

                  ##-------------------------------------------------------------------------------------------
                 '''
               }
          }//stage

          stage('CRON QC-03') {
               agent { label 'master' }
               when {
                 allOf {
                     expression { env.APP_ENV == 'prod' || env.APP_ENV == 'dev' || env.APP_ENV == 'beta' || env.APP_ENV == 'qa'}
                     expression { env.CronEnabled == 'Yes' }
                 }
               }
               steps{
                 sh '''#!/bin/bash
                   #echo "Deploying CronEnabled service in ${ecs_cluster}CRON"
                   #ecs deploy ${ecs_cluster}CRON ${ecr_image}cron-qc03 -t ${ecr_image_tag} --region us-east-1 --timeout 1000 || true
                   ##------------------------------------------------------------------------
                  
                   echo "Deploying CronEnabled service in ${ecs_cluster}CRON"
                  #ecs deploy ${ecs_cluster}CRON ${ecr_image}cron-qc03 -t ${ecr_image_tag} --region us-east-1 --timeout 1000 || true
                  #ecs deploy my-cluster my-service -t 1.2.3
                  
                  echo "..............Gathering current taks definition..............."       
                  current_taskdefinition_arn_cron_qc03=$(aws ecs describe-services --services ${ecr_image}cron-qc03 --cluster ${ecs_cluster}CRON --region us-east-1 --query "services[:1].deployments[:1].taskDefinition" --output text )

                  #echo "$current_taskdefinition_arn_cron_qc03"
                  echo "------------------------------------"
                  #uncomment below code after fetching the correct task def
                  current_task_def_detail_cron_qc03=$(aws ecs describe-task-definition --task-definition ${current_taskdefinition_arn_cron_qc03} --output json )
                  #current_task_def_detail_cron_qc03=$(aws ecs describe-task-definition --task-definition "arn:aws:ecs:us-east-1:984327465504:task-definition/vauld-prod-bank-be:1265" --output json )
                  
                  echo "---------------current_task_def_detail_cron_qc03-----------------------"
                  #echo "$current_task_def_detail_cron_qc03"
                  echo "Creating new task defenition"
                  
                  
                  echo "$current_task_def_detail_cron_qc03" |jq --arg new_ecr_image "$new_ecr_image" '.taskDefinition | del(.status,.compatibilities,.taskDefinitionArn,.requiresAttributes,.revision,.registeredAt,.registeredBy)| .containerDefinitions[].image = $new_ecr_image ' > new_taskdefinition_cron_qc03.json
                  
                  
                  
                  echo "--------------------registering new task definition------------"
                  
                  new_registered_task_def_cron_qc03=$(aws ecs register-task-definition --family ${ecr_image}cron-qc03 --cli-input-json file://new_taskdefinition_cron_qc03.json --region ${aws_default_region}  --output json)
                  echo "------------- new registered task----------------"
                  new_registered_task_arn_cron_qc03=$( jq -r  '.taskDefinition| .taskDefinitionArn' <<< "${new_registered_task_def_cron_qc03}" )
                  echo "$new_registered_task_arn_cron_qc03"



                  echo "--------------------updating the service with new task defenotion revision------------"

                  update_service_status_cronqc03=$(aws ecs update-service --service ${ecr_image}cron-qc03 --cluster ${ecs_cluster}CRON --task-definition ${new_registered_task_arn_cron_qc03} --region us-east-1 --output json)
                  
                  
                  echo "$update_service_status_cronqc03"

                  aws ecs wait services-stable --cluster ${ecs_cluster}CRON --services ${ecr_image}cron-qc03

                  echo "${ecr_image}cron-qc03 service is stable now"

                  ##-------------------------------------------------------------------------------------------
                 '''
               }
          }//stage
              
      }//end parallel clause
    }//end parallel stages 


  } //end  stages

   post { 
      success {
         slackSend color:"good", message:"Build deployed successfully - ${ecs_cluster} BUILD No: ${env.BUILD_NUMBER}   (<${env.BUILD_URL}|Open build URL>)"
      }
      failure {
        slackSend failOnError:true, color:"danger", message:"Build failed  - ${ecs_cluster} BUILD No: ${env.BUILD_NUMBER} (<${env.BUILD_URL}|Open build url>)"
      }
      unstable {
       slackSend color:"danger", message:"Build is unstable  - ${ecs_cluster} BUILD No: ${env.BUILD_NUMBER} (<${env.BUILD_URL}|Open build url>)"
      }
      always {
       cleanWs()
      }
  }

}// end pipeline
