# 实验版验证记录

日期：各节按实际验证日期记录。

本文按迭代保留历史验证。当前行为见 README 与末尾能耗优化记录；手机持续后台任务、分段续传、源发送进度和手表显示活动均为已撤回的历史实验，互控功能也已移除。历史安装与真机结论不代表本轮已重新验收。

## 已完成

- Xcode 27.1：iPhone + 内嵌 Watch app Debug 模拟器完整构建通过，最终增量构建通过。
- Watch target 独立 Debug 模拟器构建通过。
- 产物中的两个 Bundle ID、`WKCompanionAppBundleIdentifier`、`随身音乐 Lab` 名称和 `0.1.0 (1)` 版本一致。
- 原工程源码与配置哈希比对：无变化。
- 播放队列：46,760 个断言通过。
- 音频格式：186 个断言通过。
- 有界元数据读取：277 个断言通过，包含真实 MP3 / FLAC 夹具。
- 封面解码：40 个断言通过。
- 传输采样：排队、进展、停滞、恢复、计数回退、文件大小变化、后台间隔、完成和取消测试通过。
- iOS 与 watchOS 播放器原生集成：分别 31 个断言通过，覆盖静默恢复、进度边界、队列修改、异步元数据取消与两种格式内嵌封面。
- 应用源码与配置中已无歌词入口、解析、资源传输及文件类型声明。

## 界面检查

- [iPhone 播放页](Artifacts/Previews/phone-player.png)：已检查；主要播放按钮居中，歌词入口已移除，保留手机播放进度控制。

- [40mm 手表播放页](Artifacts/Previews/watch-player-40mm.png)：watchOS 26.5 已检查；主按钮 44pt，12pt 水平内边距及底部留白，无播放进度条和歌词入口。

- [49mm 手表播放页](Artifacts/Previews/watch-player-49mm.png)：watchOS 26.5 已检查；按钮与文字保持在安全区域内，左右及底部留白正常。

## 真机待验收

- 两端实验版同时安装，与原应用并存，数据分别保存。
- 发送 MP3 / FLAC，核对进度、估算速度/剩余时间；排队、断连和停滞时隐藏无效估计。
- 发送 100% 后等待成功保存回执，手表存储不足或解码失败时显示失败。
- 多文件排队、取消、重试以及两端重启后的回执处理。
- 手表离开手机后的播放、锁屏后台音频、蓝牙断连暂停与耳机控制。
- 手表最小与最大尺寸的实际触控、较长歌名及大字体。
- 支持设备上的双指互点下一首。

编译出现的 AppIntents 元数据提取跳过提示来自未使用 AppIntents 框架，不影响构建。模拟器无法代表真实蓝牙吞吐量和后台系统调度。

## 局域网分支验证（2026-10-28）

分支：`experiment/lan-transfer`。使用方式与范围见 [局域网传输实验](LANTransferExperiment.md)。

- 两端 Debug / Release 模拟器完整构建通过，真机自动签名构建通过。
- LAN 清单、端点与摘要验证：54 个断言通过。
- HTTP 解析与真实 Network/URLSession 服务探针：45 个断言通过。
- 取消/保存竞态、握手及历史回执隔离：32 个断言通过。
- watchOS 26.5 的真实 HTTP 接收探针通过六个场景：MP3/FLAC 正常下载保存、同大小内容损坏拒绝、HTTP 失败拒绝、最终响应重定向到其他路径拒绝、超出清单大小拒绝、取消后无落盘。
- 界面已检查：[手机模式选择](Artifacts/Previews/phone-lan-transfer.png)、[40mm 手表接收状态](Artifacts/Previews/watch-lan-transfer-40mm.png)。
- 配对真机 iPhone 15 Plus → Apple Watch Series 9：通过真实 WatchConnectivity 握手与手机临时 HTTP 服务，成功传送 3,973,284 字节 FLAC 和 286,919 字节 MP3。手机收到保存成功回执后，从手表读回两份文件，与源文件逐字节及 SHA-256 比较一致。
- [真机验证记录](Artifacts/Verification/lan-physical-result.json) 仅包含测试音频摘要和设备型号，不含会话令牌、局域网地址或设备标识。自主生成测试音频未播放；手机测试音频已清理。手表首次清理后开发连接中断，在后续息屏验证结束时已重新清理并确认该测试目录仅剩非音频清理标记。

本次证明局域网 HTTP 传输可用；没有通过无线链路抓包证明手表绕过了 iPhone 代理，也未完成同条件普通模式/局域网模式的速度基准对比。

## 手表息屏接收修复（2026-10-28）

- 移除手表进入后台时主动取消的逻辑，改用固定标识的后台 URLSession，前台一次提交整批文件；下载清单、待校验文件和终态回执持久保存。
- 两端 Debug / Release 模拟器完整构建通过，真机自动签名构建通过。模拟器使用 Xcode 默认签名及应用标识 entitlement，禁用签名时系统下载守护进程会拒绝连接。
- 后台恢复生产规则：65 个断言通过，覆盖已下载待校验文件恢复、过期清单不丢完整下载、终态回执与清单写入间崩溃、跨批次回执隔离、后台事件交付与异步校验/恢复对账的完成屏障。
- watchOS 26.5 真实 HTTP 探针：业务层切换后台后两首歌曲继续保存；下载中对 App 进程执行 SIGKILL 后重新启动，两首歌曲均恢复并保存，字节数与 SHA-256 一致。这不是模拟器硬件息屏证据。
- 上述六个正常/异常 HTTP 场景再次通过，取消/保存回执规则 32 个断言通过。
- 配对真机再次通过 WatchConnectivity 握手发送 MP3 + FLAC，共 4,260,203 字节。仅 Debug 将手机源服务限速为 32,768 字节/秒，让传输跨过自然息屏。用户确认手表息屏并返回表盘，手机保持前台。被动日志记录 FLAC 在第 136.549 秒转为 inactive 后，于第 143.463 秒保存成功；手机收到两份 stored 回执。两份文件已从手表读回，与源文件逐字节和 SHA-256 一致，测试音频未播放。
- [息屏验证记录](Artifacts/Verification/lan-screen-off-result.json) 使用相对时间，不包含令牌、局域网地址、会话 ID 或设备标识。本次真机实际保存时观察到的是 inactive，没有观察到 WKURLSessionRefreshBackgroundTask 后台唤醒；完整 background 与进程恢复路径另由模拟器和生产规则测试覆盖，不能据此保证所有设备的后台调度时延。
- 最终构建已安装到两端真机，并以普通参数启动；测试限速与诊断参数未带入本次普通启动。此次测试音频已执行清理。

手机仍需保持 App 前台作为文件源；手表后台进度与保存回执可能延迟交付，速度/预计时间不是息屏期间的实时保证。手动强退 App 单独按系统取消行为处理。

## 默认局域网与充电传输页（2026-10-28）

- 默认选择局域网，仍可手动选择普通传输；历史记录的传输方式解释保持兼容。
- 接收时自动进入专用页，显示百分比、文件名、批次数量、充电图标及方向/取消按钮。完成或取消后返回音乐库。
- 充电时按重力切换四个显示方向，支持左侧表冠坐标修正、连续样本防抖、平放保留方向和手动旋转；拔电回竖屏。页面退出停止传感器，并恢复原电量监控状态。
- 方向规则 145 个断言通过，覆盖四个方向、临界角度、平放、抖动、无效数据和恢复自动模式。
- 两端 Debug / Release 模拟器完整构建、真机自动签名构建通过；Watch Info.plist 校验通过。最终构建已安装到两端真机并以普通参数启动。
- watchOS 26.5 的六个真实 HTTP 场景再次通过；额外验证成功保存和取消均退出接收页，已查看完成后的模拟器画面。
- 40mm 的[竖屏布局](Artifacts/Previews/watch-lan-portrait-40mm.png)和[横屏布局](Artifacts/Previews/watch-lan-landscape-40mm.png)已检查：44pt 操作按钮、边距和系统时间预留区域正常。截图使用仅 Debug 的界面预览参数指定显示方向，不作为真实运动传感器或充电状态验证。

持续全亮直到传输结束未实现：当前 watchOS 公共接口无法保证这一点，Always On 仍由设备、用户设置和系统调度控制。此次保留已有后台下载，避免依赖屏幕状态。充电器上的实际旋转、左右表冠及 Always On 显示仍需真机验收。

## 传输标签与队列排序（2026-10-28）

- 手机传输页改为“进行中 / 已传输”，移除传输方式选择器、行内模式标签与重试方式菜单。新发送及重试固定使用局域网，历史普通任务的进度、取消和回执继续兼容。
- 正在接收或部分接收的任务优先，随后为校验/等待保存确认、按入队时间排列的等待任务、失败及需重发记录。进度达到 100% 但未收到保存回执的任务仍在进行中。
- 已取消记录从两个标签及计数排除，原始历史保留并可从管理菜单清除。清除已传输只删除成功记录，清除已结束记录保留正在传输及等待任务；仅对展示列表排序，原始历史顺序保持不变。
- 排序、分类、100% 等待确认、停滞后优先级、同时间稳定顺序、取消隐藏及清理保护：38 个断言通过。
- 两端 Debug / Release 模拟器完整构建、真机自动签名构建通过。手机最终构建已安装并以普通参数启动；安装前确认没有未结束的传输。
- [进行中](Artifacts/Previews/phone-transfers-in-progress.png)与[已传输](Artifacts/Previews/phone-transfers-completed.png)页面已检查，当前任务置顶、等待顺序和成功记录分离正常。截图使用仅 Debug 模拟器的内存夹具，不产生系统传输、不写入真实历史，图中的速度和剩余时间仅用于布局检查。

## 多选、批量传输控制与双向遥控（2026-10-28）

- 手机音乐库和目录内歌曲支持多选、全选、批量发送、移动与删除手机副本；部分失败保留未完成选择，同名文件不覆盖。真实文件系统探针 32 个断言通过，覆盖去重、移动、删除、同目录空操作、冲突、缺失文件和部分失败，并还原测试前的传输索引。
- 传输列表支持多选；同一个按钮切换暂停与开始，更多菜单提供清除所选、清除全部任务和清除已传输记录。隔离模型探针 22 个断言通过，覆盖选中范围、暂停字节保留、速度/预计时间隐藏、继续、清理不删除已保存音乐，以及迟到回执不重建已清除记录；此探针不作为真实网络暂停的证据。
- LAN 协议 85 个、后台状态 87 个、保存回执 36 个、列表排序 42 个断言通过；真实手机 HTTP 源服务探针 45 个断言通过。
- watchOS 26.5 原生 URLSession 暂停探针三个场景通过：已有部分字节的下载真正进入 suspended，间隔两次采样均无新增下载；继续后完整保存；MP3/FLAC 批次继续成功；暂停后取消且越过原计划恢复时间仍无文件重建。最终文件大小和 SHA-256 与源文件一致。
- 原生 HTTP 206 探针三个场景通过：合法完整响应可保存，畸形 Content-Range 和不完整尾片段均拒绝。另一次探针在挂起期间断开 TCP，观察到系统实际发送 `Range: bytes=122880-`，继续后完整文件大小与 SHA-256 一致。接收器仍验证授权地址、完整文件大小、摘要和音频格式。
- 双向遥控协议 41 个断言通过；iOS 与 watchOS 的真实播放器集成探针各 29 个断言通过，覆盖状态路由、暂停、重复/过期/错误目标指令拒绝。探针使用已暂停的本地引擎，不播放声音，也不替代真实 WatchConnectivity 无线链路验收。传输内容仅为播放状态和基础控制指令，不含媒体详情。
- 最终两端 Debug / Release 模拟器完整构建、真机签名构建通过。安装前确认手机没有未完成传输；最终构建已安装到配对 iPhone 和 Apple Watch，均以普通参数启动。
- 已检查[音乐多选](Artifacts/Previews/phone-music-multiselect.png)、[传输多选](Artifacts/Previews/phone-transfer-multiselect.png)、[暂停列表](Artifacts/Previews/phone-transfers-paused.png)、[手机遥控](Artifacts/Previews/phone-remote-controls.png)与[40mm 手表遥控](Artifacts/Previews/watch-remote-controls-40mm.png)。截图使用仅 Debug 模拟器的布局夹具；遥控状态与传输指标用于布局检查，不作为真实连接或吞吐量证据。

用户已在配对真机确认两端播放/暂停和切歌互控正常；断连重连仍待专项真机验收。测试程序未自动播放用户音乐。局域网源服务仍需手机 App 保持前台，暂停不延长一小时的源会话有效期。

## 逐首串行传输（2026-10-28）

- 整批清单持久保存为等待队列，仅调度当前一首的系统下载。当前歌曲完成下载、校验和原子保存后才启动下一首；失败或取消当前项后继续队列。取消会等待旧下载结束回调，整批暂停或清除期间不会夹带启动下一项。
- 后台状态规则 117 个断言通过，覆盖 FIFO、保存阶段占用队列、失败/取消推进、暂停跳过、恢复不抢占、全暂停不结束批次，以及旧版并发任务和完整缓存的确定性恢复。
- watchOS 26.5 真实 URLSession 串行探针六个场景通过：三首顺序完成、首项 HTTP 失败后继续、取消首项后继续、全批暂停后恢复、进程 SIGKILL 后恢复、切换后台后继续。每项请求都按清单顺序发起，下一首请求到达时前项已有持久终态；前项成功时也核对了真实保存文件。有效下载峰值为 1，正常/失败/暂停/后台/恢复场景的 HTTP 响应体峰值也为 1。取消场景排除已经确认取消、服务端尚未感知关闭的旧连接。
- 最终构建再次通过三个原生暂停场景，等待项保持未创建原生任务且零字节；部分接收的任务稳定挂起后可继续，暂停批次取消后不会被计划恢复重建。暂停期间断开 TCP 的场景也通过，观察到系统实际 `Range: bytes=122880-`，恢复文件大小和 SHA-256 一致。
- Debug / Release 模拟器完整构建和真机签名构建通过。安装前确认没有未完成传输，最终构建已安装到配对手机和手表。截图布局未改变；串行结论来自真实下载请求和保存结果，未使用界面夹具证明。

后台系统仍可能延迟当前项完成回调及下一首启动，手机文件源仍需保持前台且会话最长一小时。上述串行请求证据来自模拟器，未进行新的真机批量传输测试。

## 全 App 充电旋转与顶部电量（2026-10-28）

