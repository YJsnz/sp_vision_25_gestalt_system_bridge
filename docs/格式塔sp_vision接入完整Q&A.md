# 格式塔 `sp_vision` 接入完整 Q&A

本文总结 `sp_vision_25_gestalt_system_bridge` 在 Windows 上部署、编译、连接格式塔、运行步兵高地前哨站测试以及制作一键脚本过程中遇到的主要问题。

本文只讨论：

```text
sp_vision + 格式塔连接桥
```

不讨论 Awakening。

---

# 一、项目范围和版本

## Q1：这个教程部署的是哪个项目？

起点是：

```text
https://github.com/ChangeClock/sp_vision_25_gestalt_system_bridge
```

目标是让该项目能够连接格式塔游戏，读取游戏图像和相机数据，并在游戏中调试自瞄。

## Q2：这个项目和 Awakening 有关系吗？

没有。最终教程只需要 `sp_vision`、格式塔桥和对应配置。

开发过程中曾经把 Awakening 后端加入 `gestalt.cpp` 和 `CMakeLists.txt`，导致源码不能直接复制到原仓库。后来已经删除：

- `awakening_full_pipeline.hpp` 引用；
- Awakening 后端选择；
- Awakening 初始化和推理分支；
- CMake 中的 Awakening 对象库。

现在净化后的 `gestalt.cpp` 使用原生 `sp_vision` 自瞄链。

## Q3：为什么不能直接使用原 GitHub 仓库完成步兵高地测试？

原仓库虽然能生成射手和控制云台，但 `gestalt.cpp` 中的移动模式和目标点是固定的：

```text
AIMoveMode = 5
目标点约为 (-4.50, 3.00)m
```

原仓库没有完整实现：

```text
蓝方步兵 → 15 号高地 → 红方旋转前哨站
```

因此教程增加了可配置移动逻辑和 `gestalt_infantry_outpost.yaml`。

## Q4：原仓库中不是已经出现过 15 号高地吗？

原仓库的 `tools/outpost_benchmark.py` 中确实有：

```text
AIMoveMode = 60
AIMoveTargetMarkerId = 15
```

但该脚本控制的是蓝方哨兵，不是由 `gestalt.exe` 控制的蓝方步兵高地流程。

## Q5：从原仓库部署时，需要额外复制哪些文件？

至少需要配套使用：

```text
src\gestalt.cpp
configs\gestalt_infantry_outpost.yaml
```

不能只复制 YAML，因为原版 `gestalt.cpp` 不会读取新增的移动参数。

## Q6：修改 YAML 后需要重新编译吗？

只修改已有 YAML 参数值通常不需要重新编译。

但是，如果修改了 `src\gestalt.cpp`、`CMakeLists.txt` 或其他 C++ 文件，就必须重新编译 `gestalt.exe`。

---

# 二、路径和目录

## Q7：教程中的 `XXX\Gestalt_System.exe` 是什么意思？

`XXX` 是游戏安装目录的占位符，不是一个真实文件夹。

例如游戏实际安装在：

```text
D:\SteamLibrary\steamapps\common\GestaltSystem\Gestalt_System.exe
```

就要把：

```powershell
$gameExe = 'XXX\Gestalt_System.exe'
```

改成：

```powershell
$gameExe = 'D:\SteamLibrary\steamapps\common\GestaltSystem\Gestalt_System.exe'
```

## Q8：为什么执行 `Set-Location $repo` 提示路径不存在？

因为 `$repo` 仍然保存着教程示例路径，例如：

```text
D:\GestaltVision\sp_vision_25_gestalt_system_bridge
```

而项目实际可能在其他目录。

先执行：

```powershell
$repo
Test-Path -LiteralPath $repo
```

返回 `False` 就需要修改 `$repo`。

## Q9：已经位于项目目录，还需要执行 `Set-Location $repo` 吗？

不需要。如果 PowerShell 提示符已经是：

```text
PS ...\sp_vision_25_gestalt_system_bridge>
```

