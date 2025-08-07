# =============================================================================
# CLOUDFLARE DNS CONFIGURATION
# =============================================================================
# 이 파일은 Cloudflare DNS 서비스를 사용하여 Coolify 서버에 대한
# DNS 레코드를 관리합니다. OCI DNS 대신 Cloudflare를 사용할 때 활성화됩니다.
# Cloudflare는 더 빠른 DNS 응답과 추가 보안 기능을 제공합니다.
# =============================================================================

# =============================================================================
# CLOUDFLARE DNS RECORDS
# =============================================================================

# Cloudflare A 레코드 (메인 도메인)
# 서브도메인을 인스턴스의 고정 IP로 연결
resource "cloudflare_dns_record" "coolify_a_record" {
  count   = var.cloudflare_zone_id != "" ? 1 : 0                # Cloudflare 존 ID가 있을 때만 생성
  zone_id = var.cloudflare_zone_id                              # Cloudflare 존 식별자
  name    = var.dns_subdomain                                   # 서브도메인 (예: coolify)
  content = oci_core_public_ip.coolify_ip_assignment.ip_address # 고정 IP 주소
  type    = "A"                                                 # A 레코드 타입 (IPv4)
  ttl     = 300                                                 # 5분 TTL (빠른 업데이트)
  proxied = false                                               # Cloudflare 프록시 비활성화 (직접 연결)

  comment = "Coolify server main domain - managed by Terraform"
}

# Cloudflare 와일드카드 A 레코드
# 모든 서브도메인(*.subdomain.domain.com)을 인스턴스 IP로 연결
# Coolify 애플리케이션들의 자동 서브도메인 처리
resource "cloudflare_dns_record" "coolify_wildcard" {
  count   = var.cloudflare_zone_id != "" ? 1 : 0                # Cloudflare 존 ID가 있을 때만 생성
  zone_id = var.cloudflare_zone_id                              # Cloudflare 존 식별자
  name    = "*.${var.dns_subdomain}"                            # 와일드카드 서브도메인
  content = oci_core_public_ip.coolify_ip_assignment.ip_address # 고정 IP 주소
  type    = "A"                                                 # A 레코드 타입 (IPv4)
  ttl     = 300                                                 # 5분 TTL (빠른 업데이트)
  proxied = false                                               # Cloudflare 프록시 비활성화

  comment = "Coolify wildcard domain for applications - managed by Terraform"
}

# =============================================================================
# DNS PROVIDER DETECTION
# =============================================================================

# 활성 DNS 프로바이더 감지
# 어떤 DNS 서비스가 사용되고 있는지 식별
locals {
  dns_provider = var.cloudflare_zone_id != "" ? "cloudflare" : ( # Cloudflare 우선
    var.dns_zone_name != "" ? "oci" : "none"                     # 그 다음 OCI DNS, 없으면 none
  )
}
