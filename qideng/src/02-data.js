/* ============ 数据 ============ */
const ATTRS = [["str","力"],["dex","敏"],["con","体"],["int","智"],["wis","感"],["cha","魅"]];

const JOBS = {
  拾灰人:  {熟练:["察觉","生存"], 描述:"能闻出灰的厚度",       独有:"嗅灰：判断灰的形态",      加成:{ep:1}},
  纹术师:  {熟练:["纹术","历史"], 描述:"把法术刻在皮肤上",     独有:"刻纹：法术可存可放",      加成:{}},
  守灯人:  {熟练:["宗教","医疗"], 描述:"能让一盏灯短暂复燃",   独有:"复燃：灯回光一回合",      加成:{}},
  灰市客:  {熟练:["说服","欺骗"], 描述:"认识买记忆的人",       独有:"识货：看出一段记忆的价",  加成:{oil:1}},
  追迹者:  {熟练:["射击","潜行"], 描述:"灰里也能追脚印",       独有:"循迹：不迷路",            加成:{}},
  旧器匠:  {熟练:["巧手","工艺"], 描述:"能修旧世界的机械",     独有:"拆解：能修也能拆",        加成:{oil:1}},
  灯卫:    {熟练:["威慑","纪律"], 描述:"守备军出身，扛得住",   独有:"令行：短暂指挥 NPC",      加成:{hp:2}},
  账房:    {熟练:["估算","文书"], 描述:"会算，会查账",         独有:"查账：数字里藏的事",      加成:{ep:1}},
  掘盐人:  {熟练:["挖掘","耐力"], 描述:"生在坑道里",           独有:"听井：听见地下动静",      加成:{hp:1}},
  打捞者:  {熟练:["游泳","评估"], 描述:"靠海吃海",             独有:"读铁：旧器上读出年代",    加成:{oil:1}},
  守林人:  {熟练:["自然","树语"], 描述:"树替他记名字",         独有:"刻名：名字不被灰拿走",    加成:{}},
  名术士:  {熟练:["观人","名学"], 描述:"知道怎么问出真名",     独有:"记名：用名字换灰的绕行",  加成:{ep:1}},
  血誓骑士:{熟练:["近战","威吓"], 描述:"以命立誓的人",         独有:"立誓：不可打断的行动",    加成:{hp:2}},
  灰裔浪人:{熟练:["抗灰","生存"], 描述:"被灰吃过一部分的人",   独有:"走灰：灰中行动不受罚",    加成:{ash:2}},
  缺口信徒:{熟练:["神秘学","忍耐"],描述:"相信白才是真世界",    独有:"白行：白里多待一会",      加成:{ash:2}},
  无面商人:{熟练:["谈判","估价"], 描述:"什么都能给，价另算",   独有:"交易：买到任何东西",      加成:{oil:2}}
};

const BACKGROUNDS = {
  "瑟兰长大":   {优势:"认识本地所有人，进城自带一点人情", 麻烦:"所有人都觉得你该留下守灯",      加成:{ep:1}},
  "旧都文书":   {优势:"会读账、会写文书，门关好进",       麻烦:"账房认得你的字",                加成:{ep:1}},
  "盐下出生":   {优势:"暗处看得见",                       麻烦:"日光下会晕（白天检定 −1）",      加成:{}},
  "绿帷养大":   {优势:"树替你记名字",                     麻烦:"离开林子太久会忘事",            加成:{}},
  "海岸打捞":   {优势:"认识海，退潮时判断准",             麻烦:"村里人等你带钱回去",            加成:{oil:1}},
  "灰原遗孤":   {优势:"从小在灰里跑",                     麻烦:"没人记得你父母是谁",            加成:{ash:2}},
  "灯卫退伍":   {优势:"懂纪律与战术",                     麻烦:"旧长官还在找你",                加成:{hp:1}},
  "纹族流民":   {优势:"身上有纹，天生会一道纹术",         麻烦:"有人出价买你的皮",              加成:{}},
  "账房学徒":   {优势:"会算、会查",                       麻烦:"你替账房做过一件不好的事",      加成:{oil:1}},
  "灯教弃徒":   {优势:"能引用经文压人",                   麻烦:"灯教眼里你是异端",              加成:{}},
  "无灯之民":   {优势:"不依赖灯，灰里走路不用绳",         麻烦:"城里人一见你就关门",            加成:{ash:1}},
  "缺口幸存":   {优势:"你进过缺口边缘，比别人多懂一点",   麻烦:"角色卡有一处 GM 悄悄改过，你不知道", 加成:{ash:2}}
};