可以直接运行相对路径命令。

## Q10：为什么教程使用 `build\Release\gestalt.exe`，本地却是 `build-nmake\gestalt.exe`？

这是两种不同的 CMake 构建方式：

```text
Visual Studio 多配置构建：build\Release\gestalt.exe
NMake 单配置构建：build-nmake\gestalt.exe
```

运行前使用下面的命令确认真实位置：

```powershell
Get-ChildItem -Recurse -Filter gestalt.exe
```

教程面向空白电脑重新部署，统一使用 Visual Studio 生成器，因此写作：

```text
build\Release\gestalt.exe
```

## Q11：出现“无法将 `gestalt.exe` 识别为命令”怎么办？

先确认文件是否存在：

```powershell
Test-Path .\build\Release\gestalt.exe
```

如果返回 `False`，可能是：

- 还没有编译；
- 编译失败；
- 使用了 `build-nmake`；
- 当前 PowerShell 不在项目目录；
- 教程路径和本机路径混用了。

## Q12：如何避免教程路径和开发电脑路径混在一起？

教程统一使用：

```text
项目：D:\GestaltVision\sp_vision_25_gestalt_system_bridge
游戏：XXX\Gestalt_System.exe
vcpkg：D:\GestaltVision\vcpkg
```

本地调试命令不要直接复制进教程。写教程时应先把个人目录替换为统一路径或占位符。

---

# 三、环境和编译

## Q13：需要安装哪些基本工具？

建议安装：

- Visual Studio 2022，并勾选“使用 C++ 的桌面开发”；
- Git；
- Python 3.12；
- CMake；
- vcpkg；
- OpenVINO Python 包；
- OpenCV、Eigen3、fmt、spdlog、yaml-cpp、nlohmann-json；
- easywsclient。

## Q14：为什么 PowerShell 提示找不到 `cmake`？

说明 CMake 没有加入系统 `PATH`。

如果虚拟环境中已经安装 CMake，可以使用：

```powershell
.\.venv\Scripts\cmake.exe --version
```

也可以重新打开 Visual Studio Developer PowerShell 后执行系统 CMake。

## Q15：为什么编译时出现找不到 `cmath`、`iostream` 等标准头文件？

通常是因为没有进入 Visual Studio 开发环境，MSVC 的 `INCLUDE`、`LIB` 等变量没有初始化。

使用：

```text
Developer PowerShell for VS 2022
```

或先执行 Visual Studio 的 `VsDevCmd.bat`，再编译。

## Q16：为什么 CMake 配置成功，编译仍然失败？

CMake 配置成功只说明生成了构建文件，不代表源码和依赖能够成功编译。

必须继续执行：

```powershell
cmake --build build --config Release --target gestalt
```

并看到：

```text
[100%] Built target gestalt
```

## Q17：为什么净化了 `gestalt.cpp`，CMake 仍然去编译 Awakening？

因为 `CMakeLists.txt` 中仍然存在：

```cmake
add_library(awakening_full ...)
$<TARGET_OBJECTS:awakening_full>
```

只删除 C++ 引用不够，还要删除 CMake 中的强制构建依赖。

## Q18：为什么程序编译成功，运行时提示缺少 DLL？

Windows 在运行时找不到 vcpkg 或 OpenVINO 的动态库。

启动前加入：

```powershell
$env:PATH = "D:\GestaltVision\vcpkg\installed\x64-windows\bin;$repo\.venv\Lib\site-packages\openvino\libs;$env:PATH"
```

该修改只对当前 PowerShell 进程有效。

## Q19：为什么找不到 easywsclient？

原项目需要 easywsclient 源码。确认存在：

```text
third_party\easywsclient\easywsclient.hpp
third_party\easywsclient\easywsclient.cpp
```

同时检查 CMake 的 include 和 source 路径是否指向该目录。

## Q20：vcpkg 使用 manifest 模式还是 classic 模式？

教程中如果直接执行：

```powershell
vcpkg install opencv4:x64-windows ...
```

