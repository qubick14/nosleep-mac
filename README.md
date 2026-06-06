# NoSleep

NoSleep 是一个 macOS 13+ 菜单栏应用，用 IOKit power assertions 临时阻止屏幕关闭和系统空闲睡眠。

## 构建

```bash
swift build
```

## 打包成本机 App

```bash
bash Scripts/package-app.sh
```

生成的应用位于：

```text
build/NoSleep.app
```

## 验证系统断言

运行 NoSleep 并启用功能后，可以在终端查看：

```bash
pmset -g assertions
```