const TALENTS = [
  {n:"记得住",     d:"抗灰检定 +2",                      k:"ash2"},
  {n:"忘得快",     d:"被抹记忆时可选忘哪一段",           k:""},
  {n:"铁胃",       d:"吃坏东西不生病",                   k:""},
  {n:"轻手",       d:"开锁、扒窃 +2",                    k:""},
  {n:"硬骨头",     d:"第一次濒死自动成功",               k:"hard"},
  {n:"闻得到谎",   d:"对方说谎时 GM 会给你一个提示",     k:""},
  {n:"数得清",     d:"能一眼看出人数、钱数、天数",       k:""},
  {n:"不怕黑",     d:"黑暗中无罚",                       k:""},
  {n:"认路",       d:"不会在灰原迷路",                   k:""},
  {n:"手稳",       d:"雕刻、包扎、拆解 +2",              k:""},
  {n:"会看灯",     d:"能看出一盏灯还能撑多久",           k:"lamp"},
  {n:"有名字的人", d:"被抹记忆时保留「自己是谁」",       k:""},
  {n:"欠债的",     d:"能从灰市赊账",                     k:""},
  {n:"被树记得",   d:"死后名字还在（绿帷）",             k:""},
  {n:"影子慢半拍", d:"攻击检定 +1",                      k:"atk1"},
  {n:"能吃苦",     d:"HP 上限 +2",                       k:"hp2"},
  {n:"会安静",     d:"潜行时队友也受益",                 k:""},
  {n:"记仇",       d:"对伤害过你的人，攻击 +1",          k:""},
  {n:"有人等你",   d:"短休额外回 2 HP",                  k:"rest"},
  {n:"不怕死",     d:"濒死判定 DC 12 → 8",               k:"fearless"}
];

const PLACES = {
  seran:{region:"north", name:"瑟兰", sub:"第七灯", danger:0, lamp:3, x:320, y:520,
    desc:"城墙是石头和旧船板拼的。灯在塔顶，只剩三成，颜色淡得像黄昏被人兑了水。街上的人不太说话，但会看你。",
    acts:[
      {t:"找瞎眼守灯人恩伯", k:"talk", n:"恩伯"},
      {t:"问孩子舒要地图", k:"talk", n:"舒"},
      {t:"去灰市客塔奇那儿", k:"talk", n:"塔奇"},
      {t:"看灯（补灯三选一）", k:"lamp"}
    ]},
  ashfield:{region:"north", name:"灰原", sub:"无灯区", danger:4, x:452, y:214,
    desc:"一片白。不是雪，是灰落得太厚。走进去要绑绳子，出来要数人数——不是怕走散，是怕有人已经不记得自己为什么要走。",
    acts:[
      {t:"绑绳子进去（慢，稳）", k:"explore", safe:true},
      {t:"直接穿过去（快，抗灰劣势）", k:"explore", risky:true},
      {t:"找追迹者珂带路", k:"talk", n:"珂"}
    ]},
  pass:{region:"north", name:"断桥谷", sub:"关隘", danger:2, x:470, y:388,
    desc:"谷口的风一直在响，像有人在很远的地方拖铁链。桥只剩一半，另一半在谷底，长满了灰。",
    acts:[
      {t:"试着修桥（缺材料）", k:"bridge"},
      {t:"从桥架爬过去", k:"explore", risky:true},
      {t:"问问巡逻队", k:"talk", n:"索兰"}
    ]},
  sea:{region:"tide", name:"黑潮岸", sub:"退潮才露", danger:4, x:140, y:592,
    desc:"海是灰的。退潮时露出铁一样的旧世界残骸，长得不像现在任何东西。",
    acts:[
      {t:"退潮时下去捡", k:"explore", risky:true},
      {t:"看远处那根柱子", k:"pillar"},
      {t:"把残骸砸成粉（炼灯油）", k:"oil"}
    ]}
};