- 显示状态由整个 Watch App 共享，音乐库、歌曲、播放器、传输页及管理弹出页使用同一方向。充电及满电接电时按重力自动四向旋转，拔电固定佩戴竖屏；移除手动旋转按钮。平放或运动数据不可用时保留最近稳定方向，后台停止运动采样。
- 左上角显示本机电量百分比和充电标记，与系统时间保持同一物理顶部区域，不随内容旋转；弹出页继承同一顶部位置。可见时约每三秒读取电量，回到前台立即刷新；未知电量显示 `—%`。仅 Debug 模拟器支持固定电量、充电与方向的布局参数，真机普通启动读取实际设备。
- 应用自有页头提供 44pt 返回/关闭操作，避开电量行；搜索和原有倍速选项继续保留。导航、表单和选择状态不因方向切换重建。系统键盘、音频输出选择和系统确认弹窗仍沿用 watchOS 呈现。
- 四向重力、防抖、平放、无效输入和左右表冠修正规则的 145 个断言通过。最终 Debug / Release 模拟器完整构建、真机签名构建及 Watch Info.plist 校验通过。
- 安装前确认没有未完成传输，最终构建已安装到配对手机和手表，并以普通参数启动；模拟电量、充电和方向参数未用于真机。
- 最终界面容器下的真实 watchOS URLSession 探针通过：MP3 与 FLAC 正常下载、摘要校验并保存，终态回执正常，测试音频未播放且测试目录已清理。
- 已检查 40mm 的[音乐库竖屏](Artifacts/Previews/watch-battery-library-portrait-40mm.png)、[音乐库横屏](Artifacts/Previews/watch-battery-library-landscape-40mm.png)、[播放器竖屏](Artifacts/Previews/watch-battery-player-portrait-40mm.png)、[播放器横屏](Artifacts/Previews/watch-battery-player-landscape-40mm.png)、[传输横屏](Artifacts/Previews/watch-battery-transfer-landscape-40mm.png)、[设置竖屏](Artifacts/Previews/watch-battery-settings-portrait-40mm.png)与[设置横屏](Artifacts/Previews/watch-battery-settings-landscape-40mm.png)，另检查倒置设置页、歌曲搜索和倍速页面，返回/关闭操作不占用电量行。
- 49mm 的[充电横屏播放器](Artifacts/Previews/watch-battery-player-landscape-49mm.png)和[非充电竖屏传输页](Artifacts/Previews/watch-battery-transfer-portrait-49mm.png)已检查；非充电即使带横屏布局参数仍保持竖屏，未知电量显示正常。截图均为模拟器布局夹具，不作为实际充电或运动传感器验收的证据。

实际充电器上的四向旋转、拔电恢复与真实电量变化仍需真机操作验收；本轮未自动播放或发送用户歌曲。

## 批量摘要内存超限修复（2026-10-28）

- 用户报告传输闪退；实时 Xcode 调试器确认手机在 `LANHTTPServerCore.digest` 的读取循环触发 `EXC_RESOURCE (RESOURCE_TYPE_MEMORY: high watermark memory limit exceeded) (limit=3072 MB)`。当时仍暂停在调试器，未找到本次独立 `.ips`；已保存关键异常信息后结束该异常进程。
- 旧版在 macOS 和 iOS 26.5 原生模拟器的相同生产 `start → prepare → digest` 路径复现内存随读取量线性增长。探针在增长超过 160 MiB 时主动取消，避免真正耗尽内存；iOS 触发保护时已读 173,670,400 字节，footprint 增长 174,440,568 字节。
- 摘要读取与 SHA-256 更新现在每 64 KiB 在局部自动释放池内完成，仅返回是否读到数据，临时数据不跨块保留。手机准备、公共摘要函数和手表保存前校验共用这一实现，逐块取消及后续大小/摘要/解码/原子提交检查继续生效。网络发送读取也及时释放临时对象，回调仅捕获字节数。
- 修复版处理 3×512 MiB、总计 1.5 GiB 的稀疏文件后，三份摘要均与独立 Python 流式参考一致。macOS 的峰值 footprint 增量 311,320 字节、RSS 增量 229,376 字节；iOS 的对应增量为 327,680 与 131,072 字节。两端各 10 个断言通过，活跃读取后取消及时完成，无遗留活动监听。
- [脱敏内存对照记录](Artifacts/Verification/lan-memory-result.json) 保留测量数值及限制，不含用户歌曲信息、设备标识、局域网地址或令牌。稀疏文件仅验证摘要准备，不用于解码或播放；上述是预热后 CLI 进程内存增量，不代表完整 App 或真机的总内存。此前小文件传输探针未覆盖这种批量临时内存累积，本轮新增该回归保护。
- LAN 协议与摘要边界/取消测试 89 个断言、真实手机 HTTP 源服务 45 个断言通过；最终 Watch 构建的 9 个正常/异常 HTTP 场景通过，覆盖 MP3/FLAC 保存、坏摘要、取消、重定向及 HTTP 206 校验。
- 最终 Debug / Release 模拟器完整构建及真机签名构建通过。修复版已安装到配对手机和手表，并以普通参数启动，测试音频未播放。本轮未自动重新发送用户原批次，需从 App 重新发送验收。

## 已存歌曲去重与跨列表追加队列（2026-10-28）

- 发送前计算受限内存的文件摘要，并向手表核对目标目录、文件名、大小与 SHA-256。匹配的文件不创建等待任务；同路径已经排队的项目也跳过。手表实际库存独立于手机历史记录，清空历史后仍可去重；手表删除、同名同大小内容替换或恢复旧 mtime 的修改均不会误判为相同内容。
- 手表库存缓存绑定真实 inode、设备号和纳秒级 mtime/ctime，每次命中仍验证实际路径和文件版本；旧文件首次查询流式计算，成功保存后复用已经验证的摘要。查询使用独立队列，缓存记录前后均检查版本，避免把旧摘要绑定到后写的新文件。
- 发送期间可继续添加其他列表/目录，按加入顺序进入手机等待队列。每批最多 100 首，并按实际清单编码大小保守拆批；当前批结束后才启动后批，每批内继续逐首接收并保存。追加不停止当前批。等待项支持暂停、继续、清除；全局暂停后新增项同样暂停。
- 文件版本真实 FS 测试 23 个断言通过；库存真实 FS 与协议测试在 macOS、iOS 模拟器各 25 个断言通过。覆盖缓存重启、删除、同大小且保留 mtime 的修改、原子替换、符号链接拒绝及异步缓存写入竞态。
- iPhone 原生队列集成探针 84 个断言通过：使用真实 PhoneLibrary、文件摘要和 HTTP 源准备，Watch 消息由测试端注入。覆盖已存全跳过、清空历史后跳过、删除补发、重复待处理项、当前批未结束时追加、失败重试、派发前再次去重、等待项控制、清除/后台期间迟到响应不复活；另验证 111 首按 100＋11 接续，以及长名称按字节预算提前拆批、无丢失和乱序。
- 既有手机批量文件探针 32 个、传输控制模型 22 个断言通过。最终 Watch 构建的真实 MP3/FLAC 下载、完整性校验、保存和回执探针通过，成功保存后的库存记录不影响接收流程，测试音频未播放。
- 最终两端 Debug / Release 模拟器完整构建和真机签名构建通过；安装前确认没有未完成传输，最终构建已安装到配对手机和手表。

队列与库存逻辑测试不代表新功能的真实无线链路验收；本轮未自动发送用户歌曲。当前批仍有暂停任务未结束时，后批继续等待；手机源 App 仍需保持前台。后台或重启后未完成的本地等待项显示失败，可重新开始，发送时再次去重。

## 手机后台传输与移除跨设备播放（2026-10-28）

旧局域网分支已合并并推送主分支 `main`（`54c6da9`），后续修改位于 `experiment/iphone-background-transfer`。

- 移除两端播放状态消息、互控协议/心跳/回调、启动绑定与界面控制条，以及专属测试；保留两端独立本地播放、系统锁屏和耳机控制。播放队列 46,760 项、iOS / watchOS 静音原生播放器集成分别 21 项断言通过。
- iOS 26+ 用户前台发起队列时以 `.fail` 策略申请 `BGContinuedProcessingTask`，只在实际 launch handler 后认定有后台资格。整个队列共用一次任务，后台可以完成预检并接续批次。系统原生进度包含手表校验保存，收到成功回执前不达到 100%。iOS 27 使用异步提交接口处理拒绝。每次请求先注册唯一具体任务 ID，再用同一 ID 提交；Info.plist 通配符只作为许可范围。真机发现并修正通配符注册被拒绝的问题后，已观察到真实系统 launch handler 授权。
- 未获后台资格时退后台保留队列等待恢复；系统取消/过期后保留队列并需显式开始，尊重系统进度界面的用户取消。重启持久恢复当前和后续 FIFO、预检选择及暂停意图，重新检查源文件身份并查询手表库存；不恢复手机旧服务凭据。源文件在捕获版本前归一化为首次解锁后可读，覆盖锁屏后逐段重新打开文件。
- Watch 每次仅有一个最长 4 MiB 的 Range 请求；完整段通过范围、端点和长度验证后才提交持久断点。新会话、文件 ID、URL 与 token 可依据同目标路径/大小/SHA 复用前缀。整首仍经过完整 SHA、解码和原子保存；坏前缀拒绝后清除。用户取消清理本批断点，恢复收尾保留断点，旧匿名缓存按期限和容量淘汰。
- 持续任务状态与保存进度纯测试 30 项、原生模拟器协调器与具体任务标识注册契约 57 项通过。手机后台队列原生探针 72 项通过，包含真实源预检与实际持久化、授权/拒绝/过期、重启源版本、用户暂停、交接超时、清除后的迟到授权/消息，以及旧准备任务的迟到 status 不停止新会话。
- 手机去重与追加队列回归 79 项、批量文件操作 32 项、传输控制模型 22 项通过。旧测试中的“后台主动取消选择”已由新的后台授权及恢复场景替代。
- Watch 断点真实文件 28 项、后台状态规则 131 项通过。watchOS 26.5 真实 HTTP 分段中断/新凭据恢复/坏前缀拒绝及重试共 5 场景，Range 3 场景、串行 6 场景通过；串行峰值始终为一个未结束下载。
- 最终 iPhone + 内嵌 Watch Debug 和 Release 真机签名构建通过，两端已安装。测试使用独立生成的 MP3 夹具，不播放音频。

手机真实后台调度验收使用普通进程启动（无 Xcode 调试器）与仅 Debug 的 `-lan-record-lifecycle`：手机日志 `Documents/lan-phone-lifecycle.json` 被动记录真实 scene phase、系统后台资格与接收事件，手表沿用真实生命周期及保存日志；不模拟后台资格。模拟器注入授权的测试不能替代这项真机验收。

## 息屏观察与源进度修正（2026-10-28）

- 配对真机实际观察到：手机获得后台资格并进入 background 后继续收到传输进度；手表转 inactive 后即时 WC 可达性中断。手机系统任务随后结束，两首未完成歌曲保留 paused，未误报保存。该回调无法区分用户取消和系统过期，不能仅凭日志断言系统收回任务的唯一原因。
- 手机源增加基于成功 contentProcessed 的音频发送偏移回调，按文件每秒限流且响应末尾必报；取消/新会话隔离迟到回调。系统任务使用源偏移与手表接收字节的较大值，重复请求不叠加；源发送完毕仍等待手表校验保存回执，歌曲行继续使用接收数据。真实 HTTP 探针 57 项、手机后台队列探针 91 项通过。
- 手表增加公开 Foundation idleDisplaySleepDisabled 请求，条件为 App 仍显示且充电或接收；结束条件、无重复请求和再次进入等生命周期策略 14 项通过。没有加入假音频、运动会话或私有屏幕 API。
- Debug / Release 真机签名构建通过，两端已安装。真机日志确认 charging=true 且请求建立；这只证明请求已提出，持续亮屏效果还需一次真实点亮后的独立观察，未把请求日志当作亮屏通过证据。

用户反馈新版本传输正常，但观察到速度不足 300 KB/s。本轮手机诊断进程显式使用 131072 字节/秒限速（约 128 KiB/s），用于延长息屏观察；不据此推断普通启动的实际性能。限速仅在 Debug 测试环境变量存在时启用，未写入 Scheme，Release 无此代码。按用户要求，后续由用户手动安装和真机测试，开发端仅给出操作步骤，不再自动部署、启动或发送真机测试文件。本轮测试音频未播放，测试目录可由用户在 App 中手动删除。

## 恢复双端前台传输（2026-10-28）

按用户要求，以手机后台实验之前的 `main`（`54c6da9`）为局域网功能基线，继续保留移除手机/手表播放同步和互控。两端本地播放、后台音频、系统锁屏与耳机控制保留。

- 网络传输只在手机与手表两端 App 都 active 时运行；任一端 inactive 或 background 自动暂停并保留队列，覆盖控制中心、锁屏、退后台与返回表盘。
- 两端回到 active 后自动检查连接并重试，进程重建按原 FIFO 恢复并核对源版本和手表实际库存；已保存歌曲跳过，未完成单曲可能重传。手动暂停意图不能被回前台或重连覆盖。
- 移除 `BGContinuedProcessingTask`、手表显示活动请求、固定 4 MiB 应用级断点缓存和源发送字节进度；采用手表实际接收和保存回执显示传输结果。
- 安装与真机操作继续由用户手动完成。开发端不自动部署、启动或发送测试文件；可以执行 Release 构建，但不改写共享 Scheme，保留用户已有设置。
- iOS 26.5 原生前台队列探针 87 项断言通过，使用真实 PhoneLibrary、文件摘要、HTTP 源准备和隔离持久化。覆盖 inactive/background 暂停、active 自动 FIFO 恢复、手动单项/全局暂停、进程恢复、内容变化拒绝与仅元数据变化后重新核验、预检中暂停/恢复、清除迟到响应、暂断重连与重试合并、暂时握手失败，以及手表自动暂停/恢复通知。另覆盖“开始”已点但旧继续回执尚未返回时退出/恢复，以及已清除准备任务的迟到 status 携带新会话 ID 时不能停止新源。

该探针注入对端消息并调用业务生命周期方法，不代表真实设备场景或无线链路验收。最终两端 Debug 模拟器完整构建与 Release 真机签名构建通过；本轮未自动安装或操作真机，实际锁屏/息屏与无线链路由用户手动验收。此前手机后台实验及显示活动的测试数据仅作历史参考。

- Watch 前台生命周期状态 135 项通过。真实 watchOS 26.5 模拟器 HTTP：生命周期两场景（下载中、完整下载后未commit时离开），手动暂停/恢复/取消三场景，串行四场景通过；并发峰值始终为1，旧URL在active-ready后不会被自动请求。
- 既有手机去重/追加队列79项、批量文件操作32项、传输控制22项通过；LAN协议89项、保存回执36项、列表排序42项、源版本23项、手表库存25项通过。HTTP源45项、方向规则145项通过。
- 用户自己修改的 Watch Scheme（Release、关闭调试器）保持原样，不纳入本次代码提交。源码中无持续后台任务、显示活动、4 MiB缓存、源端发送进度或播放互控引用；音频后台能力只用于本地真实播放。

手动验收：在Xcode依次Run更新两端，发送未传输的歌曲；手机返回主屏幕/锁屏，或手表息屏/按表冠，应自动暂停且保留队列。再次打开两端App应自动重试，已保存歌曲跳过；未完成单曲可能从头重传。最后验证手动暂停后退出再回来仍保持暂停。


## 悬浮播放器、目录操作与局部状态更新（2026-10-28）

先将用户已有的 Watch Release/不附加调试器 Scheme 配置作为 `0ee0df5` 单独提交并推送，再进行本轮调整；原工程与主分支未修改。

