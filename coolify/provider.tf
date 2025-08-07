# =============================================================================
# PROVIDER CONFIGURATION
# =============================================================================
# 이 파일은 Terraform 프로바이더들의 구체적인 설정을 정의합니다.
# OCI와 Cloudflare 서비스에 연결하기 위한 인증 정보와 설정을 포함합니다.
# =============================================================================

# Oracle Cloud Infrastructure 프로바이더 설정
provider "oci" {
  region              = var.region      # 배포할 OCI 리전 (예: us-sanjose-1)
  auth                = "SecurityToken" # 인증 방식: Security Token 사용
  config_file_profile = "dev_canopy"    # OCI CLI 설정 프로파일명
}

# Cloudflare 프로바이더 설정
# DNS 관리 및 CDN 서비스를 위한 Cloudflare API 연결
provider "cloudflare" {
  api_token = var.cloudflare_api_token # Cloudflare API 토큰 (변수로 관리)
}