/* ===== 五域：新增 37 处地点 ===== */
const MORE_PLACES = {
  /* 北境 */
  ghostpost:{region:"north", name:"灰哨", sub:"北境最北", danger:2, x:250, y:120,
    desc:"三个人守着。其中两个已经记不清自己为什么来，但每天照旧上哨。",
    acts:[{t:"问路", k:"talk", n:"老瘸"},{t:"借宿", k:"sleep"},{t:"看哨站的墙", k:"explore"}]},
  oldminetown:{region:"north", name:"旧矿镇", sub:"废了一百年", danger:3, x:200, y:250,
    desc:"房子还在，人不在。桌上摆着碗，碗里是灰。",
    acts:[{t:"搜屋", k:"explore"},{t:"下旧矿", k:"oil"},{t:"过夜", k:"sleep"}]},
  dumbbeach:{region:"north", name:"哑灰滩", sub:"悬在半空的灰", danger:4, x:520, y:150,
    desc:"一层一层的哑灰悬着。穿过去喊人，对面听不见。",
    acts:[{t:"穿过去", k:"explore", risky:true},{t:"绕行", k:"explore", safe:true},{t:"听哑者的", k:"talk", n:"哑者"}]},
  relay7:{region:"north", name:"七号驿站", sub:"换班人歇脚处", danger:1, x:400, y:450,
    desc:"墙上有五十年的刻痕，每一道是一个人。",
    acts:[{t:"读刻痕", k:"explore"},{t:"歇脚", k:"sleep"},{t:"找守夜人", k:"talk", n:"七号驿站的守夜人"}]},
  iseran:{region:"north", name:"伊瑟兰的工作间", sub:"锁着的门", danger:2, x:360, y:580,
    desc:"就在瑟兰城墙外。门上有一个不是锁的东西。",
    acts:[{t:"开锁（难）", k:"explore", risky:true},{t:"找钥匙", k:"talk", n:"伊瑟兰的后人"},{t:"看门上的字", k:"explore"}]},

  /* 旧都平原 */
  carlon:{region:"oldcap", name:"旧都 卡尔隆", sub:"灯最亮", danger:2, x:600, y:120,
    desc:"全城没有影子，光从四个方向来。街上有人走，很有秩序，一件事都不做。",
    acts:[{t:"找索兰", k:"talk", n:"索兰"},{t:"上钟楼", k:"talk", n:"钟"},{t:"逛文书街", k:"talk", n:"代笔人"},{t:"看灯", k:"lamp"}]},
  treasury:{region:"oldcap", name:"账房塔", sub:"没有窗", danger:2, x:680, y:200,
    desc:"塔里的人一辈子不下楼。墙里全是账。",
    acts:[{t:"查账", k:"explore"},{t:"见主事卡尔", k:"talk", n:"卡尔"},{t:"谈配额", k:"explore"}]},
  lampguard:{region:"oldcap", name:"灯卫大营", sub:"六盏灯的守备", danger:3, x:540, y:210,
    desc:"营里比城里干净，也比城里冷。",
    acts:[{t:"投军", k:"explore"},{t:"被盘问", k:"talk", n:"索兰"},{t:"借兵", k:"explore"}]},
  oldpalace:{region:"oldcap", name:"旧王宫", sub:"只剩仪式", danger:1, x:620, y:60,
    desc:"地毯比外面的街还旧。王座后面挂着一幅画，画的是九个灯。",
    acts:[{t:"觐见", k:"talk", n:"艾德兰四世"},{t:"走旧地道", k:"explore", risky:true},{t:"看那幅画", k:"explore"}]},
  temple:{region:"oldcap", name:"灯教大殿", sub:"灯为神赐", danger:2, x:700, y:60,
    desc:"大殿地下的墓室里，葬的是造灯的人。",
    acts:[{t:"听布道", k:"explore"},{t:"求赦免", k:"talk", n:"薇"},{t:"辩论", k:"explore", risky:true}]},
  belltower:{region:"oldcap", name:"钟楼", sub:"会说话的钟", danger:1, x:740, y:150,
    desc:"钟很大，钟声能传全城。它说它自己也在名单上。",
    acts:[{t:"问钟（要付一段记忆）", k:"talk", n:"钟"},{t:"敲钟", k:"explore"},{t:"修钟", k:"explore"}]},
  scribestreet:{region:"oldcap", name:"文书街", sub:"代写、代记、代忘", danger:1, x:660, y:300,
    desc:"这条街上没有人用真名。",
    acts:[{t:"雇人代忘", k:"talk", n:"代笔人"},{t:"办假证明", k:"explore"},{t:"查旧文书", k:"explore"}]},
  graymarket:{region:"oldcap", name:"灰市", sub:"白天不营业", danger:4, x:560, y:320,
    desc:"卖记忆，也卖忘记。每交易一次，无面商人的钟就往前走一格。",
    acts:[{t:"买卖记忆", k:"talk", n:"塔奇"},{t:"打听消息", k:"explore"},{t:"找无面商人", k:"explore", risky:true}]},
  namelessgraves:{region:"oldcap", name:"无主墓", sub:"断代的空坟", danger:2, x:480, y:280,
    desc:"没有名字，也没有人拜。只有一座坟是新的。",
    acts:[{t:"看那新坟", k:"explore"},{t:"找守墓人", k:"talk", n:"守墓人"},{t:"借一个死人的名字", k:"explore", risky:true}]},

  /* 盐下 */
  saltmines:{region:"salt", name:"盐下矿", sub:"灯油主矿", danger:3, x:240, y:360,
    desc:"越往下越热。坑道里能听见敲墙声，节奏很稳，像在数。",
    acts:[{t:"下矿", k:"explore"},{t:"挖油", k:"oil"},{t:"听敲墙", k:"explore"}]},
  shaft3:{region:"salt", name:"三号竖井", sub:"压死过四十个人", danger:5, x:160, y:420,
    desc:"塌过，从此没人下那层。井壁上有新的刻字。",
    acts:[{t:"下去（极难）", k:"explore", risky:true},{t:"问幸存者", k:"talk", n:"三号竖井的幸存者"},{t:"从上面吊物资", k:"explore"}]},
  tunnelcity:{region:"salt", name:"坑道城", sub:"矿工住的地方", danger:2, x:180, y:480,
    desc:"常年不见天。城里的天花板比地面高不了多少。",
    acts:[{t:"住店", k:"sleep"},{t:"找接生婆", k:"talk", n:"接生婆"},{t:"招人", k:"explore"}]},
  saltlake:{region:"salt", name:"盐湖", sub:"湖底有东西", danger:4, x:280, y:460,
    desc:"水是咸的。湖面倒映出来的不是天花板。",
    acts:[{t:"潜水", k:"explore", risky:true},{t:"取盐", k:"salt"},{t:"看湖面", k:"explore"}]},
  wormroad:{region:"salt", name:"蠕道", sub:"通向旧都地下", danger:4, x:330, y:420,
    desc:"被蠕虫挖空的通道。不能点灯，会引来。",
    acts:[{t:"穿行", k:"explore", risky:true},{t:"猎蠕", k:"explore"},{t:"布陷阱", k:"explore", safe:true}]},
  oilworks:{region:"salt", name:"烧油厂", sub:"气味能让人晕", danger:2, x:220, y:300,
    desc:"老师傅说，三百年前那炉油一直没有灭。",
    acts:[{t:"看炉底", k:"explore"},{t:"学炼油", k:"talk", n:"烧油厂的老师傅"},{t:"买油", k:"oil"}]},
  symbolwall:{region:"salt", name:"刻符墙", sub:"断代的符号", danger:2, x:300, y:340,
    desc:"两个符号在墙上重复了上千次。正面讲到一半，背面是空的。",
    acts:[{t:"拓印", k:"explore"},{t:"解读（难）", k:"explore", risky:true},{t:"数一数", k:"explore", safe:true}]},

  /* 绿帷 */
  greenveil:{region:"green", name:"绿帷林", sub:"灰进不来", danger:2, x:760, y:430,
    desc:"树会记住人。灰到林边就停住，像碰到一堵看不见的墙。",
    acts:[{t:"问树", k:"tree"},{t:"刻名字", k:"explore"},{t:"睡一夜", k:"sleep", free:true}]},
  treeheart:{region:"green", name:"树心", sub:"最老的一棵", danger:3, x:840, y:380,
    desc:"树干上刻满了名字，最底下那圈是断代前的文字。",
    acts:[{t:"问树心（要付代价）", k:"tree"},{t:"找看守", k:"talk", n:"树心的看守"},{t:"看最底下那圈", k:"explore"}]},
  lampless:{region:"green", name:"无灯营地", sub:"夜里没有光", danger:2, x:700, y:520,
    desc:"不靠灯活的人住的地方。他们的孩子没有见过灯。",
    acts:[{t:"投宿", k:"sleep", free:true},{t:"见首领", k:"talk", n:"无灯之民的首领"},{t:"看他们怎么活", k:"explore"}]},
  hunterpath:{region:"green", name:"猎径", sub:"只有他们认得", danger:3, x:880, y:470,
    desc:"径上有一串脚印，比人小。",
    acts:[{t:"走猎径", k:"explore", safe:true},{t:"找向导", k:"talk", n:"猎径向导"},{t:"设伏", k:"explore"}]},
  carvingtree:{region:"green", name:"刻树", sub:"名字刻上去就拿不走", danger:1, x:800, y:530,
    desc:"树上刻着一个还在世的、你认识的人的名字。",
    acts:[{t:"刻自己的名字", k:"explore"},{t:"找旧名", k:"explore"},{t:"抹名", k:"explore", risky:true}]},
  emptyplace:{region:"green", name:"空地名", sub:"地图上没有", danger:2, x:900, y:560,
    desc:"地图上没有名字，但林子里有房子。家具是为七个人摆的，只有一个人住。",
    acts:[{t:"进屋", k:"explore"},{t:"找住户", k:"talk", n:"空地名的住户"},{t:"住下", k:"sleep", free:true}]},

  /* 黑潮 */
  blackshore:{region:"tide", name:"黑潮岸", sub:"退潮才露", danger:4, x:140, y:590,
    desc:"海是灰的。退潮时露出铁一样的旧世界残骸。",
    acts:[{t:"捡残骸", k:"explore", risky:true},{t:"砸成粉炼油", k:"oil"},{t:"等潮", k:"explore", safe:true}]},
  salvage:{region:"tide", name:"打捞村", sub:"手指都是黑的", danger:3, x:90, y:520,
    desc:"村里有个空屋子，屋主出海没回来七年了。",
    acts:[{t:"借住", k:"sleep"},{t:"雇打捞队", k:"talk", n:"铁指"},{t:"看空屋子", k:"explore"}]},
  ironpillar:{region:"tide", name:"铁柱", sub:"刻着数目字", danger:3, x:60, y:620,
    desc:"柱子比退潮线还高，说明它一直在长。",
    acts:[{t:"数柱子", k:"pillar"},{t:"攀上去", k:"explore", risky:true},{t:"找守柱人", k:"talk", n:"守柱人"}]},
  shipgraveyard:{region:"tide", name:"沉船坟", sub:"几十条船", danger:4, x:180, y:640,
    desc:"其中一条船是新搁浅的，船上还有热的东西。",
    acts:[{t:"搜船", k:"explore", risky:true},{t:"找路", k:"explore", safe:true},{t:"看新搁浅那条", k:"explore"}]},
  tidecave:{region:"tide", name:"潮洞", sub:"涨潮才进得去", danger:5, x:220, y:660,
    desc:"洞壁上有画，画的是九盏灯。",
    acts:[{t:"进洞（限时）", k:"explore", risky:true},{t:"找潜水者", k:"talk", n:"潮洞的潜水者"},{t:"看壁画", k:"explore"}]},
  oldport:{region:"tide", name:"旧世界港", sub:"自己还在动", danger:4, x:100, y:430,
    desc:"没人开，但机械自己在装卸。货单上写着一个还没到的日期。",
    acts:[{t:"看货单", k:"explore"},{t:"找机械师", k:"talk", n:"机械师"},{t:"用那台机器", k:"explore", risky:true}]},
  farshore:{region:"tide", name:"海的另一边", sub:"没人去过", danger:6, x:40, y:400,
    desc:"对岸有灯。亮的时间和你这盏同步。",
    acts:[{t:"出海", k:"explore", risky:true},{t:"看对岸", k:"explore", safe:true},{t:"找回来的人", k:"talk", n:"海那边回来的人"}]}
};

