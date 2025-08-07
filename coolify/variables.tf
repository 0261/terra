# =============================================================================
# TERRAFORM VARIABLES DEFINITION
# =============================================================================
# 이 파일은 Terraform 배포에 사용되는 모든 변수들을 정의합니다.
# 각 변수는 terraform.tfvars 파일에서 실제 값을 설정하거나
# 배포 시 명령행에서 직접 지정할 수 있습니다.
# =============================================================================

# =============================================================================
# OCI 기본 설정 변수들
# =============================================================================

# OCI 테넌시의 컴파트먼트 ID
# OCI 콘솔의 테넌시 페이지에서 확인 가능한 OCID
variable "compartment_id" {
  description = "OCID from your tenancy page"
  type        = string
}

# =============================================================================
# 공통 태그 설정
# =============================================================================

# 리소스에 공통적으로 적용될 태그
# 태그는 리소스를 식별하고, 비용을 추적하며, 자동화된 관리를 가능하게 합니다.
variable "tags" {
  description = "A map of tags to add to all resources"
  type        = map(string)
  default = {
    "Project"   = "Coolify"
    "ManagedBy" = "Terraform"
  }
}

# =============================================================================
# OCI 리전 설정
# =============================================================================
# 인스턴스와 리소스들이 배포될 지리적 위치
variable "region" {
  description = "region where you have OCI tenancy"
  type        = string
  default     = "us-sanjose-1" # 기본값: 미국 산호세 리전
}

# =============================================================================
# 인스턴스 접근 및 보안 설정
# =============================================================================

# SSH 공개 키
# 인스턴스에 SSH 접근을 위한 공개 키 (필수)
variable "ssh_public_key" {
  description = "SSH Public Key for instance access"
  type        = string
}

# =============================================================================
# 컴퓨트 인스턴스 사양 설정
# =============================================================================

# 인스턴스 형태 (Shape)
# OCI에서 제공하는 인스턴스 타입 지정
variable "instance_shape" {
  description = "Instance shape"
  type        = string
  default     = "VM.Standard.A1.Flex" # ARM 기반 Always Free 티어
}

# CPU 코어 수 (OCPU)
# Flexible 인스턴스에서 할당할 CPU 코어 개수
variable "instance_ocpus" {
  description = "Number of OCPUs"
  type        = number
  default     = 2 # Always Free: 최대 4 OCPU
}

# 메모리 크기 (GB)
# 인스턴스에 할당할 메모리 용량
variable "instance_memory_gb" {
  description = "Memory in GB"
  type        = number
  default     = 12 # Always Free: 최대 24GB
}

# =============================================================================
# DNS 설정 변수들
# =============================================================================

# DNS 존 이름
# 관리할 도메인명 (예: example.com)
variable "dns_zone_name" {
  description = "DNS Zone Name"
  type        = string
}

# DNS 서브도메인
# 실제 서비스에 사용할 서브도메인 (예: coolify)
variable "dns_subdomain" {
  description = "DNS Subdomain"
  type        = string
}

# DNS 존 생성 여부
# true: 새 DNS 존 생성, false: 기존 DNS 존 사용
variable "create_dns_zone" {
  description = "Create DNS Zone"
  type        = bool
  default     = true
}

# =============================================================================
# Cloudflare 설정 변수들
# =============================================================================

# Cloudflare API 토큰
# Cloudflare DNS 관리를 위한 API 인증 토큰
variable "cloudflare_api_token" {
  description = "Cloudflare API Token"
  type        = string
}

# Cloudflare 존 ID
# DNS 레코드를 관리할 Cloudflare 존의 고유 식별자
variable "cloudflare_zone_id" {
  description = "Cloudflare Zone ID"
  type        = string
}