并从 `installed\x64-windows` 读取 DLL，就是 classic 路径用法。

不要一部分命令按 manifest 模式写，另一部分又假设依赖位于全局 classic 目录。

---

# 四、游戏启动

## Q21：游戏必须使用哪些启动参数？

```text
-externalvisioncontrol
-automationcontrol
-visionbridge
-wsbind=127.0.0.1
-AutoStart
-MapId=4
-SkipMatchStart
-windowed
-ResX=1280
-ResY=720
```

缺少桥接参数时，视觉程序可能找不到 WebSocket 或共享帧。

## Q22：这些参数分别有什么作用？

| 参数 | 作用 |
|---|---|
| `-externalvisioncontrol` | 允许外部视觉控制 |
| `-automationcontrol` | 开启自动化接口 |
| `-visionbridge` | 启用视觉桥 |
| `-wsbind=127.0.0.1` | WebSocket 只监听本机 |
| `-AutoStart` | 自动加载测试场景 |
| `-MapId=4` | 使用地图 4 |
| `-SkipMatchStart` | 保持准备阶段测试 |
| `-windowed` | 窗口模式 |
| `-ResX/-ResY` | 设置 1280×720 分辨率 |

## Q23：为什么不能直接从 Steam 正常启动游戏？

正常启动通常没有附加格式塔桥参数，因此可能没有：

- 外部视觉控制；
- 自动化控制；
- WebSocket 监听；
- 本地共享帧输出。

应使用 PowerShell 或一键脚本启动。

## Q24：为什么启动器进程名和实际游戏进程名不同？

启动文件是：

```text
Gestalt_System.exe
```

实际运行的游戏进程通常是：

```text
RobotBridgeDemo-Win64-Shipping.exe
```

端口探测和共享内存绑定应使用实际游戏进程。

## Q25：为什么建议每次测试前关闭旧游戏？

旧游戏可能：

- 没有使用正确启动参数；
- 占用旧的动态端口；
- 保留旧机器人和属性表；
- 让端口探测绑定到错误实例；
- 使共享帧来自另一份游戏进程。

一键脚本会先关闭旧进程，再重新启动。

## Q26：为什么步兵高地测试必须使用 `MapId=4`？

因为标记点 `15` 和目标坐标 `[13, -306]` 是按照地图 4 定义的。换地图后标记点、导航网格和坐标可能完全不同。

---

# 五、WebSocket 端口探测

## Q27：为什么 WebSocket 端口不能写死？

游戏每次启动可能选择不同的监听端口。上一次是 `27857`，下一次可能完全不同。

游戏重启后必须重新探测。

## Q28：端口探测脚本做什么？

它会：

1. 找到 `RobotBridgeDemo-Win64-Shipping` 的 PID；
2. 通过 `netstat -ano -p tcp` 找到该 PID 的监听端口；
3. 逐个尝试连接 `ws://127.0.0.1:<端口>/`；
4. 将可连接的端口保存到 `$wsPort`。

## Q29：看到下面输出说明什么？

```text
Game PID: 13568
WebSocket port: 27857
```

说明游戏进程已经找到，并且本次 WebSocket 端口探测成功。

## Q30：为什么 `$wsPort` 是 `0`？

常见原因：

- 游戏没有使用桥接参数启动；
- 游戏还没有完成初始化；
- 进程名不匹配；
- 正在探测旧游戏 PID；
- `ws_port_probe.py` 运行失败；
- Python 虚拟环境缺少 `websockets`；
- `netstat` 正则表达式写错。

## Q31：为什么 `ws_port_probe.py` 报缺少 `websockets`？

在项目虚拟环境中安装：

```powershell
.\.venv\Scripts\python.exe -m pip install websockets==16.1
```

不要误装到另一个 Python 环境。

## Q32：PowerShell 正则表达式为什么匹配不到 `netstat`？

在 PowerShell 单引号字符串中，正则反斜杠不需要写成双反斜杠。

正确写法：