Object.assign(PLACES, MORE_PLACES);

const REGIONS = [
  {id:"north", name:"北境",     entry:"seran",       d:"灰最重，灯最少"},
  {id:"oldcap",name:"旧都平原", entry:"carlon",      d:"灯最亮，权力最集中"},
  {id:"salt",  name:"盐下",     entry:"saltmines",   d:"地下，热，产灯油"},
  {id:"green", name:"绿帷",     entry:"greenveil",   d:"灰进不去的森林"},
  {id:"tide",  name:"黑潮",     entry:"blackshore",  d:"海岸，退潮才露"}
];

function regionOf(key){ return (PLACES[key] || {}).region || "north"; }
function placesIn(rid){ return Object.entries(PLACES).filter(([k, p]) => (p.region || "north") === rid); }

Object.assign(PLACES, {
  gallery:{region:"north", name:"废画廊", sub:"灰里的一排窗", danger:3, x:180, y:180,
    desc:"一栋没人住的旧屋，墙上还挂着画。画里的人都背对着你。",
    acts:[{t:"看画", k:"explore"},{t:"搜屋子", k:"explore"},{t:"过夜", k:"sleep"}]},
  underbridge:{region:"north", name:"桥下", sub:"谷底那半截", danger:4, x:470, y:470,
    desc:"断桥的另一半落在谷底，长满了灰。桥面上有新的脚印。",
    acts:[{t:"下到谷底", k:"explore", risky:true},{t:"看脚印", k:"explore"},{t:"找坠物", k:"explore", safe:true}]},
  catacomb:{region:"oldcap", name:"地下墓室", sub:"葬着造灯的人", danger:4, x:640, y:360,
    desc:"灯教大殿下面。石棺上刻着一句话：'灯不该是人做的。'",
    acts:[{t:"看石棺", k:"explore"},{t:"找那行字的下半句", k:"explore", risky:true},{t:"带走一件陪葬", k:"explore", risky:true}]},
  seventh:{region:"salt", name:"第七层", sub:"最下面", danger:6, x:120, y:300,
    desc:"坑道到这里不再往下。墙上有东西在呼吸，很慢。",
    acts:[{t:"贴墙听", k:"explore", risky:true},{t:"凿开一道口", k:"explore", risky:true},{t:"退回去", k:"explore", safe:true}]}
});

