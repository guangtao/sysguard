# SysGuard - Linux 系统巡检与安全监控工具

```
  ███████╗██╗   ██╗███████╗ ██████╗ ██╗   ██╗ █████╗ ██████╗ ██████╗
  ██╔════╝╚██╗ ██╔╝██╔════╝██╔════╝ ██║   ██║██╔══██╗██╔══██╗██╔══██╗
  ███████╗ ╚████╔╝ ███████╗██║  ███╗██║   ██║███████║██████╔╝██║  ██║
  ╚════██║  ╚██╔╝  ╚════██║██║   ██║██║   ██║██╔══██║██╔══██╗██║  ██║
  ███████║   ██║   ███████║╚██████╔╝╚██████╔╝██║  ██║██║  ██║██████╔╝
  ╚══════╝   ╚═╝   ╚══════╝ ╚═════╝  ╚═════╝ ╚═╝  ╚═╝╚═╝  ╚═╝╚═════╝
```

<div align="center">

**一款开箱即用的 Linux 系统健康检查与安全审计工具**

[![License](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)
[![Shell](https://img.shields.io/badge/shell-bash-green.svg)](https://www.gnu.org/software/bash/)
[![Platform](https://img.shields.io/badge/platform-Linux-lightgrey.svg)](https://www.linux.org/)

[功能特性](#-功能特性) • [快速开始](#-快速开始) • [使用指南](#-使用指南) • [安全检测](#-安全检测项) • [贡献指南](#-贡献)

</div>

---

## 📖 项目简介

SysGuard 是一款轻量级的 Linux 系统巡检工具，专为系统管理员和运维人员设计。它能够快速扫描系统的核心指标、安全配置和潜在风险，并生成详细的诊断报告。

### ✨ 核心优势

- 🚀 **零依赖** - 仅使用 Linux 系统自带工具，无需安装额外软件包
- 🎯 **开箱即用** - 下载即可运行，支持交互式菜单和命令行模式
- 🔒 **安全审计** - 深度检查 SSH 配置、防火墙状态、账户安全等
- 📊 **可视化输出** - 彩色终端界面，进度条和状态徽章清晰直观
- 📝 **自动报告** - 扫描结果自动保存为文本报告，便于存档和分析
- ⚡ **实时监控** - 支持实时查看系统日志，高亮关键事件

---

## 🎯 功能特性

### 系统信息模块
- ✅ 操作系统版本、内核信息、系统架构
- ✅ CPU 型号、核心数、系统负载
- ✅ 内存使用率（带可视化进度条）
- ✅ 磁盘分区使用情况（自动标记高使用率分区）
- ✅ 系统运行时长统计

### 网络状态检查
- ✅ 网络接口与 IP 地址
- ✅ 默认网关、DNS 服务器
- ✅ 监听端口列表（TOP 10）
- ✅ 当前活跃连接数统计
- ✅ **高风险端口检测**（Telnet、FTP、Redis、MongoDB 等）

### 进程与性能
- ✅ 系统负载均衡分析（1/5/15 分钟）
- ✅ CPU 占用 TOP 5 进程
- ✅ 内存占用 TOP 5 进程
- ✅ 僵尸进程检测与统计

### 安全审计
- 🔐 **SSH 安全配置检查**
  - Root 登录权限审计
  - 空密码登录检测
  - 默认端口风险提示
- 🔐 **防火墙状态检查**（支持 UFW、FirewallD、IPTables）
- 🔐 **SUID/SGID 文件统计**
- 🔐 **空密码账户扫描**
- 🔐 **异常 UID=0 账户检测**
- 🔐 **SSH 暴力破解检测**（认证失败次数统计）

### 日志分析
- 📋 内核错误与告警（dmesg）
- 📋 OOM Killer 事件检测
- 📋 失败的系统服务（systemd）
- 📋 关键事件扫描（error、critical、panic 等）
- 📋 磁盘 I/O 错误检测

### 实时监控
- 👁️ 交互式日志文件选择
- 👁️ 实时日志流输出
- 👁️ 关键事件高亮显示（错误、警告、认证事件）

---

## 🚀 快速开始

### 方式一：直接运行（推荐）

```bash
# 克隆项目
git clone https://github.com/guangtao/sysguard.git
cd sysguard

# 赋予执行权限
chmod +x sysguard.sh

# 启动交互式菜单
./sysguard.sh

# 或执行完整扫描
./sysguard.sh --scan
```

### 方式二：系统安装

```bash
# 以 root 权限安装到 /opt/sysguard
sudo bash install.sh

# 安装后可在任意位置运行
sysguard
```

### 方式三：一行命令快速扫描

```bash
bash <(curl -s https://raw.githubusercontent.com/guangtao/sysguard/main/sysguard.sh) --scan
```

---

## 🎮 使用指南

### 交互式菜单

启动后进入交互界面，提供以下选项：

```
[1] 快速全面扫描          扫描所有模块并生成报告
[2] 系统基础信息          OS、内核、CPU、内存信息
[3] 网络状态检查          接口、端口、连接数
[4] 进程与负载            CPU/内存占用、僵尸进程
[5] 安全检查              SSH配置、防火墙、账户安全
[6] 日志分析              系统日志关键事件扫描
[7] 查看历史报告          浏览已生成的报告文件
[8] 实时日志监控          实时查看系统/安全日志
[0] 退出
```

### 命令行参数

```bash
sysguard.sh             # 启动交互式菜单
sysguard.sh --scan      # 非交互式完整扫描（适合定时任务）
sysguard.sh --help      # 查看帮助信息
```

### 定时任务示例

将 SysGuard 添加到 crontab，实现自动化巡检：

```bash
# 每天凌晨 2 点自动扫描
0 2 * * * /opt/sysguard/sysguard.sh --scan >> /var/log/sysguard.log 2>&1

# 每周一上午 9 点扫描
0 9 * * 1 /opt/sysguard/sysguard.sh --scan

# 每小时执行一次（仅安全检查）
0 * * * * /opt/sysguard/sysguard.sh --scan | grep -i "security\|critical"
```

---

## 🔍 安全检测项

### 高危风险检测

| 检测项 | 风险等级 | 说明 |
|--------|---------|------|
| SSH Root 登录启用 | 🔴 严重 | 允许 root 直接登录增加暴力破解风险 |
| SSH 空密码登录 | 🔴 严重 | 允许无密码认证，极高安全风险 |
| 空密码账户 | 🔴 严重 | 系统存在无密码用户账户 |
| 异常 UID=0 账户 | 🔴 严重 | 发现非 root 的特权账户 |
| 高风险端口开放 | 🟠 高危 | Telnet(23)、FTP(21)、Redis(6379) 等 |
| SSH 暴力破解 | 🟠 高危 | 大量认证失败记录（>100次） |
| OOM Killer 事件 | 🟠 高危 | 系统内存严重不足，触发进程杀死 |
| 磁盘 I/O 错误 | 🟠 高危 | 硬盘可能存在物理故障 |

### 警告级别检测

| 检测项 | 风险等级 | 说明 |
|--------|---------|------|
| SSH 默认端口 22 | 🟡 警告 | 建议修改为非标准端口 |
| 防火墙未启用 | 🟡 警告 | 系统缺少网络防护 |
| 内存使用率 >75% | 🟡 警告 | 内存资源紧张 |
| 系统负载过高 | 🟡 警告 | 负载超过 CPU 核心数 |
| 僵尸进程存在 | 🟡 警告 | 存在未清理的僵尸进程 |
| SUID 文件过多 | 🟡 警告 | SUID 文件数量 >20 |

---

## 📁 报告文件

### 报告保存路径

**直接运行模式：**
```
./reports/sysguard_YYYYMMDD_HHMMSS.txt
```

**系统安装模式：**
```
/opt/sysguard/reports/sysguard_YYYYMMDD_HHMMSS.txt
```

### 报告内容示例

```
=== 系统基础信息 ===
主机名: web-server-01
操作系统: Ubuntu 22.04.3 LTS
内核版本: 5.15.0-91-generic
架构: x86_64
CPU: Intel(R) Xeon(R) CPU E5-2680 v4 @ 2.40GHz (8 cores)
内存: 6420MB / 15890MB (40%)

=== 安全检查 ===
SSH Root Login: no
SSH 认证失败次数: 15
SUID文件数: 18

=== 扫描汇总 ===
安全事件: 0
严重告警: 0
警告: 2
扫描时间: 2026-03-04 13:45:23
```

---

## ⚙️ 系统要求

### 支持的操作系统

- ✅ CentOS 6+
- ✅ RHEL 6+
- ✅ Rocky Linux 8+
- ✅ AlmaLinux 8+
- ✅ Ubuntu 14.04+
- ✅ Debian 8+
- ✅ Fedora 25+
- ✅ openSUSE Leap 15+

### 依赖工具

所有依赖均为 Linux 系统自带工具，无需额外安装：

- `bash` 4.0+
- `ps`, `top`, `free`, `df`
- `ss` 或 `netstat`
- `dmesg`, `systemctl`
- `grep`, `awk`, `sed`

### 权限要求

- **普通用户**：可运行大部分功能，获取基础系统信息
- **Root 权限**：推荐使用，可获取完整的安全审计信息（如 `/etc/shadow` 检查）

---

## 🛡️ 安全说明

### 隐私保护

- ✅ 本工具**只读扫描**，不修改任何系统配置
- ✅ 所有数据仅保存在本地 `reports/` 目录
- ✅ 不向任何外部地址发送数据
- ✅ 不收集用户隐私信息

### 使用建议

1. 首次使用建议在测试环境运行，熟悉工具行为
2. 定期运行扫描，建立系统健康基线
3. 将报告文件纳入版本控制，追踪系统变化
4. 结合监控系统（如 Zabbix、Prometheus）使用效果更佳

---

## 📊 输出示例

### 终端彩色输出

```
  ═══════════════════════════════════════════════════════════════
    🖥️  系统基础信息
  ═══════════════════════════════════════════════════════════════
  主机名:                       web-server-01
  操作系统:                     Ubuntu 22.04.3 LTS
  内核版本:                     5.15.0-91-generic
  
  内存使用:                     [████████████░░░░░░░░] 65%  6420/15890 MB
  
  ✓ OK   内存使用率 65% 正常
  
  ═══════════════════════════════════════════════════════════════
    🔒  安全状态检查
  ═══════════════════════════════════════════════════════════════
  ✓ OK   SSH Root 登录已禁用 (no)
  ✓ OK   SSH 空密码登录已禁用
  ⚠ WARN SSH 使用默认端口 22，建议修改为非标准端口
  🔴 [SECURITY] 检测到高风险端口开放: 6379 (可能暴露敏感服务)
```

---

## 🤝 贡献

欢迎提交 Issue 和 Pull Request！

### 贡献指南

1. Fork 本项目
2. 创建特性分支 (`git checkout -b feature/AmazingFeature`)
3. 提交更改 (`git commit -m 'Add some AmazingFeature'`)
4. 推送到分支 (`git push origin feature/AmazingFeature`)
5. 提交 Pull Request

详细贡献指南请参阅 [CONTRIBUTING.md](CONTRIBUTING.md)

---

## 📝 更新日志

### v2.0 (2026-03-04)
- ✨ 全新的彩色终端界面
- ✨ 新增实时日志监控功能
- ✨ 新增历史报告查看功能
- 🔧 优化安全检测逻辑
- 🔧 改进报告格式和可读性
- 🐛 修复部分系统兼容性问题

### v1.0 (2025-12-01)
- 🎉 首次发布
- ✅ 基础系统信息扫描
- ✅ 网络状态检查
- ✅ 安全配置审计
- ✅ 日志分析功能

---

## 📄 许可证

本项目采用 MIT 许可证 - 详见 [LICENSE](LICENSE) 文件

---

## 🔗 相关链接

- **项目主页**: https://github.com/guangtao/sysguard
- **问题反馈**: https://github.com/guangtao/sysguard/issues
- **贡献指南**: [CONTRIBUTING.md](CONTRIBUTING.md)

---

## 💬 联系方式

如有问题或建议，欢迎通过以下方式联系：

- 📧 Email: dgt@datacyber.com
- 🐛 Issues: https://github.com/guangtao/sysguard/issues

---

<div align="center">

**⭐ 如果这个项目对你有帮助，请给个 Star 支持一下！**

Made with ❤️ by [guangtao](https://github.com/guangtao)

</div>
