import { ClueDef, DeductionDef, EndingDef, JudgeOptionDef, NodeDef, OptionDef, SceneDef } from '../model/GameTypes';

export const CASE_NO: string = 'CASE FILE · NO. 1107';
export const CASE_TITLE: string = '迷雾档案';
export const CASE_SUBTITLE: string = '校园线索推理与多结局探索';
export const CASE_BRIEF: string =
  '青岚大学 110 周年校庆前夜，校史馆镇馆之宝「星轨怀表」在闭馆后的档案室中不翼而飞。' +
  '凌晨 00:10，林老师把一份空白卷宗推到你面前：「校庆仪式早上 8 点开始，怀表必须在那之前回来。」\n\n' +
  '距天亮还有七个小时。你只有一支笔、一张临时门禁卡，以及这座校园里尚未熄灭的灯。';

function option(id: string, label: string, subtext: string, tag: string, requiresClue: string = '',
  requiresFlag: string = '', once: boolean = true, risk: boolean = false): OptionDef {
  return {
    id: id,
    label: label,
    subtext: subtext,
    tag: tag,
    requiresClue: requiresClue,
    requiresFlag: requiresFlag,
    once: once,
    risk: risk
  };
}

export const CLUES: ClueDef[] = [
  {
    id: 'C01',
    code: 'C-01',
    title: '借阅登记残页',
    category: '书证',
    summary: '值班登记簿被撕下的残页：21:10 周明远借走档案室备用钥匙，签名墨迹偏新。',
    detail: '从值班台下方找到的半张残页，边缘与值班登记簿的装订线吻合。上面写着：\n「21:10　周明远　借走档案室备用钥匙」\n签名处的墨迹比前面的例行记录更新，像是事后补写。',
    core: true
  },
  {
    id: 'C02',
    code: 'C-02',
    title: '后窗窗栓',
    category: '物证',
    summary: '档案室后窗窗栓从内侧松开，窗外泥地无攀爬痕迹，像是人为伪造入侵。',
    detail: '后窗窗栓从内侧被松开，窗台上挂着几根灰色纤维，并留有半枚湿鞋印。探头看向窗外：泥地上没有任何攀爬或踩踏痕迹——有人从里面伪造了「从外入侵」的现场。',
    core: true
  },
  {
    id: 'C03',
    code: 'C-03',
    title: '摄影社取景条',
    category: '影像',
    summary: '21:26 的取景记录：照片反光中映出周明远与一角银色表链。',
    detail: '陈屿交出的取景记录条。21:26 的试拍照片反光里，映出周明远的侧脸，以及他手中绒布上露出的一角银色表链。时间与怀表失踪的空档完全重合。',
    core: true
  },
  {
    id: 'C04',
    code: 'C-04',
    title: '监控盲区草图',
    category: '图纸',
    summary: '陈屿手绘的探头分布图：后窗与侧廊转角恰在监控盲区。',
    detail: '阅览桌上找到的手绘草图，署名「摄影社 陈屿」。红笔圈出的盲区覆盖了校史馆后窗到侧廊转角的整条路线，与「从后窗离开」的推断相互印证。',
    core: true
  },
  {
    id: 'C05',
    code: 'C-05',
    title: '钟楼钥匙借用条',
    category: '书证',
    summary: '22:30 周明远借走钟楼旧广播室钥匙，至今未归还。',
    detail: '图书馆服务台借还登记簿上的记录：\n「22:30　周明远　借用钟楼旧广播室钥匙（未归还）」\n钟楼夜间从不开放。借钥匙的人，很可能需要一个足够偏僻的地方存放某些东西。',
    core: true
  },
  {
    id: 'C06',
    code: 'C-06',
    title: '文学社截稿单',
    category: '书证',
    summary: '21:30—22:10 苏晚晴在文学社编辑部开截稿会，五名社员签到作证。',
    detail: '文学社专架上的截稿材料：21:30—22:10，苏晚晴在文学社编辑部主持截稿会，五名社员签到作证，期间无人离场。案发关键时段她不在校史馆。',
    core: true
  },
  {
    id: 'C07',
    code: 'C-07',
    title: '钟表行估价单',
    category: '书证',
    summary: '周明远储物柜里的估价单：星轨怀表估值 8 万元，联系人「老K」，今夜交货。',
    detail: '在周明远储物柜的旧外套口袋里找到的估价单：\n「星轨怀表　估价：80,000 元　联系人：老K　备注：今夜可交货」\n背面夹着催款短信打印件：欠款 12 万元，最后期限就是今天。',
    core: true
  },
  {
    id: 'C08',
    code: 'C-08',
    title: '林老师值班记录',
    category: '书证',
    summary: '21:30 林老师离馆开会，将档案室备用钥匙交给周明远代管，22:40 才返回。',
    detail: '值班记录本上的记录：\n「21:30　林老师因临时会议离馆，档案室备用钥匙交由周明远代管。22:40　林老师返回。」\n闭馆后的空档期里，只有周明远能合法打开档案室。',
    core: true
  },
  {
    id: 'C09',
    code: 'C-09',
    title: '星轨怀表',
    category: '物证',
    summary: '在钟楼旧广播室播音台抽屉夹层找到的怀表，指针停在 21:26。',
    detail: '绒布包裹的星轨怀表，表壳完好无损。表盘上的指针停在 21:26，与取景条上的时间一模一样。它被藏在旧广播室播音台的抽屉夹层里，显然还没来得及被带出学校。',
    core: true
  }
];

