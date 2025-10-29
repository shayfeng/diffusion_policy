#!/bin/bash
# Diffusion Policy 数据下载脚本
# 用法: bash download_data.sh [dataset_name]
# 可选数据集: pusht, kitchen, blockpush, all

set -e

# 颜色定义
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
RED='\033[0;31m'
NC='\033[0m'

echo "=========================================="
echo "Diffusion Policy 数据下载"
echo "=========================================="
echo ""

# 创建数据目录
mkdir -p data
cd data

# 基础 URL
BASE_URL="https://diffusion-policy.cs.columbia.edu/data/training"

# 函数: 下载并解压数据集
download_dataset() {
    local dataset=$1
    local filename="${dataset}.zip"
    local url="${BASE_URL}/${filename}"

    echo -e "${YELLOW}下载 ${dataset} 数据集...${NC}"

    # 检查是否已存在
    if [ -d "${dataset}" ]; then
        echo -e "${YELLOW}数据集 '${dataset}' 已存在${NC}"
        read -p "是否要重新下载? (y/N) " -n 1 -r
        echo
        if [[ ! $REPLY =~ ^[Yy]$ ]]; then
            echo "跳过 ${dataset}"
            return
        fi
        rm -rf "${dataset}"
    fi

    # 下载
    echo "从 ${url} 下载..."
    wget "${url}" -O "${filename}"

    # 解压
    echo "解压中..."
    unzip -q "${filename}"

    # 清理
    rm "${filename}"

    echo -e "${GREEN}✓ ${dataset} 数据集下载完成${NC}"
    echo ""
}

# 显示数据集信息
show_dataset_info() {
    echo -e "${BLUE}可用数据集:${NC}"
    echo ""
    echo "1. pusht (~150MB)"
    echo "   - 2D 机器人推动任务"
    echo "   - 包含图像观察"
    echo "   - 适合快速测试"
    echo ""
    echo "2. kitchen (~2GB)"
    echo "   - 厨房操控任务"
    echo "   - 7自由度机械臂"
    echo "   - 多步骤任务"
    echo ""
    echo "3. blockpush (~500MB)"
    echo "   - 方块推动任务"
    echo "   - 适合低维状态测试"
    echo ""
    echo "4. all"
    echo "   - 下载所有数据集"
    echo ""
}

# 主逻辑
if [ $# -eq 0 ]; then
    show_dataset_info
    read -p "请选择要下载的数据集 [pusht/kitchen/blockpush/all]: " dataset
else
    dataset=$1
fi

case $dataset in
    pusht)
        download_dataset "pusht"
        ;;
    kitchen)
        download_dataset "kitchen"
        ;;
    blockpush)
        download_dataset "blockpush"
        ;;
    all)
        download_dataset "pusht"
        download_dataset "kitchen"
        download_dataset "blockpush"
        ;;
    *)
        echo -e "${RED}错误: 未知数据集 '${dataset}'${NC}"
        echo ""
        show_dataset_info
        exit 1
        ;;
esac

# 返回项目根目录
cd ..

# 下载配置文件
echo -e "${YELLOW}下载实验配置文件...${NC}"
if [ ! -f "image_pusht_diffusion_policy_cnn.yaml" ]; then
    wget -O image_pusht_diffusion_policy_cnn.yaml \
      "${BASE_URL}/../experiments/image/pusht/diffusion_policy_cnn/config.yaml"
    echo -e "${GREEN}✓ 配置文件下载完成${NC}"
else
    echo -e "${YELLOW}配置文件已存在，跳过${NC}"
fi

echo ""
echo "=========================================="
echo "数据下载完成!"
echo "=========================================="
echo ""
echo "数据集位置: $(pwd)/data/"
echo ""
echo "目录结构:"
if [ -d "data/pusht" ]; then
    echo "  data/pusht/"
    echo "    └── pusht_cchi_v7_replay.zarr"
fi
if [ -d "data/kitchen" ]; then
    echo "  data/kitchen/"
fi
if [ -d "data/blockpush" ]; then
    echo "  data/blockpush/"
fi
echo ""
echo "下一步: 运行 'bash quickstart.sh' 开始训练"
echo "=========================================="
