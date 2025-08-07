# =============================================================================
# OCI DNS CONFIGURATION
# =============================================================================
# 이 파일은 Oracle Cloud Infrastructure의 DNS 서비스를 사용하여
# Coolify 서버에 대한 DNS 레코드를 관리합니다.
# 새 DNS 존을 생성하거나 기존 존을 사용할 수 있습니다.
# =============================================================================

# =============================================================================
# DNS ZONE MANAGEMENT
# =============================================================================

# 새 DNS 존 생성 (조건부)
# create_dns_zone이 true이고 dns_zone_name이 설정된 경우에만 생성
resource "oci_dns_zone" "coolify_zone" {
  count          = var.create_dns_zone && var.dns_zone_name != "" ? 1 : 0
  compartment_id = var.compartment_id
  name           = var.dns_zone_name # 도메인명 (예: example.com)
  zone_type      = "PRIMARY"         # 주 DNS 존 (권한 있는 네임서버)
  freeform_tags  = var.tags
}

# 기존 DNS 존 데이터 조회 (조건부)
# create_dns_zone이 false이고 dns_zone_name이 설정된 경우 기존 존 사용
data "oci_dns_zones" "existing_zone" {
  count          = !var.create_dns_zone && var.dns_zone_name != "" ? 1 : 0
  compartment_id = var.compartment_id
  name           = var.dns_zone_name
}

# =============================================================================
# LOCAL VALUES
# =============================================================================

# DNS 존 ID와 FQDN 결정을 위한 로컬 값들
locals {
  # 사용할 DNS 존 ID 결정 (새로 생성된 존 또는 기존 존)
  dns_zone_id = var.dns_zone_name != "" ? (
    var.create_dns_zone ?
    oci_dns_zone.coolify_zone[0].id :               # 새로 생성된 존의 ID
    data.oci_dns_zones.existing_zone[0].zones[0].id # 기존 존의 ID
  ) : ""

  # 완전한 도메인명(FQDN) 생성
  # 예: subdomain.example.com
  coolify_fqdn = var.dns_zone_name != "" ? "${var.dns_subdomain}.${var.dns_zone_name}" : ""
}

# =============================================================================
# DNS RECORDS
# =============================================================================

# A 레코드 생성 (메인 도메인)
# 서브도메인을 인스턴스 IP로 연결
resource "oci_dns_rrset" "coolify_a_record" {
  count           = var.dns_zone_name != "" ? 1 : 0
  zone_name_or_id = local.dns_zone_id
  domain          = local.coolify_fqdn # 예: coolify.example.com
  rtype           = "A"                # A 레코드 타입 (IPv4 주소)

  items {
    domain = local.coolify_fqdn
    rdata  = oci_core_public_ip.coolify_ip_assignment.ip_address # 고정 IP 주소 사용
    rtype  = "A"
    ttl    = 300 # 5분 TTL (빠른 DNS 업데이트)
  }
}

# 와일드카드 A 레코드 생성
# 모든 서브도메인(*.subdomain.example.com)을 인스턴스 IP로 연결
# Coolify에서 생성하는 애플리케이션들의 서브도메인을 자동으로 처리
resource "oci_dns_rrset" "coolify_wildcard_record" {
  count           = var.dns_zone_name != "" ? 1 : 0
  zone_name_or_id = local.dns_zone_id
  domain          = "*.${local.coolify_fqdn}" # 예: *.coolify.example.com
  rtype           = "A"                       # A 레코드 타입 (IPv4 주소)

  items {
    domain = "*.${local.coolify_fqdn}"
    rdata  = oci_core_public_ip.coolify_ip_assignment.ip_address # 고정 IP 주소 사용
    rtype  = "A"
    ttl    = 300 # 5분 TTL (빠른 DNS 업데이트)
  }
}
