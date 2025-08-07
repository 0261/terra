# =============================================================================
# COMPUTE INFRASTRUCTURE
# =============================================================================
# 이 파일은 Coolify 서버를 위한 컴퓨트 인스턴스와 관련 리소스를 정의합니다.
# Ubuntu 22.04 LTS 기반의 인스턴스를 생성하고 고정 IP를 할당합니다.
# =============================================================================

# =============================================================================
# DATA SOURCES
# =============================================================================

# 가용 도메인(Availability Domain) 조회
# OCI 리전 내에서 사용 가능한 가용 도메인 목록을 가져옴
# 인스턴스 배포 시 첫 번째 가용 도메인을 사용
data "oci_identity_availability_domains" "ads" {
  compartment_id = var.compartment_id
}

# Ubuntu 이미지 조회
# 지정된 인스턴스 타입에 맞는 최신 Ubuntu 22.04 LTS 이미지를 검색
data "oci_core_images" "ubuntu_images" {
  compartment_id           = var.compartment_id
  operating_system         = "Canonical Ubuntu" # Ubuntu 운영체제
  operating_system_version = "22.04"            # Ubuntu 22.04 LTS
  shape                    = var.instance_shape # 지정된 인스턴스 타입
  sort_by                  = "TIMECREATED"      # 생성 시간으로 정렬
  sort_order               = "DESC"             # 최신순 정렬 (가장 최신 이미지 사용)
}

# =============================================================================
# COMPUTE INSTANCE
# =============================================================================

# Coolify 서버 인스턴스 생성
# Docker와 Coolify를 실행할 메인 서버 인스턴스
resource "oci_core_instance" "coolify_instance" {
  compartment_id      = var.compartment_id
  availability_domain = data.oci_identity_availability_domains.ads.availability_domains[0].name
  display_name        = "coolify-server"
  shape               = var.instance_shape # 인스턴스 타입 (예: VM.Standard.A1.Flex)

  # 인스턴스 사양 설정 (Flexible Shape용)
  shape_config {
    ocpus         = var.instance_ocpus     # CPU 코어 수
    memory_in_gbs = var.instance_memory_gb # 메모리 크기 (GB)
  }

  # 부팅 이미지 설정
  source_details {
    source_type             = "image"                                         # 이미지에서 부팅
    source_id               = data.oci_core_images.ubuntu_images.images[0].id # 최신 Ubuntu 이미지 사용
    boot_volume_size_in_gbs = 50                                              # 부트 볼륨 50GB로 제한 (비용 최적화)
  }

  # 가상 네트워크 인터페이스 카드(VNIC) 설정
  create_vnic_details {
    subnet_id        = oci_core_subnet.coolify_subnet.id
    display_name     = "coolify-vnic"
    assign_public_ip = false     # 동적 IP 할당 비활성화 (고정 IP 사용 위해)
    hostname_label   = "coolify" # 인스턴스 호스트명
  }

  # 인스턴스 메타데이터 설정
  metadata = {
    ssh_authorized_keys = var.ssh_public_key # SSH 공개 키 등록
    # 초기 설정 스크립트 실행 (base64 인코딩)
    user_data = base64encode(templatefile("${path.module}/user_data.sh", {
      domain_name = local.coolify_fqdn != "" ? local.coolify_fqdn : ""
    }))
  }

  preserve_boot_volume = false # 인스턴스 종료 시 부트 볼륨 보존

  freeform_tags = var.tags


  # 라이프사이클 관리 (주석 처리됨)
  # 프로덕션 환경에서는 아래 주석을 해제하여 실수로 인한 변경/삭제 방지
  lifecycle {
    # 이미 생성된 인스턴스의 특정 속성 변경을 무시
    ignore_changes = [
      metadata["user_data"],       # user_data 변경 무시
      source_details[0].source_id, # 이미지 ID 변경 무시
      defined_tags,                # 태그 변경 무시
      freeform_tags,               # 프리폼 태그 변경 무시
    ]

    # 인스턴스 삭제 방지 (실수로 destroy 방지)
    # prevent_destroy = true
  }
}

# =============================================================================
# RESERVED PUBLIC IP CONFIGURATION
# =============================================================================

# 인스턴스의 VNIC 연결 정보 조회
# 생성된 인스턴스의 네트워크 인터페이스 정보를 가져옴
data "oci_core_vnic_attachments" "coolify_vnic_attachments" {
  compartment_id = var.compartment_id
  instance_id    = oci_core_instance.coolify_instance.id
}

# VNIC 세부 정보 조회
# 실제 VNIC의 상세 정보를 가져옴
data "oci_core_vnic" "coolify_vnic" {
  vnic_id = data.oci_core_vnic_attachments.coolify_vnic_attachments.vnic_attachments[0].vnic_id
}

# Private IP 정보 조회
# VNIC의 primary private IP 정보를 가져옴
data "oci_core_private_ips" "coolify_private_ips" {
  vnic_id = data.oci_core_vnic.coolify_vnic.id
}

# 고정 공인 IP 할당
# 인스턴스의 primary private IP에 예약된 공인 IP를 할당
# 인스턴스 재시작/재생성 시에도 동일한 IP 주소 유지
resource "oci_core_public_ip" "coolify_ip_assignment" {
  compartment_id = var.compartment_id
  display_name   = "coolify-reserved-ip"
  lifetime       = "RESERVED"                                                      # 예약된 IP (영구적)
  private_ip_id  = data.oci_core_private_ips.coolify_private_ips.private_ips[0].id # Primary private IP ID
  freeform_tags  = var.tags

  # 인스턴스가 먼저 생성된 후 IP 할당
  depends_on = [oci_core_instance.coolify_instance]

  lifecycle {
    prevent_destroy = true # 실수로 IP 삭제 방지
  }
}
