extends RefCounted
## Public teaching material. Sealed prediction streams belong to Session.
const IDS := ["C1_restore", "C2_cost", "C3_conditions", "P1_commit", "P2_memory", "P3_check", "G1_feedback", "G2_intent", "G3_keep"]
const TITLES_ZH := ["让例外抵达", "规则也占位置", "值不值得这样搬", "下一格尚未抵达", "需要记住多少", "带着不确定检查", "让输出接回输入", "按自己的意图改变", "留下你的下一段"]
const TITLES_EN := ["Carry the exceptions", "Rules take space", "Is this worth moving?", "The next cell is sealed", "How much history?", "A frozen check", "Feed output back", "Change with intent", "Keep your next passage"]
const GOALS_ZH := [
	"选择样例并学习规则盒，发送预测包。接收端只拿包复原；点选一格，追到预测和真正修正。无损相等即可留下本单元证据。",
	"比较同一原文的 RAW 与预测包。规则表、头部和修正全部计字节；短片段或较大的规则盒可能不划算。",
	"同原文、同规则盒、同传输路径，换机器比较真实成本，留下本单元证据。另可接受两份光纹配送订单：期限240000／223000周期，自选RAW或预测包按期无损送达；订单收据仅保留本次会话。",
	"主动接到未揭晓输入并开始练习。先提交一格预测，再揭晓真值，随后完成余段；整轮结束才能用当前模型接入回灌。只显示已见前缀，揭晓不会偷偷训练。",
	"对照最近1项与2项历史：A 后面既可能是 B 也可能是 C。重新学习后再练习，记录哪些上下文被区分，以及规则的代价。",
	"选「ABAC · 稳定规律与稀少例外」学习。先用同族片段练习，再固定规则，检查另一段光纹。哪些例外仍猜不准？揭晓后点选失配格，看看规则当时依据的上下文。",
	"当前规则盒先完成一次预测包无损复原和一整轮提交／揭晓，再主动断开标准下一段，接上自己的输出。选择起始片段延续；此后没有隐藏原文或正确率。",
	"受控设计：固定种子、起始片段、长度和机器，只改变样例、记忆或采样中的一项，再比较规则与实测输出。换种子或起始片段可自由探索，但不算设计证据。也可独立确认保存满意作品；相同输出仍是有效观察。",
	"在旅程的最后，选一段你想留下的光纹，给它起名并保存。已保存的作品可以直接回看，也可以沿用它的配方另做一件。原作会保留。"
]
# The published feedback manifest uses these authored goals as case-set inputs.
# Keep wording-only revisions in goal() so they do not change task identity.
const GOALS_EN := [
	"Choose examples and learn a rule box, then send a predictive packet. The receiver restores from that packet only. Select a cell to trace the guess and correction. Exact restoration is sufficient evidence.",
	"Compare RAW and predictive packets for the same source. Rules, headers and corrections all count. Short passages or large rule boxes may cost more.",
	"Keep source, rule box and codec fixed while changing the machine to compare actual costs and earn this unit's evidence. Two extra delivery orders have 240000 / 223000-cycle deadlines; choose either lossless codec. Their receipts last for this session only.",
	"Connect to sealed input and start practice. Commit one prediction before revealing its truth, then finish the remainder; the current model can connect to feedback only after the full round. Only the observed prefix appears, and reveal never trains secretly.",
	"Compare one and two symbols of history: A may lead to B or C. Learn again and practise. Inspect which contexts separate and what their rules cost.",
	"Commission: continue an unseen passage from the same signal family. Learn the stable/exception sample, tune on separate practice, then check an unseen passage with frozen rules. Inspect which contexts the current history separates and where exceptions remain; trace causes only from revealed cells. Repeated checks are labelled seen.",
	"First restore a predictive packet and finish a full commit/reveal round with the current rule box. Then disconnect the standard continuation, feed output back, and extend an initial passage. There is no hidden original or accuracy score.",
	"Controlled design: fix seed, initial passage, length and machine; change exactly one of examples, history or sampling, then compare learned rules and real output. Seed/start variations are free exploration, not design evidence. Keep a chosen work independently; identical output remains a valid observation.",
	"Name and confirm real output. Save its snapshot and full recipe. Play the snapshot, regenerate the recipe, and fork as distinct actions. Your choice forms the ending."
]
const WORKBENCH_GOALS_ZH := [
	"学习已选样例，发送预测包，确认原文无损复原。",
	"锁定原文、规则与机器，比较 RAW 和预测包的实际字节。",
	"同原文、规则、路径换机器形成成本证据；两份配送订单可另行挑战。",
	"接上未见输入，开始练习；手动提交并揭晓一格，再完成余段。",
	"只改记忆长度并重新学习；在同材料和机器上比较预测。",
	"先用同族片段练习，再固定规则检查另一段。揭晓后，点选失配格追因。",
	"当前规则完成复原和整段预测后，接回灌并生成自己的光纹。",
	"可做受控 A/B 对照，也可直接确认保存一件实际生成的作品。",
	"给你想留下的光纹命名并保存。已经保存过的作品可以直接回看。"
]
const WORKBENCH_GOALS_EN := [
	"Learn the selected examples, send a predictive packet, and restore the source exactly.",
	"Hold source, rules and machine fixed; compare actual RAW and predictive bytes.",
	"Change the machine with source, rules and codec fixed for cost evidence; delivery orders are extra challenges.",
	"Connect sealed input and start practice; commit and reveal one cell, then finish the remainder.",
	"Change only history length and relearn; compare predictions on the same material and machine.",
	"Practice, then check another related passage with frozen rules. Select a revealed mismatch to explore why.",
	"After exact restoration and a full prediction round with these rules, connect feedback and generate.",
	"Try a controlled A/B comparison, or directly confirm and keep a real generated work.",
	"Name and save the signal you want to keep. You can revisit a saved work directly."
]
const SAMPLE_NAMES_ZH := ["ABAC · 两步规律", "ABAD · 一个分岔", "ABCD · 四色行进", "AABB · 双拍", "ACAD · 另一条路", "ABAC · 稳定规律与稀少例外"]
const SAMPLE_NAMES_EN := ["ABAC · two-step pattern", "ABAD · a branch", "ABCD · four-step walk", "AABB · paired beats", "ACAD · another path", "ABAC · stable history, rare exceptions"]

