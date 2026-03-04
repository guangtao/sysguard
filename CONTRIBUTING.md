# 贡献指南 Contributing Guide

感谢你对 SysGuard 的关注！欢迎提交 Issue 和 Pull Request。

## 🐛 提交 Bug

请在 [Issues](../../issues) 中描述：
- 操作系统版本（`cat /etc/os-release`）
- 复现步骤
- 期望行为 vs 实际行为
- 错误截图或日志

## 🚀 提交新功能

1. Fork 本仓库
2. 创建功能分支：`git checkout -b feature/your-feature`
3. 提交代码：`git commit -m "feat: 添加xxx功能"`
4. 推送分支：`git push origin feature/your-feature`
5. 发起 Pull Request

## 📐 代码规范

- 变量名使用小写+下划线：`my_var`
- 函数名使用小写+下划线：`scan_network()`
- 每个新检测模块放入独立函数
- 关键操作加注释说明

## 💡 Commit 格式

```
feat: 新增功能
fix: 修复问题
docs: 更新文档
refactor: 重构代码
perf: 性能优化
```