Object.assign(PLACES, {
  fogcamp:{region:"north", name:"雾营", sub:"灰里的旧军营", danger:3, x:300, y:80,
    desc:"一顶顶帐篷还在，风一吹都响，但里面没人。",
    acts:[{t:"翻帐篷", k:"explore"},{t:"找军械", k:"explore", risky:true},{t:"在营里睡", k:"sleep"}]},
  saltroad:{region:"north", name:"盐路", sub:"运油的车道", danger:2, x:430, y:300,
    desc:"车辙很深，说明常有车走。但这条路已经三年没有车队了。",
    acts:[{t:"沿路走", k:"explore"},{t:"看车辙", k:"explore"},{t:"等车队", k:"explore", safe:true}]},
  wreck:{region:"tide", name:"搁浅的船", sub:"船还在等", danger:4, x:260, y:560,
    desc:"船舱里有人说话的声音，进去却什么也没有。",
    acts:[{t:"上船", k:"explore"},{t:"听声音", k:"explore", risky:true},{t:"拿船上的东西", k:"explore", risky:true}]}
});

const NPCS = {
  恩伯:{job:"瞎眼守灯人", line:"灯没灭，是我瞎了。", gift:"圣灯术入门", rel:{好:2,警:3,敬:5,奇:1},
    talk:["他伸手摸你的袖口，摸得很慢。","他说：\"你不像来换班的。你像来找东西的。\""]},
  舒:{job:"瑟兰的孩子", line:"你能看见颜色吗？我看不太清了。", gift:"一张手绘地图", rel:{好:3,警:0,敬:1,奇:4},
    talk:["他把一张画在船板上的图塞给你，线条歪得很认真。","他说：\"灰里的路会变。你别照图上走，照我说的走。\""]},
  塔奇:{job:"灰市客", line:"你身上有股新鲜的记性，卖不卖？", gift:"情报", rel:{好:1,警:4,敬:2,奇:3},
    talk:["他闻了闻空气：\"一段记忆，换一桶油。\"","他没等你回答，已经在算你的价钱了。"]},
  珂:{job:"追迹者", line:"别踩那条线。那是我的。", gift:"灰里安全的路", rel:{好:1,警:5,敬:3,奇:1},
    talk:["她把绳子扔给你，一头系在自己腰上。","她说：\"走丢了我不管，绳子断了，我管。\""]},
  索兰:{job:"灯卫队长", line:"第七灯该灭了，账不公平。", gift:"官方通行", rel:{好:0,警:6,敬:2,奇:1},
    talk:["他看你的眼神像在看一笔支出。","他说：\"你喜欢这儿？喜欢是记在账上的。\""]},
  钟:{job:"旧都的钟", line:"我数过所有死掉的人。要不要听？", gift:"真相（真假各半）", rel:{好:0,警:2,敬:4,奇:6},
    talk:["钟声停了，一个很轻的声音从里面出来。","它说：\"你也会被数进去。\"——然后又响了一下，像在笑。"]},
  老图恩:{job:"旧器匠", line:"这玩意儿我修不了。但我能教你怎么拆。", gift:"装备改造", rel:{好:2,警:1,敬:3,奇:2},
    talk:["他把一台旧机器翻过来，指着背面的一行字。","\"这上面写的是名字。\"他说，\"这台机器记得的东西比我们都多。\""]},
  伊索:{job:"制灯匠", line:"灯不是点亮的，是养出来的。", gift:"更省油的灯芯", rel:{好:2,警:2,敬:4,奇:2},
    talk:["他把灯芯捻了捻：\"你们换油，我换芯。\"","\"一次换芯，能省三成油。代价是——\"他没说完。"]},
  无灯之民:{job:"不靠灯活着的人", line:"你们把光当成命。我们当成债。", gift:"灰中的路", rel:{好:1,警:4,敬:2,奇:3},
    talk:["首领是个女人，脸上有灰，眼睛很亮。","她说：\"给我们一个冬天，我们就给你一条灰里的路。\""]},
  阿禾:{job:"带三个孩子逃来的女人", line:"我男人还在灰里，我不能走。", gift:"人口", rel:{好:4,警:1,敬:1,奇:0},
    talk:["她怀里的小孩在咬一块干饼。","她说：\"我不求什么，给个能坐的地方就行。\""]},
  木:{job:"会说灰语的女孩", line:"它们在说话。你们听不见吗？", gift:"灰语", rel:{好:3,警:2,敬:0,奇:6},
    talk:["她侧过头，像在听墙里的东西。","\"它们说，这里以前是个学校。\"她顿了顿，\"学校是什么？\""]},
  灰兽:{job:"有名字的那只", line:"……我……叫……", gift:"关键时刻的同盟", rel:{好:0,警:5,敬:3,奇:5},
    talk:["它没有攻击你。它在努力发出一个音。","那个音像一扇门，开了一条缝又关上。"]}
};