```powershell
'^\s*TCP\s+127\.0\.0\.1:(\d+)\s+\S+\s+LISTENING\s+(\d+)\s*$'
```

如果把它写成用于其他语言字符串的重复转义形式，可能导致 `$ports` 为空。

## Q33：端口探测成功后，可以关闭当前 PowerShell 吗？

不建议。`$wsPort` 和临时修改的 `$env:PATH` 都保存在当前 PowerShell 会话中。

关闭窗口后需要重新设置，或者使用一键脚本。

## Q34：同一个游戏进程为什么会监听多个端口？

游戏可能同时运行其他本地服务。仅通过 PID 找到端口还不够，所以需要 `ws_port_probe.py` 逐个验证 WebSocket 连接。

---

# 六、图像和共享内存

## Q35：格式塔桥为什么有 WebSocket 和共享内存两条通道？

两者职责不同：

```text
共享内存：高频图像和同帧相机数据
WebSocket：属性、相机设置、控制权和控制命令
```

不应该通过 WebSocket 传输大幅图像，也不应该只靠共享内存完成控制。

## Q36：为什么不直接使用屏幕截图？

屏幕截图容易受到：

- 窗口遮挡；
- 缩放；
- 标题栏和边框；
- 显示器刷新延迟；
- 图像与相机姿态不同步。

共享内存能提供游戏实际渲染帧和该帧对应的相机元数据。

## Q37：出现 `local frame stream unavailable` 怎么办？

检查：

- 游戏是否为支持视觉桥的正确版本；
- 是否使用 `-visionbridge` 启动；
- 是否执行了 `r.VisionBridge.Enable 1`；
- WebSocket 端口是否属于当前游戏 PID；
- 是否误连到旧游戏实例；
- 游戏和读取器的共享内存协议版本是否一致。

## Q38：出现 `mapping unavailable` 是什么意思？

读取器根据 WebSocket 端口找到游戏 PID 后，无法打开该 PID 对应的共享内存。

通常表示共享帧尚未启用、游戏版本不匹配或 PID 选错。

## Q39：出现 `invalid mapping header` 是什么意思？

共享内存的 magic、版本、槽数量、头大小或 writer PID 不符合读取器预期。

这通常不是视觉算法问题，而是游戏侧发布器与视觉侧读取器版本不匹配。

## Q40：出现 `frame writer pid mismatch` 怎么办？

说明收到的共享帧不属于当前 WebSocket 绑定的游戏进程，常见于多开游戏或旧映射残留。

安全做法是立即停火、重新查找游戏 PID、重新打开共享内存并重新申请控制权。

## Q41：为什么相机姿态必须来自当前共享帧？

因为云台在运动。图像和姿态相差几十毫秒，就可能造成：

- PnP 位置抖动；
- 虚假的目标角速度；
- 跟踪器频繁重置；
- 预测点漂移；
- 云台一直追不上目标。

不要用稍后从 WebSocket 到达的姿态替代共享帧中的同帧四元数。

## Q42：为什么共享帧有 `frame_id` 和 `commit_sequence`？

用于确保读取的是完整的新帧，而不是写入一半的数据。读取像素后需要再次检查提交序号，防止游戏写入线程在复制过程中覆盖该槽。

---

# 七、控制权和安全

## Q43：`ExtAimClaim 0 1` 是什么？

它申请玩家 `0` 的外部瞄准控制权，并保存游戏原来的控制模式，以便退出时恢复。

## Q44：为什么需要独立的控制权续约线程？

控制权是约 5 秒的租约。模型推理、窗口绘制或保存图片可能阻塞主循环，所以应该每约 1 秒在独立线程续约：

```text
ExtAimClaim 0 1
```

## Q45：`RBTakeOver 0` 是什么？

它把当前视角切换到玩家 `0` 对应的机器人，使共享帧和控制目标保持一致。

## Q46：`RBExtAim` 的参数是什么？

```text
RBExtAim <玩家ID> <yaw角度> <pitch角度> <是否开火>
```

