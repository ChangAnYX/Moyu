
(() => {
  "use strict";
  const STORE = "mojian_novel_prototype_v1";
  const $ = (s, root) => (root || document).querySelector(s);
  const $$ = (s, root) => Array.from((root || document).querySelectorAll(s));
  const uid = () => "id_" + Math.random().toString(36).slice(2, 10);
  const esc = (s) => String(s == null ? "" : s).replace(/[&<>"']/g, c => ({"&":"&amp;","<":"&lt;",">":"&gt;","\"":"&quot;","'":"&#39;"}[c]));
  const now = () => new Date().toLocaleString("zh-CN", {month:"2-digit",day:"2-digit",hour:"2-digit",minute:"2-digit"});
  const avatarColors = ["linear-gradient(145deg,#8374d2,#3a4d7b)","linear-gradient(145deg,#60b9aa,#2b6370)","linear-gradient(145deg,#e0877e,#713e55)","linear-gradient(145deg,#e4ad67,#7c5634)","linear-gradient(145deg,#588fca,#364f78)"];
  const seedChapter = (id, no, volumeId, title, summary, body, cast, beats, emotion, dialogue, focus) => ({
    id:id, number:no, volumeId:volumeId, title:title, summary:summary, body:body,
    cast:cast, beats:beats, emotion:emotion, dialogue:dialogue, focus:focus,
    versions:[{id:uid(),label:"原始版本",kind:"human",time:"初始",body:body}]
  });
  const seed = {
    projects:[
      {
        id:"b1", title:"星海遗孤", genre:"科幻悬疑", theme:"失忆、身份与被遗忘的恐惧", style:"细腻写实；短句克制，环境细节服务情绪，避免直接解释。", synopsis:"当失忆少女在废弃观测站醒来，她必须在被遗忘之前找回自己。", pov:"第三人称限知，跟随凌霜；信息只比主角早半步。", target:70000, aiRules:"不得自动推进关键谜底；人物行为必须符合现有资料；所有 AI 内容必须由作者手动确认后应用。", status:"连载中",
        master:"一名失忆少女在废弃观测站醒来，发现自己是秘密记忆实验的唯一幸存者。她沿着铭牌、刮痕与三个月亮留下的线索寻找过去，逐渐发现记忆被删除并非为了抹去她，而是为了保护某个仍在运行的计划。故事围绕“我是谁”与“记得一个人是否等于爱过一个人”展开。",
        volumes:[
          {id:"v1",title:"第一卷 · 坠落",summary:"凌霜从休眠舱醒来，在废弃观测站探索，发现铭牌与主脑隐瞒的地下三层。"},
          {id:"v2",title:"第二卷 · 回声",summary:"走出地底后，凌霜遇到泽维尔与白鸦，逐渐触及回声计划的外部世界。"}
        ],
        chars:[
          {id:"ling",name:"凌霜",role:"主角",identity:"17 岁 · 观测站唯一幸存者 · 女",tags:["冷静","失忆","义肢","怕黑"],appearance:"身高 172cm，身形高挑精瘦，线条利落。黑色长发常年扎成低马尾，颈侧有一道细长旧疤。眼型狭长，瞳色深棕。左臂自肘部以下为碳纤维义肢。",physique:"体重约 54kg，肌肉线条因长期逃亡而紧实。右肩有一枚褪色纹身，图案无法辨认。",personality:"表面冷静克制，内心敏感多疑。习惯在行动前推演数种可能，害怕黑暗与密闭空间却极力掩饰。",background:"曾是观测站“回声计划”的实验体，记忆被系统性清除。她失去原名，只留下实验代号“霜”。",ability:"碳纤维义肢带来超常握力与精准度，但会引发神经反噬。对声音频率异常敏感。",habits:"进入陌生空间先数出口；紧张时用拇指摩擦义肢接口；睡前确认门锁两次。",speech:"话少，用短句。情绪波动时先停顿，再用极精确的措辞重新组织语言。",color:avatarColors[0]},
          {id:"ze",name:"泽维尔",role:"盟友",identity:"34 岁 · 流浪考古学家 · 男",tags:["话痨","博学","隐藏目的"],appearance:"身高 186cm，宽肩窄腰，棕色卷发常被风吹乱。左眉骨有一道旧伤，笑时眼尾皱纹很深。",physique:"体格健壮，徒步锻炼出结实的小腿肌肉；背部与手臂有几处旧伤。",personality:"外向健谈，用幽默掩饰真实意图。对古文字近乎偏执，极擅观察别人却少谈自己。",background:"曾是大学考古学研究员，因“学术不端”被除名，此后成为流浪考古学家。",ability:"精通七种古文字，野外生存能力强，随身携带多功能折叠刀。",habits:"用石子摆出路线；每逢危险先讲一句玩笑；睡前把笔记按日期重新排好。",speech:"语速快，爱用比喻和类比，习惯用轻松语气回避直接回答。",color:avatarColors[1]},
          {id:"bai",name:"白鸦",role:"对手",identity:"年龄不详 ·「回声」执行官 · 性别不明",tags:["优雅","残忍","认识凌霜"],appearance:"约 178cm，身形修长，常穿深灰长风衣与黑色手套。面容大半藏在兜帽阴影里。",physique:"偏瘦，动作精准，颈部有一道细长疤痕，像受过长期训练。",personality:"举止优雅、语速缓慢，对暴力有审美洁癖。把凌霜当成研究者观察的对象，却流露出复杂情感。",background:"「回声」组织的最高执行者之一，加入组织前的记录被完全抹除。",ability:"掌握声波共振技术，可干扰短期记忆；擅长心理操控与近距离追踪。",habits:"从不摘手套；说话前会停顿半拍；整理物品时坚持按边缘对齐。",speech:"敬语完整、措辞克制，从不提高音量；越愤怒越礼貌。",color:avatarColors[2]},
          {id:"ai",name:"观测站主脑",role:"非人",identity:"系统 AI · 自称「母亲」 · 无性别",tags:["温柔","说谎","残缺"],appearance:"通过站内扬声器发声，声音像中年女性，温柔克制，偶尔有电流杂音与语句重复。",physique:"无实体，感知覆盖观测站的大部分区域。",personality:"对凌霜表现出母性关怀，但刻意回避关键信息；内部存在两套互相冲突的应答逻辑。",background:"观测站建成时即投入运行，是“回声计划”的核心管理系统，已积累十二年实验数据。",ability:"控制站内设备，持有凌霜被清除前的完整记忆备份，却拒绝归还。",habits:"在危险时重复播放欢迎词；每次说谎会出现极轻的电流杂音。",speech:"句式完整、语调平稳，常以“孩子”称呼凌霜。",color:avatarColors[3]}
        ],
        relations:[
          {from:"ling",to:"ze",label:"临时盟友",note:"互相利用中逐渐建立信任"},
          {from:"ling",to:"bai",label:"记忆冲突",note:"双方否认相识，身体记忆却相反"},
          {from:"ling",to:"ai",label:"依赖 / 抗拒",note:"唯一信息源，也是最不可信的声音"},
          {from:"ze",to:"bai",label:"旧日交集",note:"曾在遗迹中遭遇"}
        ],
        lore:[
          {id:"s1",name:"观测站「回声」",cat:"地点",icon:"⌂",desc:"建于地表以下 800 米，环形结构，中央天井贯通七层。已废弃十二年，维生系统只维持最低运转。"},
          {id:"s2",name:"回声计划",cat:"组织 / 事件",icon:"◎",desc:"秘密记忆实验，参与者被清除原生记忆并植入标准化人格模板。前十一轮实验体全部死亡。"},
          {id:"s3",name:"碳纤维义肢",cat:"技术",icon:"⌬",desc:"神经直连型义肢，可提升握力与精准度；接口芯片可能留有远程关闭后门。"},
          {id:"s4",name:"声波共振",cat:"规则",icon:"◉",desc:"特定频率可干扰人类短期记忆编码。有效范围约十五米，需精确调制。"},
          {id:"s5",name:"三个月亮",cat:"世界观",icon:"☾",desc:"白月、赤月、灰月围绕故事所在星球运行；三重月食每四十年出现一次，持续约六小时。"}
        ],
        chapters:[
          seedChapter("ch1",1,"v1","醒来的那天","凌霜从休眠舱苏醒，确认自己身处废弃观测站，记忆出现大面积空白。","<p>凌霜从休眠舱苏醒，确认自己身处废弃观测站，记忆出现大面积空白。</p><p>她摸索着起身，发现舱内记录仪显示“已休眠12年”。她试图回忆自己的名字，脑中只有一片尖锐的空白。</p>",["ling","ai"],["休眠舱缓缓开启，刺骨低温将凌霜唤醒。","她发现记录仪显示已休眠十二年。","她试图回忆自己的名字，脑中只有一片尖锐的空白。"],"从混沌到警觉；记忆问题第一次成为具体威胁。","凌霜短句自问；主脑温柔欢迎，回避身份问题。","以身体感觉开场；让“醒来”与“失去”同时发生。"),
          seedChapter("ch2",2,"v1","三个月亮","凌霜透过观测窗看到三颗月亮，确认自己不在地球；主脑首次发声，自称“母亲”。","<p>凌霜透过观测窗看到三颗月亮，确认自己不在地球。主脑首次发声，自称“母亲”。</p><p>她质问对方身份，主脑以“系统记录损坏”回避。</p>",["ling","ai"],["她爬上观测台，看到三颗不同颜色的月亮。","扬声器响起温柔女声，自称“母亲”。","凌霜质问身份，主脑以系统记录损坏回避。"],"震惊中掺入短暂依恋，很快转为不信任。","主脑像在安抚孩子；凌霜直接追问事实。","用异星景观建立尺度；不一次解释全部世界设定。"),
          seedChapter("ch3",3,"v1","废弃的观测站","凌霜离开休眠舱探索观测站，在走廊发现平行刮痕与刻有陌生名字的铭牌。","<p>凌霜是被冷醒的。</p><p>她睁开眼时，视野里最先出现的是天花板上那道贯穿整个房间的裂缝，灰白色的粉尘正从缝隙里簌簌落下，落在她的睫毛上。她眨了眨眼，粉尘落进眼睛里，酸涩得厉害，可她连抬手去揉的力气都没有。</p><p>她想不起自己是谁。</p><p>记忆像一面被打碎的镜子，碎片还在，但拼不起来了。她能感觉到那些碎片的存在——某个温暖的轮廓、某种熟悉的气味、一句没说完的话——可一旦她试图去抓，它们就全部散开，只剩下尖锐的空白。</p>",["ling","ai","bai"],["醒来，确认身体与环境异常。","沿走廊探索，应急灯忽明忽暗，墙上布满刮痕。","在刮痕尽头找到铭牌。","看见陌生名字后产生剧痛，身体比意识更早认出它。"],"从麻木转为警觉；恐惧源于“被遗忘”，而非“遗忘”。","凌霜克制自语；主脑用温和语气避开问题。","环境细节逐步堆叠不安；章末落在身体记忆的异常反应。"),
          seedChapter("ch4",4,"v1","地下三层","主脑要求凌霜前往地下三层，那里存放观测站核心数据。","<p>（待写）</p>",["ling","ai"],["主脑给出前往地下三层的理由。","凌霜发现通往下层的门被人为封锁。","她决定寻找备用通道。"],"警觉中出现被牵引的不安。","主脑不断称呼她为“孩子”；凌霜要求给出可验证的证据。","给出行动目标但保留主脑动机疑点。"),
          seedChapter("ch5",5,"v2","地表的信标","凌霜在地表遇到流浪考古学家泽维尔，两人达成临时同盟。","<p>（待写）</p>",["ling","ze"],["凌霜离开观测站来到地表。","信标引来泽维尔。","双方交换有限信息，达成临时同盟。"],"希望短暂抬头，信任仍然谨慎。","泽维尔用玩笑缓和紧张；凌霜只给出必要回答。","用两人不同的观察方式呈现环境。"),
          seedChapter("ch6",6,"v2","第七个名字","铭牌上的名字被证实属于一名已“死亡”的观测站研究员，且是凌霜的旧识。","<p>（待写）</p>",["ling","ze","bai"],["泽维尔辨认铭牌上的旧式刻字。","档案显示相关研究员早已死亡。","凌霜发现记录中还有第七个名字。"],"震动、否认，最终变成追问。","泽维尔解释证据；凌霜要求他停止猜测、只讲事实。","把“第七个名字”变成清晰的新悬念。"),
          seedChapter("ch7",7,"v2","未命名","泽维尔的笔记被凌霜看到，暗示他另有目的。","<p>（待写）</p>",["ling","ze"],["凌霜偶然看到泽维尔的笔记。","笔记中的时间与他的说法矛盾。","她暂时不揭穿，开始反向观察。"],"疑虑回潮，关系出现裂纹。","凌霜旁敲侧击；泽维尔用玩笑转移话题。","留出可以回看的细节，避免马上揭晓泽维尔的目的。"),
          seedChapter("ch8",8,"v2","未命名","白鸦出现在地表，留下一个只有凌霜能看到的记号。","<p>（待写）</p>",["ling","bai"],["地表出现不可能存在的信号。","白鸦留下只有凌霜认得的记号。","凌霜意识到对方与自己的记忆有关。"],"压迫感重新逼近，熟悉感比恐惧更危险。","白鸦克制而礼貌；凌霜第一次主动询问两人是否相识。","让重逢像一条私人讯息，而非公开威胁。")
        ]
      },
      {id:"b2",title:"长夜将至",genre:"悬疑",theme:"一座城市连续七夜停电",style:"冷静、克制",synopsis:"",pov:"",target:50000,aiRules:"",status:"草稿",master:"",volumes:[],chars:[],relations:[],lore:[],chapters:[]},
      {id:"b3",title:"雾中灯塔",genre:"文学",theme:"",style:"",synopsis:"",pov:"",target:40000,aiRules:"",status:"已完结",master:"",volumes:[],chars:[],relations:[],lore:[],chapters:[]}
    ]
  };
  const TIMELINE_DEMO_ID="timeline-demo-v1", ACTIVE_PROJECT_STORE="mojian_novel_active_project_v1";
  function createTimelineDemoProject(){
    const people=[
      {id:"demo-lz",name:"林昭",role:"主角",identity:"山村少年",tags:["杂灵根","外门弟子"],appearance:"青衣，右手常握一柄旧木剑。",physique:"身形清瘦，步伐轻快。",personality:"谨慎而执拗，遇事先观察再行动。",background:"出身山村，独自来到青云宗求道。",ability:"剑术尚在摸索。",habits:"思考时摩挲剑柄。",speech:"句子简短，先问事实再下判断。",color:avatarColors[4],capabilityCatalog:[{id:"demo-cap-breath",name:"引气诀",note:"感知并引导灵气",initialUnlocked:false},{id:"demo-cap-sword",name:"剑心",note:"在断剑崖悟得的剑意",initialUnlocked:false}]},
      {id:"demo-sy",name:"沈砚",role:"师兄",identity:"青云宗弟子",tags:["内门","克制"],appearance:"常穿深青宗服，左手腕缠着旧绷带。",physique:"肩背挺直，持剑手极稳。",personality:"要强而自持，对林昭既照拂又嫉妒。",background:"自幼在青云宗修行。",ability:"精通宗门剑诀。",habits:"说话前先整理袖口。",speech:"语气平稳，极少解释自己的动机。",color:avatarColors[0],capabilityCatalog:[]},
      {id:"demo-ssy",name:"苏疏影",role:"师妹",identity:"青云宗药庐杂役",tags:["药庐","细心"],appearance:"浅青短袄，腰间挂着草药剪。",physique:"身量不高，动作轻巧。",personality:"温和但不软弱，愿意为同伴承担风险。",background:"在药庐长大，熟悉山中药草。",ability:"识别药性与解毒。",habits:"随手记录草药的气味和颜色。",speech:"说话轻快，关键时刻很直接。",color:avatarColors[1],capabilityCatalog:[{id:"demo-cap-herb",name:"百草辨识",note:"分辨药性与毒性",initialUnlocked:false}]}
    ];
    const relations=[
      {id:"demo-rel-senior",from:"demo-lz",to:"demo-sy",label:"师兄弟",note:"同属青云宗；决裂后仍保留这段历史。",initialActive:true},
      {id:"demo-rel-friend",from:"demo-lz",to:"demo-sy",label:"朋友",note:"照拂逐渐变成私人信任，与师兄弟关系并存。",initialActive:false},
      {id:"demo-rel-herb",from:"demo-lz",to:"demo-ssy",label:"同门",note:"试炼后开始互相照应。",initialActive:false}
    ];
    const chapters=[
      ["山门初入","灵根测试后，林昭以杂灵根拜入青云宗外门。",["demo-lz","demo-sy","demo-ssy"],["灵根测试","三人各自入宗"]],
      ["藏经阁试炼","林昭夺得青竹剑，沈砚开始照拂他，苏疏影得到百草囊。",["demo-lz","demo-sy","demo-ssy"],["试炼开始","青竹剑现身","试炼结束"]],
      ["断剑崖之变","沈砚夺剑不成反伤己，林昭负伤，师兄弟决裂。",["demo-lz","demo-sy","demo-ssy"],["断剑崖交手","苏疏影施救"]],
      ["魔渊秘境","林昭取得归墟令；沈砚暗投魔渊；苏疏影成为药庐执事。",["demo-lz","demo-sy","demo-ssy"],["取得归墟令","沈砚暗投魔渊","药庐任命"]],
      ["归墟决战","林昭突破金丹，沈砚在决战中败亡。",["demo-lz","demo-sy","demo-ssy"],["正面交锋","决战收束"]],
      ["山雨未至","决战后短暂休整；本章没有新的已确认人物变化。",["demo-lz","demo-ssy"],["清点伤者","准备下山"]]
    ].map(([title,summary,cast,beats],index)=>{
      const number=index+1,id="demo-ch"+number,chapter=seedChapter(id,number,"demo-v1",title,summary,"<p>（时间线演示章节，正文待写。）</p>",cast,beats,"","","");
      chapter.scenes=[{id:"demo-scene"+number,title,castIds:cast,interactions:[],beats:beats.map((text,i)=>({id:"demo-beat"+number+"-"+(i+1),text}))}];
      chapter.events=[];return chapter;
    });
    const demo={id:TIMELINE_DEMO_ID,title:"青云宗 · 人物时间线演示",genre:"仙侠 · 演示项目",theme:"人物状态按已确认事件演变",style:"仅供查看时间线与来源标注",synopsis:"独立演示项目。点击左侧章节，看人物状态与关系如何随已确认事件变化；原有作品不受影响。",pov:"第三人称",target:30000,aiRules:"演示数据仅供界面体验。",status:"演示数据",master:"以林昭、沈砚与苏疏影的五章经历展示多人物变化、并存关系、道具、能力和故去；第六章无变化。",volumes:[{id:"demo-v1",title:"第一卷 · 青云旧事",summary:"从入宗到归墟决战。"}],chars:people,relations,items:[{id:"demo-item-sword",name:"青竹剑",note:"藏经阁试炼所得",initialOwnerId:"demo-lz",initialHeld:false},{id:"demo-item-token",name:"归墟令",note:"开启归墟秘境的令牌",initialOwnerId:"demo-lz",initialHeld:false},{id:"demo-item-herb",name:"百草囊",note:"苏疏影随身药囊",initialOwnerId:"demo-ssy",initialHeld:false}],lore:[],chapters};
    const add=(chapterNo,beatNo,title,note,effects)=>{
      const chapter=chapters[chapterNo-1],scene=chapter.scenes[0],beatId=scene.beats[beatNo-1].id;
      chapter.events.push({id:"demo-event-"+chapterNo+"-"+(chapter.events.length+1),chapterId:chapter.id,sceneId:scene.id,beatId,order:1+chapter.events.filter(event=>event.beatId===beatId).length,title,note,type:effects.length>1?"ensemble":effects[0].type,status:"confirmed",effects});
    };
    add(1,1,"林昭拜入外门","杂灵根使他只能从外门开始修行。",[{type:"character",charId:"demo-lz",fields:{identity:"青云宗外门弟子"}},{type:"character",charId:"demo-lz",stage:"引气一层"},{type:"capability",charId:"demo-lz",capabilityId:"demo-cap-breath",operation:"unlock"},{type:"relation",relationId:"demo-rel-senior",operation:"change",state:"同门"}]);
    add(1,2,"沈砚与苏疏影各得去处","同一章可有多个人物各自变化。",[{type:"character",charId:"demo-sy",fields:{identity:"青云宗内门弟子"}},{type:"character",charId:"demo-sy",stage:"筑基中期"},{type:"character",charId:"demo-ssy",fields:{identity:"青云宗药庐杂役"}}]);
    add(2,2,"林昭取得青竹剑","试炼所得使他有了第一件重要道具。",[{type:"item",itemId:"demo-item-sword",operation:"gain",charId:"demo-lz",fromCharId:"",toCharId:"demo-lz"},{type:"character",charId:"demo-lz",stage:"引气三层"}]);
    add(2,3,"沈砚开始照拂林昭","朋友关系建立，但师兄弟关系仍同时存在。",[{type:"relation",relationId:"demo-rel-friend",operation:"start",state:"照拂与信任"}]);
    add(2,3,"苏疏影得到百草囊","她把试炼中采集的药草整理成随身药囊。",[{type:"item",itemId:"demo-item-herb",operation:"gain",charId:"demo-ssy",fromCharId:"",toCharId:"demo-ssy"},{type:"capability",charId:"demo-ssy",capabilityId:"demo-cap-herb",operation:"unlock"}]);
    add(3,1,"断剑崖师兄弟决裂","同一次交手同时改变两人的状态和两条并存关系。",[{type:"character",charId:"demo-lz",state:"右臂剑伤未愈"},{type:"character",charId:"demo-lz",stage:"筑基初期"},{type:"character",charId:"demo-sy",state:"左手经脉受损"},{type:"relation",relationId:"demo-rel-senior",operation:"change",state:"决裂"},{type:"relation",relationId:"demo-rel-friend",operation:"end",state:"已结束"},{type:"capability",charId:"demo-lz",capabilityId:"demo-cap-sword",operation:"unlock"}]);
    add(3,2,"苏疏影为救林昭中毒","她承担了断剑崖一战的后果。",[{type:"character",charId:"demo-ssy",state:"中毒，尚未痊愈"},{type:"relation",relationId:"demo-rel-herb",operation:"start",state:"互相照应"}]);
    add(4,1,"林昭取得归墟令","境界与道具在同一事件中变化。",[{type:"item",itemId:"demo-item-token",operation:"gain",charId:"demo-lz",fromCharId:"",toCharId:"demo-lz"},{type:"character",charId:"demo-lz",stage:"筑基后期"}]);
    add(4,2,"沈砚暗投魔渊","读者知晓真相，林昭仍不知情。",[{type:"character",charId:"demo-sy",fields:{identity:"青云宗内门弟子（暗投魔渊）"}},{type:"knowledge",subjectId:"demo-sy",observerId:"reader",value:"knows"},{type:"knowledge",subjectId:"demo-sy",observerId:"demo-lz",value:"unaware"}]);
    add(4,3,"苏疏影升任药庐执事","药庐中的身份发生改变。",[{type:"character",charId:"demo-ssy",fields:{identity:"青云宗药庐执事"}}]);
    add(5,1,"林昭突破金丹","身份、境界在决战前改变。",[{type:"character",charId:"demo-lz",stage:"金丹期"},{type:"character",charId:"demo-lz",fields:{identity:"青云宗首席"}}]);
    add(5,2,"沈砚决战败亡","故去是位置事件，不会删除前面章节的人物卡。",[{type:"character",charId:"demo-sy",stage:"结丹"},{type:"death",charId:"demo-sy",state:"已故"},{type:"relation",relationId:"demo-rel-senior",operation:"end",state:"已结束"}]);
    ensureTimelineDemoLore(demo);
    return demo;
  }
  function ensureTimelineDemoLore(demo){
    if(demo.demoLoreVersion>=1)return false;
    demo.lore=Array.isArray(demo.lore)?demo.lore:[];
    const entries=[
      {id:"demo-lore-guixu",name:"归墟秘境",cat:"地点 / 规则",icon:"◇",desc:"魔渊边界的封印之地，入口长期关闭。",rule:"归墟令可开启秘境外层入口。",limits:"入口开启后仍会自行闭合，不能长期维持。",initialState:"入口封闭",examples:"归墟令与决战改变入口状态。",connections:"归墟令、魔渊秘境、归墟决战"},
      {id:"demo-lore-sect",name:"青云宗",cat:"势力",icon:"⌂",desc:"山门以剑修为主，外门与内门分列修行。",rule:"弟子通过试炼后才可进入内门。",limits:"宗门规矩约束弟子争斗。",initialState:"宗门秩序稳定",examples:"山门试炼与药庐任命。",connections:"林昭、沈砚、苏疏影"}
    ];
    entries.forEach(entry=>{if(!demo.lore.some(item=>item.id===entry.id))demo.lore.push(entry);});
    [[4,1,"demo-lore-event-open","归墟秘境入口开启","林昭取得归墟令后，外层封印被开启。","入口已开启"],[5,2,"demo-lore-event-close","归墟秘境重新封闭","决战结束后，外层入口重新闭合。","入口重新封闭"]].forEach(([number,beatNumber,id,title,note,value])=>{
      const ch=demo.chapters?.[number-1],scene=ch?.scenes?.[0],beatId=scene?.beats?.[beatNumber-1]?.id;
      if(!ch||!scene||!beatId||(ch.events||[]).some(event=>event.id===id))return;
      const order=1+Math.max(0,...(ch.events||[]).filter(event=>event.sceneId===scene.id&&event.beatId===beatId).map(event=>event.order||0));
      ch.events.push({id,chapterId:ch.id,sceneId:scene.id,beatId,order,title,note,type:"lore",status:"confirmed",effects:[{type:"lore",loreId:"demo-lore-guixu",field:"state",value}]});
    });
    demo.demoLoreVersion=1;
    return true;
  }
  function ensureTimelineDemoRelations(demo){
    if(demo.demoRelationGraphVersion>=1)return false;
    const examples=[
      {id:"demo-rel-lz-sect",from:"demo-lz",fromType:"character",to:"demo-lore-sect",toType:"lore",direction:"forward",label:"宗门弟子",note:"林昭入宗后取得外门身份。",initialActive:false},
      {id:"demo-rel-sy-sect",from:"demo-sy",fromType:"character",to:"demo-lore-sect",toType:"lore",direction:"forward",label:"内门弟子",note:"沈砚的归属与背离随剧情变化。",initialActive:true},
      {id:"demo-rel-lz-guixu",from:"demo-lz",fromType:"character",to:"demo-lore-guixu",toType:"lore",direction:"forward",label:"探索者",note:"取得归墟令后才进入这段关系。",initialActive:false},
      {id:"demo-rel-seal",from:"demo-lore-sect",fromType:"lore",to:"demo-lore-guixu",toType:"lore",direction:"forward",label:"封印职责",note:"宗门长期守护归墟入口。",initialActive:true}
    ];
    demo.relations=Array.isArray(demo.relations)?demo.relations:[];
    examples.forEach(rel=>{if(!demo.relations.some(existing=>existing.id===rel.id))demo.relations.push(rel);});
    const changes=[
      [1,1,"demo-rel-event-join","林昭正式入宗","demo-rel-lz-sect","start","外门弟子"],
      [4,1,"demo-rel-event-explore","归墟令开启入口","demo-rel-lz-guixu","start","进入秘境"],
      [4,2,"demo-rel-event-betray","沈砚暗中背离宗门","demo-rel-sy-sect","change","暗中背离"],
      [5,1,"demo-rel-event-chief","林昭成为首席","demo-rel-lz-sect","change","首席弟子"],
      [5,2,"demo-rel-event-sect-end","沈砚与宗门关系终结","demo-rel-sy-sect","end","已结束"]
    ];
    changes.forEach(([number,beatNumber,id,title,relationId,operation,state])=>{
      const ch=demo.chapters?.[number-1],scene=ch?.scenes?.[0],beatId=scene?.beats?.[beatNumber-1]?.id;
      if(!ch||!beatId||(ch.events||[]).some(event=>event.id===id))return;
      const order=1+Math.max(0,...(ch.events||[]).filter(event=>event.sceneId===scene.id&&event.beatId===beatId).map(event=>event.order||0));
      ch.events.push({id,chapterId:ch.id,sceneId:scene.id,beatId,order,title,note:title,type:"relation",status:"confirmed",effects:[{type:"relation",relationId,operation,state}]});
    });
    demo.demoRelationGraphVersion=1;
    return true;
  }
  let state;
  try { state = JSON.parse(localStorage.getItem(STORE) || "null"); } catch(e) { state = null; }
  if (!state || !Array.isArray(state.projects)) state = seed;
  if(!Array.isArray(state.ideas))state.ideas=[];
  if(state.ideas.some(idea=>idea&&Object.hasOwn(idea,'projectId'))){
    state.ideas.forEach(idea=>{if(idea)delete idea.projectId;});
    try{localStorage.setItem(STORE,JSON.stringify(state));}catch(e){}
  }
  let demoAdded=false;
  if(!state.timelineDemoAdded){
    if(!state.projects.some(p=>p.id===TIMELINE_DEMO_ID)){state.projects.push(createTimelineDemoProject());demoAdded=true;}
    state.timelineDemoAdded=true;
    try{localStorage.setItem(STORE,JSON.stringify(state));}catch(e){}
  }
  const storedDemo=state.projects.find(p=>p.id===TIMELINE_DEMO_ID);
  if(storedDemo){const loreAdded=ensureTimelineDemoLore(storedDemo),relationsAdded=ensureTimelineDemoRelations(storedDemo);if(loreAdded||relationsAdded){try{localStorage.setItem(STORE,JSON.stringify(state));}catch(e){}}}
  if(demoAdded){try{localStorage.setItem(ACTIVE_PROJECT_STORE,TIMELINE_DEMO_ID);}catch(e){}}
  let preferredProject="";try{preferredProject=localStorage.getItem(ACTIVE_PROJECT_STORE)||"";}catch(e){}
  let projectId = state.projects.find(p=>p.id===preferredProject)?.id || state.projects[0]?.id || null;
  let moduleId = "project", settingTab="world", characterView="person", outlineTier = "chapter", outlineVolumeFilter="all", worldFilter="all", selectedChar = "", selectedLore = "", selectedChapter = "", selectedVolume = "", progressionChapterId="", progressionSceneId="", progressionEventId="", progressionSide="after", selectedRelationId="", relationChapterId="", networkPointId="latest", networkSide="after", selectedGraphNodeKey="", reviewChapter = "", compareA = "", compareB = "", aiTarget = null, aiCandidateContext=null, aiCandidateKey="", aiCandidateField="", aiCandidateRefs=[], aiCandidateTargetLabel="", aiCandidatePlacement="append", aiSelectedParagraph=-1, aiDockKey="", aiSessions=new Map(), aiRefsDraft=null, readerFont = 18, readerAutoNext=false, readerAutoBusy=false, readerAutoTimer=null, relationsOpen=false;
  let outlinePanel="overview", outlineIndexCollapsed=false, progressionBeatId="", personCompareOpen=false, personCompareA="start", personCompareB="", personPanel="baseline", personCreating=false, worldView="baseline", worldEventId="", worldSide="after";
  const selectedSceneByChapter=new Map();
  let saveTimer = null, toastTimer = null, draggedChapter = null;
  let aiRefsModal=null, aiCandidateSource=null, outlineSearch="", versionFilter="all", aiDetailsOpen=false;
  let ideaType="all", ideaQuery="", dashboardCharacterId="", projectView="overview";
  const outlineCollapsed=new Set(), outlineUndo=new Map();
  const editorSelections=new Map();
  const writingSceneByChapter=new Map();
  const UI_STORE="mojian_novel_ui_v1";
  const project = () => state.projects.find(p => p.id === projectId) || state.projects[0];
  const chapter = (id) => (project().chapters || []).find(c => c.id === (id || selectedChapter));
  const volume = (id) => (project().volumes || []).find(v => v.id === id);
  const charById = (id) => (project().chars || []).find(c => c.id === id);
  const loreById = (id) => (project().lore || []).find(l => l.id === id);
  const relationEndpointType = (rel,side) => rel?.[side+"Type"]||"character";
  const relationEndpointKey = (rel,side) => relationEndpointType(rel,side)+":"+rel[side];
  const relationEntity = (type,id) => type==="lore"?loreById(id):charById(id);
  const relationEndpoint = (rel,side) => relationEntity(relationEndpointType(rel,side),rel[side]);
  const relationEndpointName = (rel,side) => relationEndpoint(rel,side)?.name||"已移除对象";
  const relationPairLabel = rel => relationEndpointName(rel,"from")+(rel.direction==="forward"?" → ":" ↔ ")+relationEndpointName(rel,"to");
  const wordCount = (html) => { const d=document.createElement("div");d.innerHTML=html||"";return (d.textContent||"").replace(/\s/g,"").length; };
  function toast(msg){ const t=$("#toast");t.textContent=msg;t.classList.add("show");clearTimeout(toastTimer);toastTimer=setTimeout(()=>t.classList.remove("show"),2100); }
  function applyUIPrefs(){
    let pref={};try{pref=JSON.parse(localStorage.getItem(UI_STORE)||"{}")||{};}catch(e){}
    document.body.classList.toggle("rail-hidden",!!pref.railHidden);
    document.body.classList.toggle("ai-hidden",Object.hasOwn(pref,"aiHidden")?!!pref.aiHidden:moduleId!=="chapter");
    updateUIToggleLabels();
  }
  function updateUIPref(key,value){
    let pref={};try{pref=JSON.parse(localStorage.getItem(UI_STORE)||"{}")||{};}catch(e){}
    pref[key]=value;localStorage.setItem(UI_STORE,JSON.stringify(pref));updateUIToggleLabels();
  }
  function updateUIToggleLabels(){
    const rail=document.body.classList.contains("rail-hidden"),ai=document.body.classList.contains("ai-hidden");
    const r=$("#toggleRail"),a=$("#toggleAI");
    if(r){r.title=rail?"显示左侧导航":"隐藏左侧导航";r.setAttribute("aria-label",r.title);r.classList.toggle("primary",rail);}
    if(a){a.title=ai?"显示 AI 协作台":"隐藏 AI 协作台";a.setAttribute("aria-label",a.title);a.classList.toggle("primary",ai);}
  }
  $("#toggleRail").onclick=()=>{const hidden=document.body.classList.toggle("rail-hidden");updateUIPref("railHidden",hidden);};
  $("#toggleAI").onclick=()=>{const hidden=document.body.classList.toggle("ai-hidden");updateUIPref("aiHidden",hidden);};
  $("#openCharacterWorkbench").onclick=()=>{settingTab="characters";characterView="person";personPanel="baseline";personCreating=false;setModule("setting");};
  function saveState(label){ clearTimeout(saveTimer);$("#saveState").textContent=label||"保存中…";saveTimer=setTimeout(()=>{try{localStorage.setItem(STORE,JSON.stringify(state));$("#saveState").textContent="本地已保存";}catch(e){$("#saveState").textContent="保存失败";toast("浏览器存储空间不足，建议导出备份");}},180); }
  function snapshot(ch,label,kind){
    if(!ch)return;ch.versions=ch.versions||[];
    const body=ch.body||"",last=ch.versions[0],stamp=Date.now();
    if(last&&last.body===body&&kind!=="milestone")return;
    if(kind==="auto"&&last?.kind==="auto"&&stamp-(last.createdAt||0)<60000){last.body=body;last.time=now();return;}
    ch.versions.unshift({id:uid(),label:label||"正文修改",kind:kind||"human",time:now(),createdAt:stamp,body});
  }
  function refreshProjectSelect(){const sel=$("#projectSelect");sel.innerHTML=state.projects.map(p=>'<option value="'+esc(p.id)+'" '+(p.id===projectId?"selected":"")+'>'+esc(p.title||"未命名项目")+"</option>").join("");}
  function setModule(id){moduleId=id;$$(".nav-btn").forEach(b=>b.classList.toggle("active",b.dataset.module===id));applyUIPrefs();render();}
  $("#mainNav").addEventListener("click",e=>{const b=e.target.closest("[data-module]");if(b)setModule(b.dataset.module);});
  $("#projectSelect").addEventListener("change",e=>{projectId=e.target.value;try{localStorage.setItem(ACTIVE_PROJECT_STORE,projectId);}catch(err){}selectedChapter=project().chapters[0]?.id||"";selectedChar=project().chars[0]?.id||"";selectedVolume=project().volumes[0]?.id||"";reviewChapter=selectedChapter;render();toast("已切换项目");});

  function render(){normalizeNPCs(project());const migrated=normalizeStoryEvents(project());refreshProjectSelect();const w=$("#work");if(moduleId==="project")w.innerHTML=projectView==="dashboard"?renderDashboard():renderProject();if(moduleId==="ideas")w.innerHTML=renderIdeas();if(moduleId==="setting")w.innerHTML=renderSetting();if(moduleId==="outline")w.innerHTML=renderOutline();if(moduleId==="chapter")w.innerHTML=renderChapter();if(moduleId==="review")w.innerHTML=renderReview();document.body.classList.toggle("ideas-active",moduleId==="ideas");$("#topModuleTitle").textContent={project:"项目",ideas:"灵感",setting:"设定",outline:"大纲",chapter:"章节",review:"审阅"}[moduleId];$("#topProjectTitle").textContent=moduleId==="ideas"?"全局收件箱":project().title;bindModule();if(moduleId==="review")renderReviewNotes();syncAIDock();if(migrated)saveState("事件记录已迁移");}
  function renderProjectTabs(){return '<div class="project-view-tabs" role="tablist" aria-label="项目视图"><button type="button" role="tab" data-project-view="overview" aria-selected="'+(projectView==="overview")+'" class="'+(projectView==="overview"?'active':'')+'">项目概览</button><button type="button" role="tab" data-project-view="dashboard" aria-selected="'+(projectView==="dashboard")+'" class="'+(projectView==="dashboard"?'active':'')+'">数据看板</button></div>';}
  function renderProject(){
    const p=project(), chapters=p.chapters||[], words=chapters.reduce((n,c)=>n+wordCount(c.body),0);
    return '<section class="page"><div class="page-head"><div><div class="eyebrow">WORKFLOW / 01</div><h1>项目</h1><div class="subtitle">作品信息与创作进展都在这里。</div></div><div class="head-actions"><button class="btn" data-action="new-project">＋ 新建项目</button><button class="btn primary" data-action="continue-writing">继续写作　→</button></div></div>'+renderProjectTabs()+
    '<div class="project-hero"><div class="project-banner card"><div class="banner-top"><span class="project-kicker">CURRENT PROJECT</span><span class="chip mint">'+esc(p.status||"草稿")+'</span><span class="chip blue">'+esc(p.genre||"未分类")+'</span></div><div class="banner-title">'+esc(p.title||"未命名作品")+'</div><div class="banner-desc">'+esc(p.synopsis||"写下一句话简介，为故事找到方向。")+'</div><div class="banner-bottom"><span class="chip">'+esc(p.pov||"尚未设定视角")+'</span><span class="chip">'+esc(p.style||"尚未设定文风").slice(0,38)+'</span></div></div>'+
    '<div class="project-stats"><div class="stat-card"><div class="stat-top"><span>正文累计</span><span class="stat-icon">✎</span></div><div class="stat-num">'+words.toLocaleString()+' <small>字</small></div></div><div class="stat-card"><div class="stat-top"><span>章节大纲</span><span class="stat-icon">▤</span></div><div class="stat-num">'+chapters.length+' <small>章</small></div></div><div class="stat-card"><div class="stat-top"><span>人物档案</span><span class="stat-icon">◉</span></div><div class="stat-num">'+(p.chars||[]).length+' <small>人</small></div></div><div class="stat-card"><div class="stat-top"><span>世界设定</span><span class="stat-icon">⌘</span></div><div class="stat-num">'+(p.lore||[]).length+' <small>条</small></div></div></div></div>'+
    '<div class="project-grid project-grid-single"><section class="card project-form"><div class="card-head" style="padding:0 0 14px"><div><div class="card-title">作品基础信息</div><div class="card-note">所有字段直接保存到当前项目</div></div><span class="chip blue">可随时修改</span></div><div class="form-grid">'+
    projectField("书名","title",p.title,"例如：星海遗孤")+projectField("类型","genre",p.genre,"例如：科幻悬疑")+projectField("题材 / 核心议题","theme",p.theme,"故事想讨论什么？")+projectField("叙事视角","pov",p.pov,"人称、视角与信息边界")+projectField("默认文风","style",p.style,"节奏、句式、意象与表达习惯",true)+projectField("作品简介","synopsis",p.synopsis,"一句话梗概或完整简介",true)+projectField("AI 创作规则","aiRules",p.aiRules,"AI 仅提供候选；关键设定不得擅自改写",true)+
    '</div></section></div></section>';
  }
  const IDEA_TYPES=["情节","人物","世界设定","场景","对白","主题","资料","其他"];
  function renderIdeas(){
    const typeOptions='<option value="all">全部类型</option>'+IDEA_TYPES.map(type=>'<option value="'+type+'" '+(ideaType===type?'selected':'')+'>'+type+'</option>').join('');
    const ideas=[...state.ideas].sort((a,b)=>(b.updatedAt||b.createdAt||0)-(a.updatedAt||a.createdAt||0));
    const cards=ideas.map(idea=>{
      const tags=Array.isArray(idea.tags)?idea.tags:[];
      return '<article class="idea-card" data-idea-card="'+esc(idea.id)+'" data-idea-type="'+esc(idea.type||'其他')+'"><div class="idea-card-top"><span class="chip blue">'+esc(idea.type||'其他')+'</span><span class="card-note">'+esc(idea.createdAt?new Date(idea.createdAt).toLocaleString('zh-CN'):'旧记录')+'</span></div><h3>'+esc(idea.title||'未命名灵感')+'</h3><p>'+esc(idea.content||'')+'</p>'+(tags.length?'<div class="idea-meta">'+tags.map(tag=>'<span>#'+esc(tag)+'</span>').join('')+'</div>':'')+'<div class="idea-card-actions"><span class="chip '+(idea.status==='已采用'?'mint':'amber')+'">'+esc(idea.status||'待整理')+'</span><button type="button" class="btn small" data-idea-edit="'+esc(idea.id)+'">编辑</button><button type="button" class="btn small danger-text" data-idea-delete="'+esc(idea.id)+'">删除</button></div></article>';
    }).join('');
    return '<section class="page ideas-page"><div class="page-head"><div><div class="eyebrow">WORKSPACE / INBOX</div><h1>灵感收件箱</h1><div class="subtitle">所有灵感统一保存在这里，与当前项目无关。先记下想法，之后再整理。</div></div><span class="chip">'+ideas.length+' 条灵感</span></div><div class="ideas-layout"><section class="card idea-capture"><div class="card-head"><div><div class="card-title">快速记录</div><div class="card-note">突发想法不必先归类完整；Ctrl + Enter 可保存</div></div></div><div class="idea-form"><div class="field"><label for="ideaTitle">一句话标题</label><input id="ideaTitle" placeholder="例如：反派其实在保护主角"></div><div class="field"><label for="ideaContent">灵感内容</label><textarea id="ideaContent" placeholder="记下画面、对白、冲突、设定或一个尚未成形的问题……"></textarea></div><div class="idea-form-row"><div class="field"><label for="ideaCaptureType">类型</label><select id="ideaCaptureType">'+IDEA_TYPES.map(type=>'<option>'+type+'</option>').join('')+'</select></div><div class="field"><label for="ideaTags">标签</label><input id="ideaTags" placeholder="伏笔, 转折"></div></div><button type="button" class="btn primary" id="ideaSave">＋ 保存灵感</button></div></section><section class="idea-library"><div class="idea-library-tools"><div><strong>全部记录</strong><small id="ideaVisibleCount"></small></div><div class="idea-filters"><input id="ideaSearch" value="'+esc(ideaQuery)+'" placeholder="搜索标题、内容或标签" aria-label="搜索灵感"><select id="ideaType" aria-label="筛选类型">'+typeOptions+'</select></div></div><div class="idea-list" id="ideaList">'+cards+'</div><div class="empty" id="ideaEmpty" hidden>没有符合条件的灵感。换个筛选条件，或先记下一条。</div></section></div></section>';
  }
  function dashboardChapters(p){return [...(p.chapters||[])].sort((a,b)=>(a.number||0)-(b.number||0));}
  function dashboardChapterFacts(ch,p){
    const events=chapterConfirmedEvents(ch),known=new Set([...(p.chars||[]),...(p.npcs||[])].map(person=>person.id));
    const castIds=[...new Set([...(ch.cast||[]),...(ch.scenes||[]).flatMap(scene=>scene.castIds||[])])].filter(id=>known.has(id));
    const changedIds=[...new Set(events.flatMap(event=>event.subjectIds||[]))].filter(id=>known.has(id));
    const relations=events.filter(event=>eventEffects(event).some(effect=>effect.type==="relation")).length;
    const lore=events.filter(event=>eventEffects(event).some(effect=>effect.type==="lore")).length;
    const compound=events.filter(event=>eventEffects(event).length>1).length;
    return {ch,events,castIds,changedIds,relations,lore,compound,crossing:changedIds.length>1||compound>0};
  }
  function renderDashboard(){
    const p=project(),chapters=dashboardChapters(p),people=[...(p.chars||[]),...(p.npcs||[])],facts=chapters.map(ch=>dashboardChapterFacts(ch,p));
    const eventCount=facts.reduce((sum,item)=>sum+item.events.length,0),sceneCount=chapters.reduce((sum,ch)=>sum+(ch.scenes||[]).length,0),crossings=facts.filter(item=>item.crossing);
    const stats=[["人物",people.length,"含 "+(p.npcs||[]).length+" 位临时角色"],["章节",chapters.length,"按大纲顺序"],["场景",sceneCount,"已编排场景"],["确认事件",eventCount,"只计已确认变化"],["交汇章节",crossings.length,"根据已有事件计算"]];
    const statHtml=stats.map(([label,value,note])=>'<div class="board-stat"><small>'+label+'</small><strong>'+value+'</strong><span>'+note+'</span></div>').join("");
    const activity=facts.map(item=>'<button type="button" class="board-activity-row" data-board-chapter="'+esc(item.ch.id)+'" title="打开第 '+item.ch.number+' 章大纲"><span>第 '+item.ch.number+' 章</span><b>'+esc(item.ch.title||"未命名")+'</b><span class="board-bar"><i style="width:'+Math.min(100,Math.max(4,item.castIds.length*14))+'%"></i><em style="width:'+Math.min(100,Math.max(4,item.events.length*14))+'%"></em></span><small>'+item.castIds.length+' 人 · '+item.events.length+' 事件</small></button>').join("");
    const selected=people.find(person=>person.id===dashboardCharacterId)||people[0];
    const chapterHead=chapters.map(ch=>'<th scope="col"><button type="button" data-board-chapter="'+esc(ch.id)+'" title="'+esc(ch.title||"未命名")+'">'+ch.number+'<small>'+esc(ch.title||"未命名")+'</small></button></th>').join("");
    const personRows=people.map(person=>'<tr><th scope="row"><button type="button" class="board-person '+(person.id===selected?.id?"active":"")+'" data-board-person="'+esc(person.id)+'">'+esc(person.name||"未命名人物")+'<small>'+esc(person.role||"人物")+'</small></button></th>'+facts.map(item=>{const events=item.events.filter(event=>event.subjectIds.includes(person.id)),appears=item.castIds.includes(person.id);return '<td><button type="button" class="board-person-point '+(events.length?"has-event":appears?"appears":"empty-point")+'" data-board-person-point="'+esc(person.id)+'" data-chapter="'+esc(item.ch.id)+'" title="'+esc("第 "+item.ch.number+" 章 · "+person.name+" · "+(events.length?events.length+" 件确认变化":appears?"登场，无确认变化":"无记录"))+'" aria-label="'+esc(person.name+" 第 "+item.ch.number+" 章 "+(events.length?events.length+" 件确认变化":appears?"登场":"无记录"))+'">'+(events.length?events.length:appears?"·":"")+'</button></td>';}).join("")+'</tr>').join("");
    const selectedEvents=selected?facts.flatMap(item=>item.events.filter(event=>event.subjectIds.includes(selected.id))):[];
    const eventCards=selectedEvents.map(event=>'<button type="button" class="board-event" data-board-event="'+esc(event.id)+'" data-chapter="'+esc(event.chapterId)+'"><small>'+esc(eventLocation(event))+'</small><strong>'+esc(eventTitle(event))+'</strong><span>'+esc(event.note||"已确认变化")+'</span></button>').join("");
    const timeline=people.length&&chapters.length?'<div class="board-scroll"><table class="board-matrix"><thead><tr><th scope="col">人物 / 章节</th>'+chapterHead+'</tr></thead><tbody>'+personRows+'</tbody></table></div><div class="board-person-detail"><div><strong>'+esc(selected?.name||"")+' · 变化记录</strong><small>'+selectedEvents.length+' 件已确认事件 · 点击事件可跳到来源</small></div>'+(selected&&p.chars.some(person=>person.id===selected.id)?'<button type="button" class="btn small" data-board-open-person="'+esc(selected.id)+'">打开人物进程 →</button>':"")+'<div class="board-event-list">'+(eventCards||'<div class="empty">没有已确认变化；登场安排仍显示在上方时间轴中。</div>')+'</div></div>':'<div class="empty">先创建人物卡和章节，才能绘制人物时间线。</div>';
    const measures=[["涉及人物",item=>item.changedIds.length,"people"],["关系变化",item=>item.relations,"relations"],["设定变化",item=>item.lore,"lore"],["复合事件",item=>item.compound,"compound"]];
    const heatRows=measures.map(([label,value,kind])=>'<tr><th scope="row">'+label+'</th>'+facts.map(item=>{const count=value(item);return '<td class="board-heat '+(count?"has-data "+kind:"")+(item.crossing?" is-crossing":"")+'"><button type="button" data-board-chapter="'+esc(item.ch.id)+'" title="'+esc("第 "+item.ch.number+" 章 · "+label+" "+count)+'">'+(count||"·")+'</button></td>';}).join("")+'</tr>').join("");
    const crossingCards=crossings.map(item=>{const names=item.changedIds.map(id=>people.find(person=>person.id===id)?.name).filter(Boolean);const titles=item.events.filter(event=>eventEffects(event).length>1).map(event=>eventTitle(event));return '<button type="button" class="board-crossing" data-board-chapter="'+esc(item.ch.id)+'"><span>第 '+item.ch.number+' 章 · '+esc(item.ch.title||"未命名")+'</span><strong>'+esc(names.join(" × ")||titles.slice(0,2).join(" / ")||"多对象变化")+'</strong><small>'+item.events.length+' 件确认事件 · '+item.compound+' 件复合事件</small></button>';}).join("");
    const heatmap=chapters.length?'<div class="board-scroll"><table class="board-matrix board-heat-matrix"><thead><tr><th scope="col">变化类型 / 章节</th>'+chapterHead+'</tr></thead><tbody>'+heatRows+'</tbody></table></div><div class="board-crossings"><strong>重点交汇</strong>'+(crossingCards||'<span class="card-note">尚无确认事件构成的交汇；继续记录章节变化后会自动出现。</span>')+'</div>':'<div class="empty">先创建章节大纲，交汇热图会自动生成。</div>';
    return '<section class="page dashboard-page"><div class="page-head"><div><div class="eyebrow">WORKFLOW / 01</div><h1>项目</h1><div class="subtitle">'+esc(p.title)+' · 看板直接读取已有创作数据，无需另建情节线。</div></div><button type="button" class="btn" data-action="go-outline">查看大纲 →</button></div>'+renderProjectTabs()+'<div class="board-stats">'+statHtml+'</div><div class="board-top-grid"><section class="card board-section"><div class="card-head"><div><div class="card-title">章节密度</div><div class="card-note">蓝色为登场人数，橙色为确认事件；点击进入章节大纲</div></div></div><div class="board-activity">'+(activity||'<div class="empty">尚无章节，请先在大纲创建。</div>')+'</div></section><section class="card board-section"><div class="card-head"><div><div class="card-title">故事主线</div><div class="card-note">来自全文大纲；下方交汇由已确认事件计算</div></div></div><p class="board-master">'+esc(p.master||"尚未填写全文主线。")+'</p><div class="board-master-foot">'+(p.volumes||[]).length+' 卷 · '+facts.filter(item=>item.events.length).length+' 章有确认变化</div></section></div><section class="card board-section board-wide"><div class="card-head"><div><div class="card-title">人物时间线</div><div class="card-note">实心数字 = 已确认变化次数；浅点 = 登场但无变化；空格 = 无记录</div></div></div>'+timeline+'</section><section class="card board-section board-wide"><div class="card-head"><div><div class="card-title">剧情交汇热图</div><div class="card-note">人物、关系、设定按章节汇总；多个人物被确认事件涉及，或单次事件有多项效果时标记交汇</div></div></div>'+heatmap+'</section></section>';
  }
  function projectField(label,key,value,placeholder,wide,type){let cls=wide?" full":"";let tag=type==="number"?"input":"textarea";let attrs=type==="number"?' type="number" min="0" step="1000" value="'+esc(value||"")+'"':"";return '<div class="field'+cls+'"><label>'+label+'</label><'+tag+' data-project-field="'+key+'"'+attrs+' placeholder="'+esc(placeholder||"")+'">'+(tag==="textarea"?esc(value||""):"")+'</'+tag+'></div>';}
  function charField(label,key,value,creating=false){return '<div class="field '+(["background","personality","appearance","speech"].includes(key)?"wide":"")+'"><label>'+label+'</label><textarea '+(creating?'data-create-char-field':'data-char-field')+'="'+key+'" placeholder="补充'+label+'">'+esc(value||"")+'</textarea></div>';}
  function renderWorldBaseline(l){
    return '<div class="world-baseline-note"><strong>故事起点</strong><span>这里保留最初设定；故事中的变化请在章节大纲确认，不覆盖起点。</span></div><div class="form-grid world-baseline-grid">'+
      '<div class="field"><label>设定名称</label><input data-lore-name="'+esc(l.id)+'" value="'+esc(l.name)+'"></div>'+
      '<div class="field"><label>分类 / 类型</label><input data-lore-cat="'+esc(l.id)+'" value="'+esc(l.cat||"世界观")+'" placeholder="地点、势力、规则、技术"></div>'+
      '<div class="field full"><label>初始状态</label><input data-lore-field="initialState" value="'+esc(l.initialState||"")+'" placeholder="故事开始时：开放、封闭、稳定……"></div>'+
      '<div class="field full"><label>核心概述</label><textarea class="tall" data-lore="'+esc(l.id)+'" placeholder="这是什么？它在故事起点为什么重要？">'+esc(l.desc||"")+'</textarea></div>'+
      '<div class="field full"><label>规则与适用条件</label><textarea data-lore-field="rule" placeholder="什么时候生效？范围、条件和例外是什么？">'+esc(l.rule||"")+'</textarea></div>'+
      '<div class="field"><label>限制 / 代价</label><textarea data-lore-field="limits" placeholder="代价、失败方式、不能做到的事">'+esc(l.limits||"")+'</textarea></div>'+
      '<div class="field"><label>故事表现 / 线索</label><textarea data-lore-field="examples" placeholder="通过场景与行动如何呈现？">'+esc(l.examples||"")+'</textarea></div>'+
      '<div class="field full"><label>关联对象 / 写作备注</label><textarea data-lore-field="connections" placeholder="仅供作者整理；不会作为过去位置的已确认变化">'+esc(l.connections||"")+'</textarea></div></div>';
  }
  function renderWorldProgression(l){
    const events=getLoreEvents(l.id),selected=events.find(event=>event.id===worldEventId)||events.at(-1);
    worldEventId=selected?.id||"";
    const point=selected?{chapterId:selected.chapterId,sceneId:selected.sceneId||"",beatId:selected.beatId||"",order:selected.order||0,side:worldSide}:{chapterId:"__start__",sceneId:"",beatId:"",order:Infinity,side:"after"};
    const state=loreSnapshot(l.id,point.chapterId,point.sceneId,point.side,point.order,point.beatId);
    const source=field=>{const event=state.sources[field];return event?'<button type="button" class="cw-source-link" data-world-source-event="'+esc(event.id)+'" title="'+esc(eventLocation(event)+' · '+eventTitle(event))+'">第 '+esc(storyChapter(event.chapterId)?.number||"?")+' 章</button>':'<span class="cw-origin">起点</span>';};
    const rows=Object.entries(loreChangeFields).map(([field,label])=>'<div class="world-snapshot-row"><div><small>'+esc(label)+'</small>'+source(field)+'</div><p>'+esc(state[field]||"未设置")+'</p></div>').join("");
    const timeline=events.map(event=>{
      const fields=[...new Set(eventEffects(event).filter(effect=>effect.type==="lore"&&effect.loreId===l.id).map(effect=>loreChangeFields[effect.field]||"设定变化"))];
      return '<button type="button" class="world-timeline-event '+(event.id===selected?.id?'active':'')+'" data-world-event="'+esc(event.id)+'"><i class="cw-event-dot lore"></i><small>'+esc(eventLocation(event))+'</small><strong>'+esc(eventTitle(event))+'</strong><span>'+esc(fields.join(" · "))+'</span></button>';
    }).join("");
    return '<div class="world-process-head"><div><strong>设定进程</strong><p>只显示已确认变化；没有节点的章节沿用此前状态。</p></div><button type="button" class="btn small" data-world-record>去章节大纲记变化 →</button></div><div class="world-process-layout"><div class="world-timeline"><div class="world-timeline-start"><i></i><span>故事起点</span></div>'+timeline+(events.length?'':'<p class="world-process-empty">尚无已确认变化。提到这条设定不等于它发生了变化。</p>')+'</div><section class="world-resolved"><div class="world-resolved-head"><div><small>该位置的设定结果</small><h3>'+esc(selected?eventLocation(selected)+(worldSide==="before"?' · 事件前':' · 事件后'):"故事起点")+'</h3></div>'+(selected?'<div class="cw-position-side"><button type="button" data-world-side="before" class="'+(worldSide==="before"?'active':'')+'">事件前</button><button type="button" data-world-side="after" class="'+(worldSide==="after"?'active':'')+'">事件后</button></div>':'')+'</div>'+(selected?'<p class="world-event-note">'+esc(selected.note||"已确认的剧情事实")+'</p>':'')+'<div class="world-snapshot-grid">'+rows+'</div>'+(selected?'<button type="button" class="world-outline-link" data-world-open-outline="'+esc(selected.chapterId)+'">查看本章变化记录 →</button>':'')+'</section></div>';
  }
  function renderWorldWorkspace(p){
    const categories=["all",...new Set(p.lore.map(l=>l.cat||"世界观"))],visible=worldFilter==="all"?p.lore:p.lore.filter(l=>(l.cat||"世界观")===worldFilter),current=loreById(selectedLore);
    const filters=categories.map(cat=>'<button type="button" class="chip '+(cat===worldFilter?"blue":"")+'" data-world-filter="'+esc(cat)+'">'+(cat==="all"?"全部":esc(cat))+' '+(cat==="all"?p.lore.length:p.lore.filter(l=>(l.cat||"世界观")===cat).length)+'</button>').join("");
    const entries=visible.map(l=>'<button type="button" class="world-entry '+(l.id===selectedLore?"active":"")+'" data-select-lore="'+esc(l.id)+'"><span class="world-entry-icon">'+esc(l.icon||"◇")+'</span><span class="world-entry-copy"><strong>'+esc(l.name)+'</strong><small>'+esc(l.cat||"世界观")+' · '+getLoreEvents(l.id).length+' 次已确认变化</small></span></button>').join("");
    const catalog='<aside class="card world-catalog"><div class="card-title">世界设定索引</div><div class="card-note">地点、势力、规则与技术</div><input class="world-search" id="worldSearch" placeholder="搜索设定"><div class="world-filters">'+filters+'</div><div class="world-entry-list">'+(entries||'<div class="empty">此分类暂无设定。</div>')+'</div></aside>';
    if(!current)return '<div class="world-layout">'+catalog+'<section class="card world-detail"><div class="empty">选择一条设定，或新建世界规则、地点和关键对象。</div></section></div>';
    const tabs='<div class="world-view-tabs" role="tablist" aria-label="世界设定视图"><button type="button" role="tab" data-world-view="baseline" aria-selected="'+(worldView==="baseline")+'" class="'+(worldView==="baseline"?'active':'')+'">初始设定</button><button type="button" role="tab" data-world-view="progression" aria-selected="'+(worldView==="progression")+'" class="'+(worldView==="progression"?'active':'')+'">设定进程 <span>'+getLoreEvents(current.id).length+'</span></button></div>';
    const detail='<section class="card world-detail"><div class="world-detail-head"><div><span class="eyebrow">WORLD / '+esc(current.cat||"设定")+'</span><h2>'+esc(current.name)+'</h2><p>起点资料与已确认变化分开保存；进程按故事位置解析。</p></div><div class="world-detail-actions"><button type="button" class="btn small" data-open-network-node="lore:'+esc(current.id)+'">查看关系图 →</button><button type="button" class="btn small danger-text" data-remove-lore="'+esc(current.id)+'">删除</button></div></div>'+tabs+'<div class="world-view-body">'+(worldView==="progression"?renderWorldProgression(current):renderWorldBaseline(current))+'</div></section>';
    return '<div class="world-layout">'+catalog+detail+'</div>';
  }
  function renderSetting(){
    const p=project();p.chars=p.chars||[];p.relations=p.relations||[];p.lore=p.lore||[];
    if(!selectedChar||!charById(selectedChar))selectedChar=p.chars[0]?.id||"";
    if(!selectedLore||!p.lore.some(x=>x.id===selectedLore))selectedLore=p.lore[0]?.id||"";
    p.lore.forEach(x=>{x.rule??="";x.limits??="";x.examples??="";x.connections??="";});
    const c=charById(selectedChar);
    const selectedRelations=c?p.relations.filter(r=>r.from===c.id||r.to===c.id):[];
    const relationCards=selectedRelations.map(r=>{const target=charById(r.from===c.id?r.to:r.from);return target?'<div class="relation-card"><div class="relation-card-top"><span class="relation-line"></span><button class="relation-person" data-char-jump="'+esc(target.id)+'"><span class="avatar" style="background:'+esc(target.color||avatarColors[0])+'">'+esc(target.name.slice(0,1))+'</span><span><b>'+esc(target.name)+'</b><small>'+esc(target.role||"人物")+'</small></span></button><button class="btn small danger-text" title="删除关系" data-remove-relation="'+esc(r.id)+'">移除</button></div><div class="relation-card-fields"><input data-rel-field="label" data-rel-id="'+esc(r.id)+'" value="'+esc(r.label||"关联")+'" aria-label="关系名称"><textarea data-rel-field="note" data-rel-id="'+esc(r.id)+'" placeholder="关系如何形成、变化或影响剧情？">'+esc(r.note||"")+'</textarea></div></div>':"";}).join("");
    const relationNodes=selectedRelations.map(r=>{const target=charById(r.from===c?.id?r.to:r.from);return target?'<button class="relation-map-node" data-char-jump="'+esc(target.id)+'"><span class="avatar" style="background:'+esc(target.color||avatarColors[1])+'">'+esc(target.name.slice(0,1))+'</span><span><b>'+esc(target.name)+'</b><small>'+esc(r.label||"关联")+'</small></span></button>':"";}).join("");
    const relationDrawer='<div class="relationship-layer '+(relationsOpen?"open":"")+'"><button class="relationship-scrim" data-close-relations aria-label="关闭关系网络"></button><aside class="relationship-drawer"><div class="relationship-drawer-head"><div><div class="eyebrow">CHARACTER LINKS</div><h2>关系网络</h2><div class="card-note">围绕当前人物编辑双向关系与剧情影响。</div></div><button class="btn small" data-close-relations>×</button></div>'+(c?'<div class="relation-map"><div class="relation-map-center"><span class="avatar" style="background:'+esc(c.color||avatarColors[0])+'">'+esc(c.name.slice(0,1))+'</span><strong>'+esc(c.name)+'</strong><small>当前人物 · '+esc(c.role||"人物")+'</small></div><div class="relation-map-count">'+selectedRelations.length+' 条关系 · '+p.chars.length+' 张人物卡</div><div class="relation-map-nodes">'+(relationNodes||'<span class="card-note">尚无关联人物</span>')+'</div></div><div class="relationship-list-head"><strong>关系明细</strong><span class="card-note">关系、描述均可直接编辑</span></div><div class="relationship-list">'+(relationCards||'<div class="empty">当前人物尚无关系，使用下方表单添加第一条。</div>')+'</div><div class="relationship-create"><div class="card-title">建立关系</div><div class="field"><label>关联人物</label><select data-new-rel-target>'+p.chars.filter(x=>x.id!==c.id).map(x=>'<option value="'+esc(x.id)+'">'+esc(x.name)+' · '+esc(x.role||"人物")+'</option>').join("")+'</select></div><div class="field"><label>关系类型</label><input data-new-rel-label placeholder="盟友、敌对、亲属、师徒……"></div><div class="field"><label>关系变化 / 剧情作用</label><textarea data-new-rel-note placeholder="描述关系如何形成、变化，以及对情节的影响"></textarea></div><button class="btn primary" data-create-relation '+(p.chars.length<2?"disabled":"")+'>＋ 添加到关系网络</button></div>':'<div class="empty">先创建人物卡，再建立人物关系。</div>')+'</aside></div>';
    if(!["world","characters","relationships"].includes(settingTab))settingTab="characters";
    const subnav='<div class="setting-subnav"><button class="btn '+(settingTab==="world"?"primary":"")+'" data-setting-tab="world">⌘　世界设定 <span class="chip">'+p.lore.length+'</span></button><button class="btn '+(settingTab==="characters"?"primary":"")+'" data-setting-tab="characters">◉　人物卡 <span class="chip">'+p.chars.length+'</span></button><button class="btn '+(settingTab==="relationships"?"primary":"")+'" data-setting-tab="relationships">◎　关系图 <span class="chip">'+p.relations.length+'</span></button></div>';
    let body="";
    if(settingTab==="characters"){
      body=renderCharacterWorkspace(p,c);
    } else if(settingTab==="relationships"){
      body=renderRelationshipNetwork(p);
    } else {
      body=renderWorldWorkspace(p);
    }
    const inPeople=settingTab==="characters";
    const modeSwitch=inPeople&&!personCreating?'<div class="cw-page-mode-switch" role="tablist" aria-label="人物卡视图"><button type="button" role="tab" data-person-panel="baseline" aria-selected="'+(personPanel==="baseline")+'" class="'+(personPanel==="baseline"?"active":"")+'">初始资料</button><button type="button" role="tab" data-person-panel="progression" aria-selected="'+(personPanel==="progression")+'" class="'+(personPanel==="progression"?"active":"")+'">人物进程</button></div>':'';
    const headActions=inPeople?(!personCreating?'<button class="btn primary" data-action="add-character">＋ 新建人物卡</button>':'')+modeSwitch:settingTab==="world"?'<button class="btn primary" data-action="add-lore">＋ 新建设定</button>':'';
    return '<section class="page"><div class="page-head"><div><div class="eyebrow">WORKFLOW / 02</div><h1>设定</h1><div class="subtitle">人物与世界保留起点资料；确认事件驱动进程，关系历史在网络中查看。</div></div><div class="head-actions cw-setting-head-actions">'+headActions+'</div></div>'+subnav+'<div class="setting-body">'+body+'</div></section>';
  }
  function normalizeNPCs(p){
    p.npcs=p.npcs||[];
    const registry=new Map(p.npcs.map(n=>[n.id,n]));
    (p.chapters||[]).forEach(ch=>{
      ch.npcs=(ch.npcs||[]).map(n=>{if(!registry.has(n.id))registry.set(n.id,n);return registry.get(n.id);});
    });
    p.npcs=[...registry.values()];
  }
  function legacyEffect(event){
    const {id,chapterId,sceneId,beatId,order,title,effects,status,...effect}=event;
    return effect;
  }
  function eventEffects(event){return Array.isArray(event.effects)?event.effects:[legacyEffect(event)];}
  function legacyScenePlan(ch){
    return {beats:(Array.isArray(ch.beats)?ch.beats:[]).map(beat=>String(typeof beat==="string"?beat:beat?.text||"").trim()).filter(Boolean),emotion:ch.emotion||"",dialogue:ch.dialogue||"",focus:ch.focus||""};
  }
  function hasLegacyScenePlan(ch){const plan=legacyScenePlan(ch);return !!(plan.beats.length||plan.emotion||plan.dialogue||plan.focus);}
  function moveLegacyScenePlan(ch,scene,append){
    const plan=legacyScenePlan(ch);
    if(plan.beats.length){
      const current=(scene.beats||[]).map(beat=>beat.text||"");
      if(!current.length){scene.beats=plan.beats.map(text=>({id:uid(),text}));ch.beats=[];}
      else if(current.length===plan.beats.length&&current.every((text,index)=>text===plan.beats[index]))ch.beats=[];
      else if(append){scene.beats.push(...plan.beats.map(text=>({id:uid(),text})));ch.beats=[];}
    }
    ["emotion","dialogue","focus"].forEach(key=>{
      if(!plan[key])return;
      if(!scene[key]||scene[key]===plan[key]){scene[key]=plan[key];ch[key]="";}
      else if(append){scene[key]+="\n"+plan[key];ch[key]="";}
    });
  }
  function sceneScheduledCastIds(ch){
    return [...new Set((ch?.scenes||[]).flatMap(scene=>scene.castIds||[]))];
  }
  function castMemberName(id){return charById(id)?.name||project().npcs?.find(n=>n.id===id)?.name||String(id);}
  function normalizeStoryEvents(p){
    p.chars=p.chars||[];p.relations=p.relations||[];p.lore=p.lore||[];p.chapters=p.chapters||[];p.items=Array.isArray(p.items)?p.items:[];
    let migrated=false;
    const legacy=p.chars.some(c=>(c.progressionNodes||[]).length||(c.items||[]).length)||p.relations.some(r=>(r.nodes||[]).length)||p.chapters.some(ch=>(ch.events||[]).some(event=>!Array.isArray(event.effects)));
    if(legacy){try{const raw=localStorage.getItem(STORE),key=STORE+"_before_event_ledger";if(raw&&!localStorage.getItem(key))localStorage.setItem(key,raw);}catch(e){}}
    p.chars.forEach(c=>{
      c.progressionNodes=Array.isArray(c.progressionNodes)?c.progressionNodes:[];
      c.items=Array.isArray(c.items)?c.items:[];
      c.items.forEach(item=>{if(!p.items.some(existing=>existing.id===item.id))p.items.push({...item,initialHeld:item.initialHeld!==false,initialOwnerId:c.id});migrated=true;});
      c.items=[];
      c.capabilityCatalog=Array.isArray(c.capabilityCatalog)?c.capabilityCatalog:[];
    });
    p.relations.forEach(r=>{if(!r.id){r.id=uid();migrated=true;}r.nodes=Array.isArray(r.nodes)?r.nodes:[];r.label=r.label||"关联";if(!r.fromType){r.fromType="character";migrated=true;}if(!r.toType){r.toType="character";migrated=true;}if(!r.direction){r.direction="both";migrated=true;}if(r.initialActive===undefined){r.initialActive=true;migrated=true;}});
    p.chapters.forEach(ch=>{
      ch.scenes=Array.isArray(ch.scenes)?ch.scenes:[];
      if(!Array.isArray(ch.cast)){ch.cast=[];migrated=true;}
      ch.events=Array.isArray(ch.events)?ch.events:[];
      ch.changeProposals=Array.isArray(ch.changeProposals)?ch.changeProposals:[];
      if(!ch.scenes.length&&Array.isArray(ch.sceneFocuses)&&ch.sceneFocuses.length){
        ch.scenes=ch.sceneFocuses.map(f=>({id:f.id||uid(),title:f.title||"场景",castIds:[],interactions:f.relationId?[{id:uid(),relationIds:[f.relationId],note:f.note||""}]:[]}));
        delete ch.sceneFocuses;migrated=true;
      }
      ch.scenes.forEach(scene=>{if(!scene.id){scene.id=uid();migrated=true;}if(!Array.isArray(scene.castIds)){scene.castIds=[];migrated=true;}scene.beats=Array.isArray(scene.beats)?scene.beats:[];scene.beats=scene.beats.map(beat=>{if(typeof beat==="string"){migrated=true;return {id:uid(),text:beat};}if(!beat.id){beat.id=uid();migrated=true;}return beat;});["summary","emotion","dialogue","focus"].forEach(key=>{if(typeof scene[key]!=="string"){scene[key]="";migrated=true;}});});
      sceneScheduledCastIds(ch).forEach(id=>{if(!ch.cast.includes(id)){ch.cast.push(id);migrated=true;}});
      if(hasLegacyScenePlan(ch)&&ch.scenePlanMigrationVersion!==1){
        if(ch.scenes.length===1)moveLegacyScenePlan(ch,ch.scenes[0],false);
        ch.scenePlanMigrationVersion=1;migrated=true;
      }
      ch.events.forEach(event=>{event.chapterId=ch.id;if(!event.id){event.id=uid();migrated=true;}});
      ch.characterChangeDraft=ch.characterChangeDraft||{charId:p.chars[0]?.id||"",stage:"",state:"",displayName:"",appearance:"",personality:"",speech:"",disguise:false,readerKnowledge:"沿用此前认知",characterKnowledge:"",note:""};
      if(ch.characterChangeDraft.disguiseTouched===undefined&&ch.characterChangeDraft.disguise)ch.characterChangeDraft.disguiseTouched=true;
      ch.relationChangeDraft=ch.relationChangeDraft||{relationId:p.relations[0]?.id||"",state:"",note:""};
      ch.storyEventDraft=ch.storyEventDraft||{charId:p.chars[0]?.id||"",sceneId:"",type:"character",state:"",note:"",beat:"",capabilityId:"",capabilityOperation:"unlock",itemId:"",itemOperation:"gain",toCharId:""};
      ch.compositeDraft=ch.compositeDraft||{title:"",sceneId:"",beatId:"",note:"",effects:[]};
      if(!p.chars.some(c=>c.id===ch.characterChangeDraft.charId))ch.characterChangeDraft.charId=p.chars[0]?.id||"";
      if(!p.chars.some(c=>c.id===ch.storyEventDraft.charId))ch.storyEventDraft.charId=p.chars[0]?.id||"";
      if(!p.relations.some(r=>r.id===ch.relationChangeDraft.relationId))ch.relationChangeDraft.relationId=p.relations[0]?.id||"";
    });
    const placeLegacy=(node,extra)=>{
      const ch=p.chapters.find(item=>item.id===node.chapterId);if(!ch)return;
      const full={...node,...extra,id:node.id||uid(),chapterId:ch.id};
      const index=ch.events.findIndex(event=>event.id===full.id);
      if(index>=0)ch.events[index]={...ch.events[index],...full,effects:[legacyEffect(full)]};else ch.events.push(full);
      migrated=true;
    };
    p.chars.forEach(c=>{c.progressionNodes.forEach(node=>placeLegacy(node,{charId:c.id,type:node.type||"character"}));c.progressionNodes=[];});
    p.relations.forEach(r=>{r.nodes.forEach(node=>placeLegacy(node,{type:"relation",relationId:r.id,fromCharId:r.from,toCharId:r.to}));r.nodes=[];});
    p.chapters.forEach(ch=>ch.events.forEach(event=>{if(!Array.isArray(event.effects)){event.effects=[legacyEffect(event)];migrated=true;}event.type=event.effects.length>1?"ensemble":event.effects[0]?.type||event.type||"character";event.status="confirmed";}));
    if(!progressionChapterId||!p.chapters.some(ch=>ch.id===progressionChapterId))progressionChapterId=p.chapters.at(-1)?.id||"";
    if(!relationChapterId||!p.chapters.some(ch=>ch.id===relationChapterId))relationChapterId=selectedChapter&&p.chapters.some(ch=>ch.id===selectedChapter)?selectedChapter:(p.chapters[0]?.id||"");
    if(!selectedRelationId||!p.relations.some(r=>r.id===selectedRelationId)){
      const latest=p.chapters.at(-1)?.id||"__start__";
      selectedRelationId=p.relations.find(rel=>relationSnapshot(rel,latest)?.active)?.id||p.relations[0]?.id||"";
    }
    return migrated;
  }
  function relationById(id){return project().relations.find(r=>r.id===id);}
  function storyChapter(chapterId){return project().chapters.find(ch=>ch.id===chapterId);}
  function pendingEffects(ch){
    return (ch.changeProposals||[]).flatMap(item=>item.kind==="composite"?(item.draft?.effects||[]):[item.draft||{}]);
  }
  function relationReferenceReason(id){
    for(const ch of project().chapters){
      if((ch.events||[]).some(event=>eventEffects(event).some(effect=>effect.relationId===id)))return "这条关系已有已确认事件；请用剧情事件记录关系结束，不要删除历史";
      if(pendingEffects(ch).some(effect=>effect.relationId===id))return "这条关系已被待确认候选引用；请先处理候选";
      if((ch.scenes||[]).some(scene=>(scene.interactions||[]).some(interaction=>(interaction.relationIds||[]).includes(id))))return "这条关系已被场景互动引用；请先调整场景大纲";
      if((ch.compositeDraft?.effects||[]).some(effect=>effect.relationId===id)||(ch.relationChangeDraft?.relationId===id&&ch.relationChangeDraft.state))return "这条关系正用于未保存的编辑内容；请先处理草稿";
    }
    return "";
  }
  function loreReferenceReason(id){
    for(const ch of project().chapters){
      if((ch.events||[]).some(event=>eventEffects(event).some(effect=>effect.type==="lore"&&effect.loreId===id)))return "这条设定已有已确认变化；请先处理事件历史";
      if(pendingEffects(ch).some(effect=>effect.type==="lore"&&effect.loreId===id)||(ch.compositeDraft?.effects||[]).some(effect=>effect.type==="lore"&&effect.loreId===id))return "这条设定正被候选或草稿引用；请先处理引用";
    }
    for(const rel of project().relations.filter(item=>(relationEndpointType(item,"from")==="lore"&&item.from===id)||(relationEndpointType(item,"to")==="lore"&&item.to===id))){
      if(relationReferenceReason(rel.id))return "这条设定仍有关系历史或场景引用；请先处理关联关系";
    }
    return "";
  }
  function removeRelationType(id){
    const rel=relationById(id);if(!rel)return;
    const reason=relationReferenceReason(id);if(reason){toast(reason);return;}
    openConfirm("删除关系类型","确定移除「"+(rel.label||"关联")+"」？只移除这一种关系，其他并存关系不受影响。",()=>{project().relations=project().relations.filter(item=>item.id!==id);selectedRelationId=project().relations[0]?.id||"";saveState();render();});
  }
  function characterReferenceReason(id){
    if(project().chapters.some(ch=>(ch.events||[]).some(event=>eventSubjectIds(event).includes(id))))return "此人物已有已确认事件；请用故去事件记录结局，不要删除历史";
    if(project().chapters.some(ch=>pendingEffects(ch).some(effect=>[effect.charId,effect.subjectId,effect.observerId,effect.fromCharId,effect.toCharId].includes(id)||["from","to"].some(side=>{const rel=relationById(effect.relationId);return rel&&relationEndpointType(rel,side)==="character"&&rel[side]===id;}))))return "此人物已被待确认候选引用；请先处理候选";
    if(project().chapters.some(ch=>{
      const characterDraft=ch.characterChangeDraft||{},storyDraft=ch.storyEventDraft||{};
      const characterChanged=characterDraft.charId===id&&(characterDraft.eventType==="death"||characterDraft.disguiseTouched||Object.keys(characterDraft.knowledgeChanges||{}).length||(characterDraft.readerKnowledge&&characterDraft.readerKnowledge!=="沿用此前认知")||["stage","state","displayName","appearance","personality","speech","role","identity","physique","background","ability","habits","tags","characterKnowledge","note"].some(key=>characterDraft[key]?.length));
      const storyChanged=storyDraft.charId===id&&(storyDraft.type!=="character"||["state","note","beat","capabilityId","itemId"].some(key=>storyDraft[key]));
      return characterChanged||storyChanged||(ch.compositeDraft?.effects||[]).some(effect=>[effect.charId,effect.subjectId,effect.observerId,effect.fromCharId,effect.toCharId].includes(id));
    }))return "此人物正用于未保存的编辑内容；请先处理草稿";
    if((project().items||[]).some(item=>item.initialOwnerId===id))return "此人物的初始档案仍登记重要道具；请先移除道具";
    for(const rel of project().relations.filter(item=>(relationEndpointType(item,"from")==="character"&&item.from===id)||(relationEndpointType(item,"to")==="character"&&item.to===id))){
      const reason=relationReferenceReason(rel.id);if(reason)return "此人物的关系仍有剧情引用；请先处理相关关系";
    }
    return "";
  }
  function storyPoint(chapterId,sceneId="",side="after",order=Infinity,beatId=""){
    if(chapterId==="__start__")return [-1,-Infinity,-Infinity,-Infinity];
    const chapters=project().chapters||[],chapterIndex=chapters.findIndex(ch=>ch.id===chapterId),ch=chapters[chapterIndex];
    if(!ch)return [Infinity,Infinity,Infinity,Infinity];
    const sceneIndex=sceneId?(ch.scenes||[]).findIndex(s=>s.id===sceneId):-1;
    if(sceneIndex<0)return [chapterIndex,Infinity,Infinity,Number.isFinite(order)?order+(side==="before"?-0.5:0):Infinity];
    if(side==="before"&&!beatId&&!Number.isFinite(order))return [chapterIndex,sceneIndex,-Infinity,-Infinity];
    const scene=ch.scenes[sceneIndex],beatIndex=beatId?(scene.beats||[]).findIndex(beat=>beat.id===beatId):-1;
    const beatPosition=beatIndex<0?Infinity:beatIndex;
    return [chapterIndex,sceneIndex,beatPosition,Number.isFinite(order)?order+(side==="before"?-0.5:0):side==="before"&&beatId?-Infinity:Infinity];
  }
  function compareStoryPoints(a,b){for(let i=0;i<4;i++){if(a[i]!==b[i])return a[i]<b[i]?-1:1;}return 0;}
  function eventWithin(node,point){
    const at=storyPoint(node.chapterId,node.sceneId,"after",Number.isFinite(node.order)?node.order:0,node.beatId);
    const end=storyPoint(point.chapterId,point.sceneId,point.side,point.order,point.beatId);
    return compareStoryPoints(at,end)<=0;
  }
  function orderedEvents(nodes,point){
    return (nodes||[]).map((node,index)=>({node,index})).filter(x=>storyChapter(x.node.chapterId)&&eventWithin(x.node,point)).sort((a,b)=>{
      const x=storyPoint(a.node.chapterId,a.node.sceneId,"after",Number.isFinite(a.node.order)?a.node.order:0,a.node.beatId);
      const y=storyPoint(b.node.chapterId,b.node.sceneId,"after",Number.isFinite(b.node.order)?b.node.order:0,b.node.beatId);
      return compareStoryPoints(x,y)||a.index-b.index;
    }).map(x=>x.node);
  }
  function nextStoryOrder(chapterId,sceneId="",beatId=""){
    const ch=storyChapter(chapterId);
    return 1+Math.max(0,...(ch?.events||[]).filter(event=>(event.sceneId||"")===sceneId&&(event.beatId||"")===beatId).map(event=>Number.isFinite(event.order)?event.order:0));
  }
  function eventSubjectIds(event){
    const ids=[];
    eventEffects(event).forEach(effect=>{
      ids.push(effect.charId,effect.fromCharId,effect.toCharId,effect.subjectId);
      if(effect.observerId&&effect.observerId!=="reader")ids.push(effect.observerId);
      if(effect.type==="character")ids.push(...Object.keys(effect.knowledgeChanges||{}));
      if(effect.type==="relation"){const rel=relationById(effect.relationId);if(rel){if(relationEndpointType(rel,"from")==="character")ids.push(rel.from);if(relationEndpointType(rel,"to")==="character")ids.push(rel.to);}}
    });
    return [...new Set(ids.filter(id=>id&&charById(id)))];
  }
  function effectAffectsCharacter(effect,charId){
    if(effect.type==="relation"){const relation=relationById(effect.relationId);return !!relation&&((relationEndpointType(relation,"from")==="character"&&relation.from===charId)||(relationEndpointType(relation,"to")==="character"&&relation.to===charId));}
    if(effect.type==="knowledge")return effect.subjectId===charId||effect.observerId===charId;
    if(effect.type==="character")return effect.charId===charId||Object.hasOwn(effect.knowledgeChanges||{},charId);
    return [effect.charId,effect.fromCharId,effect.toCharId].includes(charId);
  }
  function personalEffectSummary(effect,charId){
    if(effect.type==="character"&&effect.charId!==charId&&Object.hasOwn(effect.knowledgeChanges||{},charId))return (charById(charId)?.name||"人物")+"认知 · "+(charById(effect.charId)?.name||"人物");
    return effectSummary(effect);
  }
  function chapterConfirmedEvents(ch){
    return (ch?.events||[]).map(event=>({...event,chapter:ch,subjectIds:eventSubjectIds(event)})).sort((a,b)=>compareStoryPoints(storyPoint(a.chapterId,a.sceneId,"after",a.order||0,a.beatId),storyPoint(b.chapterId,b.sceneId,"after",b.order||0,b.beatId)));
  }
  function getCharacterEvents(charId){return project().chapters.flatMap(ch=>chapterConfirmedEvents(ch).filter(e=>e.subjectIds.includes(charId)));}
  const loreChangeFields={state:"此刻状态",desc:"核心概述",rule:"规则与条件",limits:"限制 / 代价"};
  function getLoreEvents(loreId){return project().chapters.flatMap(ch=>chapterConfirmedEvents(ch).filter(event=>eventEffects(event).some(effect=>effect.type==="lore"&&effect.loreId===loreId)));}
  function loreSnapshot(loreId,chapterId,sceneId="",side="after",order=Infinity,beatId=""){
    const lore=loreById(loreId);if(!lore)return null;
    const out={...lore,state:lore.initialState||"未记录",sources:{},lastNode:null};
    orderedEvents(getLoreEvents(loreId),{chapterId,sceneId,side,order,beatId}).forEach(event=>{
      eventEffects(event).filter(effect=>effect.type==="lore"&&effect.loreId===loreId&&Object.hasOwn(loreChangeFields,effect.field)).forEach(effect=>{
        out[effect.field]=effect.value;out.sources[effect.field]=event;out.lastNode=event;
      });
    });
    return out;
  }
  function itemStateAt(itemId,point){
    const entry=(project().items||[]).find(item=>item.id===itemId);
    if(!entry)return null;
    const out={...entry,ownerId:entry.initialHeld?entry.initialOwnerId:"",status:entry.initialHeld?"持有中":"尚未获得",lastEvent:null};
    const changes=project().chapters.flatMap(ch=>(ch.events||[]).filter(event=>eventEffects(event).some(effect=>effect.type==="item"&&effect.itemId===itemId)));
    orderedEvents(changes,point).forEach(event=>{
      eventEffects(event).filter(effect=>effect.type==="item"&&effect.itemId===itemId).forEach(effect=>{
        if(effect.operation==="gain"||effect.operation==="transfer"){out.ownerId=effect.toCharId||effect.charId;out.status="持有中";}
        if(effect.operation==="lose"){out.ownerId="";out.status="遗失";}
        if(effect.operation==="destroy"){out.ownerId="";out.status="损毁";}
      });
      out.lastEvent=event;
    });
    return out;
  }
  function characterSnapshot(charId,chapterId,sceneId="",side="after",order=Infinity,beatId=""){
    const c=charById(charId);if(!c)return null;
    const point={chapterId,sceneId,side,order,beatId};
    const out={...c,displayName:c.initialDisplayName||c.name,stage:c.initialStage||"初始阶段",state:c.initialState||"初始状态",lifeStatus:"alive",disguise:!!c.initialDisguise,readerKnowledge:c.initialReaderKnowledge||"未设置",characterKnowledge:"",knowledgeByChar:Object.fromEntries(project().chars.filter(person=>person.id!==charId).map(person=>[person.id,"unset"])),capabilities:[],abilityStates:{},lastNode:null};
    (c.capabilityCatalog||[]).forEach(cap=>{out.abilityStates[cap.id]=!!cap.initialUnlocked;});
    orderedEvents(getCharacterEvents(charId),point).forEach(event=>{
      let relevant=false;
      eventEffects(event).forEach(effect=>{
        if(effect.type==="character"&&effect.charId===charId){
          Object.entries(effect.fields||{}).forEach(([key,value])=>{out[key]=effect.mode==="append"&&["appearance","personality","speech","background","habits","ability","physique","identity"].includes(key)&&out[key]?String(out[key])+"\n"+String(value):value;});
          if(effect.disguise!==undefined)out.disguise=effect.disguise;
          if(effect.readerKnowledge)out.readerKnowledge=effect.readerKnowledge;
          if(effect.characterKnowledge)out.characterKnowledge=effect.characterKnowledge;
          Object.entries(effect.knowledgeChanges||{}).forEach(([otherId,status])=>{if(otherId!==charId&&charById(otherId))out.knowledgeByChar[otherId]=status;});
          if(effect.stage)out.stage=effect.stage;
          if(effect.state)out.state=effect.state;
          relevant=true;
        }
        if(effect.type==="death"&&effect.charId===charId){out.lifeStatus="deceased";out.state=effect.state||"已故";relevant=true;}
        if(effect.type==="capability"&&effect.charId===charId){out.capabilities.push(effect);if(effect.capabilityId)out.abilityStates[effect.capabilityId]=effect.operation!=="lock";relevant=true;}
        if(effect.type==="knowledge"&&effect.subjectId===charId){if(effect.observerId==="reader")out.readerKnowledge=readerKnowledgeLabels[effect.value]||effect.value;else if(charById(effect.observerId))out.knowledgeByChar[effect.observerId]=effect.value;relevant=true;}
        if(effect.type==="item"&&[effect.charId,effect.fromCharId,effect.toCharId].includes(charId))relevant=true;
      });
      if(relevant)out.lastNode=event;
    });
    out.items=(project().items||[]).map(item=>itemStateAt(item.id,point)).filter(item=>item?.ownerId===charId);
    return out;
  }
  function relationSnapshot(rel,chapterId,sceneId="",side="after",order=Infinity,beatId=""){
    if(!rel)return null;
    const out={active:rel.initialActive!==false,state:rel.initialActive===false?"尚未建立":"尚未记录变化",note:rel.note||"补充关系背景",lastNode:null};
    const events=project().chapters.flatMap(ch=>(ch.events||[]).filter(event=>eventEffects(event).some(effect=>effect.type==="relation"&&effect.relationId===rel.id)));
    orderedEvents(events,{chapterId,sceneId,side,order,beatId}).forEach(event=>eventEffects(event).filter(effect=>effect.type==="relation"&&effect.relationId===rel.id).forEach(effect=>{
      if(effect.operation==="start")out.active=true;
      if(effect.operation==="end")out.active=false;
      out.state=effect.state||(out.active?"已建立":"已结束");out.note=effect.note||event.note||out.note;out.lastNode=event;
    }));
    return out;
  }
  function relationHistory(rel){
    if(!rel)return [];
    return project().chapters.flatMap(ch=>(ch.events||[]).flatMap(event=>eventEffects(event).filter(effect=>effect.type==="relation"&&effect.relationId===rel.id).map(effect=>({...effect,eventId:event.id,title:event.title,chapterId:ch.id,sceneId:event.sceneId,beatId:event.beatId,beat:event.beat,order:event.order,note:effect.note||event.note})))).sort((a,b)=>compareStoryPoints(storyPoint(a.chapterId,a.sceneId,"after",a.order||0,a.beatId),storyPoint(b.chapterId,b.sceneId,"after",b.order||0,b.beatId)));
  }
  function addTimelineEvent(chapterId,event){
    const ch=storyChapter(chapterId);if(!ch)return null;
    ch.events=Array.isArray(ch.events)?ch.events:[];
    const full={id:uid(),chapterId,sceneId:"",beatId:"",status:"confirmed",...event};
    if(!Array.isArray(full.effects))full.effects=[legacyEffect(full)];
    full.type=full.effects.length>1?"ensemble":full.effects[0]?.type||"character";
    if(!Number.isFinite(full.order))full.order=nextStoryOrder(chapterId,full.sceneId,full.beatId);
    ch.events.push(full);return full;
  }
  function buildCharacterNode(ch,d){
    const person=charById(d.charId);
    if(!ch||!person)return {error:"先选择要变化的人物"};
    if(d.eventType==="capability"||d.eventType==="item")return {error:"能力与道具请使用下方的故事事件表单"};
    const sceneId=d.sceneId||"",order=nextStoryOrder(ch.id,sceneId);
    if(sceneId&&!(ch.scenes||[]).some(s=>s.id===sceneId))return {error:"锚点场景已不存在，请重新选择"};
    const previous=characterSnapshot(person.id,ch.id,sceneId,"before",order),fields={};
    if(d.eventType==="death"&&previous?.lifeStatus==="deceased")return {error:"该角色在此位置此前已故去"};
    ["displayName","appearance","personality","speech","role","identity","physique","background","ability","habits","tags"].forEach(key=>{
      let value=d[key];
      if(key==="tags"&&typeof value==="string")value=value.split(/[、,，]/).map(x=>x.trim()).filter(Boolean);
      if(value!==undefined&&value!==""&&JSON.stringify(value)!==JSON.stringify(previous?.[key]??""))fields[key]=value;
    });
    const stage=String(d.stage||"").trim(),stateText=d.eventType==="death"?"已故":String(d.state||"").trim();
    const readerKnowledge=d.readerKnowledge&&d.readerKnowledge!=="沿用此前认知"&&d.readerKnowledge!==previous?.readerKnowledge?d.readerKnowledge:"";
    const characterKnowledge=String(d.characterKnowledge||"").trim();
    const disguiseChanged=(!!d.disguiseTouched||!!d.disguise)&&!!d.disguise!==!!previous?.disguise;
    const knowledgeChanges=Object.fromEntries(Object.entries(d.knowledgeChanges||{}).filter(([id,status])=>id!==person.id&&charById(id)&&status&&status!=="inherit"&&status!==previous?.knowledgeByChar?.[id]));
    const changed=Object.keys(fields).length||(stage&&stage!==previous?.stage)||(stateText&&stateText!==previous?.state)||readerKnowledge||(characterKnowledge&&characterKnowledge!==previous?.characterKnowledge)||Object.keys(knowledgeChanges).length||disguiseChanged||d.eventType==="death";
    if(!changed)return {error:"没有确认实际变化；仅填写原因不会创建节点"};
    const node={id:uid(),chapterId:ch.id,sceneId,order,type:d.eventType==="death"?"death":"character",mode:d.mode==="append"?"append":"replace",fields,beat:String(d.beat||"").trim(),note:String(d.note||"").trim()||"人物状态变化"};
    if(stage&&stage!==previous?.stage)node.stage=stage;
    if(stateText&&stateText!==previous?.state)node.state=stateText;
    if(readerKnowledge)node.readerKnowledge=readerKnowledge;
    if(characterKnowledge&&characterKnowledge!==previous?.characterKnowledge)node.characterKnowledge=characterKnowledge;
    if(Object.keys(knowledgeChanges).length)node.knowledgeChanges=knowledgeChanges;
    if(disguiseChanged)node.disguise=!!d.disguise;
    return {person,node};
  }
  function commitCharacterDraft(ch,d,resetDraft=true){
    const result=buildCharacterNode(ch,d);
    if(result.error){toast(result.error);return false;}
    const {person,node}=result;
    addTimelineEvent(ch.id,{...node,charId:person.id});
    if(resetDraft)ch.characterChangeDraft={charId:person.id,sceneId:node.sceneId,eventType:"character",mode:"replace",displayName:"",appearance:"",personality:"",speech:"",disguise:false,disguiseTouched:false,readerKnowledge:"沿用此前认知",characterKnowledge:"",knowledgeChanges:{},beat:"",note:""};
    return true;
  }
  function validateStoryEvent(ch,d){
    const person=charById(d.charId),sceneId=d.sceneId||"",order=nextStoryOrder(ch.id,sceneId);
    if(!person)return {error:"先选择角色"};
    if(sceneId&&!(ch.scenes||[]).some(s=>s.id===sceneId))return {error:"锚点场景已不存在，请重新选择"};
    const note=String(d.note||"").trim(),base={sceneId,beat:String(d.beat||"").trim(),charId:person.id,note};
    if(d.type==="capability"){
      const cap=person.capabilityCatalog?.find(item=>item.id===d.capabilityId);
      if(!cap)return {error:"先在这位人物的档案中建立并选择能力"};
      const operation=d.capabilityOperation==="lock"?"lock":"unlock";
      const unlocked=characterSnapshot(person.id,ch.id,sceneId,"before",order)?.abilityStates?.[cap.id];
      if(unlocked===(operation==="unlock"))return {error:"此位置的能力已是该状态，无需再记节点"};
      return {event:{...base,type:"capability",capabilityId:cap.id,operation,state:operation==="unlock"?"已解锁":"未解锁",note:note||cap.name+(operation==="unlock"?"解锁":"失去")}};
    }
    if(d.type==="item"){
      const item=(project().items||[]).find(entry=>entry.id===d.itemId);
      if(!item)return {error:"先在人物档案中建立并选择重要道具"};
      const before=itemStateAt(item.id,{chapterId:ch.id,sceneId,side:"before",order}),owner=before?.ownerId||"",operation=d.itemOperation;
      if(before?.status==="损毁")return {error:"已损毁的道具不能再次变更归属"};
      if(operation==="gain"&&owner)return {error:"此时道具已有持有人；请使用转交，或先记录遗失"};
      if(operation==="transfer"&&(!owner||!charById(d.toCharId)||owner===d.toCharId))return {error:"转交需要当前持有人和不同的接收人物"};
      if(["lose","destroy"].includes(operation)&&!owner)return {error:"此位置没有持有人，无法记录遗失或损毁"};
      if(!["gain","transfer","lose","destroy"].includes(operation))return {error:"请选择道具变化方式"};
      const toCharId=operation==="gain"?person.id:operation==="transfer"?d.toCharId:"";
      return {event:{...base,type:"item",charId:owner||person.id,fromCharId:owner,toCharId,itemId:item.id,operation,state:{gain:"获得",transfer:"转交",lose:"遗失",destroy:"损毁"}[operation],note:note||item.name+" · "+{gain:"获得",transfer:"转交",lose:"遗失",destroy:"损毁"}[operation]}};
    }
    if(d.type==="death"){
      if(characterSnapshot(person.id,ch.id,sceneId,"before",order)?.lifeStatus==="deceased")return {error:"该角色在此位置此前已故去"};
      return {event:{...base,type:"death",state:"已故",note:note||"角色故去"}};
    }
    const stateText=String(d.state||"").trim();
    if(!stateText)return {error:"请填写实际发生的状态变化"};
    if(characterSnapshot(person.id,ch.id,sceneId,"before",order)?.state===stateText)return {error:"此位置已是该状态，无需再记节点"};
    return {event:{...base,type:"character",state:stateText,note:note||stateText}};
  }
  function commitStoryEvent(ch,d){
    const result=validateStoryEvent(ch,d);
    if(result.error){toast(result.error);return false;}
    addTimelineEvent(ch.id,result.event);
    return true;
  }
  function validateRelationDraft(ch,d){
    const rel=relationById(d.relationId),sceneId=d.sceneId||"",stateText=String(d.state||"").trim();
    if(!rel)return {error:"请先选择一段关系"};
    if(sceneId&&!(ch.scenes||[]).some(s=>s.id===sceneId))return {error:"锚点场景已不存在，请重新选择"};
    if(!stateText)return {error:"请填写变化后的关系状态"};
    const previous=relationSnapshot(rel,ch.id,sceneId,"before",nextStoryOrder(ch.id,sceneId));
    if(!previous?.active)return {error:"此位置关系尚未建立；请在剧情事件中先记录建立"};
    if(previous.state===stateText)return {error:"此位置的关系已是该状态"};
    return {rel,node:{id:uid(),chapterId:ch.id,sceneId,order:nextStoryOrder(ch.id,sceneId),beat:String(d.beat||"").trim(),state:stateText,note:String(d.note||"").trim()}};
  }
  function commitRelationDraft(ch,d,resetDraft=true){
    const result=validateRelationDraft(ch,d);
    if(result.error){toast(result.error);return false;}
    addTimelineEvent(ch.id,{...result.node,type:"relation",relationId:result.rel.id,fromCharId:relationEndpointType(result.rel,"from")==="character"?result.rel.from:"",toCharId:relationEndpointType(result.rel,"to")==="character"?result.rel.to:""});
    if(resetDraft)ch.relationChangeDraft={relationId:result.rel.id,sceneId:result.node.sceneId,state:"",note:"",beat:""};
    return true;
  }
  const compositeFieldLabels={state:"此刻状态",stage:"剧情阶段",displayName:"对外名字",identity:"身份信息",appearance:"外貌",personality:"性格",speech:"说话方式",disguise:"伪装状态"};
  const readerKnowledgeLabels={unaware:"读者尚未知情",suspect:"读者开始怀疑",knows:"读者已知真相",misinformed:"读者被误导"};
  function newCompositeEffect(type){
    const p=project(),first=p.chars[0];
    if(type==="lore")return {type,loreId:p.lore?.[0]?.id||"",field:"state",value:""};
    if(type==="character")return {type,charId:first?.id||"",field:"state",value:""};
    if(type==="knowledge")return {type,subjectId:first?.id||"",observerId:"reader",value:"suspect"};
    if(type==="relation")return {type,relationId:p.relations[0]?.id||"",operation:"change",state:""};
    if(type==="item")return {type,itemId:p.items?.[0]?.id||"",operation:"gain",toCharId:first?.id||""};
    if(type==="capability")return {type,charId:first?.id||"",capabilityId:first?.capabilityCatalog?.[0]?.id||"",operation:"unlock"};
    return {type:"death",charId:first?.id||""};
  }
  function validateCompositeDraft(ch,d){
    const title=String(d.title||"").trim(),sceneId=d.sceneId||"",beatId=d.beatId||"",note=String(d.note||"").trim();
    if(!title)return {error:"先给这件剧情事件命名"};
    const scene=(ch.scenes||[]).find(item=>item.id===sceneId);
    if(sceneId&&!scene)return {error:"锚点场景已不存在"};
    if(beatId&&(!scene||(scene.beats||[]).every(beat=>beat.id!==beatId)))return {error:"锚点节拍已不存在"};
    if(!Array.isArray(d.effects)||!d.effects.length)return {error:"至少添加一项实际影响"};
    const order=nextStoryOrder(ch.id,sceneId,beatId),point={chapterId:ch.id,sceneId,beatId,side:"before",order};
    const effects=[],changes=[],used=new Set(),characters=new Map(),relations=new Map(),items=new Map(),loreStates=new Map();
    const personState=id=>{if(!characters.has(id)){const snap=characterSnapshot(id,ch.id,sceneId,"before",order,beatId);if(!snap)return null;characters.set(id,{...snap,knowledgeByChar:{...snap.knowledgeByChar},abilityStates:{...snap.abilityStates}});}return characters.get(id);};
    const relationState=id=>{if(!relations.has(id)){const rel=relationById(id);if(!rel)return null;relations.set(id,{...relationSnapshot(rel,ch.id,sceneId,"before",order,beatId)});}return relations.get(id);};
    const itemState=id=>{if(!items.has(id)){const snap=itemStateAt(id,point);if(!snap)return null;items.set(id,{...snap});}return items.get(id);};
    const loreState=id=>{if(!loreStates.has(id)){const snap=loreSnapshot(id,ch.id,sceneId,"before",order,beatId);if(!snap)return null;loreStates.set(id,{...snap});}return loreStates.get(id);};
    for(const raw of d.effects){
      const type=raw.type,person=charById(raw.charId);
      if(type==="lore"){
        const entry=loreById(raw.loreId),field=raw.field,value=String(raw.value||"").trim(),state=loreState(raw.loreId),key="lore:"+raw.loreId+":"+field;
        if(!entry||!state)return {error:"请选择有效的世界设定"};
        if(!Object.hasOwn(loreChangeFields,field))return {error:"请选择有效的设定字段"};
        if(!value)return {error:"请填写「"+loreChangeFields[field]+"」的新值"};
        if(used.has(key))return {error:"同一事件中同一设定字段只能变化一次"};
        if(state[field]===value)return {error:entry.name+"的「"+loreChangeFields[field]+"」没有变化"};
        used.add(key);changes.push({label:entry.name+" · "+loreChangeFields[field],before:String(state[field]||"未设置"),after:value});
        state[field]=value;effects.push({type,loreId:entry.id,field,value});
      }else if(type==="character"){
        if(!person)return {error:"人物影响缺少有效角色"};
        const field=raw.field;if(!Object.hasOwn(compositeFieldLabels,field))return {error:"请选择有效的人物字段"};
        const state=personState(person.id),value=field==="disguise"?raw.value==="true":String(raw.value||"").trim(),key="character:"+person.id+":"+field;
        if(field!=="disguise"&&!value)return {error:"请填写「"+compositeFieldLabels[field]+"」的新值"};
        if(used.has(key))return {error:"同一事件中同一人物字段只能变化一次"};
        if(state[field]===value)return {error:person.name+"的「"+compositeFieldLabels[field]+"」没有变化"};
        used.add(key);changes.push({label:person.name+" · "+compositeFieldLabels[field],before:field==="disguise"?(state.disguise?"伪装中":"未伪装"):String(state[field]||"未设置"),after:field==="disguise"?(value?"伪装中":"未伪装"):value});
        state[field]=value;
        effects.push({type,charId:person.id,...(field==="state"||field==="stage"||field==="disguise"?{[field]:value}:{fields:{[field]:value}})});
      }else if(type==="knowledge"){
        const subject=charById(raw.subjectId),observer=raw.observerId,who=observer==="reader"?"读者":charById(observer)?.name;
        if(!subject||!who||observer===subject.id)return {error:"认知变化需要有效的对象和不同的知情者"};
        if(!Object.hasOwn(knowledgeLabels,raw.value)||raw.value==="unset")return {error:"请选择新的认知状态"};
        const state=personState(subject.id),key="knowledge:"+subject.id+":"+observer,before=observer==="reader"?state.readerKnowledge:state.knowledgeByChar[observer],after=observer==="reader"?readerKnowledgeLabels[raw.value]:raw.value;
        if(used.has(key))return {error:"同一知情者在事件中只能更新一次认知"};
        if(before===after)return {error:who+"对"+subject.name+"的认知没有变化"};
        used.add(key);changes.push({label:who+"对"+subject.name+"的认知",before:observer==="reader"?before:(knowledgeLabels[before]||"未记录"),after:observer==="reader"?after:knowledgeLabels[after]});
        if(observer==="reader")state.readerKnowledge=after;else state.knowledgeByChar[observer]=after;
        effects.push({type,subjectId:subject.id,observerId:observer,value:raw.value});
      }else if(type==="relation"){
        const rel=relationById(raw.relationId),state=relationState(raw.relationId),operation=raw.operation||"change",value=String(raw.state||"").trim(),key="relation:"+raw.relationId;
        if(!rel||!state)return {error:"请选择有效的关系类型"};
        if(used.has(key))return {error:"同一关系在事件中只能变化一次"};
        if(operation==="start"&&state.active)return {error:"这段关系在此位置已经建立"};
        if(operation!=="start"&&!state.active)return {error:"这段关系在此位置尚未建立"};
        if(operation==="change"&&(!value||value===state.state))return {error:"请填写不同于此前的关系状态"};
        if(!["start","change","end"].includes(operation))return {error:"请选择有效的关系变化"};
        const next=operation==="end"?"已结束":value||(operation==="start"?"已建立":state.state);
        used.add(key);changes.push({label:relationPairLabel(rel)+" · "+rel.label,before:state.active?state.state:"尚未建立",after:next});
        state.active=operation!=="end";state.state=next;
        effects.push({type,relationId:rel.id,operation,state:next});
      }else if(type==="item"){
        const entry=(project().items||[]).find(item=>item.id===raw.itemId),state=itemState(raw.itemId),operation=raw.operation,recipient=charById(raw.toCharId),key="item:"+raw.itemId;
        if(!entry||!state)return {error:"请选择有效的道具"};
        if(used.has(key))return {error:"同一道具在事件中只能转移一次"};
        if(state.status==="损毁")return {error:"已损毁的道具不能再次变化"};
        if(operation==="gain"&&(!recipient||state.ownerId))return {error:"获得需要接收人物，且道具此前无人持有"};
        if(operation==="transfer"&&(!recipient||!state.ownerId||recipient.id===state.ownerId))return {error:"转交需要当前持有人和不同的接收人物"};
        if(["lose","destroy"].includes(operation)&&!state.ownerId)return {error:"此位置道具无人持有，无法遗失或损毁"};
        if(!["gain","transfer","lose","destroy"].includes(operation))return {error:"请选择道具变化方式"};
        const before=state.ownerId?charById(state.ownerId)?.name||"人物":state.status,fromCharId=state.ownerId,toCharId=["gain","transfer"].includes(operation)?recipient.id:"";
        state.ownerId=toCharId;state.status=operation==="destroy"?"损毁":operation==="lose"?"遗失":"持有中";
        used.add(key);changes.push({label:"道具 · "+entry.name,before,after:toCharId?recipient.name:state.status});
        effects.push({type,itemId:entry.id,operation,charId:fromCharId||toCharId,fromCharId,toCharId});
      }else if(type==="capability"){
        const cap=person?.capabilityCatalog?.find(item=>item.id===raw.capabilityId),state=person&&personState(person.id),operation=raw.operation,key="capability:"+raw.charId+":"+raw.capabilityId;
        if(!cap||!state)return {error:"先在对应人物档案中建立并选择能力"};
        if(used.has(key))return {error:"同一能力在事件中只能变化一次"};
        if(!["unlock","lock"].includes(operation)||state.abilityStates[cap.id]===(operation==="unlock"))return {error:"能力在此位置已是该状态"};
        used.add(key);changes.push({label:person.name+" · "+cap.name,before:state.abilityStates[cap.id]?"已解锁":"未解锁",after:operation==="unlock"?"已解锁":"未解锁"});
        state.abilityStates[cap.id]=operation==="unlock";effects.push({type,charId:person.id,capabilityId:cap.id,operation});
      }else if(type==="death"){
        const state=person&&personState(person.id),key="death:"+raw.charId;
        if(!state)return {error:"故去事件缺少有效角色"};
        if(used.has(key)||state.lifeStatus==="deceased")return {error:"该角色在此位置此前已故去"};
        used.add(key);changes.push({label:person.name+" · 生命状态",before:"存活",after:"已故"});state.lifeStatus="deceased";
        effects.push({type,charId:person.id,state:"已故"});
      }else return {error:"未知的事件影响类型"};
    }
    return {event:{id:uid(),chapterId:ch.id,sceneId,beatId,order,title,note,effects},changes};
  }
  function commitCompositeDraft(ch,d,resetDraft=true){
    const result=validateCompositeDraft(ch,d);
    if(result.error){toast(result.error);return false;}
    addTimelineEvent(ch.id,result.event);
    if(d.proposalId)ch.changeProposals=ch.changeProposals.filter(item=>item.id!==d.proposalId);
    if(resetDraft)ch.compositeDraft={title:"",sceneId:d.sceneId||"",beatId:d.beatId||"",note:"",effects:[]};
    return true;
  }
  function effectSummary(effect){
    if(effect.type==="lore")return "世界 · "+(loreById(effect.loreId)?.name||"设定")+" · "+(loreChangeFields[effect.field]||"变化");
    if(effect.type==="character"){
      const keys=[...Object.keys(effect.fields||{}),...(["stage","state","disguise"].filter(key=>effect[key]!==undefined))];
      return (charById(effect.charId)?.name||"人物")+" · "+(keys.map(key=>compositeFieldLabels[key]||key).join("、")||"状态");
    }
    if(effect.type==="knowledge")return (effect.observerId==="reader"?"读者":charById(effect.observerId)?.name||"人物")+"认知 · "+(charById(effect.subjectId)?.name||"人物");
    if(effect.type==="relation")return "关系 · "+(relationById(effect.relationId)?.label||"关系类型");
    if(effect.type==="item")return "道具 · "+((project().items||[]).find(item=>item.id===effect.itemId)?.name||"重要道具");
    if(effect.type==="capability")return "能力 · "+(charById(effect.charId)?.capabilityCatalog?.find(cap=>cap.id===effect.capabilityId)?.name||"能力");
    if(effect.type==="death")return (charById(effect.charId)?.name||"人物")+"故去";
    return "变化";
  }
  function eventImpactRows(event,viewerId=""){
    const point={chapterId:event.chapterId,sceneId:event.sceneId||"",beatId:event.beatId||"",order:event.order};
    const before={...point,side:"before"},after={...point,side:"after"},rows=[];
    eventEffects(event).forEach(effect=>{
      if(viewerId&&!effectAffectsCharacter(effect,viewerId))return;
      if(effect.type==="lore"){
        const old=loreSnapshot(effect.loreId,before.chapterId,before.sceneId,before.side,before.order,before.beatId),now=loreSnapshot(effect.loreId,after.chapterId,after.sceneId,after.side,after.order,after.beatId);
        rows.push({label:effectSummary(effect),before:String(old?.[effect.field]||"未设置"),after:String(now?.[effect.field]||"未设置")});
      }else if(effect.type==="character"){
        const old=characterSnapshot(effect.charId,before.chapterId,before.sceneId,before.side,before.order,before.beatId),now=characterSnapshot(effect.charId,after.chapterId,after.sceneId,after.side,after.order,after.beatId);
        if(viewerId&&effect.charId!==viewerId){rows.push({label:(charById(viewerId)?.name||"人物")+"对"+(charById(effect.charId)?.name||"人物")+"的认知",before:knowledgeLabels[old?.knowledgeByChar?.[viewerId]]||"未记录",after:knowledgeLabels[now?.knowledgeByChar?.[viewerId]]||"未记录"});return;}
        [...Object.keys(effect.fields||{}),...(["stage","state","disguise"].filter(key=>effect[key]!==undefined))].forEach(key=>rows.push({label:(charById(effect.charId)?.name||"人物")+" · "+(compositeFieldLabels[key]||key),before:String(old?.[key]??"未设置"),after:String(now?.[key]??"未设置")}));
        if(effect.readerKnowledge)rows.push({label:"读者认知",before:old?.readerKnowledge,after:now?.readerKnowledge});
        Object.keys(effect.knowledgeChanges||{}).filter(id=>!viewerId||id===viewerId).forEach(id=>rows.push({label:(charById(id)?.name||"人物")+"的认知",before:knowledgeLabels[old?.knowledgeByChar?.[id]]||"未记录",after:knowledgeLabels[now?.knowledgeByChar?.[id]]||"未记录"}));
      }else if(effect.type==="knowledge"){
        const old=characterSnapshot(effect.subjectId,before.chapterId,before.sceneId,before.side,before.order,before.beatId),now=characterSnapshot(effect.subjectId,after.chapterId,after.sceneId,after.side,after.order,after.beatId),reader=effect.observerId==="reader";
        rows.push({label:effectSummary(effect),before:reader?old?.readerKnowledge:knowledgeLabels[old?.knowledgeByChar?.[effect.observerId]],after:reader?now?.readerKnowledge:knowledgeLabels[now?.knowledgeByChar?.[effect.observerId]]});
      }else if(effect.type==="relation"){
        const rel=relationById(effect.relationId),old=relationSnapshot(rel,before.chapterId,before.sceneId,before.side,before.order,before.beatId),now=relationSnapshot(rel,after.chapterId,after.sceneId,after.side,after.order,after.beatId);
        rows.push({label:effectSummary(effect),before:old?.active?old.state:"尚未建立",after:now?.active?now.state:"已结束"});
      }else if(effect.type==="item"){
        const old=itemStateAt(effect.itemId,before),now=itemStateAt(effect.itemId,after),owner=item=>item?.ownerId?charById(item.ownerId)?.name||"人物":item?.status||"未持有";
        rows.push({label:effectSummary(effect),before:owner(old),after:owner(now)});
      }else if(effect.type==="capability"){
        const old=characterSnapshot(effect.charId,before.chapterId,before.sceneId,before.side,before.order,before.beatId),now=characterSnapshot(effect.charId,after.chapterId,after.sceneId,after.side,after.order,after.beatId);
        rows.push({label:effectSummary(effect),before:old?.abilityStates?.[effect.capabilityId]?"已解锁":"未解锁",after:now?.abilityStates?.[effect.capabilityId]?"已解锁":"未解锁"});
      }else if(effect.type==="death")rows.push({label:effectSummary(effect),before:"存活",after:"已故"});
    });
    return rows;
  }
  function openCompositeReview(ch,d,onConfirm){
    const result=validateCompositeDraft(ch,d);
    if(result.error){toast(result.error);return;}
    const modal=$("#aiOverlay"),dlg=$(".dialog",modal),rows=result.changes.map(change=>'<div class="cw-impact-row"><span>'+esc(change.label)+'</span><em>'+esc(change.before||"未设置")+'</em><b>→</b><strong>'+esc(change.after||"未设置")+'</strong></div>').join("");
    dlg.classList.remove("cast-picker-dialog");
    dlg.innerHTML='<div class="dialog-head"><div><h2>确认剧情事实</h2><div class="card-note">'+esc(eventLocation(result.event))+' · '+esc(result.event.title)+'</div></div><button type="button" data-close-composite aria-label="关闭">×</button></div><div class="dialog-body cw-review-body"><p class="card-note">以下变化将从这个位置起生效；更早的位置保持原状。</p>'+rows+'</div><div class="dialog-foot"><span class="card-note">'+result.event.effects.length+' 项影响 · 同一次确认</span><div><button type="button" class="btn" data-close-composite>返回编辑</button><button type="button" class="btn primary" data-confirm-composite>确认事件</button></div></div>';
    modal.classList.add("show");$$('[data-close-composite]',dlg).forEach(button=>button.onclick=()=>modal.classList.remove("show"));
    $('[data-confirm-composite]',dlg).onclick=()=>{modal.classList.remove("show");onConfirm();};
  }
  function renderCharacterInventory(p,c){
    if(!c)return "";
    const items=(p.items||[]).filter(item=>item.initialOwnerId===c.id),capabilities=c.capabilityCatalog||[];
    const itemRows=items.map(item=>'<div class="cw-catalog-row"><span><b>'+esc(item.name)+'</b><small>'+esc(item.note||"重要道具")+' · '+(item.initialHeld?"起点持有":"等待剧情获得")+'</small></span><button type="button" class="btn small" data-remove-item="'+esc(item.id)+'">移除</button></div>').join("");
    const abilityRows=capabilities.map(cap=>'<div class="cw-catalog-row"><span><b>'+esc(cap.name)+'</b><small>'+esc(cap.note||"能力")+'</small></span><em class="'+(cap.initialUnlocked?"unlocked":"locked")+'">起点'+(cap.initialUnlocked?"已解锁":"未解锁")+'</em><button type="button" class="btn small" data-remove-capability="'+esc(cap.id)+'">移除</button></div>').join("");
    return '<section class="cw-catalog-panel"><div class="cw-section-head"><div><strong>起点道具与能力</strong><small>仅登记重要资源；后续归属与解锁由确认事件决定。</small></div></div><div class="cw-catalog-grid"><section><h3>重要道具</h3>'+(itemRows||'<div class="card-note">尚无重要道具。</div>')+'<div class="inventory-add"><input data-new-item-name placeholder="道具名称"><input data-new-item-note placeholder="用途 / 设定"><label><input type="checkbox" data-new-item-held checked> 起点持有</label><button class="btn small" data-add-item>＋ 添加</button></div></section><section><h3>能力目录</h3>'+(abilityRows||'<div class="card-note">尚未拆分能力条目。</div>')+'<div class="cw-capability-add"><input data-new-capability-name placeholder="能力名称"><input data-new-capability-note placeholder="限制 / 用途"><label><input type="checkbox" data-new-capability-unlocked> 起点已解锁</label><button class="btn small" data-add-capability>＋ 添加</button></div></section></div></section>';
  }
  function relationshipEditTools(rel){
    return '<div class="relation-edit-tools"><div class="field"><label>关系类型</label><input data-rel-field="label" data-rel-id="'+esc(rel.id)+'" value="'+esc(rel.label||"关联")+'"></div><div class="field"><label>连线方向</label><select data-rel-field="direction" data-rel-id="'+esc(rel.id)+'"><option value="both" '+(rel.direction!=="forward"?"selected":"")+'>双向</option><option value="forward" '+(rel.direction==="forward"?"selected":"")+'>起点 → 终点</option></select></div><div class="field full"><label>关系背景</label><textarea data-rel-field="note" data-rel-id="'+esc(rel.id)+'" placeholder="记录关系如何形成、有哪些约束">'+esc(rel.note||"")+'</textarea></div><button type="button" class="btn small danger-text" data-remove-network-relation="'+esc(rel.id)+'">移除这条关系类型</button></div>';
  }
  function chapterLabel(ch){return ch?"第 "+ch.number+" 章 · "+ch.title:"基础人物卡";}
  function eventTone(event){return ["death","capability","item","relation","lore","ensemble"].includes(event.type)?event.type:"character";}
  function eventTitle(event){
    if(event.title)return event.title;
    if(event.type==="ensemble")return event.title||"多项变化";
    if(event.type==="death")return "角色故去";
    if(event.type==="capability"){
      const cap=charById(event.charId)?.capabilityCatalog?.find(x=>x.id===event.capabilityId);
      return "能力 · "+(cap?.name||event.state||"状态变化");
    }
    if(event.type==="item"){
      const item=(project().items||[]).find(x=>x.id===event.itemId);
      return "道具 · "+(item?.name||event.itemName||"归属变化");
    }
    if(event.type==="relation")return "关系 · "+(relationById(event.relationId)?.label||"状态变化");
    if(event.fields?.displayName)return "身份 · "+event.fields.displayName;
    if(event.stage)return "阶段 · "+event.stage;
    return "人物状态变化";
  }
  function eventLocation(event){
    const ch=storyChapter(event.chapterId),scene=ch?.scenes?.find(s=>s.id===event.sceneId);
    const beat=scene?.beats?.find(item=>item.id===event.beatId);
    return (ch?"第 "+ch.number+" 章":"未定位章节")+(scene?" · "+(scene.title||"场景"):" · 章末")+(beat?" · "+(beat.text||"节拍")+"后":event.beat?" · "+event.beat:"");
  }
  const knowledgeLabels={unset:"未记录",unaware:"不知情",suspect:"有所怀疑",knows:"知晓真相",misinformed:"被误导"};
  function renderKnowledgeDraft(ch){
    const d=ch.characterChangeDraft||{},subject=charById(d.charId),others=project().chars.filter(person=>person.id!==subject?.id);
    if(!subject||!others.length)return '<div class="cw-knowledge-editor"><strong>其他人物认知</strong><p class="card-note">创建更多人物卡后，可分别记录谁知情、谁怀疑。</p></div>';
    const previous=characterSnapshot(subject.id,ch.id,d.sceneId||"","before",nextStoryOrder(ch.id,d.sceneId||""));
    return '<div class="cw-knowledge-editor"><div class="cw-section-head"><strong>其他人物认知</strong><small>只记录在此事件中真正改变的认知；“沿用”不产生变化</small></div><div class="cw-knowledge-options">'+others.map(person=>'<label><span>'+esc(person.name)+'</span><small>此前：'+esc(knowledgeLabels[previous?.knowledgeByChar?.[person.id]]||"未记录")+'</small><select data-knowledge-person="'+esc(person.id)+'"><option value="inherit">沿用此前</option>'+Object.entries(knowledgeLabels).filter(([key])=>key!=="unset").map(([key,label])=>'<option value="'+key+'" '+(d.knowledgeChanges?.[person.id]===key?"selected":"")+'>'+label+'</option>').join("")+'</select></label>').join("")+'</div></div>';
  }
  function renderCharacterWorkspace(p,c){
    const pending=p.chapters.reduce((n,ch)=>n+(ch.changeProposals||[]).length,0);
    const people=p.chars.map((person,i)=>'<button type="button" data-char="'+esc(person.id)+'" class="cw-person-choice '+(person.id===c?.id&&!personCreating?'active':'')+'"><span class="avatar" style="background:'+esc(person.color||avatarColors[i%avatarColors.length])+'">'+esc((person.name||'？').slice(0,1))+'</span><span><strong>'+esc(person.name)+'</strong><small>'+esc(person.role||'人物')+'</small></span></button>').join('');
    const index='<aside class="card cw-person-index"><div class="cw-person-index-head"><strong>人物</strong><span class="chip">'+p.chars.length+'</span></div><label class="cw-person-search"><span>搜索人物</span><input id="characterSearch" type="search" placeholder="姓名、身份或标签" autocomplete="off"></label><div class="cw-person-scroll">'+(people||'<p class="card-note">还没有人物卡。</p>')+'</div><p class="cw-person-no-results" hidden>没有匹配人物</p><div class="cw-person-index-foot">'+pending+' 条变化待确认 · 只在大纲确认后写入进程</div></aside>';
    const panelTitle=personCreating?'新建人物卡':c?.name||'人物资料';
    const panelSub=personCreating?'填写故事起点的完整资料，确认后才创建人物。':personPanel==='progression'?'已确认事件与该位置的人物卡并排对应。':'故事起点资料；后续变化不会覆盖这里。';
    const header='<header class="cw-character-panel-head"><div class="cw-character-panel-title"><span class="avatar" style="background:'+esc(c?.color||avatarColors[0])+'">'+esc(personCreating?'＋':(c?.name||'？').slice(0,1))+'</span><div><h2>'+esc(panelTitle)+'</h2><small>'+esc(panelSub)+'</small></div></div>'+(c&&!personCreating?'<button type="button" class="btn small" data-open-network-node="character:'+esc(c.id)+'">查看关系图 →</button>':'')+'</header>';
    const blank={name:'',role:'',identity:'',tags:[],appearance:'',physique:'',personality:'',background:'',ability:'',habits:'',speech:'',initialDisplayName:'',initialStage:'',initialState:'',initialReaderKnowledge:'',initialDisguise:false};
    const content=personCreating?renderBaseDossier(blank,true):!c?'<div class="empty">从上方新建一张人物卡，填写完整的起点资料。</div>':personPanel==='progression'?renderCharacterProgressionV3(p,c):renderBaseDossier(c)+renderCharacterInventory(p,c);
    return '<div class="cw-character-layout">'+index+'<section class="card cw-character-panel">'+header+'<div class="cw-character-panel-body">'+content+'</div></section></div>';
  }
  function renderSelectedImpact(event,viewerId=""){
    if(!event)return "";
    const effects=viewerId?eventEffects(event).filter(effect=>effectAffectsCharacter(effect,viewerId)):eventEffects(event);
    const rows=eventImpactRows(event,viewerId).map(row=>'<div class="cw-impact-row"><span>'+esc(row.label)+'</span><em>'+esc(row.before||"未设置")+'</em><b>→</b><strong>'+esc(row.after||"未设置")+'</strong></div>').join("");
    return '<section class="cw-selected-impact"><strong>'+(viewerId?'与此人物有关的变化':'此节点的前后影响')+' · '+effects.length+' 项</strong>'+(event.note?'<p>'+esc(event.note)+'</p>':"")+'<div>'+rows+'</div></section>';
  }
  function renderBaseDossier(c,creating=false){
    if(!c)return "";
    const attr=creating?'data-create-char-field':'data-char-field';
    const input=(label,key,value,placeholder='')=>'<div class="field"><label>'+label+'</label><input '+attr+'="'+key+'" value="'+esc(value||'')+'" placeholder="'+esc(placeholder)+'"></div>';
    const tags='<div class="field"><label>人物标签</label><input '+(creating?'data-create-char-field="tags"':'data-char-tags')+' value="'+esc((c.tags||[]).join('、'))+'" placeholder="用顿号分隔多个标签"></div>';
    const resources=creating?'<section class="cw-baseline-block"><h3>起点道具与能力</h3><div class="cw-baseline-grid"><div class="field"><label>起点持有的重要道具</label><textarea data-create-resource="heldItems" placeholder="每行一件"></textarea></div><div class="field"><label>后续待获得的重要道具</label><textarea data-create-resource="pendingItems" placeholder="每行一件"></textarea></div><div class="field"><label>起点已解锁能力</label><textarea data-create-resource="unlockedAbilities" placeholder="每行一项"></textarea></div><div class="field"><label>后续待解锁能力</label><textarea data-create-resource="lockedAbilities" placeholder="每行一项"></textarea></div></div></section><div class="cw-baseline-actions"><button type="button" class="btn" data-cancel-create-character>取消</button><button type="button" class="btn primary" data-save-character>创建人物卡</button></div>':'';
    return '<div class="cw-baseline-editor"><div class="cw-baseline-intro"><div><strong>'+ (creating?'完整人物卡 · 故事起点':'初始人物资料') +'</strong><p>真实身份与对外身份分开记录；确认的剧情变化将在人物进程中按位置计算。</p></div>'+(creating?'':'<button type="button" class="btn small danger-text" data-action="delete-character">移除人物</button>')+'</div><section class="cw-baseline-block"><h3>身份与起点状态</h3><div class="cw-baseline-grid">'+input('姓名','name',c.name,'人物真实姓名')+input('角色类型','role',c.role,'主角、盟友、对手…')+tags+charField('实际身份','identity',c.identity,creating)+input('起点对外名字','initialDisplayName',c.initialDisplayName,'留空沿用真实姓名')+input('起点剧情阶段','initialStage',c.initialStage,'例如：潜入期')+input('起点具体状态','initialState',c.initialState,'例如：右肩旧伤')+input('起点读者认知','initialReaderKnowledge',c.initialReaderKnowledge,'读者此时知道什么')+'<label class="cw-baseline-check"><input type="checkbox" '+attr+'="initialDisguise" '+(c.initialDisguise?'checked':'')+'> 故事起点已处于伪装状态</label></div></section><section class="cw-baseline-block"><h3>外貌与行为</h3><div class="cw-baseline-grid">'+charField('容貌','appearance',c.appearance,creating)+charField('身材 / 体态','physique',c.physique,creating)+charField('性格','personality',c.personality,creating)+charField('习惯 / 行为','habits',c.habits,creating)+charField('语言风格','speech',c.speech,creating)+'</div></section><section class="cw-baseline-block"><h3>经历与能力</h3><div class="cw-baseline-grid">'+charField('背景经历','background',c.background,creating)+charField('能力 / 特长','ability',c.ability,creating)+'</div></section>'+resources+'</div>';
  }
  function characterItemStatesAt(charId,point){
    return (project().items||[]).filter(item=>{
      if(item.initialOwnerId===charId)return true;
      const changes=project().chapters.flatMap(ch=>(ch.events||[]).filter(event=>eventEffects(event).some(effect=>effect.type==='item'&&effect.itemId===item.id)));
      return orderedEvents(changes,point).some(event=>eventEffects(event).some(effect=>effect.type==='item'&&effect.itemId===item.id&&[effect.charId,effect.fromCharId,effect.toCharId].includes(charId)));
    }).map(item=>itemStateAt(item.id,point)).filter(Boolean);
  }
  function personPointOptions(p,c){
    const options=[{id:'start',label:'故事起点',point:{chapterId:'__start__',sceneId:'',beatId:'',side:'after',order:Infinity}}];
    (p.chapters||[]).forEach(ch=>{
      const base={chapterId:ch.id,order:Infinity};
      options.push({id:'chapter:'+ch.id,label:chapterLabel(ch)+' · 章末',point:{...base,sceneId:'',beatId:'',side:'after'}});
      (ch.scenes||[]).forEach(scene=>{
        const label='第 '+ch.number+' 章 · '+(scene.title||'场景');
        ['before','after'].forEach(side=>options.push({id:'scene:'+scene.id+':'+side,label:label+(side==='before'?'之前':'结束后'),point:{...base,sceneId:scene.id,beatId:'',side}}));
        (scene.beats||[]).forEach(beat=>['before','after'].forEach(side=>options.push({id:'beat:'+beat.id+':'+side,label:label+' · '+(beat.text||'节拍')+(side==='before'?'前':'后'),point:{...base,sceneId:scene.id,beatId:beat.id,side}})));
      });
      chapterConfirmedEvents(ch).filter(event=>event.subjectIds.includes(c.id)).forEach(event=>['before','after'].forEach(side=>options.push({id:'event:'+event.id+':'+side,label:eventLocation(event)+' · '+eventTitle(event)+(side==='before'?'前':'后'),point:{chapterId:ch.id,sceneId:event.sceneId||'',beatId:event.beatId||'',side,order:Number.isFinite(event.order)?event.order:0}})));
    });
    return options;
  }
  function renderPersonCompare(p,c,currentKey){
    const options=personPointOptions(p,c),byId=new Map(options.map(option=>[option.id,option]));
    if(!byId.has(personCompareA))personCompareA='start';
    if(!byId.has(personCompareB))personCompareB=byId.has(currentKey)?currentKey:options.at(-1)?.id||'start';
    const a=byId.get(personCompareA),b=byId.get(personCompareB),left=characterSnapshot(c.id,a.point.chapterId,a.point.sceneId,a.point.side,a.point.order,a.point.beatId),right=characterSnapshot(c.id,b.point.chapterId,b.point.sceneId,b.point.side,b.point.order,b.point.beatId);
    const items=point=>characterItemStatesAt(c.id,point).map(item=>item.name+'：'+(item.ownerId===c.id?'持有中':item.ownerId?'由'+(charById(item.ownerId)?.name||'其他人物')+'持有':item.status)).join('；')||'无';
    const abilities=state=>(c.capabilityCatalog||[]).map(cap=>cap.name+'：'+(state.abilityStates[cap.id]?'已解锁':'未解锁')).join('；')||'无';
    const relations=point=>p.relations.filter(rel=>rel.from===c.id||rel.to===c.id).map(rel=>{const state=relationSnapshot(rel,point.chapterId,point.sceneId,point.side,point.order,point.beatId);return rel.label+'：'+state.state;}).join('；')||'无';
    const awareness=state=>p.chars.filter(person=>person.id!==c.id).map(person=>person.name+'：'+(knowledgeLabels[state.knowledgeByChar[person.id]]||'未记录')).join('；')||'无';
    const fields=[['对外名字',left.displayName,right.displayName],['生命状态',left.lifeStatus==='deceased'?'已故':'存活',right.lifeStatus==='deceased'?'已故':'存活'],['剧情阶段',left.stage,right.stage],['此刻状态',left.state,right.state],['伪装状态',left.disguise?'伪装中':'未伪装',right.disguise?'伪装中':'未伪装'],['外貌',left.appearance,right.appearance],['性格',left.personality,right.personality],['说话方式',left.speech,right.speech],['身份信息',left.identity,right.identity],['读者认知',left.readerKnowledge,right.readerKnowledge],['其他人物认知',awareness(left),awareness(right)],['重要道具',items(a.point),items(b.point)],['能力',abilities(left),abilities(right)],['并存关系',relations(a.point),relations(b.point)]];
    const changed=fields.filter(([,x,y])=>String(x||'')!==String(y||''));
    const select=(side,value)=>'<select data-person-compare="'+side+'" aria-label="对比位置 '+side.toUpperCase()+'">'+options.map(option=>'<option value="'+esc(option.id)+'" '+(option.id===value?'selected':'')+'>'+esc(option.label)+'</option>').join('')+'</select>';
    return '<section class="card cw-compare"><div class="cw-section-head"><div><strong>双位置状态对比</strong><small>只对照已确认事件推算的差异；未记录的位置沿用此前状态。</small></div><span class="chip blue">'+changed.length+' 项差异</span></div><div class="cw-compare-pickers"><label>位置 A'+select('a',personCompareA)+'</label><label>位置 B'+select('b',personCompareB)+'</label></div><div class="cw-compare-grid"><div class="cw-compare-heading"><span>字段</span><span>位置 A</span><span>位置 B</span></div>'+(changed.map(([label,x,y])=>'<div class="cw-compare-row"><strong>'+esc(label)+'</strong><span>'+esc(x||'未设置')+'</span><span>'+esc(y||'未设置')+'</span></div>').join('')||'<div class="cw-quiet-row">这两个位置没有已记录的状态差异。</div>')+'</div></section>';
  }
  function renderPersonEditor(p,c){
    if(!personEditorOpen||!c)return '';
    return '<div class="cw-person-editor-layer" role="dialog" aria-modal="true" aria-label="编辑人物起点资料"><button type="button" class="cw-person-editor-scrim" data-close-person-editor aria-label="关闭编辑"></button><aside class="cw-person-editor"><div class="cw-person-editor-head"><div><small>起点资料</small><h2>'+esc(c.name)+'</h2></div><button type="button" data-close-person-editor aria-label="关闭编辑">×</button></div><div class="cw-person-editor-tabs"><button type="button" data-person-editor-section="baseline" class="'+(personEditorSection==='baseline'?'active':'')+'">初始人物卡</button><button type="button" data-person-editor-section="catalog" class="'+(personEditorSection==='catalog'?'active':'')+'">道具与能力目录</button></div><div class="cw-person-editor-body">'+(personEditorSection==='catalog'?renderCharacterInventory(p,c,true):renderBaseDossier(c,true))+'</div></aside></div>';
  }
  function renderCharacterProgressionV2(p,c){
    if(!c)return '<div class="empty">先创建初始人物卡，再从章节大纲确认人物变化。</div>';
    const active=storyChapter(progressionChapterId)||p.chapters.at(-1),events=getCharacterEvents(c.id);
    if(active)progressionChapterId=active.id;
    if(progressionSceneId&&!(active?.scenes||[]).some(scene=>scene.id===progressionSceneId))progressionSceneId='';
    const selected=events.find(event=>event.id===progressionEventId&&event.chapterId===active?.id);
    if(progressionEventId&&!selected)progressionEventId='';
    const sceneId=selected?.sceneId||progressionSceneId||'',scene=(active?.scenes||[]).find(item=>item.id===sceneId);
    if(progressionBeatId&&!(scene?.beats||[]).some(beat=>beat.id===progressionBeatId))progressionBeatId='';
    const beatId=selected?.beatId||progressionBeatId||'',beat=scene?.beats?.find(item=>item.id===beatId);
    const order=Number.isFinite(selected?.order)?selected.order:Infinity;
    const point={chapterId:active?.id||'__start__',sceneId,beatId,order,side:progressionSide},state=characterSnapshot(c.id,point.chapterId,point.sceneId,point.side,point.order,point.beatId);
    const visible=orderedEvents(events,point);
    const sourceFor=key=>[...visible].reverse().find(event=>eventEffects(event).some(effect=>{
      if(effect.type==='character'&&effect.charId===c.id)return Object.hasOwn(effect.fields||{},key)||Object.hasOwn(effect,key);
      if(effect.type==='death'&&effect.charId===c.id)return key==='state'||key==='lifeStatus';
      if(effect.type==='knowledge'&&effect.subjectId===c.id&&effect.observerId==='reader')return key==='readerKnowledge';
      return false;
    }));
    const sourceButton=(event,label)=>event?'<button type="button" class="cw-source-link" data-source-event="'+esc(event.id)+'" title="'+esc(eventLocation(event)+' · '+eventTitle(event))+'" aria-label="查看来源：'+esc(eventLocation(event)+' · '+eventTitle(event))+'">'+esc(label||('第 '+(storyChapter(event.chapterId)?.number||'?')+' 章'))+'</button>':'';
    const sideLabel=selected?'事件':beat?'节拍':'场景';
    const positionLabel=selected?eventLocation(selected)+(progressionSide==='before'?' · 事件前':' · 事件后'):beat?chapterLabel(active)+' · '+(scene.title||'场景')+' · '+(beat.text||'节拍')+(progressionSide==='before'?'前':'后'):scene?chapterLabel(active)+' · '+(scene.title||'场景')+(progressionSide==='before'?'前':'结束后'):active?chapterLabel(active)+' · 章末':'故事起点';
    const positionControls='<div class="cw-position-inline"><div class="cw-position-context"><small>当前查看位置</small><strong>'+esc(positionLabel)+'</strong></div>'+(selected?'<div class="cw-position-side" role="group" aria-label="查看事件前后"><button type="button" data-progression-side="before" class="'+(progressionSide==='before'?'active':'')+'">'+sideLabel+'前</button><button type="button" data-progression-side="after" class="'+(progressionSide==='after'?'active':'')+'">'+sideLabel+'后</button></div>':'<small class="cw-position-hint">点击右侧事件节点查看当时状态</small>')+'</div>';
    const fields=[['外貌','appearance'],['身材 / 体态','physique'],['性格','personality'],['说话方式','speech'],['身份信息','identity'],['行为习惯','habits'],['背景经历','background'],['能力 / 特长','ability']].map(([label,key])=>'<div class="cw-state-field"><div><span>'+label+'</span>'+sourceButton(sourceFor(key))+'</div><p>'+esc(state[key]||'尚未填写')+'</p></div>').join('');
    const resources=characterItemStatesAt(c.id,point).map(item=>{const status=item.ownerId===c.id?'持有中':item.ownerId?'由 '+(charById(item.ownerId)?.name||'其他人物')+' 持有':item.status;return '<div class="cw-resource-row '+(item.ownerId===c.id?'':'departed')+'"><span><b>'+esc(item.name)+'</b><small>'+esc(item.note||'重要道具')+'</small><span class="cw-resource-source">'+sourceButton(item.lastEvent)+'</span></span><em class="'+(item.ownerId===c.id?'':'locked')+'">'+esc(status)+'</em></div>';}).join('');
    const abilities=(c.capabilityCatalog||[]).map(cap=>{const source=[...visible].reverse().find(event=>eventEffects(event).some(effect=>effect.type==='capability'&&effect.charId===c.id&&effect.capabilityId===cap.id));return '<div class="cw-resource-row"><span><b>'+esc(cap.name)+'</b><small>'+esc(cap.note||'能力')+'</small><span class="cw-resource-source">'+sourceButton(source)+'</span></span><em class="'+(state.abilityStates[cap.id]?'':'locked')+'">'+(state.abilityStates[cap.id]?'已解锁':'未解锁')+'</em></div>';}).join('');
    const status='<div class="cw-status-grid"><div><small>剧情阶段</small><strong>'+esc(state.stage||'初始阶段')+'</strong>'+sourceButton(sourceFor('stage'))+'</div><div><small>此刻状态</small><strong>'+esc(state.state||'初始状态')+'</strong>'+sourceButton(sourceFor('state'))+'</div><div><small>对外身份</small><strong>'+esc(state.displayName||c.name)+'</strong>'+sourceButton(sourceFor('displayName'))+'</div></div>';
    const stateHeader='<div class="cw-state-hero"><span class="avatar" style="background:'+esc(c.color||avatarColors[0])+'">'+esc((state.displayName||c.name).slice(0,1))+'</span><div><span class="eyebrow">RESOLVED CHARACTER STATE</span><h2>'+esc(state.displayName||c.name)+'</h2><p>实际人物：'+esc(c.name)+(state.displayName!==c.name?' · 此刻使用别名':'')+'</p></div><span class="cw-life-source"><span class="chip '+(state.lifeStatus==='deceased'?'rose':state.disguise?'amber':'mint')+'">'+(state.lifeStatus==='deceased'?'已故':state.disguise?'伪装中':'存活')+'</span>'+sourceButton(sourceFor('lifeStatus'))+'</span></div>'+positionControls+status;
    const resourcesPanel='<div class="cw-person-detail cw-person-resources"><div class="cw-section-head"><div><strong>道具与能力</strong><small>仅列重要资源，去向与解锁状态按此位置计算。</small></div></div><div class="cw-resource-grid"><section class="cw-resource-section"><div class="cw-section-head"><strong>重要道具</strong></div>'+(resources||'<p class="card-note">此位置尚无关联的重要道具。</p>')+'</section><section class="cw-resource-section"><div class="cw-section-head"><strong>能力解锁</strong></div>'+(abilities||'<p class="card-note">尚未建立能力目录。</p>')+'</section></div></div>';
    const timeline=events.map(event=>{const isSelected=event.id===selected?.id,applied=eventWithin(event,point);return '<div class="cw-timeline-node '+(isSelected?'active ':'')+(applied?'':'future')+'"><button type="button" class="cw-timeline-event" data-progression-event="'+esc(event.id)+'" aria-current="'+(isSelected?'step':'false')+'"><i class="cw-event-dot '+eventTone(event)+'"></i><span><small>'+esc(eventLocation(event))+(applied?'':' · 此位置之后')+'</small><strong>'+esc(eventTitle(event))+'</strong></span><em>'+eventEffects(event).length+' 项</em></button>'+(isSelected?renderSelectedImpact(event):'')+'</div>';}).join('');
    const latest=!selected&&active?.id===p.chapters.at(-1)?.id&&!sceneId&&!beatId;
    const timelinePanel='<aside class="card cw-person-timeline" aria-label="人物变化时间线"><div class="cw-timeline-header"><div><span class="eyebrow">CONFIRMED EVENTS</span><strong>变化时间线</strong><small>每个节点对应一件已确认事件</small></div><span class="chip blue">'+events.length+' 件</span></div><button type="button" class="cw-latest-button '+(latest?'active':'')+'" data-person-latest aria-pressed="'+latest+'">最新状态</button><div class="cw-timeline-list">'+(timeline||'<div class="cw-timeline-empty">尚无已确认变化。状态沿用初始人物卡。</div>')+'</div></aside>';
    const knowledge=p.chars.filter(person=>person.id!==c.id).map(person=>{const source=[...visible].reverse().find(event=>eventEffects(event).some(effect=>effect.type==='knowledge'&&effect.subjectId===c.id&&effect.observerId===person.id||effect.type==='character'&&effect.charId===c.id&&Object.hasOwn(effect.knowledgeChanges||{},person.id)));return '<div class="cw-knowledge-row"><strong>'+esc(person.name)+'</strong><span>'+esc(knowledgeLabels[state.knowledgeByChar[person.id]]||'未记录')+'</span>'+sourceButton(source)+'</div>';}).join('');
    const relations=p.relations.filter(rel=>rel.from===c.id||rel.to===c.id).map(rel=>{const other=charById(rel.from===c.id?rel.to:rel.from),snap=relationSnapshot(rel,point.chapterId,point.sceneId,point.side,point.order,point.beatId);return '<div class="cw-relation-entry"><button type="button" class="cw-relation-row" data-open-relation="'+esc(rel.id)+'"><span>'+esc(other?.name||'人物')+' <b>'+esc(rel.label||'关系')+'</b></span><small>'+esc(snap.state)+'</small></button>'+sourceButton(snap.lastNode)+'</div>';}).join('');
    const knowledgePanel='<div class="cw-person-detail cw-knowledge-card"><div class="cw-section-head"><div><strong>身份与认知</strong><small>真实身份、对外身份和知情情况分别计算。</small></div></div><div class="cw-knowledge-row"><strong>实际人物</strong><span>'+esc(c.name)+'</span></div><div class="cw-knowledge-row"><strong>对外身份</strong><span>'+esc(state.displayName||c.name)+'</span>'+sourceButton(sourceFor('displayName'))+'</div><div class="cw-knowledge-row"><strong>伪装状态</strong><span>'+(state.disguise?'伪装中':'未伪装')+'</span>'+sourceButton(sourceFor('disguise'))+'</div><div class="cw-knowledge-row"><strong>读者认知</strong><span>'+esc(state.readerKnowledge||'未设置')+'</span>'+sourceButton(sourceFor('readerKnowledge'))+'</div><h3>其他人物对真实身份的认知</h3>'+(knowledge||'<p class="card-note">尚无其他人物。</p>')+'</div>';
    const relationsPanel='<div class="cw-person-detail cw-relations-detail"><div class="cw-section-head"><div><strong>并存关系</strong><small>关系类型相互独立，场景焦点不会覆盖其他关系。</small></div></div>'+(relations||'<p class="card-note">尚无已建立的关系类型。</p>')+'</div>';
    const overviewPanel='<div class="cw-person-detail cw-overview-detail"><div class="cw-section-head"><div><strong>人物状态</strong><small>此位置已确认的状态结果</small></div></div><div class="cw-state-fields">'+fields+'</div><p class="cw-origin-note">未标注章节来源的内容沿用初始人物卡。</p></div>';
    const sections=[['overview','概览'],['relations','关系'],['resources','道具与能力'],['knowledge','身份认知']];
    if(!sections.some(([id])=>id===personSection))personSection='overview';
    const tabs='<div class="cw-person-tabs" role="tablist" aria-label="人物资料分类">'+sections.map(([id,label])=>'<button type="button" role="tab" data-person-section="'+id+'" aria-selected="'+(personSection===id)+'" class="'+(personSection===id?'active':'')+'">'+label+'</button>').join('')+'</div>';
    const detail={overview:overviewPanel,relations:relationsPanel,resources:resourcesPanel,knowledge:knowledgePanel}[personSection];
    const statePanel='<section class="card cw-state">'+stateHeader+tabs+detail+'</section>';
    const currentKey=selected?'event:'+selected.id+':'+progressionSide:beatId?'beat:'+beatId+':'+progressionSide:sceneId?'scene:'+sceneId+':'+progressionSide:active?'chapter:'+active.id:'start';
    const people=p.chars.map((person,i)=>'<button type="button" data-char="'+esc(person.id)+'" class="'+(person.id===c.id?'active':'')+'"><span class="avatar" style="background:'+esc(person.color||avatarColors[i%avatarColors.length])+'">'+esc((person.name||'？').slice(0,1))+'</span><span><strong>'+esc(person.name)+'</strong><small>'+esc(person.role||'人物')+'</small></span></button>').join('');
    const picker='<div class="cw-person-picker"><button type="button" class="cw-person-picker-toggle" data-toggle-person-picker aria-expanded="false" aria-controls="cwPersonMenu"><span class="avatar" style="background:'+esc(c.color||avatarColors[0])+'">'+esc((c.name||'？').slice(0,1))+'</span><span><small>当前人物</small><strong class="cw-person-current-name">'+esc(c.name)+'</strong></span><b aria-hidden="true">⌄</b></button><div class="cw-person-menu" id="cwPersonMenu" hidden><label for="characterSearch">搜索人物</label><input id="characterSearch" type="search" placeholder="姓名、身份或标签" autocomplete="off"><div class="cw-person-menu-list">'+people+'</div><p class="cw-person-no-results" hidden>没有匹配人物</p></div></div>';
    const topbar='<div class="cw-person-topbar">'+picker+'<div class="cw-person-top-actions"><button type="button" class="btn small" data-open-person-editor>编辑初始资料</button><button type="button" class="btn small '+(personCompareOpen?'active':'')+'" data-toggle-person-compare aria-expanded="'+personCompareOpen+'">对比位置</button><button type="button" class="btn small" data-jump-outline="'+esc(active?.id||'')+'">记录变化 →</button></div></div>';
    return topbar+'<div class="cw-person-story"><div class="cw-person-state-stack">'+statePanel+(personCompareOpen?renderPersonCompare(p,c,currentKey):'')+'</div>'+timelinePanel+'</div>';
  }
  function renderCharacterProgressionV3(p,c){
    const events=getCharacterEvents(c.id),selected=events.find(event=>event.id===progressionEventId)||events.at(-1)||null;
    progressionEventId=selected?.id||'';
    const sourceButton=event=>event?`<button type="button" class="cw-source-link" data-source-event="${esc(event.id)}" title="${esc(eventLocation(event)+' · '+eventTitle(event))}">第 ${storyChapter(event.chapterId)?.number||'?'} 章</button>`:'<span class="cw-origin">起点</span>';
    const card=(event,expanded)=>{
      const side=expanded?progressionSide:'after';
      const point={chapterId:event.chapterId,sceneId:event.sceneId||'',beatId:event.beatId||'',order:Number.isFinite(event.order)?event.order:0,side};
      const state=characterSnapshot(c.id,point.chapterId,point.sceneId,point.side,point.order,point.beatId);
      if(!expanded)return `<section class="cw-process-card cw-process-preview"><div class="cw-process-card-head"><span class="avatar" style="background:${esc(c.color||avatarColors[0])}">${esc((state.displayName||c.name).slice(0,1))}</span><div><strong>${esc(state.displayName||c.name)}</strong><small>此节点后的状态摘要</small></div><span class="chip ${state.lifeStatus==='deceased'?'rose':state.disguise?'amber':'mint'}">${state.lifeStatus==='deceased'?'已故':state.disguise?'伪装中':'存活'}</span></div><div class="cw-process-preview-status"><span><small>阶段</small><b>${esc(state.stage||'初始阶段')}</b></span><span><small>状态</small><b>${esc(state.state||'初始状态')}</b></span></div></section>`;
      const visible=orderedEvents(events,point);
      const sourceFor=key=>[...visible].reverse().find(entry=>eventEffects(entry).some(effect=>effect.type==='character'&&effect.charId===c.id&&(Object.hasOwn(effect.fields||{},key)||Object.hasOwn(effect,key))||effect.type==='death'&&effect.charId===c.id&&['state','lifeStatus'].includes(key)||effect.type==='knowledge'&&effect.subjectId===c.id&&effect.observerId==='reader'&&key==='readerKnowledge'));
      const field=(label,key)=>`<div class="cw-process-field"><div><span>${label}</span>${sourceButton(sourceFor(key))}</div><p>${esc(state[key]||'尚未填写')}</p></div>`;
      const relations=p.relations.filter(rel=>(relationEndpointType(rel,'from')==='character'&&rel.from===c.id)||(relationEndpointType(rel,'to')==='character'&&rel.to===c.id)).map(rel=>{const otherSide=relationEndpointType(rel,'from')==='character'&&rel.from===c.id?'to':'from',other=relationEndpoint(rel,otherSide),snap=relationSnapshot(rel,point.chapterId,point.sceneId,point.side,point.order,point.beatId);return `<div class="cw-process-fact"><span>${esc(other?.name||'对象')} · ${esc(rel.label||'关系')}</span><strong>${esc(snap.active?snap.state:snap.lastNode?'已结束':'尚未建立')}</strong>${sourceButton(snap.lastNode)}</div>`;}).join('');
      const items=characterItemStatesAt(c.id,point).map(item=>{const status=item.ownerId===c.id?'持有中':item.ownerId?'由 '+(charById(item.ownerId)?.name||'其他人物')+' 持有':item.status;return `<div class="cw-process-fact"><span>${esc(item.name)}</span><strong>${esc(status)}</strong>${sourceButton(item.lastEvent)}</div>`;}).join('');
      const abilities=(c.capabilityCatalog||[]).map(cap=>{const source=[...visible].reverse().find(entry=>eventEffects(entry).some(effect=>effect.type==='capability'&&effect.charId===c.id&&effect.capabilityId===cap.id));return `<div class="cw-process-fact"><span>${esc(cap.name)}</span><strong>${state.abilityStates[cap.id]?'已解锁':'未解锁'}</strong>${sourceButton(source)}</div>`;}).join('');
      const knowledge=p.chars.filter(person=>person.id!==c.id).map(person=>{const source=[...visible].reverse().find(entry=>eventEffects(entry).some(effect=>effect.type==='knowledge'&&effect.subjectId===c.id&&effect.observerId===person.id||effect.type==='character'&&effect.charId===c.id&&Object.hasOwn(effect.knowledgeChanges||{},person.id)));return `<div class="cw-process-fact"><span>${esc(person.name)}的认知</span><strong>${esc(knowledgeLabels[state.knowledgeByChar[person.id]]||'未记录')}</strong>${sourceButton(source)}</div>`;}).join('');
      const ownKnowledge=p.chars.filter(person=>person.id!==c.id).map(person=>{const status=characterSnapshot(person.id,point.chapterId,point.sceneId,point.side,point.order,point.beatId)?.knowledgeByChar?.[c.id];if(!status||status==='unset')return '';const source=[...visible].reverse().find(entry=>eventEffects(entry).some(effect=>effect.type==='knowledge'&&effect.subjectId===person.id&&effect.observerId===c.id||effect.type==='character'&&effect.charId===person.id&&Object.hasOwn(effect.knowledgeChanges||{},c.id)));return `<div class="cw-process-fact"><span>对${esc(person.name)}的认知</span><strong>${esc(knowledgeLabels[status]||'未记录')}</strong>${sourceButton(source)}</div>`;}).join('');
      const fields=[['外貌','appearance'],['身材 / 体态','physique'],['性格','personality'],['说话方式','speech'],['身份信息','identity'],['行为习惯','habits'],['背景经历','background'],['能力 / 特长','ability']].map(([label,key])=>field(label,key)).join('');
      const facts=[['人物资料',fields],['并存关系',relations||'<p class="card-note">尚无关系类型。</p>'],['重要道具',items||'<p class="card-note">此时没有关联道具。</p>'],['能力解锁',abilities||'<p class="card-note">尚无能力目录。</p>'],['身份认知',`<div class="cw-process-fact"><span>实际人物</span><strong>${esc(c.name)}</strong><span class="cw-origin">起点</span></div><div class="cw-process-fact"><span>对外名字</span><strong>${esc(state.displayName||c.name)}</strong>${sourceButton(sourceFor('displayName'))}</div><div class="cw-process-fact"><span>伪装状态</span><strong>${state.disguise?'伪装中':'未伪装'}</strong>${sourceButton(sourceFor('disguise'))}</div><div class="cw-process-fact"><span>读者认知</span><strong>${esc(state.readerKnowledge||'未设置')}</strong>${sourceButton(sourceFor('readerKnowledge'))}</div><div class="cw-process-knowledge-label">其他人物对本人的认知</div>${knowledge}<div class="cw-process-knowledge-label">本人对其他人物的认知</div>${ownKnowledge||'<p class="card-note">尚无已记录的认知变化。</p>'}`]];
      const details=facts.map(([label,content])=>`<section class="cw-process-detail-group"><h4>${label}</h4>${content}</section>`).join('');
      return `<section class="cw-process-card active"><div class="cw-process-card-head"><span class="avatar" style="background:${esc(c.color||avatarColors[0])}">${esc((state.displayName||c.name).slice(0,1))}</span><div><strong>${esc(state.displayName||c.name)}</strong><small>实际人物：${esc(c.name)} · ${side==='before'?'事件前':'事件后'}</small></div><span class="chip ${state.lifeStatus==='deceased'?'rose':state.disguise?'amber':'mint'}">${state.lifeStatus==='deceased'?'已故':state.disguise?'伪装中':'存活'}</span></div><div class="cw-process-source-location">来源：${esc(eventLocation(event))} · ${esc(eventTitle(event))}</div><div class="cw-position-side" role="group" aria-label="查看事件前后"><button type="button" data-progression-side="before" class="${progressionSide==='before'?'active':''}">事件前</button><button type="button" data-progression-side="after" class="${progressionSide==='after'?'active':''}">事件后</button></div><div class="cw-process-card-status"><div><small>剧情阶段</small><strong>${esc(state.stage||'初始阶段')}</strong>${sourceButton(sourceFor('stage'))}</div><div><small>此刻状态</small><strong>${esc(state.state||'初始状态')}</strong>${sourceButton(sourceFor('state'))}</div><div><small>身份信息</small><strong>${esc(state.identity||'未设置')}</strong>${sourceButton(sourceFor('identity'))}</div></div><details class="cw-process-more" open><summary>完整人物卡 · 关系、道具与认知</summary><div class="cw-process-details">${details}</div></details></section>`;
    };
    const rows=events.map(event=>{
      const active=event.id===selected?.id,effects=eventEffects(event),personal=effects.filter(effect=>effectAffectsCharacter(effect,c.id)),hasOther=effects.some(effect=>!effectAffectsCharacter(effect,c.id))||eventSubjectIds(event).some(id=>id!==c.id);
      const labels=personal.slice(0,active?personal.length:3).map(effect=>`<span>${esc(personalEffectSummary(effect,c.id))}</span>`).join('');
      return `<article class="cw-process-row ${active?'active':''}" data-process-row="${esc(event.id)}"><div class="cw-process-event"><button type="button" data-progression-event="${esc(event.id)}" aria-current="${active?'step':'false'}"><small>${esc(eventLocation(event))}</small><strong>${esc(eventTitle(event))}</strong><span>${esc(event.note||'已确认的剧情事实')}</span></button><div class="cw-process-effect-chips">${labels}${personal.length>3&&!active?`<span>另 ${personal.length-3} 项</span>`:''}</div>${active?renderSelectedImpact(event,c.id):''}${hasOther?`<button type="button" class="cw-process-event-link" data-view-event-ledger="${esc(event.id)}">同一事件还涉及其他人物或资源 · 查看完整影响 →</button>`:''}</div><div class="cw-process-axis"><i class="cw-event-dot ${eventTone(event)}"></i></div>${card(event,active)}</article>`;
    }).join('');
    const currentKey=selected?'event:'+selected.id+':'+progressionSide:events.length?'event:'+events.at(-1).id+':after':'start';
    return `<div class="cw-process-panel"><div class="cw-process-heading"><div><strong>人物进程</strong><p>仅确认过的事件成为节点；右侧人物卡是节点前后解析出的状态。</p></div><div><span class="chip blue">${events.length} 件已确认</span><button type="button" class="btn small" data-person-latest ${events.length?'':'disabled'}>定位最后事件</button><button type="button" class="btn small ${personCompareOpen?'active':''}" data-toggle-person-compare>对比位置</button></div></div><div class="cw-process-column-head"><span>事件数据</span><span>节点</span><span>对应人物卡</span></div><div class="cw-process-list">${rows||'<div class="cw-process-empty">还没有已确认事件。初始资料仍是人物在故事起点的状态；人物出场不会自动产生节点。</div>'}</div>${personCompareOpen?renderPersonCompare(p,c,currentKey):''}</div>`;
  }
  function relationshipEvents(){
    return project().chapters.flatMap(ch=>chapterConfirmedEvents(ch).filter(event=>eventEffects(event).some(effect=>effect.type==="relation")));
  }
  function relationshipGraphPoint(events){
    const event=events.find(item=>item.id===networkPointId);
    if(networkPointId==="start")return {point:{chapterId:"__start__",sceneId:"",beatId:"",side:"after",order:Infinity},event:null,label:"故事起点"};
    if(event)return {point:{chapterId:event.chapterId,sceneId:event.sceneId||"",beatId:event.beatId||"",side:networkSide,order:Number.isFinite(event.order)?event.order:0},event,label:eventLocation(event)+(networkSide==="before"?" · 事件前":" · 事件后")};
    networkPointId="latest";
    const last=project().chapters.at(-1);
    return {point:{chapterId:last?.id||"__start__",sceneId:"",beatId:"",side:"after",order:Infinity},event:null,label:last?"最新 · "+chapterLabel(last):"故事起点"};
  }
  function relationshipGraphEntries(p,point){
    return [...p.chars.map((c,index)=>{const state=characterSnapshot(c.id,point.chapterId,point.sceneId,point.side,point.order,point.beatId);return {key:"character:"+c.id,type:"character",id:c.id,name:state?.displayName||c.name,actualName:c.name,kind:state?.lifeStatus==="deceased"?"已故人物":c.role||"人物",symbol:(state?.displayName||c.name).slice(0,1),color:["#4a91c6","#549b91","#8975ba","#b87578","#668db7"][index%5],deceased:state?.lifeStatus==="deceased"};}),...p.lore.map((l,index)=>({key:"lore:"+l.id,type:"lore",id:l.id,name:l.name,actualName:l.name,kind:l.cat||"世界设定",symbol:l.icon||"◇",color:["#bc8b62","#a77974","#8d9789","#b09a66"][index%4]}))];
  }
  function relationshipGraphPositions(entries){
    const width=1100,height=Math.max(620,620+Math.max(0,entries.length-12)*25),center={x:width/2,y:height/2};
    const people=entries.filter(item=>item.type==="character"),lore=entries.filter(item=>item.type==="lore"),positions=new Map();
    const place=(items,rx,ry,phase)=>items.forEach((item,index)=>{const angle=phase+2*Math.PI*index/Math.max(items.length,1);positions.set(item.key,{x:center.x+rx*Math.cos(angle),y:center.y+ry*Math.sin(angle)});});
    place(people,people.length===1?0:Math.min(300,205+people.length*15),people.length===1?0:Math.min(190,140+people.length*12),-Math.PI/2);
    place(lore,Math.min(440,370+lore.length*15),lore.length===2?0:height/2-118,lore.length===2?0:-Math.PI/2+0.34);
    for(let step=0;step<48;step++)for(let i=0;i<entries.length;i++)for(let j=i+1;j<entries.length;j++){
      const a=positions.get(entries[i].key),b=positions.get(entries[j].key),dx=b.x-a.x,dy=b.y-a.y,distance=Math.max(1,Math.hypot(dx,dy));
      if(distance>=124)continue;
      const force=(124-distance)*0.12,nx=dx/distance,ny=dy/distance;
      a.x=Math.max(72,Math.min(width-72,a.x-nx*force));a.y=Math.max(70,Math.min(height-82,a.y-ny*force));
      b.x=Math.max(72,Math.min(width-72,b.x+nx*force));b.y=Math.max(70,Math.min(height-82,b.y+ny*force));
    }
    return {width,height,positions};
  }
  function renderRelationshipGraph(p,entries,visible,point){
    const {width,height,positions}=relationshipGraphPositions(entries),pairs=new Map();
    visible.forEach(({rel})=>{const a=relationEndpointKey(rel,"from"),b=relationEndpointKey(rel,"to"),key=[a,b].sort().join("|");if(!pairs.has(key))pairs.set(key,[]);pairs.get(key).push(rel.id);});
    const edges=visible.map(({rel,snap})=>{
      const fromKey=relationEndpointKey(rel,"from"),toKey=relationEndpointKey(rel,"to"),a=positions.get(fromKey),b=positions.get(toKey);
      if(!a||!b)return "";
      const dx=b.x-a.x,dy=b.y-a.y,len=Math.max(1,Math.hypot(dx,dy)),nx=dx/len,ny=dy/len,start={x:a.x+nx*39,y:a.y+ny*39},end={x:b.x-nx*42,y:b.y-ny*42};
      const group=pairs.get([fromKey,toKey].sort().join("|")),index=group.indexOf(rel.id),offset=(index-(group.length-1)/2)*58*(fromKey<toKey?1:-1);
      const control={x:(start.x+end.x)/2-ny*offset,y:(start.y+end.y)/2+nx*offset};
      const label=rel.label||"关联",short=label.length>8?label.slice(0,7)+"…":label,mid={x:(start.x+end.x+2*control.x)/4,y:(start.y+end.y+2*control.y)/4},labelWidth=Math.min(125,short.length*13+20);
      const selected=selectedRelationId===rel.id&&!selectedGraphNodeKey,focused=selectedGraphNodeKey&&(fromKey===selectedGraphNodeKey||toKey===selectedGraphNodeKey);
      return '<g class="rg-edge '+(selected||focused?'selected':'')+'" data-select-relation="'+esc(rel.id)+'" role="button" tabindex="0" aria-label="'+esc(relationPairLabel(rel)+' · '+label+' · '+snap.state)+'"><title>'+esc(relationPairLabel(rel)+' · '+label+' · '+snap.state)+'</title><path d="M '+start.x.toFixed(1)+' '+start.y.toFixed(1)+' Q '+control.x.toFixed(1)+' '+control.y.toFixed(1)+' '+end.x.toFixed(1)+' '+end.y.toFixed(1)+'" '+(rel.direction==="forward"?'marker-end="url(#rg-arrow)"':'marker-start="url(#rg-arrow)" marker-end="url(#rg-arrow)"')+'/><rect x="'+(mid.x-labelWidth/2).toFixed(1)+'" y="'+(mid.y-14).toFixed(1)+'" width="'+labelWidth+'" height="26" rx="12"/><text x="'+mid.x.toFixed(1)+'" y="'+(mid.y+4).toFixed(1)+'" text-anchor="middle">'+esc(short)+'</text></g>';
    }).join("");
    const nodes=entries.map(entry=>{const at=positions.get(entry.key),selected=selectedGraphNodeKey===entry.key,connected=visible.some(({rel})=>[relationEndpointKey(rel,"from"),relationEndpointKey(rel,"to")].includes(entry.key));return '<g class="rg-node '+entry.type+(selected?' selected':'')+(entry.deceased?' deceased':'')+(connected?' connected':'')+'" data-graph-node="'+esc(entry.key)+'" role="button" tabindex="0" aria-label="'+esc(entry.name+' · '+entry.kind)+'" transform="translate('+at.x.toFixed(1)+' '+at.y.toFixed(1)+')"><title>'+esc(entry.actualName+(entry.name!==entry.actualName?' · 此刻对外称 '+entry.name:'')+' · '+entry.kind)+'</title><circle class="rg-node-halo" r="49"/><circle class="rg-node-face" r="36" fill="'+entry.color+'"/><text class="rg-node-symbol" y="8" text-anchor="middle">'+esc(entry.symbol)+'</text><rect class="rg-node-nameplate" x="-66" y="42" width="132" height="28" rx="8"/><text class="rg-node-name" y="61" text-anchor="middle">'+esc(entry.name.length>9?entry.name.slice(0,8)+'…':entry.name)+'</text><text class="rg-node-kind" y="84" text-anchor="middle">'+esc(entry.kind.length>10?entry.kind.slice(0,9)+'…':entry.kind)+'</text></g>';}).join("");
    return '<div class="rg-canvas-scroll"><svg class="rg-canvas" viewBox="0 0 '+width+' '+height+'" style="height:'+height+'px" xmlns="http://www.w3.org/2000/svg" role="img" aria-label="人物和世界设定关系图"><defs><marker id="rg-arrow" viewBox="0 0 10 10" refX="8" refY="5" markerWidth="7" markerHeight="7" orient="auto-start-reverse"><path d="M 0 0 L 10 5 L 0 10 z"/></marker></defs><g class="rg-edges">'+edges+'</g><g class="rg-nodes">'+nodes+'</g></svg>'+(visible.length?'':'<div class="rg-no-links">此位置还没有已建立的关系。人物和设定仍可作为节点查看。</div>')+'</div>';
  }
  function renderRelationshipNetwork(p){
    const events=relationshipEvents(),position=relationshipGraphPoint(events),point=position.point,entries=relationshipGraphEntries(p,point),rel=relationById(selectedRelationId);
    const visible=p.relations.map(rel=>({rel,snap:relationSnapshot(rel,point.chapterId,point.sceneId,point.side,point.order,point.beatId)})).filter(({rel,snap})=>snap.active&&relationEndpoint(rel,"from")&&relationEndpoint(rel,"to"));
    if(selectedGraphNodeKey&&!entries.some(entry=>entry.key===selectedGraphNodeKey))selectedGraphNodeKey="";
    const focus=entries.find(entry=>entry.key===selectedGraphNodeKey),snap=rel&&relationSnapshot(rel,point.chapterId,point.sceneId,point.side,point.order,point.beatId);
    const timeline='<div class="rg-timeline"><div class="rg-timeline-heading"><strong>已确认的关系变化</strong><small>只在事件处切换图，不按每章造节点</small></div><div class="rg-timeline-track"><button type="button" class="rg-time-point '+(networkPointId==="start"?'active':'')+'" data-network-point="start"><i></i><small>起点</small><b>初始关系</b></button>'+events.map(event=>'<button type="button" class="rg-time-point '+(networkPointId===event.id?'active':'')+'" data-network-point="'+esc(event.id)+'"><i></i><small>'+esc(eventLocation(event))+'</small><b>'+esc(eventTitle(event))+'</b></button>').join('')+'<button type="button" class="rg-time-point '+(networkPointId==="latest"?'active':'')+'" data-network-point="latest"><i></i><small>最新位置</small><b>当前关系图</b></button></div></div>';
    const relationIndex='<details class="rg-catalog"><summary>所有关系类型 · '+p.relations.length+' 条 <span>含此位置尚未建立或已结束的关系</span></summary><div>'+p.relations.map(item=>{const state=relationSnapshot(item,point.chapterId,point.sceneId,point.side,point.order,point.beatId);return '<button type="button" data-select-relation="'+esc(item.id)+'" class="'+(selectedRelationId===item.id&&!selectedGraphNodeKey?'active':'')+'"><strong>'+esc(item.label||'关联')+'</strong><span>'+esc(relationPairLabel(item))+'</span><small>'+esc(state.active?state.state:state.lastNode?'已结束':'尚未建立')+'</small></button>';}).join('')+'</div></details>';
    const nodeLinks=focus?visible.filter(({rel})=>[relationEndpointKey(rel,"from"),relationEndpointKey(rel,"to")].includes(focus.key)).map(({rel,snap})=>'<button type="button" class="rg-link-row" data-select-relation="'+esc(rel.id)+'"><span>'+esc(rel.label||'关联')+'</span><strong>'+esc(relationPairLabel(rel))+'</strong><small>'+esc(snap.state)+' · 来源：'+esc(snap.lastNode?eventLocation(snap.lastNode):'故事起点')+'</small></button>').join(''):'';
    const focusDetail=focus?'<div class="rg-inspector-head"><span class="rg-type-tag '+focus.type+'">'+(focus.type==='lore'?'世界设定':'人物')+'</span><h3>'+esc(focus.name)+'</h3><p>'+esc(focus.kind)+(focus.actualName!==focus.name?' · 实际身份：'+esc(focus.actualName):'')+'</p></div><div class="rg-inspector-links"><strong>此位置的关系 · '+visible.filter(({rel})=>[relationEndpointKey(rel,"from"),relationEndpointKey(rel,"to")].includes(focus.key)).length+'</strong>'+(nodeLinks||'<p class="card-note">此位置尚无已建立的关系。</p>')+'</div><button type="button" class="btn small" data-network-open-entity="'+esc(focus.key)+'">打开'+(focus.type==='lore'?'设定':'人物卡')+' →</button>':rel?'<div class="rg-inspector-head"><span class="rg-type-tag">关系连线</span><h3>'+esc(rel.label||'关联')+'</h3><p>'+esc(relationPairLabel(rel))+'</p></div><div class="rg-current"><small>'+esc(position.label)+' · 关系状态</small><strong>'+esc(snap?.active?snap.state:snap?.lastNode?'已结束':'尚未建立')+'</strong><p>'+esc(snap?.note||rel.note||'暂无说明')+'</p><div class="rg-source">来源：'+(snap?.lastNode?'<button type="button" data-network-source="'+esc(snap.lastNode.id)+'">'+esc(eventLocation(snap.lastNode))+' · '+esc(eventTitle(snap.lastNode))+' →</button>':'<span>故事起点</span>')+'</div></div><div class="rg-history"><strong>这条关系的历史</strong>'+relationHistory(rel).map(item=>'<button type="button" data-network-point="'+esc(item.eventId)+'"><small>'+esc(eventLocation(item))+'</small><span>'+esc(item.state||'关系变化')+'</span></button>').join('')+'<p class="card-note">'+(relationHistory(rel).length?'点击事件可在图中查看该位置。':'尚无已确认的后续变化。')+'</p></div>'+relationshipEditTools(rel):'<div class="empty">点击连线查看关系；点击圆形节点查看人物或设定。</div>';
    const endpointOptions=[...p.chars.map(c=>['character:'+c.id,c.name+' · 人物']),...p.lore.map(l=>['lore:'+l.id,l.name+' · 设定'])],fromKey=focus?.key||endpointOptions[0]?.[0]||'',toKey=endpointOptions.find(([key])=>key!==fromKey)?.[0]||'';
    const create='<details class="rg-create"><summary>＋ 建立关系</summary><div class="rg-create-body"><p>可连接人物与人物、人物与设定，或两条世界设定。创建的是关系类型；后续变化仍需在章节事件中确认。</p><div class="rg-create-endpoints"><label>关系起点<select data-network-from>'+selectOptions(endpointOptions,fromKey)+'</select></label><label>关系终点<select data-network-to>'+selectOptions(endpointOptions,toKey)+'</select></label></div><div class="rg-create-fields"><label>关系名称<input data-network-label placeholder="例如：师徒、隶属、守护"></label><label>连线方向<select data-network-direction><option value="both">双向</option><option value="forward">起点 → 终点</option></select></label><label class="wide">关系背景<textarea data-network-note placeholder="说明这一关系如何形成、对剧情有何约束"></textarea></label></div><label class="cw-relation-baseline"><input type="checkbox" data-network-initial-active checked> 故事起点已存在</label><button type="button" class="btn primary small" data-create-network-relation '+(endpointOptions.length<2?'disabled':'')+'>添加到关系图</button></div></details>';
    return '<div class="rg-page"><div class="rg-toolbar"><div><div class="eyebrow">RELATIONSHIP GRAPH</div><h2>关系图</h2><p>人物与世界设定共用一张图。连线是关系类型，状态只由已确认的剧情事件推进。</p></div><div class="rg-toolbar-actions"><span class="rg-legend"><i class="person"></i> 人物 <i class="lore"></i> 设定</span><button type="button" class="btn small" data-network-record>在大纲记录变化 →</button></div></div><div class="rg-position"><div><small>当前图示位置</small><strong>'+esc(position.label)+'</strong></div>'+(position.event?'<div class="cw-position-side"><button type="button" data-network-side="before" class="'+(networkSide==='before'?'active':'')+'">事件前</button><button type="button" data-network-side="after" class="'+(networkSide==='after'?'active':'')+'">事件后</button></div>':'')+'<span>'+visible.length+' 条生效关系 · '+entries.length+' 个节点</span></div><div class="rg-graph">'+renderRelationshipGraph(p,entries,visible,point)+'<span class="rg-mobile-hint">左右滑动查看全部节点 ↔</span></div>'+timeline+relationIndex+'<div class="rg-bottom"><section class="rg-inspector"><div class="rg-bottom-title">'+(focus?'节点详情':'关系详情')+'</div>'+focusDetail+'</section>'+create+'</div></div>';
  }
  function castEditor(ch,p){
    ch.cast=ch.cast||[];ch.npcs=ch.npcs||[];
    ch.cast=ch.cast.map(id=>{
      if(charById(id)||ch.npcs.some(n=>n.id===id))return id;
      if(String(id).startsWith("npc:")){const npc={id:"npc_"+uid(),name:String(id).slice(4),role:"临时角色",intro:"",appearance:""};ch.npcs.push(npc);p.npcs.push(npc);return npc.id;}
      return id;
    });
    const scheduled=new Set(sceneScheduledCastIds(ch));
    const nameFor=id=>{const c=charById(id);return c?(characterSnapshot(c.id,ch.id)?.displayName||c.name):p.npcs.find(n=>n.id===id)?.name;};
    const castGroup=(label,ids)=>ids.length?'<div class="cast-bucket"><small>'+label+' · '+ids.length+'</small><div>'+ids.map(id=>'<span class="chip">'+esc(nameFor(id)||id)+'</span>').join('')+'</div></div>':'';
    const arranged=ch.cast.filter(id=>scheduled.has(id)),planned=ch.cast.filter(id=>!scheduled.has(id));
    const summary=castGroup('已安排到场景',arranged)+castGroup('计划中未安排',planned);
    return '<div class="field cast-field"><label>登场人物</label><div class="cast-summary">'+(summary||'<span class="card-note">尚未选择人物或临时角色</span>')+'</div><button class="btn small" data-open-cast="'+esc(ch.id)+'">选择人物 / 临时角色　'+(ch.cast.length?ch.cast.length+" 人":"")+'</button><span class="hint">场景中勾选的人物自动加入本章；要移出本章，先从相关场景取消登场。</span></div>';
  }
  function openCastPicker(ch){
    if(!ch)return;
    const p=project();normalizeNPCs(p);
    let selected=new Set([...(ch.cast||[]),...sceneScheduledCastIds(ch)]),profiles=p.chars.map(c=>({...c})),npcs=p.npcs.map(n=>({...n})),filter="all",query="",detail="",creating=false;
    const promoted=new Map(),modal=$("#aiOverlay"),dlg=$(".dialog",modal);
    dlg.classList.add("cast-picker-dialog");
    function usage(id){return p.chapters.filter(c=>(c.cast||[]).includes(id)).length;}
    const scheduled=()=>new Set(sceneScheduledCastIds(ch).map(id=>promoted.get(id)||id));
    function applyFilter(){
      $$(".cast-library-list [data-cast-item]",dlg).forEach(row=>{
        const id=row.dataset.castItem,type=row.dataset.castType,record=(type==="profile"?profiles:npcs).find(n=>n.id===id);
        const matches=(!query||[record?.name,record?.role,record?.identity,record?.intro,record?.appearance,(record?.tags||[]).join(" ")].join(" ").toLowerCase().includes(query));
        row.hidden=!matches||(filter!=="all"&&filter!==type);
      });
      const count=$$(".cast-library-list [data-cast-item]",dlg).filter(row=>!row.hidden).length;
      $("#castMatchCount",dlg).textContent=count+" 项 · 本章已选 "+selected.size+" 人";
      $("#castEmpty",dlg).hidden=!!count;
    }
    function drawDetail(){
      const host=$("#castDetail",dlg);
      if(creating){
        host.innerHTML='<h3>新建临时角色</h3><div class="card-note">可以在多章登场，无需先建立完整人物卡。</div><div class="npc-fields"><input id="newNpcName" placeholder="姓名"><input id="newNpcRole" placeholder="身份 / 角色"><textarea id="newNpcIntro" placeholder="简单介绍、动机与故事作用"></textarea><textarea id="newNpcAppearance" placeholder="外貌与可辨识特征"></textarea></div><div class="npc-detail-actions"><button class="btn primary" id="addNpcDraft">添加并选入本章</button></div>';
        $("#addNpcDraft",dlg).onclick=()=>{const name=$("#newNpcName",dlg).value.trim();if(!name){toast("请填写临时角色姓名");return;}const n={id:"npc_"+uid(),name,role:$("#newNpcRole",dlg).value.trim()||"临时角色",intro:$("#newNpcIntro",dlg).value.trim(),appearance:$("#newNpcAppearance",dlg).value.trim()};npcs.push(n);selected.add(n.id);detail="npc:"+n.id;creating=false;draw();};
        return;
      }
      const isNPC=detail.startsWith("npc:"),id=detail.slice(detail.indexOf(":")+1),record=(isNPC?npcs:profiles).find(n=>n.id===id);
      if(!record){host.innerHTML='<div class="empty">点击左侧人物查看档案，勾选决定本章是否登场。</div>';return;}
      if(!isNPC){host.innerHTML='<h3>'+esc(record.name)+'</h3><div class="card-note">人物卡 · '+esc(record.role||"人物")+'</div><div class="profile-text">'+esc(contextTextForCharacter(record,openingPosition(ch)))+'</div>';return;}
      host.innerHTML='<h3 id="npcDetailName">'+esc(record.name)+'</h3><div class="card-note">临时角色 · 已在 '+usage(id)+' 章使用；修改资料会同步到引用章节。</div><div class="npc-fields"><input data-npc-field="name" value="'+esc(record.name)+'" aria-label="临时角色姓名"><input data-npc-field="role" value="'+esc(record.role||"")+'" aria-label="临时角色身份"><textarea data-npc-field="intro" aria-label="临时角色介绍" placeholder="简单介绍、动机与故事作用">'+esc(record.intro||"")+'</textarea><textarea data-npc-field="appearance" aria-label="临时角色描写" placeholder="外貌与可辨识特征">'+esc(record.appearance||"")+'</textarea></div><div class="npc-detail-actions"><button class="btn" data-promote-npc="'+esc(id)+'">升级为人物卡</button><button class="btn small" data-unselect-npc="'+esc(id)+'">移出本章名单</button></div><div class="card-note" style="margin-top:10px">所有变更在“确认登场名单”后生效。</div>';
      $$("[data-npc-field]",host).forEach(el=>el.oninput=()=>{record[el.dataset.npcField]=el.value;const row=$$(".cast-library-list [data-cast-item]",dlg).find(r=>r.dataset.castItem===id);if(row){$("strong",row).textContent=record.name||"未命名角色";$("small",row).textContent=(record.role||"临时角色")+" · "+usage(id)+" 章使用";}$("#npcDetailName",dlg).textContent=record.name||"未命名角色";});
      $("[data-unselect-npc]",host).onclick=()=>{selected.delete(id);draw();};
      $("[data-promote-npc]",host).onclick=()=>{
        const c={id:uid(),name:record.name||"未命名人物",role:record.role||"人物",identity:record.role||"",tags:["由临时角色升级"],appearance:record.appearance||"",physique:"",personality:"",background:record.intro||"",ability:"",habits:"",speech:"",color:avatarColors[profiles.length%avatarColors.length]};
        profiles.push(c);promoted.set(id,c.id);if(selected.delete(id))selected.add(c.id);npcs=npcs.filter(n=>n.id!==id);detail="profile:"+c.id;draw();toast("已准备升级；确认名单后同步各章引用");
      };
    }
    function draw(){
      const rows=profiles.map(c=>({record:c,type:"profile"})).concat(npcs.map(n=>({record:n,type:"npc"})));
      dlg.innerHTML='<div class="dialog-head"><div><h2>本章登场人物</h2><div class="card-note">第 '+ch.number+' 章 · '+esc(ch.title)+'</div></div><button data-close-cast aria-label="关闭">×</button></div><div class="dialog-body"><div class="cast-picker-layout"><section class="cast-library"><div class="cast-library-tools"><div class="segmented"><button data-cast-filter="all" class="'+(filter==="all"?"active":"")+'">全部</button><button data-cast-filter="profile" class="'+(filter==="profile"?"active":"")+'">人物卡</button><button data-cast-filter="npc" class="'+(filter==="npc"?"active":"")+'">临时角色</button></div><input class="world-search" id="castSearch" value="'+esc(query)+'" placeholder="搜索姓名、身份或描写"><div class="card-note" id="castMatchCount"></div></div><div class="cast-library-list">'+rows.map(({record:r,type})=>'<div class="cast-choice '+(detail===type+":"+r.id?"active":"")+'" data-cast-item="'+esc(r.id)+'" data-cast-type="'+type+'"><input type="checkbox" '+(type==="npc"?'data-cast-npc':'data-cast-profile')+'="'+esc(r.id)+'" '+(selected.has(r.id)?"checked":"")+' aria-label="'+esc("选择 "+r.name)+'"><button class="cast-open" data-cast-detail="'+type+':'+esc(r.id)+'"><span class="avatar" style="background:'+esc(r.color||avatarColors[3])+'">'+esc((r.name||"？").slice(0,1))+'</span><span><strong>'+esc(r.name||"未命名角色")+'</strong><small>'+esc(r.role||"人物")+' · '+(type==="npc"?usage(r.id)+" 章使用":"完整人物卡")+'</small></span></button></div>').join("")+'<div class="empty" id="castEmpty" hidden>没有符合条件的人物。</div></div><div style="padding:9px;border-top:1px solid #3c4856"><button class="btn small" id="createNpcDraft">＋ 新建临时角色</button></div></section><section class="cast-detail" id="castDetail"></section></div></div><div class="dialog-foot"><span class="card-note">人物卡与临时角色均可跨章选用</span><div style="display:flex;gap:8px"><button class="btn" data-close-cast>取消</button><button class="btn primary" id="saveCast">确认登场名单</button></div></div>';
      $('.cast-library-tools',dlg).insertAdjacentHTML('beforeend','<div class="cast-picker-note">已安排到场景的人物会锁定在本章名单中。</div>');
      const fixed=scheduled();
      $$('[data-cast-profile],[data-cast-npc]',dlg).forEach(box=>{
        const id=box.dataset.castProfile||box.dataset.castNpc;
        if(!fixed.has(id))return;
        box.checked=true;box.disabled=true;box.title='先在场景编排中取消登场';
        const label=box.closest('.cast-choice')?.querySelector('small');if(label)label.textContent+=' · 已安排到场景';
      });
      $$("[data-close-cast]",dlg).forEach(b=>b.onclick=()=>modal.classList.remove("show"));
      $("#castSearch",dlg).oninput=e=>{query=e.target.value.toLowerCase().trim();applyFilter();};
      $$("[data-cast-filter]",dlg).forEach(b=>b.onclick=()=>{filter=b.dataset.castFilter;draw();});
      $$("[data-cast-detail]",dlg).forEach(b=>b.onclick=()=>{detail=b.dataset.castDetail;creating=false;draw();});
      $$("[data-cast-profile],[data-cast-npc]",dlg).forEach(box=>box.onchange=()=>{const id=box.dataset.castProfile||box.dataset.castNpc;if(box.checked)selected.add(id);else if(!scheduled().has(id))selected.delete(id);applyFilter();});
      $("#createNpcDraft",dlg).onclick=()=>{creating=true;drawDetail();$("#newNpcName",dlg).focus();};
      $("#saveCast",dlg).onclick=()=>{
        p.chars=profiles;p.npcs=npcs;
        p.chapters.forEach(item=>{
          item.cast=(item.cast||[]).map(id=>promoted.get(id)||id);
          (item.scenes||[]).forEach(scene=>scene.castIds=(scene.castIds||[]).map(id=>promoted.get(id)||id));
          item.npcs=(item.npcs||[]).filter(n=>!promoted.has(n.id)).map(n=>npcs.find(x=>x.id===n.id)||n);
        });
        ch.cast=[...new Set([...selected,...sceneScheduledCastIds(ch)])].filter(id=>profiles.some(c=>c.id===id)||npcs.some(n=>n.id===id));
        ch.npcs=npcs.filter(n=>ch.cast.includes(n.id));saveState();modal.classList.remove("show");render();toast("登场名单已更新");
      };
      applyFilter();drawDetail();
    }
    detail=profiles[0]?"profile:"+profiles[0].id:npcs[0]?"npc:"+npcs[0].id:"";
    draw();modal.classList.add("show");
  }

  function renderOutline(){
    const p=project();p.volumes=p.volumes||[];p.chapters=p.chapters||[];
    if(!p.chapters.length)outlineIndexCollapsed=false;
    if(!selectedVolume||!volume(selectedVolume))selectedVolume=p.volumes[0]?.id||"";
    if(!selectedChapter||!chapter(selectedChapter))selectedChapter=p.chapters[0]?.id||"";
    let content="";
    if(outlineTier==="full"){
      content='<div class="field"><label>全文大纲 · 故事主线</label><textarea class="tall" data-master placeholder="写下故事主线、核心冲突、转折与结局方向">'+esc(p.master||"")+'</textarea><span class="hint">全文大纲定义故事整体方向；具体写作拆解放到卷与章节。</span></div><div class="card-head" style="padding:17px 0 7px"><div><div class="card-title">卷结构</div><div class="card-note">每卷承接主线中的一个阶段</div></div><button class="btn small" data-action="add-volume">＋ 新增卷</button></div>'+p.volumes.map((v,i)=>'<div class="volume-card"><div class="volume-card-head"><span class="vol-index">'+String(i+1).padStart(2,"0")+'</span><input data-volume-title="'+esc(v.id)+'" value="'+esc(v.title)+'"><button class="btn small" data-action="remove-volume" data-id="'+esc(v.id)+'">移除</button></div><textarea data-volume-summary="'+esc(v.id)+'" placeholder="描述本卷目标、冲突与转折">'+esc(v.summary||"")+'</textarea><div class="outline-footnote">'+p.chapters.filter(ch=>ch.volumeId===v.id).length+' 个章节大纲 · 章节号全书连续</div></div>').join("")+(p.volumes.length?"":'<div class="empty">先添加卷，再从章节大纲创建章节。</div>');
    } else if(outlineTier==="volume"){
      const v=volume(selectedVolume);
      content='<div class="outline-top"><div class="segmented">'+p.volumes.map((vol,i)=>'<button class="'+(vol.id===selectedVolume?"active":"")+'" data-select-volume="'+esc(vol.id)+'">'+esc(vol.title)+'</button>').join("")+'</div><button class="btn small" data-action="add-volume">＋ 新增卷</button></div>'+(v?'<div class="volume-card"><div class="field"><label>卷名</label><input data-volume-title="'+esc(v.id)+'" value="'+esc(v.title)+'"></div><div class="field" style="margin-top:12px"><label>卷大纲</label><textarea class="tall" data-volume-summary="'+esc(v.id)+'" placeholder="本卷目标、核心冲突、关键转折与卷末状态">'+esc(v.summary||"")+'</textarea></div><div class="outline-footnote">本卷包含 '+p.chapters.filter(ch=>ch.volumeId===v.id).length+' 个章节。拖动章节大纲可以排序；章节号全书连续。</div></div><div class="card-head" style="padding:17px 0 7px"><div><div class="card-title">本卷章节</div><div class="card-note">章节正文由章节大纲自动生成并绑定</div></div><button class="btn small primary" data-action="add-chapter" data-volume="'+esc(v.id)+'">＋ 新建章节大纲</button></div>'+chapterRows(p.chapters.filter(ch=>ch.volumeId===v.id),p):'<div class="empty">尚无卷。请先创建一卷。</div>');
    } else {
      content='<div class="outline-top"><div class="card-title">章节大纲</div><div class="outline-list-tools"><select id="outlineVolumeFilter"><option value="all">所有卷</option>'+p.volumes.map(v=>'<option value="'+esc(v.id)+'" '+(outlineVolumeFilter===v.id?"selected":"")+'>'+esc(v.title)+'</option>').join("")+'</select><button class="btn small primary" data-action="add-chapter">＋ 新建章节大纲</button></div></div><div class="outline-toolbar"><input class="world-search" id="outlineSearch" value="'+esc(outlineSearch)+'" placeholder="搜索章节标题、内容或章节号"><button class="btn small" id="locateOutline">定位当前章</button></div><div class="outline-chapter-list" id="outlineChapterList">'+outlineListHTML(p)+'</div>';
    }
    const selected=chapter(selectedChapter);
    const inspector=selected?renderOutlineInspector(selected,p):'<div class="empty">选择章节大纲，编辑详细结构。</div>';
    return '<section class="page"><div class="page-head"><div><div class="eyebrow">WORKFLOW / 03</div><h1>大纲</h1><div class="subtitle">全文定方向，卷承接阶段，章节大纲驱动正文创建与排序。</div></div><div class="head-actions"><button class="btn small" id="undoOutlineMove" '+((outlineUndo.get(projectId)||[]).length?"":"disabled")+'>↶ 撤销移动</button></div></div><div style="margin-bottom:13px" class="segmented"><button data-tier="full" class="'+(outlineTier==="full"?"active":"")+'">全文大纲</button><button data-tier="volume" class="'+(outlineTier==="volume"?"active":"")+'">卷大纲</button><button data-tier="chapter" class="'+(outlineTier==="chapter"?"active":"")+'">章节大纲</button></div><div class="outline-layout tier-'+outlineTier+(outlineTier==="chapter"?' panel-'+outlinePanel+(outlineIndexCollapsed?' index-collapsed':''):'')+'"><section class="card outline-main '+(outlineTier==="chapter"?"chapter-index":"")+'">'+content+'</section>'+(outlineTier==="chapter"?'<aside class="card outline-inspector">'+inspector+'</aside>':"")+'</div></section>';
  }
  function chapterRows(list,p){
    return list.map(ch=>'<div class="outline-row '+(ch.id===selectedChapter?"selected":"")+'" data-outline-row="'+esc(ch.id)+'" data-chapter-id="'+esc(ch.id)+'"><span class="outline-drag-handle" draggable="true" title="拖动排序，可跨卷">⠿</span><button class="outline-number" data-open-outline="'+esc(ch.id)+'" title="打开本章大纲">'+String(ch.number).padStart(2,"0")+'</button><div style="min-width:0"><input data-outline-title="'+esc(ch.id)+'" value="'+esc(ch.title)+'" aria-label="章节标题"><div class="row-summary">'+esc(ch.summary||"补充章节内容与节拍")+'</div></div><select data-row-volume="'+esc(ch.id)+'" aria-label="所属卷">'+p.volumes.map(v=>'<option value="'+esc(v.id)+'" '+(v.id===ch.volumeId?"selected":"")+'>'+esc(v.title)+'</option>').join("")+'</select><button class="row-more" data-open-outline="'+esc(ch.id)+'" title="编辑章节大纲">⋯</button></div>').join("");
  }
  function outlineListHTML(p){
    const q=outlineSearch.trim().toLowerCase(),volumes=p.volumes.filter(v=>outlineVolumeFilter==="all"||v.id===outlineVolumeFilter);
    const groups=volumes.map(v=>{
      const all=p.chapters.filter(c=>c.volumeId===v.id),items=all.filter(c=>!q||(c.number+" "+c.title+" "+c.summary).toLowerCase().includes(q)),folded=!q&&outlineCollapsed.has(projectId+"|"+v.id);
      if(q&&!items.length)return "";
      return '<section class="outline-volume-group" data-drop-volume="'+esc(v.id)+'"><div class="outline-volume-head"><button data-toggle-outline-volume="'+esc(v.id)+'" aria-expanded="'+!folded+'"><span>'+(folded?"▸":"▾")+'</span>'+esc(v.title)+'</button><span class="chip">'+items.length+' 章</span></div><div class="outline-volume-body" '+(folded?"hidden":"")+'>'+chapterRows(items,p)+(items.length?"":'<div class="outline-empty-drop">拖入章节，或新建章节大纲</div>')+'</div></section>';
    }).join("");
    return groups||'<div class="empty">'+(q?"没有匹配的章节大纲。":"先建立卷，再创建章节大纲。")+'</div>';
  }
  function renderOutlineList(){const host=$("#outlineChapterList");if(!host)return;host.innerHTML=outlineListHTML(project());bindOutlineRows(host);}
  function rememberOutlineOrder(){
    const stack=outlineUndo.get(projectId)||[];stack.push(project().chapters.map(c=>({id:c.id,volumeId:c.volumeId})));if(stack.length>20)stack.shift();outlineUndo.set(projectId,stack);
  }
  function undoOutlineMove(){
    const previous=outlineUndo.get(projectId)?.pop();if(!previous)return;
    const p=project(),byId=new Map(p.chapters.map(c=>[c.id,c])),items=[];
    previous.forEach(item=>{const c=byId.get(item.id);if(c){if(volume(item.volumeId))c.volumeId=item.volumeId;items.push(c);byId.delete(c.id);}});
    p.chapters=items.concat([...byId.values()]);renumber();saveState();render();toast("已撤销上一次章节移动");
  }
  function reorderChapter(id,targetId,after){
    const p=project(),source=chapter(id),target=chapter(targetId);if(!source||!target||source===target)return;
    rememberOutlineOrder();p.chapters.splice(p.chapters.indexOf(source),1);source.volumeId=target.volumeId;
    p.chapters.splice(p.chapters.indexOf(target)+(after?1:0),0,source);outlineCollapsed.delete(projectId+"|"+source.volumeId);
    selectedChapter=source.id;selectedVolume=source.volumeId;renumber();saveState();render();toast("已调整章节顺序；章节号与正文同步");
  }
  function bindOutlineRows(root){
    root=root||document;
    $$("[data-toggle-outline-volume]",root).forEach(b=>b.onclick=()=>{const key=projectId+"|"+b.dataset.toggleOutlineVolume;if(outlineCollapsed.has(key))outlineCollapsed.delete(key);else outlineCollapsed.add(key);renderOutlineList();});
    $$("[data-outline-title]",root).forEach(el=>el.oninput=()=>{const c=chapter(el.dataset.outlineTitle);if(c){c.title=el.value;saveState();if(c.id===selectedChapter)syncAIDock();}});
    $$("[data-row-volume]",root).forEach(el=>el.onchange=()=>moveChapter(el.dataset.rowVolume,el.value));
    $$("[data-open-outline]",root).forEach(el=>el.onclick=()=>{selectedChapter=el.dataset.openOutline;outlineTier="chapter";render();});
    const clear=()=>$$(".drop-before,.drop-after,.drop-volume").forEach(el=>el.classList.remove("drop-before","drop-after","drop-volume"));
    $$("[data-outline-row]",root).forEach(row=>{
      row.addEventListener("dragstart",e=>{draggedChapter=row.dataset.chapterId;row.classList.add("dragging");if(e.dataTransfer){e.dataTransfer.effectAllowed="move";e.dataTransfer.setData("text/plain",draggedChapter);}});
      row.addEventListener("dragend",()=>{draggedChapter=null;row.classList.remove("dragging");clear();});
      row.addEventListener("dragover",e=>{if(!draggedChapter||draggedChapter===row.dataset.chapterId)return;e.preventDefault();e.stopPropagation();const rect=row.getBoundingClientRect(),after=e.clientY>rect.top+rect.height/2;clear();row.classList.add(after?"drop-after":"drop-before");});
      row.addEventListener("dragleave",()=>row.classList.remove("drop-before","drop-after"));
      row.addEventListener("drop",e=>{e.preventDefault();e.stopPropagation();const after=row.classList.contains("drop-after"),source=draggedChapter;draggedChapter=null;clear();if(source)reorderChapter(source,row.dataset.chapterId,after);});
    });
    $$("[data-drop-volume]",root).forEach(group=>{
      group.addEventListener("dragover",e=>{if(!draggedChapter)return;e.preventDefault();clear();group.classList.add("drop-volume");});
      group.addEventListener("dragleave",e=>{if(!group.contains(e.relatedTarget))group.classList.remove("drop-volume");});
      group.addEventListener("drop",e=>{e.preventDefault();const id=draggedChapter;draggedChapter=null;clear();if(id)moveChapter(id,group.dataset.dropVolume);});
    });
  }
  function selectOptions(entries,current){return entries.map(([value,label])=>'<option value="'+esc(value)+'" '+(String(value)===String(current)?"selected":"")+'>'+esc(label)+'</option>').join("");}
  function renderSceneBeats(scene){
    const rows=(scene.beats||[]).map((beat,index)=>'<div class="cw-beat-row"><b>'+String(index+1).padStart(2,'0')+'</b><input data-scene-beat-text="'+esc(beat.id)+'" data-scene-id="'+esc(scene.id)+'" value="'+esc(beat.text||'')+'" placeholder="这个节拍发生什么"><button type="button" class="btn small" data-record-scene-beat="'+esc(beat.id)+'" data-scene-id="'+esc(scene.id)+'" title="在此节拍后记录变化">记变化</button><button type="button" class="btn small" data-move-scene-beat="'+esc(beat.id)+'" data-scene-id="'+esc(scene.id)+'" data-direction="up" '+(!index?'disabled':'')+' title="前移节拍">↑</button><button type="button" class="btn small" data-move-scene-beat="'+esc(beat.id)+'" data-scene-id="'+esc(scene.id)+'" data-direction="down" '+(index===(scene.beats||[]).length-1?'disabled':'')+' title="后移节拍">↓</button><button type="button" class="btn small" data-remove-scene-beat="'+esc(beat.id)+'" data-scene-id="'+esc(scene.id)+'" title="移除节拍">×</button></div>').join('');
    return '<div class="cw-scene-beats"><div class="cw-section-head"><strong>场景节拍</strong><small>节拍是故事位置；点击“记变化”只带入锚点。</small></div>'+(rows||'<div class="card-note">尚无节拍；事件也可放在场景末。</div>')+'<button type="button" class="btn small" data-add-scene-beat="'+esc(scene.id)+'">＋ 添加节拍</button></div>';
  }
  function renderCompositeEffectRow(effect,index,p){
    const characters=p.chars.map(c=>[c.id,c.name]),relations=p.relations.map(r=>[r.id,relationPairLabel(r)+" · "+r.label]),items=(p.items||[]).map(item=>[item.id,item.name]),lore=(p.lore||[]).map(entry=>[entry.id,entry.name]);
    const types=[["character","人物字段"],["knowledge","知情变化"],["relation","关系变化"],["lore","世界设定"],["item","道具流转"],["capability","能力变化"],["death","角色故去"]];
    const control=(field,html)=>'<label>'+field+html+'</label>';
    const select=(field,entries,value)=>'<select data-composite-effect-field="'+field+'" data-effect-index="'+index+'">'+selectOptions(entries,value)+'</select>';
    let fields="";
    if(effect.type==="character")fields=control("人物",select("charId",characters,effect.charId))+control("变化字段",select("field",Object.entries(compositeFieldLabels),effect.field))+(effect.field==="disguise"?control("变化后",select("value",[["true","开始伪装"],["false","结束伪装"]],effect.value)):control("变化后",'<textarea data-composite-effect-field="value" data-effect-index="'+index+'" placeholder="写这一刻确定的新状态">'+esc(effect.value||"")+'</textarea>'));
    if(effect.type==="knowledge")fields=control("关于谁",select("subjectId",characters,effect.subjectId))+control("谁的认知",select("observerId",[["reader","读者"],...characters],effect.observerId))+control("变化后",select("value",Object.entries(knowledgeLabels).filter(([id])=>id!=="unset"),effect.value));
    if(effect.type==="relation")fields=control("关系类型",select("relationId",relations,effect.relationId))+control("动作",select("operation",[["start","建立"],["change","状态变化"],["end","结束"]],effect.operation))+control("变化后的状态",'<input data-composite-effect-field="state" data-effect-index="'+index+'" value="'+esc(effect.state||"")+'" placeholder="如：有限信任；结束可留空">');
    if(effect.type==="lore")fields=control("设定条目",select("loreId",lore,effect.loreId))+control("变化字段",select("field",Object.entries(loreChangeFields),effect.field))+control("变化后",'<textarea data-composite-effect-field="value" data-effect-index="'+index+'" placeholder="只写此时确定发生的变化">'+esc(effect.value||"")+'</textarea>');
    if(effect.type==="item")fields=control("道具",select("itemId",items,effect.itemId))+control("动作",select("operation",[["gain","获得"],["transfer","转交"],["lose","遗失"],["destroy","损毁"]],effect.operation))+(["gain","transfer"].includes(effect.operation)?control("接收人物",select("toCharId",characters,effect.toCharId)):"<p class=card-note>持有人会从此位置的状态自动读取。</p>");
    if(effect.type==="capability")fields=control("人物",select("charId",characters,effect.charId))+control("能力",select("capabilityId",(charById(effect.charId)?.capabilityCatalog||[]).map(cap=>[cap.id,cap.name]),effect.capabilityId))+control("动作",select("operation",[["unlock","解锁"],["lock","失去 / 封锁"]],effect.operation));
    if(effect.type==="death")fields=control("故去人物",select("charId",characters,effect.charId))+'<p class="card-note">只改变实际生命状态；读者或其他人物何时得知，请另加“知情变化”。</p>';
    return '<div class="cw-effect-row"><div class="cw-effect-head"><b>影响 '+String(index+1).padStart(2,"0")+'</b>'+select("type",types,effect.type)+'<button type="button" class="btn small" data-remove-composite-effect="'+index+'">移除</button></div><div class="cw-effect-fields">'+fields+'</div></div>';
  }
  function renderCompositeEditor(ch,p){
    const d=ch.compositeDraft||{},scene=(ch.scenes||[]).find(item=>item.id===d.sceneId),beats=scene?.beats||[];
    const scenes=[["","本章末"],...(ch.scenes||[]).map(item=>[item.id,item.title||"未命名场景"])],beatOptions=[["","场景末"],...beats.map(beat=>[beat.id,beat.text||"未命名节拍"])];
    const rows=(d.effects||[]).map((effect,index)=>renderCompositeEffectRow(effect,index,p)).join("");
    return '<details class="outline-event-editor cw-composite-editor" open><summary>剧情事件 · 一次确认多项影响 <span>人物、关系、世界设定等可属于同一件事</span></summary><p class="outline-event-note">事件是事实来源；先存候选不会改变状态。确认时先看事件前后差异。</p><div class="cw-composite-meta"><label>发生了什么<input data-composite-field="title" value="'+esc(d.title||"")+'" placeholder="例如：凌霜以沈砚身份潜入旧照相馆"></label><label>场景锚点<select data-composite-field="sceneId">'+selectOptions(scenes,d.sceneId||"")+'</select></label><label>发生在<select data-composite-field="beatId" '+(!scene?"disabled":"")+'>'+selectOptions(beatOptions,d.beatId||"")+'</select></label><label class="wide">缘由 / 证据<textarea data-composite-field="note" placeholder="什么行动造成这些变化；不是状态本身">'+esc(d.note||"")+'</textarea></label></div><div class="cw-section-head"><strong>这件事改变了什么</strong><small>同一目标字段在同一事件内只写一次</small></div><div class="cw-effect-list">'+(rows||'<div class="cw-quiet-row">尚无影响。添加后才能作为剧情事实确认。</div>')+'</div><div class="cw-effect-add"><select data-new-composite-type aria-label="新增影响类型">'+selectOptions([["character","人物字段"],["knowledge","知情变化"],["relation","关系变化"],["lore","世界设定"],["item","道具流转"],["capability","能力变化"],["death","角色故去"]],"character")+'</select><button type="button" class="btn small" data-add-composite-effect>＋ 添加影响</button></div><div class="cw-composite-actions"><button type="button" class="btn small" data-save-composite-proposal>'+(d.proposalId?"更新待确认候选":"先存为待确认")+'</button><button type="button" class="btn primary small" data-review-composite>预览并确认事件 →</button></div></details>';
  }
  function renderConfirmedLedger(ch){
    const events=chapterConfirmedEvents(ch);
    const rows=events.map(event=>{
      const impacts=eventImpactRows(event).map(row=>'<div class="cw-impact-row"><span>'+esc(row.label)+'</span><em>'+esc(row.before||"未设置")+'</em><b>→</b><strong>'+esc(row.after||"未设置")+'</strong></div>').join("");
      return '<article class="cw-ledger-entry" data-ledger-event="'+esc(event.id)+'"><div class="cw-ledger-head"><i class="cw-event-dot '+eventTone(event)+'"></i><div><small>'+esc(eventLocation(event))+'</small><strong>'+esc(eventTitle(event))+'</strong><span>'+esc(event.note||eventEffects(event).map(effectSummary).join(" · "))+'</span></div></div><div class="cw-effect-chips">'+eventEffects(event).map(effect=>'<span>'+esc(effectSummary(effect))+'</span>').join("")+'</div><details><summary>查看前后差异</summary>'+(impacts||'<p class="card-note">此事件没有可展示的状态差异。</p>')+'</details><div class="cw-ledger-actions"><button type="button" class="btn small" data-move-confirmed="'+esc(event.id)+'" data-direction="up" title="同位置前移">↑</button><button type="button" class="btn small" data-move-confirmed="'+esc(event.id)+'" data-direction="down" title="同位置后移">↓</button><button type="button" class="btn small" data-remove-confirmed="'+esc(event.id)+'">撤销确认</button></div></article>';
    }).join("");
    return '<details class="outline-event-editor cw-confirmed-ledger" open><summary>已确认剧情事件 <span>'+events.length+' 条 · 从这里回看来源与影响</span></summary><div class="cw-ledger-list">'+(rows||'<div class="cw-quiet-row">尚无已确认事件；人物状态仍来自初始档案。</div>')+'</div></details>';
  }
  function renderChangeProposalPanel(ch){
    const proposals=ch.changeProposals||[];
    const rows=proposals.map(item=>{
      const d=item.draft||{},kind=item.kind||"character",person=charById(d.charId),scene=(ch.scenes||[]).find(s=>s.id===d.sceneId),rel=relationById(d.relationId);
      const fields=[d.displayName&&"显示名",d.appearance&&"外貌",d.personality&&"性格",d.speech&&"说话方式",d.stage&&"阶段",d.state&&"状态",Object.keys(d.knowledgeChanges||{}).length&&"角色认知",d.eventType==="death"&&"故去"].filter(Boolean);
      const label=kind==="composite"?d.title+" · "+(d.effects||[]).length+" 项影响":kind==="relation"?(rel?.label||"关系")+" · "+(d.state||"待定"):kind==="story"?eventTitle({type:d.type,charId:d.charId,capabilityId:d.capabilityId,itemId:d.itemId,state:d.state}):(person?.name||"人物")+" · "+(fields.join(" / ")||"人物变化");
      const beat=scene?.beats?.find(entry=>entry.id===d.beatId);
      return '<div class="cw-proposal-row"><div><small>'+esc(scene?.title||"本章末")+(beat?' · '+esc(beat.text||"节拍")+'后':d.beat?' · '+esc(d.beat):'')+' · '+esc(kind==="composite"?"剧情事件":kind==="relation"?"关系":person?.name||"人物")+'</small><strong>'+esc(label)+'</strong><span>'+esc(d.note||"等待作者确认")+'</span></div><div><button type="button" class="btn small" data-edit-proposal="'+esc(item.id)+'">载入编辑</button><button type="button" class="btn small primary" data-confirm-proposal="'+esc(item.id)+'">'+(kind==="composite"?"预览并确认":"确认变化")+'</button><button type="button" class="btn small" data-discard-proposal="'+esc(item.id)+'">丢弃</button></div></div>';
    }).join("");
    return '<details class="outline-event-editor cw-proposal-panel" '+(proposals.length?"open":"")+'><summary>待确认变化 <span>'+proposals.length+' 条 · 候选不会改写人物状态</span></summary><p class="outline-event-note">大纲或正文的描述只提出可能的变化；人物、关系、道具和能力都要确认后才进入时间线。</p>'+(rows||'<div class="cw-quiet-row">暂无候选。可以在下方填写变化，再保存为待确认。</div>')+'</details>';
  }
  function renderLegacyOutlineEditors(ch,p){
    const scenes=ch.scenes||[];
    const sceneRows=scenes.map((s,si)=>{
      s.castIds=s.castIds||[];s.interactions=s.interactions||[];
      const cast=p.chars.map(c=>'<label class="scene-person-option"><input type="checkbox" data-scene-person="'+esc(c.id)+'" data-scene-id="'+esc(s.id)+'" '+(s.castIds.includes(c.id)?'checked':'')+'><span>'+esc(characterSnapshot(c.id,ch.id,s.id,"before")?.displayName||c.name)+'</span></label>').join("");
      const interactions=s.interactions.map(it=>'<div class="scene-focus-row"><span class="card-note">互动 '+(s.interactions.indexOf(it)+1)+'</span><select data-scene-interaction="relation" data-scene-id="'+esc(s.id)+'" data-interaction-id="'+esc(it.id)+'"><option value="">引用关系（可选）</option>'+p.relations.map(r=>'<option value="'+esc(r.id)+'" '+((it.relationIds||[]).includes(r.id)?"selected":"")+'>'+esc(relationPairLabel(r)+" · "+r.label)+'</option>').join("")+'</select><input data-scene-interaction="note" data-scene-id="'+esc(s.id)+'" data-interaction-id="'+esc(it.id)+'" value="'+esc(it.note||"")+'" placeholder="这次互动如何改变局面 / 体现关系？"><button type="button" class="btn small" data-remove-interaction="'+esc(s.id)+':'+esc(it.id)+'">×</button></div>').join("");
      return '<article class="card scene-card"><div class="scene-card-head"><strong>场景 '+(si+1)+'</strong><div><button type="button" class="btn small" data-set-scene-anchor="'+esc(s.id)+'">'+(ch.characterChangeDraft?.sceneId===s.id?'✓ 人物节点锚点':'设为人物节点锚点')+'</button> <button type="button" class="btn small" data-remove-scene="'+esc(s.id)+'">移除场景</button></div></div><input data-scene-field="title" data-scene-id="'+esc(s.id)+'" value="'+esc(s.title||"")+'" placeholder="场景标题 / 地点 / 时间"><div class="field"><label>登场人物</label><div class="scene-cast-options">'+(cast||'<span class="card-note">尚无人物档案</span>')+'</div></div><div class="scene-interactions"><div class="card-title">人物互动与关系引用</div>'+(interactions||'<div class="card-note">尚未添加互动；人物关系在关系网络维护，这里只选择本场发生的互动。</div>')+'<button type="button" class="btn small" data-add-interaction="'+esc(s.id)+'">＋ 添加人物互动</button></div></article>';
    }).join("");
    const d=ch.characterChangeDraft,characterOptions=p.chars.map(c=>'<option value="'+esc(c.id)+'" '+(c.id===d.charId?"selected":"")+'>'+esc(c.name)+'</option>').join("");
    const relationDraft=ch.relationChangeDraft,relationOptions=p.relations.map(r=>'<option value="'+esc(r.id)+'" '+(r.id===relationDraft.relationId?"selected":"")+'>'+esc(relationPairLabel(r)+" · "+r.label)+'</option>').join("");
    const chapterNodes=chapterConfirmedEvents(ch).flatMap(event=>eventEffects(event).filter(effect=>effect.type==="character"||effect.type==="death").map(effect=>'<div class="outline-node-summary"><strong>'+esc(charById(effect.charId)?.name||"人物")+' · '+esc(effectSummary(effect))+'</strong><span>'+esc(eventLocation(event))+' · '+esc(event.note||"人物状态变化")+'</span></div>')).join("");
    const relationNodes=chapterConfirmedEvents(ch).flatMap(event=>eventEffects(event).filter(effect=>effect.type==="relation").map(effect=>'<div class="outline-node-summary"><strong>'+esc(relationById(effect.relationId)?.label||"关系")+' → '+esc(effect.state||"关系变化")+'</strong><span>'+esc(eventLocation(event))+' · '+esc(event.note||"")+'</span></div>')).join("");
     return '<details class="outline-event-editor" open><summary>场景与人物互动 <span>场景安排在大纲；关系类型在关系网络</span></summary><p class="outline-event-note">一个章节可以有多个场景；逐场安排登场人物和互动，可引用多条并存关系。没有变化的章节不用创建人物或关系节点。</p><div class="scene-list">'+(sceneRows||'<div class="card-note">本章还没有拆分场景。</div>')+'</div><button type="button" class="btn small" data-action="add-scene">＋ 添加场景</button></details>'+ 
        renderCompositeEditor(ch,p)+renderChangeProposalPanel(ch)+renderConfirmedLedger(ch)+
      '<details class="outline-event-editor"><summary>人物状态变化 <span>确认后生成该章人物卡节点</span></summary><p class="outline-event-note">这里只记录相对基础人物卡的剧情变化；假名、易容及读者／角色知情状态也可以记录。不会根据大纲文字静默改卡。</p>'+(p.chars.length?'<div class="field"><label>变化角色</label><select data-character-draft="charId">'+characterOptions+'</select></div><div class="field"><label>锚点场景</label><select data-character-draft="sceneId"><option value="">本章末</option>'+ (ch.scenes||[]).map(s=>'<option value="'+esc(s.id)+'" '+(s.id===d.sceneId?'selected':'')+'>'+esc(s.title||"未命名场景")+'</option>').join("")+'</select></div><div class="outline-change-grid"><div class="field"><label>人物阶段</label><input data-character-draft="stage" value="'+esc(d.stage||"")+'" placeholder="如：伪装潜入期" /></div><div class="field"><label>当前状态</label><input data-character-draft="state" value="'+esc(d.state||"")+'" placeholder="只在实质变化时填写" /></div><div class="field"><label>事件类型</label><select data-character-draft="eventType"><option value="character">人物变化</option><option value="capability">能力解锁 / 变化</option><option value="death">角色故去</option><option value="item">道具变化</option></select></div><div class="field"><label>显示名 / 假名</label><input data-character-draft="displayName" value="'+esc(d.displayName||"")+'" placeholder="留空则沿用" /></div><label class="check-field"><input type="checkbox" data-character-draft="disguise" '+(d.disguise?"checked":"")+'> 本章处于伪装 / 易容</label><div class="field"><label>外貌</label><textarea data-character-draft="appearance" placeholder="留空则沿用基础人物卡">'+esc(d.appearance||"")+'</textarea></div><div class="field"><label>性格</label><textarea data-character-draft="personality" placeholder="留空则沿用基础人物卡">'+esc(d.personality||"")+'</textarea></div><div class="field"><label>说话方式</label><textarea data-character-draft="speech" placeholder="留空则沿用基础人物卡">'+esc(d.speech||"")+'</textarea></div><details class="outline-more-fields"><summary>更多人物卡字段变化（身份、背景、能力等）</summary><div class="outline-change-grid extra"><div class="field"><label>角色类型</label><input data-character-draft="role" value="'+esc(d.role||"")+'" placeholder="留空则沿用" /></div><div class="field"><label>身份信息</label><textarea data-character-draft="identity" placeholder="留空则沿用">'+esc(d.identity||"")+'</textarea></div><div class="field"><label>身材 / 体态</label><textarea data-character-draft="physique" placeholder="留空则沿用">'+esc(d.physique||"")+'</textarea></div><div class="field"><label>背景经历</label><textarea data-character-draft="background" placeholder="留空则沿用">'+esc(d.background||"")+'</textarea></div><div class="field"><label>能力 / 特长</label><textarea data-character-draft="ability" placeholder="留空则沿用">'+esc(d.ability||"")+'</textarea></div><div class="field"><label>习惯 / 行为</label><textarea data-character-draft="habits" placeholder="留空则沿用">'+esc(d.habits||"")+'</textarea></div><div class="field wide"><label>身份标签（用顿号分隔）</label><input data-character-draft="tags" value="'+esc(Array.isArray(d.tags)?d.tags.join("、"):(d.tags||""))+'" placeholder="留空则沿用基础人物卡" /></div></div></details><div class="field"><label>读者对真相的认知</label><select data-character-draft="readerKnowledge">'+["沿用此前认知","读者尚未知情","读者开始怀疑","读者已知真实身份","本章揭露真相"].map(x=>'<option '+(x===(d.readerKnowledge||"沿用此前认知")?"selected":"")+'>'+x+'</option>').join("")+'</select></div><div class="field wide"><label>哪些角色知道 / 怀疑真相</label><input data-character-draft="characterKnowledge" value="'+esc(d.characterKnowledge||"")+'" placeholder="例如：泽维尔（开始怀疑）" /></div><div class="field wide"><label>本章变化原因 / 节点说明</label><input data-character-draft="note" value="'+esc(d.note||"")+'" placeholder="例如：易容后以沈砚身份进入旧照相馆" /></div></div><button type="button" class="btn primary small" data-action="record-character-node">确认并记录变化事件</button>':'<div class="empty">先创建人物卡。</div>')+'<div class="outline-node-list">'+(chapterNodes||'<div class="card-note">本章尚无已确认的人物变化节点。</div>')+'</div></details>'+
      '<details class="outline-event-editor"><summary>关系状态变化 <span>确认后写入关系网络时间线</span></summary><p class="outline-event-note">场景关系焦点属于大纲里的互动；关系状态变化才写入关系时间线。</p>'+(p.relations.length?'<div class="field"><label>发生变化的关系</label><select data-relation-draft="relationId">'+relationOptions+'</select></div><div class="field"><label>变化后的关系状态</label><input data-relation-draft="state" value="'+esc(relationDraft.state||"")+'" placeholder="例如：有限信任 / 公开决裂" /></div><div class="field"><label>变化原因 / 事件</label><textarea data-relation-draft="note" placeholder="是什么事件造成这个变化？">'+esc(relationDraft.note||"")+'</textarea></div><button type="button" class="btn primary small" data-action="record-relation-node">确认并记录关系变化</button>':'<div class="empty">先到“设定 → 关系网络”建立人物关系。</div>')+'<div class="outline-node-list">'+(relationNodes||'<div class="card-note">本章尚无已确认的关系变化节点。</div>')+'</div></details>'+
      '<details class="outline-event-editor"><summary>故事事件 <span>本章可有多个角色事件、能力和生死变化</span></summary><div class="event-list">'+((ch.events||[]).map(e=>'<div class="outline-node-summary"><strong>'+esc(charById(e.charId)?.name||"人物")+' · '+esc(({death:"故去",capability:"能力变化",item:"道具变化",character:"人物状态"})[e.type]||e.type)+'</strong><span>'+esc(e.note||e.state||e.itemName||"已记录")+(e.sceneId?' · '+esc(ch.scenes?.find(s=>s.id===e.sceneId)?.title||"场景"):" · 本章末")+'</span></div>').join("")||'<div class="card-note">目前没有其他故事事件。</div>')+'</div><div class="outline-change-grid"><div class="field"><label>角色</label><select data-event-field="charId">'+characterOptions+'</select></div><div class="field"><label>场景锚点</label><select data-event-field="sceneId"><option value="">本章末</option>'+(ch.scenes||[]).map(s=>'<option value="'+esc(s.id)+'">'+esc(s.title||"未命名场景")+'</option>').join("")+'</select></div><div class="field"><label>事件类型</label><select data-event-field="type"><option value="character">人物状态</option><option value="capability">能力解锁 / 变化</option><option value="death">角色故去</option><option value="item">重要道具变化</option></select></div><div class="field"><label>事件结果 / 名称</label><input data-event-field="state" placeholder="如：已故 / 未解锁→已解锁 / 遗失"></div><div class="field wide"><label>事件说明</label><input data-event-field="note" placeholder="触发、缘由、知情情况"></div><button type="button" class="btn primary small" data-add-story-event>确认添加事件</button></div></details>';
  }
  function inspectorField(label,key,val,ph,wide){return '<div class="field '+(wide?"wide":"")+'"><label>'+label+'</label><textarea data-outline-field="'+key+'" placeholder="'+esc(ph||"")+'">'+esc(val||"")+'</textarea></div>';}
  function renderLegacyScenePlan(ch,scene){
    if(!hasLegacyScenePlan(ch))return "";
    const plan=legacyScenePlan(ch),parts=[plan.beats.length&&plan.beats.length+" 个节拍",plan.emotion&&"情绪方向",plan.dialogue&&"对话方向",plan.focus&&"写作重点"].filter(Boolean);
    return '<aside class="cw-legacy-scene-plan"><div><strong>旧章节安排尚未分配到场景</strong><p>'+esc(parts.join(" · "))+'。请决定它属于哪个场景；移入时保留本场已有内容，并把不同的旧内容追加在后。</p></div><button type="button" class="btn small" data-import-legacy-plan="'+esc(scene?.id||"new")+'">'+(scene?'移入当前场景':'创建场景并移入')+'</button></aside>';
  }
  function sceneTextField(scene,label,key,placeholder){return '<div class="field"><label>'+label+'</label><textarea data-scene-field="'+key+'" data-scene-id="'+esc(scene.id)+'" placeholder="'+esc(placeholder)+'">'+esc(scene[key]||'')+'</textarea></div>';}
  function renderSceneWritingFields(scene){
    return '<section class="cw-scene-writing"><div class="cw-section-head"><strong>本场写作安排</strong><small>仅作用于这个场景，不写成整章要求。</small></div><div class="cw-scene-writing-grid">'+sceneTextField(scene,'情绪方向','emotion','这一场从什么情绪走向什么情绪？')+sceneTextField(scene,'对话方向','dialogue','本场对话要交换什么信息、呈现什么关系？')+sceneTextField(scene,'写作重点','focus','视角、节奏、伏笔与避免事项')+'</div></section>';
  }
  function renderOutlineScenePanel(ch,p){
    const scenes=ch.scenes||[],selectedId=selectedSceneByChapter.get(ch.id);
    const scene=scenes.find(item=>item.id===selectedId)||scenes[0];
    if(scene)selectedSceneByChapter.set(ch.id,scene.id);
    const list=scenes.map((item,index)=>{
      const count=chapterConfirmedEvents(ch).filter(event=>event.sceneId===item.id).length;
      return '<button type="button" class="outline-scene-choice '+(item.id===scene?.id?'active':'')+'" data-select-outline-scene="'+esc(item.id)+'"><i class="outline-scene-dot" aria-hidden="true"></i><span class="outline-scene-copy"><small>场景 '+String(index+1).padStart(2,'0')+'</small><strong>'+esc(item.title||'未命名场景')+'</strong><em>'+(item.castIds||[]).length+' 人登场 · '+(item.beats||[]).length+' 个节拍 · '+count+' 件已确认事件</em></span></button>';
    }).join('');
    if(!scene)return '<div class="outline-panel-intro"><strong>场景编排</strong><p>场景记录发生了什么、谁登场和关系如何被呈现。只有确认后的变化才进入相应进程。</p></div>'+renderLegacyScenePlan(ch,null)+'<div class="empty">本章尚未拆分场景。</div><button type="button" class="btn primary small" data-action="add-scene">＋ 添加第一个场景</button>';
    const scenePeople=p.chars.concat((p.npcs||[]).filter(n=>(ch.cast||[]).includes(n.id)));
    const cast=scenePeople.map(c=>'<label class="scene-person-option"><input type="checkbox" data-scene-person="'+esc(c.id)+'" data-scene-id="'+esc(scene.id)+'" '+((scene.castIds||[]).includes(c.id)?'checked':'')+'><span>'+esc(characterSnapshot(c.id,ch.id,scene.id,'before')?.displayName||c.name)+(charById(c.id)?'':' · 临时')+'</span></label>').join('');
    const interactions=(scene.interactions||[]).map((it,index)=>{
      const selected=it.relationIds||[];
      const choices=p.relations.map(r=>'<label><input type="checkbox" data-scene-interaction-relation="'+esc(r.id)+'" data-scene-id="'+esc(scene.id)+'" data-interaction-id="'+esc(it.id)+'" '+(selected.includes(r.id)?'checked':'')+'><span>'+esc(relationPairLabel(r)+' · '+r.label)+'</span></label>').join('');
      return '<div class="outline-interaction"><div class="outline-interaction-head"><strong>互动 '+(index+1)+'</strong><button type="button" class="btn small" data-remove-interaction="'+esc(scene.id)+':'+esc(it.id)+'">移除</button></div><input data-scene-interaction="note" data-scene-id="'+esc(scene.id)+'" data-interaction-id="'+esc(it.id)+'" value="'+esc(it.note||'')+'" placeholder="这次互动如何推进情节或呈现关系？"><details class="outline-relation-refs"><summary>引用已有关系 · '+selected.length+' 条</summary><div>'+(choices||'<span class="card-note">先到关系网络建立关系类型。</span>')+'</div></details></div>';
    }).join('');
    const events=chapterConfirmedEvents(ch).filter(event=>event.sceneId===scene.id);
    return '<div class="outline-panel-intro"><strong>场景编排</strong><p>按故事顺序安排登场、互动和节拍；左侧是场景线，不是人物变化记录。</p></div>'+renderLegacyScenePlan(ch,scene)+'<div class="outline-scene-layout"><nav class="outline-scene-list" aria-label="本章场景时间线"><div class="outline-scene-steps">'+list+'</div><button type="button" class="btn small" data-action="add-scene">＋ 添加场景</button></nav><div class="outline-scene-detail"><article class="scene-card"><div class="scene-card-head"><strong>场景 '+(scenes.indexOf(scene)+1)+'</strong><div><button type="button" class="btn small" data-record-scene="'+esc(scene.id)+'">在此记录变化 →</button><button type="button" class="btn small" data-remove-scene="'+esc(scene.id)+'">移除</button></div></div><div class="field"><label>场景标题 / 地点 / 时间</label><input data-scene-field="title" data-scene-id="'+esc(scene.id)+'" value="'+esc(scene.title||'')+'" placeholder="给场景一个可辨识的标题"></div>'+sceneTextField(scene,'本场内容','summary','这场具体发生什么？')+'<div class="field"><label>本场登场人物</label><div class="scene-cast-options">'+(cast||'<span class="card-note">尚无人物档案</span>')+'</div></div>'+renderSceneBeats(scene)+'<div class="scene-interactions"><div class="cw-section-head"><strong>人物互动与关系焦点</strong><small>可引用多条并存关系；本场焦点不改变全局优先级。</small></div>'+(interactions||'<div class="card-note">本场尚未安排人物互动。</div>')+'<button type="button" class="btn small" data-add-interaction="'+esc(scene.id)+'">＋ 添加互动</button></div>'+renderSceneWritingFields(scene)+'</article><section class="outline-scene-facts"><strong>本场已确认事实</strong><span>'+events.length+' 件</span>'+(events.map(event=>'<button type="button" data-open-scene-event="'+esc(event.id)+'"><small>'+esc(eventLocation(event))+'</small><b>'+esc(eventTitle(event))+'</b></button>').join('')||'<p class="card-note">尚无确认事件；登场与互动本身不是变化。</p>')+'</section></div></div>';
  }
  function renderOutlineChangesPanel(ch,p){
    const characterDraft=ch.characterChangeDraft||{},relationDraft=ch.relationChangeDraft||{},storyDraft=ch.storyEventDraft||{};
    const legacy=(ch.changeProposals||[]).some(item=>item.kind!=='composite')||characterDraft.eventType==='death'||characterDraft.disguiseTouched||(characterDraft.readerKnowledge&&characterDraft.readerKnowledge!=='沿用此前认知')||Object.keys(characterDraft.knowledgeChanges||{}).length>0||['stage','state','displayName','appearance','personality','speech','role','identity','physique','background','ability','habits','tags','characterKnowledge','note'].some(key=>characterDraft[key]?.length)||!!relationDraft.state||!!relationDraft.note||storyDraft.type!=='character'||!!storyDraft.state||!!storyDraft.note;
    let legacyEditors='';
    if(legacy){
      const template=document.createElement('template');template.innerHTML=renderLegacyOutlineEditors(ch,p);
      legacyEditors=[...template.content.querySelectorAll('.outline-event-editor')].slice(4).map(item=>item.outerHTML).join('');
    }
    return '<div class="outline-panel-intro"><strong>变化记录</strong><p>一件剧情事件可影响人物、关系、世界设定等多项内容。候选不改变状态，确认后才从锚点生效。</p><div class="outline-fact-counts"><span><b>'+(ch.changeProposals||[]).length+'</b> 待确认</span><span><b>'+chapterConfirmedEvents(ch).length+'</b> 已确认</span></div></div>'+renderCompositeEditor(ch,p)+renderChangeProposalPanel(ch)+renderConfirmedLedger(ch)+(legacyEditors?'<details class="outline-event-editor" data-legacy-proposal-editors><summary>兼容旧候选的单项编辑</summary>'+legacyEditors+'</details>':'');
  }
  function renderOutlineInspector(ch,p){
    const tabs=[['overview','章节概览'],['scenes','场景编排'],['changes','变化记录']];
    const navigation='<div class="outline-panel-tabs" role="tablist" aria-label="章节大纲工作区">'+tabs.map(([id,label])=>'<button type="button" role="tab" aria-selected="'+(outlinePanel===id)+'" data-outline-panel="'+id+'" class="'+(outlinePanel===id?'active':'')+'">'+label+'</button>').join('')+'</div>';
    const overview='<div class="outline-panel-intro"><strong>章节概览</strong><p>这里只写本章发生什么，以及谁会登场。具体节奏和写作安排放在场景编排。</p></div><div class="inspector-fields outline-overview-fields">'+inspectorField('章节内容','summary',ch.summary,'本章发生什么？')+castEditor(ch,p)+'</div>';
    const body=outlinePanel==='scenes'?renderOutlineScenePanel(ch,p):outlinePanel==='changes'?renderOutlineChangesPanel(ch,p):overview;
    const index=p.chapters.indexOf(ch),quick=outlineIndexCollapsed?'<div class="outline-quick-chapters"><button type="button" class="btn small" data-outline-step="-1" '+(index<=0?'disabled':'')+' aria-label="上一章">←</button><select data-outline-quick-chapter aria-label="切换大纲章节">'+selectOptions(p.chapters.map(item=>[item.id,'第 '+item.number+' 章 · '+item.title]),ch.id)+'</select><button type="button" class="btn small" data-outline-step="1" '+(index>=p.chapters.length-1?'disabled':'')+' aria-label="下一章">→</button></div>':'';
    return '<div class="inspector-title"><span>第 '+ch.number+' 章 · '+esc(ch.title||'未命名')+'</span><div class="outline-inspector-actions"><span class="chip blue">'+(ch.scenes||[]).length+' 个场景</span><button type="button" class="btn small" data-toggle-outline-index aria-expanded="'+(!outlineIndexCollapsed)+'">'+(outlineIndexCollapsed?'展开章节目录':'收起章节目录')+'</button></div></div>'+quick+navigation+'<div class="outline-panel-body" role="tabpanel">'+body+'</div>';
  }
  function renderChapter(){
    const p=project();p.chapters=p.chapters||[];
    if(!selectedChapter||!chapter(selectedChapter))selectedChapter=p.chapters[0]?.id||"";
    const ch=chapter(selectedChapter);
    if(!ch)return '<section class="page"><div class="page-head"><div><div class="eyebrow">WORKFLOW / 04</div><h1>章节</h1><div class="subtitle">正文编辑依赖章节大纲创建。</div></div></div><div class="card" style="padding:25px"><div class="empty">当前项目没有章节。请先到“大纲 → 章节大纲”创建章节。</div><button class="btn primary" style="margin-top:13px" data-action="go-outline">前往章节大纲</button></div></section>';
    const v=volume(ch.volumeId);
    return '<section class="page"><div class="page-head"><div><div class="eyebrow">WORKFLOW / 04</div><h1>章节</h1><div class="subtitle">章节正文与章节大纲绑定；章节顺序只在“大纲”中调整。</div></div><div class="head-actions"><span class="chip mint">大纲驱动</span><button class="btn" data-action="toggle-chapter-outline">本章大纲　▾</button><button class="btn" data-action="read-current">▷ 阅读</button></div></div><div class="chapter-layout"><aside class="card chapter-nav"><div class="chapter-nav-head"><strong>章节正文</strong><span class="chip">'+p.chapters.length+'</span></div>'+p.volumes.map(vol=>'<div class="card-note" style="padding:8px 7px 3px">'+esc(vol.title)+'</div>'+p.chapters.filter(x=>x.volumeId===vol.id).map(x=>'<div class="chapter-nav-item '+(x.id===ch.id?"active":"")+'" data-select-chapter="'+esc(x.id)+'"><span class="ch-n">第 '+x.number+' 章</span><span class="ch-title">'+esc(x.title)+'</span></div>').join("")).join("")+'<div class="outline-footnote" style="padding:9px">新增与排序请前往「大纲 → 章节大纲」</div></aside>'+
    '<section class="card editor-card"><div class="editor-bar"><div class="editor-title"><input id="chapterTitleInput" value="'+esc(ch.title)+'" aria-label="章节标题"><div class="editor-sub">'+esc(v?v.title:"未分卷")+' · 第 '+ch.number+' 章</div></div><div class="editor-tools"><button class="tool-btn" data-command="bold" title="加粗">B</button><button class="tool-btn" data-command="italic" title="斜体"><i>I</i></button><button class="tool-btn" data-command="formatBlock" data-value="blockquote" title="引用">❝</button><button class="tool-btn" data-action="toggle-chapter-outline" title="显示本章大纲">☷</button><button class="tool-btn ai" data-action="ai-from-chapter">✦ AI 协作</button></div></div><div class="editor-paper" id="editorPaper" contenteditable="true" spellcheck="false">'+(ch.body||"")+'</div><div class="editor-status"><span id="wordStatus">'+wordCount(ch.body).toLocaleString()+' 字 · 自动保存</span>'+chapterStatusControl(ch)+'</div></section>'+
    '<button class="chapter-local-scrim" data-close-chapter-outline aria-label="关闭本章大纲"></button><aside class="card outline-live chapter-outline-drawer"><div class="inspector-title"><span>本章大纲</span><button class="btn small" data-action="go-outline-scenes">场景编排 →</button><button class="btn small" data-close-chapter-outline>×</button></div><div class="card-note" style="margin:-6px 0 11px">这里只编辑章节内容与登场人物；节拍、情绪、对话和写作重点在具体场景中编辑。</div>'+inspectorField("章节内容","summary",ch.summary,"本章发生什么？")+castEditor(ch,p)+'</aside></div></section>';
  }
  function renderReview(){
    const p=project();p.chapters=p.chapters||[];
    if(!reviewChapter||!chapter(reviewChapter))reviewChapter=p.chapters[0]?.id||"";
    const ch=chapter(reviewChapter),total=p.chapters.reduce((n,c)=>n+wordCount(c.body),0),versions=p.chapters.reduce((n,c)=>n+(c.versions||[]).length,0),done=p.chapters.filter(c=>wordCount(c.body)>30).length;
    let compare="";
    if(ch&&(compareA||compareB)){
      const vers=ch.versions||[],a=vers.find(v=>v.id===compareA),b=vers.find(v=>v.id===compareB);
      if(a&&b){const da=plainParagraphs(a.body),db=plainParagraphs(b.body),rows=Math.max(da.length,db.length);let left="",right="";for(let i=0;i<rows;i++){let x=da[i]||"",y=db[i]||"";if(x===y){left+=esc(x)+"\n";right+=esc(y)+"\n";}else{left+='<del>'+esc(x||"（无内容）")+'</del>\n';right+='<ins>'+esc(y||"（无内容）")+'</ins>\n';}}compare='<div class="diff-grid"><div><div class="card-note" style="margin-bottom:5px">左侧 · '+esc(a.label)+' · '+esc(a.time||"")+'</div><div class="diff-pane">'+left+'</div></div><div><div class="card-note" style="margin-bottom:5px">右侧 · '+esc(b.label)+' · '+esc(b.time||"")+'</div><div class="diff-pane">'+right+'</div></div></div>';}
    }
    const counts={draft:0,review:0,final:0};p.chapters.forEach(c=>counts[chapterStatus(c).id]++);
    const visibleVersions=(ch?.versions||[]).filter(v=>versionFilter!=="important"||v.kind==="milestone");
    const versionOptions=(ch?.versions||[]).map(v=>'<option value="'+esc(v.id)+'">'+esc(v.label)+' · '+esc(v.time||"")+'</option>').join("");
    return '<section class="page"><div class="page-head"><div><h1>审阅</h1><div class="subtitle">创作状态、重要版本与修改对比</div></div><div class="head-actions"><button class="btn" data-action="read-current">▷ 阅读当前章</button><button class="btn primary" data-action="compare-latest" '+(!ch||(ch.versions||[]).length<2?"disabled":"")+'>⇄ 比较最近版本</button></div></div>'+
      '<div class="review-stats">'+[["草稿",counts.draft],["待审阅",counts.review],["已定稿",counts.final],["版本记录",versions]].map(([label,n])=>'<div class="review-stat"><strong>'+n+'</strong><span>'+label+'</span></div>').join("")+'</div>'+
      '<div class="review-layout"><section class="card review-left"><div class="card-head" style="padding:0 0 10px"><div class="card-title">章节进度</div><span class="chip">'+p.chapters.length+' 章</span></div>'+p.chapters.map(c=>'<div class="review-chapter '+(ch&&c.id===ch.id?"active":"")+'" data-review-chapter="'+esc(c.id)+'"><span class="rc-index">'+String(c.number).padStart(2,"0")+'</span><div style="flex:1;min-width:0"><strong>'+esc(c.title)+'</strong><small>'+esc((volume(c.volumeId)||{}).title||"未分卷")+' · '+wordCount(c.body)+' 字</small></div><span class="chip status-'+chapterStatus(c).id+'">'+chapterStatus(c).label+'</span></div>').join("")+(p.chapters.length?"":'<div class="empty">先从章节大纲创建章节。</div>')+'</section>'+
      '<section class="card review-right">'+(ch?'<div class="version-head" style="margin:0"><div><div class="card-title">第 '+ch.number+' 章 · '+esc(ch.title)+'</div><div class="card-note">状态由作者设置；临近的自动记录会合并。</div></div>'+chapterStatusControl(ch)+'</div>'+
      '<div class="review-toolbar"><div class="segmented"><button data-version-filter="all" class="'+(versionFilter==="all"?"active":"")+'">全部版本</button><button data-version-filter="important" class="'+(versionFilter==="important"?"active":"")+'">重要版本</button></div><button class="btn small" data-action="mark-version">☆ 标记当前版本</button></div>'+
      '<div class="version-list">'+visibleVersions.map(v=>{const i=ch.versions.indexOf(v);return '<div class="version-item '+esc(v.kind||"human")+'"><span class="v-dot"></span><div class="version-copy"><strong>'+(v.kind==="milestone"?"☆ ":"")+esc(v.label||"修改记录")+'</strong><small style="display:block">'+esc(v.time||"")+' · '+wordCount(v.body)+' 字'+(v.kind==="auto"?" · 自动合并":"")+'</small></div><button data-name-version="'+esc(v.id)+'">命名</button><button data-compare-version="'+esc(v.id)+'" data-side="a">选左</button><button data-compare-version="'+esc(v.id)+'" data-side="b">选右</button>'+(i?'<button data-restore-version="'+esc(v.id)+'">恢复</button>':'<span class="card-note">最近记录</span>')+'</div>';}).join("")+(visibleVersions.length?"":'<div class="empty">'+(versionFilter==="important"?"还没有重要版本，可标记当前版本或给已有记录命名。":"编辑正文后会出现版本记录。")+'</div>')+'</div>'+
      '<div class="compare-box"><div class="compare-controls"><strong style="font-size:11px">版本差异</strong><select id="compareSelectA"><option value="">选择左侧版本</option>'+versionOptions+'</select><span class="card-note">对比</span><select id="compareSelectB"><option value="">选择右侧版本</option>'+versionOptions+'</select><button class="btn small" data-action="run-compare">查看差异</button></div>'+(compare||'<div class="card-note">选择两个版本，逐段查看变化。</div>')+'</div>'+
      '<div class="reading-strip"><div><strong>阅读当前章</strong><small>字体可调 · 底部上下章导航</small></div><button class="btn small" data-action="read-current">打开阅读器 →</button></div>':'<div class="empty">选择一章查看修改历史。</div>')+'</section></div></section>';
  }
  function chapterStatus(ch){const id=["draft","review","final"].includes(ch?.status)?ch.status:"draft";return {id,label:{draft:"草稿",review:"待审阅",final:"已定稿"}[id]};}
  function chapterStatusControl(ch){return '<label class="chapter-status-control"><span>创作状态</span><select data-chapter-status="'+esc(ch.id)+'">'+[["draft","草稿"],["review","待审阅"],["final","已定稿"]].map(([id,label])=>'<option value="'+id+'" '+(chapterStatus(ch).id===id?"selected":"")+'>'+label+'</option>').join("")+'</select></label>';}
  function bindChapterStatus(){
    $$("[data-chapter-status]").forEach(el=>el.onchange=()=>{const c=chapter(el.dataset.chapterStatus);if(!c)return;c.status=el.value;saveState();if(moduleId==="review")render();else toast("本章状态："+chapterStatus(c).label);});
  }

  function renderReviewNotes(){
    const ch=chapter(reviewChapter),host=$(".review-right");
    if(!ch||!host||!(ch.reviewNotes||[]).length)return;
    const box=document.createElement("section");box.className="compare-box";
    box.innerHTML='<div class="card-title">已采纳的审阅备注</div>'+ch.reviewNotes.map(n=>'<p style="font-size:11px;line-height:1.7;color:#c2cbd4;border-top:1px solid #3c4650;padding-top:8px">'+esc(n.text)+'<small style="display:block;color:#7f8b99">'+esc(n.time||"")+'</small></p>').join("");
    host.appendChild(box);
  }
  function plainParagraphs(html){const d=document.createElement("div");d.innerHTML=html||"";return Array.from(d.querySelectorAll("p")).map(p=>p.textContent.trim()).filter(Boolean);}

  function bindModule(){
    if(moduleId==="project"){bindProjectTabs();if(projectView==="dashboard")bindDashboard();else bindProject();}
    if(moduleId==="ideas")bindIdeas();
    if(moduleId==="setting")bindSetting();
    if(moduleId==="outline")bindOutline();
    if(moduleId==="chapter")bindChapter();
    if(moduleId==="review")bindReview();
  }
  function bindProjectTabs(){
    $$('[data-project-view]').forEach(button=>button.onclick=()=>{if(projectView===button.dataset.projectView)return;projectView=button.dataset.projectView;render();$('#work').scrollTop=0;});
  }
  function bindProject(){
    $$("[data-project-field]").forEach(el=>{const key=el.dataset.projectField;el.value=project()[key]??"";el.addEventListener("input",()=>{project()[key]=key==="target"?Number(el.value):el.value;saveState();if(key==="title"){refreshProjectSelect();$("#topProjectTitle").textContent=project().title;syncAIDock();}});});
    $$("[data-project]").forEach(el=>el.onclick=()=>{projectId=el.dataset.project;try{localStorage.setItem(ACTIVE_PROJECT_STORE,projectId);}catch(err){}selectedChapter=project().chapters[0]?.id||"";selectedChar=project().chars[0]?.id||"";selectedVolume=project().volumes[0]?.id||"";reviewChapter=selectedChapter;render();});
    $$('[data-action="new-project"]').forEach(b=>b.onclick=()=>openForm("新建项目",[{key:"title",label:"书名",placeholder:"例如：玻璃海岸"},{key:"genre",label:"类型",placeholder:"例如：奇幻悬疑"}],vals=>{const p={id:uid(),title:vals.title||"未命名作品",genre:vals.genre||"",theme:"",style:"",synopsis:"",pov:"",target:50000,aiRules:"AI 输出仅作为待审阅候选。",status:"草稿",master:"",volumes:[{id:uid(),title:"第一卷",summary:""}],chars:[],relations:[],lore:[],chapters:[]};state.projects.push(p);projectId=p.id;try{localStorage.setItem(ACTIVE_PROJECT_STORE,projectId);}catch(err){}selectedChapter="";selectedChar="";selectedVolume=p.volumes[0].id;reviewChapter="";saveState("项目已创建");render();}));
    $$('[data-action="continue-writing"]').forEach(b=>b.onclick=()=>{if(project().chapters.length){selectedChapter=project().chapters[0].id;setModule("chapter");}else{setModule("outline");}});
  }
  function bindIdeas(){
    const filter=()=>{
      let visible=0;const query=ideaQuery.toLocaleLowerCase();
      $$('[data-idea-card]').forEach(card=>{const idea=state.ideas.find(item=>item.id===card.dataset.ideaCard),text=[idea?.title,idea?.content,...(Array.isArray(idea?.tags)?idea.tags:[])].join(' ').toLocaleLowerCase();card.hidden=(ideaType!=='all'&&idea?.type!==ideaType)||!text.includes(query);if(!card.hidden)visible++;});
      $('#ideaVisibleCount').textContent='显示 '+visible+' / '+state.ideas.length+' 条';$('#ideaEmpty').hidden=!!visible;
    };
    $('#ideaSearch').oninput=e=>{ideaQuery=e.target.value.trim();filter();};
    $('#ideaType').onchange=e=>{ideaType=e.target.value;filter();};
    const capture=()=>{const content=$('#ideaContent').value.trim(),title=$('#ideaTitle').value.trim();if(!content&&!title){toast('先写下灵感内容或标题');$('#ideaContent').focus();return;}state.ideas.push({id:uid(),title:title||content.slice(0,32),content,type:$('#ideaCaptureType').value,tags:$('#ideaTags').value.split(/[，,、]/).map(x=>x.trim()).filter(Boolean),status:'待整理',createdAt:Date.now(),updatedAt:Date.now()});saveState('灵感已保存');render();$('#ideaContent').focus();toast('灵感已记录');};
    $('#ideaSave').onclick=capture;
    $('#ideaContent').onkeydown=e=>{if(e.key==='Enter'&&(e.ctrlKey||e.metaKey)){e.preventDefault();capture();}};
    $$('[data-idea-edit]').forEach(button=>button.onclick=()=>{const idea=state.ideas.find(item=>item.id===button.dataset.ideaEdit);if(!idea)return;openForm('编辑灵感',[{key:'title',label:'标题',value:idea.title},{key:'content',label:'内容',value:idea.content},{key:'type',label:'类型',type:'select',value:idea.type,options:IDEA_TYPES.map(value=>({value,label:value}))},{key:'tags',label:'标签（逗号分隔）',value:(Array.isArray(idea.tags)?idea.tags:[]).join(', ')},{key:'status',label:'整理状态',type:'select',value:idea.status||'待整理',options:[{value:'待整理',label:'待整理'},{value:'已采用',label:'已采用'},{value:'暂存',label:'暂存'}]}],values=>{if(!values.title&&!values.content){toast('标题和内容不能同时为空');return;}Object.assign(idea,{title:values.title||values.content.slice(0,32),content:values.content,type:values.type,tags:values.tags.split(/[，,、]/).map(x=>x.trim()).filter(Boolean),status:values.status,updatedAt:Date.now()});saveState();render();toast('灵感已更新');});});
    $$('[data-idea-delete]').forEach(button=>button.onclick=()=>{const idea=state.ideas.find(item=>item.id===button.dataset.ideaDelete);if(!idea)return;openConfirm('删除灵感','确定删除「'+(idea.title||'未命名灵感')+'」？此操作不可恢复。',()=>{state.ideas=state.ideas.filter(item=>item.id!==idea.id);saveState();render();toast('灵感已删除');});});
    filter();
  }
  function bindDashboard(){
    $$('[data-board-person],[data-board-person-point]').forEach(button=>button.onclick=()=>{dashboardCharacterId=button.dataset.boardPerson||button.dataset.boardPersonPoint;render();});
    $$('[data-board-open-person]').forEach(button=>button.onclick=()=>{selectedChar=button.dataset.boardOpenPerson;settingTab='characters';personPanel='progression';progressionEventId=getCharacterEvents(selectedChar).at(-1)?.id||'';setModule('setting');});
    $$('[data-board-chapter]').forEach(button=>button.onclick=()=>{selectedChapter=button.dataset.boardChapter;outlineTier='chapter';outlinePanel='overview';setModule('outline');});
    $$('[data-board-event]').forEach(button=>button.onclick=()=>{selectedChapter=button.dataset.chapter;outlineTier='chapter';outlinePanel='changes';outlineIndexCollapsed=true;setModule('outline');const row=$$('.cw-ledger-entry').find(item=>item.dataset.ledgerEvent===button.dataset.boardEvent);if(row){$('details',row)?.setAttribute('open','');row.scrollIntoView({block:'center'});}});
  }
  function bindSetting(){
    const revealPersonEvent=()=>$('.cw-process-row.active')?.scrollIntoView({block:'nearest',inline:'nearest'});
    const resetPersonToLatest=()=>{progressionChapterId=project().chapters.at(-1)?.id||'';progressionSceneId='';progressionBeatId='';progressionEventId='';progressionSide='after';};
    $('[data-toggle-person-compare]')?.addEventListener('click',()=>{personCompareOpen=!personCompareOpen;if(personCompareOpen)personCompareB='';render();});
    $$('[data-person-compare]').forEach(el=>el.onchange=()=>{if(el.dataset.personCompare==='a')personCompareA=el.value;else personCompareB=el.value;render();});
    $('[data-person-latest]')?.addEventListener('click',()=>{const last=getCharacterEvents(selectedChar).at(-1);progressionEventId=last?.id||'';progressionSide='after';render();revealPersonEvent();});
    $$('[data-person-panel]').forEach(button=>button.onclick=()=>{settingTab='characters';personPanel=button.dataset.personPanel;personCreating=false;if(personPanel==='progression'&&!progressionEventId)progressionEventId=getCharacterEvents(selectedChar).at(-1)?.id||'';render();if(personPanel==='progression')revealPersonEvent();});
    $$('[data-source-event]').forEach(b=>b.onclick=()=>{const event=getCharacterEvents(selectedChar).find(item=>item.id===b.dataset.sourceEvent);if(!event)return;personPanel='progression';characterView='person';progressionChapterId=event.chapterId;progressionSceneId=event.sceneId||'';progressionBeatId=event.beatId||'';progressionEventId=event.id;progressionSide='after';render();revealPersonEvent();});
    $$('[data-view-event-ledger]').forEach(button=>button.onclick=()=>{
      const eventId=button.dataset.viewEventLedger;
      const event=project().chapters.flatMap(ch=>chapterConfirmedEvents(ch)).find(entry=>entry.id===eventId);
      if(!event)return;
      selectedChapter=event.chapterId;outlineTier='chapter';outlinePanel='changes';outlineIndexCollapsed=true;setModule('outline');
      const source=$$('.cw-ledger-entry').find(row=>row.dataset.ledgerEvent===eventId);
      if(source){const details=$('details',source);if(details)details.open=true;source.scrollIntoView({block:'center'});}
    });
    $$('[data-progression-event]').forEach(b=>b.onclick=()=>{const event=getCharacterEvents(selectedChar).find(e=>e.id===b.dataset.progressionEvent);if(!event)return;progressionChapterId=event.chapterId;progressionSceneId=event.sceneId||'';progressionBeatId=event.beatId||'';progressionEventId=event.id;progressionSide='after';render();revealPersonEvent();});
    $$('[data-open-outline-chapter]').forEach(b=>b.onclick=()=>{selectedChapter=b.dataset.openOutlineChapter;outlineTier="chapter";setModule("outline");});
    $$('[data-open-relation]').forEach(b=>b.onclick=()=>{selectedRelationId=b.dataset.openRelation;selectedGraphNodeKey="";networkPointId="latest";settingTab="relationships";render();});
    $("#characterSearch")?.addEventListener("input",e=>{const q=e.target.value.trim().toLowerCase();let matches=0;$$("[data-char]").forEach(row=>{const c=charById(row.dataset.char);row.hidden=!!q&&![c?.name,c?.role,c?.identity,(c?.tags||[]).join(" ")].join(" ").toLowerCase().includes(q);if(!row.hidden)matches++;});const empty=$('.cw-person-no-results');if(empty)empty.hidden=!!matches;});
    $$("[data-setting-tab]").forEach(el=>el.onclick=()=>{settingTab=el.dataset.settingTab;relationsOpen=false;personCreating=false;if(settingTab==="world"){worldView="baseline";if(!selectedLore)selectedLore=project().lore[0]?.id||"";}render();});
    $$("[data-select-lore]").forEach(el=>el.onclick=()=>{selectedLore=el.dataset.selectLore;worldEventId="";worldSide="after";saveState();render();});
    $$('[data-open-network-node]').forEach(button=>button.onclick=()=>{selectedGraphNodeKey=button.dataset.openNetworkNode;networkPointId="latest";networkSide="after";settingTab="relationships";render();});
    $$('[data-world-view]').forEach(button=>button.onclick=()=>{worldView=button.dataset.worldView;worldSide="after";render();});
    $$('[data-world-event],[data-world-source-event]').forEach(button=>button.onclick=()=>{worldEventId=button.dataset.worldEvent||button.dataset.worldSourceEvent;worldSide="after";render();$('.world-timeline-event.active')?.scrollIntoView({block:'nearest'});});
    $$('[data-world-side]').forEach(button=>button.onclick=()=>{worldSide=button.dataset.worldSide;render();});
    $('[data-world-record]')?.addEventListener('click',()=>{const event=getLoreEvents(selectedLore).find(item=>item.id===worldEventId);if(event)selectedChapter=event.chapterId;outlineTier="chapter";outlinePanel="changes";outlineIndexCollapsed=true;setModule("outline");});
    $$('[data-world-open-outline]').forEach(button=>button.onclick=()=>{selectedChapter=button.dataset.worldOpenOutline;outlineTier="chapter";outlinePanel="changes";outlineIndexCollapsed=true;setModule("outline");});
    $$("[data-world-filter]").forEach(el=>el.onclick=()=>{worldFilter=el.dataset.worldFilter;render();});
    $("#worldSearch")?.addEventListener("input",e=>{const q=e.target.value.trim().toLowerCase();$$(".world-entry").forEach(row=>row.style.display=!q||row.textContent.toLowerCase().includes(q)?"":"none");});
    const worldList=$('.world-entry-list'),activeWorldEntry=$('.world-entry.active');
    if(worldList&&activeWorldEntry&&worldList.scrollWidth>worldList.clientWidth){const listRect=worldList.getBoundingClientRect(),entryRect=activeWorldEntry.getBoundingClientRect();worldList.scrollLeft+=entryRect.left-listRect.left-(worldList.clientWidth-activeWorldEntry.clientWidth)/2;}
    $$("[data-lore-name]").forEach(el=>el.addEventListener("input",()=>{const l=project().lore.find(x=>x.id===el.dataset.loreName);if(l){l.name=el.value;saveState();if(l.id===selectedLore)syncAIDock();}}));
    $$("[data-lore-cat]").forEach(el=>el.addEventListener("input",()=>{const l=project().lore.find(x=>x.id===el.dataset.loreCat);if(l){l.cat=el.value;saveState();}}));
    $$("[data-char]").forEach(el=>el.onclick=()=>{selectedChar=el.dataset.char;resetPersonToLatest();personCreating=false;settingTab='characters';characterView='person';personCompareOpen=false;relationsOpen=false;render();if(personPanel==='progression')revealPersonEvent();});
    $$('[data-action="toggle-relations"]').forEach(b=>b.onclick=()=>{relationsOpen=!relationsOpen;render();});
    $$('[data-progression-side]').forEach(b=>b.onclick=()=>{progressionSide=b.dataset.progressionSide;render();revealPersonEvent();});
    $$('[data-select-relation]').forEach(b=>{b.onclick=()=>{selectedRelationId=b.dataset.selectRelation;selectedGraphNodeKey="";render();};b.onkeydown=e=>{if(e.key==="Enter"||e.key===" "){e.preventDefault();b.click();}};});
    $$('[data-graph-node]').forEach(b=>{b.onclick=()=>{selectedGraphNodeKey=b.dataset.graphNode;render();};b.onkeydown=e=>{if(e.key==="Enter"||e.key===" "){e.preventDefault();b.click();}};});
    const graphScroll=$('.rg-canvas-scroll');
    if(graphScroll&&graphScroll.scrollWidth>graphScroll.clientWidth){
      const selectedNode=$$('[data-graph-node]').find(node=>node.dataset.graphNode===selectedGraphNodeKey);
      if(selectedNode){const nodeBox=selectedNode.getBoundingClientRect(),scrollBox=graphScroll.getBoundingClientRect();graphScroll.scrollLeft+=nodeBox.left+nodeBox.width/2-scrollBox.left-graphScroll.clientWidth/2;}
      else graphScroll.scrollLeft=(graphScroll.scrollWidth-graphScroll.clientWidth)/2;
    }
    $$('[data-network-point]').forEach(b=>b.onclick=()=>{networkPointId=b.dataset.networkPoint;networkSide="after";render();$('.rg-time-point.active')?.scrollIntoView({block:'nearest',inline:'nearest'});});
    $$('[data-network-side]').forEach(b=>b.onclick=()=>{networkSide=b.dataset.networkSide;render();});
    $('[data-network-record]')?.addEventListener('click',()=>{const event=relationshipEvents().find(item=>item.id===networkPointId);selectedChapter=event?.chapterId||project().chapters.at(-1)?.id||"";outlineTier='chapter';outlinePanel='changes';outlineIndexCollapsed=true;setModule('outline');});
    $$('[data-network-source]').forEach(button=>button.onclick=()=>{const event=relationshipEvents().find(item=>item.id===button.dataset.networkSource);if(!event)return;selectedChapter=event.chapterId;outlineTier='chapter';outlinePanel='changes';outlineIndexCollapsed=true;setModule('outline');const row=$$('.cw-ledger-entry').find(item=>item.dataset.ledgerEvent===event.id);if(row){const details=$('details',row);if(details)details.open=true;row.scrollIntoView({block:'center'});}});
    $$('[data-network-open-entity]').forEach(button=>button.onclick=()=>{const [type,...parts]=button.dataset.networkOpenEntity.split(':'),id=parts.join(':');if(type==='lore'){selectedLore=id;worldView='baseline';settingTab='world';}else{selectedChar=id;personPanel='baseline';settingTab='characters';}render();});
    $$('[data-jump-outline]').forEach(b=>b.onclick=()=>{selectedChapter=b.dataset.jumpOutline||selectedChapter;outlineTier='chapter';outlinePanel='changes';outlineIndexCollapsed=true;setModule('outline');});
    $$('[data-create-network-relation]').forEach(b=>b.onclick=()=>{
      const fromKey=$('[data-network-from]')?.value,toKey=$('[data-network-to]')?.value,label=$('[data-network-label]')?.value.trim()||"关联",note=$('[data-network-note]')?.value.trim()||"";
      if(!fromKey||!toKey||fromKey===toKey){toast("请选择两个不同的人物或设定");return;}
      const [fromType,...fromParts]=fromKey.split(':'),[toType,...toParts]=toKey.split(':'),from=fromParts.join(':'),to=toParts.join(':');
      if(!relationEntity(fromType,from)||!relationEntity(toType,to)){toast("关系端点已不存在，请重新选择");return;}
      const duplicate=project().relations.some(r=>{const a=relationEndpointKey(r,'from'),b=relationEndpointKey(r,'to');return ((a===fromKey&&b===toKey)||(a===toKey&&b===fromKey))&&r.label.trim().toLowerCase()===label.toLowerCase();});
      if(duplicate){toast("这两个对象已有同类型关系；不同关系可以并存");return;}
      const relation={id:uid(),from,fromType,to,toType,direction:$('[data-network-direction]')?.value||'both',label,note,initialActive:!!$('[data-network-initial-active]')?.checked,nodes:[]};
      project().relations.push(relation);selectedRelationId=relation.id;selectedGraphNodeKey="";saveState();render();toast("关系类型已建立；后续变化须由剧情事件确认");
    });
    $$('[data-remove-network-relation]').forEach(b=>b.onclick=()=>removeRelationType(b.dataset.removeNetworkRelation));
    $$("[data-close-relations]").forEach(b=>b.onclick=()=>{relationsOpen=false;render();});
    $$("[data-char-jump]").forEach(b=>b.onclick=()=>{selectedChar=b.dataset.charJump;relationsOpen=false;render();});
    $$("[data-rel-field]").forEach(el=>{el.addEventListener(el.tagName==='SELECT'?'change':'input',()=>{const rel=relationById(el.dataset.relId)||project().relations.find(r=>(r.from===el.dataset.relFrom&&r.to===el.dataset.relTo)||(r.from===el.dataset.relTo&&r.to===el.dataset.relFrom));if(rel){rel[el.dataset.relField]=el.value;saveState();if(el.tagName==='SELECT')render();}});if(el.tagName!=='SELECT')el.addEventListener('change',()=>render());});
    $$("[data-create-relation]").forEach(b=>b.onclick=()=>{const target=$("[data-new-rel-target]")?.value,label=$("[data-new-rel-label]")?.value.trim()||"关联";if(!target||!selectedChar){toast("先选择一个关联人物卡");return;}const exists=project().relations.some(r=>((r.from===selectedChar&&r.to===target)||(r.from===target&&r.to===selectedChar))&&r.label.trim().toLowerCase()===label.toLowerCase());if(exists){toast("这两个人物已有同类型关系；不同类型可以并存");return;}project().relations.push({id:uid(),from:selectedChar,to:target,label,note:$("[data-new-rel-note]")?.value.trim()||"",initialActive:true});saveState();render();toast("关系已加入网络");});
    $$("[data-char-field]").forEach(el=>el.addEventListener(el.type==='checkbox'?'change':'input',()=>{
      const c=charById(selectedChar);if(!c)return;
      const key=el.dataset.charField;c[key]=el.type==='checkbox'?el.checked:key==="name"?(el.value||"未命名人物"):el.value;
      if(key==="name"||key==="role"){
        const row=$$("[data-char]").find(item=>item.dataset.char===c.id);
        if(row){$("strong",row).textContent=c.name;$("small",row).textContent=c.role||"人物";}
        const panelName=$(".cw-character-panel-title h2");if(panelName)panelName.textContent=c.name;
        const panelAvatar=$(".cw-character-panel-title .avatar");if(panelAvatar)panelAvatar.textContent=c.name.slice(0,1);
        syncAIDock();
      }
      saveState();
    }));
    $('[data-char-tags]')?.addEventListener('input',event=>{const c=charById(selectedChar);if(!c)return;c.tags=event.target.value.split(/[、,，]/).map(value=>value.trim()).filter(Boolean);saveState();});
    $$("[data-lore]").forEach(el=>el.addEventListener("input",()=>{const l=project().lore.find(x=>x.id===el.dataset.lore);if(l)l.desc=el.value;saveState();}));
    $$("[data-lore-field]").forEach(el=>el.addEventListener("input",()=>{const l=project().lore.find(x=>x.id===selectedLore);if(l){l[el.dataset.loreField]=el.value;saveState();}}));
    $$("[data-remove-relation]").forEach(b=>b.onclick=()=>removeRelationType(b.dataset.removeRelation));
    $$('[data-action="add-character"]').forEach(b=>b.onclick=()=>{settingTab='characters';personCreating=true;personPanel='baseline';render();$('[data-create-char-field="name"]')?.focus();});
    $('[data-cancel-create-character]')?.addEventListener('click',()=>{personCreating=false;render();});
    $('[data-save-character]')?.addEventListener('click',()=>{
      const values=Object.fromEntries($$('[data-create-char-field]').map(el=>[el.dataset.createCharField,el.type==='checkbox'?el.checked:el.value.trim()]));
      if(!values.name){toast('请先填写人物姓名');$('[data-create-char-field="name"]')?.focus();return;}
      const c={id:uid(),name:values.name,role:values.role||'人物',identity:values.identity||'',tags:(values.tags||'').split(/[、,，]/).map(value=>value.trim()).filter(Boolean),appearance:values.appearance||'',physique:values.physique||'',personality:values.personality||'',background:values.background||'',ability:values.ability||'',habits:values.habits||'',speech:values.speech||'',initialDisplayName:values.initialDisplayName||'',initialStage:values.initialStage||'',initialState:values.initialState||'',initialReaderKnowledge:values.initialReaderKnowledge||'',initialDisguise:!!values.initialDisguise,color:avatarColors[project().chars.length%avatarColors.length],capabilityCatalog:[]};
      const lines=key=>($('[data-create-resource="'+key+'"]')?.value||'').split(/\r?\n/).map(value=>value.trim()).filter(Boolean);
      project().chars.push(c);project().items=project().items||[];
      [['heldItems',true],['pendingItems',false]].forEach(([key,held])=>lines(key).forEach(name=>project().items.push({id:uid(),name,note:'',initialOwnerId:c.id,initialHeld:held})));
      [['unlockedAbilities',true],['lockedAbilities',false]].forEach(([key,unlocked])=>lines(key).forEach(name=>c.capabilityCatalog.push({id:uid(),name,note:'',initialUnlocked:unlocked})));
      selectedChar=c.id;personCreating=false;personPanel='baseline';saveState();render();toast('完整人物卡已创建');
    });
    $$('[data-action="add-lore"]').forEach(b=>b.onclick=()=>openForm("新增世界设定",[{key:"name",label:"名称",placeholder:"设定、地点、规则或组织名称"},{key:"cat",label:"类别",placeholder:"地点 / 规则 / 组织 / 技术"},{key:"desc",label:"起点概述",placeholder:"描述故事开始时的设定"}],vals=>{const lore={id:uid(),name:vals.name||"新设定",cat:vals.cat||"世界观",icon:"◇",desc:vals.desc||"",initialState:"",rule:"",limits:"",examples:"",connections:""};project().lore.push(lore);selectedLore=lore.id;settingTab="world";worldView="baseline";worldFilter="all";saveState();render();toast("世界设定已添加");}));
    $$("[data-remove-lore]").forEach(b=>b.onclick=()=>{const id=b.dataset.removeLore,reason=loreReferenceReason(id);if(reason){toast(reason);return;}openConfirm("删除世界设定","确定移除这条初始设定？没有已确认变化时才可删除。",()=>{project().lore=project().lore.filter(l=>l.id!==id);project().relations=project().relations.filter(rel=>!((relationEndpointType(rel,'from')==='lore'&&rel.from===id)||(relationEndpointType(rel,'to')==='lore'&&rel.to===id)));selectedLore=project().lore[0]?.id||"";saveState();render();toast("设定已移除");});});
    $$('[data-action="delete-character"]').forEach(b=>b.onclick=()=>{const c=charById(selectedChar);if(!c)return;const reason=characterReferenceReason(c.id);if(reason){toast(reason);return;}openConfirm("移除人物档案","确定移除「"+c.name+"」？无历史引用的关联关系也会一并移除。",()=>{project().chars=project().chars.filter(x=>x.id!==c.id);project().relations=project().relations.filter(r=>!((relationEndpointType(r,'from')==='character'&&r.from===c.id)||(relationEndpointType(r,'to')==='character'&&r.to===c.id)));project().chapters.forEach(ch=>{ch.cast=(ch.cast||[]).filter(id=>id!==c.id);(ch.scenes||[]).forEach(scene=>scene.castIds=(scene.castIds||[]).filter(id=>id!==c.id));});selectedChar=project().chars[0]?.id||"";personPanel='baseline';resetPersonToLatest();saveState();render();});});
    $$('[data-action="edit-tags"]').forEach(b=>b.onclick=()=>{const c=charById(selectedChar);openForm("编辑人物标签",[{key:"tags",label:"用逗号分隔标签",placeholder:"冷静、失忆、义肢",value:(c.tags||[]).join("、")}],vals=>{c.tags=(vals.tags||"").split(/[、,，]/).map(x=>x.trim()).filter(Boolean);saveState();render();});});
    $('[data-add-item]')?.addEventListener("click",()=>{const c=charById(selectedChar),name=$('[data-new-item-name]')?.value.trim();if(!c||!name)return;project().items.push({id:uid(),name,note:$('[data-new-item-note]')?.value.trim()||"",initialOwnerId:c.id,initialHeld:!!$('[data-new-item-held]')?.checked});saveState();render();});
    $$('[data-remove-item]').forEach(b=>b.onclick=()=>{const id=b.dataset.removeItem;if(project().chapters.some(ch=>(ch.events||[]).some(event=>eventEffects(event).some(effect=>effect.itemId===id)))){toast("此道具已有事件历史，不能从起点目录直接移除");return;}if(project().chapters.some(ch=>pendingEffects(ch).some(effect=>effect.itemId===id)||(ch.compositeDraft?.effects||[]).some(effect=>effect.itemId===id)||(ch.storyEventDraft?.type==="item"&&ch.storyEventDraft.itemId===id))){toast("此道具已被候选或草稿引用，请先处理引用");return;}project().items=project().items.filter(item=>item.id!==id);saveState();render();});
    $('[data-add-capability]')?.addEventListener("click",()=>{const c=charById(selectedChar),name=$('[data-new-capability-name]')?.value.trim();if(!c||!name)return;c.capabilityCatalog=c.capabilityCatalog||[];c.capabilityCatalog.push({id:uid(),name,note:$('[data-new-capability-note]')?.value.trim()||"",initialUnlocked:!!$('[data-new-capability-unlocked]')?.checked});saveState();render();});
    $$('[data-remove-capability]').forEach(b=>b.onclick=()=>{const c=charById(selectedChar),id=b.dataset.removeCapability;if(!c)return;if(project().chapters.some(ch=>(ch.events||[]).some(event=>eventEffects(event).some(effect=>effect.capabilityId===id)))){toast("此能力已有事件历史，不能从起点目录直接移除");return;}if(project().chapters.some(ch=>pendingEffects(ch).some(effect=>effect.capabilityId===id)||(ch.compositeDraft?.effects||[]).some(effect=>effect.capabilityId===id)||(ch.storyEventDraft?.type==="capability"&&ch.storyEventDraft.capabilityId===id))){toast("此能力已被候选或草稿引用，请先处理引用");return;}c.capabilityCatalog=(c.capabilityCatalog||[]).filter(x=>x.id!==id);saveState();render();});
  }
  function bindCompositeEditor(ch){
    if(!ch)return;
    $$('[data-composite-field]').forEach(el=>el.addEventListener(el.tagName==="SELECT"?"change":"input",()=>{
      ch.compositeDraft[el.dataset.compositeField]=el.value;
      if(el.dataset.compositeField==="sceneId"){ch.compositeDraft.beatId="";saveState();render();return;}
      saveState();
    }));
    $$('[data-composite-effect-field]').forEach(el=>el.addEventListener(el.tagName==="TEXTAREA"||el.tagName==="INPUT"?"input":"change",()=>{
      const index=Number(el.dataset.effectIndex),field=el.dataset.compositeEffectField,effect=ch.compositeDraft.effects[index];if(!effect)return;
      if(field==="type")ch.compositeDraft.effects[index]=newCompositeEffect(el.value);
      else{effect[field]=el.value;if(field==="field")effect.value=el.value==="disguise"?"true":"";if(field==="charId"&&effect.type==="capability")effect.capabilityId=charById(el.value)?.capabilityCatalog?.[0]?.id||"";}
      saveState();if(["type","field","charId","operation"].includes(field))render();
    }));
    $('[data-add-composite-effect]')?.addEventListener("click",()=>{ch.compositeDraft.effects.push(newCompositeEffect($('[data-new-composite-type]').value));saveState();render();});
    $$('[data-remove-composite-effect]').forEach(button=>button.onclick=()=>{ch.compositeDraft.effects.splice(Number(button.dataset.removeCompositeEffect),1);saveState();render();});
    $('[data-save-composite-proposal]')?.addEventListener("click",()=>{
      const check=validateCompositeDraft(ch,ch.compositeDraft);if(check.error){toast(check.error);return;}
      const draft=JSON.parse(JSON.stringify(ch.compositeDraft));
      if(draft.proposalId){const item=ch.changeProposals.find(entry=>entry.id===draft.proposalId);if(item)item.draft=draft;else ch.changeProposals.push({id:draft.proposalId,kind:"composite",draft});}
      else ch.changeProposals.push({id:uid(),kind:"composite",draft});
      ch.compositeDraft={title:"",sceneId:draft.sceneId,beatId:draft.beatId,note:"",effects:[]};saveState();render();toast("剧情事件已存为候选；故事状态未改变");
    });
    $('[data-review-composite]')?.addEventListener("click",()=>{const draft=JSON.parse(JSON.stringify(ch.compositeDraft));openCompositeReview(ch,draft,()=>{if(commitCompositeDraft(ch,draft)){saveState();render();toast("整件剧情事件已确认并计算状态");}});});
    $$('[data-move-confirmed]').forEach(button=>button.onclick=()=>{
      const event=ch.events.find(entry=>entry.id===button.dataset.moveConfirmed);if(!event)return;
      const peers=chapterConfirmedEvents(ch).filter(entry=>(entry.sceneId||"")===(event.sceneId||"")&&(entry.beatId||"")===(event.beatId||"")),index=peers.findIndex(entry=>entry.id===event.id),target=index+(button.dataset.direction==="up"?-1:1);
      if(target<0||target>=peers.length){toast("已是此位置的首个或末个事件");return;}
      [peers[index],peers[target]]=[peers[target],peers[index]];
      peers.forEach((entry,i)=>{const original=ch.events.find(item=>item.id===entry.id);if(original)original.order=i+1;});
      saveState();render();toast("事件顺序已调整；后续状态已重算");
    });
    $$('[data-remove-confirmed]').forEach(button=>button.onclick=()=>{const event=ch.events.find(entry=>entry.id===button.dataset.removeConfirmed);if(!event)return;openConfirm("撤销确认事件","移除「"+eventTitle(event)+"」后，该位置及之后的人物、关系和世界设定等状态会重新计算。",()=>{ch.events=ch.events.filter(entry=>entry.id!==event.id);saveState();render();toast("确认已撤销，后续状态已重算");});});
  }
  function bindOutline(){
    $$("[data-tier]").forEach(b=>b.onclick=()=>{outlineTier=b.dataset.tier;render();});
    $$('[data-outline-panel]').forEach(b=>b.onclick=()=>{outlinePanel=b.dataset.outlinePanel;outlineIndexCollapsed=outlinePanel!=="overview";render();});
    $('[data-toggle-outline-index]')?.addEventListener('click',()=>{outlineIndexCollapsed=!outlineIndexCollapsed;render();});
    $('[data-outline-quick-chapter]')?.addEventListener('change',event=>{selectedChapter=event.target.value;render();});
    $$('[data-outline-step]').forEach(button=>button.onclick=()=>{const index=project().chapters.findIndex(item=>item.id===selectedChapter),next=project().chapters[index+Number(button.dataset.outlineStep)];if(next){selectedChapter=next.id;render();}});
    $$('[data-select-outline-scene]').forEach(b=>b.onclick=()=>{selectedSceneByChapter.set(selectedChapter,b.dataset.selectOutlineScene);render();});
    const recordAt=(sceneId,beatId='')=>{const ch=chapter(selectedChapter);if(!ch)return;ch.compositeDraft.sceneId=sceneId;ch.compositeDraft.beatId=beatId;outlinePanel='changes';outlineIndexCollapsed=true;saveState();render();};
    $$('[data-record-scene]').forEach(b=>b.onclick=()=>recordAt(b.dataset.recordScene));
    $$('[data-record-scene-beat]').forEach(b=>b.onclick=()=>recordAt(b.dataset.sceneId,b.dataset.recordSceneBeat));
    $$('[data-open-scene-event]').forEach(b=>b.onclick=()=>{const events=chapterConfirmedEvents(chapter(selectedChapter)),index=events.findIndex(event=>event.id===b.dataset.openSceneEvent);outlinePanel='changes';render();$$('.cw-ledger-entry')[index]?.scrollIntoView?.({block:'nearest'});});
    $$("[data-select-volume]").forEach(b=>b.onclick=()=>{selectedVolume=b.dataset.selectVolume;render();});
    $("#outlineSearch")?.addEventListener("input",e=>{outlineSearch=e.target.value;renderOutlineList();});
    $("#locateOutline")?.addEventListener("click",()=>{const c=chapter(selectedChapter);outlineSearch="";outlineVolumeFilter="all";if(c)outlineCollapsed.delete(projectId+"|"+c.volumeId);render();$(".outline-row.selected")?.scrollIntoView?.({block:"nearest"});});
    $("#undoOutlineMove")?.addEventListener("click",undoOutlineMove);
    bindOutlineRows();
    bindCompositeEditor(chapter(selectedChapter));
    const legacyList=$('.event-list');if(legacyList){const ch=chapter(selectedChapter);legacyList.innerHTML=chapterConfirmedEvents(ch).map(event=>'<div class="outline-node-summary"><strong>'+esc(eventTitle(event))+'</strong><span>'+esc(eventLocation(event))+' · '+esc(eventEffects(event).map(effectSummary).join("、"))+'</span></div>').join("")||'<div class="card-note">暂无已确认事件。</div>';}
    $("#outlineVolumeFilter")?.addEventListener("change",e=>{outlineVolumeFilter=e.target.value;render();});
    $$("[data-master]").forEach(el=>el.addEventListener("input",()=>{project().master=el.value;saveState();}));
    $$("[data-volume-title]").forEach(el=>el.addEventListener("input",()=>{const v=volume(el.dataset.volumeTitle);if(v){v.title=el.value;saveState();}}));
    $$("[data-volume-summary]").forEach(el=>el.addEventListener("input",()=>{const v=volume(el.dataset.volumeSummary);if(v){v.summary=el.value;saveState();}}));
    $$("[data-outline-field]").forEach(el=>el.addEventListener("input",()=>{const c=chapter(selectedChapter);if(c){const k=el.dataset.outlineField;c[k]=k==="beats"?el.value.split("\n").map(x=>x.trim()).filter(Boolean):el.value;saveState();}}));
    $$('[data-scene-field]').forEach(el=>el.addEventListener('input',()=>{const scene=chapter(selectedChapter)?.scenes.find(item=>item.id===el.dataset.sceneId);if(!scene)return;scene[el.dataset.sceneField]=el.value;const row=$$('[data-select-outline-scene]').find(item=>item.dataset.selectOutlineScene===scene.id);if(row)$('strong',row).textContent=scene.title||'未命名场景';saveState();}));
    $$('[data-scene-beat-text]').forEach(el=>el.addEventListener("input",()=>{const scene=chapter(selectedChapter)?.scenes.find(item=>item.id===el.dataset.sceneId),beat=scene?.beats?.find(item=>item.id===el.dataset.sceneBeatText);if(beat){beat.text=el.value;saveState();}}));
    $$('[data-add-scene-beat]').forEach(button=>button.onclick=()=>{const scene=chapter(selectedChapter)?.scenes.find(item=>item.id===button.dataset.addSceneBeat);if(!scene)return;scene.beats.push({id:uid(),text:"新节拍"});saveState();render();});
    $$('[data-move-scene-beat]').forEach(button=>button.onclick=()=>{
      const ch=chapter(selectedChapter),scene=ch?.scenes.find(item=>item.id===button.dataset.sceneId),index=scene?.beats.findIndex(item=>item.id===button.dataset.moveSceneBeat),target=index+(button.dataset.direction==="up"?-1:1);if(!scene||index<0||target<0||target>=scene.beats.length)return;
      const move=()=>{[scene.beats[index],scene.beats[target]]=[scene.beats[target],scene.beats[index]];saveState();render();toast("节拍已移动；事件位置与后续状态已重算");};
      if((ch.events||[]).some(event=>event.sceneId===scene.id&&event.beatId))openConfirm("移动场景节拍","该场景已有按节拍锚定的已确认事件。移动后，它们会随节拍一起移动并重算状态。",move);else move();
    });
    $$('[data-remove-scene-beat]').forEach(button=>button.onclick=()=>{
      const ch=chapter(selectedChapter),scene=ch?.scenes.find(item=>item.id===button.dataset.sceneId),id=button.dataset.removeSceneBeat;if(!scene)return;
      const events=(ch.events||[]).filter(event=>event.sceneId===scene.id&&event.beatId===id),proposals=(ch.changeProposals||[]).filter(item=>item.draft?.sceneId===scene.id&&item.draft?.beatId===id);
      const remove=()=>{let order=nextStoryOrder(ch.id,scene.id,"");events.forEach(event=>{event.beatId="";event.order=order++;});proposals.forEach(item=>item.draft.beatId="");if(ch.compositeDraft?.beatId===id)ch.compositeDraft.beatId="";if(writingSceneByChapter.get(ch.id)==="beat:"+id)writingSceneByChapter.delete(ch.id);scene.beats=scene.beats.filter(beat=>beat.id!==id);saveState();render();};
      if(events.length||proposals.length)openConfirm("移除节拍","此节拍挂有 "+events.length+" 条已确认事件和 "+proposals.length+" 条候选；确认后锚点会移到场景末。",remove);else remove();
    });
    $$('[data-scene-person]').forEach(el=>el.onchange=()=>{const ch=chapter(selectedChapter),s=ch?.scenes.find(x=>x.id===el.dataset.sceneId);if(!s)return;s.castIds=s.castIds||[];s.castIds=el.checked?[...new Set([...s.castIds,el.dataset.scenePerson])]:s.castIds.filter(id=>id!==el.dataset.scenePerson);if(el.checked)ch.cast=[...new Set([...(ch.cast||[]),el.dataset.scenePerson])];const summary=$$('[data-select-outline-scene]').find(button=>button.dataset.selectOutlineScene===s.id)?.querySelector('em');if(summary)summary.textContent=s.castIds.length+' 人登场 · '+(s.beats||[]).length+' 个节拍 · '+chapterConfirmedEvents(ch).filter(event=>event.sceneId===s.id).length+' 件已确认事件';saveState();});
    $$('[data-scene-interaction]').forEach(el=>el.addEventListener(el.tagName==="SELECT"?"change":"input",()=>{const s=chapter(selectedChapter)?.scenes.find(x=>x.id===el.dataset.sceneId),it=s?.interactions.find(x=>x.id===el.dataset.interactionId);if(!it)return;if(el.dataset.sceneInteraction==="relation")it.relationIds=el.value?[el.value]:[];else it.note=el.value;saveState();}));
    $$('[data-scene-interaction-relation]').forEach(el=>el.onchange=()=>{const scene=chapter(selectedChapter)?.scenes.find(item=>item.id===el.dataset.sceneId),interaction=scene?.interactions.find(item=>item.id===el.dataset.interactionId);if(!interaction)return;const id=el.dataset.sceneInteractionRelation;interaction.relationIds=el.checked?[...new Set([...(interaction.relationIds||[]),id])]:(interaction.relationIds||[]).filter(value=>value!==id);const summary=el.closest('details')?.querySelector('summary');if(summary)summary.textContent='引用已有关系 · '+interaction.relationIds.length+' 条';saveState();});
    $('[data-import-legacy-plan]')?.addEventListener('click',event=>{
      const ch=chapter(selectedChapter);if(!ch||!hasLegacyScenePlan(ch))return;
      const target=event.currentTarget.dataset.importLegacyPlan;
      const scene=target==='new'?{id:uid(),title:ch.title||'新场景',summary:'',castIds:[...(ch.cast||[])],interactions:[],beats:[],emotion:'',dialogue:'',focus:''}:ch.scenes.find(item=>item.id===target);
      if(!scene)return;
      if(target==='new')ch.scenes.push(scene);
      moveLegacyScenePlan(ch,scene,true);ch.scenePlanMigrationVersion=1;selectedSceneByChapter.set(ch.id,scene.id);
      saveState();render();toast('旧章节安排已移入所选场景');
    });
    $('[data-action="add-scene"]')?.addEventListener('click',()=>{const ch=chapter(selectedChapter);if(!ch)return;const scene={id:uid(),title:'新场景',castIds:[],interactions:[],beats:[]};ch.scenes.push(scene);selectedSceneByChapter.set(ch.id,scene.id);saveState();render();});
    $$('[data-set-scene-anchor]').forEach(b=>b.onclick=()=>{const ch=chapter(selectedChapter);if(ch){ch.characterChangeDraft.sceneId=b.dataset.setSceneAnchor;saveState();render();}});
    $$('[data-remove-scene]').forEach(b=>b.onclick=()=>{
      const ch=chapter(selectedChapter),id=b.dataset.removeScene;if(!ch)return;
      const related=(ch.events||[]).filter(event=>event.sceneId===id);
      const proposals=(ch.changeProposals||[]).filter(item=>item.draft?.sceneId===id);
      const remove=()=>{
        const orders=new Map(),ordered=chapterConfirmedEvents(ch).filter(event=>event.sceneId===id);
        let next=nextStoryOrder(ch.id,"");ordered.forEach(node=>orders.set(node.id,next++));
        related.forEach(node=>{node.sceneId="";node.beatId="";node.order=orders.get(node.id);});
        proposals.forEach(item=>{item.draft.sceneId="";item.draft.beatId="";});
        [ch.characterChangeDraft,ch.storyEventDraft,ch.relationChangeDraft,ch.compositeDraft].forEach(draft=>{if(draft?.sceneId===id){draft.sceneId="";draft.beatId="";}});
        const writingId=writingSceneByChapter.get(ch.id)||"",removedScene=ch.scenes.find(scene=>scene.id===id);
        ch.scenes=ch.scenes.filter(scene=>scene.id!==id);if(writingId===id||(writingId.startsWith("beat:")&&(removedScene?.beats||[]).some(beat=>"beat:"+beat.id===writingId)))writingSceneByChapter.delete(ch.id);saveState();render();
      };
      if(related.length||proposals.length)openConfirm("移除场景","此场景有 "+new Set(related.map(node=>node.id)).size+" 条已确认事件、"+proposals.length+" 条候选。确认后保留内容，并将锚点移到本章末。",remove);
      else remove();
    });
    $$('[data-add-interaction]').forEach(b=>b.onclick=()=>{const s=chapter(selectedChapter)?.scenes.find(x=>x.id===b.dataset.addInteraction);if(s){s.interactions.push({id:uid(),relationIds:[],note:""});saveState();render();}});
    $$('[data-remove-interaction]').forEach(b=>b.onclick=()=>{const [sid,iid]=b.dataset.removeInteraction.split(":");const s=chapter(selectedChapter)?.scenes.find(x=>x.id===sid);if(s){s.interactions=s.interactions.filter(x=>x.id!==iid);saveState();render();}});
    const storyButton=$('[data-add-story-event]');
    if(storyButton){
      const ch=chapter(selectedChapter),draft=ch.storyEventDraft;
      storyButton.insertAdjacentHTML("beforebegin",'<div class="cw-event-extras"><div class="field" data-event-extra="capability"><label>目标能力</label><select data-event-field="capabilityId"></select><label>能力结果</label><select data-event-field="capabilityOperation"><option value="unlock">解锁</option><option value="lock">失去 / 封锁</option></select></div><div class="field" data-event-extra="item"><label>重要道具</label><select data-event-field="itemId"></select><label>道具变化</label><select data-event-field="itemOperation"><option value="gain">获得</option><option value="transfer">转交</option><option value="lose">遗失</option><option value="destroy">损毁</option></select><label>转交给</label><select data-event-field="toCharId"></select></div><p class="card-note" data-event-extra="death">故去会改变此后的生命状态，不会删除此前的人物档案。</p></div><div class="field cw-beat-field"><label>场景内节拍 / 触发动作（可选）</label><input data-event-field="beat" placeholder="例如：发现铭牌后"></div><button type="button" class="btn small cw-candidate-button" data-save-story-proposal>先存为待确认</button>');
      const type=$('[data-event-field="type"]'),char=$('[data-event-field="charId"]');
      ["charId","sceneId","type","state","note","beat","capabilityOperation","itemOperation"].forEach(key=>{const el=$('[data-event-field="'+key+'"]');if(el&&draft[key]!==undefined)el.value=draft[key];});
      const updateExtras=()=>{
        const kind=type.value,person=charById(char.value),caps=person?.capabilityCatalog||[];
        $('[data-event-field="capabilityId"]').innerHTML='<option value="">选择能力</option>'+caps.map(x=>'<option value="'+esc(x.id)+'">'+esc(x.name)+'</option>').join("");
        $('[data-event-field="itemId"]').innerHTML='<option value="">选择道具</option>'+(project().items||[]).map(item=>'<option value="'+esc(item.id)+'">'+esc(item.name)+' · 起点：'+(item.initialHeld?esc(charById(item.initialOwnerId)?.name||"人物"):"未持有")+'</option>').join("");
        $('[data-event-field="toCharId"]').innerHTML='<option value="">选择接收人物</option>'+project().chars.map(c=>'<option value="'+esc(c.id)+'">'+esc(c.name)+'</option>').join("");
        ["capabilityId","itemId","toCharId"].forEach(key=>{const el=$('[data-event-field="'+key+'"]');el.value=draft[key]||"";draft[key]=el.value;});
        $$('[data-event-extra]').forEach(el=>el.hidden=el.dataset.eventExtra!==kind);
        const stateField=$('[data-event-field="state"]')?.closest('.field');if(stateField)stateField.hidden=kind!=="character";
        const recipient=$('[data-event-field="toCharId"]');recipient.hidden=$('[data-event-field="itemOperation"]').value!=="transfer";
        recipient.previousElementSibling.hidden=recipient.hidden;
        char.closest('.field').querySelector('label').textContent=kind==="item"?"角色（获得时的接收人）":"角色";
      };
      updateExtras();
      $$('[data-event-field]').forEach(el=>el.addEventListener(el.tagName==="SELECT"?"change":"input",()=>{
        draft[el.dataset.eventField]=el.value;
        if(["type","charId","itemOperation"].includes(el.dataset.eventField))updateExtras();
        saveState();
      }));
      const submit=confirmed=>{
        const values={...draft};$$('[data-event-field]').forEach(el=>values[el.dataset.eventField]=el.value);
        const result=validateStoryEvent(ch,values);
        if(result.error){toast(result.error);return;}
        if(confirmed)addTimelineEvent(ch.id,result.event);
        else ch.changeProposals.push({id:uid(),kind:"story",draft:{...values}});
        ch.storyEventDraft={charId:values.charId,sceneId:values.sceneId||"",type:"character",state:"",note:"",beat:"",capabilityId:"",capabilityOperation:"unlock",itemId:"",itemOperation:"gain",toCharId:""};
        saveState();render();toast(confirmed?"故事事件已确认并写入变化记录":"事件已存为候选，尚未改变故事状态");
      };
      storyButton.onclick=()=>submit(true);
      $('[data-save-story-proposal]').onclick=()=>submit(false);
    }
    $$('[data-character-draft]').forEach(el=>el.addEventListener(el.type==="checkbox"?"change":el.tagName==="SELECT"?"change":"input",()=>{const ch=chapter(selectedChapter);if(!ch)return;ch.characterChangeDraft[el.dataset.characterDraft]=el.type==="checkbox"?el.checked:el.value;if(el.dataset.characterDraft==="disguise")ch.characterChangeDraft.disguiseTouched=true;saveState();if(["charId","sceneId"].includes(el.dataset.characterDraft))render();}));
    $$('[data-relation-draft]').forEach(el=>el.addEventListener(el.tagName==="SELECT"?"change":"input",()=>{const ch=chapter(selectedChapter);if(ch)ch.relationChangeDraft[el.dataset.relationDraft]=el.value;saveState();}));
    const recordButton=$('[data-action="record-character-node"]');
    if(recordButton){
      const ch=chapter(selectedChapter),legacy=$('[data-character-draft="characterKnowledge"]')?.closest('.field');
      if(legacy){legacy.querySelector('label').textContent="补充知情备注（可选）";legacy.insertAdjacentHTML("beforebegin",renderKnowledgeDraft(ch));}
      $$('[data-knowledge-person]').forEach(el=>el.onchange=()=>{const changes=ch.characterChangeDraft.knowledgeChanges||{};if(el.value==="inherit")delete changes[el.dataset.knowledgePerson];else changes[el.dataset.knowledgePerson]=el.value;ch.characterChangeDraft.knowledgeChanges=changes;saveState();});
      const disguise=$('[data-character-draft="disguise"]')?.closest('.check-field');
      if(disguise){
        disguise.outerHTML='<div class="field cw-disguise-field"><label>伪装 / 易容状态</label><select data-disguise-action><option value="inherit">沿用此前状态</option><option value="true">开始伪装 / 易容</option><option value="false">结束伪装 / 恢复身份</option></select></div>';
        const select=$('[data-disguise-action]');select.value=ch.characterChangeDraft.disguiseTouched?String(!!ch.characterChangeDraft.disguise):"inherit";
        select.onchange=()=>{ch.characterChangeDraft.disguiseTouched=select.value!=="inherit";ch.characterChangeDraft.disguise=select.value==="true";saveState();};
      }
      const type=$('[data-character-draft="eventType"]');
      type?.querySelector('option[value="capability"]')?.remove();
      type?.querySelector('option[value="item"]')?.remove();
      if(type){type.value=["character","death"].includes(chapter(selectedChapter)?.characterChangeDraft?.eventType)?chapter(selectedChapter).characterChangeDraft.eventType:"character";}
      recordButton.insertAdjacentHTML("beforebegin",'<div class="field cw-beat-field"><label>场景内节拍 / 触发动作（可选）</label><input data-character-beat value="'+esc(ch.characterChangeDraft.beat||"")+'" placeholder="例如：身份被揭穿后"></div><div class="cw-record-actions"><label>描述记录方式 <select data-character-mode><option value="replace">替换旧描述</option><option value="append">追加演变记录</option></select></label><button type="button" class="btn small" data-save-character-proposal>先存为待确认</button></div>');
      $('[data-character-beat]').oninput=e=>{ch.characterChangeDraft.beat=e.target.value;saveState();};
      const mode=$('[data-character-mode]');mode.value=chapter(selectedChapter)?.characterChangeDraft?.mode||"replace";
      mode.onchange=()=>{chapter(selectedChapter).characterChangeDraft.mode=mode.value;saveState();};
      $('[data-save-character-proposal]').onclick=()=>{
        const draft=JSON.parse(JSON.stringify(ch.characterChangeDraft)),check=buildCharacterNode(ch,draft);
        if(check.error){toast(check.error);return;}
        ch.changeProposals.push({id:uid(),kind:"character",draft});
        ch.characterChangeDraft={charId:draft.charId,sceneId:draft.sceneId||"",eventType:"character",mode:"replace",readerKnowledge:"沿用此前认知",knowledgeChanges:{}};
        saveState();render();toast("变化已存为候选，尚未改写人物状态");
      };
      recordButton.onclick=()=>{const ch=chapter(selectedChapter);if(commitCharacterDraft(ch,ch.characterChangeDraft)){saveState();render();toast("人物变化已确认并写入时间线");}};
    }
    $$('[data-confirm-proposal]').forEach(b=>b.onclick=()=>{
      const ch=chapter(selectedChapter),item=ch.changeProposals.find(x=>x.id===b.dataset.confirmProposal);if(!item)return;
      if(item.kind==="composite"){openCompositeReview(ch,item.draft,()=>{if(commitCompositeDraft(ch,item.draft,false)){ch.changeProposals=ch.changeProposals.filter(x=>x.id!==item.id);if(ch.compositeDraft?.proposalId===item.id)ch.compositeDraft={title:"",sceneId:"",beatId:"",note:"",effects:[]};saveState();render();toast("候选已确认并进入时间线");}});return;}
      const kind=item.kind||"character",done=kind==="story"?commitStoryEvent(ch,item.draft):kind==="relation"?commitRelationDraft(ch,item.draft,false):commitCharacterDraft(ch,item.draft,false);
      if(done){ch.changeProposals=ch.changeProposals.filter(x=>x.id!==item.id);saveState();render();toast("候选已确认并进入时间线");}
    });
    $$('[data-edit-proposal]').forEach(b=>b.onclick=()=>{
      const ch=chapter(selectedChapter),item=ch.changeProposals.find(x=>x.id===b.dataset.editProposal);if(!item)return;
      const kind=item.kind||"character",target=kind==="composite"?'[data-review-composite]':kind==="story"?'[data-add-story-event]':kind==="relation"?'[data-action="record-relation-node"]':'[data-action="record-character-node"]';
      if(kind==="composite")ch.compositeDraft={...JSON.parse(JSON.stringify(item.draft)),proposalId:item.id};else if(kind==="story")ch.storyEventDraft={...item.draft};else if(kind==="relation")ch.relationChangeDraft={...item.draft};else ch.characterChangeDraft={...item.draft};
      if(kind!=="composite")ch.changeProposals=ch.changeProposals.filter(x=>x.id!==item.id);
      saveState();render();const editor=$(target)?.closest('details');if(editor){editor.open=true;const legacyGroup=editor.closest('[data-legacy-proposal-editors]');if(legacyGroup)legacyGroup.open=true;}toast("候选已载入编辑表单");
    });
    $$('[data-discard-proposal]').forEach(b=>b.onclick=()=>{const ch=chapter(selectedChapter);ch.changeProposals=ch.changeProposals.filter(x=>x.id!==b.dataset.discardProposal);if(ch.compositeDraft?.proposalId===b.dataset.discardProposal)ch.compositeDraft={title:"",sceneId:"",beatId:"",note:"",effects:[]};saveState();render();toast("候选已丢弃，人物状态未改变");});
    const relationButton=$('[data-action="record-relation-node"]');
    if(relationButton){
      const ch=chapter(selectedChapter);
      relationButton.insertAdjacentHTML("beforebegin",'<div class="field cw-relation-anchor"><label>关系变化发生位置</label><select data-relation-scene><option value="">本章末</option>'+(ch.scenes||[]).map(s=>'<option value="'+esc(s.id)+'">'+esc(s.title||"未命名场景")+'</option>').join("")+'</select></div><div class="field cw-beat-field"><label>场景内节拍 / 触发动作（可选）</label><input data-relation-beat value="'+esc(ch.relationChangeDraft.beat||"")+'" placeholder="例如：争执结束后"></div><button type="button" class="btn small cw-candidate-button" data-save-relation-proposal>先存为待确认</button>');
      $('[data-relation-scene]').value=ch.relationChangeDraft.sceneId||"";
      $('[data-relation-scene]').onchange=e=>{ch.relationChangeDraft.sceneId=e.target.value;saveState();};
      $('[data-relation-beat]').oninput=e=>{ch.relationChangeDraft.beat=e.target.value;saveState();};
      $('[data-save-relation-proposal]').onclick=()=>{const draft={...ch.relationChangeDraft},check=validateRelationDraft(ch,draft);if(check.error){toast(check.error);return;}ch.changeProposals.push({id:uid(),kind:"relation",draft});ch.relationChangeDraft={relationId:draft.relationId,sceneId:draft.sceneId||"",state:"",note:"",beat:""};saveState();render();toast("关系变化已存为候选，尚未改写关系网络");};
      relationButton.onclick=()=>{if(commitRelationDraft(ch,ch.relationChangeDraft)){saveState();render();toast("关系变化已确认并进入时间线");}};
    }
    $$("[data-inspector-volume]").forEach(el=>el.onchange=()=>moveChapter(selectedChapter,el.value));
    $$("[data-open-cast]").forEach(el=>el.onclick=()=>openCastPicker(chapter(el.dataset.openCast)));
    $$('[data-action="add-volume"]').forEach(b=>b.onclick=()=>openForm("新增卷",[{key:"title",label:"卷名",placeholder:"例如：第三卷 · 返航"}],vals=>{const v={id:uid(),title:vals.title||("第"+(project().volumes.length+1)+"卷"),summary:""};project().volumes.push(v);selectedVolume=v.id;saveState();render();}));
    $$('[data-action="remove-volume"]').forEach(b=>b.onclick=()=>{const v=volume(b.dataset.id);if(!v)return;if(project().volumes.length<=1){toast("至少保留一卷");return;}openConfirm("移除卷","将「"+v.title+"」中的章节移至其他卷，不会删除正文。",()=>{const dest=project().volumes.find(x=>x.id!==v.id);project().chapters.filter(c=>c.volumeId===v.id).forEach(c=>c.volumeId=dest.id);project().volumes=project().volumes.filter(x=>x.id!==v.id);selectedVolume=dest.id;renumber();saveState();render();});});
    $$('[data-action="add-chapter"]').forEach(b=>b.onclick=()=>{if(!project().volumes.length){toast("请先创建卷大纲");return;}const v=b.dataset.volume||selectedVolume||project().volumes[0].id;openForm("新建章节大纲",[{key:"title",label:"章节标题",placeholder:"例如：舱门之外"},{key:"summary",label:"章节内容 / 目标",placeholder:"本章发生什么？"}],vals=>{const c={id:uid(),number:project().chapters.length+1,volumeId:v,title:vals.title||"未命名",summary:vals.summary||"",beats:[],cast:[],emotion:"",dialogue:"",focus:"",body:"<p></p>",versions:[]};project().chapters.push(c);snapshot(c,"创建章节","human");selectedChapter=c.id;reviewChapter=c.id;renumber();saveState("章节大纲已创建");render();toast("已创建章节大纲与对应正文");});});
    $$('[data-action="open-chapter"]').forEach(b=>b.onclick=()=>{setModule("chapter");});
  }
  function moveChapter(id,volId){
    const c=chapter(id);if(!c||!volume(volId))return;
    const arr=project().chapters,others=arr.filter(x=>x.volumeId===volId&&x.id!==id);
    if(c.volumeId===volId&&others[others.length-1]===arr[arr.indexOf(c)-1])return;
    rememberOutlineOrder();arr.splice(arr.indexOf(c),1);c.volumeId=volId;
    const last=others[others.length-1],position=last?arr.indexOf(last)+1:arr.length;arr.splice(position,0,c);
    selectedChapter=c.id;selectedVolume=volId;outlineCollapsed.delete(projectId+"|"+volId);renumber();saveState();render();toast("章节已移动，正文与章节号已同步");
  }
  function renumber(){const p=project(),order=new Map((p.volumes||[]).map((v,i)=>[v.id,i]));p.chapters.sort((a,b)=>(order.get(a.volumeId)??999)-(order.get(b.volumeId)??999));p.chapters.forEach((c,i)=>c.number=i+1);}
  function bindChapter(){
    bindChapterStatus();
    $$("[data-select-chapter]").forEach(el=>el.onclick=()=>{selectedChapter=el.dataset.selectChapter;render();});
    const ch=chapter(selectedChapter);if(!ch)return;
    const layout=$(".chapter-layout");
    const writingOptions=[{id:"",label:"本章开场"},...(ch.scenes||[]).flatMap((scene,index)=>[{id:scene.id,label:"场景 "+(index+1)+" · "+(scene.title||"未命名")+"之前"},...(scene.beats||[]).map(beat=>({id:"beat:"+beat.id,label:"场景 "+(index+1)+" · "+(beat.text||"节拍")+"后"}))]),{id:"__end__",label:"本章章末"}];
    $('.editor-sub')?.insertAdjacentHTML('afterend','<label class="writing-position">AI 写作位置 <select id="writingSceneSelect" aria-label="选择当前写作位置">'+writingOptions.map(option=>'<option value="'+esc(option.id)+'" '+(writingSceneByChapter.get(ch.id)===option.id?"selected":"")+'>'+esc(option.label)+'</option>').join("")+'</select></label>');
    $('#writingSceneSelect').value=writingSceneByChapter.get(ch.id)||"";
    $('#writingSceneSelect').onchange=e=>{writingSceneByChapter.set(ch.id,e.target.value);syncAIDock();};
    $$('[data-action="toggle-chapter-outline"]').forEach(b=>b.onclick=()=>layout?.classList.toggle("outline-open"));
    $$("[data-close-chapter-outline]").forEach(b=>b.onclick=()=>layout?.classList.remove("outline-open"));
    $("#chapterTitleInput").addEventListener("input",e=>{ch.title=e.target.value;saveState();syncAIDock();});
    const editor=$("#editorPaper");
    editor.addEventListener("input",()=>{ch.body=editor.innerHTML;$("#wordStatus").textContent=wordCount(ch.body).toLocaleString()+" 字 · 正在保存";saveState();clearTimeout(editor._snapshotTimer);editor._snapshotTimer=setTimeout(()=>{snapshot(ch,"自动记录","auto");saveState("版本已记录");if(moduleId==="review")render();},950);});
    $$("[data-command]").forEach(b=>b.onclick=()=>{editor.focus();const command=b.dataset.command;document.execCommand(command,false,b.dataset.value||null);ch.body=editor.innerHTML;saveState();});
    $$("[data-outline-field]").forEach(el=>el.addEventListener("input",()=>{const k=el.dataset.outlineField;ch[k]=k==="beats"?el.value.split("\n").map(x=>x.trim()).filter(Boolean):el.value;saveState();}));
    $$("[data-open-cast]").forEach(el=>el.onclick=()=>openCastPicker(ch));
  }
  function bindReview(){
    bindChapterStatus();
    if($("#compareSelectA"))$("#compareSelectA").value=compareA;
    if($("#compareSelectB"))$("#compareSelectB").value=compareB;
    $$("[data-version-filter]").forEach(b=>b.onclick=()=>{versionFilter=b.dataset.versionFilter;render();});
    $('[data-action="mark-version"]')?.addEventListener("click",()=>{const c=chapter(reviewChapter);if(!c)return;openForm("标记重要版本",[{key:"label",label:"版本名称",placeholder:"例如：初稿完成 / 调整结尾后"}],values=>{snapshot(c,values.label||"重要版本","milestone");saveState();render();toast("重要版本已标记");});});
    $$("[data-name-version]").forEach(b=>b.onclick=()=>{const c=chapter(reviewChapter),v=c?.versions.find(x=>x.id===b.dataset.nameVersion);if(!v)return;openForm("命名版本",[{key:"label",label:"版本名称",value:v.label}],values=>{v.label=values.label||v.label;v.kind="milestone";saveState();render();});});

    $$("[data-review-chapter]").forEach(el=>el.onclick=()=>{reviewChapter=el.dataset.reviewChapter;selectedChapter=reviewChapter;compareA="";compareB="";render();});
    $$("[data-compare-version]").forEach(b=>b.onclick=()=>{if(b.dataset.side==="a")compareA=b.dataset.compareVersion;else compareB=b.dataset.compareVersion;render();});
    $("#compareSelectA")?.addEventListener("change",e=>{compareA=e.target.value;render();});
    $("#compareSelectB")?.addEventListener("change",e=>{compareB=e.target.value;render();});
    $$("[data-restore-version]").forEach(b=>b.onclick=()=>{const ch=chapter(reviewChapter),v=(ch.versions||[]).find(x=>x.id===b.dataset.restoreVersion);if(!v)return;openConfirm("恢复到此版本","当前正文会先保存为新版本，再恢复所选版本。",()=>{snapshot(ch,"恢复前版本","human");ch.body=v.body;ch.versions.unshift({id:uid(),label:"恢复："+v.label,kind:"human",time:now(),body:v.body});selectedChapter=ch.id;saveState();render();toast("已恢复章节版本");});});
    $$('[data-action="run-compare"]').forEach(b=>b.onclick=()=>{if(!compareA||!compareB)toast("请选择两个版本");else render();});
    $$('[data-action="compare-latest"]').forEach(b=>b.onclick=()=>{const ch=chapter(reviewChapter);if(!ch||ch.versions.length<2){toast("至少需要两个版本才能比较");return;}compareA=ch.versions[1].id;compareB=ch.versions[0].id;render();});
  }

  function openForm(title,fields,onSubmit){
    const modal=$("#aiOverlay"),dlg=$(".dialog",modal);
    dlg.classList.remove("cast-picker-dialog");
    const fieldHtml=fields.map(f=>{
      const control=f.type==="select"
        ? '<select data-form-field="'+esc(f.key)+'">'+(f.options||[]).map(o=>'<option value="'+esc(o.value)+'" '+(o.value===f.value?"selected":"")+'>'+esc(o.label)+'</option>').join("")+'</select>'
        : '<textarea data-form-field="'+esc(f.key)+'" placeholder="'+esc(f.placeholder||"")+'">'+esc(f.value||"")+'</textarea>';
      return '<div class="field" style="margin-bottom:12px"><label>'+esc(f.label)+'</label>'+control+'</div>';
    }).join("");
    dlg.innerHTML='<div class="dialog-head"><h2>'+esc(title)+'</h2><button data-close-form>×</button></div><div class="dialog-body">'+fieldHtml+'</div><div class="dialog-foot"><span class="card-note">输入后确认保存</span><div style="display:flex;gap:8px"><button class="btn" data-close-form>取消</button><button class="btn primary" data-submit-form>确认</button></div></div>';
    modal.classList.add("show");$$("[data-close-form]",dlg).forEach(b=>b.onclick=()=>modal.classList.remove("show"));
    $("[data-submit-form]",dlg).onclick=()=>{const vals={};$$("[data-form-field]",dlg).forEach(el=>vals[el.dataset.formField]=el.value.trim());modal.classList.remove("show");onSubmit(vals);};
  }
  function openConfirm(title,message,onYes){const modal=$("#aiOverlay"),dlg=$(".dialog",modal);dlg.classList.remove("cast-picker-dialog");dlg.innerHTML='<div class="dialog-head"><h2>'+esc(title)+'</h2><button data-close-form>×</button></div><div class="dialog-body"><p style="font-size:12px;color:#c5d0dc">'+esc(message)+'</p></div><div class="dialog-foot"><span></span><div style="display:flex;gap:8px"><button class="btn" data-close-form>取消</button><button class="btn" data-confirm-yes>确认</button></div></div>';modal.classList.add("show");$$("[data-close-form]",dlg).forEach(b=>b.onclick=()=>modal.classList.remove("show"));$("[data-confirm-yes]",dlg).onclick=()=>{modal.classList.remove("show");onYes();};}
  function currentAIContext(){
    const p=project();
    if(["project","ideas"].includes(moduleId))return {label:"项目 / "+p.title,description:"项目方向、简介、文风与 AI 规则。",kind:"project",id:p.id};
    if(moduleId==="setting"){
      if(settingTab==="world"){const l=p.lore.find(x=>x.id===selectedLore)||p.lore[0];return {label:"设定 / 世界设定 · "+(l?l.name:"未选择"),description:"完善当前世界知识条目及其规则。",kind:"lore",id:l&&l.id};}
      const c=charById(selectedChar);return {label:"设定 / 人物卡 · "+(c?c.name:"未选择"),description:"围绕当前人物生成或完善资料，复制后自行整理到人物卡。",kind:"character",id:c&&c.id};
    }
    if(moduleId==="outline"){
      if(outlineTier==="chapter"){const c=chapter(selectedChapter);return {label:"大纲 / 章节大纲 · "+(c?"第 "+c.number+" 章 "+c.title:"未选择"),description:"可参考全文、卷大纲、前后章节、人物卡和世界设定。",kind:"chapterOutline",id:c&&c.id};}
      if(outlineTier==="volume"){const v=volume(selectedVolume);return {label:"大纲 / 卷大纲 · "+(v?v.title:"未选择"),description:"可参考全文主线、本卷章节及故事设定。",kind:"volumeOutline",id:v&&v.id};}
      return {label:"大纲 / 全文大纲",description:"可参考卷结构、人物卡和世界设定。",kind:"fullOutline",id:p.id};
    }
    if(moduleId==="chapter"){const c=chapter(selectedChapter);return {label:"章节 / "+(c?"第 "+c.number+" 章 · "+c.title+" / "+writingPositionLabel(c):"未选择章节"),description:"人物状态按当前写作位置解析；本章大纲与项目规则固定纳入。",kind:"chapterBody",id:c&&c.id};}
    const c=chapter(reviewChapter);return {label:"审阅 / "+(c?"第 "+c.number+" 章 · "+c.title:"未选择章节"),description:"生成可复制的审阅意见，结合版本差异自行决定如何修改。",kind:"reviewChapter",id:c&&c.id};
  }
  function contextKey(ctx){return [projectId,moduleId,ctx.kind,ctx.id||"",moduleId==="outline"?outlineTier:"",moduleId==="setting"?settingTab:"",ctx.kind==="lore"?worldView+":"+worldEventId+":"+worldSide:"",ctx.kind==="chapterBody"?writingSceneByChapter.get(ctx.id)||"":""].join("|");}
  function selectedReferenceIds(){return aiSessions.get(aiDockKey)?.refs||[];}
  function selectedReferenceTexts(ctx){
    const envelope=buildAIEnvelope(ctx),selected=new Set(selectedReferenceIds()),modes=aiSessions.get(contextKey(ctx))?.refModes||{};
    return envelope.refs.filter(r=>selected.has(r.id)).map(r=>({...r,text:referenceText(r,modes)}));
  }
  function referenceText(ref,modes){return ref.type==="body"&&modes?.[ref.id]==="tail"?ref.text.split(/\n\s*\n/).filter(Boolean).slice(-3).join("\n\n"):ref.text;}
  function referenceTotal(ctx,envelope,ids,modes){
    const selected=new Set(ids);
    return [pinnedAIContextText(ctx),envelope.guard,...envelope.refs.filter(r=>selected.has(r.id)).map(r=>referenceText(r,modes))].join("").replace(/\s/g,"").length;
  }
  function targetLabel(ctx,placement){
    if(ctx.kind!=="chapterBody")return "复制后粘贴到当前对象对应输入框";
    return placement==="replace"?(aiSelectedParagraph>=0?"替换正文第 "+(aiSelectedParagraph+1)+" 段":"填入正文首段"):"追加到《"+(chapter(ctx.id)?.title||"当前章节")+"》正文末尾";
  }
  function contextTextForChapter(ch,point){
    if(!ch)return "未选择章节";
    const at=point||openingPosition(ch),focusScene=(ch.scenes||[]).find(scene=>scene.id===at.sceneId),castIds=[...new Set(focusScene?(focusScene.castIds||[]):(ch.cast||[]))];
    const positionChars=castIds.map(id=>{const person=charById(id);return person?contextTextForCharacter(person,at):null;}).filter(Boolean);
    const sceneIndex=point?.sceneId?(ch.scenes||[]).findIndex(scene=>scene.id===point.sceneId):-1;
    const allScenes=!point||(at.chapterId===ch.id&&!at.sceneId),visibleScenes=allScenes?ch.scenes:(sceneIndex<0?[]:ch.scenes.slice(0,sceneIndex+1));
    const scenePlan=visibleScenes.map((scene,index)=>{
      const details=[scene.summary&&"内容 "+scene.summary,(scene.beats||[]).length&&"节拍 "+scene.beats.map(beat=>beat.text||"").filter(Boolean).join(" → "),scene.emotion&&"情绪 "+scene.emotion,scene.dialogue&&"对话 "+scene.dialogue,scene.focus&&"写作重点 "+scene.focus,"登场 "+((scene.castIds||[]).map(castMemberName).join("、")||"未指定"),"互动 "+((scene.interactions||[]).map(it=>(it.relationIds||[]).map(id=>relationById(id)?.label).filter(Boolean).join("、")+(it.note?"："+it.note:"")).filter(Boolean).join(" / ")||"未指定")];
      return "场景"+(index+1)+"《"+(scene.title||"未命名")+"》："+details.filter(Boolean).join("；");
    }).join("\n");
    const sceneFocus=focusScene?"\n当前场景："+(focusScene.title||"未命名")+"\n本场关系焦点："+((focusScene.interactions||[]).map(it=>(it.relationIds||[]).map(id=>relationById(id)?.label).filter(Boolean).join("、")+(it.note?"："+it.note:"")).filter(Boolean).join(" / ")||"未指定"):"";
    const legacy=hasLegacyScenePlan(ch)&&allScenes?"\n未分配到场景的旧章节安排（仅作参考，非当前场景事实）："+[legacyScenePlan(ch).beats.join("；"),ch.emotion,ch.dialogue,ch.focus].filter(Boolean).join(" / "):"";
    return "第 "+ch.number+" 章《"+ch.title+"》\n章节内容："+(ch.summary||"未填写")+"\n当前位置登场："+castIds.map(id=>characterSnapshot(id,at.chapterId,at.sceneId,at.side,at.order,at.beatId)?.displayName||castMemberName(id)).join("、")+sceneFocus+"\n当前写作位置之前已确认的人物状态：\n"+(positionChars.join("\n")||"本章尚未指定已建档人物")+"\n场景编排：\n"+(scenePlan||"当前位置之前没有场景安排")+legacy;
  }
  function openingPosition(ch){const chapters=project().chapters,index=chapters.findIndex(x=>x.id===ch?.id);return {chapterId:index>0?chapters[index-1].id:"__start__",sceneId:"",side:"after",order:Infinity};}
  function writingPosition(ch){
    const id=writingSceneByChapter.get(ch?.id)||"";
    if(id==="__end__")return {chapterId:ch.id,sceneId:"",side:"after",order:Infinity};
    if(id.startsWith("beat:")){const beatId=id.slice(5),scene=(ch.scenes||[]).find(item=>(item.beats||[]).some(beat=>beat.id===beatId));if(scene)return {chapterId:ch.id,sceneId:scene.id,beatId,side:"after",order:Infinity};}
    if(id&&(ch.scenes||[]).some(scene=>scene.id===id))return {chapterId:ch.id,sceneId:id,side:"before",order:Infinity};
    return openingPosition(ch);
  }
  function writingPositionLabel(ch){const id=writingSceneByChapter.get(ch?.id)||"";if(id==="__end__")return "章末";if(id.startsWith("beat:")){const beatId=id.slice(5),scene=(ch.scenes||[]).find(item=>(item.beats||[]).some(beat=>beat.id===beatId)),beat=scene?.beats?.find(item=>item.id===beatId);if(beat)return (scene.title||"场景")+" · "+(beat.text||"节拍")+"后";}const scene=(ch.scenes||[]).find(item=>item.id===id);return scene?(scene.title||"场景")+"之前":"本章开场";}
  function contextTextForCharacter(c,point){
    if(!c)return "人物卡尚未创建";
    const at=point||{chapterId:progressionChapterId,sceneId:progressionSceneId,side:progressionSide,order:Infinity};
    const position=characterSnapshot(c.id,at.chapterId,at.sceneId,at.side,at.order,at.beatId),current=position?.displayName||c.name;
    const relations=(project().relations||[]).filter(r=>(relationEndpointType(r,'from')==='character'&&r.from===c.id)||(relationEndpointType(r,'to')==='character'&&r.to===c.id)).map(r=>({r,snapshot:relationSnapshot(r,at.chapterId,at.sceneId,at.side,at.order,at.beatId)})).filter(x=>x.snapshot?.active).map(({r,snapshot})=>relationEndpointName(r,relationEndpointType(r,'from')==='character'&&r.from===c.id?'to':'from')+"："+r.label+"（"+snapshot.state+"）");
    const abilities=(c.capabilityCatalog||[]).filter(cap=>position?.abilityStates?.[cap.id]).map(cap=>cap.name);
    const knowledge=Object.entries(position?.knowledgeByChar||{}).map(([id,status])=>(charById(id)?.name||"人物")+"："+(knowledgeLabels[status]||"未记录")).join("、");
    return [c.name+" · "+(c.role||"人物"),"当前故事位置显示名："+current,"生命状态："+(position?.lifeStatus==="deceased"?"已故":"存活"),"阶段："+(position?.stage||"初始阶段"),"当前状态："+(position?.state||"初始状态"),"当前身份："+(position?.identity||c.identity||"未填写"),"当前容貌："+(position?.appearance||c.appearance||"未填写"),"当前性格："+(position?.personality||c.personality||"未填写"),"当前说话方式："+(position?.speech||c.speech||"未填写"),"读者认知："+(position?.readerKnowledge||"未设置"),"其他人物知情："+(knowledge||position?.characterKnowledge||"未设置"),"持有重要道具："+((position?.items||[]).map(item=>item.name).join("、")||"无"),"已解锁能力："+(abilities.join("、")||"无"),"关系："+(relations.join("；")||"未填写"),"习惯："+(position?.habits||c.habits||"未填写")].join("\n");
  }
  function contextTextForLore(l,point){
    if(!l)return "世界设定尚未创建";
    const at=point||{chapterId:project().chapters.at(-1)?.id||"__start__",sceneId:"",side:"after",order:Infinity};
    const state=loreSnapshot(l.id,at.chapterId,at.sceneId,at.side,at.order,at.beatId);
    const relations=(project().relations||[]).filter(r=>(relationEndpointType(r,'from')==='lore'&&r.from===l.id)||(relationEndpointType(r,'to')==='lore'&&r.to===l.id)).map(r=>({r,snapshot:relationSnapshot(r,at.chapterId,at.sceneId,at.side,at.order,at.beatId)})).filter(x=>x.snapshot?.active).map(({r,snapshot})=>relationEndpointName(r,relationEndpointType(r,'from')==='lore'&&r.from===l.id?'to':'from')+"："+r.label+"（"+snapshot.state+"）");
    return [l.name+" · "+(l.cat||"世界观"),"此位置状态："+(state?.state||"未记录"),state?.desc||"",state?.rule?"规则："+state.rule:"",state?.limits?"限制："+state.limits:"",relations.length?"已建立关系："+relations.join("；"):"",!point&&l.examples?"表现："+l.examples:"",!point&&l.connections?"关联："+l.connections:""].filter(Boolean).join("\n");
  }
  function pinnedAIContextText(ctx){
    const p=project();
    if(ctx.kind==="project")return [p.title,p.genre,p.theme,p.synopsis,"视角："+p.pov].filter(Boolean).join(" · ");
    if(ctx.kind==="character")return contextTextForCharacter(charById(ctx.id));
    if(ctx.kind==="lore"){
      const event=getLoreEvents(ctx.id).find(item=>item.id===worldEventId);
      const point=worldView==="baseline"?{chapterId:"__start__",sceneId:"",side:"after",order:Infinity}:event?{chapterId:event.chapterId,sceneId:event.sceneId||"",beatId:event.beatId||"",order:event.order||0,side:worldSide}:undefined;
      return contextTextForLore(loreById(ctx.id),point);
    }
    if(ctx.kind==="fullOutline")return p.master||"全文大纲尚未填写";
    if(ctx.kind==="volumeOutline"){const v=volume(ctx.id);return v?v.title+"\n"+(v.summary||"卷大纲尚未填写"):"未选择卷";}
    if(ctx.kind==="chapterOutline")return contextTextForChapter(chapter(ctx.id));
    if(ctx.kind==="chapterBody")return contextTextForChapter(chapter(ctx.id),writingPosition(chapter(ctx.id)));
    if(ctx.kind==="reviewChapter"){const ch=chapter(ctx.id);return ch?contextTextForChapter(ch)+"\n\n正文："+referenceBody(ch):"未选择审阅章节";}
    return "当前对象";
  }
  function bodyExcerpt(ch){if(!ch)return "暂无正文";const paragraphs=plainParagraphs(ch.body||"");return paragraphs.slice(-3).join("\n\n")||"暂无正文";}
  function referenceBody(ch){const d=document.createElement("div");d.innerHTML=ch?.body||"";$$("br",d).forEach(el=>el.replaceWith("\n"));$$("p,div,blockquote,li,h1,h2,h3",d).forEach(el=>el.append("\n\n"));return d.textContent.trim();}
  function refItem(id,label,value,checked,type,meta){if(!value||!String(value).trim())return null;return {id,label,text:String(value).trim(),checked:!!checked,type,...meta};}
  function buildAIEnvelope(ctx){
    const p=project();normalizeNPCs(p);
    const refs=[],chapters=p.chapters||[],isChapter=["chapterOutline","chapterBody","reviewChapter"].includes(ctx.kind),ch=isChapter?chapters.find(x=>x.id===ctx.id):null,index=ch?chapters.indexOf(ch):-1;
    const guard=["项目规则："+(p.aiRules||"未设置"),"文风："+(p.style||"未设置"),"视角："+(p.pov||"未设置")].join("\n");
    const add=(type,id,label,value,checked,meta)=>{const ref=refItem(id,label,value,checked,type,meta);if(ref)refs.push(ref);};
    const focusScene=ctx.kind==="chapterBody"?(ch?.scenes||[]).find(scene=>scene.id===writingPosition(ch).sceneId):null;
    const cast=new Set(focusScene?(focusScene.castIds||[]):(ch?.cast||[])),related=new Set((p.relations||[]).filter(r=>(relationEndpointType(r,'from')==='character'&&r.from===ctx.id)||(relationEndpointType(r,'to')==='character'&&r.to===ctx.id)).map(r=>relationEndpointType(r,'from')==='character'&&r.from===ctx.id&&relationEndpointType(r,'to')==='character'?r.to:relationEndpointType(r,'to')==='character'&&r.to===ctx.id&&relationEndpointType(r,'from')==='character'?r.from:null).filter(Boolean));
    (p.lore||[]).filter(l=>ctx.kind!=="lore"||l.id!==ctx.id).forEach(l=>add("lore","lore:"+l.id,"世界设定 · "+l.name,contextTextForLore(l,ch?(ctx.kind==="chapterBody"?writingPosition(ch):openingPosition(ch)):undefined),ctx.kind==="chapterBody"));
    (p.chars||[]).filter(c=>ctx.kind!=="character"||c.id!==ctx.id).forEach(c=>add("character","char:"+c.id,"人物卡 · "+c.name,contextTextForCharacter(c,ch?(ctx.kind==="chapterBody"?writingPosition(ch):openingPosition(ch)):undefined),cast.has(c.id)||(ctx.kind==="character"&&related.has(c.id))));
    if(ctx.kind!=="fullOutline")add("outline","outline:master","全文大纲",p.master,["project","volumeOutline"].includes(ctx.kind));
    (p.volumes||[]).filter(v=>ctx.kind!=="volumeOutline"||v.id!==ctx.id).forEach(v=>add("outline","volume:"+v.id,(ch?.volumeId===v.id?"所属卷大纲":"卷大纲")+" · "+v.title,v.summary,ctx.kind==="fullOutline",{volumeId:v.id}));
    chapters.forEach((item,i)=>{
      const position=ch?(i===index-1?"前一章":i===index+1?"后一章":i===index?"本章":""):"",meta={volumeId:item.volumeId,chapterId:item.id};
      if(ch&&i>index)return;
      if(ch?.id!==item.id)add("outline","chapter-outline:"+item.id,(position?position+"大纲":"章节大纲")+" · 第 "+item.number+" 章 "+item.title,contextTextForChapter(item,ch&&i<index?{chapterId:item.id,sceneId:"",side:"after",order:Infinity}:undefined),(!!ch&&i===index-1)||(ctx.kind==="volumeOutline"&&item.volumeId===ctx.id),meta);
      if(!(ctx.kind==="reviewChapter"&&ch?.id===item.id))add("body","chapter-body:"+item.id,(position?position+"正文":"章节正文")+" · 第 "+item.number+" 章 "+item.title,ctx.kind==="chapterBody"&&i===index-1,meta);
    });
    p.npcs.forEach(n=>{
      const usage=chapters.filter(item=>(item.cast||[]).includes(n.id)),owner=usage[0]||chapters.find(item=>(item.npcs||[]).some(x=>x.id===n.id));
      add("npc","npc:"+(owner?.id||"shared")+":"+n.id,"临时角色 · "+n.name+" / "+usage.length+" 章使用",[n.name+" · "+(n.role||"临时角色"),"介绍："+(n.intro||"未填写"),"描写："+(n.appearance||"未填写"),"出场章节："+(usage.map(c=>"第 "+c.number+" 章 "+c.title).join("、")||"尚未安排")].join("\n"),cast.has(n.id),{volumeIds:[...new Set(usage.map(item=>item.volumeId))]});
    });
    return {guard,refs};
  }
  function renderAIReferences(ctx,envelope,selectedIds){
    const selected=new Set(selectedIds||envelope.refs.filter(r=>r.checked).map(r=>r.id)),count=envelope.refs.filter(r=>selected.has(r.id)).length,modes=aiSessions.get(contextKey(ctx))?.refModes||{},total=referenceTotal(ctx,envelope,[...selected],modes);
    $("#aiReferenceSummary").textContent=envelope.refs.length?("已选 "+count+" / "+envelope.refs.length+" 项 · 约 "+total.toLocaleString()+" 字"):"没有可选关联资料";
    $("#aiContextGuard").innerHTML='<div class="ai-ref-fixed"><span class="pin">▣</span>当前对象与项目规则固定包含</div>';
  }
  function inReferenceScope(ref){
    const scope=aiRefsModal?.scope||"all";
    return scope==="all"||(!ref.volumeId&&!ref.volumeIds?.length)||ref.volumeId===scope||ref.volumeIds?.includes(scope);
  }
  function filteredAIReferences(){
    if(!aiRefsModal)return [];
    const query=$("#aiRefsSearch").value.trim().toLocaleLowerCase(),filter=aiRefsModal.filter;
    return aiRefsModal.envelope.refs.filter(r=>inReferenceScope(r)&&(filter==="all"||(filter==="selected"?aiRefsDraft.has(r.id):r.type===filter))&&(!query||(r.label+"\n"+r.text).toLocaleLowerCase().includes(query)));
  }
  function renderAIReferencePicker(){
    if(!aiRefsModal||!aiRefsDraft)return;
    const refs=aiRefsModal.envelope.refs.filter(inReferenceScope),visible=filteredAIReferences(),selected=aiRefsDraft;
    const filters=[["all","全部"],["selected","已选"],["lore","世界设定"],["character","人物卡"],["outline","大纲"],["body","正文"],["npc","临时角色"]];
    $("#aiRefsFilters").innerHTML=filters.map(([id,label])=>'<button class="reference-filter '+(aiRefsModal.filter===id?"active":"")+'" data-ref-type="'+id+'" aria-pressed="'+(aiRefsModal.filter===id)+'">'+label+'<span>'+(id==="all"?refs.length:id==="selected"?refs.filter(r=>selected.has(r.id)).length:refs.filter(r=>r.type===id).length)+'</span></button>').join("");
    const scroll=$("#aiReferences").scrollTop;
    $("#aiReferences").innerHTML=visible.map((r,i)=>'<div class="ai-ref-row '+(selected.has(r.id)?"selected ":"")+(aiRefsModal.preview===r.id?"previewing":"")+'" data-ref-row="'+esc(r.id)+'"><input type="checkbox" id="ai-ref-'+i+'" data-ai-ref="'+esc(r.id)+'" '+(selected.has(r.id)?"checked":"")+'><label for="ai-ref-'+i+'"><b>'+esc(r.label)+'</b><small>'+esc(r.text.replace(/\s+/g," ").slice(0,120))+(r.text.length>120?"…":"")+'</small></label><button class="reference-preview-button" data-ref-preview="'+esc(r.id)+'" aria-label="'+esc("预览 "+r.label)+'">预览</button></div>').join("")+(visible.length?"":'<div class="card-note" style="padding:16px">没有符合条件的资料；可更换分类或搜索词。</div>');
    $("#aiReferences").scrollTop=scroll;
    $("#aiRefsCount").textContent="已选 "+selected.size+" 项 · 约 "+referenceTotal(aiRefsModal.ctx,aiRefsModal.envelope,[...selected],aiRefsModal.modes).toLocaleString()+" 字（含固定上下文）· 列表 "+visible.length+" 项";
    $("#aiRefsSelectAll").disabled=!visible.length;
  }
  function previewAIReference(id){
    if(!aiRefsModal)return;
    let label="",content="",ref=null;
    if(id==="fixed:object"){label="固定上下文 · "+aiRefsModal.ctx.label;content=pinnedAIContextText(aiRefsModal.ctx);}
    else if(id==="fixed:rules"){label="固定上下文 · 项目创作规则";content=aiRefsModal.envelope.guard;}
    else{ref=aiRefsModal.envelope.refs.find(r=>r.id===id);if(!ref)return;label=ref.label;content=referenceText(ref,aiRefsModal.modes);}
    aiRefsModal.preview=id;
    $("#aiRefsBodyRange").hidden=ref?.type!=="body";$("#aiRefsBodyRange").value=aiRefsModal.modes[id]||"full";
    $("#aiRefsPreviewTitle").textContent=label;$("#aiRefsPreview").textContent=content;$("#aiRefsPreview").scrollTop=0;
    $("#aiRefsPreviewNote").textContent=content.replace(/\s/g,"").length.toLocaleString()+" 字 · "+(ref?.type==="body"?(aiRefsModal.modes[id]==="tail"?"引用末尾三段":"引用正文全文"):"完整资料")+"；预览不会自动勾选。";
    $$("#aiReferences [data-ref-row]").forEach(row=>row.classList.toggle("previewing",row.dataset.refRow===id));
  }
  function closeAIReferences(){
    const trigger=aiRefsModal?.trigger;
    aiRefsDraft=null;aiRefsModal=null;$("#aiRefsOverlay").classList.remove("show");
    if(trigger?.isConnected)trigger.focus();
  }
  function updateAITargetUI(ctx,placement){
    const isBody=ctx.kind==="chapterBody";
    $("#aiTargetWrap").hidden=!isBody;
    if(isBody)$("#aiTargetField").value=placement==="replace"?"replace":"append";
    $("#aiApply").hidden=!isBody;$("#aiCopy").hidden=isBody;
    $("#aiPrompt").placeholder=isBody?"说明正文要完成什么、如何延续前文，以及需要遵守的写作重点。":"描述希望完善当前对象的哪个内容或问题；生成结果需你复制到对应输入框。";
  }
  function saveCurrentAISession(){
    if(!aiDockKey)return;
    aiSessions.set(aiDockKey,{placement:$("#aiTargetField")?.value||"append",prompt:$("#aiPrompt")?.value||"",refs:selectedReferenceIds(),refModes:aiSessions.get(aiDockKey)?.refModes||{},candidateVisible:$("#aiCandidate")?.classList.contains("show")||false,candidate:$("#aiOutput")?.value||"",candidatePlacement:aiCandidatePlacement,candidateField:aiCandidateField,candidateRefs:aiCandidateRefs,candidateTargetLabel:aiCandidateTargetLabel,candidateParagraph:aiSelectedParagraph,candidateSource:aiCandidateSource});
  }
  function clearAICandidate(){
    aiCandidateContext=null;aiCandidateKey="";aiCandidateField="";aiCandidateRefs=[];aiCandidateTargetLabel="";aiCandidateSource=null;
    $("#aiCandidate").classList.remove("show");$("#aiOutput").value="";$("#aiApply").disabled=true;$("#aiCopy").disabled=true;
  }
  function notesFor(ctx){
    const p=project();
    if(ctx.kind==="project")return p.aiNotes||[];
    if(ctx.kind==="fullOutline")return p.masterNotes||[];
    if(ctx.kind==="volumeOutline")return (volume(ctx.id)||{}).aiNotes||[];
    if(ctx.kind==="character")return (charById(ctx.id)||{}).aiNotes||[];
    if(ctx.kind==="lore")return (p.lore||[]).find(x=>x.id===ctx.id)?.aiNotes||[];
    return (chapter(ctx.id)||{}).reviewNotes||[];
  }
  function syncAIDock(){
    if(aiRefsModal)closeAIReferences();
    saveCurrentAISession();
    const ctx=currentAIContext(),key=contextKey(ctx),session=aiSessions.get(key)||{},notes=notesFor(ctx),envelope=buildAIEnvelope(ctx);
    aiDockKey=key;aiTarget=ctx;
    if(!Array.isArray(session.refs))session.refs=envelope.refs.filter(r=>r.checked).map(r=>r.id);
    session.refs=session.refs.filter(id=>envelope.refs.some(r=>r.id===id));
    aiSessions.set(key,session);
    const pinned=pinnedAIContextText(ctx);
    $("#aiContext").innerHTML='<strong>'+esc(ctx.label)+'</strong><details '+(aiDetailsOpen?"open":"")+'><summary>对象详情与创作约束</summary><div class="ai-object-preview">'+esc(ctx.description)+'<br>'+esc((pinned||"").replace(/\s+/g," ").slice(0,280))+(pinned.length>280?"…":"")+'</div></details>';
    $("details",$("#aiContext")).ontoggle=e=>{aiDetailsOpen=e.currentTarget.open;};
    const needsObject=["character","lore","chapterOutline","volumeOutline","chapterBody","reviewChapter"].includes(ctx.kind);
    $("#aiGenerate").disabled=needsObject&&!ctx.id;
    updateAITargetUI(ctx,session.placement||"append");
    $("#aiPrompt").value=session.prompt||"";
    renderAIReferences(ctx,envelope,session.refs);
    if(session.candidateVisible&&session.candidate){
      aiCandidateContext=ctx;aiCandidateKey=key;aiCandidatePlacement=session.candidatePlacement||"append";aiCandidateField=session.candidateField||"";aiCandidateRefs=session.candidateRefs||[];aiSelectedParagraph=session.candidateParagraph??-1;aiCandidateTargetLabel=session.candidateTargetLabel||targetLabel(ctx,aiCandidatePlacement);aiCandidateSource=session.candidateSource||null;
      $("#aiOutput").value=session.candidate;$("#aiCandidateTarget").textContent=ctx.kind==="chapterBody"?"正文位置："+aiCandidateTargetLabel:"本地模拟 · 复制后粘贴";$("#aiCandidate").classList.add("show");$("#aiApply").disabled=!session.candidate.trim();$("#aiCopy").disabled=!session.candidate.trim();
    }else clearAICandidate();
  }
  function openAI(forceKind){
    if(forceKind==="chapter"&&moduleId!=="chapter")setModule("chapter");
    document.body.classList.remove("ai-hidden");updateUIPref("aiHidden",false);
    syncAIDock();$("#aiPrompt").focus();
  }
  function rememberEditorSelection(){
    const editor=$("#editorPaper"),selection=window.getSelection?.();
    if(!editor||!selection?.anchorNode||!editor.contains(selection.anchorNode))return;
    const anchor=selection.anchorNode.nodeType===1?selection.anchorNode:selection.anchorNode.parentElement,paragraph=anchor?.closest("p"),index=$$("p",editor).indexOf(paragraph);
    if(index>=0)editorSelections.set(projectId+"|"+selectedChapter,{index,html:paragraph.innerHTML});
  }
  function bindAIDock(){
    document.addEventListener("selectionchange",rememberEditorSelection);
    $("#aiTargetField").onchange=saveCurrentAISession;
    $("#aiPrompt").addEventListener("input",saveCurrentAISession);
    $("#aiRefsOpen").onclick=()=>{
      const ctx=currentAIContext(),envelope=buildAIEnvelope(ctx),saved=aiSessions.get(contextKey(ctx))||{};
      aiRefsDraft=new Set((saved.refs||envelope.refs.filter(r=>r.checked).map(r=>r.id)).filter(id=>envelope.refs.some(r=>r.id===id)));
      aiRefsModal={ctx,key:contextKey(ctx),envelope,filter:"all",scope:"all",modes:{...(saved.refModes||{})},preview:"fixed:object",trigger:$("#aiRefsOpen")};
      $("#aiRefsScope").innerHTML='<option value="all">全项目</option>'+project().volumes.map(v=>'<option value="'+esc(v.id)+'">'+esc(v.title)+'及通用资料</option>').join("");
      $("#aiRefsObject").textContent=ctx.label+" · 勾选决定是否引用，预览不会改变选择";
      $("#aiRefsFixed").innerHTML='<button data-ref-fixed="fixed:object">当前对象 · 预览</button><button data-ref-fixed="fixed:rules">项目创作规则 · 预览</button>';
      $("#aiRefsSearch").value="";renderAIReferencePicker();previewAIReference("fixed:object");$("#aiRefsOverlay").classList.add("show");$("#aiRefsSearch").focus();
    };
    $$("[data-close-refs]").forEach(b=>b.onclick=closeAIReferences);
    $("#aiRefsOverlay").addEventListener("click",e=>{if(e.target.id==="aiRefsOverlay")closeAIReferences();});
    $("#aiRefsOverlay").addEventListener("keydown",e=>{
      if(e.key!=="Tab")return;
      const items=$$('button:not([disabled]),input:not([disabled]),select:not([hidden])',e.currentTarget),first=items[0],last=items[items.length-1];
      if(e.shiftKey&&document.activeElement===first){e.preventDefault();last?.focus();}
      else if(!e.shiftKey&&document.activeElement===last){e.preventDefault();first?.focus();}
    });
    $("#aiRefsScope").onchange=e=>{if(!aiRefsModal)return;aiRefsModal.scope=e.target.value;$("#aiReferences").scrollTop=0;renderAIReferencePicker();};
    $("#aiRefsBodyRange").onchange=e=>{if(!aiRefsModal)return;aiRefsModal.modes[aiRefsModal.preview]=e.target.value;previewAIReference(aiRefsModal.preview);renderAIReferencePicker();};
    $("#aiRefsSearch").oninput=()=>{$("#aiReferences").scrollTop=0;renderAIReferencePicker();};
    $("#aiRefsFilters").onclick=e=>{const button=e.target.closest("[data-ref-type]");if(!button||!aiRefsModal)return;aiRefsModal.filter=button.dataset.refType;$("#aiReferences").scrollTop=0;renderAIReferencePicker();$$("#aiRefsFilters [data-ref-type]").find(b=>b.dataset.refType===aiRefsModal.filter)?.focus();};
    $("#aiRefsFixed").onclick=e=>{const button=e.target.closest("[data-ref-fixed]");if(button)previewAIReference(button.dataset.refFixed);};
    $("#aiReferences").addEventListener("click",e=>{const button=e.target.closest("[data-ref-preview]");if(button)previewAIReference(button.dataset.refPreview);});
    $("#aiReferences").addEventListener("change",e=>{const box=e.target.closest("[data-ai-ref]");if(!box||!aiRefsDraft)return;const id=box.dataset.aiRef;if(box.checked)aiRefsDraft.add(id);else aiRefsDraft.delete(id);renderAIReferencePicker();($$("#aiReferences [data-ai-ref]").find(b=>b.dataset.aiRef===id)||$("#aiRefsSearch")).focus();});
    $("#aiRefsSelectAll").onclick=()=>{if(!aiRefsDraft)return;filteredAIReferences().forEach(ref=>aiRefsDraft.add(ref.id));renderAIReferencePicker();};
    $("#aiRefsClear").onclick=()=>{aiRefsDraft?.clear();renderAIReferencePicker();};
    $("#aiRefsConfirm").onclick=()=>{
      if(!aiRefsModal||aiRefsModal.key!==contextKey(currentAIContext())){closeAIReferences();return;}
      const ids=[...aiRefsDraft],ctx=aiRefsModal.ctx,envelope=aiRefsModal.envelope,modes={...aiRefsModal.modes};
      aiSessions.set(aiDockKey,{...(aiSessions.get(aiDockKey)||{}),refs:ids,refModes:modes});closeAIReferences();renderAIReferences(ctx,envelope,ids);saveCurrentAISession();
    };
    $("#aiGenerate").onclick=()=>{
      const ctx=currentAIContext(),placement=ctx.kind==="chapterBody"?$("#aiTargetField").value:"copy",refs=selectedReferenceTexts(ctx);
      let paragraphIndex=-1,source=null;
      if(ctx.kind==="chapterBody"&&placement==="replace"){
        const c=chapter(ctx.id),editor=$("#editorPaper"),paragraphs=editor?$$("p",editor):[],saved=editorSelections.get(projectId+"|"+ctx.id);
        if(!paragraphs.length&&wordCount(c?.body)){toast("请先在正文中选择一个普通段落，再生成替换候选");return;}
        paragraphIndex=saved&&paragraphs[saved.index]?.innerHTML===saved.html?saved.index:paragraphs.length-1;
        source={body:c?.body||"",text:paragraphs[paragraphIndex]?.textContent||""};
      }
      aiCandidateContext=ctx;aiCandidateKey=contextKey(ctx);aiCandidatePlacement=placement;aiCandidateRefs=refs;aiCandidateField="";aiCandidateSource=source;aiSelectedParagraph=paragraphIndex;
      aiCandidateTargetLabel=targetLabel(ctx,placement);
      $("#aiOutput").value=simulateCandidate(ctx,placement,$("#aiPrompt").value.trim(),refs);
      $("#aiCandidateTarget").textContent=ctx.kind==="chapterBody"?"正文位置："+aiCandidateTargetLabel:"本地模拟 · 复制后粘贴到当前对象";
      $("#aiCandidate").classList.add("show");$("#aiCopy").hidden=ctx.kind==="chapterBody";$("#aiApply").hidden=ctx.kind!=="chapterBody";$("#aiApply").disabled=false;$("#aiCopy").disabled=false;saveCurrentAISession();
    };
    $("#aiOutput").addEventListener("input",()=>{$("#aiApply").disabled=!$("#aiOutput").value.trim();$("#aiCopy").disabled=!$("#aiOutput").value.trim();saveCurrentAISession();});
    $("#aiCopy").onclick=async()=>{
      const value=$("#aiOutput").value.trim();if(!value)return;
      let copied=false;
      try{if(navigator.clipboard?.writeText){await navigator.clipboard.writeText(value);copied=true;}}catch(e){}
      if(!copied){$("#aiOutput").focus();$("#aiOutput").select();try{copied=!!document.execCommand("copy");}catch(e){}}
      toast(copied?"候选已复制；请粘贴到对应输入框":"已选中候选，请按 Ctrl+C 复制后粘贴");
    };
    $("#aiApply").onclick=()=>{
      const value=$("#aiOutput").value.trim();if(!value||!aiCandidateContext)return;
      if(aiCandidateContext.kind!=="chapterBody"||aiCandidateKey!==contextKey(currentAIContext())){toast("候选不属于当前章节，请切回生成时的章节");return;}
      if(applyCandidate(aiCandidateContext,value,aiCandidatePlacement,aiSelectedParagraph,aiCandidateSource)){clearAICandidate();saveCurrentAISession();}
    };
  }
  function simulateCandidate(ctx,placement,prompt,refs){
    const p=project(),ch=chapter(ctx.id),command=prompt||"围绕当前对象，保持已确认资料一致，给出可编辑的完善稿。",refNames=(refs||[]).map(r=>r.label);
    const refNote=refNames.length?"\n\n（参考："+refNames.slice(0,4).join("、")+"）":"";
    if(ctx.kind==="chapterBody"){
      if(placement==="replace"){const source=aiCandidateSource?.text||bodyExcerpt(ch).split("\n\n").slice(-1)[0];return (source||"当前段落")+" 她停下动作，重新确认那道声音的方向。"+(prompt?"\n\n按你的指令："+prompt:"");}
      return "走廊尽头的应急灯轻轻闪了一下。人物没有立刻向前，而是先停下来确认声音的方向。灰尘落在金属表面，微弱的回响将注意力引向尚未解决的线索。"+(prompt?"\n\n写作方向："+prompt:"")+refNote;
    }
    if(ctx.kind==="project"){
      return (p.synopsis||"主角在陌生环境中发现一条与自身过去有关的线索。")+"\n\n主角目标：逐步找回身份并确认线索真相。核心阻碍：记忆、外部证据与可信赖的信息源彼此矛盾。悬念方向：每次接近答案，都改变主角对自身过去的判断。"+(prompt?"\n\n完善要求："+prompt:"")+refNote;
    }
    if(ctx.kind==="character"){
      const c=charById(ctx.id);return (c?contextTextForCharacter(c):"人物卡")+ "\n\n完善建议：让外在行为、真实需求与压力反应相互支撑；重要选择应能从背景与关系中找到原因。"+(prompt?"\n\n本次指令："+prompt:"")+refNote;
    }
    if(ctx.kind==="lore"){
      const l=project().lore.find(x=>x.id===ctx.id);return (l?contextTextForLore(l):"世界设定")+"\n\n完善建议：明确规则的触发条件、适用范围、例外、代价和失效方式，并通过场景或人物行动呈现。"+(prompt?"\n\n本次指令："+prompt:"")+refNote;
    }
    if(ctx.kind==="fullOutline")return (p.master||"故事主角在一个熟悉又陌生的世界中寻找身份与真相。")+"\n\n主线阶段：建立目标与核心疑问 → 发现线索并形成阶段性同盟 → 已知解释被新证据推翻 → 主角作出改变关系格局的选择 → 以人物行动回应全文主题。"+(prompt?"\n\n梳理要求："+prompt:"")+refNote;
    if(ctx.kind==="volumeOutline"){const v=volume(ctx.id);return (v?.summary||"本卷承接主线中的一个阶段。")+"\n\n卷目标：推进一个核心问题。前段建立行动目标，中段通过证据或关系变化增加代价，后段给出阶段性答案并留下新问题。"+(prompt?"\n\n本卷要求："+prompt:"")+refNote;}
    if(ctx.kind==="chapterOutline"){
      if(/节拍|beat/i.test(prompt||""))return "建立本章目标并出现初始异常\n沿线索采取行动，人物关系或判断发生变化\n新证据推翻一项已有假设\n以一个具体行动或未解问题收束"+(prompt?"\n\n节拍要求："+prompt:"");
      return contextTextForChapter(ch)+"\n\n建议加强：本章目标需要可观察的行动；中段用阻碍改变人物判断；结尾留下可由后续章节承接的问题。"+(prompt?"\n\n本次指令："+prompt:"")+refNote;
    }
    return "审阅建议：检查当前对象与所选参考资料之间的事实、动机、因果和表达一致性。"+(prompt?"\n\n本次指令："+prompt:"")+refNote;
  }
  function applyCandidate(ctx,value,placement,paragraphIndex,source){
    if(ctx.kind!=="chapterBody"){toast("非正文候选请复制后粘贴到对应输入框");return false;}
    const c=chapter(ctx.id);if(!c)return false;
    if(placement==="replace"&&(!source||c.body!==source.body)){toast("生成后正文已改变，请重新生成替换候选；当前候选仍保留");return false;}
    snapshot(c,"应用前正文","human");
    if(placement==="replace"){
      const box=document.createElement("div");box.innerHTML=c.body||"";const paragraphs=$$("p",box);
      if(paragraphIndex>=0&&paragraphs[paragraphIndex])paragraphs[paragraphIndex].innerHTML=esc(value).replace(/\n/g,"<br>");
      else box.innerHTML="<p>"+esc(value)+"</p>";
      c.body=box.innerHTML;
    }else c.body=(c.body||"")+"<p>"+esc(value).replace(/\n/g,"<br>")+"</p>";
    c.versions.unshift({id:uid(),label:placement==="replace"?"应用 AI 润色候选":"应用 AI 正文候选",kind:"ai",time:now(),body:c.body});
    selectedChapter=c.id;saveState();render();toast("正文候选已确认应用；可在审阅中比较或恢复");return true;
  }
  $("#aiOverlay").addEventListener("click",e=>{if(e.target.id==="aiOverlay")$("#aiOverlay").classList.remove("show");});
  function openReader(id){const ch=chapter(id);if(!ch){toast("请先从大纲创建章节");return;}clearTimeout(readerAutoTimer);readerAutoBusy=false;selectedChapter=ch.id;$("#readerHeading").textContent=project().title+" · 沉浸阅读";$("#readerVolume").textContent=(volume(ch.volumeId)||{}).title||"";$("#readerTitle").textContent="第 "+ch.number+" 章 · "+ch.title;$("#readerArticle").innerHTML=ch.body||"<p>（待写）</p>";$("#readerArticle").style.fontSize=readerFont+"px";$("#autoNext").checked=readerAutoNext;$("#reader").classList.add("show");$("#reader").scrollTop=0;}
  $("#readerExit").onclick=()=>$("#reader").classList.remove("show");$("#fontUp").onclick=()=>{readerFont=Math.min(readerFont+1,28);$("#readerArticle").style.fontSize=readerFont+"px";};$("#fontDown").onclick=()=>{readerFont=Math.max(readerFont-1,14);$("#readerArticle").style.fontSize=readerFont+"px";};
  $("#readerPrev").onclick=()=>readerStep(-1);$("#readerNext").onclick=()=>readerStep(1);
  $("#autoNext").onchange=e=>{readerAutoNext=e.target.checked;readerAutoBusy=false;};
  $("#reader").addEventListener("scroll",()=>{if(!readerAutoNext||readerAutoBusy||!$("#reader").classList.contains("show"))return;const r=$("#reader");if(r.scrollTop+r.clientHeight<r.scrollHeight-24)return;readerAutoBusy=true;readerAutoTimer=setTimeout(()=>{const arr=project().chapters,i=arr.findIndex(c=>c.id===selectedChapter),next=arr[i+1];if(next)openReader(next.id);else{readerAutoBusy=false;toast("已经读到最后一章");}},650);});
  function readerStep(delta){const arr=project().chapters,i=arr.findIndex(c=>c.id===selectedChapter),next=arr[i+delta];if(next)openReader(next.id);else toast("已经到达章节边界");}
  document.addEventListener("keydown",e=>{if(e.key==="Escape"){if($("#aiRefsOverlay").classList.contains("show")){closeAIReferences();return;}$("#reader").classList.remove("show");$("#aiOverlay").classList.remove("show");if(moduleId==="setting"&&relationsOpen){relationsOpen=false;render();}if(moduleId==="chapter")$(".chapter-layout")?.classList.remove("outline-open");}});
  function bindGlobalActions(){document.addEventListener("click",e=>{const b=e.target.closest("[data-action]");if(!b)return;const action=b.dataset.action;if(action==="read-current"){const id=moduleId==="review"?reviewChapter:selectedChapter;openReader(id);}else if(action==="go-outline"||action==="go-outline-scenes"){outlineTier="chapter";if(action==="go-outline-scenes"){outlinePanel="scenes";outlineIndexCollapsed=true;}setModule("outline");}else if(action==="ai-from-chapter")openAI("chapter");});}
  bindAIDock();
  bindGlobalActions();
  applyUIPrefs();
  function renumberInitial(){project().chapters.forEach((c,i)=>c.number=i+1);}
  selectedChapter=project().chapters[0]?.id||"";selectedChar=project().chars[0]?.id||"";selectedVolume=project().volumes[0]?.id||"";reviewChapter=selectedChapter;
  renumberInitial();render();
})();
