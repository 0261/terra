# =============================================================================
# STORAGE CONFIGURATION
# =============================================================================
# 이 파일은 Coolify 서버를 위한 추가 스토리지 리소스를 정의합니다.
# Docker 컨테이너, 이미지, 볼륨 등을 저장할 별도의 데이터 볼륨을 생성하고
# 인스턴스에 연결합니다.
# =============================================================================

# =============================================================================
# ADDITIONAL DATA VOLUME
# =============================================================================

# 추가 데이터 볼륨 생성
# Docker 데이터, 애플리케이션 파일, 백업 등을 저장할 별도 볼륨
# 부트 볼륨과 분리하여 데이터 보존성과 성능 향상
resource "oci_core_volume" "coolify_data_volume" {
  compartment_id      = var.compartment_id
  availability_domain = data.oci_identity_availability_domains.ads.availability_domains[0].name
  display_name        = "coolify-data-volume"
  size_in_gbs         = 100 # 100GB 크기의 볼륨
  # 볼륨 성능 타입: Balanced (기본값) - 가격과 성능의 균형
  # 필요시 Higher Performance 또는 Ultra High Performance 선택 가능
  freeform_tags = var.tags
}

# =============================================================================
# VOLUME ATTACHMENT
# =============================================================================

# 볼륨을 인스턴스에 연결
# 생성된 데이터 볼륨을 Coolify 인스턴스에 마운트
resource "oci_core_volume_attachment" "coolify_data_volume_attachment" {
  attachment_type = "paravirtualized" # 준가상화 연결 (성능 최적화)
  instance_id     = oci_core_instance.coolify_instance.id
  volume_id       = oci_core_volume.coolify_data_volume.id
  display_name    = "coolify-data-volume-attachment"
  device          = "/dev/oracleoci/oraclevdb" # 디바이스 경로 (Linux에서 /dev/sdb로 인식)

  # 참고: 볼륨 연결 후 인스턴스 내에서 다음 명령으로 마운트 필요:
  # sudo mkfs.ext4 /dev/sdb
  # sudo mkdir /data
  # sudo mount /dev/sdb /data
  # sudo echo '/dev/sdb /data ext4 defaults 0 2' >> /etc/fstab
}