const MONSTERS = [
  {name:"灰犬", hp:8, ac:12, dmg:[1,6], spd:"快", weak:"怕光", note:"群攻，先咬腿"},
  {name:"灰人", hp:15, ac:13, dmg:[1,4], spd:"慢", weak:"打断它的动作会愣一回合", note:"伸手碰到你就抹掉一段记忆"},
  {name:"活灰", hp:30, ac:15, dmg:[1,8], spd:"无形", weak:"银粉", note:"模仿你认识的人"},
  {name:"灯虫", hp:4, ac:14, dmg:[1,2], spd:"极快", weak:"数量少时无威胁", note:"偷灯的油"},
  {name:"旧世界守卫", hp:40, ac:18, dmg:[2,6], spd:"慢", weak:"6 回合后自己停机", note:"守着残骸"},
  {name:"攀灰藤", hp:20, ac:11, dmg:[1,6], spd:"不动", weak:"火", note:"从上方缠住"},
  {name:"影犬", hp:22, ac:14, dmg:[1,8], spd:"快", weak:"白天战力减半", note:"抢你的痕迹"},
  {name:"盐下蠕", hp:35, ac:13, dmg:[1,10], spd:"慢", weak:"盐", note:"敲墙引你往下"},
  {name:"灯卫", hp:28, ac:16, dmg:[1,8], spd:"常", weak:"不离开灯的范围", note:"驱赶抓捕"},
  {name:"蜕灰者", hp:18, ac:12, dmg:[1,6], spd:"慢", weak:"听到自己的名字会停", note:"等你睡着"}
];

