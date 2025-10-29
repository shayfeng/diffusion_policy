#!/bin/bash
# Diffusion Policy 项目安装脚本
# 用法: bash setup.sh

set -e  # 遇到错误时退出

echo "=========================================="
echo "Diffusion Policy 环境设置"
echo "=========================================="
echo ""

# 颜色定义
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m' # No Color

# 检查是否为 root 用户
if [ "$EUID" -eq 0 ]; then
    SUDO=""
else
    SUDO="sudo"
fi

# 步骤 1: 安装系统依赖
echo -e "${YELLOW}[1/4] 安装系统依赖...${NC}"
echo "这将安装 MuJoCo 所需的系统库"
$SUDO apt update
$SUDO apt install -y libosmesa6-dev libgl1-mesa-glx libglfw3 patchelf
echo -e "${GREEN}✓ 系统依赖安装完成${NC}"
echo ""

# 步骤 2: 检查 Conda/Mamba 是否已安装
echo -e "${YELLOW}[2/4] 检查 Conda/Mamba 安装...${NC}"
if command -v conda &> /dev/null; then
    echo -e "${GREEN}✓ Conda 已安装: $(conda --version)${NC}"
elif command -v mamba &> /dev/null; then
    echo -e "${GREEN}✓ Mamba 已安装: $(mamba --version)${NC}"
else
    echo -e "${RED}✗ 未找到 Conda/Mamba${NC}"
    echo ""
    echo "请按照以下步骤安装 Mambaforge:"
    echo "  1. 下载安装脚本:"
    echo "     wget https://github.com/conda-forge/miniforge/releases/latest/download/Mambaforge-Linux-x86_64.sh"
    echo "  2. 运行安装:"
    echo "     bash Mambaforge-Linux-x86_64.sh"
    echo "  3. 重启终端后重新运行此脚本"
    echo ""
    echo "或者访问: https://github.com/conda-forge/miniforge#mambaforge"
    exit 1
fi
echo ""

# 步骤 3: 创建 Conda 环境
echo -e "${YELLOW}[3/4] 创建 Conda 环境 'robodiff'...${NC}"
echo "这可能需要 10-20 分钟，请耐心等待..."

# 检查环境是否已存在
if conda env list | grep -q "^robodiff "; then
    echo -e "${YELLOW}环境 'robodiff' 已存在${NC}"
    read -p "是否要删除并重新创建? (y/N) " -n 1 -r
    echo
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        conda env remove -n robodiff -y
        echo "正在创建新环境..."
    else
        echo "跳过环境创建"
        echo ""
        echo -e "${GREEN}✓ 使用现有环境${NC}"
        echo ""
        echo -e "${YELLOW}[4/4] 设置完成!${NC}"
        echo ""
        echo "=========================================="
        echo "下一步操作:"
        echo "=========================================="
        echo "1. 激活环境:"
        echo "   conda activate robodiff"
        echo ""
        echo "2. 下载数据:"
        echo "   bash download_data.sh"
        echo ""
        echo "3. 开始训练:"
        echo "   bash quickstart.sh"
        echo ""
        echo "详细指南请查看: REPRODUCTION_GUIDE_CN.md"
        echo "=========================================="
        exit 0
    fi
fi

# 使用 mamba 或 conda 创建环境
if command -v mamba &> /dev/null; then
    mamba env create -f conda_environment.yaml
else
    conda env create -f conda_environment.yaml
fi

echo -e "${GREEN}✓ Conda 环境创建完成${NC}"
echo ""

# 步骤 4: 完成
echo -e "${YELLOW}[4/4] 设置完成!${NC}"
echo ""
echo "=========================================="
echo "下一步操作:"
echo "=========================================="
echo "1. 激活环境:"
echo "   conda activate robodiff"
echo ""
echo "2. 验证安装:"
echo "   python -c \"import torch; print('PyTorch:', torch.__version__, 'CUDA:', torch.cuda.is_available())\""
echo ""
echo "3. 下载数据:"
echo "   bash download_data.sh"
echo ""
echo "4. 开始训练:"
echo "   bash quickstart.sh"
echo ""
echo "详细指南请查看: REPRODUCTION_GUIDE_CN.md"
echo "=========================================="