export const SCENES: SceneDef[] = [
  {
    id: 'hall',
    name: '校史馆大厅',
    location: '校史馆 · 一层',
    tagline: '一切从这里开始，也从这里露出第一道裂缝。',
    description: '校史馆大厅还留着闭馆前的安静。值班台、监控探头、公告栏与侧廊，每一处都可能藏着当晚的痕迹。',
    glyph: '馆',
    colors: ['#1B2742', '#0D1526'],
    accent: '#D4A853',
    unlockHint: ''
  },
  {
    id: 'library',
    name: '旧报刊阅览室',
    location: '图书馆 · 旧馆三层',
    tagline: '旧纸堆里，既有不在场证明，也有被落下的证词。',
    description: '文学社在这里赶制校庆特刊，摄影社的陈屿也常来翻旧报纸。借还登记台就在门口。',
    glyph: '阅',
    colors: ['#1E2B33', '#0C161C'],
    accent: '#7FB7A6',
    unlockHint: ''
  },
  {
    id: 'archive',
    name: '档案室',
    location: '校史馆 · 二层深处',
    tagline: '门锁完好，展柜完好——那怀表是怎么不见的？',
    description: '档案室保管着校史资料与捐赠文物。闭馆后这里本该空无一人，但空荡的展柜说明有人来过。',
    glyph: '档',
    colors: ['#2A1F2E', '#120D18'],
    accent: '#C98B7A',
    unlockHint: '向大厅的林老师申请进入档案室，或请值班管理员周明远开门。'
  },
  {
    id: 'clock_tower',
    name: '钟楼旧广播室',
    location: '校园东侧 · 钟楼顶层',
    tagline: '钟声停下以后，旧广播室还留着一桩没做完的交易。',
    description: '钟楼夜间封闭，旧广播室早已停用。铁门的锁芯、积灰的播音台，以及某只被擦得发亮的抽屉。',
    glyph: '钟',
    colors: ['#2C2418', '#120E08'],
    accent: '#E0B36A',
    unlockHint: '查清谁借走了钟楼旧广播室的钥匙，才能从侧梯上到钟楼顶层。'
  }
];

