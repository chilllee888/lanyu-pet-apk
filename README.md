# 《澜屿居》Android 3D 正式工程（Godot 4.3 · Phase 2）

本工程基于你最终敲定的**动森式紧凑 3D 小岛、三只定版精灵（霜汐狐 / 星澜幼鲸 / 暖灯小浣熊）**及六大核心生活学习系统构建，内置 **GitHub Actions 免费云端自动打包 `.apk` 流水线**。

## Phase 2 已全部接通的模块

1. **室内 3D 家园 ↔ 动森式紧凑 3D 小岛一键切换** (`scripts/main_home_3d.gd`)
   - 室内含植物墙、海洋水族箱、音乐角与三只定版精灵同屏陪伴；支持晴/雨夜切换、竖屏极简托管与中英语音互动。
   - 小岛紧凑串联四大节点：山坡家园、玻璃海洋水族馆、阳光钓鱼码头、发光秘境石门。
2. **真实植物养护系统** (`scripts/ui/plant_care_panel.gd`)
   - 内置**蝴蝶兰、上板鹿角蕨、龟背竹**，模拟气根干湿、喷雾湿度、抽花剑/包板/开背生长进度、宠物协同养护与英文学名朗读。
3. **海景厨房真实跟练做饭** (`scripts/ui/cooking_panel.gd`)
   - 内置 3 道真实家常菜分步演示（蒜香黄油虾仁、番茄滑蛋拌面、照烧嫩煎鸡腿排），带克重配料、火候倒计时与语音播报。
4. **海边钓鱼 + 真实海洋水族馆** (`scripts/ui/fishing_aquarium_panel.gd`)
   - 节奏收竿钓鱼小游戏，钓到的小丑鱼、蓝倒吊、海马、魔鬼鱼、黑鳍礁鲨直接送入水族馆饲养、换水与听英文名。
5. **EarMaster 级自适应视唱练耳** (`scripts/ui/ear_training_panel.gd`, `scripts/autoload/audio_synth.gd`)
   - 音程 / 和弦 / 音阶三模式 + 迷你试音钢琴键 + 长期弱点追踪。
6. **零基础到流利自适应英语** (`scripts/ui/english_panel.gd`)
   - 融合植物、厨房、语法与日常口语，带原生英文朗读与长期弱点复习。

## 3 步云端自动生成 `.apk` 安装包

1. 将解压后的全部文件（含 `.github/workflows/build-android-apk.yml`）上传到你的 GitHub 仓库根目录。
2. 打开仓库 **Actions** 页面，等待 `Build Android APK (Godot 4.3 - Phase 2)` 构建完成（约 3~5 分钟）。
3. 在构建结果底部的 **Artifacts** 下载 `lanyu-pet-phase2-apk`，解压出 `.apk` 即可在安卓手机安装体验。
