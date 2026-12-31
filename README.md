# Disable Secure Windows (`disable_secure_windows`)

用于在已部署 KernelSU / SukiSU 的 Android 设备上启用系统内置的 `WindowManagerService.mDisableSecureWindows`，使 `scrcpy` 投屏与系统截屏可以正常显示带有 `FLAG_SECURE` 的受保护窗口。

## 工作机制

1. Android 的 `WindowState.isSecureLocked()` 优先检查 `WindowManagerService.mDisableSecureWindows`；当该字段为 `true` 时直接放行 `FLAG_SECURE` 及敏感内容截屏拦截，且运行期间不再重复读取 `ro.debuggable`。
2. `WindowManagerService$SettingsObserver.updateDisableSecureWindows()` 仅在 `Settings.Secure.disable_secure_windows` 发生变更的瞬间检查 `ro.debuggable`。
3. `boot-completed.sh` 在开机等待 `WindowManagerService` 就绪后，先将 `disable_secure_windows` 置 `0` 以确保触发变更事件，再通过 `resetprop -n`（直接修改内存属性区，不触发 `init`）短暂将 `ro.debuggable` 设为 `1`，写入 `disable_secure_windows=1` 并轮询确认 `mDisableSecureWindows=true` 后立即将 `ro.debuggable` 恢复原值（通过 `trap` 兜底保证恢复）。
4. 全程不修改 `/system/framework/services.jar`、不引入 Zygisk/LSPosed、不在 `/proc/self/mountinfo` 留下任何挂载点，兼容系统 OTA 升级。
5. 执行完成后通过 `ksud module config set --temp override.description` 刷新模块双行实时状态卡（支持 `boot-completed.sh --status-only` 只读刷新）；在 KernelSU / SukiSU 管理器中点击「执行」（`action.sh`）可手动重新触发并输出当前状态；卸载模块（`uninstall.sh`）会重置 `disable_secure_windows` 并清理临时描述覆盖，重启后完全恢复原状。

## 构建与安装

```sh
# 校验脚本并生成确定性模块包 build/disable_secure_windows.zip
bash build.sh
```

通过 KernelSU / SukiSU 管理器刷入 `build/disable_secure_windows.zip` 后重启，或直接在管理器中点击模块「执行」立即生效。