export const NODES: NodeDef[] = [
  {
    id: 'hall_desk',
    sceneId: 'hall',
    index: '01',
    title: '值班登记簿',
    subtitle: '大厅 · 值班台',
    teaser: '台面下方似乎压着半张撕下来的纸。',
    intro: '值班台上摊着一本厚厚的值班登记簿，封面被翻得起了毛边。你注意到最近几页有被撕扯过的痕迹。',
    doneText: '值班登记簿已经检查过了，该记下的都记下了。',
    options: [
      option('desk_search', '翻查登记簿与台面', '寻找被撕掉的书面记录', '调查'),
      option('desk_lamp', '查看台灯与未签退的名单', '判断谁最后离开大厅', '调查')
    ]
  },
  {
    id: 'hall_duty',
    sceneId: 'hall',
    index: '02',
    title: '值班记录本',
    subtitle: '大厅 · 值班主任位',
    teaser: '林老师今晚的值班安排都记在这里。',
    intro: '值班主任位的抽屉没有上锁，一本蓝皮值班记录本端正地摆在最上面。',
    doneText: '值班记录本上的内容已经抄录完毕。',
    options: [
      option('duty_read', '翻阅值班记录本', '查看林老师今晚的离馆与返回时间', '调查')
    ]
  },
  {
    id: 'hall_camera',
    sceneId: 'hall',
    index: '03',
    title: '侧廊监控探头',
    subtitle: '大厅 · 侧廊转角',
    teaser: '探头的红色指示灯亮着，但它真的拍到了吗？',
    intro: '侧廊转角上方悬着一只监控探头，红色指示灯有规律地闪烁。',
    doneText: '探头的朝向与盲区已经确认。',
    options: [
      option('camera_inspect', '检查探头朝向与录像范围', '确认大厅哪些位置拍不到', '调查')
    ]
  },
  {
    id: 'hall_lin',
    sceneId: 'hall',
    index: '04',
    title: '林老师',
    subtitle: '大厅 · 临时办公桌',
    teaser: '委托你调查的人，也掌握着档案室的钥匙。',
    intro: '林老师坐在临时办公桌后，面前摊着校庆流程表。她看见你，抬手示意你过去。',
    doneText: '林老师能提供的信息已经问得差不多了。',
    options: [
      option('lin_ask_archive', '申请进入档案室勘查', '获取临时门禁卡', '对话'),
      option('lin_ask_watch', '询问怀表最后出现的位置', '核对闭馆前的时间线', '对话'),
      option('lin_ask_key', '询问备用钥匙由谁保管', '也许需要先看到值班记录', '对话', '', '', false),
      option('lin_accuse_zhou', '向林老师说明对周明远的怀疑', '有证据时再开口更有分量', '对话')
    ]
  },
  {
    id: 'hall_zhou',
    sceneId: 'hall',
    index: '05',
    title: '周明远',
    subtitle: '大厅 · 巡楼途中',
    teaser: '档案管理员看起来十分配合——配合得有些过头。',
    intro: '周明远抱着一摞档案盒从侧廊走来，见到你后停下脚步，露出一个标准而疲惫的微笑。',
    doneText: '周明远没有再停留，借口巡楼离开了大厅。',
    options: [
      option('zhou_ask_routine', '询问今晚的值班情况', '听听他的说法', '对话'),
      option('zhou_ask_archive', '请他带你进入档案室', '他也许有档案室的钥匙', '对话'),
      option('zhou_accuse', '当面质问：是不是你拿了怀表？', '风险：可能惊动对方，导致部分证据被处理', '风险', '', '', true, true)
    ]
  },
  {
    id: 'hall_notice',
    sceneId: 'hall',
    index: '06',
    title: '校庆公告栏',
    subtitle: '大厅 · 入口处',
    teaser: '社团安排、借还规则与钟楼封闭通知。',
    intro: '公告栏上贴着几张手写的校庆安排，纸角被夜风吹得轻轻翻动。',
    doneText: '公告栏上的信息已经看完。',
    options: [
      option('notice_read', '阅读公告栏上的校庆安排', '了解各社团今晚的去向', '调查')
    ]
  },
  {
    id: 'lib_chen',
    sceneId: 'library',
    index: '07',
    title: '陈屿',
    subtitle: '阅览室 · 靠窗座位',
    teaser: '摄影社成员，怀里抱着一台不肯放下的相机。',
    intro: '陈屿坐在靠窗的位置，面前的相机包拉链只拉开了一半。他看见你走近，下意识把包往怀里挪了挪。',
    doneText: '陈屿低头摆弄着相机，不再多说。',
    options: [
      option('chen_promise', '承诺替他保密，不公开照片来源', '他也许拍到了什么', '对话'),
      option('chen_show_sketch', '出示监控盲区草图，说明来意', '证明你只是想还原真相', '对话', 'C04'),
      option('chen_pressure', '以调查名义要求他立刻交出照片', '风险：可能让陈屿彻底拒绝配合', '风险', '', '', true, true)
    ]
  },
  {
    id: 'lib_literature',
    sceneId: 'library',
    index: '08',
    title: '文学社专架',
    subtitle: '阅览室 · 社团资料区',
    teaser: '一摞校庆特刊校样下压着今晚的截稿材料。',
    intro: '文学社专用书架被临时当成了编辑部，一摞校庆特刊校样旁边散着几张登记表。',
    doneText: '截稿材料已经核对完毕。',
    options: [
      option('lit_read', '翻看文学社的截稿材料', '核对苏晚晴今晚的行踪', '调查')
    ]
  },
  {
    id: 'lib_table',
    sceneId: 'library',
    index: '09',
    title: '阅览桌角落',
    subtitle: '阅览室 · 长桌尽头',
    teaser: '桌角压着一张折起来的纸，像是谁匆忙落下的。',
    intro: '长桌尽头堆着几份旧报纸，桌角露出一截折得整整齐齐的纸边。',
    doneText: '桌子周围没有其他遗落物了。',
    options: [
      option('table_search', '检查阅览桌上的遗落物', '看看是谁落下了什么', '调查')
    ]
  },
  {
    id: 'lib_su',
    sceneId: 'library',
    index: '10',
    title: '苏晚晴',
    subtitle: '阅览室 · 编辑部临时桌',
    teaser: '文学社社长，据说是最后离开文学社的人。',
    intro: '苏晚晴正在校样上改字，手边的咖啡已经凉透。她抬眼看了你一下，笔尖没有停。',
    doneText: '苏晚晴收起校样，起身去帮社员搬东西了。',
    options: [
      option('su_ask_alibi', '询问她今晚的行踪', '先从她的时间线问起', '对话'),
      option('su_ask_zhou', '问她是否注意到周明远的异常', '她刚才说过自己在编辑部', '对话', '', 'su_alibi_claimed'),
      option('su_accuse', '质问：是不是你拿走了怀表？', '风险：在没有证据时冒犯对方', '风险', '', '', true, true)
    ]
  },
  {
    id: 'lib_desk',
    sceneId: 'library',
    index: '11',
    title: '服务台借还登记',
    subtitle: '阅览室 · 门口服务台',
    teaser: '钟楼、档案室的钥匙借用，都要在这里留痕。',
    intro: '服务台的借还登记簿摊开着，最后几行还没有来得及归档。',
    doneText: '借还登记已经核对过了。',
    options: [
      option('borrow_read', '翻阅服务台的借还登记', '查看今晚借出的钥匙', '调查')
    ]
  },
  {
    id: 'arch_case',
    sceneId: 'archive',
    index: '12',
    title: '空展柜',
    subtitle: '档案室 · 中央展区',
    teaser: '玻璃完好，锁孔干净得反常。',
    intro: '中央展柜的绒布上留着一圈浅浅的压痕，星轨怀表原本就放在那里。',
    doneText: '展柜与锁具已经检查完毕。',
    options: [
      option('case_inspect', '检查空展柜与锁具', '确认怀表是被怎样取走的', '调查')
    ]
  },
  {
    id: 'arch_window',
    sceneId: 'archive',
    index: '13',
    title: '档案室后窗',
    subtitle: '档案室 · 北侧',
    teaser: '窗栓、纤维、半枚鞋印——以及窗外过于干净的泥地。',
    intro: '档案室北侧有一扇老式木框后窗，夜色从窗缝里渗进来。',
    doneText: '后窗的痕迹已经记录在案。',
    options: [
      option('window_inspect', '检查后窗窗栓与窗台', '查明是否有人从窗户进出', '调查')
    ]
  },
  {
    id: 'arch_locker',
    sceneId: 'archive',
    index: '14',
    title: '周明远的储物柜',
    subtitle: '档案室 · 员工区',
    teaser: '属于值班管理员的柜子，没有上锁。',
    intro: '员工区角落并排立着几个铁皮储物柜，其中一扇柜门虚掩着，名牌上写着「周明远」。',
    doneText: '储物柜里能看的都已经看过了。',
    options: [
      option('locker_search', '搜查周明远的储物柜', '也许能找到与怀表有关的东西', '调查')
    ]
  },
  {
    id: 'arch_bin',
    sceneId: 'archive',
    index: '15',
    title: '废纸篓与桌下',
    subtitle: '档案室 · 办公桌旁',
    teaser: '废纸篓里留着几缕被撕断的装订线。',
    intro: '办公桌旁的废纸篓被踢到了墙边，里面还留着些没有倒干净的纸屑。',
    doneText: '废纸篓已经翻查过了。',
    options: [
      option('bin_check', '翻查废纸篓与桌下', '核对被撕页的来源', '调查')
    ]
  },
  {
    id: 'tower_gate',
    sceneId: 'clock_tower',
    index: '16',
    title: '钟楼铁门与锁芯',
    subtitle: '钟楼 · 侧梯入口',
    teaser: '锁芯上有新鲜的钥匙划痕。',
    intro: '钟楼侧梯的铁门被推开一条缝，门轴发出低哑的响声。',
    doneText: '铁门与锁芯已经检查过了。',
    options: [
      option('gate_inspect', '检查钟楼铁门与锁芯', '确认夜间开门记录', '调查')
    ]
  },
  {
    id: 'tower_room',
    sceneId: 'clock_tower',
    index: '17',
    title: '旧广播室播音台',
    subtitle: '钟楼 · 顶层旧广播室',
    teaser: '积灰的播音台里，只有一只抽屉的拉手被擦得发亮。',
    intro: '旧广播室弥漫着灰尘与旧电线的气味，窗外的钟面在夜色里泛着微光。',
    doneText: '旧广播室已经彻底搜查过。',
    options: [
      option('room_search', '搜查旧广播室的播音台', '检查每一只抽屉与夹层', '调查')
    ]
  },
  {
    id: 'tower_board',
    sceneId: 'clock_tower',
    index: '18',
    title: '广播站交接板',
    subtitle: '钟楼 · 旧广播室门口',
    teaser: '交接板上有一行刚写上去不久的粉笔字。',
    intro: '门口挂着一块旧交接板，板擦印还没干透，角落里钉着一张名片。',
    doneText: '交接板上的内容已经记下。',
    options: [
      option('board_read', '查看广播站的交接板', '看看这里留下了什么信息', '调查')
    ]
  }
];