const SPELLS = [
  {n:"灼痕", sys:"纹", cost:2, kind:"atk", dmg:[1,6], d:"1d6 火伤"},
  {n:"硬皮", sys:"纹", cost:2, kind:"buff", d:"AC +2，3 回合"},
  {n:"疾行", sys:"纹", cost:1, kind:"buff", d:"这个回合可再动一次"},
  {n:"照路", sys:"圣", cost:0, kind:"heal", dmg:[1,6], d:"回 1d6 HP"},
  {n:"抹", sys:"灰", cost:1, kind:"mem", dmg:[0,0], d:"让目标忘掉最近十分钟（消耗记忆）"},
  {n:"穿灰", sys:"灰", cost:1, kind:"escape", d:"脱离战斗，落地失明一分钟"},
  {n:"借手", sys:"灰", cost:2, kind:"atk", dmg:[2,6], d:"2d6 灰手攻击"},
  {n:"灰语", sys:"灰", cost:1, kind:"info", d:"听懂灰里残留的话"}
];

const WEATHERS = [
  {n:"灰雨", e:"抗灰劣势"}, {n:"无风", e:"声音传得远"}, {n:"冷", e:"精力 -1"},
  {n:"雾", e:"察觉劣势"}, {n:"灯潮", e:"圣灯术 +1"}, {n:"静", e:"无遭遇"}
];

