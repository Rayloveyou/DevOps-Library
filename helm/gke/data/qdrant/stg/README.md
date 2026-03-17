helm repo add qdrant https://qdrant.to/helm
helm upgrade --install -f values.yaml qdrant qdrant/qdrant -n qdrant --version 1.15.3