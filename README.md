# 大明油管家 iOS 原生版（核心版 v1.0）

原生 SwiftUI，不套壳。复用现行云端管理员接口（核对私有仓 products/fuel/v1.0.24 worker 与 ADMIN-API.md，2026-12-26）：
- 基址 https://daming-fuel-sync.ijw90000.workers.dev，管理员密钥请求头 x-admin-key（与同步口令 x-api-key 互不通用）
- GET /admin/records?collection=refuels|usages|adjusts|equipments&limit=2000、GET /admin/status
- POST /admin/usage {plate|name, liters, operator, time?, km?, hours?, category?, purpose?, note?}，返回 duplicate 表示已记过
- POST /admin/refuel {operator, liters 缺省 18000, time?, supplier?, note?, meterBefore?, meterAfter?}
- 剩余油量按 H5 computeStock 同口径走账（进油+、用油-、校准对齐实测），预警值缺省 5000L

核心功能：剩余油量/低油预警、记录列表（用油/进油、搜设备名车牌）、记用油、记进油。
写入前弹窗核对车牌/读数/升数，operator 固定「沐葵」，duplicate 不重复记。
管理员密钥在 App 设置页输入、只存本机 Keychain，源码不硬编码任何密钥。
未含（后续）：盘点校准、删除/纠错、定机型、设备档案编辑、导出、成员管理——仍走原 App。

## 构建（无 Mac）
GitHub Actions macos-latest（macos-14 标签本账号不支持，2026-12-26 实测取消） 云端构建未签名 IPA：.github/workflows/build-ipa.yml，产物 Fuel-unsigned.ipa，dist/ 放直链包。

## SideStore 自签安装（7 天续签）
1. iPhone 装 SideStore（需电脑首次配对一次，或用已装好的 AltStore/SideStore）。
2. 把 Fuel-unsigned.ipa 传到 iPhone（文件 App）。
3. SideStore 里点 + 选 IPA，用自己的 Apple ID 签名安装（免费账号 7 天有效）。
4. 设置→通用→VPN与设备管理 信任开发者。
5. 打开油管家→设置页输入管理员密钥（不是同步口令）→验证保存→首页看剩余油量。
6. 续签：7 天内打开 SideStore 点 Refresh（需与配对电脑同一 Wi-Fi 或开 WireGuard VPN），过期重装即可，勿删 App（删了 Keychain 密钥要重填）。