例如：

```text
UEExec RBExtAim 0 -83.3 10.0 0
```

其中 yaw、pitch 使用角度制，不是弧度。

## Q47：为什么云台方向完全相反？

通常是坐标系或符号错误：

- UE 世界是左手系，Y 轴向右；
- OpenCV 相机是右手系，X 右、Y 下、Z 前；
- 原项目可能输出相对角或弧度；
- `RBExtAim` 需要游戏定义的绝对角度。

应在桥接层完成坐标、单位和符号转换，不要为了适配游戏去修改检测器。

## Q48：丢失目标后可以直接停止发送命令吗？

不可以。应该立即发送保持当前角度且 `fire=0` 的命令。

游戏侧虽然有约 0.75 秒的开火看门狗，但不能把它当作正常停火机制。

## Q49：程序退出时应该按什么顺序释放？

推荐顺序：

```text
停止续约线程
    ↓
发送 RBExtAim，明确 fire=0
    ↓
ExtAimClaim 0 0
    ↓
RBTakeOver release
```

## Q50：为什么不能在释放后继续运行续约线程？

续约线程可能在释放命令之后再次发送 `ExtAimClaim 0 1`，导致刚释放的控制权被重新申请。

必须先停止并等待续约线程退出，再释放控制权。

## Q51：WebSocket 重连后为什么不能直接继续发送命令？

重连代表新的连接会话。旧控制权、旧属性缓存和旧机器人身份都不能继续信任。

必须检查 `connection_generation`，重新完成：

```text
身份确认 → Claim → TakeOver → 共享帧验证 → 相机验证
```

## Q52：为什么要验证玩家 ID、属性表和实体类型？

机器人死亡、重生后可能分配新的属性表。旧属性表可能仍保留一份冻结快照。

不能只按颜色和类别找到“一个看起来相同的机器人”，应确认它属于正确的玩家 ID，并且是当前存活实例。

---

# 八、步兵高地前哨站测试

## Q53：当前适配后的步兵能自动走到高地吗？

可以，前提是：

- 使用适配后的 `gestalt.cpp`；
- 使用 `gestalt_infantry_outpost.yaml`；
- 重新编译了 `gestalt.exe`；
- 游戏使用 `MapId=4`；
- 启动参数包含 `--setup=1`。

## Q54：步兵高地配置的关键参数是什么？

```yaml
bench_shooter_entity: "66000008"
bench_shooter_class: 1003
bench_shooter_team: 1
bench_shooter_move_mode: 60
bench_shooter_marker: 15
bench_shooter_goal_cm: [13, -306]
bench_shooter_goal_radius_cm: 60
```

## Q55：如何确认步兵正在前往正确位置？

终端应出现：

```text
shooter drive mode=60 marker=15
goal=(0.13,-3.06)m error=...m
```

## Q56：如何确认步兵已经到达？

成功时会出现：

```text
drive arrived=true
```

到达后程序会把移动模式设为 `2`，让底盘保持位置，然后接管云台。

## Q57：出现 `did not reach requested marker` 怎么办？

表示步兵在 120 秒内没有进入目标点允许半径。

检查：

- 是否为地图 4；
- `mode=60` 和 `marker=15` 是否真的进入日志；
- 是否运行了旧版 `gestalt.exe`；
- 游戏侧导航是否可用；
- 目标点是否位于当前地图导航网格上。

## Q58：日志为什么写 `sentry did not reach`，明明使用的是步兵？

这是原代码沿用的变量和日志命名，不代表实际生成了哨兵。

实际类型由：

```yaml
bench_shooter_entity: "66000008"
bench_shooter_class: 1003
```

决定。

## Q59：为什么步兵去了 `(-4.50, 3.00)m`？

说明运行的仍然是原版或旧版 `gestalt.exe`，没有包含 YAML 可配置移动逻辑。

重新编译并确认实际运行的是新生成的 `build\Release\gestalt.exe`。

## Q60：`bench_allowance: 550` 是什么意思？