export const DEDUCTIONS: DeductionDef[] = [
  {
    id: 'D1',
    code: '推理 01',
    title: '手法 · 备用钥匙与伪造的入侵',
    subtitle: '谁能让档案室的门和展柜毫发无损？',
    requiredClues: ['C01', 'C02', 'C04', 'C08'],
    summary: '串起「代管钥匙」「被撕的登记页」「后窗痕迹」与「监控盲区」。',
    conclusion: '周明远用代管的备用钥匙进入档案室取走怀表，再从后窗离开并松开窗栓，把现场伪装成外部入侵。监控盲区的分布与后窗路线完全吻合。'
  },
  {
    id: 'D2',
    code: '推理 02',
    title: '动机 · 债务与深夜交易',
    subtitle: '谁在 21:26 持有怀表，又为什么急需一笔钱？',
    requiredClues: ['C03', 'C06', 'C07'],
    summary: '用取景条锁定周明远，用截稿单排除苏晚晴，再用估价单补上动机。',
    conclusion: '21:26 的取景条已经拍到周明远持有怀表；苏晚晴有文学社截稿会的不在场证明，可以排除。估价单与催款记录说明周明远欠下 12 万元债务，准备以 8 万元把怀表卖给「老K」。'
  },
  {
    id: 'D3',
    code: '推理 03',
    title: '去向 · 钟楼旧广播室',
    subtitle: '怀表现在藏在哪里？',
    requiredClues: ['C05', 'C09'],
    summary: '借还登记指向钟楼，而旧广播室里已经找到了失窃的怀表。',
    conclusion: '周明远 22:30 借走钟楼旧广播室钥匙且未归还；你已在旧广播室播音台的抽屉夹层里找到星轨怀表，指针停在 21:26，与取景条时间一致。'
  }
];