- 手机音乐库根页仅目录；新安装及删除末目录不再自动创建默认目录，已有目录保留。导入仅在目录内；原生模拟器已实际长按进入多选并确认右上“操作/完成”顺序和发送、移动、删除菜单，没有底部批量栏。
- 播放器使用覆盖层悬浮窗，不占用 TabView 或列表布局；模拟器已检查收起、展开和拖动。播放页保留一行模式、倍速、睡眠和系统音频路由图标；移除原输出说明面板。
- 播放位置直接读取 AVAudioPlayer 时钟，TimelineView 只更新局部进度；睡眠定时采用可取消的单次截止任务。播放器不再每 0.25 秒发布整个模型；更多菜单使用曲目与播放信息快照，播放结束和库扫描仍能正确更新。另修复音频激活失败/服务重置时的迟到回调与假播放状态。
- 手机传输不再每秒轮询并发布整个音乐库；真实 LAN 字节事件及旧 WC 原生 Progress KVO 更新独立 PhoneTransferProgress。重复值不发布，停滞由一次可取消的失效任务清除过期速度。列表排序在局部进度观察内完成，正在传输仍优先置顶。
- 总剩余时间聚合串行队列的剩余大小，以实测速率平滑，文案至少间隔 15 秒才调整；暂停、未知文件大小、尚在准备或停滞时隐藏，不伪造保存耗时。传输两个标签均移除多选和更多菜单，以一个原生清扫图标清除当前标签；SF Symbols 在验证 runtime 无 broom 名称，使用 paintbrush。
- 图标通过内置 image_gen 参考编辑生成，使用蓝色手表与音符，iPhone 浅/深两种外观，Watch 深色圆形裁切；全部 AppIcon 为无 Alpha 的 1024×1024 PNG。iPhone 使用系统动态颜色资产，Watch 保持系统深色高对比。

测试结果：串行总 ETA 20 项、独立观察发布 5 项；真实 iPhone 模型 controls 22、send 85、foreground 87、bulk 35 项，均通过。原生播放器 iOS/watchOS 各 54 项，覆盖无定时全局发布、睡眠截止替换/取消、播放位置保存、音频激活/结束竞态及重置回调失效。Watch 布局 72 项、方向 145 项均通过。既有播放队列 46,760、音频格式 186、内嵌元数据 277、封面 40、列表 42、LAN 协议 89、保存回执 36、库存 25、文件版本 23 项及速度估算测试通过。

界面检查使用 iOS/watchOS 26.5 模拟器，传输截图为模拟布局夹具，不是无线链路速度证据：

- [目录内长按多选](Artifacts/Previews/Redesign/phone-folder-selection-light.png)、[批量操作菜单](Artifacts/Previews/Redesign/phone-selection-menu-light.png)、[拖动后的收起浮窗](Artifacts/Previews/Redesign/phone-floating-collapsed-light.png)。
- [深色播放器菜单](Artifacts/Previews/Redesign/phone-player-menu-dark.png)、[进行中与总 ETA](Artifacts/Previews/Redesign/phone-transfers-dark.png)、[浅色已传输页](Artifacts/Previews/Redesign/phone-transfers-completed-light.png)。
- [40mm 横屏接收页](Artifacts/Previews/Redesign/watch-40-transfer-landscape-right.png)、[49mm 竖屏接收页](Artifacts/Previews/Redesign/watch-49-transfer-portrait.png)、[40mm 横屏播放器](Artifacts/Previews/Redesign/watch-40-player-landscape-right.png)、[49mm 横屏设置](Artifacts/Previews/Redesign/watch-49-settings-landscape-right.png)。

