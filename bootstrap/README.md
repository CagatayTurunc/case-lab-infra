# Cluster bootstrap

Boundary `eks:CreateAddon`'a izin vermediği için ağ bileşenleri EKS addon'u olarak değil,
buradan kurulur (self-managed). Güncellemeleri elle yapılır.

| Dosya | Bileşen | Görevi |
| --- | --- | --- |
| `vpc-cni.values.yaml` | aws-vpc-cni 1.23.4 | Pod'lara VPC'den IP verir |
| `kube-proxy.yaml` | kube-proxy 1.37.0 | Service adreslerini pod'lara yönlendirir |
| `coredns.values.yaml` | coredns 1.50.10 | Cluster içi isim çözümleme |

Sıra önemli: vpc-cni ve kube-proxy node'lardan önce, coredns node'lardan sonra.
Komutlar repo kökünde çalıştırılır.

```
kubectl apply -f bootstrap/kube-proxy.yaml
helm upgrade --install aws-vpc-cni aws-vpc-cni --repo https://aws.github.io/eks-charts \
  --version 1.23.4 -n kube-system -f bootstrap/vpc-cni.values.yaml
```

Sonra node'lar: `live/lab/eu-west-1/eks` içinde `terragrunt plan -out=tfplan` ve `terragrunt apply tfplan`.

```
helm upgrade --install coredns coredns --repo https://coredns.github.io/helm \
  --version 1.50.10 -n kube-system -f bootstrap/coredns.values.yaml
```
