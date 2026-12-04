// 本文件由 tools/GenIOS.ps1 自动从安卓 HugView/MainActivity 生成，请勿手改。
import CoreGraphics
import Foundation

struct SceneSpec {
    let scene: Int
    let bg: String
    let caption: String
    let tA: CGFloat, bA: CGFloat, tB: CGFloat, bB: CGFloat
    let leanA: CGFloat, leanB: CGFloat
    var isSit: Bool { scene == 96 || scene == 98 || scene == 101 }
}

enum SceneTable {
    static let count = 104

    static let all: [SceneSpec] = [
        SceneSpec(scene: 1, bg: "bg_flower", caption: "（两只先互相闻了闻。）", tA: 0.60, bA: 0.94, tB: 0.60, bB: 0.94, leanA: 0, leanB: 0),
        SceneSpec(scene: 2, bg: "bg_store", caption: "（低头一起吃起来。）", tA: 0.60, bA: 0.94, tB: 0.60, bB: 0.94, leanA: 0, leanB: 0),
        SceneSpec(scene: 3, bg: "bg_playground", caption: "（绕着追了一圈。）", tA: 0.60, bA: 0.94, tB: 0.60, bB: 0.94, leanA: 0, leanB: 0),
        SceneSpec(scene: 4, bg: "bg_roof", caption: "（两只公狗摆开架势，开打。）", tA: 0.60, bA: 0.94, tB: 0.60, bB: 0.94, leanA: 0, leanB: 0),
        SceneSpec(scene: 5, bg: "bg_star", caption: "（他那只跟远处那只跑了。）", tA: 0.60, bA: 0.94, tB: 0.60, bB: 0.94, leanA: 0, leanB: 0),
        SceneSpec(scene: 6, bg: "bg_star", caption: "（你这只跟远处那只跑了。）", tA: 0.60, bA: 0.94, tB: 0.60, bB: 0.94, leanA: 0, leanB: 0),
        SceneSpec(scene: 7, bg: "bg_star", caption: "（远处还有一只，一直在看。）", tA: 0.60, bA: 0.94, tB: 0.60, bB: 0.94, leanA: 0, leanB: 0),
        SceneSpec(scene: 8, bg: "bg_snow", caption: "（你这只变成了站在风雪里的狗人。）", tA: 0.60, bA: 0.94, tB: 0.60, bB: 0.94, leanA: 0, leanB: 0),
        SceneSpec(scene: 9, bg: "bg_snow", caption: "（他那只变成了站在风雪里的狗人。）", tA: 0.60, bA: 0.94, tB: 0.60, bB: 0.94, leanA: 0, leanB: 0),
        SceneSpec(scene: 10, bg: "bg_cafe", caption: "（它打了个哈欠。你也想打。）", tA: 0.60, bA: 0.94, tB: 0.60, bB: 0.94, leanA: 0, leanB: 0),
        SceneSpec(scene: 11, bg: "bg_busstop", caption: "（它们同时看向你身后。）", tA: 0.60, bA: 0.94, tB: 0.60, bB: 0.94, leanA: 0, leanB: 0),
        SceneSpec(scene: 12, bg: "bg_rain", caption: "（它们把位置占了。）", tA: 0.60, bA: 0.94, tB: 0.60, bB: 0.94, leanA: 0, leanB: 0),
        SceneSpec(scene: 13, bg: "bg_bridge", caption: "（它先睡了。）", tA: 0.60, bA: 0.94, tB: 0.60, bB: 0.94, leanA: 0, leanB: 0),
        SceneSpec(scene: 14, bg: "bg_corridor", caption: "（它们学你们的样子，抱在了一起。）", tA: 0.60, bA: 0.94, tB: 0.60, bB: 0.94, leanA: 0, leanB: 0),
        SceneSpec(scene: 15, bg: "bg_library", caption: "（它叼回来半根火腿肠。）", tA: 0.60, bA: 0.94, tB: 0.60, bB: 0.94, leanA: 0, leanB: 0),
        SceneSpec(scene: 16, bg: "bg_beach", caption: "（零件掉了。它自己去追。）", tA: 0.60, bA: 0.94, tB: 0.60, bB: 0.94, leanA: 0, leanB: 0),
        SceneSpec(scene: 17, bg: "bg_cafe", caption: "（外面太冷了。先不抱，先吃火锅。）", tA: 0.60, bA: 0.94, tB: 0.60, bB: 0.94, leanA: 0, leanB: 0),
        SceneSpec(scene: 18, bg: "bg_library", caption: "（外面太晒了。先不抱，来杯冰的。）", tA: 0.60, bA: 0.94, tB: 0.60, bB: 0.94, leanA: 0, leanB: 0),
        SceneSpec(scene: 19, bg: "bg_snow", caption: "（这么好的雪，先堆个雪人。）", tA: 0.60, bA: 0.94, tB: 0.60, bB: 0.94, leanA: 0, leanB: 0),
        SceneSpec(scene: 20, bg: "bg_festival", caption: "（它摇了摇头，好像不太信。）", tA: 0.60, bA: 0.94, tB: 0.60, bB: 0.94, leanA: 0, leanB: 0),
        SceneSpec(scene: 21, bg: "bg_cafe", caption: "（它在追一颗光点。）", tA: 0.60, bA: 0.94, tB: 0.60, bB: 0.94, leanA: 0, leanB: 0),
        SceneSpec(scene: 22, bg: "bg_bridge", caption: "（它递了一张纸巾过来。）", tA: 0.60, bA: 0.94, tB: 0.60, bB: 0.94, leanA: 0, leanB: 0),
        SceneSpec(scene: 23, bg: "bg_roof", caption: "（它踩着你的宠物，叠成两层。）", tA: 0.60, bA: 0.94, tB: 0.60, bB: 0.94, leanA: 0, leanB: 0),
        SceneSpec(scene: 24, bg: "bg_sakura", caption: "（它把你的宠物抱走了。）", tA: 0.60, bA: 0.94, tB: 0.60, bB: 0.94, leanA: 0, leanB: 0),
        SceneSpec(scene: 25, bg: "bg_class", caption: "（教室：他在讲台，你坐在课桌上。）", tA: 0.50, bA: 0.92, tB: 0.58, bB: 0.94, leanA: 0, leanB: 0),
        SceneSpec(scene: 26, bg: "bg_corridor", caption: "（医院：护士给你打了个折。）", tA: 0.52, bA: 0.92, tB: 0.57, bB: 0.94, leanA: -2, leanB: 0),
        SceneSpec(scene: 27, bg: "bg_ferris", caption: "（摩天轮：转到最高处抱了一下。）", tA: 0.52, bA: 0.92, tB: 0.52, bB: 0.92, leanA: 0, leanB: 0),
        SceneSpec(scene: 28, bg: "bg_sakura", caption: "（公园：长椅上，坐了很久才抱。）", tA: 0.52, bA: 0.90, tB: 0.52, bB: 0.90, leanA: 0, leanB: 0),
        SceneSpec(scene: 29, bg: "bg_flower", caption: "（花园：花开得正盛。）", tA: 0.52, bA: 0.90, tB: 0.52, bB: 0.90, leanA: 0, leanB: 0),
        SceneSpec(scene: 30, bg: "bg_roof", caption: "（两只 PK，互相摇尾巴。）", tA: 0.44, bA: 0.66, tB: 0.44, bB: 0.66, leanA: 0, leanB: 0),
        SceneSpec(scene: 31, bg: "bg_festival", caption: "（两只一起举杯，干了再说。）", tA: 0.44, bA: 0.66, tB: 0.44, bB: 0.66, leanA: 0, leanB: 0),
        SceneSpec(scene: 32, bg: "bg_river", caption: "（河边：蹲着看鱼，鱼比人自在。）", tA: 0.40, bA: 0.80, tB: 0.42, bB: 0.82, leanA: 0, leanB: 0),
        SceneSpec(scene: 33, bg: "bg_busstop", caption: "（猜拳：石头剪刀布。）", tA: 0.50, bA: 0.92, tB: 0.52, bB: 0.92, leanA: 0, leanB: 0),
        SceneSpec(scene: 34, bg: "bg_playground", caption: "（跳飞机格：一人一格。）", tA: 0.50, bA: 0.90, tB: 0.50, bB: 0.90, leanA: 0, leanB: 0),
        SceneSpec(scene: 35, bg: "bg_class", caption: "（一二三，木头人。）", tA: 0.54, bA: 0.92, tB: 0.54, bB: 0.92, leanA: 0, leanB: 0),
        SceneSpec(scene: 36, bg: "bg_star", caption: "（一起看天空。）", tA: 0.50, bA: 0.88, tB: 0.50, bB: 0.88, leanA: -6, leanB: 6),
        SceneSpec(scene: 37, bg: "bg_sakura", caption: "（抱着宠物。）", tA: 0.56, bA: 0.93, tB: 0.56, bB: 0.93, leanA: 0, leanB: 0),
        SceneSpec(scene: 38, bg: "bg_flower", caption: "（宠物在两人之间跳。）", tA: 0.52, bA: 0.92, tB: 0.52, bB: 0.92, leanA: 0, leanB: 0),
        SceneSpec(scene: 39, bg: "bg_fireworks", caption: "（河边烟花。）", tA: 0.60, bA: 0.94, tB: 0.60, bB: 0.94, leanA: 0, leanB: 0),
        SceneSpec(scene: 40, bg: "bg_roof", caption: "（屋顶风大。）", tA: 0.60, bA: 0.94, tB: 0.60, bB: 0.94, leanA: 0, leanB: 0),
        SceneSpec(scene: 41, bg: "bg_snow", caption: "（雪落在肩上。）", tA: 0.60, bA: 0.94, tB: 0.60, bB: 0.94, leanA: 0, leanB: 0),
        SceneSpec(scene: 42, bg: "bg_beach", caption: "（海边：先挥了挥手，才走过去。）", tA: 0.50, bA: 0.92, tB: 0.50, bB: 0.92, leanA: -2, leanB: 2),
        SceneSpec(scene: 43, bg: "bg_busstop", caption: "（公交站：把东西递了过去。）", tA: 0.52, bA: 0.92, tB: 0.52, bB: 0.92, leanA: 0, leanB: 0),
        SceneSpec(scene: 44, bg: "bg_festival", caption: "（夏日祭：一起抬头看灯笼。）", tA: 0.52, bA: 0.90, tB: 0.52, bB: 0.90, leanA: -8, leanB: 8),
        SceneSpec(scene: 45, bg: "bg_rain", caption: "（雨夜：一把伞，两个人。）", tA: 0.50, bA: 0.92, tB: 0.50, bB: 0.92, leanA: 0, leanB: 0),
        SceneSpec(scene: 46, bg: "bg_shrine", caption: "（神社石阶：踩着落叶往上走。）", tA: 0.54, bA: 0.93, tB: 0.54, bB: 0.93, leanA: 0, leanB: 0),
        SceneSpec(scene: 47, bg: "bg_bridge", caption: "（天桥：靠着栏杆看车灯。）", tA: 0.54, bA: 0.93, tB: 0.54, bB: 0.93, leanA: -3, leanB: 3),
        SceneSpec(scene: 48, bg: "bg_cloudsea", caption: "（云海：风把衣角吹起来。）", tA: 0.50, bA: 0.90, tB: 0.50, bB: 0.90, leanA: -6, leanB: 6),
        SceneSpec(scene: 49, bg: "bg_store", caption: "（便利店门口：两杯热的。）", tA: 0.50, bA: 0.92, tB: 0.50, bB: 0.92, leanA: 0, leanB: 0),
        SceneSpec(scene: 50, bg: "bg_playground", caption: "（操场：谁先跑到那条线。）", tA: 0.48, bA: 0.90, tB: 0.48, bB: 0.90, leanA: 0, leanB: 0),
        SceneSpec(scene: 51, bg: "bg_corridor", caption: "（走廊：并肩走了一段。）", tA: 0.50, bA: 0.91, tB: 0.50, bB: 0.91, leanA: 0, leanB: 0),
        SceneSpec(scene: 52, bg: "bg_cafe", caption: "（咖啡馆：谁也没说话，就那么看着对方。）", tA: 0.52, bA: 0.92, tB: 0.52, bB: 0.92, leanA: -3, leanB: 3),
        SceneSpec(scene: 53, bg: "bg_sakura", caption: "（樱花下：手牵在一起了。）", tA: 0.50, bA: 0.92, tB: 0.50, bB: 0.92, leanA: 0, leanB: 0),
        SceneSpec(scene: 54, bg: "bg_beach", caption: "（海边：他把手伸过来，等你握住。）", tA: 0.52, bA: 0.92, tB: 0.52, bB: 0.92, leanA: -4, leanB: 4),
        SceneSpec(scene: 55, bg: "bg_festival", caption: "（夏日祭：小指上系着同一根红绳。）", tA: 0.50, bA: 0.92, tB: 0.50, bB: 0.92, leanA: 0, leanB: 0),
        SceneSpec(scene: 56, bg: "bg_star", caption: "（星空：一起仰头等流星。）", tA: 0.48, bA: 0.90, tB: 0.48, bB: 0.90, leanA: -8, leanB: 8),
        SceneSpec(scene: 57, bg: "bg_roof", caption: "（屋顶：背靠背站着，风从中间过。）", tA: 0.52, bA: 0.92, tB: 0.52, bB: 0.92, leanA: 0, leanB: 0),
        SceneSpec(scene: 58, bg: "bg_playground", caption: "（操场：抬手，击了个掌。）", tA: 0.50, bA: 0.92, tB: 0.50, bB: 0.92, leanA: -2, leanB: 2),
        SceneSpec(scene: 59, bg: "bg_corridor", caption: "（走廊：他抬手摸了摸你的头。）", tA: 0.52, bA: 0.93, tB: 0.50, bB: 0.92, leanA: 0, leanB: -4),
        SceneSpec(scene: 60, bg: "bg_ferris", caption: "（摩天轮：举着手机拍了一张。）", tA: 0.50, bA: 0.92, tB: 0.50, bB: 0.92, leanA: -2, leanB: 2),
        SceneSpec(scene: 61, bg: "bg_snow", caption: "（雪里：额头抵着额头。）", tA: 0.54, bA: 0.92, tB: 0.54, bB: 0.92, leanA: -7, leanB: 7),
        SceneSpec(scene: 62, bg: "bg_cafe", caption: "（咖啡馆：并排坐在长椅上。）", tA: 0.52, bA: 0.92, tB: 0.52, bB: 0.92, leanA: 0, leanB: 0),
        SceneSpec(scene: 63, bg: "bg_bridge", caption: "（天桥：两个人趴在栏杆上看车流。）", tA: 0.50, bA: 0.92, tB: 0.50, bB: 0.92, leanA: 0, leanB: 0),
        SceneSpec(scene: 64, bg: "bg_cloudsea", caption: "（云海：手拉着手往前跑。）", tA: 0.44, bA: 0.90, tB: 0.44, bB: 0.90, leanA: 0, leanB: 0),
        SceneSpec(scene: 65, bg: "bg_busstop", caption: "（站台：他先回头看了你一眼。）", tA: 0.52, bA: 0.92, tB: 0.52, bB: 0.92, leanA: 0, leanB: 0),
        SceneSpec(scene: 66, bg: "bg_snow", caption: "（雪地：他把围巾绕到你脖子上。）", tA: 0.52, bA: 0.92, tB: 0.52, bB: 0.92, leanA: 0, leanB: 0),
        SceneSpec(scene: 67, bg: "bg_playground", caption: "（操场：一起吹出一串泡泡。）", tA: 0.50, bA: 0.91, tB: 0.50, bB: 0.91, leanA: 0, leanB: 0),
        SceneSpec(scene: 68, bg: "bg_class", caption: "（教室：纸飞机从窗边飞出去。）", tA: 0.52, bA: 0.92, tB: 0.52, bB: 0.92, leanA: 0, leanB: 0),
        SceneSpec(scene: 69, bg: "bg_flower", caption: "（花田：两个人并排躺下来看天。）", tA: 0.50, bA: 0.86, tB: 0.50, bB: 0.86, leanA: 0, leanB: 0),
        SceneSpec(scene: 70, bg: "bg_star", caption: "（山坡：躺着数星星，你指了一颗。）", tA: 0.48, bA: 0.90, tB: 0.48, bB: 0.90, leanA: 0, leanB: 0),
        SceneSpec(scene: 71, bg: "bg_corridor", caption: "（走廊：他蹲下来给你系鞋带。）", tA: 0.52, bA: 0.92, tB: 0.52, bB: 0.92, leanA: 0, leanB: 0),
        SceneSpec(scene: 72, bg: "bg_rain", caption: "（雨里：共一把伞走过去。）", tA: 0.50, bA: 0.92, tB: 0.50, bB: 0.92, leanA: 0, leanB: 0),
        SceneSpec(scene: 73, bg: "bg_store", caption: "（便利店：一瓶水递到手里。）", tA: 0.50, bA: 0.92, tB: 0.50, bB: 0.92, leanA: 0, leanB: 0),
        SceneSpec(scene: 74, bg: "bg_ferris", caption: "（摩天轮下：抱着转了一圈。）", tA: 0.48, bA: 0.90, tB: 0.48, bB: 0.90, leanA: 0, leanB: 0),
        SceneSpec(scene: 75, bg: "bg_river", caption: "（河边：蹲下来放了一盏灯。）", tA: 0.34, bA: 0.80, tB: 0.34, bB: 0.80, leanA: 0, leanB: 0),
        SceneSpec(scene: 76, bg: "bg_sakura", caption: "（樱花下：他把你横抱起来。）", tA: 0.56, bA: 0.34, tB: 0.94, bB: 0.68, leanA: 0, leanB: 0),
        SceneSpec(scene: 77, bg: "bg_aqua", caption: "（水族馆：抬头，鱼群从头顶游过去。）", tA: 0.50, bA: 0.90, tB: 0.50, bB: 0.90, leanA: 0, leanB: 0),
        SceneSpec(scene: 78, bg: "bg_aqua", caption: "（水族馆：并肩站着，谁也没说话。）", tA: 0.52, bA: 0.92, tB: 0.52, bB: 0.92, leanA: 0, leanB: 0),
        SceneSpec(scene: 79, bg: "bg_izakaya", caption: "（居酒屋摊前：两碗热的，先吃再说。）", tA: 0.36, bA: 0.86, tB: 0.36, bB: 0.86, leanA: 0, leanB: 0),
        SceneSpec(scene: 80, bg: "bg_rivernight", caption: "（河堤：手里那根小烟花亮起来了。）", tA: 0.50, bA: 0.92, tB: 0.50, bB: 0.92, leanA: 0, leanB: 0),
        SceneSpec(scene: 81, bg: "bg_rivernight", caption: "（河堤上坐着：对岸的灯一盏盏亮。）", tA: 0.36, bA: 0.90, tB: 0.36, bB: 0.90, leanA: 0, leanB: 0),
        SceneSpec(scene: 82, bg: "bg_station", caption: "（站台：列车进站的光扫过来。）", tA: 0.50, bA: 0.92, tB: 0.50, bB: 0.92, leanA: 0, leanB: 0),
        SceneSpec(scene: 83, bg: "bg_road", caption: "（海边公路：风把头发全吹乱了。）", tA: 0.46, bA: 0.91, tB: 0.46, bB: 0.91, leanA: 0, leanB: 0),
        SceneSpec(scene: 84, bg: "bg_shrine2", caption: "（神社石阶：他先上去，又回头等你。）", tA: 0.48, bA: 0.90, tB: 0.46, bB: 0.95, leanA: 0, leanB: 0),
        SceneSpec(scene: 85, bg: "bg_galaxy", caption: "（草原：银河就在头顶，一起仰起来。）", tA: 0.48, bA: 0.90, tB: 0.48, bB: 0.90, leanA: 0, leanB: 0),
        SceneSpec(scene: 86, bg: "bg_room", caption: "（房间里：隔着矮桌，一人一杯茶。）", tA: 0.36, bA: 0.86, tB: 0.36, bB: 0.86, leanA: 0, leanB: 0),
        SceneSpec(scene: 87, bg: "bg_bookstore", caption: "（旧书店：他抽出一本书递给你。）", tA: 0.50, bA: 0.92, tB: 0.50, bB: 0.92, leanA: 0, leanB: 0),
        SceneSpec(scene: 88, bg: "bg_sakuranight", caption: "（夜樱坡道：牵着手上坡，落了一身花瓣。）", tA: 0.50, bA: 0.92, tB: 0.50, bB: 0.92, leanA: 0, leanB: 0),
        SceneSpec(scene: 89, bg: "bg_store", caption: "（便利店：站在货架前挑了半天。）", tA: 0.52, bA: 0.92, tB: 0.52, bB: 0.92, leanA: 0, leanB: 0),
        SceneSpec(scene: 90, bg: "bg_roof", caption: "（屋顶：两根小烟花一起点着。）", tA: 0.50, bA: 0.92, tB: 0.50, bB: 0.92, leanA: 0, leanB: 0),
        SceneSpec(scene: 91, bg: "bg_roof", caption: "（楼顶：把纸飞机掷出去，看它飘远。）", tA: 0.50, bA: 0.92, tB: 0.50, bB: 0.92, leanA: 0, leanB: 0),
        SceneSpec(scene: 92, bg: "bg_galaxy", caption: "（面对面：中间划过一颗流星。）", tA: 0.52, bA: 0.92, tB: 0.52, bB: 0.92, leanA: 0, leanB: 0),
        SceneSpec(scene: 93, bg: "bg_cloudsea", caption: "（云上：两个人一起往前跑。）", tA: 0.46, bA: 0.91, tB: 0.46, bB: 0.91, leanA: 0, leanB: 0),
        SceneSpec(scene: 94, bg: "bg_star", caption: "（她把手伸过来，腕上是那根红绳。）", tA: 0.54, bA: 0.92, tB: 0.54, bB: 0.92, leanA: 0, leanB: 0),
        SceneSpec(scene: 95, bg: "bg_sakuranight", caption: "（他在台阶下，你在台阶上，红绳牵着。）", tA: 0.50, bA: 0.92, tB: 0.50, bB: 0.96, leanA: 0, leanB: 0),
        SceneSpec(scene: 96, bg: "bg_shrine2", caption: "（坐在神社石阶上，风从树上过。）", tA: 0.44, bA: 0.86, tB: 0.44, bB: 0.86, leanA: 0, leanB: 0),
        SceneSpec(scene: 97, bg: "bg_roof", caption: "（坐在天台栏杆上，脚下就是整座城。）", tA: 0.46, bA: 0.84, tB: 0.46, bB: 0.84, leanA: 0, leanB: 0),
        SceneSpec(scene: 98, bg: "bg_class", caption: "（坐在课桌上，脚晃啊晃。）", tA: 0.44, bA: 0.86, tB: 0.44, bB: 0.86, leanA: 0, leanB: 0),
        SceneSpec(scene: 99, bg: "bg_corridor", caption: "（蹲下来，摸那只蹲在走廊的猫。）", tA: 0.40, bA: 0.88, tB: 0.40, bB: 0.88, leanA: 0, leanB: 0),
        SceneSpec(scene: 100, bg: "bg_store", caption: "（靠着自动售货机，等它掉一瓶热的。）", tA: 0.50, bA: 0.90, tB: 0.50, bB: 0.90, leanA: 0, leanB: 0),
        SceneSpec(scene: 101, bg: "bg_store", caption: "（便利店门口坐着，一人一个饭团。）", tA: 0.40, bA: 0.88, tB: 0.40, bB: 0.88, leanA: 0, leanB: 0),
        SceneSpec(scene: 102, bg: "bg_aqua", caption: "（隔着玻璃，两只手贴在同一处。）", tA: 0.52, bA: 0.92, tB: 0.52, bB: 0.92, leanA: 0, leanB: 0),
        SceneSpec(scene: 103, bg: "bg_snow", caption: "（雪里并排走，围巾被风吹到一边。）", tA: 0.48, bA: 0.91, tB: 0.48, bB: 0.91, leanA: 0, leanB: 0),
        SceneSpec(scene: 104, bg: "bg_playground", caption: "（他从背后轻轻推了你一把。）", tA: 0.50, bA: 0.92, tB: 0.50, bB: 0.92, leanA: 0, leanB: 0),
    ]

    static func spec(_ scene: Int) -> SceneSpec {
        if scene >= 1 && scene <= count { return all[scene - 1] }
        return all[0]
    }

    /// 背景图资源名（不含扩展名），iOS 端在 Assets 里以图片集形式存在
    static func bgAsset(_ scene: Int) -> String { spec(scene).bg }

    static func randomScene() -> Int { Int.random(in: 1...count) }
}
