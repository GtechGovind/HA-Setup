global_defs {
    enable_script_security
}

vrrp_script chk_nginx {
    script "/etc/keepalived/check_nginx.sh"
    interval 2
    weight -20
    user keepalived_script
}

vrrp_instance VI_1 {
    state ${STATE}
    interface ${INTERFACE}
    virtual_router_id ${VRRP_ID}
    priority ${PRIORITY}
    advert_int 1

    authentication {
        auth_type PASS
        auth_pass ${VRRP_PASSWORD}
    }

    virtual_ipaddress {
        ${VIP}/${NETMASK}
    }

    track_script {
        chk_nginx
    }
}
