global:
  scrape_interval: 15s

scrape_configs:
  - job_name: "nodes"
    static_configs:
      - targets:
        - "${NODE_A_IP}:9100"
        - "${NODE_B_IP}:9100"