表示步兵测试提供 550 发 17 mm 弹丸预算，不是要求必须全部打完。

## Q61：`auto_fire: true` 是否等于无条件开火？

不是。它只表示允许自动开火。最终还应满足：

- 检测有效；
- 跟踪稳定；
- 瞄准误差在阈值内；
- Claim 有效；
- `--fire=1`；
- WebSocket 和共享帧身份有效。

## Q62：步兵和哨兵配置可以混用吗？

不建议。两者的：

- 实体编号；
- 类别编号；
- 弹药预算；
- 位置；
- 相机；
- 射击场景

可能不同。运行前必须确认使用的 YAML 与测试单位一致。

---

# 九、相机、模型和自瞄效果

## Q63：为什么教程要求 1280×720 和水平 FOV 25°？

因为当前相机矩阵按照这组条件配置：

```text
分辨率：1280×720
水平 FOV：25°
```

修改其中任意一项，都可能需要重新计算相机内参。

## Q64：为什么检测框正确，瞄准点却偏了？

优先检查：

- FOV 和相机矩阵不一致；
- 分辨率改变；
- 图像被裁剪或缩放；
- 相机姿态与图像不同帧；
- `R_camera2gimbal` 错误；
- yaw、pitch 符号错误；
- PnP 使用了不匹配的装甲板尺寸。

这通常不是 YOLO 检测问题。

## Q65：为什么云台方向正确，但总是打不中？

可能原因：

- 距离估计偏差；
- 弹速单位错误；
- 弹道补偿错误；
- 相机到云台外参错误；
- 预测延迟参数不正确；
- 前哨站旋转相位估计错误；
- 图像和姿态不同步。

先禁火查看重投影点，再调整参数。

## Q66：为什么不能随便修改 FOV？

FOV 会直接改变焦距。游戏画面 FOV 改了，但 YAML 的 `camera_matrix` 没改，PnP 计算出的距离和角度就会错误。

## Q67：为什么相机主点不能简单使用裁剪后图像中心？

如果画面只裁掉了底部状态条，光学主点仍对应未裁剪画面的中心。错误地把主点移动到裁剪图中心，会产生系统性俯仰误差。

## Q68：为什么使用 CPU 推理？

配置中的：

```yaml
device: CPU
```

便于在没有独立 GPU 推理环境的空白电脑上复现。后续可以改成其他 OpenVINO 设备，但应重新验证性能和时序。

## Q69：为什么游戏帧率被限制到 30 FPS？

高游戏帧率可能抢占 CPU，使 OpenVINO 推理变慢，进而让跟踪器出现过大的帧间隔。

当前测试使用：

```text
t.MaxFPS 30
```

优先保证视觉循环稳定，而不是追求更高的渲染帧率。

## Q70：为什么关闭运动模糊并改用 FXAA？

运动模糊会在云台转动时把灯条拖成模糊区域，降低检测稳定性。导航调试线和某些抗锯齿方式也可能污染装甲板像素。

## Q71：模型文件找不到怎么办？

检查配置中的相对路径：

```yaml
yolo11_model_path: assets/yolo11.xml
classify_model: assets/tiny_resnet.onnx
```

必须从项目根目录启动程序，或者将路径改为正确的绝对路径。

## Q72：为什么重投影窗口没有目标？

依次检查：

- 共享帧是否正常；
- 游戏视角是否切到正确机器人；
- 敌方颜色是否正确；
- ROI 是否覆盖目标；
- 模型文件是否正确加载；
- 置信度阈值是否过高；
- 相机是否朝向目标；
- 目标是否存活。

---

# 十、运行参数和调试输出

## Q73：`--timeout=300` 是什么意思？

程序最多运行 300 秒，也就是 5 分钟。到达时间后程序会退出并释放控制权。

## Q74：`--dumpui=10` 是什么意思？

每隔 10 帧保存一张带标注的调试图片，通常写入：

```text
ui_dump
```

数值越小，保存越频繁，磁盘压力越大。

