helm diff strimzi -f values.staging.yaml oci://quay.io/strimzi-helm/strimzi-kafka-operator --version 0.43.0 -n kafka
