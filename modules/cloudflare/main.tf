# Cloudflare: DNS, HTTPS, CDN ve saldırı koruması.
# Yol: ziyaretçi -> Cloudflare -> tunnel -> cloudflared pod'u -> Traefik -> frontend.
# Bağlantıyı içeriden cloudflared kurar, AWS'de dışarıya açık port ya da load balancer gerekmez.
# cloudflared cluster'a ArgoCD ile kurulur (microservices-demo/gitops/apps/cloudflared.yaml).

# Zone ve hesap ID'leri domain adından bulunur, elle yazılmaz
data "cloudflare_zone" "this" {
  filter = {
    name = var.domain
  }
}

locals {
  zone_id    = data.cloudflare_zone.this.id
  account_id = data.cloudflare_zone.this.account.id
}

resource "cloudflare_zero_trust_tunnel_cloudflared" "this" {
  account_id = local.account_id
  name       = var.tunnel_name
  # Yönlendirme kuralları pod'da değil, aşağıdaki kaynakta
  config_src = "cloudflare"
}

resource "cloudflare_zero_trust_tunnel_cloudflared_config" "this" {
  account_id = local.account_id
  tunnel_id  = cloudflare_zero_trust_tunnel_cloudflared.this.id

  config = {
    ingress = [
      {
        hostname = var.domain
        service  = var.origin_service
      },
      # Son kural zorunlu: başka adla gelen istek 404 alır
      {
        service = "http_status:404"
      }
    ]
  }
}

# Pod bu token ile tunnel'a bağlanır. Vault'a elle konur, Git'e yazılmaz.
data "cloudflare_zero_trust_tunnel_cloudflared_token" "this" {
  account_id = local.account_id
  tunnel_id  = cloudflare_zero_trust_tunnel_cloudflared.this.id
}

resource "cloudflare_dns_record" "site" {
  zone_id = local.zone_id
  name    = var.domain
  type    = "CNAME"
  content = "${cloudflare_zero_trust_tunnel_cloudflared.this.id}.cfargotunnel.com"
  # Turuncu bulut: trafik Cloudflare'den geçer (CDN, HTTPS, DDoS koruması)
  proxied = true
  # 1 = otomatik
  ttl = 1
}

resource "cloudflare_zone_setting" "always_use_https" {
  zone_id    = local.zone_id
  setting_id = "always_use_https"
  value      = "on"
}

resource "cloudflare_zone_setting" "min_tls_version" {
  zone_id    = local.zone_id
  setting_id = "min_tls_version"
  value      = "1.2"
}

# CDN: sadece /static/ altındaki resim ve CSS'ler saklanır. Sepet gibi kişiye özel sayfalar saklanmaz.
# frontend her cevaba oturum çerezi (Set-Cookie) ekliyor. override_origin ile Cloudflare çerezi
# silip dosyayı saklar; olmasaydı dosya saklanmazdı.
resource "cloudflare_ruleset" "cache" {
  zone_id = local.zone_id
  name    = "case-lab-cache"
  kind    = "zone"
  phase   = "http_request_cache_settings"

  rules = [
    {
      ref         = "static_files"
      description = "Resim ve CSS dosyalarini CDN'de sakla"
      expression  = "starts_with(http.request.uri.path, \"/static/\")"
      action      = "set_cache_settings"
      action_parameters = {
        cache = true
        edge_ttl = {
          mode    = "override_origin"
          default = var.static_ttl_seconds
        }
      }
    }
  ]
}

# DDoS koruması Cloudflare'de hep açık, ayar gerektirmez. Bu kural ek olarak tek bir IP'yi sınırlar.
# Ücretsiz planda 1 kural ve en fazla 10 saniyelik pencere var.
resource "cloudflare_ruleset" "rate_limit" {
  zone_id = local.zone_id
  name    = "case-lab-rate-limit"
  kind    = "zone"
  phase   = "http_ratelimit"

  rules = [
    {
      ref         = "per_ip"
      description = "Cok istek atan IP'yi 10 saniye engelle"
      expression  = "(http.request.uri.path contains \"/\")"
      action      = "block"
      ratelimit = {
        characteristics     = ["cf.colo.id", "ip.src"]
        period              = 10
        requests_per_period = var.rate_limit_requests
        mitigation_timeout  = 10
      }
    }
  ]
}