const D100 = [
  [1,20,"无事","这一带很空。除了灰落在石头上的声音，什么都没有。"],
  [21,30,"拾到东西","你在积水边捡到一样还能用的东西。"],
  [31,40,"遇到人","有个人在路边坐着，看见你也没动。"],
  [41,50,"旧世界残纸","半张纸，上面有字，被灰吃掉了一半。"],
  [51,58,"天气突变","天色沉下来，风换了方向。"],
  [59,66,"有人提起你的名字","一个你没见过的人，准确叫出了你的名字。"],
  [67,74,"灰的异常","地上的灰开始动了——很慢，但确实在动。"],
  [75,82,"灯出问题","远处传来一声闷响，像灯芯烧断。"],
  [83,88,"记忆发作","你忽然想起五段记忆里的某一段，清晰得不正常。"],
  [89,94,"旧都的人到了","两个穿旧都服色的人，在问路。"],
  [95,98,"搞不懂的东西","你看见一样东西，你确定它不该在这里。"],
  [99,100,"必须决定","有件事，你必须当场决定。"]
];

const ACTS = [
  {id:1, name:"第一幕 · 半枯的灯", q:"补齐第七灯，还是准备走。"},
  {id:2, name:"第二幕 · 断桥", q:"修桥、绕路，还是放弃内地。"},
  {id:3, name:"第三幕 · 旧都的账", q:"站灯、站人，还是站自己。"},
  {id:4, name:"第四幕 · 盐下", q:"那个还没被吃完的人，你怎么办。"},
  {id:5, name:"第五幕 · 第七盏", q:"灯与人的最后一份账。"}
];


const VOWS = [
  {n:"我不吃灰里的东西", d:"抗灰检定 +2（永久）", k:"ash",    breach:"全部抗灰优势消失，灰裔不再信任你"},
  {n:"我会把这个人送到", d:"一次自动成功的救援",   k:"rescue", breach:"人死了，你要背一段记忆债"},
  {n:"我不说假话",       d:"说服 +3",              k:"talk",   breach:"说谎一次，所有人对你好感 −2"},
  {n:"我替他死",         d:"同伴免死一次",         k:"die",    breach:"你必须真的濒死一次"},
  {n:"我不用灰术",       d:"圣灯术 +2，灯教认可",  k:"holy",   breach:"用一次灰术，圣灯术永久失效"}
];


/* ===== 同伴：加入条件、战斗技能、离开条件 ===== */
const COMPANIONS = {
  珂: {
    name: "珂", joinedFlag: "ke_joined", 身份: "追迹者",
    skill: "循迹", desc: "在灰里也不会走丢",
    combat: "指路", combatDesc: "本回合你的攻击获得优势（掷两次取高）",
    joinFlag: "asked_third",     // 灰原里问过"第三个人"之后她愿意跟
    leaveFlag: "let_her_go",
    line: "别踩那条线。那是我的。"
  },
  舒: {
    name: "舒", joinedFlag: "shu_joined", 身份: "瑟兰的孩子",
    skill: "看见灯", desc: "能看出灯还能撑多久，也能看出人还剩多少",
    combat: "指出弱点", combatDesc: "本回合对敌伤害 +3",
    joinFlag: "carved_shu",      // 在刻树上刻了他的名字
    leaveFlag: "",
    line: "你能看见颜色吗？我看不太清了。"
  },
  木: {
    name: "木", joinedFlag: "mu_joined", 身份: "会说灰语的女孩",
    skill: "灰语", desc: "听得懂灰里残留的话",
    combat: "说一句话", combatDesc: "让一个敌人停一回合",
    joinFlag: "spoke_child_name", // 在坑道城念出那个没名字的孩子的名字
    leaveFlag: "",
    line: "它们在说话。你们听不见吗？"
  }
};
