#!/bin/bash
# 这是我的第一个shell脚本
echo "系统信息"
echo "主机名： $(hostname)"
echo "当前用户： $(whoami)"
echo "系统时间： $(date)"
echo "磁盘使用情况："
df -h | grep -v tmfs
