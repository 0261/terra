# =============================================================================
# SECURITY CONFIGURATION
# =============================================================================
# 이 파일은 Coolify 서버를 위한 네트워크 보안 규칙을 정의합니다.
# 인바운드(Ingress) 및 아웃바운드(Egress) 트래픽 제어를 통해
# 필요한 포트만 개방하여 보안을 유지합니다.
# =============================================================================

# =============================================================================
# SECURITY LIST
# =============================================================================
# OCI의 보안 리스트: 서브넷 레벨에서 적용되는 방화벽 규칙
# 인스턴스로 들어오고 나가는 트래픽을 제어
resource "oci_core_security_list" "coolify_sl" {
  compartment_id = var.compartment_id
  vcn_id         = oci_core_vcn.coolify_vcn.id
  display_name   = "coolify-security-list"
  freeform_tags  = var.tags


  # =============================================================================
  # EGRESS RULES (아웃바운드 트래픽)
  # =============================================================================
  # 인스턴스에서 외부로 나가는 모든 트래픽 허용
  # 패키지 업데이트, Docker 이미지 다운로드, 외부 API 호출 등을 위해 필요
  egress_security_rules {
    protocol    = "all"       # 모든 프로토콜 (TCP, UDP, ICMP 등)
    destination = "0.0.0.0/0" # 모든 목적지 (인터넷 전체)
    description = "Allow all outbound traffic"
  }

  # =============================================================================
  # INGRESS RULES (인바운드 트래픽)
  # =============================================================================

  # SSH 접근 (포트 22)
  # 서버 관리 및 유지보수를 위한 SSH 연결 허용
  ingress_security_rules {
    protocol    = "6"         # TCP 프로토콜
    source      = "0.0.0.0/0" # 모든 소스 IP에서 접근 허용
    description = "SSH access for server management"
    tcp_options {
      min = 22 # SSH 표준 포트
      max = 22
    }
  }

  # HTTP 접근 (포트 80)
  # 웹 서비스 및 Let's Encrypt 인증서 발급을 위한 HTTP 트래픽
  ingress_security_rules {
    protocol    = "6"         # TCP 프로토콜
    source      = "0.0.0.0/0" # 모든 소스 IP에서 접근 허용
    description = "HTTP access for web services and SSL certificate validation"
    tcp_options {
      min = 80 # HTTP 표준 포트
      max = 80
    }
  }

  # HTTPS 접근 (포트 443)
  # 보안 웹 서비스를 위한 HTTPS 트래픽
  ingress_security_rules {
    protocol    = "6"         # TCP 프로토콜
    source      = "0.0.0.0/0" # 모든 소스 IP에서 접근 허용
    description = "HTTPS access for secure web services"
    tcp_options {
      min = 443 # HTTPS 표준 포트
      max = 443
    }
  }

  # Coolify WebSocket (포트 6001)
  # Coolify 실시간 통신을 위한 WebSocket 연결
  ingress_security_rules {
    protocol    = "6"         # TCP 프로토콜
    source      = "0.0.0.0/0" # 모든 소스 IP에서 접근 허용
    description = "Coolify WebSocket for real-time communication"
    tcp_options {
      min = 6001 # Coolify WebSocket 포트
      max = 6001
    }
  }

  # Coolify UI (포트 8000)
  # Coolify 관리 인터페이스 접근
  ingress_security_rules {
    protocol    = "6"         # TCP 프로토콜
    source      = "0.0.0.0/0" # 모든 소스 IP에서 접근 허용
    description = "Coolify management interface"
    tcp_options {
      min = 8000 # Coolify UI 포트
      max = 8000
    }
  }

  # Docker Swarm 관리 (포트 2377)
  # Docker Swarm 클러스터 관리를 위한 내부 통신
  # 보안상 VCN 내부 트래픽으로만 제한
  ingress_security_rules {
    protocol    = "6"           # TCP 프로토콜
    source      = "10.0.0.0/16" # VCN 내부 트래픽으로만 제한
    description = "Docker Swarm cluster management (internal only)"
    tcp_options {
      min = 2377 # Docker Swarm 관리 포트
      max = 2377
    }
  }
}
