variable "domain" {
  description = "Cloudflare'e eklenmiş domain"
  type        = string
}

variable "tunnel_name" {
  type = string
}

variable "origin_service" {
  description = "cloudflared'in isteği yollayacağı cluster içi adres"
  type        = string
}

variable "static_ttl_seconds" {
  description = "Resim ve CSS dosyaları Cloudflare'de ne kadar saklansın"
  type        = number
  default     = 86400
}

variable "rate_limit_requests" {
  description = "Bir IP'nin 10 saniyede yapabileceği istek sayısı. Bir sayfa resimleriyle birlikte onlarca istek eder."
  type        = number
  default     = 200
}
