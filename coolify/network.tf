# =============================================================================
# NETWORK INFRASTRUCTURE
# =============================================================================
# 이 파일은 Coolify 서버를 위한 네트워크 인프라를 정의합니다.
# VCN, 서브넷, 라우팅, 인터넷 게이트웨이 등 네트워킹 리소스를 포함합니다.
# =============================================================================

# =============================================================================
# VIRTUAL CLOUD NETWORK (VCN)
# =============================================================================
# OCI의 가상 클라우드 네트워크 생성
# 모든 네트워크 리소스의 기반이 되는 논리적 네트워크 컨테이너
resource "oci_core_vcn" "coolify_vcn" {
  compartment_id = var.compartment_id
  display_name   = "coolify-vcn"
  cidr_blocks    = ["10.0.0.0/16"] # 65,536개의 IP 주소 제공 (10.0.0.0 ~ 10.0.255.255)
  dns_label      = "coolifyvcn"    # DNS 해상도를 위한 라벨
  freeform_tags  = var.tags
}

# =============================================================================
# INTERNET GATEWAY
# =============================================================================
# 인터넷과의 연결을 제공하는 게이트웨이
# VCN 내부 리소스가 인터넷에 접근할 수 있도록 함
resource "oci_core_internet_gateway" "coolify_igw" {
  compartment_id = var.compartment_id
  vcn_id         = oci_core_vcn.coolify_vcn.id
  display_name   = "coolify-igw"
  enabled        = true # 게이트웨이 활성화
  freeform_tags  = var.tags
}

# =============================================================================
# ROUTE TABLE
# =============================================================================
# 네트워크 트래픽 라우팅 규칙 정의
# 서브넷에서 인터넷으로의 트래픽을 인터넷 게이트웨이로 라우팅
resource "oci_core_route_table" "coolify_rt" {
  compartment_id = var.compartment_id
  vcn_id         = oci_core_vcn.coolify_vcn.id
  display_name   = "coolify-rt"
  freeform_tags  = var.tags


  # 모든 인터넷 트래픽(0.0.0.0/0)을 인터넷 게이트웨이로 라우팅
  route_rules {
    network_entity_id = oci_core_internet_gateway.coolify_igw.id
    destination       = "0.0.0.0/0"  # 모든 목적지 (인터넷)
    destination_type  = "CIDR_BLOCK" # CIDR 블록 형태의 목적지
  }
}

# =============================================================================
# SUBNET
# =============================================================================
# 인스턴스가 배포될 서브넷 정의
# 퍼블릭 서브넷으로 구성하여 인터넷 접근 가능
resource "oci_core_subnet" "coolify_subnet" {
  compartment_id    = var.compartment_id
  vcn_id            = oci_core_vcn.coolify_vcn.id
  display_name      = "coolify-subnet"
  cidr_block        = "10.0.1.0/24"                          # 256개의 IP 주소 제공
  route_table_id    = oci_core_route_table.coolify_rt.id     # 위에서 정의한 라우트 테이블 사용
  security_list_ids = [oci_core_security_list.coolify_sl.id] # 보안 리스트 연결
  dns_label         = "coolifysubnet"                        # DNS 해상도를 위한 라벨
  freeform_tags     = var.tags
}


