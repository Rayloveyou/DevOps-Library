# Install or Update Kong Gateway Operator
`helm upgrade --install kgo kong/gateway-operator -f values.kgo.yaml -n kong-system`

# Assign a static IP for the NLB
```yaml
apiVersion: gateway-operator.konghq.com/v1beta1
kind: GatewayConfiguration
metadata:
  name: kong
  namespace: kong-gateway
spec:
  dataPlaneOptions:
    network:
      services:
        ingress:
          type: LoadBalancer
          annotations:
            networking.gke.io/load-balancer-ip-addresses: "sota-agents-lb-static-ip" # The static external IP name
            cloud.google.com/l4-rbs: "enabled" # Required annotation when enable static IP
```

# Install Kong Ingress Controller(KIC)
- KIC will configure the Kong gateway
- Components:
    + Control plane pod: Confugure the dataplane
    + Data plane pod: Handles traffic
- Create a ingress: See `example/example.grpc-route.yaml`
- Install a plugin: See `kong.plugin.yaml`
    + Enabled a plugin on a route/ingress: add an annotation 
    ```yaml
    annotations:
        konghq.com/plugins: grpc-gateway-example,jwt-authentication,jwt-decoder
    ```
- Create and install a custom plugin:
+ Create folder with only Dockerfile, handler.lua and schema.lua, see `./plugin`
+ Build and push the docker image
+ Use KongPluginInstallation to install the plugin, it will be created as a configmap.
+ This configmap need to be mounted to the gateway pod.
+ See `kong.gatewayconfiguration.yaml`.`dataplaneOptions`
+ After that, refer the plugin in the ingress