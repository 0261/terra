# =============================================================================
# TERRAFORM OUTPUTS
# =============================================================================
# 이 파일은 Terraform 배포 완료 후 사용자에게 제공되는 중요한 정보들을 정의합니다.
# IP 주소, 연결 명령어, URL 등 배포 후 필요한 모든 정보를 포함합니다.
# =============================================================================

# =============================================================================
# INSTANCE INFORMATION
# =============================================================================

# 인스턴스 공인 IP 주소
# 고정 IP로 할당된 인스턴스의 공인 IP 주소
output "instance_public_ip" {
  value       = oci_core_public_ip.coolify_ip_assignment.ip_address
  description = "Reserved Public IP of Coolify instance (static IP that persists across reboots)"
}

# 예약된 IP 리소스 ID
# 고정 IP 리소스의 고유 식별자 (관리 목적)
output "instance_reserved_ip_id" {
  value       = oci_core_public_ip.coolify_ip_assignment.id
  description = "Reserved Public IP resource ID for management purposes"
}

# 인스턴스 사설 IP 주소
# VCN 내부에서 사용되는 인스턴스의 사설 IP 주소
output "instance_private_ip" {
  value       = oci_core_instance.coolify_instance.private_ip
  description = "Private IP of Coolify instance within the VCN"
}

# =============================================================================
# CONNECTION INFORMATION
# =============================================================================

# SSH 연결 명령어
# 인스턴스에 SSH로 접속하기 위한 완전한 명령어
output "ssh_connection_command" {
  value       = "ssh -i <private_key_path> ubuntu@${oci_core_public_ip.coolify_ip_assignment.ip_address}"
  description = "Complete SSH connection command using the reserved IP address"
}

# Coolify 웹 UI URL
# Coolify 관리 인터페이스 접속 URL (도메인 또는 IP 기반)
output "coolify_url" {
  value       = local.coolify_fqdn != "" ? "https://${local.coolify_fqdn}" : "http://${oci_core_public_ip.coolify_ip_assignment.ip_address}:8000"
  description = "Coolify management interface URL (HTTPS with domain or HTTP with IP)"
}

# =============================================================================
# DNS INFORMATION
# =============================================================================

# DNS 네임서버 정보
# OCI DNS 존을 사용할 때의 권한 있는 네임서버 목록
output "nameservers" {
  value       = var.create_dns_zone && var.dns_zone_name != "" ? oci_dns_zone.coolify_zone[0].nameservers : []
  description = "Authoritative nameservers for the DNS zone (required for domain delegation)"
}

# 활성 DNS 프로바이더
# 현재 사용 중인 DNS 서비스 (cloudflare, oci, 또는 none)
output "dns_provider" {
  value       = local.dns_provider
  description = "Currently active DNS provider (cloudflare/oci/none)"
}

# =============================================================================
# DEPLOYMENT SUMMARY
# =============================================================================

# 배포 완료 요약 정보
output "deployment_summary" {
  value = {
    instance_name   = "coolify-server"
    instance_shape  = var.instance_shape
    instance_ocpus  = var.instance_ocpus
    instance_memory = var.instance_memory_gb
    public_ip       = oci_core_public_ip.coolify_ip_assignment.ip_address
    private_ip      = oci_core_instance.coolify_instance.private_ip
    dns_provider    = local.dns_provider
    domain          = local.coolify_fqdn != "" ? local.coolify_fqdn : "none"
    region          = var.region
  }
  description = "Complete deployment summary with all key information"
}
