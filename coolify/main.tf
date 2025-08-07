# =============================================================================
# MAIN TERRAFORM CONFIGURATION
# =============================================================================
# 이 파일은 Terraform의 기본 설정과 필요한 프로바이더를 정의합니다.
# Coolify 서버를 Oracle Cloud Infrastructure(OCI)에 배포하고
# Cloudflare를 통한 DNS 관리를 지원합니다.
# =============================================================================

terraform {
  # 필요한 프로바이더 정의
  required_providers {
    # Oracle Cloud Infrastructure 프로바이더
    # 인스턴스, 네트워크, 스토리지 등 OCI 리소스 관리
    oci = {
      source = "oracle/oci"
    }

    # Cloudflare 프로바이더
    # DNS 레코드 관리 및 CDN 서비스 제공
    cloudflare = {
      source = "cloudflare/cloudflare"
    }
  }
}