## Q75：为什么 `ui_dump` 很快占满磁盘？

因为长期运行并设置了较小的 `dumpui` 间隔。

日常调试可以使用：

```text
--dumpui=0
```

关闭保存，或增大间隔。

## Q76：`--setup=1` 做什么？

执行测试场景准备，包括生成射手、移动、等待到达、申请控制权、切换视角、启用共享帧和设置相机。

## Q77：`--fire=1` 做什么？

允许程序在所有安全条件满足时发送开火命令。初次接入其他视觉项目时建议先使用 `--fire=0`。

## Q78：`--keyboard=0` 做什么？

关闭视觉程序的键盘底盘控制，使用 YAML 中定义的自动移动场景。

## Q79：如何安全退出？

选中 `reprojection` 窗口并按：

```text
q
```

不要直接强制结束进程。正常退出会发送停火并释放控制权。

---

# 十一、一键启动脚本

## Q80：一键脚本会做什么？

它会自动：

1. 检查游戏、模型、配置和 Python；
2. 关闭旧游戏；
3. 使用桥接参数启动游戏；
4. 等待实际游戏进程；
5. 探测动态 WebSocket 端口；
6. 配置 DLL 路径；
7. 启动步兵高地自瞄。

## Q81：一键脚本使用前必须改什么？

至少修改：

```powershell
[string]$GameExe = 'XXX\Gestalt_System.exe'
```

如果 vcpkg 不在默认位置，还要修改：

```powershell
[string]$VcpkgRoot = 'D:\GestaltVision\vcpkg'
```

## Q82：为什么一键脚本提示 `Required path not found`？

脚本启动前会检查所有依赖。报错后查看它给出的具体路径，常见问题包括：

- `XXX` 没替换；
- 编译产物不在 `build\Release`；
- `.venv` 不存在；
- `ws_port_probe.py` 不存在；
- vcpkg 路径错误；
- OpenVINO 没安装到当前虚拟环境。

## Q83：为什么 PowerShell 不允许运行 `.ps1`？

可以在当前窗口临时执行：

```powershell
Set-ExecutionPolicy -Scope Process Bypass
```

BAT 启动文件也可以使用：

```bat
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "..."
```

这不会永久修改系统执行策略。

## Q84：为什么 BAT 文件最后要有 `pause`？

如果脚本报错并立即退出，窗口会一闪而过。`pause` 可以保留窗口，方便读取错误信息。

## Q85：一键脚本为什么会关闭当前游戏？

为了确保新游戏使用正确启动参数，并避免旧 PID、旧端口和旧共享内存干扰。

如果需要保留当前游戏状态，不要运行会强制重启的脚本。

## Q86：脚本启动后停在“Waiting for the WebSocket bridge”怎么办？

检查：

- 游戏是否真正进入窗口；
- 实际进程是否为 `RobotBridgeDemo-Win64-Shipping`；
- 启动参数中是否包含 `-visionbridge`；
- `wsbind` 是否为 `127.0.0.1`；
- 防火墙或安全软件是否阻止本地连接；
- `ws_port_probe.py` 是否可以单独运行。

---

# 十二、接入其他视觉项目

## Q87：其他视觉项目最少需要提供什么接口？

建议整理为：

```text
输入：image、timestamp、R_camera2world、FOV
输出：control、yaw_deg、pitch_deg、fire
```

## Q88：需要重写格式塔协议吗？

不需要。C++ 项目可以直接复用：

```text
io\gestalt\game_link.*
io\gestalt\shared_frame_capture.*
io\gestalt\win_capture.hpp
```

## Q89：为什么要单独建立 `GestaltAdapter`？

它可以把下面这些内容与算法核心隔离：

- WebSocket；
- 共享内存；
- 相机坐标转换；
- 角度和符号转换；
- Claim 续约；
- 重连；
- 停火和释放。

以后更换检测器或跟踪器时，不需要重新修改格式塔通信代码。

## Q90：Python 视觉项目怎么接？