export const SUSPECTS: JudgeOptionDef[] = [
  { id: 'zhou', label: '周明远', subtext: '校史馆档案管理员，今晚代管备用钥匙' },
  { id: 'su', label: '苏晚晴', subtext: '文学社社长，曾被看到出现在校史馆附近' },
  { id: 'chen', label: '陈屿', subtext: '摄影社成员，今晚在校史馆拍素材' },
  { id: 'lin', label: '林老师', subtext: '校史馆负责老师，委托你调查的人' }
];

export const METHODS: JudgeOptionDef[] = [
  { id: 'key_back_window', label: '用代管的备用钥匙进入，再从后窗离开并伪造入侵', subtext: '门锁与展柜完好，后窗痕迹来自内部' },
  { id: 'pry_lock', label: '撬开展柜与档案室门锁', subtext: '强行破坏进入' },
  { id: 'vent', label: '从通风管道潜入档案室', subtext: '避开正门监控' },
  { id: 'su_card', label: '使用苏晚晴遗落的门禁卡刷卡进入', subtext: '利用他人的门禁权限' }
];

export const LOCATIONS: JudgeOptionDef[] = [
  { id: 'clock_tower', label: '钟楼旧广播室', subtext: '顶层，夜间封闭，需钥匙借用' },
  { id: 'library', label: '图书馆旧报刊阅览室', subtext: '人多眼杂，但旧报纸堆积' },
  { id: 'archive', label: '档案室展柜夹层', subtext: '最危险的地方就是最安全的地方' },
  { id: 'off_campus', label: '已经带出校外交给买家', subtext: '赃物可能已经转移' }
];

