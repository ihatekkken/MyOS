#!/bin/bash

# 1. 检查 Python 是否安装
if ! command -v python3 &> /dev/null; then
    echo "❌ 错误: 未检测到 Python3，请先安装 Python3。"
    exit 1
fi

# 2. 创建虚拟环境 (可选，推荐)
if [ ! -d "myos" ]; then
    echo "📦 创建虚拟环境..."
    python3 -m venv myos
fi

# 3. 激活虚拟环境
source myos/bin/activate

# 4. 安装依赖
echo "⬇️ 安装依赖..."
pip install -r requirements.txt

# 5. 运行服务器
echo "🚀 启动服务器..."
echo "✅ 服务器运行在: http://0.0.0.0:1111"
echo "👉 请在 iOS App 设置中输入服务器 IP 地址 (使用 ifconfig 或 ip addr 查看)"
uvicorn main:app --host 0.0.0.0 --port 1111 --reload