建议保留一个薄的 C++ 共享帧桥，通过 Python 绑定或本机 IPC 把图像和元数据交给 Python。

不建议退回普通屏幕截图，否则会失去同帧相机姿态和准确时间戳。

## Q91：其他项目第一次对接可以直接开火吗？

不建议。验收顺序应当是：

```text
只连接
→ 只取图
→ 只检测
→ 控制云台但 fire=0
→ 检查方向和单位
→ 最后允许 fire=1
```

---

# 十三、按错误信息快速定位

| 错误或现象 | 优先检查 |
|---|---|
| `Set-Location` 找不到路径 | `$repo` 是否仍是教程示例值 |
| 找不到 `gestalt.exe` | 构建目录、Release 配置、当前工作目录 |
| 找不到 `cmake` | CMake PATH 或 `.venv\Scripts\cmake.exe` |
| 找不到 `cmath` | 是否进入 VS Developer PowerShell |
| 缺少 DLL | vcpkg 和 OpenVINO 是否加入 `PATH` |
| `$wsPort = 0` | 启动参数、PID、正则、Python websockets |
| `WS connect failed` | 端口是否属于当前游戏进程 |
| `mapping unavailable` | 是否启用 VisionBridge、游戏版本是否匹配 |
| `invalid mapping header` | 游戏和读取器共享内存协议版本 |
| `frame writer pid mismatch` | 是否多开游戏或连接到旧实例 |
| `AITargetMode expected 90` | Claim 是否成功、是否被游戏策略抢回 |
| `actuator not physically ready` | 机器人是否存活、能否操作、云台是否在线 |
| `turret telemetry absent` | 属性订阅是否完成、机器人 map 是否正确 |
| `did not reach requested marker` | 地图、模式 60、标记点 15、旧 exe |
| `turret did not settle` | yaw/pitch 单位、符号、控制权和云台状态 |
| 检测正常但打不准 | FOV、K、外参、时序、弹速和弹道 |
| 云台反向运动 | UE/OpenCV 坐标系和符号转换 |
| 运行一会儿失去控制 | Claim 没有独立续约或 WS 重连 |
| 丢失目标后仍短暂开火 | 未立即发送明确的 `fire=0` |
| 退出后游戏仍被接管 | 释放顺序错误或续约线程仍在运行 |

---

# 十四、最终检查清单

## 部署

- [ ] 游戏路径中的 `XXX` 已替换；
- [ ] `$repo` 指向真实项目目录；
- [ ] Visual Studio C++ 工具链可用；
- [ ] vcpkg 依赖安装完成；
- [ ] `.venv` 中已安装 OpenVINO、CMake 和 websockets；
- [ ] easywsclient 文件存在；
- [ ] `build\Release\gestalt.exe` 存在。

## 游戏连接

- [ ] 游戏使用完整桥接参数启动；
- [ ] 游戏进程名正确；
- [ ] WebSocket 端口探测成功；
- [ ] 共享帧可以打开；
- [ ] writer PID 与 WebSocket 游戏 PID 一致；
- [ ] 图像、FOV 和相机姿态有效。

## 步兵高地

- [ ] 使用 `gestalt_infantry_outpost.yaml`；
- [ ] 使用地图 4；
- [ ] 日志显示 `mode=60 marker=15`；
- [ ] 日志显示 `drive arrived=true`；
- [ ] 步兵到达后保持位置；
- [ ] 相机切换到正确机器人。

## 控制安全

- [ ] Claim 续约运行在独立线程；
- [ ] WS generation 改变后停止输出并重新初始化；
- [ ] 丢失目标时立即发送 `fire=0`；
- [ ] 初次测试先禁火；
- [ ] 退出时先停止续约；
- [ ] 退出时释放 Claim 和 TakeOver；
- [ ] 可以在 `reprojection` 窗口按 `q` 正常退出。

完成以上检查后，格式塔连接、步兵高地移动、视觉处理、云台控制和开火安全链路才算完整跑通。