export const ENDINGS: EndingDef[] = [
  {
    id: 'truth',
    index: 1,
    badge: 'TRUE ENDING · 真相大白',
    title: '真相大白 · 凌晨的交接',
    subtitle: '证据链完整闭合，星轨怀表回到展柜。',
    paragraphs: [
      '你把证据一项项摊在林老师面前：代管的备用钥匙、被撕下的登记残页、后窗上伪造的痕迹、21:26 的取景条，以及钟楼旧广播室里那只停在 21:26 的怀表。',
      '周明远沉默了很久，最终承认了一切。他欠下 12 万元债务，钟表行的「老K」答应以 8 万元收购这只怀表，约定凌晨 1 点在钟楼侧门交货。他原本以为，一场「外部入侵」足以让所有人把怀疑投向校史馆之外。',
      '凌晨 1 点，保安在钟楼侧门拦下了前来接货的「老K」。早上 8 点，校庆仪式的灯光亮起，星轨怀表重新躺在中央展柜里。',
      '你在调查卷宗的最后一页签下名字。窗外的天色刚刚泛白——有些真相，是有人愿意在夜里多走几步，才没有被迷雾盖住的。'
    ],
    accent: '#E2B65B',
    colors: ['#26344D', '#0B1220'],
    hint: '证据链完整：9 条线索、3 条推理验证，以及完全正确的最终判断。'
  },
  {
    id: 'mist',
    index: 2,
    badge: 'UNRESOLVED ENDING · 迷雾未散',
    title: '迷雾未散 · 未完成的案卷',
    subtitle: '你指认了正确的人，却没能把整条证据链钉死。',
    paragraphs: [
      '你指认了周明远。可当你把卷宗推到灯光下时，几条关键证据之间仍然缺着无法忽略的空隙。',
      '周明远很快恢复了他那副温和而疲惫的笑容：「没有完整的证据，就别急着给人定罪。」他礼貌地告辞，消失在侧廊尽头。',
      '天亮时，校庆仪式如期举行，中央展柜换上了一件临时替代的展品。星轨怀表的下落，连同那个凌晨尚未完成的交接，一起留在了没有写完的卷宗里。',
      '林老师把卷宗还给你，只说了一句：「还来得及。再去看一遍那些你跳过的地方。」'
    ],
    accent: '#8FA6C4',
    colors: ['#1C2536', '#0A0F19'],
    hint: '完成全部 3 条推理验证、收集 9 条线索，并正确判断手法与去向，才能揭开全部真相。'
  },
  {
    id: 'wrong',
    index: 3,
    badge: 'WRONG ENDING · 错位的指控',
    title: '错位的指控 · 无辜者的阴影',
    subtitle: '真正的窃贼在混乱中离开了校园。',
    paragraphs: [
      '你做出了自己的判断，并把它郑重地写进了卷宗。',
      '然而被指认的人在核对时间线后，拿出了无法反驳的不在场证明。质疑与议论很快在校园里传开，而真正的窃贼周明远，趁着众人注意力被转移的间隙，带着星轨怀表离开了学校。',
      '校庆仪式上，中央展柜空了一整天。比起失窃本身，那个被错误指认的人所承受的目光，或许更难以追回。',
      '档案室的灯在清晨熄灭。你把卷宗翻回第一页——如果还有一次机会，你会让证据而不是直觉替你开口。'
    ],
    accent: '#D07A72',
    colors: ['#2E1E24', '#110B0E'],
    hint: '指认对象有误。结合取景条、截稿单与借还登记，重新确认谁在案发时段持有怀表。'
  }
];

