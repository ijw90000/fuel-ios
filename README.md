# 大明油管家 iOS 原生版 v1.0.24（与安卓版对齐）

原生 SwiftUI，不套壳。复用现行云端管理员接口（核对私有仓 products/fuel/v1.0.24 worker 与 ADMIN-API.md，2026-12-26）：
- 基址 https://daming-fuel-sync.ijw90000.workers.dev，管理员密钥请求头 x-admin-key（与同步口令 x-api-key 互不通用）
- GET /admin/records?collection=refuels|usages|adjusts|equipments&limit=2000、GET /admin/status
- POST /admin/usage {plate|name, liters, operator, time?, km?, hours?, category?, purpose?, note?}，返回 duplicate 表示已记过
- POST /admin/refuel {operator, liters 必填（App 不设默认）, time?, supplier?, note?, meterBefore?, meterAfter?}
- 剩余油量按 H5 computeStock 同口径走账（进油+、用油-、校准对齐实测），预警值缺省 5000L

界面照安卓 v1.0.24 截图逐页对齐：深蓝顶栏（透明底 logo+大明油管家 v1.0.24+已同步时间·数据一致✓）、
底栏五页签 首页/加油/用油/设备/设置（emoji 图标、选中金色指示）。
首页：全局搜索、油罐卡（剩余/进度条/可用天数估算/四按钮）、用油排行榜仪表盘、月度分账汇总、
最近记录、盘点校准记录；加油/用油/设备页金边搜索框+卡片；设置页照安卓顺序
（版本/账号/成员管理/云同步/剩余量提醒/邮件云备份/导出台账/数据备份恢复/外观皮肤字体）。
功能：剩余油量/低油预警、记录搜索、记用油、记进油（升数必填无默认）、设备档案与详情、同步、
导出 CSV/PDF（全量/A4 自用总表/A4 分表/单台设备）、本机备份/导出/导入恢复、皮肤与字体切换。
写入前弹窗核对车牌/读数/升数，operator 固定「沐葵」，duplicate 不重复记。
管理员密钥在 App 设置页输入、只存本机 Keychain，源码不硬编码任何密钥。
iOS 暂未接通（界面保留位置并如实标注）：盘点校准提交、新增/编辑设备、成员管理、邮件云备份——仍走安卓版。

## 构建（无 Mac）
GitHub Actions macos-latest（macos-14 标签本账号不支持，2026-12-26 实测取消） 云端构建未签名 IPA：.github/workflows/build-ipa.yml，产物 Fuel-unsigned.ipa，dist/ 放直链包。

## SideStore 自签安装（7 天续签）
1. iPhone 装 SideStore（需电脑首次配对一次，或用已装好的 AltStore/SideStore）。
2. 把 Fuel-unsigned.ipa 传到 iPhone（文件 App）。
3. SideStore 里点 + 选 IPA，用自己的 Apple ID 签名安装（免费账号 7 天有效）。
4. 设置→通用→VPN与设备管理 信任开发者。
5. 打开油管家→设置页输入管理员密钥（不是同步口令）→验证保存→首页看剩余油量。
6. 续签：7 天内打开 SideStore 点 Refresh（需与配对电脑同一 Wi-Fi 或开 WireGuard VPN），过期重装即可，勿删 App（删了 Keychain 密钥要重填）。
