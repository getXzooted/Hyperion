apiVersion: v1
kind: ConfigMap
metadata:
  name: hyperion-ingress-config
  namespace: ${INGRESS_NAMESPACE}
data:
  use-forwarded-headers: "true"
  compute-full-forwarded-for: "true"
  ingress-class: ${INGRESS_CLASS}