## Chapter number shared with the journey map: 8-1 … 10-3.
static func number(index: int) -> String:
	var i: int = clampi(index,0,IDS.size()-1)
	return "%d-%d" % [8 + i / 3, i % 3 + 1]

static func title(index: int, english: bool = false) -> String:
	var i: int = clampi(index,0,IDS.size()-1)
	return number(i) + " " + (TITLES_EN if english else TITLES_ZH)[i]

static func goal(index: int, english: bool = false) -> String:
	var i := clampi(index, 0, IDS.size() - 1)
	if not english: return GOALS_ZH[i]
	match IDS[i]:
		"P3_check":
			return "Learn from “ABAC · stable history, rare exceptions”. Practice on a related passage, then freeze the rules and check another. Which exceptions still trip up the rules? Select a revealed mismatch to see the context behind the guess."
		"G3_keep":
			return "At the end of your journey, choose a signal you want to keep. Give it a name and save it. You can revisit a saved work or use its recipe to make another. The original stays yours."
	return GOALS_EN[i]

static func workbench_goal(index: int, english: bool = false) -> String:
	return (WORKBENCH_GOALS_EN if english else WORKBENCH_GOALS_ZH)[clampi(index,0,IDS.size()-1)]

static func sample(index: int) -> Array:
	if index == 5:
		var material: Array = []
		for i: int in 48: material.append([0,1,0,2][i % 4])
		material[31] = 3
		return material
	var motif: Array = [[0,1,0,2],[0,1,0,3],[0,1,2,3],[0,0,1,1],[0,2,0,3]][clampi(index,0,4)]
	var result: Array = []
	for i: int in 24: result.append(motif[i % motif.size()])
	return result

static func source(kind: int) -> Array:
	var result: Array = []
	var count: int = 12 if kind == 2 else 1536
	var state: int = 731
	for i: int in count:
		state = (state * 48271) % 2147483647
		result.append((state % 4) if kind == 1 else [0,1,0,2][i % 4])
	if kind == 0:
		for i: int in [31,87,171,289]: result[i] = 3
	return result

static func symbols(values: Array) -> String:
	var parts := PackedStringArray()
	for value: Variant in values: parts.append(["A","B","C","D"][clampi(int(value),0,3)])
	return " ".join(parts)

static func parse_symbols(text: String) -> Dictionary:
	var result: Array = []
	for token: String in text.to_upper().replace(","," ").replace("\n"," ").split(" ",false):
		if not token in ["A","B","C","D","0","1","2","3"]:
			return {"ok":false,"error":"A B C D / 0 1 2 3"}
		result.append(["A","B","C","D"].find(token) if token in ["A","B","C","D"] else int(token))
	if result.size() > 96: return {"ok":false,"error":"max 96"}
	return {"ok":true,"symbols":result}