export function findClue(id: string): ClueDef | null {
  for (let i = 0; i < CLUES.length; i++) {
    if (CLUES[i].id === id) {
      return CLUES[i];
    }
  }
  return null;
}

export function findScene(id: string): SceneDef | null {
  for (let i = 0; i < SCENES.length; i++) {
    if (SCENES[i].id === id) {
      return SCENES[i];
    }
  }
  return null;
}

export function findNode(id: string): NodeDef | null {
  for (let i = 0; i < NODES.length; i++) {
    if (NODES[i].id === id) {
      return NODES[i];
    }
  }
  return null;
}

export function findDeduction(id: string): DeductionDef | null {
  for (let i = 0; i < DEDUCTIONS.length; i++) {
    if (DEDUCTIONS[i].id === id) {
      return DEDUCTIONS[i];
    }
  }
  return null;
}

export function findEnding(id: string): EndingDef | null {
  for (let i = 0; i < ENDINGS.length; i++) {
    if (ENDINGS[i].id === id) {
      return ENDINGS[i];
    }
  }
  return null;
}

export function findOption(node: NodeDef | null, optionId: string): OptionDef | null {
  if (node === null) {
    return null;
  }
  for (let i = 0; i < node.options.length; i++) {
    if (node.options[i].id === optionId) {
      return node.options[i];
    }
  }
  return null;
}

export function findJudgeOption(list: JudgeOptionDef[], id: string): JudgeOptionDef | null {
  for (let i = 0; i < list.length; i++) {
    if (list[i].id === id) {
      return list[i];
    }
  }
  return null;
}

export function getNodesByScene(sceneId: string): NodeDef[] {
  const result: NodeDef[] = [];
  for (let i = 0; i < NODES.length; i++) {
    if (NODES[i].sceneId === sceneId) {
      result.push(NODES[i]);
    }
  }
  return result;
}

export function clueTitleById(id: string): string {
  const clue = findClue(id);
  return clue === null ? id : clue.title;
}

export function nodeTitleById(id: string): string {
  const node = findNode(id);
  return node === null ? '' : node.title;
}

export function nodeSubtitleById(id: string): string {
  const node = findNode(id);
  return node === null ? '' : node.subtitle;
}

export function nodeIntroById(id: string): string {
  const node = findNode(id);
  return node === null ? '' : node.intro;
}

export function nodeDoneTextById(id: string): string {
  const node = findNode(id);
  return node === null ? '' : node.doneText;
}

export function sceneNameById(id: string): string {
  const scene = findScene(id);
  return scene === null ? '' : scene.name;
}

export function flagLabel(flag: string): string {
  switch (flag) {
    case 'archive_unlocked':
      return '档案室已解锁';
    case 'tower_unlocked':
      return '钟楼已解锁';
    case 'zhou_alerted':
      return '周明远已警觉';
    case 'zhou_claimed_left':
      return '周明远声称 21:30 已离开';
    case 'zhou_opened_archive':
      return '周明远用备用钥匙开门';
    case 'camera_checked':
      return '已确认监控盲区';
    case 'lin_watch_info':
      return '获知怀表最后出现时间';
    case 'lin_key_confirmed':
      return '林老师确认钥匙交给周明远';
    case 'lin_informed':
      return '林老师将配合收网';
    case 'notice_read':
      return '已阅读校庆公告';
    case 'chen_refused':
      return '陈屿拒绝配合';
    case 'sketch_found':
      return '已找到监控盲区草图';
    case 'su_exonerated':
      return '苏晚晴不在场证明成立';
    case 'su_alibi_claimed':
      return '苏晚晴声称在文学社开会';
    case 'su_testimony':
      return '苏晚晴提供周明远目击证词';
    case 'su_offended':
      return '苏晚晴被冒犯';
    case 'locker_cleared':
      return '储物柜已被清空';
    case 'bin_checked':
      return '已核查废纸篓装订残迹';
    case 'case_checked':
      return '已确认展柜无撬痕';
    case 'tower_gate_checked':
      return '已确认钟楼夜间开门记录';
    case 'watch_found':
      return '星轨怀表已追回';
    case 'handover_note':
      return '发现凌晨交接信息';
    default:
      return '';
  }
}
