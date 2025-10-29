# Diffusion Policy 项目复现指南

本指南将帮助您完整地复现 Diffusion Policy 项目。

## 📋 项目概述

**Diffusion Policy** 是一个基于扩散模型的机器人模仿学习框架，用于从演示数据中学习机器人操控策略。

- **论文**: [Diffusion Policy: Visuomotor Policy Learning via Action Diffusion](https://diffusion-policy.cs.columbia.edu/)
- **应用场景**: 机器人操控、模仿学习、视觉运动策略
- **支持环境**: 仿真环境（Push-T、Kitchen、Block Pushing等）和真实机器人（UR5）

## 🛠️ 环境要求

### 硬件要求
- **GPU**: NVIDIA GPU with CUDA support (推荐 CUDA 11.6+)
- **内存**: 至少 16GB RAM
- **存储**: 至少 10GB 可用空间（用于数据集和模型）

### 软件要求
- **操作系统**: Ubuntu 20.04+ (推荐) 或 Ubuntu 22.04
- **Python**: 3.9 (通过 Conda 安装)
- **CUDA**: 11.6 (通过 Conda 安装)

## 📦 步骤 1: 安装系统依赖

首先，安装 MuJoCo 所需的系统库：

```bash
sudo apt update
sudo apt install -y libosmesa6-dev libgl1-mesa-glx libglfw3 patchelf
```

## 🐍 步骤 2: 安装 Conda/Mamba

如果您还没有安装 Conda，推荐使用 Mambaforge（比 Anaconda 更快）：

```bash
# 下载 Mambaforge 安装脚本
wget https://github.com/conda-forge/miniforge/releases/latest/download/Mambaforge-Linux-x86_64.sh

# 运行安装脚本
bash Mambaforge-Linux-x86_64.sh

# 按照提示完成安装，建议添加到 PATH
# 安装完成后，重新启动终端或运行：
source ~/.bashrc
```

如果您已有 Anaconda/Miniconda，也可以直接使用。

## 🔧 步骤 3: 创建 Conda 环境

在项目根目录下创建环境：

```bash
cd /home/user/diffusion_policy

# 使用 mamba (更快)
mamba env create -f conda_environment.yaml

# 或使用 conda
conda env create -f conda_environment.yaml
```

这将创建一个名为 `robodiff` 的环境，包含所有必需的依赖：
- PyTorch 1.12.1
- CUDA Toolkit 11.6
- Hydra (配置管理)
- Zarr (数据存储)
- 各种机器人仿真环境

激活环境：

```bash
conda activate robodiff
```

## 📊 步骤 4: 下载训练数据

### 4.1 创建数据目录

```bash
mkdir -p data
cd data
```

### 4.2 下载 Push-T 数据集

Push-T 是一个 2D 机器人推动任务，适合快速测试：

```bash
# 下载数据集 (约 150MB)
wget https://diffusion-policy.cs.columbia.edu/data/training/pusht.zip

# 解压
unzip pusht.zip && rm pusht.zip

# 返回项目根目录
cd ..
```

数据集包含：
- `pusht_cchi_v7_replay.zarr`: Zarr 格式的演示数据
- 包含图像观察、关键点和动作序列

### 4.3 （可选）下载其他数据集

其他可用数据集：
- **Kitchen**: `wget https://diffusion-policy.cs.columbia.edu/data/training/kitchen.zip`
- **Block Pushing**: `wget https://diffusion-policy.cs.columbia.edu/data/training/blockpush.zip`
- **Robomimic Tasks**: 访问 [数据页面](https://diffusion-policy.cs.columbia.edu/data/training/)

## ⚙️ 步骤 5: 下载配置文件

下载预配置的训练配置文件：

```bash
wget -O image_pusht_diffusion_policy_cnn.yaml \
  https://diffusion-policy.cs.columbia.edu/data/experiments/image/pusht/diffusion_policy_cnn/config.yaml
```

这个配置文件定义了：
- 模型架构（Diffusion UNet Hybrid）
- 训练超参数
- 数据集路径
- 评估设置

## 🚀 步骤 6: 训练模型

### 6.1 配置 WandB（可选但推荐）

[Weights & Biases](https://wandb.ai) 用于实验跟踪和可视化：

```bash
wandb login
```

如果不使用 WandB，可以在训练命令中添加 `logging.mode=offline`。

### 6.2 单种子训练

运行单个训练实验（seed=42，使用 GPU 0）：

```bash
python train.py \
  --config-dir=. \
  --config-name=image_pusht_diffusion_policy_cnn.yaml \
  training.seed=42 \
  training.device=cuda:0 \
  hydra.run.dir='data/outputs/${now:%Y.%m.%d}/${now:%H.%M.%S}_${name}_${task_name}'
```

**训练过程**:
- 默认训练 3050 个 epoch
- 每 50 个 epoch 进行一次评估
- 检查点保存在 `data/outputs/yyyy.mm.dd/hh.mm.ss_*` 目录
- 评估指标 `test/mean_score` 表示成功率

**预期训练时间**:
- 单 GPU (V100/A100): 约 8-12 小时
- 成功率应达到 85-95%

### 6.3 快速测试训练（验证设置）

如果只想验证环境配置正确，可以运行短期训练：

```bash
python train.py \
  --config-dir=. \
  --config-name=image_pusht_diffusion_policy_cnn.yaml \
  training.seed=42 \
  training.device=cuda:0 \
  training.num_epochs=100 \
  training.checkpoint_every=50 \
  training.rollout_every=50 \
  hydra.run.dir='data/outputs/test_run'
```

### 6.4 多种子并行训练（可选）

对于论文级别的实验，通常运行 3 个不同种子：

```bash
# 启动 Ray 集群
export CUDA_VISIBLE_DEVICES=0,1,2  # 选择要使用的 GPU
ray start --head --num-gpus=3

# 并行训练 3 个种子
python ray_train_multirun.py \
  --config-dir=. \
  --config-name=image_pusht_diffusion_policy_cnn.yaml \
  --seeds=42,43,44 \
  --monitor_key=test/mean_score \
  -- multi_run.run_dir='data/outputs/${now:%Y.%m.%d}/${now:%H.%M.%S}_${name}_${task_name}' \
  multi_run.wandb_name_base='${now:%Y.%m.%d-%H.%M.%S}_${name}_${task_name}'

# 完成后停止 Ray
ray stop
```

## 📈 步骤 7: 评估模型

### 7.1 评估训练的检查点

```bash
python eval.py \
  --checkpoint data/outputs/2023.03.01/20.02.03_*/checkpoints/latest.ckpt \
  --output_dir data/eval_output \
  --device cuda:0
```

评估结果包括：
- `eval_log.json`: 包含成功率和其他指标
- `media/`: 包含评估过程的视频

### 7.2 评估预训练检查点

您也可以下载并评估官方预训练模型：

```bash
# 下载预训练检查点
wget -P data/ \
  https://diffusion-policy.cs.columbia.edu/data/experiments/low_dim/pusht/diffusion_policy_cnn/train_0/checkpoints/epoch=0550-test_mean_score=0.969.ckpt

# 评估
python eval.py \
  --checkpoint data/epoch=0550-test_mean_score=0.969.ckpt \
  --output_dir data/pretrained_eval \
  --device cuda:0
```

## 📁 项目目录结构

成功复现后，您的目录结构应该如下：

```
/home/user/diffusion_policy/
├── diffusion_policy/           # 主代码包
│   ├── config/                 # 配置文件
│   ├── dataset/                # 数据加载
│   ├── policy/                 # 策略实现
│   ├── workspace/              # 训练管理
│   ├── model/                  # 神经网络模型
│   ├── env/                    # 环境实现
│   └── ...
├── data/                       # 数据目录
│   ├── pusht/                  # Push-T 数据集
│   │   └── pusht_cchi_v7_replay.zarr
│   └── outputs/                # 训练输出
│       └── 2023.03.01/
│           └── 20.02.03_*/
│               ├── checkpoints/
│               ├── .hydra/
│               ├── logs.json.txt
│               └── media/
├── train.py                    # 训练脚本
├── eval.py                     # 评估脚本
├── conda_environment.yaml      # Conda 环境配置
├── image_pusht_diffusion_policy_cnn.yaml  # 实验配置
└── README.md                   # 项目文档
```

## 🎯 验证复现成功

检查以下几点确认复现成功：

1. **环境安装成功**:
   ```bash
   conda activate robodiff
   python -c "import torch; print(f'PyTorch: {torch.__version__}, CUDA: {torch.cuda.is_available()}')"
   ```
   应输出：`PyTorch: 1.12.1, CUDA: True`

2. **数据加载正确**:
   ```bash
   python -c "import zarr; z = zarr.open('data/pusht/pusht_cchi_v7_replay.zarr', 'r'); print(z.tree())"
   ```

3. **训练开始成功**:
   - 检查 WandB 或 `data/outputs/*/logs.json.txt`
   - 应看到 loss 下降和 `test/mean_score` 指标

4. **评估运行成功**:
   - `data/eval_output/eval_log.json` 存在
   - `test/mean_score` 应在 0.85-0.95 范围内（对于完全训练的模型）

## 🔍 常见问题

### Q1: CUDA out of memory 错误
**解决方案**:
- 减小 batch size: `training.batch_size=64`（默认 256）
- 使用梯度累积: `training.gradient_accumulate_every=2`

### Q2: 训练速度慢
**解决方案**:
- 确保使用 GPU: `training.device=cuda:0`
- 检查 CUDA 和 PyTorch 兼容性
- 使用更快的数据加载: `dataloader.num_workers=8`

### Q3: wandb 登录问题
**解决方案**:
- 离线模式: 添加 `logging.mode=offline`
- 或设置环境变量: `export WANDB_MODE=offline`

### Q4: MuJoCo 相关错误
**解决方案**:
```bash
# 确保系统库已安装
sudo apt install -y libosmesa6-dev libgl1-mesa-glx libglfw3

# 如果使用远程服务器，设置虚拟显示
export MUJOCO_GL=egl
```

## 📚 进阶使用

### 尝试不同的任务

```bash
# Kitchen 任务
python train.py --config-name=train_diffusion_unet_lowdim_workspace task=kitchen_lowdim

# Block Pushing 任务
python train.py --config-name=train_diffusion_unet_lowdim_workspace task=blockpush_lowdim
```

### 尝试不同的方法

```bash
# IBC baseline
python train.py --config-name=train_ibc_dfo_lowdim_workspace task=pusht_lowdim

# BET baseline
python train.py --config-name=train_bet_lowdim_workspace task=pusht_lowdim
```

## 🤖 真实机器人部署（可选）

如果您有 UR5 机器人和 RealSense 摄像头：

1. 安装额外依赖:
   ```bash
   conda env create -f conda_environment_real.yaml
   ```

2. 收集演示数据:
   ```bash
   python demo_real_robot.py -o data/demo_pusht_real --robot_ip 192.168.0.204
   ```

3. 训练真实机器人策略:
   ```bash
   python train.py --config-name=train_diffusion_unet_real_image_workspace \
     task.dataset_path=data/demo_pusht_real
   ```

4. 评估:
   ```bash
   python eval_real_robot.py -i data/outputs/*/checkpoints/latest.ckpt \
     -o data/eval_real --robot_ip 192.168.0.204
   ```

## 📖 参考资源

- **项目主页**: https://diffusion-policy.cs.columbia.edu/
- **论文**: [Diffusion Policy: Visuomotor Policy Learning via Action Diffusion](https://diffusion-policy.cs.columbia.edu/#paper)
- **Google Colab**:
  - [状态版本](https://colab.research.google.com/drive/1gxdkgRVfM55zihY9TFLja97cSVZOZq2B)
  - [视觉版本](https://colab.research.google.com/drive/18GIHeOQ5DyjMN8iIRZL2EKZ0745NLIpg)
- **预训练模型**: https://diffusion-policy.cs.columbia.edu/data/experiments/

## 🙋 获取帮助

如果遇到问题：
1. 检查本指南的"常见问题"部分
2. 查看原项目的 [README.md](README.md)
3. 访问 [GitHub Issues](https://github.com/real-stanford/diffusion_policy)

---

**复现完成！** 🎉

现在您已经成功复现了 Diffusion Policy 项目，可以开始探索扩散模型在机器人学习中的应用了。
