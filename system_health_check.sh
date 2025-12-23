#!/bin/bash
# system_health_check.sh
# 作者：hackcr
# 功能：系统健康检查工具

# 定义颜色输出
red='\033[0;31m'
green='\033[0;32m'
yellow='\033[0;33m'
nc='\033[0m'

# 日志文件
LOG_FILE="/home/shelltest/logs/system_healthy_$(date +%Y%m%d).log"

log_message() {
    echo "$(date '+%Y-%m-%d %H:%M:%S') - $1" | tee -a $LOG_FILE
}

check_cpu() {
    local cpu_threshold=80
    # 修正命令替换语法和awk引号问题
    local cpu_usage=$(top -bn1 | grep "Cpu(s)" | awk '{print $2}' | cut -d'%' -f1)
    
    log_message "检查CPU使用率..."
    echo "当前CPU使用率：${cpu_usage}%"
    
    if (( $(echo "$cpu_usage > $cpu_threshold" | bc -l) )); then
        log_message "${red}警告：CPU使用率超过${cpu_threshold}%${nc}"
        return 1
    else
        log_message "${green}CPU使用率正常${nc}"
        return 0
    fi
}

check_memory() {
    local mem_threshold=85  # 阈值85%
    local mem_usage=$(free | grep Mem | awk '{print $3/$2 * 100.0}')
    
    log_message "检查内存使用率..."
    printf "内存使用率: %.2f%%\n" $mem_usage
    
    if (( $(echo "$mem_usage > $mem_threshold" | bc -l) )); then
        log_message "${red}警告：内存使用率超过${mem_threshold}%${nc}"
        return 1
    else
        log_message "${green}内存使用率正常${nc}"
        return 0
    fi
}

check_disk() {
    local disk_threshold=85
    local disk_usage=$(df -h / | awk 'NR==2 {print $5}' | sed 's/%//')
    
    log_message "检查根分区磁盘使用率..."
    echo "根分区使用率: ${disk_usage}%"
    
    if [ $disk_usage -gt $disk_threshold ]; then
        log_message "${red}警告：磁盘使用率超过${disk_threshold}%${nc}"
        return 1
    else
        log_message "${green}磁盘使用率正常${nc}"
        return 0
    fi
}

check_service() {
    local services=("sshd" "crond")  # 添加你需要检查的服务
    
    log_message "检查关键服务状态..."
    
    for service in "${services[@]}"; do
        if systemctl is-active --quiet $service; then
            echo "${green}服务 $service 运行正常${nc}"
        else
            echo "${red}警告：服务 $service 未运行${nc}"
            return 1
        fi
    done
    return 0
}

# 生成HTML报告
generate_html_report() {
    local report_file="/home/shelltest/logs/system_health_report_$(date +%Y%m%d_%H%M%S).html"
    
    cat > $report_file << EOF
<!DOCTYPE html>
<html>
<head>
    <title>系统健康检查报告 - $(date '+%Y-%m-%d %H:%M:%S')</title>
    <style>
        body { font-family: Arial, sans-serif; margin: 20px; }
        .header { background: #333; color: white; padding: 10px; }
        .check-item { margin: 10px 0; padding: 10px; border: 1px solid #ddd; }
        .pass { background: #d4edda; }
        .fail { background: #f8d7da; }
    </style>
</head>
<body>
    <div class="header">
        <h1>系统健康检查报告</h1>
        <p>生成时间: $(date '+%Y-%m-%d %H:%M:%S')</p>
        <p>主机名: $(hostname)</p>
    </div>
EOF
    
    # 这里可以添加动态内容
    echo "<h2>系统概览</h2>" >> $report_file
    echo "<pre>" >> $report_file
    uptime >> $report_file
    echo "</pre>" >> $report_file
    
    echo "<h2>磁盘使用情况</h2>" >> $report_file
    echo "<pre>" >> $report_file
    df -h >> $report_file
    echo "</pre>" >> $report_file
    
    cat >> $report_file << EOF
</body>
</html>
EOF
    
    log_message "HTML报告已生成: $report_file"
    echo "报告文件: $report_file"
}

send_alert() {
    local subject="系统警报 - $(hostname) - $(date '+%Y-%m-%d %H:%M')"
    local body="系统检测到异常，请立即检查！\n\n详细信息请查看日志：$LOG_FILE"
    
    # 如果有mail命令配置，可以发送邮件
    # echo -e "$body" | mail -s "$subject" your-email@example.com
    
    log_message "警报已发送"
}

main() {
    log_message "=== 开始系统健康检查 ==="
    
    local error_count=0
    
    # 执行各项检查
    check_cpu || ((error_count++))
    check_memory || ((error_count++))
    check_disk || ((error_count++))
    check_service || ((error_count++))
    
    # 生成报告
    generate_html_report
    
    # 总结
    log_message "=== 检查完成 ==="
    log_message "共发现 $error_count 个问题"
    
    if [ $error_count -gt 0 ]; then
        log_message "${yellow}建议：部分检查项异常，请及时处理${nc}"
        send_alert
    else
        log_message "${green}所有检查项正常${nc}"
    fi
}

# 异常处理
trap 'log_message "脚本被中断"; exit 1' INT TERM

# 执行主函数
main