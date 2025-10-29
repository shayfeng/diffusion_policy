#!/bin/bash
# Diffusion Policy 快速开始脚本
# 用法: bash quickstart.sh [mode]
# 模式: test (快速测试), train (完整训练), eval (评估)

set -e

# 颜色定义
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
RED='\033[0;31m'
NC='\033[0m'

echo "=========================================="
echo "Diffusion Policy 快速开始"
echo "=========================================="
echo ""

# 检查 conda 环境
check_conda_env() {
    if [[ "$CONDA_DEFAULT_ENV" != "robodiff" ]]; then
        echo -e "${RED}错误: 请先激活 conda 环境${NC}"
        echo "运行: conda activate robodiff"
        exit 1
    fi
    echo -e "${GREEN}✓ Conda 环境 'robodiff' 已激活${NC}"
}

# 检查数据
check_data() {
    if [ ! -d "data/pusht" ]; then
        echo -e "${RED}错误: 未找到训练数据${NC}"
        echo "运行: bash download_data.sh pusht"
        exit 1
    fi
    echo -e "${GREEN}✓ 训练数据已准备${NC}"
}

# 检查配置文件
check_config() {
    if [ ! -f "image_pusht_diffusion_policy_cnn.yaml" ]; then
        echo -e "${YELLOW}警告: 未找到配置文件，正在下载...${NC}"
        wget -O image_pusht_diffusion_policy_cnn.yaml \
          https://diffusion-policy.cs.columbia.edu/data/experiments/image/pusht/diffusion_policy_cnn/config.yaml
    fi
    echo -e "${GREEN}✓ 配置文件已准备${NC}"
}

# 检查 GPU
check_gpu() {
    if python -c "import torch; exit(0 if torch.cuda.is_available() else 1)" 2>/dev/null; then
        local gpu_count=$(python -c "import torch; print(torch.cuda.device_count())")
        echo -e "${GREEN}✓ 检测到 ${gpu_count} 个 GPU${NC}"
        return 0
    else
        echo -e "${YELLOW}⚠ 未检测到 GPU，将使用 CPU（速度较慢）${NC}"
        return 1
    fi
}

# 快速测试训练
test_train() {
    echo ""
    echo -e "${BLUE}=========================================="
    echo "模式: 快速测试训练"
    echo -e "==========================================${NC}"
    echo "这将运行 100 个 epoch 的训练来验证环境设置"
    echo "预计时间: 5-15 分钟"
    echo ""

    python train.py \
      --config-dir=. \
      --config-name=image_pusht_diffusion_policy_cnn.yaml \
      training.seed=42 \
      training.device=cuda:0 \
      training.num_epochs=100 \
      training.checkpoint_every=50 \
      training.rollout_every=50 \
      logging.mode=offline \
      hydra.run.dir='data/outputs/test_run'

    echo ""
    echo -e "${GREEN}✓ 测试训练完成！${NC}"
    echo "输出位置: data/outputs/test_run/"
    echo ""
}

# 完整训练
full_train() {
    echo ""
    echo -e "${BLUE}=========================================="
    echo "模式: 完整训练"
    echo -e "==========================================${NC}"
    echo "这将运行完整的 3050 个 epoch 训练"
    echo "预计时间: 8-12 小时（单 GPU）"
    echo ""
    read -p "是否继续? (y/N) " -n 1 -r
    echo
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        echo "取消训练"
        exit 0
    fi

    # 询问是否使用 wandb
    echo ""
    read -p "是否使用 WandB 记录训练? (y/N) " -n 1 -r
    echo
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        LOGGING_MODE=""
    else
        LOGGING_MODE="logging.mode=offline"
    fi

    echo ""
    echo "开始训练..."
    python train.py \
      --config-dir=. \
      --config-name=image_pusht_diffusion_policy_cnn.yaml \
      training.seed=42 \
      training.device=cuda:0 \
      ${LOGGING_MODE} \
      hydra.run.dir='data/outputs/${now:%Y.%m.%d}/${now:%H.%M.%S}_${name}_${task_name}'

    echo ""
    echo -e "${GREEN}✓ 训练完成！${NC}"
    echo "检查点位置: data/outputs/"
    echo ""
}

# 评估模型
eval_model() {
    echo ""
    echo -e "${BLUE}=========================================="
    echo "模式: 评估模型"
    echo -e "==========================================${NC}"
    echo ""

    # 查找最新的检查点
    local latest_ckpt=$(find data/outputs -name "latest.ckpt" -type f -printf '%T@ %p\n' | sort -n | tail -1 | cut -f2- -d" ")

    if [ -z "$latest_ckpt" ]; then
        echo -e "${RED}错误: 未找到训练检查点${NC}"
        echo "请先运行训练，或下载预训练模型"
        echo ""
        echo "下载预训练模型:"
        echo "  mkdir -p data/pretrained"
        echo "  wget -P data/pretrained \\"
        echo "    https://diffusion-policy.cs.columbia.edu/data/experiments/low_dim/pusht/diffusion_policy_cnn/train_0/checkpoints/epoch=0550-test_mean_score=0.969.ckpt"
        exit 1
    fi

    echo "找到检查点: ${latest_ckpt}"
    echo ""

    # 运行评估
    python eval.py \
      --checkpoint "${latest_ckpt}" \
      --output_dir data/eval_output \
      --device cuda:0

    echo ""
    echo -e "${GREEN}✓ 评估完成！${NC}"
    echo "结果位置: data/eval_output/"
    echo ""
    echo "查看结果:"
    echo "  cat data/eval_output/eval_log.json"
    echo ""
}

# 显示使用说明
show_usage() {
    echo "用法: bash quickstart.sh [mode]"
    echo ""
    echo "可用模式:"
    echo "  test   - 快速测试训练（100 epochs，约 5-15 分钟）"
    echo "  train  - 完整训练（3050 epochs，约 8-12 小时）"
    echo "  eval   - 评估训练好的模型"
    echo ""
    echo "示例:"
    echo "  bash quickstart.sh test     # 快速测试"
    echo "  bash quickstart.sh train    # 完整训练"
    echo "  bash quickstart.sh eval     # 评估模型"
    echo ""
}

# 主逻辑
main() {
    local mode=${1:-""}

    # 基础检查
    check_conda_env
    check_data
    check_config
    check_gpu

    echo ""

    # 根据模式执行
    case $mode in
        test)
            test_train
            ;;
        train)
            full_train
            ;;
        eval)
            eval_model
            ;;
        "")
            show_usage
            read -p "请选择模式 [test/train/eval]: " mode
            main "$mode"
            ;;
        *)
            echo -e "${RED}错误: 未知模式 '${mode}'${NC}"
            echo ""
            show_usage
            exit 1
            ;;
    esac
}

main "$@"