手表时间限制：在 watchOS 26.5 的 40/49mm 模拟器，View 与 Scene 的公开 persistentSystemOverlays(.hidden) 组合未能可靠隐藏固定系统时钟。最终移除自绘时钟与无效隐藏尝试，保留单个系统时间并为它预留物理顶部空间；电量与应用内容随充电方向旋转，按键保留 44pt 触控及曲面边距。系统时间方向仍由 watchOS 控制，本轮未实现让系统时间自动跟随充电摆放旋转，未使用私有 API。Apple 论坛亦有 watchOS 26 时钟不再自动避让的报告：[官方论坛讨论](https://developer.apple.com/forums/thread/796142)。最低 watchOS 10 保持不变。

本轮仅模拟器验证，没有安装、启动或操作真机；真实重力、充电状态、无线传输速度及最终菜单体验由用户手动验收。

最终构建：完整 Debug 与 Release 通用 iOS Simulator 构建均成功（含嵌入的 Watch target）；Watch 独立 Debug 构建与最低 watchOS 10 检查通过。仅有工具链 AppIntents 未使用及已签名嵌入二进制不重复 strip 的标准提示，没有源码编译警告。最终 Watch 模拟器实际 HTTP 前台生命周期回归 2 场景通过，覆盖下载中 inactive 取消、保存前 inactive 保留缓存、回 active 新清单重试及最终 SHA 一致。

Watch 重力采样另外改为 Core Motion 原生串行队列回调，移除 0.25 秒手动取样 Timer；停止和重启用 generation 排除迟到回调。相关 Watch 源码通过 Swift 6 严格并发类型检查。电量因 WatchKit 未提供变更通知，保留仅前台的受限采样，值未变时不发布界面更新。


## 固定覆盖播放条与 Watch 原生导航（2026-10-29）

- 手机播放条固定叠放在系统标签栏上方，两边 16pt、条高 72pt，保留封面入口和上一首/播放暂停/下一首。删除拖动手势、拖动柄、收起状态和悬浮球；旧 FloatingPlayerView 已删除，改为边界仅覆盖条本身的 PinnedPlayerView。系统 TabBar 上缘通过原生布局回调读取，没有高度轮询。
- 音乐库根目录、歌曲和传输列表在播放条存在时增加 88pt 可滚动尾部空间。使用 14 个临时空目录在原生 iPhone 26.5 模拟器滚到最底部，确认最后一个目录可完整出现在条上方，播放条不参与列表的纵向排版。测试目录清理只删除本轮创建的空目录。
- 手机播放页模式、速度、睡眠、系统音频输出统一为四个 44pt 图标入口，没有按钮说明文字，保留可访问性标签与选中状态。
- Watch 电量移至“随身音乐”标题之后，移除独立电量栏；音乐库、歌曲、管理、表单及信息行统一显式圆角卡片和曲面侧边距。
- Watch 播放器分为歌曲封面/歌名/歌手、四操作图标、三播放按钮三个纵向区块；四操作顺序与手机一致。移除旧“更多”、设置/队列专用入口及仅供旧页使用的子视图。竖屏使用原生返回，原生导航保留系统时钟所有权，未调用私有 API。
- 表冠交给 WKInterfaceVolumeControl(origin: .local) 的原生 focus/resignFocus，关闭直接操作弹层或结束音频输出选择后恢复焦点；不模拟系统音量写入，也不通过轮询抢焦点。输出激活增加完成回调，成功、失败、忙碌拒绝或播放器释放后均能返回，旧无参数调用兼容。

路由闪动确认包含两项原因：原先 viewport.center(in:) 用全局 frame 反向抵消 NavigationStack 的动画位移，令新旧页叠在同一位置；另根页隐藏导航栏、目的页显示导航栏，会在进入过程中改变 safeArea，导致内容先上移再下跳。现改为页内局部布局、不透明背景和裁切，并统一导航栏可见性，不增加私有导航参数、固定延时或安全区缓存。录屏调试只使用 Debug 一次性预览延迟，不进入 Release。

验证：完整 Debug、Release 通用 iOS Simulator 构建（包含 Watch）通过，watchOS 最低版本继续为 10。原生 iOS / watchOS 静音播放器集成各 61 项通过，其中新增 7 项输出完成与焦点返回路径；Watch 本地页面布局 384 项、方向规则 145 项通过。模拟器检查包含 iPhone 长目录尾部、40/49mm 播放页、左右充电横屏、根页标题电量、圆角列表、速度与睡眠原生弹层。

截图保存在 [PinnedPlayer 预览目录](Artifacts/Previews/PinnedPlayer)：[目录底部与固定条](Artifacts/Previews/PinnedPlayer/phone-library-last-folder-light.png)、[手机四图标](Artifacts/Previews/PinnedPlayer/phone-four-controls-light.png)、[40mm 播放页](Artifacts/Previews/PinnedPlayer/watch-40-player-portrait.png)。

限制：watchOS 原生确认弹窗仍沿系统方向呈现；模拟器音频服务不能验证真实蓝牙耳机的表冠音量或焦点，需用户手动检查。未安装、启动或操作任何真机。

最终补查：音乐库与目的页统一原生导航栏可见性后，重新安装最终候选到40/49mm模拟器；49mm圆角音乐库、歌曲列表、竖横屏播放器及横屏传输页再次检查通过。最终截图：[标题后电量及圆角目录](Artifacts/Previews/PinnedPlayer/watch-49-library-rounded.png)、[歌曲列表](Artifacts/Previews/PinnedPlayer/watch-49-tracklist-rounded.png)、[竖屏播放器](Artifacts/Previews/PinnedPlayer/watch-49-player-portrait.png)、[横屏播放器](Artifacts/Previews/PinnedPlayer/watch-49-player-landscape-right.png)、[横屏传输页](Artifacts/Previews/PinnedPlayer/watch-49-transfer-landscape-right.png)。固定播放条在浅色长目录中验证尾部留白，另保存[深色固定播放条](Artifacts/Previews/PinnedPlayer/phone-fixed-player-dark.png)。本轮14个临时空目录已清理。

导航录屏逐帧复核：最终40mm真实 NavigationStack push 的播放器首帧出现后，24个采样的封面顶边均为106px，23个完整播放按钮采样的顶/底均为260/342px，未再出现导航栏后补引起的垂直跳位；只保留正常横向入场。供复核：[1.25秒过渡短片](Artifacts/Previews/PinnedPlayer/watch-40-navigation.mp4)、[关键帧对照](Artifacts/Previews/PinnedPlayer/watch-40-navigation-frames.png)。播放器测试及截图使用生成的MP3/FLAC夹具，没有发送用户音乐。

最终代码补齐：音频会话尚未激活时首次表冠 focus 可能无效，因此真实播放从暂停转为开始时，以一次状态事件重新请求系统焦点；弹层期间仍不抢焦点，无轮询。手机尾部空白独立成 section，保留目录卡片最后一行的原生圆角。


## Watch 完整画布与边缘滚动（2026-10-29）

用户真机图显示原生返回栏和底部黑条压缩了可见面积。本轮确认三个叠加原因：转屏前扣掉30/38pt的整条物理区域；所有目的页保留原生导航栏占位，根页另有自绘标题；Surface/Page/List祖先多层矩形裁切阻止卡片在安全区边缘继续绘制。

- WatchSurfaceMetrics 的逻辑画布面积现在始终等于完整物理屏，只交换横屏宽高，绕物理中心旋转；不再减去整条时钟区域或移动画布中心。
- 根页、导航目的页和模态页统一隐藏原生导航栏，采用32pt视觉、44pt点击范围的自定义返回/关闭。播放器横屏将返回叠在歌曲信息行的空位，避免再占一整行。
- 通过物理时钟角落的四向逆映射，只对元数据、标题、行内文字、底部按钮等真正相交的区域避让；画布和卡片背景不因这些边距缩小或遮盖。系统仍拥有唯一时钟。
- 去除Surface/Page总画布clip；List明确plain样式、隐藏系统背景、允许滚动内容越过自身clip，末项通过scroll content margin滚回可操作范围。保留卡片/封面自身圆角、曲面侧边距和本地导航坐标。
- 播放器与接收页继续三段或对应接收布局，局部适配时钟；表冠系统音量focus和真实播放后的重新请求逻辑未改。

验证：Debug与Release完整通用模拟器构建（含Phone宿主和Watch target）通过；1224项完整画布/时钟映射/44pt操作避让/本地导航断言、145项方向规则断言通过。40/49mm分别检查竖屏、左右充电横屏、音乐库长列表和横屏传输。截图已确认卡片或下一行能露到物理屏幕边缘，不再在屏幕内提前矩形截断。真实NavigationStack的Debug延迟push录屏未见原生栏后补或全局坐标抵消引起的跳位；没有给生产路由加延时。

最新截图：[49mm竖屏播放器](Artifacts/Previews/ImmersiveWatch/49-player-portrait.png)、[49mm横屏播放器](Artifacts/Previews/ImmersiveWatch/49-player-landscape-right.png)、[49mm横屏列表](Artifacts/Previews/ImmersiveWatch/49-library-landscape-right.png)、[40mm横屏列表](Artifacts/Previews/ImmersiveWatch/40-library-right.png)、[40mm反向横屏](Artifacts/Previews/ImmersiveWatch/40-player-left.png)、[横屏接收](Artifacts/Previews/ImmersiveWatch/49-transfer-landscape-left.png)。所有截图为模拟器夹具，测试不播放用户音乐。临时空目录按当前沙盒路径清理，未操作任何真机。

[本轮自定义返回与全画布导航过渡短片](Artifacts/Previews/ImmersiveWatch/40-navigation.mp4)。40mm的8个临时空目录与49mm的8个唯一测试目录均已按当前沙盒路径清理。

## iPhone 协议同意、精简设置与部署网页（2026-10-29）

本轮在 `main` 开发。iPhone 通过独立 PrivacyConsentGate 检查当前协议版本：首次、无效记录或版本变化时全屏提示，仅底部并排灰色“取消”和主题色“同意并继续”，另提供离线协议阅读入口。取消不写入记录、不初始化 PhoneLibrary / MusicPlayer，停留可再次查看协议的页面；同意仅在本机保存协议版本和时间，再次启动直接进入业务页面。缺少协议资源时不允许同意。Apple Watch 没有新增签署流程。

音乐库左上角增加设置，首页仅“隐私协议”和“关于”。二级协议页可查看隐私协议、用户协议与撤回同意；关于显示真实 Bundle 版本、李浩（个人开发者）及邮件支持入口。设置整个路由期间收起固定播放条，避免遮挡协议正文。撤回先停止本机播放并清理系统媒体信息，然后关闭 HTTP / WC 委托、所有发送、导入、进度观察、消息等待和元数据任务，清除同意记录并返回门禁页；保留本地音乐与传输队列。取消导入使用 64KiB 分块读取与 NSFileCoordinator 取消，不依赖对象释放才能停止。

三个自包含 HTML 位于 PhoneApp/Legal，既是应用内离线资源，也是网页部署源；内联 CSS、无 JavaScript / 外部资源 / 统计，适配深浅色、窄屏与打印。WKWebView 使用临时数据存储、禁用脚本，仅允许随包附带的三个文件与页内锚点；用户主动点击外部链接才交由系统浏览器或邮件客户端处理。Website/package.sh 生成的部署包仅包含 privacy.html、terms.html、support.html 及 support 的 index.html 副本。

协议文字按代码审计描述：系统文件选择器导入 MP3/FLAC，本机音乐/播放/传输信息，配对设备局域网 HTTP（未声明 TLS 或端到端加密）、临时令牌与校验、系统备份、独立删除，以及用户自愿支持邮件和网站托管日志。隐私披露与同意设计参考 [Apple 5.1.1](https://developer.apple.com/app-store/review/guidelines/#data-collection-and-storage) 与 [个人信息保护法第十四至十七条](https://www.cac.gov.cn/2021-08/20/c_1631050028355286.htm)，没有把本机数据表述为开发者服务端收集。

验证结果：

- 同意状态 25 项断言通过，覆盖取消不写、阅读后重开、版本变化、有效时间、损坏记录、重复事件及撤回清除；前台队列探针 99 项（新增撤回、迟到回执、拒绝操作、重新同意恢复意图与导入取消），既有批量文件操作 35 项通过。
- 最终 Debug / Release 通用 iOS Simulator 完整构建（含 Watch target）成功，无源码编译警告；协议版本、全部相对链接和锚点、无外部依赖、部署 zip 与 Debug / Release 应用内文档字节一致检查通过。
- iOS 26.5 模拟器实际操作首次提示、取消、未同意离线阅读、HTML 互链、同意后进入、冷启动跳过、设置仅两项、关于、撤回后清除记录返回门禁；已有三首模拟器夹具音乐保留。测试签署键与播放恢复键恢复，外观恢复原浅色；没有安装、启动或操作真机，没有发送邮件。
- 浏览器检查桌面深色与390px浅色窄屏、正文互链和FAQ展开，没有横向溢出。静态网页交付用户部署，没有注册或发布托管网站。

界面：[浅色首次提示](Artifacts/Previews/PrivacyConsent/consent-light.png)、[深色首次提示](Artifacts/Previews/PrivacyConsent/consent-dark.png)、[精简设置](Artifacts/Previews/PrivacyConsent/settings-dark.png)、[离线隐私协议](Artifacts/Previews/PrivacyConsent/privacy-offline-dark.png)、[关于](Artifacts/Previews/PrivacyConsent/about-dark.png)。网页：[桌面隐私页](Artifacts/Previews/Legal/privacy-desktop-dark.png)、[手机支持页](Artifacts/Previews/Legal/support-mobile-light.png)。部署使用 [压缩包](Artifacts/Deployment/watchmusic-web-2026-10-29.zip) 和 [说明](Website/README.md)。

## 传输页设置与系统音量（2026-10-29）

- 设置入口从音乐库移到传输页右上角，以原生 ToolbarItemGroup 按设置、清理的顺序排列；清理禁用不会禁用设置。设置导航归属传输标签，阅读期间隐藏播放条；切回音乐库或从设置返回时恢复正常播放条。设置内容及同意流程保持原有行为。
- 手机播放页删除独立音量滑条及其绑定。共享播放器删除应用内可变增益、持久化和恢复逻辑，迁移清除旧 player.volume 偏好，真实 AVAudioPlayer 始终保持标准增益1；不改变系统音量本身，避免旧的应用衰减或静音在移除入口后仍影响播放。
- 手表播放器布局、页面结构及表冠焦点逻辑均未改动，继续用 WKInterfaceVolumeControl(origin:.local) 接管系统本地音量；只有相关注释更新。官方 [focus() 说明](https://developer.apple.com/documentation/watchkit/wkinterfacevolumecontrol/focus()) 确认表冠增减音量能力；不能用模拟器证明真实蓝牙输出或物理表冠的音量变化。
- 离线与可部署隐私/支持页同步新的设置路径，重新打包 ZIP；仅入口说明变化，不改变数据处理或协议同意版本。已有未跟踪的网页解压目录保留原样。

验证：Debug、Release完整通用iOS Simulator构建（含Watch）通过，无源码编译警告；iOS/watchOS模拟器播放器集成各65项通过，覆盖旧0.7衰减及0静音迁移、真实解码器增益与播放恢复。HTML版本、离线约束、链接锚点、ZIP和两种构建内资源一致检查通过。iOS26.5原生模拟器实际验证音乐库无设置、传输页设置在清理左侧且空记录时仍可用、设置仅两项、设置与音乐库标签切换的播放条恢复，以及浅深色播放页只剩进度滑条和原四个操作图标。使用已有模拟器音频夹具，未播放用户音频；测试同意与播放恢复键及浅色外观已恢复。未安装或操作真机，实际表冠音量由用户手动确认。

截图：[音乐库](Artifacts/Previews/SystemVolume/library-light.png)、[传输页设置位置](Artifacts/Previews/SystemVolume/transfers-settings-light.png)、[浅色播放页](Artifacts/Previews/SystemVolume/player-system-volume-light.png)、[深色播放页](Artifacts/Previews/SystemVolume/player-system-volume-dark.png)。

## 手机播放页空间分配与 Watch 表冠实际挂载修复（2026-10-29）

手机原播放页删除音量滑条后仍用内容自然高度和固定封面比例，底部留下空白。现采用独立 PhonePlaybackLayout 和 SwiftUI Layout：先测量文字、进度、播放控制与四操作图标的自然高度，将剩余空间优先给正方形封面，再分配区块间距，末控件距内容底部20pt。页面至少填满当前可用高度；小屏、大字、长标题或睡眠定时令内容超高时保留滚动范围，不压缩文字和操作区。菜单快照、局部时钟更新及原有操作保持。

Watch 本轮确认了上一轮静态API审查遗漏的问题：40/49mm旧版实际 NavigationStack push 后都只有 page-appeared，未创建 WKInterfaceVolumeControl。digitalCrownAccessory 在当前无SwiftUI表冠宿主的页面未挂载附属内容，因此 focus 根本没有执行；播放器本身没有分页或滚动容器。现把正常28×64尺寸、正常透明度、enabled的原生音量控件常驻在不透明页面背景后，不添加可见音量条，不变动前景布局。继续按页面、真实播放激活、弹层、输出选择和前后台事件请求或释放原生焦点，没有生产轮询、延时重试、App增益模拟或系统音量写入。使用 [Apple WKInterfaceVolumeControl](https://developer.apple.com/documentation/watchkit/wkinterfacevolumecontrol) 的 [focus()](https://developer.apple.com/documentation/watchkit/wkinterfacevolumecontrol/focus())。

验证：

- 手机布局2137项断言通过，覆盖多种可用尺寸、标题高度和可选定时高度，检查方形封面、自然控件高度、无重叠、底部边距及大字溢出范围。iPhone17Pro浅深色、独立SE3默认/大字截图通过；SE3默认字号完整显示全部操作。CUA对大字滚动输入返回 noWindowsAvailable，未宣称实际滚到底通过；滚动内容范围另由几何断言验证。临时QA模拟器已删除，17Pro测试同意/播放键与浅色外观恢复。
- Watch两种尺寸共6个真实native生命周期场景通过：正常挂载各6事件，倍速弹层不抢焦点各4事件，开关弹层与NavigationStack返回完整cycle各16事件。cycle仅在Debug模拟器明确标志下由一次可取消测试夹具驱动，等待实际首次focus请求信号后打开/关闭原生弹层，再调用同一dismiss，确认释放、再次请求、拆卸和清理后无迟到focus。不是手动界面操作，也不代表物理音量变化。40mm前后截图排除系统时钟角落后变化像素为0；49mm只检查修复后外观，旧截图含启动遮罩，不用作像素对比。
- 最终Debug/Release完整通用模拟器构建（含Phone/Watch）通过，无源码编译警告；旧协议资源一致检查通过。没有安装、启动或操作真机，未播放用户音频。Watch本轮测试偏好及临时trace已清理。

完整证据与回归命令见 [CrownMount](Artifacts/Previews/CrownMount/README.md)。记录仅在Debug模拟器且显式 -preview-crown-trace 时产生；真机和Release不记录。实际物理表冠焦点与蓝牙输出音量仍由用户手动验收：重新安装两端构建，手表连接耳机播放，转动表冠；再打开并关闭倍速/定时弹层，确认调节仍可用，返回音乐库确认列表滚动恢复。

截图：[手机浅色](Artifacts/Previews/PlaybackLayoutV2/phone-player-light.png)、[手机深色](Artifacts/Previews/PlaybackLayoutV2/phone-player-dark.png)、[SE3默认字号](Artifacts/Previews/PlaybackLayoutV2/se3-player-default.png)、[SE3大字顶部](Artifacts/Previews/PlaybackLayoutV2/se3-player-accessibility-top.png)、[40mm手表修复后](Artifacts/Previews/CrownMount/40-fixed.png)、[49mm手表修复后](Artifacts/Previews/CrownMount/49-fixed.png)。

## 正式应用标识与系统切歌播控（2026-10-29）

工程更名为 `WatchMusic.xcodeproj`，targets、schemes 和 products 分别为 `WatchMusic`、`WatchMusicWatch`；两端显示名为“随身音乐”，正式Bundle ID分别为 `com.lihao.WatchMusic`、`com.lihao.WatchMusic.watchkitapp`。Watch companion ID继续从主应用标识派生。保留原开发团队、自动签名、版本0.1.0(1)、最低iOS17/watchOS10和全部LaunchAction选项，包括Watch的Release、不附加调试器、PosixSpawn。当前README、两端安装提示、关于后备名称、运行队列标签、回归脚本、离线与部署网页同步正式命名；历史验证截图和记录保留原事实。

新Bundle ID具有独立沙盒，旧实验应用数据保留，不自动迁移音乐或同意记录。原项目、当前仓库物理目录位置及用户已有未跟踪网页解压目录未改动；网页ZIP已重新生成。保持现有 `.lan-download.v2` 后缀、持久化目录与任务协议版本，未为命名调整改写传输格式。

系统播控移除±15秒handler，明确禁用skipForward/Backward与连续seekForward/Backward，启用上一首/下一首及播放暂停；保留changePlaybackPosition系统进度拖动。参考 [Apple远程播控命令](https://developer.apple.com/documentation/mediaplayer/mpremotecommandcenter) 和 [companion标识要求](https://developer.apple.com/documentation/bundleresources/information-property-list/wkcompanionappbundleidentifier)。

验证：iOS/watchOS播放器集成各70项通过，新增5项先模拟旧跳秒命令启用和切歌禁用，再检查真实MPRemoteCommandCenter恢复目标配置。完整Debug/Release通用模拟器构建、未签名Release通用真机目标构建均成功（含嵌入Watch）；直接读取三种产物Info.plist核对两端标识、companion关系、显示名、可执行名称和版本。两个Scheme与改名前LaunchAction字典逐项一致，Xcode列出的targets/schemes仅正式命名。网页源/ZIP/两种模拟器安装包内文档一致，当前运行源码与工程无Lab/Demo标记；正式Watch ID的真实挂载/弹层/返回探针16事件通过。未操作真机，未注册、上传或发布App Store记录，系统控制中心最终外观由用户手动安装两端后播放音乐确认。

## 空状态移除重复按钮（2026-10-29）

按用户要求，音乐库“还没有目录”和目录内“还没有音乐”仅保留图标、文字；删除两处ContentUnavailableView actions以及随附按钮样式，右上角新建目录/导入音乐入口保持。搜索无结果也继续只显示对应空提示。全PhoneApp检查未发现其他同构的空状态重复入口，传输和协议缺失页本来没有actions。

Debug/Release完整通用模拟器构建通过；iOS26.5空音乐库、空目录均检查浅/深色，确认内容区无按钮、右上角入口可见。CUA坐标点击被noWindowsAvailable拒绝，因此目录页使用已有Debug导航预览检查，没有宣称实际点击或文件导入通过。本轮仅创建一个模拟器空目录并已删除，临时同意/播放偏好和浅色外观恢复；未操作真机，用户现有Config/PhoneInfo.plist修改未纳入提交。

截图：[音乐库浅色](Artifacts/Previews/EmptyLibrary/library-light.png)、[音乐库深色](Artifacts/Previews/EmptyLibrary/library-dark.png)、[目录浅色](Artifacts/Previews/EmptyLibrary/folder-light.png)、[目录深色](Artifacts/Previews/EmptyLibrary/folder-dark.png)。

## 移除导入完成计数（2026-10-29）

删除目录列表内“已导入xx首”提示，同时移除PhoneLibrary中全局importSummary状态、清理赋值和仅供提示使用的成功计数，避免上一次导入结果在其他目录残留。导入中进度、结束后的目录刷新和失败提醒保留。

Debug/Release完整通用模拟器构建通过，既有批量文件操作探针35项通过，源码与测试无已删除状态引用。未新增浅层界面测试、未操作真机；用户Config/PhoneInfo.plist修改保留且不纳入本次提交。

## 1.0.0 发布分支（2026-10-29）

iPhone/Watch的Debug与Release共四处MARKETING_VERSION统一为1.0.0，Build保持1；关于后备版本、README、技术支持HTML与部署ZIP同步。隐私协议版本仍为2026-10-29。版本提交在main完成，release分支从该提交创建并推送，后续开发继续留在main；未创建版本标签或发布托管版本。

Debug/Release完整通用模拟器构建成功，直接读取两种安装包及其嵌入Watch的Info.plist，确认均为1.0.0(1)且companion关系一致。网页源与ZIP版本一致检查通过；已有PhoneInfo.plist及Watch Scheme本地修改保留，不纳入版本提交。未操作真机。

## Watch 音量提示与播放控制（2026-10-30）

从 main 新建 `feature/watch-playback-controls`。播放器继续由原生 `WKInterfaceVolumeControl(origin: .local)` 接管表冠；独立的浮层通过 [AVAudioSession.outputVolume 的 KVO](https://developer.apple.com/documentation/avfaudio/avaudiosession/outputvolume) 跟随真实系统音量，显示图标、百分比和音量条，最后一次变化 1.4 秒后隐藏。常驻透明宿主承载观察者生命周期，提示消失后仍可再次出现；弹层、选择输出、离页及进入后台立即取消观察与隐藏任务。旧页面的迟到事件使用代际标识隔离。不增加第二个 Crown 焦点，也不写系统音量或恢复应用增益；到达音量上下限后继续空转不会产生 KVO 变化。

“下一首”继续使用 [系统双指互点两次主操作](https://developer.apple.com/documentation/watchos-apps/enabling-double-tap)，补充页面可见、scene active、无弹层和输出选择、非准备播放的限制，并让系统高亮遵循按钮圆角。需要 watchOS 11 和支持该手势的设备；物理手势未在模拟器验收。

系统播控补全队列数量、当前索引、稳定歌曲标识和非直播标记，并修复队列重排、删除非当前歌曲后系统信息未同步的问题。既有后台 audio、longFormAudio 会话、歌曲元数据和上一首/播放暂停/下一首远程命令继续提供系统 Now Playing 集成。[系统决定 Now Playing 的实际展示](https://developer.apple.com/documentation/mediaplayer/mpnowplayinginfocenter)，这些修改不能证明或强制表盘智能叠放自动显示播放卡片；该项仍需在真机播放后上划验收，并检查系统“智能叠放 → 实时活动”设置。

验证结果：

- Debug / Release 通用 iOS Simulator 完整构建通过（含 Watch），无 Swift 源码编译警告；仅有未使用 AppIntents 的元数据提取提示。
- iOS / watchOS 播放器静音集成各 81 项断言通过，覆盖系统播放/暂停/seek/结束信息、队列同步、停止清理与 MP3/FLAC 内嵌封面；队列逻辑 46,760 项、Watch 全画布与安全区 1,224 项通过。
- WatchVolumeFeedback 生产模型探针 22 项通过：KVO 观察启停、有效/重复/无效值、调节延后隐藏、离页清理以及旧事件/旧隐藏任务隔离。用手动 KVO 通知和音量事件夹具验证链路，不写系统音量，不激活音频。
- 40mm / 49mm 实际 SwiftUI 页面各通过音量提示场景（14 个生命周期事件）、弹层不抢焦点（4 个事件）、弹层释放/重新聚焦及返回拆卸（17 个事件）。提示场景包含显示、再次更新、自动隐藏、重新显示、再次隐藏，并检查截图；音量来自 Debug 模拟器夹具，不能代表物理表冠。UI 探针须逐台运行，初次并行启动时页面未进入 active，串行复测全部通过。
- 未安装、启动或操作真机，未播放用户音频；模拟器测试歌曲、播放偏好及临时 trace 已清理/恢复。用户已有 PhoneInfo.plist、Watch Scheme 与未跟踪网页解压目录保留。

截图：[40mm 音量提示](Artifacts/Previews/PlaybackControls/40mm/volume-visible.png)、[40mm 自动隐藏后](Artifacts/Previews/PlaybackControls/40mm/volume-dismissed.png)、[49mm 音量提示](Artifacts/Previews/PlaybackControls/49mm/volume-visible.png)、[49mm 自动隐藏后](Artifacts/Previews/PlaybackControls/49mm/volume-dismissed.png)。对应的 volume-trace.jsonl 与截图同目录。

```sh
Tests/run-watch-volume-feedback-probe.sh WATCH_SIMULATOR_UDID
python3 Tests/run-watch-crown-mount-probe.py WATCH_SIMULATOR_UDID /absolute/path/Debug-watchsimulator/WatchMusicWatch.app --volume-feedback
python3 Tests/run-watch-crown-mount-probe.py WATCH_SIMULATOR_UDID /absolute/path/Debug-watchsimulator/WatchMusicWatch.app --dialog
python3 Tests/run-watch-crown-mount-probe.py WATCH_SIMULATOR_UDID /absolute/path/Debug-watchsimulator/WatchMusicWatch.app --cycle
```

## 右上角紧凑音量条（2026-10-30）

音量提示改为右上角 44×5pt 胶囊条，不显示图标、文字或百分比，保留无障碍音量标签。填充宽度随系统音量以 0.16 秒 easeOut 平滑过渡；弹出与隐藏组合缩放、轻微右移和淡入淡出，采用 0.28 秒弹簧动画，最后一次变化 1.4 秒后隐藏。系统开启“减少动态效果”时关闭运动动画。

浮层使用完整页面坐标并独立忽略安全区，竖屏放在系统时钟下方；旋转页面利用歌曲信息与操作按钮之间的空隙，同时避让时钟和返回按钮。仍由常驻透明宿主观察音量，不占触控或 Crown 焦点，不改音量观察和隐藏任务模型。

Debug / Release 通用模拟器完整构建通过（含 Watch），无 Swift 源码编译警告。40mm、49mm 竖屏及40mm向左横屏实际页面音量场景各 14 个生命周期事件通过，覆盖显示、调节更新、隐藏和再次显示；截图确认细条位于右上角且无文字，横屏没有覆盖歌名或系统时钟。使用 Debug 音量事件夹具，未操作真机、未播放用户音频。用户既有本地修改保留。

截图：[40mm 小音量条](Artifacts/Previews/CompactVolume/40mm/volume-visible.png)、[40mm 隐藏后](Artifacts/Previews/CompactVolume/40mm/volume-dismissed.png)、[49mm 小音量条](Artifacts/Previews/CompactVolume/49mm/volume-visible.png)、[49mm 隐藏后](Artifacts/Previews/CompactVolume/49mm/volume-dismissed.png)。

## 固定页面右上角的竖向音量条（2026-10-30）

按用户确认，音量条固定在当前页面右上角，屏幕旋转后仍保持这个逻辑位置。删除按表冠、时钟或内容区域重新定位的逻辑，位置统一为距顶40pt、距右8pt。样式改为5×32pt竖向胶囊，音量填充从下向上平滑变化；显隐只组合向右14pt位移与透明度，不使用纵向位移或顶部缩放。继续在最后一次音量变化1.4秒后隐藏。

Debug / Release 完整通用模拟器构建通过（含Watch）。40mm的竖屏、左横屏、右横屏、倒置，以及49mm竖屏共5个真实页面场景通过，每场景14个生命周期事件，均包含Crown焦点请求与两次显示/隐藏。截图确认旋转后音量条仍位于当前页面右上角；模拟器截图使用物理屏幕方向，横屏画面中的条随页面一起旋转。使用Debug音量事件夹具，未操作真机、未播放用户音频；用户原有本地修改保留。

截图：[40mm竖屏](Artifacts/Previews/VerticalVolume/40mm-portrait/volume-visible.png)、[40mm左横屏](Artifacts/Previews/VerticalVolume/40mm-landscape-left/volume-visible.png)、[40mm右横屏](Artifacts/Previews/VerticalVolume/40mm-landscape-right/volume-visible.png)、[40mm倒置](Artifacts/Previews/VerticalVolume/40mm-upside-down/volume-visible.png)、[49mm竖屏](Artifacts/Previews/VerticalVolume/49mm-portrait/volume-visible.png)。对应隐藏后截图与trace保存在同目录。

## 暂停后台资源释放与能耗优化（2026-10-30）

先将 `feature/watch-playback-controls` 快进合并并推送到 `main`（`2e22da6`），再从该主分支创建 `feature/energy-efficiency`。用户已有 PhoneInfo.plist、Watch Scheme 和未跟踪网页解压目录保留，不纳入能耗提交。

本轮针对用户“播放暂停后按表冠回到表盘，清晨快速掉电”的线索检查资源生命周期。旧代码暂停仅调用 AVAudioPlayer.pause，退后台仅保存位置，没有主动释放音频准备资源或停用会话；这是一条已确认的资源收尾遗漏，尚无真机能耗证据证明它是本次掉电的唯一原因。

- 两端暂停进入 background，或 background 中发生暂停、睡眠定时、耳机断开时，停止底层播放器以释放已准备的硬件，再停用音频会话。保留原实例、歌曲、位置、队列、模式、倍速和系统播控，继续播放时重新 prepare。前台短暂停保持原有资源准备状态，维持表冠、输出选择和快速续播；inactive 不作为实际 background。
- 正在播放、有效播放准备和未结束的输出选择受到保护。取消后的迟到激活和失败结果仍按当前意图清理；旧请求不能停用新播放。停用失败只在后续生命周期或音频事件重试，不新增后台轮询。系统播控封面按图片内容复用，定位、倍速和生命周期发布不重复创建同一封面。
- 手表不可见时释放显示层启用的电量监测，停止方向采样，已排队的读取回调不在后台继续执行；回前台立即恢复，保留前台 3 秒电量读取和 0.25 秒方向采样频率。手机进度与睡眠倒计时只在 active 刷新，睡眠截止动作仍由播放器的单次任务负责。
- 手表库存查询绑定前台代际，退出 active 后使排队请求失效，实际大文件摘要每 64 KiB 检查取消。手机识别临时取消并沿用现有自动重试，保留等待任务和已完成的有效缓存；正常成功回复格式不变。

验证通过：

- Xcode 27.1：iPhone 与内嵌 Watch 的 Debug 通用模拟器完整构建、Release 通用真机架构完整构建通过。构建使用 `CODE_SIGNING_ALLOWED=NO`，不代表签名安装或真机能耗验收；仅出现未使用 AppIntents 的元数据提取提示。
- 最终播放器静音集成探针在 iOS 26.5、watchOS 26.5、watchOS 27.0 各通过 186 项断言。覆盖前台短暂停、后台资源释放与幂等、原位置/倍速/队列续播、真实后台播放、两种激活回调顺序、失败激活/准备/播放、停用失败后的事件重试、多个输出选择、中断恢复、耳机断连、睡眠截止，以及 MP3/FLAC 系统封面实例复用。测试使用注入的激活/停用与静音解码器，验证资源管理调用和状态，不测量真实硬件功耗。
- 库存实际文件与协议 31 项：确认真实大文件读取推进后取消，一秒内结束、快速返回前台不复活旧查询、不保存未完成摘要、新查询恢复。手机前台队列 104 项：临时库存拒绝后持久提交保留、自动重试且只派发一次，既有手动暂停及迟到响应隔离通过。追加与去重队列 85 项通过。
- 既有播放队列 46,760 项、方向规则 145 项、LAN 协议 89 项、保存回执 36 项通过。完整 diff 空白检查通过。
- 未安装或操作真机，未播放用户歌曲。仅为本轮启动的 watchOS 27 模拟器测试后关闭，原有已启动模拟器保留。

真机验收由用户手动安装两端后进行：先检查播放后暂停并回表盘，等待约一小时，记录起止电量；再验证持续后台播放、耳机播放/暂停、原位置续播、倍速、输出选择和睡眠定时。查重期间退出手表 App，应及时停止读取，重新打开后手机队列能自动继续。对照主分支时保持相近电量、佩戴、连接和屏幕设置；本轮不承诺具体省电百分比，也不以模拟器断言代替真实续航观察。

## iPhone / Watch 中英双语适配（2026-10-31）

将 `feature/energy-efficiency` 快进合并到本地 `main`（`84e6225`），从该提交创建 `feature/bilingual-localization`。既有 PhoneInfo.plist、Watch Scheme 修改及未跟踪的网页解压目录保留，不纳入本次提交。

两端共用 381 条简体中文 / 英文资源，覆盖音乐库、目录与歌曲操作、播放器与队列、传输、设置、协议、错误提示和无障碍标签。英文应用名为 WatchMusic；InfoPlist.strings 同时翻译本地网络及运动权限说明。开发语言设为英文，其他语言没有匹配资源时回退英文。iPhone 新增三份离线英文 HTML，保持中文协议的数据范围、用户权利、HTTP 非 TLS 说明、删除范围、日期和协议版本，页面链接仍受文件白名单限制。

传输队列和协议保留原状态及标识，显示层识别旧中英消息和带参数的错误，用查看设备的语言显示。嵌套错误只在明确错误包装内转换；歌曲名、目录名、文件名及元数据不翻译，即使歌曲恰好叫“播放”或“Paused”。英文计数采用 Songs / Tasks 等标签加数量，避免单复数不一致。导入和批量操作错误按整句格式化，不拼接中文动词。

视觉检查使用本轮新建的 iPhone SE（375pt，iOS 26.5）、40mm / 49mm Watch（watchOS 26.5）模拟器和独立音频夹具，不操作用户原有模拟器资料或真机。52 张实际页面截图保存在 `Artifacts/Previews/Localization`，其中 iPhone 英文 16 个页面/状态、Watch 英文每种尺寸 12 个页面/状态，另含中文回归图。预览播放器只准备暂停状态，不播放音频。

- iPhone：检查音乐库、目录、多选、播放器、滚动到底后的控制区、队列、进行中/已完成传输、设置、关于、协议入口及三份英文文档。长标题、状态和错误允许自然换行；总 ETA 和任务操作在空间不足时纵排。正常及最大辅助功能字号的同意页均检查，后者将按钮纵排，文字完整且正文可滚动。
- Watch：检查首页、歌曲列表、播放器、倍速、睡眠定时、存储、新建与重命名目录、目录管理、接收/暂停/保存。修复实际截图中 40mm 的管理标题及 Receiving 截断：窄屏选用 Folder / Song / Rename / Storage 短标题，接收顶栏空间不足时省去图标，保留完整文字；避免系统时钟和按钮遮挡。长歌曲元数据仍按可用空间省略。
- 部分首轮启动截图停留在加载或导航过渡画面，未作为验收证据。延长等待，并使用仅 Debug 模拟器的实际页面预览入口复拍；提交的对应图片均已重新目视检查。

验证通过：

- Xcode 27.1：Debug 通用 iOS Simulator 完整构建及 Release 通用 iOS 真机架构完整构建，均包含 Watch，使用 `CODE_SIGNING_ALLOWED=NO`。实际手机和内嵌手表产品的两套文案、应用名、权限文案及六份协议资源与源码一致。构建仅出现未使用 AppIntents 的元数据提取提示，不代表签名安装或真机验收。
- `Tests/run-localization-tests.sh`：381 个 key、527 处源码文字、两 target 资源归属、格式参数、离线文档版本与链接检查；真实临时 Bundle 在英文、简体中文、德语优先后英文、仅法语回退英文四种环境各 42 项断言通过，共 168 项。覆盖旧状态、混合语言历史、嵌套错误、空参数及用户歌曲名保留。
- 静音播放器集成：iOS / watchOS 各 186 项；手机批量文件操作 35 项；手机播放布局 2,137 项、Watch 画布与时钟避让 1,224 项、协议同意与撤回 25 项通过。
- 既有回归：播放队列 46,760、总 ETA 20、独立进度观察 5、LAN 协议 89、保存回执 36、前台状态 135、传输列表 42、真实 HTTP 源 45、音频格式 186、元数据 277、封面 40、源文件版本 23，以及传输指标测试通过。完整 diff 空白检查通过。

关键截图：[iPhone 英文传输](Artifacts/Previews/Localization/iPhoneSE/en/transfers.png)、[小屏播放器底部](Artifacts/Previews/Localization/iPhoneSE/en/player-bottom.png)、[最大字号同意页](Artifacts/Previews/Localization/iPhoneSE/en/consent-accessibility.png)、[40mm 接收页](Artifacts/Previews/Localization/40mm/en/receiving.png)、[40mm 目录管理](Artifacts/Previews/Localization/40mm/en/folder-actions.png)、[49mm 播放器](Artifacts/Previews/Localization/49mm/en/player.png)。

## Watch 输出连接后续播与按钮状态（2026-10-31）

将双语分支快进合并到本地 `main`（`395be48`），从此创建 `feature/watch-audio-output-ui`。用户原有 PhoneInfo.plist、Watch Scheme 和未跟踪网页解压目录保持原样，不纳入提交。

源码确认存在可重复的丢请求路径：原实现对 `oldDeviceUnavailable` 和音频中断一律调用 `pause()`，使待确认的原生激活请求 UUID 失效；若这些通知发生在首次选择输出期间，后来的成功回调无法继续用户刚才的播放动作。这是源码及注入事件验证的行为，并未以模拟器结果断言真机问题的唯一原因。

- 播放激活保留带请求 ID 的原曲及进度，首次选择期间的空路由转换和授权前中断不丢弃播放意图；只在这次原生激活成功后，结合实际路由及必要的前台返回事件完成一次播放，不重复打开选择器或轮询。恢复播放使用原位置；上一首仅重置当前曲时保留待播，真正切曲替换旧请求。
- 原生失败或取消立即作废请求，迟到的旧成功回调不能开播。主动暂停、停止、删除、无效曲目、已授权后的中断、真正断连及音频服务重置均清理相应待播状态。断连通知在 actor 切换前捕获 previousRoute 快照，避免快速连接后断开时，迟读 currentRoute 已为空而误保留请求。单纯手动选择输出不生成播放意图；媒体重置也清理手动选择状态，避免按钮永久禁用。
- `audioOutput` 从实际 `currentRoute.outputs` 更新，`isSelectingAudioOutput` 统一控制输出按钮、表冠焦点与双指快捷。未连接外设时原 airplayaudio 图标为灰色；耳机、HomePod / HomePod mini、车载端口识别后使用对应蓝色图标；未知端点保持蓝色原图标。中文所有者名紧接 AirPods、中文房间名紧接 HomePod 的名称也覆盖；蓝牙音箱不会仅因协议或名称包含相似单词而被猜作耳机。端口名称只是识别提示，改名或未能确认型号时回退原图标。内置和虚拟输出不显示为外设，支持机型的内置扬声器播放与后台系统 Play 仍保留。

使用公开 API：Apple 明确说明 [activate 的成功、失败及取消语义](https://developer.apple.com/documentation/avfaudio/avaudiosession/activate(options:completionhandler:))；[路由变化说明](https://developer.apple.com/documentation/avfaudio/responding-to-audio-route-changes)要求断开时结合 previousRoute；[端口描述](https://developer.apple.com/documentation/avfaudio/avaudiosessionportdescription)不提供可靠的 AirPods/HomePod 型号字段。没有依赖私有路由 API、定时重试或自动连接配对设备。

验证通过：

- Xcode 27.1 的 Debug 通用 iOS Simulator 与 Release 通用真机架构完整构建均成功，包含 Watch，使用 `CODE_SIGNING_ALLOWED=NO`。仅有未使用 AppIntents 的元数据提取提示，不代表签名安装或真实蓝牙连接验收。
- 新建隔离模拟器的静音播放器集成：watchOS 26.5 共 266 项、iOS 26.5 共 196 项通过，包括 MP3 / FLAC 元数据与封面、既有后台资源释放及新路由时序。覆盖回调先到/后到、路由先到/后到、返回 active、保持原歌曲与位置、取消后重连不播、手动选输出不播、旧回调隔离、后台及内置输出、媒体重置、上一首/下一首，以及快速连接再断开。
- 输出展示模型 44 项通过，覆盖无路由、内置输出、明确耳机端口、默认设备名、中英文混合名称、HomePod / mini、未知蓝牙/AirPlay、车载及混合路由。既有播放队列 46,760 项、Watch 画布与时钟避让 1,224 项通过。
- 中英本地化 383 个 key、529 处源码文案及实际手机/内嵌 Watch 资源检查通过；四种语言环境各 42 项断言通过。新增“已连接 / 未连接”无障碍值，保留设备原始名称。

40mm / 49mm 界面截图使用生产展示模型的四种输入，检查灰色未连接、蓝色耳机、蓝色 HomePod 和蓝色未知设备原图标；截图夹具仅在 Debug 模拟器覆盖界面展示，不伪造系统连接或激活音频。截图位于 `Artifacts/Previews/AudioOutput`。未安装、启动或操作真机，未播放用户音频；实际耳机/HomePod 的系统选择器和无线连接仍需用户在真机确认。

### AirPods 专用输出图标（2026-10-31）

可识别的 AirPods、AirPods Pro、AirPods Max 分别改为 `airpods`、`airpodspro`、`airpodsmax`，继续使用已连接蓝色。其他耳机和未知端点沿用各自的原有映射。型号仅从 AirPods 品牌后紧邻的名称识别，避免把 `Max’s AirPods Pro` 误识别成 Max，或将 `Max’s AirPods` 误判型号；兼容中文所有者名称、大小写、代次后缀和连写名称。内置输出、无关单词和蓝牙音箱仍不因相似品牌文字变成 AirPods。

输出模型测试扩展为 74 项并通过。Apple SF Symbols 及本机 watchOS runtime 的官方可用性元数据确认这三个符号兼容最低 watchOS 10；Debug / Release 完整构建均通过。使用生产模型夹具检查 40mm 实际播放页中的三种图标，截图为 [AirPods](Artifacts/Previews/AudioOutput/40mm/airpods.png)、[AirPods Pro](Artifacts/Previews/AudioOutput/40mm/airpods-pro.png)、[AirPods Max](Artifacts/Previews/AudioOutput/40mm/airpods-max.png)。这些是界面展示验证，不表示进行了真实蓝牙连接。

## 音频按钮不弹界面的回归排查（2026-10-31）

用户反馈输出按钮和播放均不能拉起连接界面，设置内先连接后可以播放；进一步确认按钮外观正常，没有持续转圈。只读设备信息显示当前连接的真机为 Apple Watch Series 9、watchOS 27.2。本轮没有安装、启动或控制真机。

确定的实现问题及修正：

- 原输出按钮只有 `requestAudioOutput → activateSession`，没有独立的界面呈现。Apple 的 [activate 语义](https://developer.apple.com/documentation/avfaudio/avaudiosession/activate(options:completionhandler:))允许自动选路后直接完成，不保证每次展示选择器。这条路径与用户“按钮正常但没有界面”的描述吻合，尚无真机回调日志证明本次系统具体返回值。
- 上轮新增的成功后等待“过滤后的路由快照非空”也存在确定的锁死路径：原生已授权但快照为空或仅有被过滤的 virtual 时，`isPreparing` 不结束，输出按钮被禁用，播放点击被忽略。已删除此条件，以原生成功作为播放授权，保留请求 ID、原生失败/取消、必要的前台返回、进度恢复、断连及后台资源管理逻辑。该路径不是根据用户描述认定的唯一原因。
- 输出按钮改为独立 sheet，直接展示公开的 `WatchKit.NowPlayingView()`；准备或选择输出期间仍可进入该系统控制页，不依赖第二次激活来产生界面。系统页显示期间释放本 App 表冠焦点，关闭后刷新路由；无障碍名称改为“系统音频控制”。不使用自定义旋转画布或叠层覆盖系统控件。

能力与验收边界：watchOS SDK 没有公开的 `AVRoutePickerView` 或 `WKInterfaceNowPlaying` 接口类；可用的是 [WatchKit 的 SwiftUI 系统 Now Playing View](https://developer.apple.com/documentation/watchkit/adding-a-now-playing-view)。它自动选取当前/最近音源，不提供强制打开内部耳机列表或指定来源的 API。[Apple 输出选择指南](https://support.apple.com/en-za/guide/watch/apd0110baf0e/watchos)提供控制中心 AirPlay 路径，无需进入设置。

验证结果：

- Debug 通用 iOS Simulator、Release 通用真机架构完整构建通过，含 Watch，禁用签名；仅有既有 AppIntents 元数据提取提示。实际本轮 384 条中英资源校验及四种语言环境各 42 项断言通过。
- watchOS 26.5 的本轮最新静音播放器探针 282 项通过，新增原生成功后始终空快照且没有后续路由通知、再次手动请求输出、解码失败后按钮恢复等用例；保留既有能耗、位置、取消、MP3/FLAC 元数据及封面回归。iOS 最低目标与 Watch 最低目标类型检查通过；本轮 iOS runtime 因首次启动迁移阻塞取消，未计为通过。
- CoreSimulator 首次启动及 spawn 调度一度长时间阻塞，后恢复；没有重启或终止全局模拟器服务及用户原有模拟器。watchOS 27.0 的隔离 Series 9 模拟器最终呈现真实系统控制页，显示本机夹具歌曲、封面及播放控制，见 [原生系统页](Artifacts/Previews/AudioOutputRecovery/watchOS27/system-controls.png)。这通过 Debug 自动呈现入口验证渲染，没有模拟用户点击。
- CUA 对 Simulator 的名称、bundle ID 和完整路径均返回 `Invalid app`，未能执行真实按钮点击与内部菜单操作；当前截图未显示独立耳机列表，因此不把“系统页成功显示”当成“耳机选择已恢复”。watchOS 27.2 真机的点选、配对/连接及返回续播链路仍未验收。

## 恢复设备选择与静默取消（2026-10-31）

用户澄清需要选择耳机、HomePod 等输出设备，上一轮引入的系统播放控制页不符合要求。本轮移除 `WatchKit.NowPlayingView` sheet，音频输出按钮恢复到 `requestAudioOutput → AVAudioSession.activate` 的原生长音频输出选择流程，无障碍名称恢复为“选择音频输出”。保留输出图标、连接颜色和原生激活成功后的接续播放；不重新加入等待非空展示路由快照的条件。

取消与失败拆分处理：明确的用户取消，以及 Watch 原生选择开始无真实输出、期间未观察到输出、最终仍无输出且激活未成功的结果，均作为“未选择设备”结束，清理待播状态并恢复播放按钮，不写入音乐提示。后者是基于本次流程状态的产品策略，不假定某个 OSStatus 就是系统取消码，也不依赖中英文错误描述。配置步骤抛错、文件解码失败和已有/曾有输出的原生激活错误仍保留提示。

已有暂停歌曲保留原歌曲、队列和位置；第一次选歌后取消，则仅解码载入所选歌曲的暂停态，不准备音频硬件或开始播放，使播放按钮可再次使用。取消后单独连接设备不会恢复旧请求。手动选择输出的取消/失败会释放闲置会话，避免残留激活状态影响下次选择；正在播放或存在其它有效请求时不会被提前释放。

设备选择由 watchOS 管理。[Apple 的 activate 文档](https://developer.apple.com/documentation/avfaudio/avaudiosession/activate(options:completionhandler:))说明，在没有自动选中合适输出时长音频激活会展示路由选择器，用户取消或没有可用路由时可以失败；不保证每次激活都会显示设备列表。本轮不以系统播放控制页或渲染夹具代替设备选择的验收。真机仍由用户手动安装和操作。

本轮验证：

- watchOS 26.5 静音播放器集成 541 项、iOS 26.5 集成 365 项断言通过。新增覆盖播放/恢复/手动选择的空结果、明确取消和不同 OSStatus、首次选歌取消后重新播放、原歌曲 6 秒位置保留、后续连接不误播、已有或曾有输出时仍报告失败、配置抛错及坏文件仍报告、手动取消不停止现有播放或清除新请求错误。
- 路由通知在 `.main` 观察回调中同步处理，防止旧断连通知延迟到新请求之后才取消或标记其输出观察状态；对应先处理旧通知、再发起新选择的回归通过。Release 构建覆盖 Watch `arm64_32`，错误码通过精确整数转换避免架构差异。
- Debug 通用 iOS Simulator 与 Release 通用真机架构完整构建通过，包含 Watch，禁用签名。输出展示 74 项、本地化 383 个 key / 530 处源码文案及手机/内嵌 Watch 资源校验通过，四种语言环境各 42 项通过。删除了已不用的“系统音频控制”文案；`git diff --check` 通过。
- 集成探针在既有已启动模拟器内使用独立文件夹、备份恢复播放偏好和静音解码器执行，不安装或操作 App UI、不启动真实音频输出。本轮没有操作真机；实际设备列表、无线连接和返回续播仍需真机验收。

## 输出按钮按压后无响应与音频会话线程修正（2026-11-01）

用户先切到创建 UI 分支时的 `main`（`395be48`）对照，点击最右侧音频输出按钮出现 `SessionCore.mm:631` 主线程卡顿风险日志，并确认按钮有按压反馈但没有后续界面。本轮按要求回到 `feature/watch-audio-output-ui` 的 `f5f5e2e` 继续修复，保留此前接续播放、输出图标与静默取消。

两处源码问题：`MusicPlayer` 整体属于 MainActor，每次点击同步重复 `setCategory`，前台已激活的会话上也如此；手动选择输出会阻止闲置资源清理，完成后可能保留空闲 active 会话，下次再点仍然只是对它重复激活。日志本身不能证明具体阻塞时长，也不能单独证明设备列表未出现的原因。

同步配置、停用与原生激活改由同一后台串行执行器调度，结果回 MainActor 更新状态；配置相同跳过重复设置，媒体服务重置后使配置缓存失效。空闲且真实输出为空时，先保存位置并停止已准备的播放器 I/O，再执行会话停用和新的 long-form 激活。真实播放不执行该重置。保留系统按需呈现设备列表的原生流程，不添加系统播放控制页或私有接口。

执行器等待原生异步激活完成并由 MainActor 消费结果后才推进后续操作；停用按激活请求标识检查归属，播放器再以代际及清理标识核对完成结果。媒体服务重置会使旧任务失效，迟到成功仅在没有新激活请求时补清理，不重复回调或停用新播放。配置与空闲重置失败走独立失败通道，不能被“没有选择设备”的策略静默吞掉。

系统日志的 subsystem 为 `WatchMusic`，category 为 `AudioSession`，记录 `manual output requested`、空闲重置/配置耗时、`native activation started` 和 `activation callback` 的激活结果、错误 domain/code、输出数量。用于区分调用未完成、真正失败和系统自动选路；不把成功回调当作设备列表已显示。

Apple 的 [setActive 约束](https://developer.apple.com/documentation/avfaudio/avaudiosession/setactive(_:options:))要求停用前停止音频 I/O；[activate 文档](https://developer.apple.com/documentation/avfaudio/avaudiosession/activate(options:completionhandler:))允许系统自动选择已有合适输出。新的空闲重置会重新发起路由决策，不保证清除系统选路或强制展示列表。

本轮验证：

- Host 执行器探针 `Tests/run-audio-session-executor-probe.sh` 共 133 项断言通过。覆盖被刻意阻塞的配置不占用主线程、同步原生操作全部 off-main、异步激活与 MainActor 回调确认顺序、相同/变更/实际配置检查、失效后重新配置、空闲重置后再次激活、过期清理跳过、配置/停用失败与重试、重复和迟到原生回调。
- watchOS 26.5 播放器 589 项、iOS 26.5 播放器 413 项断言通过。新增测试通过执行器注入运行真正的播放器新路径，不绕过到旧激活 hook；检查手动无输出选择每次先停用再激活、相同配置只应用一次、空路由配置错误仍提示、取消保留新歌曲或原进度、再次播放，以及旧异步停用阻塞时主线程仍可接收新播放且最终不会误停。沿用静音解码器及独立文件夹，恢复偏好，不激活真实音频输出。
- Debug 通用 iOS Simulator、Release 通用真机架构完整构建通过，包含 Watch `arm64_32`，禁用签名。最终无 Swift 源码警告，仅有既有未使用 AppIntents 元数据提示；播放器独立编译保留工具链 sysroot 兼容性提示。实际手机/内嵌 Watch 383 个本地化 key / 530 处源码文案及资源检查、`git diff --check` 通过。
- 未安装、启动或操作真机，没有把单元测试中的原生操作适配器当作实际蓝牙连接。用户手动安装后，应检查无耳机时点击输出按钮、选择设备后续播、未选返回不提示、前台暂停后再次选择，以及原有后台播放和暂停退出后的资源释放。若仍无界面，查看上述 `AudioSession` 日志中的 setup 阶段与原生 callback，区分系统自动选路和实际调用失败。

## Watch 播放页封面模糊背景实验（2026-11-01）

从当前 `main` 新建并切换到 `experiment/blurred-artwork-background`。按用户选择仅修改 Apple Watch 播放页。原有 `Config/PhoneInfo.plist`、共享 Watch Scheme 及未跟踪网页解压目录保留。

`WatchPlaybackBackground` 使用播放器已有的最多 512px 封面缩略图，按封面数据变化缓存 UIImage；不额外读取音频或原始大图，不增加计时器、持续动画或轮询。图片在画布外扩展后做 12pt 模糊（初版为 24pt），裁到完整逻辑画布，叠加从上到下 0.68 / 0.72 / 0.82 的黑色渐变。增强对比度时进一步减弱图片，无封面、解码失败、降低透明度和降低亮度时使用原纯色底层。背景不参与点击及辅助功能遍历。

为 `watchPage` 增加背景 View 重载，原调用默认使用应用背景。播放页移除两层内容区纯色填充，将封面背景放在 GeometryReader 内部的完整尺寸画布下，返回按钮与系统时钟附近也连续铺满；首轮截图曾出现的内容区矩形接缝已修复。背景始终有不透明底色，继续遮住后方常驻的原生表冠音量控件。现有前景排版、系统时钟避让、旋转、播放控制与音量浮层逻辑保持原实现。

验证结果：

- Xcode 27.1 的 Debug 通用 iOS Simulator、Release 通用 iOS 真机架构完整构建均成功，包含 Watch，使用 `CODE_SIGNING_ALLOWED=NO`。最终无 Swift 源码警告，仅有既有未使用 AppIntents 的元数据提取提示；不代表签名安装或真机验收。
- `Tests/run-watch-surface-tests.sh` 共 1,224 项布局、完整画布及系统时钟避让断言通过；`Tests/run-artwork-tests.sh` 共 40 项通过；`Tests/run-watch-volume-feedback-probe.sh` 在本轮隔离模拟器上共 22 项音量观察、延迟隐藏及生命周期断言通过，不产生音频或物理表冠输入。`git diff --check` 通过。
- 新建隔离的 watchOS 26.5 模拟器检查 40mm 的四个显示方向、49mm 的普通封面、纯白封面和无封面状态。预览入口仅载入暂停状态，不播放声音。白色与无封面 FLAC 变体仅替换或删除测试夹具的 PICTURE 元数据，音频帧保持原样。纯白封面检查后加深遮罩，避免小号歌手文字被背景冲淡；最终参数已重新构建并补拍截图。
- 原生音量控件的可选诊断入口记录了创建、进入播放页请求焦点、打开弹层释放焦点、关闭后重新请求，以及返回音乐库后的拆除和释放；[生命周期记录](Artifacts/Previews/ArtworkBackground/40mm/crown-lifecycle.jsonl)与[返回音乐库截图](Artifacts/Previews/ArtworkBackground/40mm/library-after-dismiss.png)保留。此检查没有旋转物理表冠，也不证明真实音量已经改变。完成后已清理本轮新建的两台隔离模拟器。

截图保存在 `Artifacts/Previews/ArtworkBackground`：[40mm 播放页](Artifacts/Previews/ArtworkBackground/40mm/player.png)、[40mm 横屏](Artifacts/Previews/ArtworkBackground/40mm/landscape-right.png)、[49mm 播放页](Artifacts/Previews/ArtworkBackground/49mm/player.png)、[纯白封面](Artifacts/Previews/ArtworkBackground/49mm/white.png)、[无封面](Artifacts/Previews/ArtworkBackground/49mm/none.png)。降低透明度与熄屏亮度环境采用代码路径审查，未模拟为真机系统行为；模糊渲染在真实手表上的耗电与流畅度需后续体验确认。本轮不安装或操作真机。

### 降低模糊力度（2026-11-01）

根据用户反馈，将模糊半径从 24pt 降到 12pt；相应的画布外扩量从宽高各增加 96pt 降为 48pt，减少裁切并保留更多封面轮廓。遮罩继续使用原参数，保证文字可读。Debug 通用 iOS Simulator 完整构建（包含 Watch，禁用签名）及 `git diff --check` 通过；49mm 实际播放页已目视检查，背景铺满屏幕且封面轮廓更明显。新截图为 [12pt 模糊](Artifacts/Previews/ArtworkBackground/49mm/player-blur12.png)，上方其他截图保留初版 24pt 效果以便比较。预览只载入暂停歌曲，未操作真机。

## Watch 五秒沉浸播放与双指互点排查（2026-11-01）

按用户要求先将封面模糊背景提交为 `b41ea8e`（`feat: add blurred artwork background to watch player`），再在同一实验分支实现沉浸播放。页面可交互且歌曲未准备中时，连续五秒没有触屏操作后进入沉浸模式；同一个封面与歌曲标题在 0.55 秒内移动、放大，标题移到封面下方，播放控件与返回按钮渐隐，不新增提示文字。开启降低动态效果时直接切换，不执行过渡动画。

普通模式的触屏操作重新开始完整五秒等待。沉浸模式使用高优先级触屏手势调用同一个退出处理，设计为第一次点击只恢复播放控件，不穿透触发切歌或返回；退出后重新等待完整五秒。普通模式的高优先级手势使用 `.subviews` 掩码保留子按钮操作，同时由并行手势记录触屏交互。沉浸时切换掩码，优先接管屏幕点击。

等待使用基于系统运行时间的单次截止任务，没有页面刷新计时器或轮询。每次触屏、取消或重新安排等待都更新代际标识；任务完成前核对当前请求，迟到任务不能覆盖刚刚退出、离页或已取消的状态。离开页面、进入非 active 状态、打开弹层或系统输出选择，以及降低亮度时退出沉浸并取消等待；恢复可用后重新计满五秒。歌曲准备期间不新进入沉浸，已经处于沉浸模式时短暂准备下一首则保留当前展示；准备期间点击退出后，待准备完成再重新等待。封面和标题使用旋转后的页面坐标及实际系统时钟位置避让，四个显示方向共享同一布局逻辑。

双指互点仍由系统 `.handGestureShortcut(.primaryAction)` 实现。[Apple 官方说明](https://developer.apple.com/documentation/watchos-apps/enabling-double-tap)要求主操作控件在屏幕上，且每个场景只能指定一个主操作。因此普通模式绑定可见的“下一首”，沉浸模式转移到可见的封面按钮；渐隐的播放按钮不再作为沉浸模式的快捷目标。源码排查还发现，触屏下一首在准备播放期间可用，而此前手势额外被 `!player.isPreparing` 禁用；播放器的 `next()` 已支持取消准备并切歌，本轮去除这个额外门槛，保留页面前台、已选歌曲和没有弹层或输出选择等条件。这是确定存在的交互条件差异，并未证明就是用户所报故障的根因；也没有证据说明表冠焦点导致双指互点失效。

验证与限制：

- `Tests/run-watch-immersive-tests.sh` 共 1,342 项断言通过，覆盖五秒边界、重复触屏、取消与迟到任务、重新进入页面、准备期间的状态，以及多尺寸四方向下封面、标题和系统时钟的避让。既有 `Tests/run-watch-surface-tests.sh` 共 1,224 项断言通过。
- 本地化检查覆盖 383 个 key、532 处源码文案并通过，实际手机与内嵌 Watch 两个产品的资源检查也通过；没有增加沉浸提示文案。最终 Debug 通用 iOS Simulator 与 Release 通用 iOS 真机架构完整构建通过，包含 Watch，禁用签名；无 Swift 源码警告，仅有既有未使用 AppIntents 的元数据提取提示。
- CUA DeviceHub 可以读取并选择本轮新建的隔离模拟器，但坐标点击返回 `noWindowsAvailable`，因此没有完成真实触屏输入验证。Debug 模拟器参数 `-preview-immersion-cycle` 在自动进入后调用相同的退出处理，用于记录进入、退出和重新计时的渲染过程；它不合成触屏、双指互点、表冠或音频事件。
- Apple 文档分别描述了主操作快捷手势及高优先级触屏手势，没有保证二者组合时如何区分物理输入。截图、模型断言和上述预览入口不能证明真实点击不会穿透，也不能证明双指互点已经恢复；这两项仍需支持该手势的真机验收。本轮不安装或操作真机。

预览记录使用 `Artifacts/Previews/ImmersivePlayback` 目录。49mm 对照路径为 [普通模式](Artifacts/Previews/ImmersivePlayback/49mm/normal.png)、[沉浸模式](Artifacts/Previews/ImmersivePlayback/49mm/immersive.png)、[退出后](Artifacts/Previews/ImmersivePlayback/49mm/returned.png)、[动画录屏](Artifacts/Previews/ImmersivePlayback/49mm/animation.mp4)、[循环动画预览](Artifacts/Previews/ImmersivePlayback/49mm/animation.gif)和[生命周期记录](Artifacts/Previews/ImmersivePlayback/49mm/lifecycle.jsonl)；40mm 保留四个显示方向的沉浸画面，均已目视复核。封面与标题未被裁切，放大和归位连续，控制区能完整恢复。系统时钟由 watchOS 自行呈现，部分退出截图短暂未显示；应用未添加第二个时钟或改写系统时钟策略。

逐帧检查曾发现原 `MusicArtwork` 在几何变化时重新创建 UIImage，缩放出现交叉淡化的重影；播放页改用 `WatchPlaybackArtwork`，仅在封面数据变化时解码并复用图片实例。最终重新录制的进入、退出中间帧已确认重影消失，静态终态截图也全部重拍。录制中原生表冠控件保持同一实例，退出沉浸后的下一次进入距离退出约 5.16 秒（包含模拟器调度延迟），期间没有循环刷新任务。启动加载画面未作为正常播放页截图，正常状态从同一实际录屏中提取。完成后清理本轮两台隔离模拟器，保留代码与预览产物。

### 横屏沉浸内容整体垂直居中（2026-11-01）

横屏不再沿用 2pt 顶部位置。封面、8pt 间距和歌名组成一个整体，在上下至少 12pt 的区域内垂直居中；安全列继续按真实系统时钟位置避让。`WatchArtworkCaptionLayout` 先按安全列宽测量歌名的自然高度，再计算封面尺寸与整体位置，避免单行标题预留两行高度造成视觉偏上。方向取自页面实际方向，不用内容区宽高比猜测；竖屏继续使用原来的封面位置与 34pt 标题区域。

`Tests/run-watch-immersive-tests.sh` 共 1,865 项断言通过，覆盖六种尺寸、四个方向、17 / 20 / 34 / 46pt 标题高度、受列宽限制的封面、横屏上下等距与竖屏原布局。Debug 通用 iOS Simulator、Release 通用 iOS 真机架构完整构建通过，包含 Watch，禁用签名；无 Swift 源码警告，只有既有 AppIntents 元数据提取提示。`git diff --check` 通过。

本轮使用隔离的 watchOS 26.5 40mm / 49mm 模拟器检查左右横屏、竖屏以及进入和退出的动画中间帧。封面和歌名完整，横屏上下留白均衡，竖屏画面与原布局一致，过渡无重影。截图与录屏位于 `Artifacts/Previews/ImmersivePlayback/LandscapeCentered`，其中带 `-logical` 的图片仅旋转原始截图供横向阅读，系统时钟仍按实际系统方向呈现：[49mm 横屏](Artifacts/Previews/ImmersivePlayback/LandscapeCentered/49mm/landscape-right-logical.png)、[40mm 横屏](Artifacts/Previews/ImmersivePlayback/LandscapeCentered/40mm/landscape-right-logical.png)、[动画](Artifacts/Previews/ImmersivePlayback/LandscapeCentered/49mm/animation.gif)。预览保持暂停，不播放音频；动画退出沿用 Debug 预览入口，不代表真实触屏或双指互点输入验收。完成后清理本轮两台隔离模拟器。


## 手表系统后台下载（2026-11-09）

分支：`fix/watch-background-downloads`，版本 `1.0.6 (8)`。实现与范围见 [局域网传输说明](LANTransferExperiment.md)，[机器可读结果](Artifacts/Verification/watch-background-downloads-1.0.6-8.json)。

- 新下载改为固定标识的后台 URLSession，接受清单后整批预提交，手表 `inactive/background` 不再取消任务；重建进程先重新关联系统任务。校验与原子保存保持串行，后台执行机会过期时保留完整暂存文件。
- 移除手表防息屏 activity、旧后台任务启动即取消和逐首网络等待保存的逻辑。手机实时消息失联不关闭已确认的 HTTP 源，重连单飞对账；首批仅查询库存和发送 offer。版本未变时复用当前进程预检 SHA，手机重启后重新验证。
- 26 个 watchOS 26.5 模拟器 HTTP/生命周期集成场景通过，包括实际切到系统设置后保存、SIGKILL 后重新关联系统任务、原进程不存在时完成下载再恢复（HTTP 仅请求一次）、手动暂停跨进程、取消与原子保存竞态、HTTP/长度/摘要/端点校验。注入 `inactive` 的两例只验证应用策略，不视为硬件熄屏证据。
- 状态 133、协议 89、回执 36、列表 42、源版本 23 项断言通过；手机前台队列 138、发送去重 100、控制 22、批量 35、HTTP 51、流式内存 10 项断言通过。1.5 GiB 逻辑流式批次的峰值 footprint 增量约 344 KB，不整体载入音频。
- 已签名模拟器 Debug、真机目标 Debug、双端 Release 归档和深度签名校验通过；归档内两端版本均为 `1.0.6 (8)`，389 个双语键及两端资源检查通过。
- Mac 到已连接 Apple Watch 的开发隧道超时；用户选择先完成 TestFlight 上传，真机安装与硬件熄屏测试延期。模拟器与构建通过不代表 TestFlight 真机熄屏已验收。
- 手机仍须前台提供可达文件源，源最长一小时；系统可推迟后台调度。每批最多 100 首，新批次仍要求手表活跃可达。
- TestFlight：`1.0.6 (8)` 上传与处理成功，现有内部群组 `music` 显示“正在测试”，中文测试说明已保存；[发布凭证](Artifacts/Verification/testflight-1.0.6-8.jpg)。未提交 App Store 正式审核。


## 熄屏问题真机反馈与诊断构建（2026-11-09）

用户反馈 TestFlight `1.0.6 (8)` 仍存在问题：iPhone 始终前台，同一首歌传到中途在手表熄屏后停止显示进展，点亮后从原处继续。旧版手机进度完全依赖手表回传，缺少源端独立测量；因此尚不能认定是系统下载被暂停、手机源 TCP 停止，还是进度交付延迟。模拟器切设置和进程恢复测试不能替代硬件睡眠、无线电和 TestFlight 验收。

`1.0.7 (9)` 为诊断与容错构建，改动与发布验证如下：

- 手机单独显示“手机已发出”和“手表已确认”。源端统计为授权 HTTP 请求的 Range 起点加成功交给网络栈的音频字节；不代表手表收到，更不代表已保存，不推进手表确认百分比或成功回执。旧源、取消及清除后的迟到回调不会恢复进度。
- 请求头超时仍为 20 秒，流中空闲超时改为 300 秒，两者均不越过最长一小时的源有效期。已认证 HTTP 请求产生源进度也可确认清单已被消费，避免即时消息 ACK 迟到时误关源。未改变 Wi-Fi 监听策略、权限、后台会话或下载调度策略。
- offer/库存成功回复携带手表自身版本，手机设置页与手表“存储与连接”页可核对实际安装版本；旧回复缺字段显示未确认，不推断旧版本已经支持后台下载。
- Release 系统日志补充源请求/字节/关闭原因、唤醒时 native task 快照和完成时 URLSessionTaskMetrics；不记录令牌、URL、IP、歌曲名或本地路径。没有监控轮询保活。
- 真实 HTTP 测试 65、手机队列 158、独立进度观察 9、队列估计 20、流式内存 10 项通过；签名诊断 Debug 通过一例实际模拟器后台校验保存 smoke，日志字段与脱敏检查通过。这些不构成真机修复证明。
- 双端签名 Release 归档、深度签名校验及归档内 396 个双语键、543 处文案和两端资源检查通过；两端实际归档版本均为 `1.0.7 (9)`。TestFlight 上传及处理成功，现有内部群组 `music` 显示“正在测试”，中文诊断步骤已保存；[测试说明凭证](Artifacts/Verification/testflight-1.0.7-9-notes.jpg)、[机器可读结果](Artifacts/Verification/watch-background-diagnostics-1.0.7-9.json)。

### TestFlight 真机用户验收（2026-11-09）

在要求双端更新并核对 `1.0.7 (9)`、iPhone 保持前台、同一首歌传输时让手表自然熄屏约 1–2 分钟的测试问题下，用户回复：“熄屏后能继续，最终传输完成”。本次用户报告的真机熄屏传输验收通过，结果较 `1.0.6 (8)` 的失败反馈改善。

尚未获得本次两端字节计数或设备系统日志；设备版本来自该测试问题下的用户反馈，没有新增独立设备查询。因此不能将改善归因于空闲超时、握手保留或某个特定系统行为，也不将单次通过扩大为所有网络条件、长时间熄屏或跨批次场景的保证。本次仅更新验收记录，没有改动程序或重新发布。


## 手表多任务传输页与低亮度概况（2026-11-09）

分支 `fix/watch-background-downloads`，版本 `1.0.8 (10)`。用户授权优化多任务传输显示及低亮低刷新显示，床头钟模式暂不处理。

- 原界面仅选一首 runnable 文件；改为从同一批次状态构建完整不可变快照，保持清单顺序及稳定文件 ID。逐项展示等待、接收、保存、暂停、已保存、失败和取消状态。总进度按实际接收字节加权；“已保存”只统计 stored，不把失败/取消或 100% 接收误认为保存成功。
- 普通页支持滚动，40mm 正常及横屏同时显示两项，49mm 正常显示三项；横屏和时钟位于底部时，将取消按钮放到摘要右侧以保留任务区域。按钮沿用现有整批未完成任务取消路径。
- 仅系统 `isLuminanceReduced` 切换黑底、低填充的批次概况：总百分比、已保存数、剩余数及总接收字节。正常列表保持挂载，低亮时关闭其触摸与辅助功能访问；没有新增 TimelineView、轮询、保活或运行会话。显示的是最新已知真实快照，刷新时机仍受系统调度。
- 批次快照模型 31、后台状态 133、既有全画布/时钟避让 1,224 项断言通过。40mm 隔离模拟器真实 HTTP 后台回归 7/7 通过，覆盖两首整批后台保存、后台校验、校验期间取消、daemon 重关联、进程缺席时完成后恢复（仅一次 HTTP、摘要和保存 inode 稳定）、手动暂停跨进程恢复与取消。未修改网络调度、持久格式、终态或接收节流。
- 签名 Debug 模拟器构建、最终签名 Release 归档、深度签名与归档资源检查通过；两端归档均为 `1.0.8 (10)`，406 个双语键、556 处源码文案及两个产品 bundle 检查通过。没有新增 Swift 源码警告；Xcode 仍提示已签名二进制不 strip，以及未使用 AppIntents 的元数据提取提示。
- [布局预览](Artifacts/Previews/TransferBatch-1.0.8)覆盖 40mm / 49mm、竖横屏与倒置、长中英文标题、列表末尾的已保存/失败、单任务、全部暂停与全部保存中。AOD 图片由 Debug 的 `isLuminanceReduced` 环境覆盖生成，只证明对应布局和颜色；列表末尾由 Debug 初始滚动锚点显示，不声称完成真实触屏/表冠输入验收。硬件 AOD 切换及固定刷新频率未在本轮独立真机验收。
- TestFlight 上传成功，Xcode 明确返回 `Upload succeeded` / `EXPORT SUCCEEDED`，Apple 已接收并开始处理；[上传凭证](Artifacts/Verification/testflight-1.0.8-10-upload.txt)、[机器可读记录](Artifacts/Verification/watch-transfer-ui-1.0.8-10.json)。App Store Connect 网页登录过期，用户回复“暂时不方便，先完成上传”；因此本轮测试组状态未网页核验、中文测试说明未保存，不标记内部群组已经“正在测试”。未提交 App Store 正式审核。


## 播放页返回交互加固（2026-11-09）

用户在 `1.0.8 (10)` 反馈返回箭头可见、点击不返回，但其他控件可用，随后报告已无法退出播放页。当前优先按 App 局部命中/导航问题处理，未将其认定为整表死机，也未确定单一根因。

`1.0.9 (11)` 的修复候选仅调整两处交互结构：空标题播放页的导航 header 改用完整宽度、至少包含 `backFrame.maxY` 的布局容器，用 padding 放置按钮；原 44×44pt 范围改为矩形命中，圆形视觉保持。沉浸模式的高优先级点击手势移入正文，导航 header 在其作用域外；外层保留并行触摸观察及空白区恢复控件。`closePlayback` 仍为清理沉浸状态后调用原 `dismiss()`，不新增音频、网络或磁盘操作。

- 1,902 项沉浸状态/截止任务/生命周期与布局断言、1,224 项既有画布/时钟/导航几何断言通过，签名 Debug 构建通过。两次只读审查确认 Back 与正文高优先级手势分离、隐藏控件继续禁 hit/AX；同次点击可能两次重置截止任务，但 generation 会撤销旧请求，不重复切歌或导航。
- 最终签名 Release 归档、深度签名及两端资源检查通过；手机与手表均为 `1.0.9 (11)`，406 个双语键、556 处源码文案及两个产品 bundle 检查通过。
- 真实点按复现未完成：当前 CUA 无可操作的 Simulator 入口，DeviceHub 访问超时；修复前使用 `1.0.8` Debug 产品运行的隔离模拟器自动导航 probe 未取得 native Crown focus，未走到自动 dismiss，不能将此当作返回按钮或修复已通过的证据。也不能用纯几何或直接调用处理函数代替点击命中、沉浸首击不穿透和随后 Back 退出的真机验收。隔离设备已清理，没有修改真实手表数据。
- 已向用户提供 Apple 官方的数码表冠退出及 App 强制退出步骤；尚待确认硬件按钮是否正常。未建议清空音乐、卸载或解除配对。
- TestFlight 上传成功，Xcode 明确返回 `Upload succeeded` / `EXPORT SUCCEEDED`，Apple 已接收并开始处理；[上传凭证](Artifacts/Verification/testflight-1.0.9-11-upload.txt)、[机器可读记录](Artifacts/Verification/watch-playback-back-1.0.9-11.json)。遵照此前用户“暂时不方便，先完成上传”的选择，不等待网页登录恢复；测试组可下载状态和中文测试说明尚未网页核验/保存。

## 播放页显式返回与真机验证（2026-11-10）

用户反馈 `1.0.9 (11)` 播放页返回仍然失效，并要求直接连接自己的手表测试。已连接实际 Apple Watch Series 9、watchOS 27.2，确认旧安装版本为 `1.0.9 (11)`。Xcode 旧运行控制台可见导航转场未完成、导航栏模型重建、AttributeGraph cycle、同帧多次更新 ImmersionTaskID 等提示。这些日志支持继续检查导航和重复状态更新，不能单独确定 watchOS 内部根因。

本轮 `1.0.10 (12)`：

- 音乐库“继续聆听”和歌曲列表打开播放页时，均显式传入关闭各自 `showingPlayer` 绑定的操作；播放页不再依赖环境 `dismiss()` 推断返回目标。
- 移除播放正文动态高优先级手势和整页并行手势。普通点按只在正文监听一次；沉浸时由覆盖完整页的独立透明层消费首击并恢复控件，返回按钮完全在正文监听之外。“下一首”不再重复重置沉浸计时。
- 返回期间阻止重复关闭、重新安排沉浸任务及响应表冠/双指主操作。Debug 构建可显式传入 `-diagnose-playback-navigation`，仅向本机调试控制台输出页面出现、返回请求、页面消失等事件，不包含歌曲名或设备标识；Release 不输出这些事件。

验证结果：

- 手表沉浸状态/截止任务/布局 1,902 项、完整画布/时钟/导航几何 1,224 项、方向规则 145 项通过。针对实际点按另做以下真机验证，未将几何断言替代触屏测试。
- 双端签名 Debug 与 Release 真机目标构建通过；两个 target、两种配置均为 `1.0.10 (12)`。Release 深度签名及本地化产物检查通过：406 个双语键、556 处文案、两个产品 bundle。
- 已将 Debug 修复构建直接覆盖安装到同一手表应用，并通过原生设备工具确认实际版本为 `1.0.10 (12)`。没有卸载应用或清空音乐。
- 用户在真实手表上点按，调试控制台连续记录 7 组 `appeared → back-requested → disappeared`。Device Hub 实时画面最终显示已返回音乐库，包含“继续聆听”和“全部歌曲 · 151”。用户明确回复“可以正常返回”，本次返回故障验收通过。
- Device Hub 可查看真实屏幕，远程坐标点击通道返回 `noWindowsAvailable`；上述点按由用户在手表上完成，代理观察真机画面及进程日志。未把自动调用退出函数当成实际点按，也未宣称本轮已独立验证物理双指互点或所有充电方向。

机器可读结果与仅含导航事件的证据见 [验证记录](Artifacts/Verification/watch-playback-navigation-1.0.10-12.json)。本轮完成修复、构建和真机安装验证。

随后按用户“推送即可，不需要在 Connect 中确认”的要求完成签名 Release 归档与 TestFlight 上传。归档内手机与手表均为 `1.0.10 (12)`，深度签名与归档双语资源检查通过。Xcode 返回 `Upload succeeded` / `EXPORT SUCCEEDED`，Apple 已接收并开始处理；[上传凭证](Artifacts/Verification/testflight-1.0.10-12-upload.txt)。本次未打开 App Store Connect 网页核对测试组可下载状态或编辑测试说明。

## 手表内系统媒体控制（2026-11-16）

用户要求先把当前修复分支合并到 `main` 并推送 GitHub，再新建开发分支实现手机媒体控制，完成后上传 TestFlight。明确不自动弹出；用户接受跨 App 页面使用系统手势行为，并保留现有本地播放页的双指下一首。

- 先提交已有 `1.0.10 (12)` 的返回修复及验证记录，得到 `2b5dc95`；`main` 快进到该提交并与旧修复分支一起推送。随后在 `feature/iphone-media-control` 开发新功能。初次推送用了无写权限账号，改为本仓库单独使用已存在、认证为 `blueautume` 的 SSH 密钥后成功；未修改其他仓库配置。
- 手表音乐库新增“手机媒体控制”，用户点按后以根级原生 sheet 展示 Apple `NowPlayingView`。系统页在旋转画布之外，保留原生关闭按钮，不添加自定义导航、音量层或手势按钮。播放来源由系统选择，可为手机或手表的当前／最近媒体；支持范围与可用控制依赖系统及来源，不保证所有发声内容可控。
- 原自定义播放器改名为 `WatchLocalNowPlayingView`，避免遮蔽系统同名类型；本地播放页的普通模式和沉浸模式下一首手势代码未变。跨 App 手势不在应用内重新绑定，帮助说明系统“设置 → 手势 → 互点两下 → 播放 → 跳过”的选项及设备／媒体限制。
- Watch Info.plist 增加 `PUICAutoLaunchAudioOptOut = true`。Release 没有自动呈现系统页的逻辑；仅 Debug 模拟器可用显式预览参数打开它。中英文说明、离线协议与支持页面及对应部署包同步更新，没有增加第三方媒体信息收集。

验证与发布：

- 双端 Debug 模拟器构建与签名 Release 归档通过。手机、手表归档版本均为 `1.0.11 (13)`；深度签名、本地化产物、离线文档与部署包一致性、自动启动退出键和 Release 不含系统页预览参数检查通过。
- 播放队列 46,760 项、沉浸状态／布局 1,902 项、画布／导航 1,224 项、方向规则 145 项断言通过。410 个双语键、561 处源码文案检查通过；四种语言／回退运行各 42 项断言通过。
- 在隔离的 40mm、watchOS 26.5 模拟器，通过 Device Hub 真实坐标点按音乐库入口，观察到系统播放页；点左上角原生 X 后返回音乐库。正常启动保持在音乐库。另检查 49mm 系统页及 40mm 中英文入口，英文标题可换行、无省略截断。[页面截图](Artifacts/Previews/PhoneMediaControl)
- 本轮未在真实配对 iPhone 上独立验证跨 App 播放命令或物理双指互点；模拟器的无媒体页面、页面进出和既有本地逻辑断言不能替代这些真机验收。
- TestFlight 上传成功，Xcode 明确返回 `Upload succeeded` / `EXPORT SUCCEEDED`，Apple 已接收并开始处理。[上传凭证](Artifacts/Verification/testflight-1.0.11-13-upload.txt)、[机器可读记录](Artifacts/Verification/watch-phone-media-1.0.11-13.json)。未打开 App Store Connect 网页核对测试组可下载状态或编辑测试说明，未提交 App Store 正式审核。签名归档保存在忽略跟踪的 `Artifacts/Builds/WatchMusic-1.0.11-13.xcarchive`。

## 手表表冠与触屏分页（2026-12-14）

在 watchOS 27.2 模拟器中使用 XCUITest 的 `XCUIDevice.shared.rotateDigitalCrown(delta:velocity:)` 输入表冠事件。先选好一首暂停的歌曲，让首页列表能滚动。

- 在 46 mm 模拟器上从首页左滑到播放页，以 1.2 圈/秒转动 0.85 圈。构建 17 会切回首页。构建 18 保持在播放页，原生音量控件的读数由 0% 变为 9%。沉浸模式下另测 0.72 圈，读数由 0% 变为 5%，保持沉浸。
- 用手指滑回首页，不触碰列表，正反向转动表冠。40 mm 和 46 mm 模拟器都能上下滚动。进入“全部歌曲”，连续左滑两次回到原列表后，转动表冠使“播放全部”从距屏幕顶部 62 pt 移到 −25 pt，反向转动后回到 62 pt。
- 横竖屏各连续向两个方向滑动四次，逐次检查当前页按钮可以点按。使用 `Tests/run-watch-crown-mount-probe.py` 的 `--dialog` 和 `--cycle` 验证删除确认期间释放表冠焦点、关闭后恢复、离开播放页后释放。

这些测试覆盖模拟器的系统音量控件和列表滚动。具体音量增量随系统和输出状态变化，物理手表的音量与实际出声仍需真机验证。

## 手表横滑流畅度（2026-12-15）

在 watchOS 27.2 的 46 mm 模拟器上，给首页准备同一首已暂停的歌曲。用 XCUITest 依次执行慢速左右滑、短滑松手回弹、中速左滑、快速左右滑、中速右滑和系统左右滑。通过模拟器录屏的时间戳和画面横向位移，比较切页收尾阶段（滑过屏宽的 60% 至 99%）相邻两次画面移动的最大间隔。

| 左滑进入播放页 | 构建 18 | 构建 19 |
| --- | ---: | ---: |
| 慢速，185 pt/s | 363 ms | 28 ms |
| 中速，390 pt/s | 102 ms | 23 ms |

上述数值来自同一组手势各一次录屏，受模拟器负载和录屏采样影响。慢速左滑收尾的最大单次位移由约 100 px 降至 30 px，中速由约 146 px 降至 21 px。物理手表的帧间隔尚未测量。

- 40 mm 模拟器横竖屏向两个方向各连续滑动四次，循环切页后仍可点按。46 mm 模拟器点击“继续聆听”进入播放页，连续三组快速右滑和左滑后返回首页。切回歌曲列表时，表冠仍能滚动原列表。
- 46 mm 模拟器在普通和沉浸播放页转动表冠，系统音量控件读数分别由 0% 变为 8% 和 5%。用 `Tests/run-watch-crown-mount-probe.py` 检查删除弹窗、返回列表和音量提示，整个弹窗与返回流程只创建了一次原生音量控件。

## 手表首页左侧白弧（2026-12-15）

构建 20 将系统音量控件放在播放页不透明背景的中央，并裁剪到 64 × 64 pt。用相同的暂停歌曲对比 46 mm 模拟器的首页截图，构建 19 和 20 相差 322 个像素，全部位于左边缘的白弧处。初次进入首页、从普通播放页和沉浸页返回时，左边缘都与构建 18 的干净背景一致。

在 40 mm 模拟器上向右拖动约 38% 屏宽并停住，检查播放页右侧与首页左侧交界处，未见音量环。46 mm 模拟器上，表冠在首页上下滚动列表，在普通和沉浸播放页都能调节系统音量。
