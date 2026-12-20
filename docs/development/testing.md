## 隔离验证与构建副本

`scripts/verify-project.py` 只带入回归使用的历史资料
`docs/verification/20261021-narrative/task-mapping.csv`。新回归若读取其他历史资料，
应把必要输入放入测试夹具或在脚本中列出明确路径。
`scripts/build-free-candidate.py` 的导出副本跳过历史验证目录，离线同伴试玩
仍带入随包分发的截图。验证和构建日志保存在各自 `.godot` 运行目录。

## 2026-12-20 双语全旅程和故障恢复

用 Godot 4.7.1，从仓库根目录运行。每次 `verify-project.py` 都会显示隔离目录。以下 `QA` 指该目录中的 `project`。三个跨进程检查依次使用同一份已导入的隔离工程，各自写入专用测试档。

```sh
python3 scripts/verify-project.py --godot "$GODOT" \
  --suite test_global_save --suite test_global_save_conflicts \
  --suite test_save_signature_migration --suite test_creation_work_focus \
  --suite test_lab_music_handoff --suite test_room_av_journey \
  --suite test_room_av_journey_revisit --suite test_journey_journal
python3 scripts/verify-save-restart.py --godot "$GODOT" --project "$QA"
python3 scripts/verify-chapter-workspace-restart.py --godot "$GODOT" --project "$QA"
python3 scripts/verify-creation-restart.py --godot "$GODOT" --project "$QA"
```

`test_room_av_journey` 在 Test 中按中文、英文各走一遍 60 个入口。独立交叉核对可另复制已导入的 QA 工程，在副本 `project.godot` 的 `[game]` 下指定 `edition="test"`。保留自定义用户目录开关，给每次运行指定未使用的 `VonNeumannBottleneckChecks/<run>/<suite>` 目录。保留验证脚本带入的任务清单。例子中的 `QA_TEST` 是此副本的路径。

```sh
"$GODOT" --headless --path "$QA_TEST" --script res://scripts/verify-journey-entries.gd -- --locale=zh_CN
```

英文改用 `--locale=en`，单独排查可加 `--start=1 --count=6`。索引从 1 开始。脚本通过地图进入和离开任务，核对场景、任务卡、返回定位及受保护存档。它不解锁关卡。作品墙首访用 `test_journey_journal` 的真实房间入口检查，直接发送 `works_requested` 没有墙面来源信息。

在不同空白隔离档下用图形窗口运行 `test_full_journey_narrative.gd -- --full-journey-capture` 和 `test_locality_chapter_ui.gd -- --locality-outcome-capture`。第六章可在前者追加 `--service-context-capture`。用 `test_lab_music_handoff.gd` 检查实际声部创建和停止。无头模式只验证调度。焦点信号测试不覆盖操作系统休眠或真人试听。

## Product edition and final presentation checks · 2026-11-16

Run `test_product_editions`, `test_final_product_presentation` and
`test_layout_strategy_edition` with existing mode/terminal/immersive-room,
Creation session, candidate persistence and scheduling pending-input suites.
The presentation suite saves raw bilingual 1280×720 / 1600×900 / 1280×800 images
under the isolated project's `.godot/final-product-previews` when run with a renderer.
It uses an empty isolated profile, never fabricated player works.

`python3 scripts/test-candidate-packaging.py` covers both editions and legacy build
modes with a mocked exporter. Actual delivery additionally requires
`check-edition-delivery.py GAME_DIRECTORY TEST_DIRECTORY`, native resource checks,
and `verify-mac-candidate.py --app APP` against each unchanged exported Mac binary.
The malicious developer arguments in that probe must remain inert. Profile/entrance
checks are distinct from real human completion and native Windows acceptance.

## Continuous chapter operation loops — 2026-11-13

Run `test_core_chapter_operation_loop`, `test_candidate_shelf_return_loop`,
`test_creation_comparison_check_loop` and `test_layout_scoreboard_operation_loop`
for representative Ch1/2, Ch5/6 return, C2/C3/P2/P3, and formal Ch4 ranking input.
Each requires isolated Test data; measurements must be earned through actual Run,
not injected records. Final loop counts guard against early coroutine exit.
Embedded ranking windows receive parent-viewport coordinates; native windows use
their own window id. Do not bypass hover or target identity assertions.

GPU runs require `--capture-size=1280x720` plus `--recovery-capture` for shelf and
Creation, `--core-operation-capture` for Ch1/2/CPU, or
`--layout-score-operation-capture` for Ch4. Stabilize actual pixels before input,
never resize saved images; shelf capture uses actual wheel scrolling and verifies
saved-name/Copy bounds. The CPU probe separately preserves1600×900 design scaling.
[Final receipt](../verification/20261113-chapter-operation-loops/README.md) explains
fixtures, inherited reveal helpers, driver failures and all evidence boundaries.

## Circuit framing and creation continuation — 2026-11-13

Run `test_circuit_focus_visibility` with hardware foundations/prologue UI,
workspace entry, history context and drag Escape suites. Real title minimizing,
edge dragging and Home/Shift-Home must keep focus inside the graph without
changing board, evidence, history or window geometry. The fixture wires a CPU
reference and performs Debug; it is not novice circuit construction.
`--circuit-focus-capture` saves four bilingual1280×720/960×640 raw frames.

Run `test_creation_continue_guidance` with Creation workbench, choice completion,
pending learning, navigation/save/profile/draft undo/lab return/work focus and
future/RAW readonly/evidence identity checks. Keep with a blank name must reveal
and focus its real scroll field; type directly without helper scrolling. Check
Continue/Fork→Generate→Keep, protected parent works, ordinary kept reopen and
untouched/edited child draft reopen. Preparation uses a real learned model and
actual restore/prediction authorization, with controller calls for setup.
`--recovery-capture` saves six bilingual1280×720 frames; native window sizing must
settle for five actual frames. No resizing substitutes for that check.

[The receipt](../verification/20261113-creation-and-circuit-focus/README.md) records
negative controls, native Mac English Test-mode paths and the unchanged format's
repeated-identical-fork ambiguity. These scopes do not imply full novice acceptance.

## Comparison controls and Chapter2 navigation — 2026-11-13

Run `test_layout_strategy_comparison_controls` alongside scheduling notebook,
explanation, pending-exit, challenge, structures, UI, session and workspace suites.
Verify the one existing goal-control set is usable beside recent runs and kept
plans, but hidden for evidence/public reading. Editing goals must immediately
update the visible rank table without running simulation, changing the draft or
changing independent challenge targets. Read-only inspection and language rebuild
preserve unfinished numeric text/selection; explicit Run still commits once.
`--layout-strategy-capture` records bilingual Compare/Notebook at1280×720/960×640.

Run `test_locality_header_navigation` with Locality UI and direct navigation.
It covers every task, both languages,1280→960→1600→1280 windows, long statuses,
actual pointer hit tests, Settings, map/task return and Laboratory. Raw invalid
program drafts stay separate from applied source, and Game state stays unchanged.
`--locality-header-capture` produces four actual1280×720/960×640 frames. The test
corrects an earlier visual misread; current Chapter2 header runtime needs no fix.
These are viewport/GPU checks, not native OS or novice acceptance.

## Modal results and pending examples — 2026-11-13

Run `test_system_modal_result_boundaries` with System UI, Settings input,
trace-source binding, cost evidence, baseline continuity and simulation suites.
Use actual viewport keys with non-text focus in the handbook and completion
panel; held pan must stop too. Actual official measurements must disappear from
current Test/Profiler/playback after Apply or topology Undo/Redo, while historical
receipts, unapplied draft text, positions and wire colors retain their evidence.
`--system-boundary-capture` captures both languages on an isolated GPU profile.

Run `test_creation_pending_example_input` with sample editing, draft resume/Undo,
keyboard focus, save input, laboratory return, pending learning and language navigation.
Actual Journey clicks protect legal/invalid unadded example text. Escape is tested
from the Save draft button: the first Escape inside a LineEdit can be consumed by
that editor. Cancel restores text/focus; explicit discard chains through existing
sample/Initial/dirty guards. Test same/different sample selection and rebinding an
unchanged editor after the sample collection changes. Add/Replace remain explicit.
`--recovery-capture` saves bilingual main and separate real dialog viewports.
Both new capture drivers require five consecutive actual1280×720 main images;
dialog captures match the actual Window size. Neither check establishes native or
novice acceptance. See [the receipt](../verification/20261113-modal-and-example-boundaries/README.md).

## Reference, iteration and investigation context — 2026-11-13

Run `test_overlap_instruction_reference` with Overlap UI/player-input/simulation.
Check six tasks in both languages, actual edits/Run and expanded experiment notes;
reference text must equal the existing published commands, with14/19px typography.
`--overlap-reference-capture` emits12 raw1280x720 frames.

Run `test_layout_iteration_flow` with Layout UI/preview/recipe-source, editing
continuity, navigation, scoreboard and challenge-controller suites. Require tools
beside results, actual menu edit and Run, exact full Trace parity, historical map
binding after stale preview/close, fixed visible Continue, localized minimum widths
and close/minimized toolbar recovery. `--layout-iteration-capture` emits6 frames.

Run `test_prediction_investigation_context` and `test_prediction_evidence_space`
with Prediction slice/source/navigation/player-input/presentation and shared language
navigation. Verify exact observed prefixes, no future metrics, independent rules,
no resurrection after explicit reset/edit, immutable foreign-history sources and
inactive-only departure guards. The reading suite uses actual row selection and
wheel scrolling; presentation must cover both initial and four-line earned states.
GPU flags: `--prediction-context-capture` and `--prediction-evidence-capture`.
All captures require actual stable1280x720 pixels and an isolated profile.
These checks do not establish native or novice acceptance. See
[the complete receipt](../verification/20261113-context-and-reference/README.md).

## Split constraints, encoding menus and covered instruments — 2026-11-13

Run `test_representation_split_input` with Region player-input, presentation,
edit-context and session suites, plus `test_candidate_disabled_focus`. Verify that
range changes never split automatically, multi-digit input is preserved until
Enter/focus loss, and typing40 then clicking Split without Enter creates exactly
one edit at40. Retain Tab/Enter, Undo/Redo, task/language context, single-byte and
eight-block reasons. `--representation-split-capture` records bilingual controls.

Run `test_service_encoding_choice` with Service player-input, plan, session,
undo-context, design-shelf, split-action and journey-input suites. Test actual mouse
opening and row selection, keyboard selection/reselection, Space/Enter opening,
Escape cancellation, same-value Redo preservation and language/multiselect context.
The menu must open on release near the bottom edge: opening on press can let that
same release select the newly overlapping first row. Use actual popup geometry;
keyboard focus is not an oracle for mouse hover. `--service-encoding-capture`
saves root frames and the separate real PopupMenu viewport, without compositing.

`test_chapter_instrument_recall` uses real viewport clicks in Ch1/Ch2 and both
locales: create legal overlapping tool rectangles, recall Test Bench once, preserve
geometry/state, close it on the next unobscured toggle, and actually Run. Ch2's
third toolbar tool is Program; Notebook has no separate toolbar entry. Require all
four loops to finish, not merely an emitted PASS after script errors.
Use `--instrument-recall-capture` for covered/recalled pairs.

All GPU commands additionally require `--capture-size=1280x720` and an isolated
profile. Check actual stable rendered pixels after native window transitions.
These scripted inputs do not replace OS-native or newcomer acceptance. See the
[complete evidence](../verification/20261113-selection-controls/README.md).

## Official playback, pending names and learning guidance - 2026-11-13

Run `test_hardware_official_playback_controls` with Hardware failure/history,
prologue, settings, modal and seal-navigation suites. It sends actual viewport F5,
checks modifier/text/modal isolation, and compares all rendered case rows, complete
reports, state and ALU outcomes between normal per-case completion and explicit
Show all results. Include passing/failing HalfAdder, RAM and ALU, cancellation and
same-frame restart; simulation and sealing authority must remain unchanged.

Run `test_layout_editing_continuity` with Layout UI, named-preservation, challenge
and recipe-source suites. Pending names, caret and selection survive rebuilds;
other controls retain focus. Edits, Undo/Redo, Run and A/B inspection cannot save
the name implicitly; explicit successful save and task changes clear it.

Run `test_creation_pending_learning_guidance` with CPG connection, draft-resume,
keyboard, future-workbench, workbench and ending suites. Compare draft learning
inputs against frozen rules, protect old evidence and still-valid unsaved outputs,
then exercise explicit Learn, return to G2, Keep and saved-work closure. Editing
that already invalidates a generation must not resurrect it.

GPU flags on an imported isolated QA project: `--capture-size=1280x720
--official-playback-capture --locale=zh_CN` (also `en`) for Hardware;
`--capture-size=1280x720 --pending-learning-capture` for both Creation locales.
Fixtures wait for stable actual native window pixels and natural opening expiry,
never resize captured images or suppress the narrative layer. Inspect full logs
and pixels. See [the milestone receipt](../verification/20261113-interaction-simplicity/README.md).
These checks do not close the whole-chapter interaction goal or native acceptance.

## Naming overlays, preserved designs and pending exit input — 2026-11-13

Run `test_hardware_workbench_modal_input` with Hardware settings/history/workspace
and sealing suites. It opens New/Duplicate through menu callbacks, sends viewport
Ctrl/Meta shortcuts with non-text dialog focus, cancels with Escape, then explicitly
focuses the graph to check restored Undo/Redo. Enter still submits the name.
`test_hardware_drag_escape` presses and moves an actual component, sends Escape
while held, then verifies no navigation or continued movement, exactly one
undoable move, and ordinary map navigation on a later Escape.

Run `test_layout_named_preservation` with Layout UI/navigation/scoreboard and global
save tests. Different recipes must not replace a named copy; identical normalized
retries still request persistence, including Game/Test isolation. Ordinary tools
must explain rejection while retaining the entered name and editable draft.

Run `test_layout_strategy_pending_exit` with notebook/challenge UI and workspace
suites. A fresh workspace receives actual unsubmitted numeric text, then an OS-close
notification; the existing editor commit must happen before the loss decision.
Cancel restores focus; Save and exit must persist the visible value without running
simulation. Its overridden quit callback counts departures instead of closing QA.

Run the new suites against the old runtime as negative controls and with a renderer
in the imported isolated QA project. These are controller/viewport checks, separate
from native OS input and exported-package acceptance.

## Hardware history and Debug-data comparisons — 2026-11-12

Run `test_hardware_history_context` with Hardware foundations/prologue/failure,
workspace/seal navigation and settings-input suites. Exercise CPU Undo/Redo and
clear-all, tutorial current guidance without granting action flags, real RAM Debug
observations, successful versus rejected edits, movement, empty clear and Undo.
Invalidating a topology clears stale output text but preserves committed storage.
Use the old runtime as a negative control. The test requires an isolated profile.

Run `test_locality_trace_presentation` alongside Chapter2 progression, best restore,
restored baseline and deterministic simulation: two actual Debug runs with changed
data must expose a changed condition; repeated identical values must not invent one.
Keep the formal Debug-versus-official comparison boundary.

GPU command: `--script res://tests/test_hardware_history_context.gd -- --locale=zh_CN
--history-capture --capture-size=1280x720` on an imported isolated project (also `en`).
`--capture-size` is required: normal macOS minimum-window handling otherwise changes
raw capture dimensions. Inspect real pixels, including the Debug output after clear.
Use existing Chapter4 scoreboard/challenge controller suites and both restart helpers
for the broader player-loop check. See [the receipt](../verification/20261112-reliability/README.md).

## Region cold-client reuse — 2026-11-05

Run `test_representation_region_clients` on both the independently frozen
reference and candidate. Its40 combinations execute162 independent Base
services, retaining the full typed Trace oracle and explicit mutation checks.
Cover clients1/2/4/8, both preparation modes, empty requests, cache0/undersized
cache and zero latency. String and StringName dictionary keys are intentionally
distinct in the complete Snapshot; preserve the actual key type in oracles.
Keep Region/rejection, Base plan/cache, session/support/journey, workbench
presentation and snapshot suites in the isolated verifier.

The workload benchmark adds eight complete Region client-sweep cases alongside
the32-trace compatibility workflow, four existing online traces, unchanged
Base control and corrected rejection diagnostic. Use identical fixed counts
and seven samples on both sides, and seal actual process logs before strict
comparison. Full events, costs, results and22 existing goal decisions remain
exact. Report client1 and Base controls separately, including slower samples.

`scripts/benchmarks/computation/region_profile.gd` is a separate diagnostic.
It times N actual Base services and client evidence construction from a
precomputed immutable Base result, then compares complete evidence against
the actual Region suffix with its real preparation offset. Base includes its
own Trace work and retains all N results per invocation; these component
timings are not additive attribution, heap measurements or public API ratios.
Preserve original outputs, source identities, failure status and complete logs.

Run `test_representation_workbench_presentation` with a renderer and
`-- --workbench-capture --capture-size=1280x720` in the final QA project,
then inspect its bilingual raw frames. The scripted capture selects tasks3/4;
it does not replace the complete headless matrix or native OS interaction.
Follow with ordinary isolated startup. See the
[Round12 receipt](../verification/20261105-region-client-reuse/README.md).

## Region preparation rejection — 2026-11-05

Run `test_representation_region_rejections` through `scripts/verify-project.py`
alongside `test_representation_region`, `test_representation_session`,
`test_candidate_supports`, `test_candidate_journey_review` and
`test_representation_workbench_presentation`. Keep profiles isolated.

First run the new pure regression on the frozen old runtime. It must reach the
actual Base-successful preparation branch and detect residual costs/output,
not pass because another validator rejected the fixture. Test malformed floats
directly in GDScript; the benchmark's existing JSON integer restoration cannot
establish that API type boundary. Preserve Base error precedence, including a
late scratch failure with already accumulated first-block storage.

The workload adapter's `representation_region_compatibility` retains all eight
authored orders, four plans per task,32 complete original Trace objects and20
actual `meets()` outcomes. Compare its full typed result and the existing
`representation_online_clients` corpus against the same frozen runtime.
Run `workload_rejections` separately: its Region member intentionally changes,
while all siblings must remain exact. A failed reference diagnostic cannot
support an accepted equal-work timing ratio.

This pure model correction does not require a new host UI or diagnostic preset.
Headless workbench checks do not establish GPU/native input, Windows or export
acceptance. See the [Round11 receipt](../verification/20261105-region-rejection-evidence/README.md).

## Circuit failure continuation — 2026-11-05

Run `test_prologue_failure_recovery` and `test_hardware_failure_recovery`
through `scripts/verify-project.py`, alongside circuit/prologue simulation,
continuation, Hardware foundations/prologue/workspace/seal-navigation,
content registry, GlobalSave, localization and the complete snapshot suite.
Use a frozen old runtime to show the new assertions detect carry poisoning.
An intentional expected-answer mismatch must still commit electrically valid
storage, and a post-commit electrical failure must not silently roll it back.
Preserve raw/sealed latch memory and complete retained failed observations.

The Hardware fixture loads its actual scene after autoload initialization;
an eager `HardwareFoundations` script-class annotation in a `--script` test
can compile the host before its autoload identifiers exist. Keep that fixture
failure distinct from a runtime defect. The test uses only an isolated Test
instance and checks ordinary Game/progression/workbench protection.

```sh
<Godot-4.7.1> --path <isolated-project> --windowed --resolution 1280x720 \
  --script res://tests/test_hardware_failure_recovery.gd -- \
  --locale=zh_CN --hardware-recovery-capture --capture-size=1280x720
```

Repeat with `--locale=en`. Inspect actual raw frames as well as assertions.
Pause a real WRITE before its boundary, then fail a later Debug: component
captions must be initialized from that failed report's real incoming storage.
For corrected live preview, advance the first real source wave before expecting
source pixels to show the new input. Input preview and Step must not execute a
new storage boundary. Full successful corpus parity and explicitly scoped
failure/recovery differences are separate gates. Details and retained failed
attempts are in the [Round10 receipt](../verification/20261105-circuit-failure-recovery/README.md).

## Internal computation parity and timings — 2026-11-05

Use the [computation harness](../../scripts/benchmarks/computation/README.md)
with a frozen reference runtime, identical harness files, pinned engine and
isolated profiles. Keep complete typed snapshots, original JSON/logs, actual
commands/returncodes and fixed iteration counts. Seal process evidence before
comparison; an engine exit0 or printed PASS can coexist with nested script
errors. Plain and gzip receipt readers reject duplicate fields. Full value
parity must pass before timing ratios are accepted; semantic validators
independently require the intended operation to succeed.

Run `test_creation_computation_kernel` and `test_computation_snapshot` with
the existing Creation contract/state/cost/provenance/preparation/comparison/
prediction/memory/choice/save/Undo/UI suites. Kernel tests supplement the
independent frozen old/new evidence; two callers sharing the same new helper
cannot serve as the independent compatibility oracle.

Run `test_creation_playable_loop` and `test_creation_workbench` with GPU in
fresh QA profiles. The fixture must explicitly open the cost ledger after
Learn selects causal details, and open Works / recipes before saved-work
actions. Its press helper checks visible/enabled availability and counts every
activation through the complete viewport mouse down/up and settling interval,
then disconnects and requires exactly one. A one-shot listener cannot detect
duplicate activation. Do not silently emit a
hidden action's signal to claim a rendered interaction pass. Fail promptly
instead of indexing missing results after an earlier assertion.

Round9's accepted35 scenarios exclude the known failed prologue recovery
scenario. Keep that validator strict and archive its unchanged complete
failure separately; matching failures do not establish recovery correctness.
The reference/candidate corpus, initial harness failures, final checks, GPU
diagnosis, source binding and measured ranges are in the
[Round9 receipt](../verification/20261105-computation-kernels/README.md).
No source/GPU check establishes native input, Windows or exported acceptance.

## Measured comparison explanation — 2026-11-05

Run `test_layout_strategy_explanation` and
`test_layout_strategy_explanation_ui` with the isolated verifier, alongside
Session/model/structures/goals/workspace/challenges, the existing UI suites,
frozen catalog parity and formal legacy parity. The pure suite uses actual
model outputs, including the58-cycle/44B tradeoff, copy-layout differences,
overlapping batch response intervals and sparse out-of-order completions.
It reconciles phases, RAM read/write bytes and read lookup/hit/miss counts;
`requests` includes writes and must not be used as the read denominator.

Malformed-event fixtures need an untyped parsed event array: the actual
`Array[Dictionary]` rejects a String before the reducer sees it. For NaN/Infinity
rejection fixtures, compare `var_to_bytes()` snapshots to check non-mutation;
`JSON.stringify()` replaces those values and emits an unrelated warning.

```sh
<Godot-4.7.1> --path <isolated-project> --windowed --resolution 1280x720 \
  --script res://tests/test_layout_strategy_explanation_ui.gd \
  -- --capture-size=1280x720 --layout-explanation-capture
```

The UI fixture covers both locales and1280×720/960×640, selected/baseline source
identity and original event indexes, current-goal context, failed raw evidence,
locale/modal transitions and unchanged Session/Notebook/target/file snapshots.
Wait for SpinBox's deferred focus refresh before typing; assert the intended
number is visibly pending over a different committed value before clicking
Explain. Inspection must preserve it; a later explicit Run must apply it once.
Check actual raw pixels as well as saved-image sizes. Scripted input does not
establish native interaction or human understanding of the tradeoff.

The empty legacy-target UI path logs pre/post-click modal, button and viewport
state and asserts a visible created Window before dereferencing it. An earlier
GPU invocation raised a script error yet later printed PASS from the outer
runner. Always read diagnostics and the process result; that PASS line was not
acceptance. Two guarded GPU reruns passed without reproducing the first click
failure, whose exact cause remains unconfirmed in the Round8 receipt.

## Structural workloads and versioned copies — 2026-11-05

Use the isolated verifier for `test_layout_strategy_structures`,
`test_layout_strategy_catalog_parity`, `test_layout_strategy_store_upgrade`,
`test_layout_strategy_upgrade` and `test_layout_strategy_structures_ui`, alongside
the existing model/goal/session/store/controller/UI and formal legacy gates.
The catalog fixture was captured from unchanged e1e27db before extension:
four complete tasks,56 measurements/full Traces,112 canonical-code outcomes,
and actual canonical v1 file strings. Never regenerate its expectations from
the implementation under test. Parsed JSON numbers need semantic comparison;
canonical-byte assertions use the strict normalized integer representation.

The new model suite checks distinct task IDs, actual outputs and costs, serial
response causality, repeat/JSON full Trace, objective reversal and physical
layout effects. The upgrade suites cover strict frozen four-ID v1 versus six-ID
v2, missing/valid/protected precedence, independent pending copies, exact bounds,
source/destination changes and leases, first unchanged/empty copy, failures and
recovery. Valid empty-map fixtures must use sorted canonical JSON; an unsorted
object is intentionally protected and cannot establish successful migration.

```sh
<Godot-4.7.1> --path <isolated-project> --windowed --resolution 1280x720 \
  --script res://tests/test_layout_strategy_structures_ui.gd \
  -- --capture-size=1280x720 --layout-structures-capture
```

The fixture tests both locales and root1280×720/960×640, popup720×540,
contextual starters, actual ranking reversal, independent new-condition state,
retained invalid drafts and explicit repair/Undo, and independent old-copy exit
saves. Check raw saved-image dimensions and inspect the actual pixels.

`tests/recovery/layout_structure_process_probe.gd` runs against both the frozen
v1 runtime and current v2 runtime in a fresh named profile. Verify old runtime
source bytes against its commit first. Exercise the old target source lease and
new Notebook destination lease in actual owned processes, refuse live recovery,
deliberately stop only the identified holders, explicitly recover without saving,
then commit changed input and reopen. A lease holder must create its isolated
parent directory without writing a payload. Old-runtime rollback must read
unchanged v1, continue editing that history, and leave existing v2 authoritative
on the next upgrade. This is cooperative local protection; deliberate SIGKILL
is not graceful exit or power-loss durability. Keep all initial failure logs.

## Replayable scheduling challenges — 2026-11-04

Alongside the notebook/model/legacy gates, run
`test_layout_strategy_challenge_code`, `test_layout_strategy_challenge_store`,
`test_layout_strategy_challenges` and `test_layout_strategy_challenge_ui`
through the isolated Godot4.7.1 verifier. They cover bounded canonical transport,
real local replay and full Trace identity, immutable goal limits, supported stale
codes, protected independent storage, exact pending replacement/removal retry,
and draft/Undo/selection/Notebook preservation. New keys in strict String-key
fixture dictionaries must use bracketed String assignment; dot assignment can
insert StringName keys that correctly fail the schema.

For rendered checks:

```sh
<Godot-4.7.1> --path <isolated-project> --windowed --resolution 1280x720 \
  --script res://tests/test_layout_strategy_challenge_ui.gd \
  -- --capture-size=1280x720 --layout-challenge-capture
```

The fixture uses root-viewport mouse input and actual Window focus/Enter events
for popup actions. Synthetic popup mouse down/up reached Button GUI input without
activating it in the observed route; this is not native mouse acceptance.
Wait for SpinBox's deferred focus refresh before inserting pending numeric text,
then test Cmd/Ctrl+Enter with both Return and keypad Enter through viewport events.
Expression/clamp/invalid-text cases use installed `SpinBox.apply()`; plain Enter
keeps editing. Capture both editable import and selected read-only share text,
in both locales and at the declared window minimum, and inspect raw pixels.

`tests/recovery/layout_challenge_process_probe.gd` checks actual seed/reopen,
live target-lease contention, independently changed Notebook saving, controlled
owned-writer termination, explicit recovery, a changed target write and another
fresh reopen. A separate profile must inherit neither file. Retain the original
failed logs and distinguish a deliberately killed holder from normal exits.
The target file is independent from Notebook v1 and formal progress. See the
[sixth-round receipt](../verification/20261104-layout-replay-challenges/README.md).

## Retained experiment notebook — 2026-11-04

Alongside the model/session/legacy/UI gates below, run
`test_layout_strategy_goals`, `test_layout_strategy_notebook_store`,
`test_layout_strategy_workspace` and `test_layout_strategy_notebook_ui` through
the isolated verifier. Goals test inclusive boundaries, unavailable responses,
wrong conditions and objective ties. Store checks bounded canonical nested
inputs, stale/unknown/UTF-8 protection, real write/replace failures, external
changes, cooperative leases and retry. Workspace checks selected evidence versus
draft, retained recipes beyond transient history, startup reconstruction and
proposed versus committed state. All fixtures use isolated profiles.

For the notebook GPU fixture:

```sh
<Godot-4.7.1> --path <isolated-project> --windowed --resolution 1280x720 \
  --script res://tests/test_layout_strategy_notebook_ui.gd \
  -- --capture-size=1280x720 --layout-notebook-capture
python3 tests/test_layout_strategy_runner.py -v
```

The UI fixture checks both locales at1280×720/960×640, selection/restore,
goal ranking, name TextEdit Undo, saved/dirty labels, explicit-save failure and
exit/focus guards. Python runner tests mock the engine and verify routing; they
do not replace actual import/startup. A normal resumable experiment launch is:

```sh
python3 scripts/run-experiment.py layout_strategy \
  --godot <Godot-4.7.1> --profile my-notebook
```

The named profile is `VonNeumannBottleneckChecks/layout_strategy/<name>`, set
before autoloads. The notebook stores only inputs; remeasure kept plans after
reopen. Real process acceptance uses
`tests/recovery/layout_notebook_process_probe.gd` in a dedicated QA profile:
seed/reopen, hold a live lease, reject contention, stop only that owned test
process, explicitly recover, **change persisted input**, save and reopen again.
An unchanged no-op save cannot establish successful post-recovery writing.
The fifth-round receipt archives its exact orchestration and logs; its deliberate
SIGKILL is not graceful-exit acceptance. Another profile must remain separate.
Do not use a player's ordinary notebook for recovery tests.

When constructing a stale-writer fixture, actually change disk contents; returning
to the exact observed bytes correctly passes a digest check. Normalize parsed
JSON recipes before comparing with typed GDScript arrays/integers. Preserve
failed logs and first captures rather than silently replacing them.
See the [notebook receipt](../verification/20261104-layout-notebook/README.md).
Its scripted GPU and real process checks do not establish native UI or exports.

## Independent scheduling experiment — 2026-11-04

Use pinned Godot4.7.1 and the isolated verifier for
`test_layout_strategy_model`, `test_layout_strategy_session`,
`test_layout_strategy_legacy` and `test_layout_strategy_ui`. The model test checks
real output/memory accounting, job0 response timing, sparse and duplicate inputs,
serial causality, failures, model identities and repeat/JSON determinism. The
legacy gate compares141 frozen designs across282 official cases, including
complete canonical Trace, outputs, metrics, identity and eligibility.
Keep original layout, scoreboard, challenge, settings, save and locale regressions
alongside the experiment. None of these fixtures belong in player data.

For GPU assertions and raw bilingual frames in a copied project with a fresh QA
user directory:

```sh
<Godot-4.7.1> --path <isolated-project> --windowed --resolution 1280x720 \
  --script res://tests/test_layout_strategy_ui.gd \
  -- --capture-size=1280x720 --layout-strategy-capture
```

Start windowed and resize after scene creation. Windowed flags alone did not
prevent the observed macOS capture-size drift. The fixture requires repeated
matching actual image sizes and checks every saved image's
dimensions at1280×720 or960×640; a requested size or a filename alone is not
evidence. It exercises real model runs, history keyboard selection, explicit
baseline/restore, draft and text Undo, workload/locale preservation, stale
measurement labels, F8/F10 modal focus and exit protection. Selection must not
delete its own emitting TreeItem. Settings-language rebuild must restore focus
to a visible exit guard before its underlying editor.

Normal native play uses `scripts/run-experiment.py layout_strategy --godot ...`
or a prepared QA copy whose main scene is the lab. Do not pass `--capture*`
for normal Settings/persistence acceptance: those arguments disable campaign
writes and can produce the existing write-disabled dialog after a language
change. Native observation and scripted GPU assertions have separate evidence
boundaries. Recent history/Undo/baselines remain transient; the later notebook
explicitly retains input recipes/goals/drafts. Neither can award official progress.
The finite strategy grid is research evidence, not a global-optimum test.
See the [receipt](../verification/20261104-layout-scheduling/README.md) and
[experimental rules](../../experiments/layout_strategy/README.md).

## Portable measured challenges — 2026-11-04

Run `test_layout_challenge_code`, `test_layout_challenge_store`,
`test_layout_challenge_window` and `test_layout_challenge_controller` using
`scripts/verify-project.py` with pinned Godot4.7.1. Keep the existing scoreboard,
scoreboard UI, layout simulation/navigation/recipe-sources/trace-storage/UI,
chapter settings, GlobalSave and localization checks alongside them.

The codec tests compare actual all-case metrics and Trace identities for all six
tasks and three objectives, reject claimed scores/unknown fields/duplicates and
invalid nested recipes, and separate stale decode from current inspection. Store
tests use actual temporary-open and OS-rename failures, full-file nested
protection, unseen file changes, restart/byte equality and Game/Test isolation.
No target file is progression evidence.

Controller tests preserve existing draft and both edit stacks through share,
preview and pin; only explicit restore edits. They exercise retained real wins,
ties and original-target failures, stale mode guards, supported stale code,
exact-code Keep target retry despite a different table sort, and revisits after
failed replacement/first save. Normalize intentional stale fixtures through
decode first; parsed JSON floats must not accidentally turn a stale fixture into
a noncanonical malformed one.

For real GPU execution in a copied project with a fresh QA user directory:

```sh
<Godot-4.7.1> --path <isolated-project> \
  --script res://tests/test_layout_challenge_window.gd \
  -- --capture-size=1280x720 --layout-challenge-capture
<Godot-4.7.1> --path <isolated-project> \
  --script res://tests/test_layout_challenge_controller.gd \
  -- --capture-size=1280x720 --layout-challenge-capture
```

Window checks include zh/en, actual760×420 minimum, maximum code/title, viewport
Tab/Enter/Escape and built-in TextEdit Undo. Use TextEdit insertion to model an
edit; assigning `.text` does not emit its editing signal. GPU checks explicitly
copy/paste and restore the prior clipboard. Controller GPU checks route ordinary
F8 within the focused Window and restore exact editor focus on Escape. These
do not establish native OS input, exported packages or cross-platform behavior.
The bounded model sample is a separate research observation, not a global
optimum or a performance threshold. See the
[receipt](../verification/20261104-portable-challenges/README.md).

## Comparable records and retained experiments — 2026-11-04

Run `test_locality_best_observation`, `test_locality_best_restore`,
`test_personal_record_conditions` and `test_game_record_projection` with
`scripts/verify-project.py` and pinned Godot 4.7.1. Keep chapter workspaces,
GlobalSave, full locality/system UI, personal-record/journal/map, telemetry,
localization and first-increment scoreboard checks alongside them.

The locality tests execute more than 32 distinct slower correct designs after an
early winner, pass through JSON, and compare real rerun metrics and canonical
Trace. They verify task admissibility, stable ties, unchanged bounds, teaching
baselines, Test isolation and a recoverable invalid raw editor draft. The record
suite uses actual models/controllers for selected orders, official-program
qualification, finite metrics and identities, plus real temporary-write/rename
failure and byte-preserving protection for root and nested corruption, unknown
fields, mismatched identities and oversized loaded history. Archive fixture completions
test read-only Game projection; they are not earned-player progression evidence.
Response-context checks use direct local callbacks, never a production endpoint.

For real GPU frames, run the final copied project under a fresh QA user directory:

```sh
<Godot-4.7.1> --path <isolated-project> \
  --script res://tests/test_locality_best_restore.gd -- --capture-size=1280x800 --locality-best-capture
<Godot-4.7.1> --path <isolated-project> \
  --script res://tests/test_game_record_projection.gd -- --capture-size=1280x800 --record-projection-capture
<Godot-4.7.1> --path <isolated-project> \
  --script res://tests/test_journey_journal.gd -- --capture-size=1280x800 --journal-feedback-capture
```

The existing capture flag prevents window-geometry autosave during intentional
test resizes; do not weaken the journal's file-inventory assertion. GPU journal
checks include the actual focused 650×480 review Window, ordinary bilingual
feedback, Tab/Escape and exact focus return. Keep `test_playtest_feedback_ui` and
`test_settings_feedback_layout` alongside popup repairs.

Native mouse/keyboard, exported packages and cross-platform behavior require their
own acceptance and cannot be inferred from headless/GPU scripted assertions.
See the [dated result and raw frames](../verification/20261104-comparable-records/README.md).

## Personal layout rankings and recoverable experiments — 2026-11-04

Run `test_layout_scoreboard`, `test_layout_scoreboard_ui`,
`test_workbench_duplicate`, `test_service_undo_context`,
`test_locality_trace_presentation`, `test_prediction_record_source` and
`test_chapter_settings_input` through `scripts/verify-project.py`.
Keep layout simulation/navigation/recipe/trace, workbench write-failure,
Game/Test, GlobalSave and localization regressions alongside them.

The pure scoreboard suite re-executes every official case, checks deterministic
identity through JSON round trips, ties, invalid/over-space/target-unmet results,
independent A/B recipes and real cycle/traffic/space tradeoffs. Resorting a
measurement snapshot must match full remeasurement. The UI suite covers restore
and Undo, passing/failed/tied personal challenges, both languages, mode isolation,
same-name overwrite refusal, the existing loader and a real temporary-write
obstruction. Its recovery retry uses the actual ranking save action. Fixtures
must remain in isolated QA directories, never player saves.

After the verifier finishes, use its copied project with a fresh QA custom user
directory for GPU execution:

```sh
<Godot-4.7.1> --path <isolated-project> \
  --script res://tests/test_layout_scoreboard_ui.gd -- --layout-score-capture
```

It captures both languages and the mixed-task space/cycle tradeoff. The
[capacity probe](../verification/20261104-gameplay-systems/score-capacity-probe.gd)
measures 26 candidates (24 named plus current/best) and objective-only resorting;
it is an observational benchmark, not a universal latency threshold.
Native mouse input, IME, complete newcomer play and exported packages remain
separate acceptance scopes. See the [dated evidence](../verification/20261104-gameplay-systems/README.md).

## Draft input and process recovery ? 2026-11-04

Run `test_text_input_unicode_clipboard` through `scripts/verify-project.py`.
The verifier discovers top-level `tests/test_*.gd` automatically. GPU execution
also exercises clipboard paste; headless execution skips clipboard assertions.

Run `python -X utf8 tests/test_process_recovery.py --godot <Godot-4.7.1-console>`
separately; Python process probes are not discovered by the GDScript verifier.
It launches `tests/recovery/process_recovery_probe.gd` with fresh isolated profiles
under `.godot/d1b/`, then relaunches each of system lab, chapter 3 and chapter 4
following quit, map/lab departure, window close notification and abrupt kill.
Window close propagates `NOTIFICATION_WM_CLOSE_REQUEST` through the real scene tree
with automatic quit disabled as in normal startup. It does not click the OS title bar.
Edits inside the autosave window before abrupt termination are lost by design;
window close must flush pending drafts. See the [recovery matrix](../verification/20261104-d1-input/README.md).

## Release-readiness continuity — 2026-10-24

Run `test_late_settings_localization`, `test_recovery_settings_language`,
`test_recovery_departure_paths`, `test_tutorial_resume_guidance`,
`test_handbook_branch_order` and `test_half_adder_reseal_progression` through
`scripts/verify-project.py` with pinned Godot 4.7.1. Keep save, mode, settings,
chapter-navigation, handbook and hardware-prologue regressions alongside them.
The recovery fixtures use only isolated QA paths and real temporary-file failure;
they must not be pointed at player saves. The departure test replaces only the
terminal quit call, so actual OS window-close/quit/relaunch needs separate native
acceptance. The HalfAdder suite earns its ordinary Game hardware through official
cases and real sealing timers; reference wires are construction inputs, not
injected rewards. Its lineage check follows the composite CPU source contract.

Run `python scripts/test-candidate-packaging.py` for staged 40/51/60 configuration
and manifest consistency. Its mocked exporter does not establish any OS package's
native behavior. See [current integration evidence and limits](../verification/20261024-dot-integration/README.md).

## Settings input and pending work — 2026-10-23

Run `test_hardware_settings_input`, `test_chapter_settings_input`,
`test_workbench_escape` and `test_creation_sample_editing` with the isolated
verifier. The input suites send viewport keys through real Settings with a
non-text focus target; they cover undo/redo, deletion, held pan, and a Settings
button whose pointer position overlaps an underlying card. After dismissal,
ordinary editing must resume. The departure suite intercepts only final process
exit while executing the real Settings button handler and each workbench's own
unsaved-work guard. The creation suite checks pending sample/initial text before
the valid-draft decision, cancellation focus and unchanged saved bytes.

Run early-chapter UI/input, save/recovery, creation editing/navigation, laboratory
routing and Settings language suites alongside these checks. For optional GPU
replay, use a fresh isolated profile and run the creation sample suite with
`-- --creation-sample-edit-capture`; it saves both languages' pending-initial
dialogs alongside its existing captures. Automated events do not establish
physical keyboard/mouse or full human play-through acceptance.
See the [player-flow verification](../verification/20261023-player-flow/README.md)
for old-runtime failures, final checks, GUI frames and retained diagnostic exits.

## Game/Test mode access — 2026-10-23

For final handoff, also run `test_lab_terminal_routing`, `test_terminal_language_input`,
`test_layout_ui` and `test_layout_navigation`. Layout Escape must close Hint before
leaving even with a native tooltip open, while exclusive dialogs, settings,
feedback and completion retain priority. `test_cinematics` also checks autosave
failure during playback, recovery while already paused, nested rescue export and
protection against exporting over the real save. See the
[final audit](../verification/20261023-final-audit/README.md).

Run `test_mode_access`, `test_hardware_foundations_ui`, `test_system_lab_ui`,
`test_ui`, `test_global_save` and laboratory/settings regressions through the
isolated verifier. Check the actual exported binary as well: `free_candidate`
must allow explicit Game/Test selection while keeping developer capture disabled.
Laboratory settings expose both modes; generic workbench settings do not offer an
unsafe in-place namespace switch. The mode round trip must preserve the Game
signature and must not copy temporary Test components into player rewards.

## Cinematics — 2026-10-23

Run `test_cinematics`, `test_chapter5_cinematic`, `test_hardware_prologue_ui`, `test_first_lesson_input`,
`test_global_save`, `test_offline_feedback`, `test_hub_first_screen`,
`test_lab_terminal_confirmation` and `test_two_worlds` through the isolated verifier.
The cinematic suite requires its isolated QA user directory. It decodes all three real
assets to the engine's natural end, checks existing/backup-only profiles, persistent
history across cache reset and New Game, skip, failed-save recovery and global
shortcuts. Automated startup/completion must not consume `user://cinematics.cfg`.
Headless playback does not establish GPU framing or audible audio synchronization;
native acceptance remains separate. Chapter-five checks execute the real five-plan
acceptance path, including out-of-order completion, failed runs, already completed
support sets, blocked writing and repeated runs. Run Representation session,
closure/navigation and candidate-journey review regressions alongside it.
See [opening/prologue evidence](../verification/20261023-cinematics/README.md)
and [chapter-five evidence](../verification/20261023-chapter5-cinematic/README.md).

## Component runtime refactor — 2026-10-22

Run `test_component_runtime_contracts`, `test_component_visual_geometry`,
`test_component_visual_layout`, `test_component_visual_persistence` and
`test_system_device_visual_state`, alongside hardware UI/prologue/seal navigation,
global-save, signal-width and system UI suites. These check actual ports and
widths, source-bound frozen geometry, external-terminal exclusion, legacy visual
records and trace-driven device states without changing simulation authority.

For comparable real GPU frames, run `scripts/capture-component-refactor.gd` in a
fresh isolated project with an explicitly named QA custom user directory and
`--evidence-dir=ABSOLUTE_PATH --phase=before|after`. It rejects headless rendering
and existing saves. It earns HalfAdders through official cases and timed sealing,
then reloads them with GlobalSave. Only this strictly isolated harness enables
automated disk writes; synthetic catalog boards disable persistence first. Catalog
nodes are visual QA, never player awards. Screenshots and viewport geometry checks
do not establish native mouse/keyboard or newcomer acceptance.

## Overnight candidate — 2026-10-22

Use `test_component_visual_layout`, `test_component_visual_persistence`,
`test_operation_demonstration`, `test_operation_curriculum` and
`test_tree_relation_focus` together with first-lesson input, hardware UI/sealing,
global save, localization, Handbook, narrative, system UI and map regressions.
The fixture-based envelope tests are not proof of player-produced work; the
persistence test uses a valid fixture and the real source re-verification path.
The expanded first-lesson test sends actual viewport input to replay/stop the
illustration, open Settings, and prove the board and earned actions stay intact.
Neither headless checks nor exported SVG previews establish native rendering,
FPS, newcomer comprehension or final visual acceptance.

## Immersive laboratory — 2026-10-21

Run `test_immersive_lab` and `test_lab_terminal_pages` with the isolated verifier, alongside `test_lab_journey`,
`test_lab_terminal_routing`, `test_two_worlds`, `test_hub_first_screen` and
`test_terminal_presentation_polish`. The suites exercise full-screen terminal scaling, physical-pixel rendering, nested feedback and Esc navigation, existing pages, input
blocking/return, real imported geometry, the fixed observation camera and the
24-second globe loop. Headless layout/physics assertions do not establish image
quality, frame rate or native mouse input. The real-display capture helper
`scripts/capture-immersive-lab.gd` refuses dummy rendering. See the
[graphical acceptance](../verification/20261021-immersive-lab/terminal-acceptance.md).

## Unified style and story beats — 2026-10-20

Run `test_unified_style` with the isolated verifier. It instantiates all nine
workbench scenes and checks the shared header frame, chapter naming, Settings,
quit naming and the absence of old map/home labels; it plays a chapter ending
conversation through to the menu, and checks the level opening card never takes
focus or pointer input. Copy quality, pacing and story fit need human review.

## Art pass and two worlds — 2026-10-20

Run `test_two_worlds` with the isolated verifier alongside `test_ui`,
`test_prelaunch_settings`, `test_hub_first_screen` and `test_lab_journey`. It
checks the terminal quit question (Esc, terminal Quit, Settings Quit, Yes/No),
the one-shot arrival handshake, the terminal-world canvas theme, Settings cards
and that the new room objects only name real tasks. The passage animation and
room art need rendered screenshots (`docs/verification/20261020-two-worlds`).

## Yi's text and UI convergence — 2026-10-20

Run `test_yi_typewriter` and `test_ui_convergence` with the isolated verifier,
alongside `test_lab_journey`, `test_hub_first_screen`, `test_hardware_seal_navigation`
and the completion/task-tree suites. The first checks caret placement through
wrapping, explicit breaks, skipping, rereading, reduced motion, hiding and the
16/24/32 asset choice; the second exercises the real terminal, hardware workbench,
completion card, Settings and journey map. Caret rendering quality and timing feel
need real rendered screenshots (see `docs/verification/20261020-ui-yi`); neither
suite is native OS input or newcomer acceptance.

## Night experience candidate — 2026-10-18

Use the isolated verifier for `test_night_narrative`, `test_rule_practice_input`,
`test_instrument_theme`, `test_creation_route_access` and
`test_system_evidence_guidance`, alongside affected existing suites. The rule
input suite uses an explicitly labelled lesson-availability fixture; narrative
checks earn the first tutorial by actual controller actions. Neither is human
or native OS input.

After import, `python scripts/verify-night-render.py --godot <engine> --project
<isolated-project> --suite hub --suite narrative --suite rules --suite route
--suite system --suite theme --suite creation` runs rendered checks serially,
records source/settings identities and copies fresh hashed PNG evidence.
`--suite tutorial` is the older drag/edit controller; its unchanged baseline has
a held-drag ghost assertion failure on this Windows environment, recorded
separately in the night verification entry.

For each committed Windows build, run
`python scripts/verify-night-package.py --candidate <build-directory>`. It checks
the immutable ZIP inventory, extracts the actual ZIP, keeps embedded night
profile settings, redirects APPDATA into private QA, loads actual Home, checks
the introduction/first earned result and records actual rendered frames. The
tester build additionally executes all task entrances, real C→P→G preparation,
protected-work restart/replay and the final-only multi-play feedback ZIP import.
The external controller scene is disclosed; native app input remains separate.

## Offline teammate playtest

Run `test_offline_store`, `test_offline_context`, `test_offline_feedback` and
`test_offline_tester_navigation` through the isolated verifier. The feedback suite
renders Chinese/English at720p with `-- --offline-feedback-capture`. Python CI
includes `scripts/test-offline-playtests.py` for raw preservation, malformed or
unsafe archives, deduplication, large contexts/notes, revisions and session analysis.
See [the offline contract](../architecture/offline-playtest.md) for delivery and
maintainer commands. Actual exported binary screenshots/restart/import and native
keyboard/window input remain separate checks.

## Private feedback maintenance — 2026-10-17

Python CI includes `python server/test_maintenance.py`: actual HTTP delete after a
managed SQLite backup, newest-tombstone restore, report/triage purge, thirty-day
rotation scope, collision preservation and visible incomplete-backup failure.
Run `test_remote_feedback` and `test_prelaunch_settings` with the isolated verifier
for notice renewal and configured privacy-link/keyboard/localization behavior.
The [current receipt](../verification/20261017-feedback-release/README.md) records
full156/156 Windows regression, explicit443 follow-up,720p renderer, fixed offline
EXE native restart and separate actual private HTTPS/VPS acceptance. None proves
public ingress, current Mac input or unfamiliar-player understanding.

The 2026-09-11 settings follow-up added `tests/test_prelaunch_settings.gd`: preference
persistence, audio bus, consent independence, diagnostics whitelist and real 1280×720
settings bounds/focus scrolling. Run in a fresh per-suite QA directory: first-choice
assertions intentionally require no prior acknowledgement. See
[settings evidence](../verification/20260911-prelaunch-settings/README.md).

# Testing

## Hint input — 2026-10-21

Run `test_hint_input` with the isolated verifier and the hardware UI, desktop,
seal navigation, UI convergence and Escape suites. It sends viewport pointer/key
events in both languages: search focus, repeated instrument focus with an explicit
overlap fixture, close/More, three hint tiers and spoiler confirmation, Settings,
name dialog and board restoration. In an imported QA project, run the new suite
without `--headless`, with `-- --hint-input-capture --capture-size=1280x720`, for
rendered captures. These checks do not establish physical keyboard/mouse input.
The [receipt](../verification/20261021-hint-input/README.md) also records the
separate, unreproduced F11 window report.

## Laboratory routing and Escape — 2026-10-20

Run `test_lab_terminal_routing` and `test_workbench_escape` with the isolated
verifier. The first follows Work wall/map → workbench → map → laboratory →
terminal in both languages, checks the advertised first lesson, and verifies
Layout Hint/level/map Escape boundaries. Layout prerequisite access is a test
fixture. The second sends viewport keys through Settings, text focus and the
existing Creation/Representation/Service/Prediction departure guards; it checks
that cancellation preserves drafts and pending sample text. Departure probes
override only the final scene change. These are synthetic viewport checks,
separate from native OS input and exported-package acceptance.

`test_terminal_presentation_polish` covers input-transparent opening-card
dismissal before typing finishes and reduced-motion lab/terminal presentation.
Its slow typewriter timing fixture uses actual bilingual task copy; model, draft
and work snapshots must remain unchanged. In an imported QA project,
`-- --polish-capture --capture-size=1280x720` additionally records rendered views.

## Creative expression — 2026-10-13

Run `test_creation_comparison_view`, `test_creation_work_listening` and affected
workbench/work-focus/exhibition suites with the isolated verifier. Render the
first with `-- --comparison-view-capture`, the second with
`-- --creation-work-listening-capture` in an imported QA copy. These check bilingual
visible count bars, actual frozen rules/source events, immutable work snapshots,
phrase boundaries and optional sound stop/natural-finish behavior. Rendered audio
checks require the real player's `finished` signal; headless only checks symbol
mapping and state. Neither proves native input or subjective listening quality.

## Exported-package feedback — 2026-10-10

Run `test_candidate_feedback`, `test_work_focus_feedback` and
`test_feedback_presentation` with the isolated verifier. The presentation suite's
`-- --feedback-capture` option renders both locales at1280×720. Run the full
regression after shared recorder/transport changes. Python CI additionally runs
`server/test_delivery.py` (real HTTP acknowledgment loss/restart/capacity/write
fault/delete/restore) and `server/test_private_report.py` (ID-linked triage,
historical quarantine, escaped HTML and deletion-safe sidecar).

Build from a committed source with `scripts/build-free-candidate.py`, pinned4.7.1,
matching private official templates, `--second-act-profile CloudPlaytest
--creation-journey --test-batch <immutable-batch>`. Leave the endpoint empty until
the existing approved target is established. A separate Mac acceptance build may
use `--feedback-endpoint http://127.0.0.1:28765 --local-feedback-test`.
Run `scripts/verify-mac-candidate.py --app <app>` and then
`scripts/verify-package-feedback.py --app <localhost-acceptance-app>` sequentially.
The latter executes unchanged exported binary/PCK in three isolated processes:
offline opinion/withdraw/private draft/work save, online reopen/receipt, and
deletion. It verifies one SQLite row, same-ID/task/build private report/triage,
retry deduplication and deletion-wins old-backup restore. QA overrides select only
the synthetic controller scene/profile; endpoint/build/content stay baked in.
Raw QA artifacts include synthetic credentials and stay private/ignored; publish
only the sanitized receipt. This proves exported local HTTP behavior, not native
pointer input, newcomer understanding, VPS staging or external HTTPS acceptance.

## Existing-passage creative editing — 2026-10-10

Run `test_creation_sample_editing` and `test_creation_exhibition_composition`
through the pinned4.7.1 isolated verifier with affected comparison/design/draft/
focus/future/input/keyboard suites. The former can also run rendered with
`-- --creation-sample-edit-capture --capture-size=1280x720` in an imported QA copy.
`scripts/verify-creative-experience.gd` extends the previous personal-works runner
using the actual existing-passage Edit/Replace/Learn buttons. Use a fresh QA
profile per language, `--evidence-dir=<absolute folder>`, then the existing
`verify-personal-works-reopen.gd` in a separate process with that same profile.
Text assignment is a disclosed controller fixture; button clicks use viewport
input. This is not native OS or newcomer acceptance.


## Continuous signal candidate

Personal-work deepening adds `test_creation_design_evidence`,
`test_creation_exhibition` and `test_creation_commissions`. Run them with the
isolated verifier plus affected workbench/choice/legacy-focus/prediction suites.
`test_creation_future_workbench` also checks unavailable exhibition actions.
`scripts/verify-personal-works.gd` runs an explicit known-answer rendered
C→P→G→saved-work→fork path, including the carried model’s first feedback output
and actual timed viewport Play/Pause/Step/resume (embedded Window input is routed
through the parent viewport), with `--evidence-dir=<absolute directory>` and
`--locale=zh_CN` or `en`. Use a fresh isolated QA profile for each locale, pinned
4.7.1, `--windowed --resolution 1280x720` and
`-- --capture-size=1280x720`. On macOS set only the
QA copy's initial window mode to0 before launch to avoid an asynchronous
fullscreen transition; the project source keeps its normal window setting.
After normal fixture exit, run `scripts/verify-personal-works-reopen.gd` headless
with the same QA profile and evidence directory. It checks independent-process
A/B receipt/replay/old mapping and saves a distinct fork, preserving originals.
These fixtures disclose authored setup and viewport/controller inputs; neither is
newcomer or native-OS acceptance. [Exact records](../verification/20261009-personal-works/README.md).

`test_creation_prediction_work_view` checks three P units, pending/finished rounds,
both locales, saved snapshot/replay output and costs, subsequent Commit/Reveal and
protected saved bytes. Its `-- --creation-prediction-work-capture` renderer mode
captures eight logical1280×720 views plus displayed-work/prediction sidecars.
These are controller fixtures, not native pointer proof.
`test_system_trace_source_binding` exercises actual official Trace stepping and
real editable CodeEdit insertion/text_changed: shifted line backgrounds and caret
must remain detached from a different draft, while Trace/metrics/receipts/history
stay intact. Exact executed source can be located again. Run these with the
isolated verifier and the affected System/Creation UI suites.

The boundary follow-up adds `test_creation_preparation_binding`,
`test_locality_restored_baseline` and `test_hardware_seal_navigation` to the isolated
verifier. They cover frozen A/B preparation after Keep/relearning, nine actual
official capstone receipts through task-tree re-entry, and actual FullAdder
verification/timed encapsulation through attempted board/Hint/map/Home changes.
Prerequisite access in the latter two is an explicit fixture, not an earned journey.
`test_creation_preparation_binding -- --creation-preparation-capture --capture-size=1280x720`
renders four bilingual measured B views in a fresh QA profile. These controller
fixtures prove result attribution and renderer bounds, not native pointer input.

`test_creation_edit_controls` covers the existing16-example save bound, protected
full-selection work and unsubmitted/invalid inputs across task/language rebuilds.
Its `-- --creation-edit-capture --capture-size=1280x720` renderer mode exercises
real viewport buttons and captures both languages. `test_creation_profile_navigation`
checks independent named/default saved evidence; additionally run it with
`-- --creation-profile=user://creation-profile-navigation/named.json` in its own
QA directory to verify actual launch/map/workbench identity. Representation
`test_representation_closure_navigation -- --closure-recovery-capture --capture-size=1280x720`
checks real write refusal and reconstructed bilingual source review/focus. Its
signals are authored fixtures; captures prove renderer geometry, not native input.


`test_creation_choice_completion` covers one actual legal work/Keep, repeated-work
choice, seed-only variation, lost-writer rollback and strict legacy G2 compatibility.
Use `-- --creation-capture` in an imported renderer copy with a fresh own QA profile
for bilingual G2 input/capture. `test_creation_prediction_memory` covers exact-byte
limits, rejected-round preservation, frozen costs and strict legacy-bound replay.
`test_service_number_display` checks six-significant-digit summaries against raw
records and boundary violations; `-- --service-number-capture` renders its actual
recomputed review in both languages. These are scoped agent checks, not novice or
native-OS evidence. Repeat only failed/affected suites; restart separately.


The bounded Creation draft-history/closure follow-up adds
`test_creation_draft_undo` and `test_creation_measured_closure`. Run the affected
session/UI suites in the isolated verifier. Renderer checks use the imported copy
and a fresh unique QA user directory for every run; `--creation-contract-capture`
on either new suite captures bilingual logical1280×720 states. The workbench suite
retains `--creation-capture`. Never reuse a profile left with a stopped writer.
Undo/Redo are transient; use `verify-creation-restart.py` separately to prove saved
works and forks across processes.


The 2026-10-08 convergence follow-up adds `test_creation_writer_retry`,
`test_creation_writer_retry_ui`, `test_creation_observation_focus`, and
`test_workbench_write_failure`. They check real failed writes, retained active
boards, ordinary/stopped writer retry, explicit reload/copy confirmation, retained
unsubmitted UI inputs and source-correct selected-cell observations. Run these
with the isolated verifier; the stopped-owner cases require a supported native
process query and print SKIP if unavailable. Renderer UI evidence is separate:
run `test_creation_writer_retry_ui.gd -- --writer-capture` inside its already
imported QA copy using a fresh unique user directory. It exercises viewport
clicks, not native OS input.

Use the same isolated verifier with `--suite test_creation_contract`,
`--suite test_creation_navigation`, and `--suite test_creation_workbench`.
The contract suite checks real packets, prefix isolation, causal costs and
protected recipes. Navigation checks the actual autoload; additionally run its
script in an imported isolated copy with `-- --candidate-journey` for the combined
sixty-node route. The ordinary core still has forty tasks.

Run `scripts/verify-creation-restart.py --godot <engine> --project <isolated-project>`
for three independent processes: save, reopen/fork, reopen both. Run the workbench
script with a renderer and `-- --creation-capture` for known-answer viewport input
and bilingual 1280×720 captures. These do not establish native OS input, novice
understanding or artistic acceptance. `experiments/creation/calibrate.gd` runs only
inside a QA user directory and records actual public-catalog comparisons and
complete QA works, separately from a player's chosen work.

Current status: [CURRENT_STATE](../CURRENT_STATE.md). Use the isolated full verifier
below plus `tests/test_release_convergence.gd` (automatically included) for navigation,
legacy/future writer compatibility, dynamic records and no-endpoint presentation.
After export, run `python3 scripts/check-candidate-identity.py <candidate directory>`
and `python3 scripts/verify-mac-candidate.py --app <candidate .app>`; the latter checks
actual exported project build identity against its adjacent manifest. Native and
external acceptance remain distinct. Dated test totals below are historical.

## Measured comparison scope, 2026-10-04

`test_system_cost_evidence` also verifies receipt-derived one-/two-/three-case
scope and the recorded-observation caption, including unrun final hardware and a
one-case debug run beside three-case official evidence. See
[native comparison and regression](../verification/20261004-comparison-scope/README.md).

## Recorded hardware-cost comparison, 2026-10-04

`test_system_cost_evidence` checks CPU/RAM/Bus baseline and comparison costs in both
locales, per-machine rather than per-case aggregation, unrun selections, debug runs,
unapplied drafts, duplicate reruns and unchanged prediction/completion gates.
See [native scope and baseline regression](../verification/20261004-performance-cost/README.md).

## First-build feedback, 2026-10-04

`test_first_build_guidance` distinguishes accepted first wires and live previews
from explicit debug/official runs, including Hint, reset and fresh-board boundaries.
It also retains official-pass invalidation and failed-run behavior in both locales.
See [baseline comparison and native scope](../verification/20261004-first-build-guidance/README.md).

## Direct task return selection, 2026-10-04

`test_direct_task_navigation` covers Tutorial’s next button and a prologue branch
returning to their actual task-tree nodes, repeated/matching visits, camera retention,
rejected visits, Test isolation and persisted Continue without progression changes.
Synthetic fixtures and native earned-save scope are distinguished in
[the verification record](../verification/20261004-direct-task-navigation/README.md).

## Native window geometry, 2026-10-04

The standalone `scripts/verify-native-window-geometry.gd` requires a native display
and an imported project from the normal verifier. Use a fresh isolated profile
under `VonNeumannBottleneckChecks/`. On Windows, set APPDATA and LOCALAPPDATA
for the test process to a new empty directory and start in default fullscreen.
The probe changes the test profile's window preferences, checks both corners
of each connected display including the frame, and minimizes the window to
check that the last fullscreen preference survives. It is outside conventional
headless-suite discovery and refuses headless execution. Run separately from
native player-input checks; see [geometry evidence](../verification/20261004-window-geometry/README.md)
for the command, baseline failure, final pass, restart/capture checks and platform limits.

## Evidence-driven player paths, 2026-10-02

`scripts/proxy-player-paths.gd` is not a conventional unit suite. Use the imported
QA copy from the verifier and a fresh isolated user directory. It extends the ordinary Game input replay through
system/locality investigations; `--resume=overlap` and `--resume=layout` continue
only the same UI-earned QA save in that historical version. The unified-tree proxy now earns and persists the original source circuits before
system/locality continuation. The base ordinary Game script remains in-memory under
its automated launch and cannot alone supply a restartable core profile. Full
`proxy-layout-path.gd` and `proxy-overlap-path.gd` extend a byte-for-byte copy of that
actual QA-earned capstone profile; their independent restart branches compare all
revalidated results and retained drafts. Always use a fresh QA directory for each
branch, preserve the source QA snapshot, and inspect the full log/exit result.
Full historical commands and scope are in the
[player-path evidence](../verification/20261002-player-paths/README.md).
The macOS proxy uses Godot popup rendering for injected menu keys; it is not native
OS input or a human beginner test. Inspect exit codes and full logs for script
errors in addition to the final PASS marker.

## Wire tooltip ownership, 2026-10-09

`test_wire_tooltip_lifecycle` uses real GraphEdit topology and curve hit geometry
for pointed-wire deletion without pointer motion, unrelated-wire preservation,
cross-wire hover, clear/rebuild and graph exit. A test-owned public PopupPanel
checks outer-frame hiding and protection of the graph's parent window. Run through
the isolated verifier; the same script also runs with the native renderer in its
imported copy and a fresh QA user directory. This fixture does not establish real
native tooltip dispatch. Pair it with `test_wire_drag_geometry` and the necessary
Tutorial renderer replay; retain unexpected native exit logs separately.
[Native finding, saved own topology and scoped results](../verification/20261009-native-core-tooltip/README.md).

## Current wire and guidance checks, 2026-09-14

The isolated verifier discovers conventional `tests/test_*.gd` suites; avoid hardcoded
suite totals. For this presentation scope, select `test_wire_drag_geometry` (including rejected-hover/release coverage),
`test_hardware_foundations_ui`, `test_learning_handbook`, `test_layout_ui` and `test_localization` using repeatable `--suite` arguments.
The full `--gui` route and shorter `--gui --interaction-only` Tutorial remain separate
input replays. See [latest evidence](../verification/20260914-wire-iteration/README.md).

Static capture helpers explicitly request `RenderingServer.force_draw(false)` and
check PNG save results: waiting for a future draw can stall an idle/background Mac
window. A capture is rendering evidence, not native mouse or package acceptance.

## Five-region candidate, 2026-09-11

Current commands remain `scripts/verify-project.py --gui --locale zh_CN` and `--locale en` with Godot 4.7.1. They include automatic DAG extension and new layout/remote suites. Follow with `scripts/verify-save-restart.py` and `scripts/verify-feedback-local.py` on the imported isolated copy, sequentially. The receiver and report calibration run via `python3 server/test_receiver.py` and `python3 scripts/test-report-playtests.py`. Actual results and native scope are in [five-region evidence](../verification/20260910-five-chapter/README.md); historical totals below are not current acceptance. Do not run headless/GUI engine processes beside CUA native play on macOS: the shared app identity can lose its controllable window. Finish engine checks, then relaunch the native QA instance.

## Guided workbench and first-use coverage, 2026-09-09

Use the same isolated verifier below in both languages. The Handbook suite at that milestone
covered all 29 lesson recommendations before solving their prerequisites, 96 terms,
and example-state changes without player-content mutation. The Game input route
keeps tool windows open on entry and verifies CPU wiring after independent Hint
return with the panel-aware camera. Full results, final reruns, failed intermediate
diagnostics and separately observed native interactions are in the
[guided workbench record](../verification/2026-09-09-guided-workbench/README.md).
Run native play and renderer-based GUI replays separately: a covered/background
Mac game window can stop delivering a requested render frame. A stopped run is
not acceptance evidence.

## Bus illustration and desktop input, 2026-09-09

Run the normal isolated verifier with Godot 4.7.1 (`--gui --locale en` also checks
the alternate-language Game input route). `test_system_lab_ui.gd` now checks real
read/write/request port transforms, transfer values/bandwidth/groups and unchanged
Trace identity; paused zoom/pan/move; stale result/caption clearing; and an actual
viewport click through overlapping Parts/Test Bench windows. Generated viewport
coordinates must use `push_input(event, true)` under content scaling.

Native acceptance additionally opens Parts over Test Bench, changes Bus2 to Bus8,
checks four groups versus one and reruns the 144→96 comparison. Pause/step and
move/zoom the devices; the current highlight must remain on the correct typed
route. Verify old results and event captions disappear on part changes, while
History retains prior receipts. See [evidence](../verification/2026-09-09-bus-diagram/README.md).

## Save restart regression, 2026-09-08–09

On Mac with Godot 4.7.1, the fresh isolated run `20260908T142245Z-83be88e2` passes all **21** conventional suites and **593** Chinese ordinary Game input checks. The new `test_save_signature_migration.gd` covers legacy nested identities, invalid/missing/changed circuits, backup conflict, unknown revision, interrupted conversion, named layout retention and seed adoption. Fixtures are not native play evidence.

After the normal `verify-project.py --gui --locale zh_CN` run, use its already imported isolated project copy:

```sh
python3 scripts/verify-save-restart.py --godot /Users/yrq/Applications/Godot-4.7.1.app/Contents/MacOS/Godot --project .godot/verification/20260908T142245Z-83be88e2/project
```

Replace the run directory with the new run when repeating. The helper rejects the source checkout and runs a legacy writer, migration reader and stable reader as three independent Godot processes. It retains logs and a stable-library digest under the QA copy. All three pass. Separate [native recovery evidence](../verification/2026-09-08-save-recovery/README.md) continues the prior manually completed Game save, reruns HalfAdder/CPU and checks another restart. Actual player saves are excluded. Windows and human beginner acceptance remain open.

## Verified environment

- Windows PowerShell
- Godot `4.7.1.stable.official.a13da4feb`
- Console-capable Godot executable, shown below as `godot_console` on `PATH` (use the platform's equivalent `godot` executable where appropriate)

The invocations below match successful repository-root runs; the machine-specific executable path has been normalized to `godot_console` for publication.

## Portable handoff verification, 2026-09-07

Run `python3 scripts/verify-project.py --godot <Godot-4.7.1-executable> --gui --locale zh_CN` on Mac, or `python` with the Windows console executable. The helper verifies a fresh project copy and assigns isolated user directories; it does not alter the original workspace or use actual player saves. `--interaction-only` selects the short Tutorial replay. See [Mac setup](mac-handoff.md) for exact paths and save boundaries.

The Windows fresh-copy run passes import, user-directory probing, all 20 conventional suites and 127 Tutorial GUI checks. It includes two test-only fixes: creating/checking calibration and save-fixture output directories before use. No simulation or game behavior changed for migration. [Published evidence](../verification/2026-09-07-windows-handoff/README.md) retains the final logs plus the prior complete Chinese/English 461-check routes and Windows package identity. Mac execution and native computer-use remain unverified until performed there.

## Visual and learning polish, 2026-09-07

Build `polish-20260907T010358-76ef116` has 20 passing conventional suites, including the new 558-check `test_learning_handbook.gd`. The independent ordinary Game GUI suite passes 461 checks in each language. It uses viewport mouse/keyboard dispatch to earn both construction branches, CPU and LOAD/STORE, then open Chapter 1. It also opens the Handbook, searches locked future concepts, views an available diagram and returns to the unchanged player design. No Test library, reference loading or progress setter substitutes for this route.

The Handbook unit suite separately supplies progress states to test all 89 topic assignments, 21 Missions in both languages, prerequisite availability, search/locked views and progress invalidation. Those unit fixtures are not claimed as playthrough evidence. Illustrations render in both languages. Palette tests now check shared schematic renderer, kind, bounds and label separation; full placement ghost/canvas row and port geometry assertions remain. The compact signal tests retain numeric truth and toggle behavior.

Evidence: `.godot/polish/20260907T003207/`. `final-checks/results.json` preserves the initial 18/20 outcome; `verification-summary.json` combines those 18 passes with `test_hardware_prologue_ui-revised.log` and `test_ui-revised.log`. The two failures were obsolete palette-structure and locked-selection expectations. `final-zh.log`, `final-en.log` and their screenshot/observation folders contain final Game replay evidence. `handbook-final.log` is the rendered 558-check pass. `package-verification.json` records awaited EXE Game/Test exit 0, its hash and the unchanged staged patch. The nonfatal Windows certificate-store warning remains; no script/test error remains in the passing logs.

Use fresh repository-local APPDATA and LOCALAPPDATA for every run. The commands are:

```powershell
godot_console --headless --path . --script tests/test_learning_handbook.gd
godot_console --path . --script tests/test_learning_handbook.gd -- --handbook-capture
godot_console --path . --script tests/test_recovery_game_input.gd -- --locale=zh_CN --recovery-capture --evidence-dir=res://.godot/polish-recheck/zh
godot_console --path . --script tests/test_recovery_game_input.gd -- --locale=en --recovery-capture --evidence-dir=res://.godot/polish-recheck/en
```

Computer-use was attempted but a fresh native screenshot showed Windows locked. The exported hub screenshot was instead obtained through the EXE's own rendering/movie output. This verifies exported resources and entry scene, not OS mouse input. A full native desktop run, High DPI, novice comprehension and difficulty/motivation acceptance remain open. See [current status](../status/visual-learning-polish.md).

## Construction experience, 2026-09-06

The [current experience record](../status/construction-experience.md) identifies build `experience-20260906T013002-76ef116`, package hashes and the exact evidence boundary. All 19 conventional suites pass on the final implementation. `test_recovery_game_input.gd` adds the twentieth suite and passes 454 checks in Chinese and 454 in English through the ordinary Game route. A separate 121-check Tutorial run verifies the final build label. These counts include the prior construction, hint, selection, clipboard, history and transformed-wiring checks; old thick-wire/casing assertions were replaced with scalar/bus and label-clearance contracts, not removed to obtain a pass.

New coverage includes first-entry Mission navigation without scrolling, direct specification sections, Start Building, network inspection, Focus without topology/layout mutation, Half Adder debug input rows, nearest-port selection, CPU single-wire erase without collateral disconnection, explicit named sealing actions and next-capability previews. Feedback tests retain ratings, notes, Skip and navigation while asserting the default collapsed state. Save tests retain original seed/source reconciliation. The graph's new input priority preserves the original seed coordinates.

Final conventional and English logs: `.godot/experience/20260905T230741/final-acceptance/`; Chinese complete-route logs/captures: `native-port-layer.log` / `native-port-layer/` under the same evidence root. Failed intermediate logs remain separate diagnostic evidence. Final EXE Game/Test headless startup exits 0; its full OS desktop replay remains unverified because Windows locked after an earlier candidate was observed at the original map. Physical mouse feel, High DPI and novice comprehension remain human gates.

Use a fresh isolated APPDATA/LOCALAPPDATA directory for each language/run. The GUI script accepts `--evidence-dir=res://.godot/<unique-run>/` with `--recovery-capture`; `--interaction-only` runs the short Tutorial route. Captures from this script follow its GUI-built topology; the older generic `--capture` fixture path is not ordinary Game interaction evidence.

## Historical original experience recovery, 2026-09-05

The default Game route is restored. The [recovery record](../status/in-place-recovery.md) lists reproduced defects, compatibility, exact package hashes and human gates. Twenty suites pass: all 19 existing suites plus `test_recovery_game_input.gd`. That new suite dispatches GUI events from the configured ordinary Game entry and earns Tutorial, both construction branches, CPU and LOAD/STORE without a Test library, reference loader, progress setter or controller-action calls. It passes 413 checks in each of Chinese and English, including named designs, transformed editing, Mission, individually confirmed hints and window/fullscreen controls.

Logs and JSON observations live in `.godot/recovery/20260905T175901/`. Use isolated data directories for reproduction:

```powershell
$godotConsole = 'godot_console'
New-Item -ItemType Directory -Force .godot/recovery-check/runtime | Out-Null
$env:APPDATA = (Resolve-Path .godot/recovery-check/runtime).Path
$env:LOCALAPPDATA = $env:APPDATA
& $godotConsole --headless --path . --editor --import --quit
Get-ChildItem tests/test_*.gd | Where-Object BaseName -ne 'test_recovery_game_input' | ForEach-Object {
    & $godotConsole --headless --path . --script $_.FullName
    if ($LASTEXITCODE -ne 0) { throw ('Failed: ' + $_.Name) }
}
& $godotConsole --path . --script tests/test_recovery_game_input.gd
& $godotConsole --path . --script tests/test_recovery_game_input.gd -- --locale=en
```

`--recovery-capture` additionally writes rendered screenshots; `--interaction-only` runs the short Tutorial editing check. The historical evidence directory used by the GUI script is created if absent. Existing simulation, save and localization tests remain intact. Old hub/return and CPU stage-gate assertions now protect the restored contract. The five comparison suites still cover the retained eight-task implementation.

The release EXE's ordinary desktop startup visibly showed the restored hub and its unique build ID. Full OS-level desktop replay was stopped at the user-input guard; native Godot GUI dispatch covers the complete construction route. A separate headless EXE startup exited 0. These facts do not establish physical mouse feel, high-DPI comfort or novice comprehension. Hint snapshot restoration still clears edit history and clipboard under ADR 0015.

## Historical eight-task comparison, 2026-09-05

The final redesign has 19 passing suites: the 14 original suites and `test_demo_performance`, `test_demo_ui`, `test_demo_save`, `test_demo_input`, and `test_demo_localization`. Logs are in `.godot/redesign/final-tests/`; the pre-change 14-suite baseline remains in `.godot/redesign/baseline/`. The original simulation tests retain their semantics. Hardware return-navigation and legacy-hub title assertions now implement blueprint §3; new mainline tests assert the absence of workshop, prediction, Apply and playback gates rather than deleting their old coverage.

Use an isolated process environment, without deleting the player's files:

```powershell
$godotConsole = 'godot_console'
New-Item -ItemType Directory -Force .godot/redesign/runtime-data, .godot/redesign/final-tests | Out-Null
$env:APPDATA = (Resolve-Path .godot/redesign/runtime-data).Path
$env:LOCALAPPDATA = $env:APPDATA
& $godotConsole --headless --path . --editor --import --quit
Get-ChildItem tests/test_*.gd | ForEach-Object {
    & $godotConsole --headless --path . --script $_.FullName *> ('.godot/redesign/final-tests/' + $_.BaseName + '.out')
    if ($LASTEXITCODE -ne 0) { throw ('Failed: ' + $_.Name) }
}
```

The performance suite recomputes reference metrics and `.godot/redesign/calibration.json`. Coverage includes equivalent renamed programs, constant-example and extra-work counterexamples, 18 locality data cases, all 27 hardware combinations per upgrade scenario, and 24 final capacity/group/two-program combinations. It does not establish a global optimum for every possible program.

The UI suite traverses all eight ordinary Game tasks and every storage/upgrade stage through the visible design controllers, then saves/reloads and independently replays all accepted stages. It covers immediate completion, invalid-draft isolation, simultaneous final edits, best-run persistence, seeking/playback immutability, historical Notebook labeling and revisiting a completed foundation task. Input tests dispatch actual Godot mouse/key events for Start/Run, port hit tests after zoom/pan, node drag, Esc and legacy return. Save tests protect backups, corrupt/future formats, malformed layouts, missing origin, drafts versus accepted designs and Game/Test isolation. Both catalogs contain 179 matching mainline keys with matching placeholder types/order.

For rendered captures, keep the isolated environment above and omit `--headless`:

```powershell
& $godotConsole --path . --script tests/test_demo_ui.gd -- --capture-mainline --disable-playtest-feedback --disable-playtest-telemetry
& $godotConsole --path . --language en --script tests/test_demo_ui.gd -- --capture-mainline --disable-playtest-feedback --disable-playtest-telemetry
& $godotConsole --path . --script tests/test_demo_input.gd -- --capture-mainline --disable-playtest-feedback --disable-playtest-telemetry
```

Normal Windows frames were inspected for menu, P-1/P-2, CPU, cache, upgrades, final task and Handbook in Chinese/English, plus the optional workshop and legacy menu. Input/responsive checks cover 1280×720, 1600×900, 1920×1080 and 1920×1200; shared fullscreen controls retain their existing regression. The expanded record area is bounded and scrollable. These are rendered/automated checks, not human physical-mouse, high-DPI comfort, novice comprehension or enjoyment acceptance.

The existing `Windows Playtest` preset exported the final source with Godot 4.7.1 and matching local Windows release templates:

```powershell
& $godotConsole --headless --path . --export-release 'Windows Playtest' 'build/demo-redesign/Von-Neumann-Bottleneck.exe'
```

The self-contained EXE and `PLAYTEST-README.txt` are in `build/Von-Neumann-Bottleneck-Demo-Redesign-20260905.zip` (43,022,970 bytes). SHA-256: `4BC435A0ACD4BC942E348AFBFBB3524954B149F56E5BA3DBE251662998565397`. Export and packaged Game/Test headless plus ordinary rendered Game startup each exited 0. Packaged runs used isolated `.godot/redesign/package-user` APPDATA/LOCALAPPDATA and absolute log paths (`package-game.log`, `package-test.log`, `package-window.log`). The earlier build/playtest export remains untouched. All launches retain the known nonfatal Windows root-certificate-store warning; no script/parse/test error remains in the final logs. The export also prints Godot's informational ICU-version compatibility notice with matching 4.7.1 templates.

## Simulation tests

```powershell
$godotConsole = 'godot_console'
& $godotConsole --headless --path . --log-file '.godot/test-simulation.log' --script res://tests/test_simulation.gd
```

Expected success output:

```text
PASS: Python-shaped DSL, deterministic simulation, route, and cache-goal tests passed
```

## UI integration tests

```powershell
$godotConsole = 'godot_console'
& $godotConsole --headless --path . --log-file '.godot/test-ui.log' --script res://tests/test_ui.gd
```

Expected success output:

```text
PASS: staged animation, floating instruments, explicit Program apply/explanation/strategies, Profiler, and Cache tradeoff tests passed
```

This suite also verifies the resizable-fullscreen project boundary, aspect-ratio expansion, the shared visible fullscreen action on the hub and Cache Locality Lab, and complete on-screen fitting of oversized/misplaced floating instruments. Hardware Foundations UI coverage checks the same fullscreen action and fitting contract for Mission, Test Bench, and Components pages.

## Playtest data and feedback tests

```powershell
$godotConsole = 'godot_console'
& $godotConsole --headless --path . --log-file '.godot/test-playtest-data.log' --script res://tests/test_playtest_data.gd
& $godotConsole --headless --path . --log-file '.godot/test-playtest-feedback-ui.log' --script res://tests/test_playtest_feedback_ui.gd
```

Expected success output:

```text
PASS: durable playtest session, recovery, feedback, summary, export, and clean-reset tests passed
PASS: non-blocking localized level, chapter, Demo feedback, and final export handoff UI tests passed
```

The data suite uses an isolated repository-local temporary directory. It verifies unique IDs, append-and-flush behavior, clean shutdown, active-session recovery, a malformed trailing JSONL record, Game/Test attribution, attempt/edit/Hint/tool counters, Chapter 2 capstone summaries, optional-text bounds, export schema, excluded-content privacy metadata, and selective local reset that preserves prior exports. The UI suite verifies all three localized completion surfaces, ratings, optional text, explicit Skip, final Demo export/path/open-folder handoff, and questionnaire-disabled navigation.

Normal player runs store the JSONL authority under `user://playtest_data` and export one JSON document from the final Demo handoff or chapter-selection Options panel. Script, headless, and capture runs suppress questionnaires automatically; the independent flags are `--disable-playtest-feedback`, `--disable-playtest-telemetry`, `--enable-playtest-feedback`, and `--enable-playtest-telemetry`. `--reset-local-test-state` is the explicit destructive QA boundary for Game progression, anonymous session streams, and Hardware workbenches; it preserves prior exports.

## Global Save / Continue tests

```powershell
$godotConsole = 'godot_console'
& $godotConsole --headless --path . --log-file '.godot/test-global-save.log' --script res://tests/test_global_save.gd
```

Expected success output:

```text
PASS: minimal global Save/Continue, provenance reconciliation, chapter gates, New Game, and mode isolation tests passed
```

The suite verifies mid-prologue resume, HalfAdder sealing, independent arithmetic/storage branches, generated-wrapper source binding, CPU/LOAD STORE and Chapter 1→2 gates, derived Notebook concepts, selective dependency invalidation, source-signature/workbench mismatch fallback, corrupt-primary backup recovery, corrupt and unknown schemas, confirmed New Game boundaries, optional Game-only workbench deletion, Test-progress exclusion, and telemetry-export independence. No receipt, editor-history, selection, clipboard, Trace position, or debug-input field enters the save snapshot.

## Chapter 2 progression/UI tests

```powershell
$godotConsole = 'godot_console'
& $godotConsole --headless --path . --log-file '.godot/test-locality-chapter-ui.log' --script res://tests/test_locality_chapter_ui.gd
```

Expected success output:

```text
PASS: complete seven-level Chapter 2 progression, concept reveals, comparisons, and multiple capstone solutions passed
```

This suite traverses all seven Chapter 2 levels through the normal map and workbench boundaries. It verifies the Chapter 1 gate, observation-before-judgment flow, qualifying observation receipts carried into paired solution levels, pass/work-group schedule metadata rendered as selectable Profiler evidence, key-evidence/end Trace navigation without event mutation, successful-Trace playback plus explicit finding review before concept reveal, direct-RAM and nearby-storage comparison, ineffective-Cache reversal, access-order repair, working-set evidence, and blocking without a hardware upgrade. The capstone keeps Program, Cache, Work Group, and detailed Profiler/History evidence locked through its baseline and raw-evidence diagnosis, enforces one changed lever until the first post-diagnosis official Trace is observed, rejects old target receipts after re-entry or baseline playback, then accepts both the larger-Cache and low-cost blocking solutions, leaves cost visible, retains a cycle-first/cost-tiebroken Personal Best, presents a Baseline → Best debrief, and remains runnable after completion. The final Notebook assertions cover the delayed reveals for Cache, Hit, Miss, Locality, Working Set, and Blocking/Tiling.

## Circuit simulation tests

```powershell
$godotConsole = 'godot_console'
& $godotConsole --headless --path . --log-file '.godot/test-circuit-simulation.log' --script res://tests/test_circuit_simulation.gd
```

Expected success output:

```text
PASS: deterministic default-low tri-state circuit, multi-driver wiring, Half Adder, and encapsulation tests passed
```

## Hardware Foundations UI tests

```powershell
$godotConsole = 'godot_console'
& $godotConsole --headless --path . --log-file '.godot/test-hardware-foundations-ui.log' --script res://tests/test_hardware_foundations_ui.gd
```

Expected success output:

```text
PASS: global test mode, compact NOT, whole-symbol selection, graphical map, wiring, and Hardware UI tests passed
```

This suite also starts from the registry-derived central dependency map, verifies its branch/merge geometry and locked/unlocked/replayable states, and proves that editor/layout/Trace controls plus Test Bench and Components reopen actions are absent on the map. Real pointer input drags, scrolls, closes, and reopens Mission above the full-rect map; its reserved lane intersects no level node. Its title action toggles a readable lower-left compact state with Test Bench width, never the generic long title strip, and restores the exact prior geometry. The Mission taskbar button toggles close/open while preserving the current compact or expanded geometry. The map header keeps the explicit chapter-selection action, while entering a playable level restores the circuit toolbar. The suite rejects a Half Adder prerequisite bypass, completes the five tutorial interactions, and proves that the tutorial independently unlocks Half Adder and SR Latch. It checks that a fresh unwired Half Adder is neutral rather than a simulator error and that XOR is absent until later arithmetic levels. It covers complete safe-width `and`/`or`/`not` and terminal names, the shorter `not`, distinct XOR/input/output silhouettes, progressive value-colored component strokes with neutral bodies, whole-symbol selection with unchanged live port colors, compact visual ports with unchanged hit behavior, one player-colored full-path settled-wire renderer, color undo/redo and branch inheritance, causal input-change waves, the explicit level palette, direct palette drag/drop, a low-opacity truthful component ghost at the exact snap position, repeated authoritative placement, and cancellation by right click, existing-content interaction, palette replacement, and Escape. Placement arming, repetition, and cancellation must keep the circuit desktop plus every floating window's visibility, minimized state, position, and size byte-stable. Default page dimensions must leave a large central work area while keeping each page readable. The suite also covers exact valid/invalid port guides, exact-path wire hover, ordinary replacement marquee selection, Shift toggle selection, placement/cut undo and redo, `Ctrl+A/X`, press/release-driven WASD with text-focus recovery and focus-loss cleanup, and double-click component-plus-route-node selection. Tutorial completion verifies the localized learning summary, one presentation cue request, and Continue returning to the map. It switches to Test mode, proves that all nine valid registered levels are enterable, directly opens LOAD/STORE using the isolated helper library, then returns to the byte-identical Game-mode player-content signature. Map/tutorial transitions emit the real `Button.pressed` signals and verify that outgoing controls are released after the signal completes, covering Godot's locked-emitter lifetime rule. It also asserts that Hardware Test Bench and Components hide their title-bar minimize controls and reject minimized state.

Transform coverage also verifies that settled cables and Trace endpoints remain attached after non-unit zoom, pan, and component movement, and that placing a component preserves the preview symbol's exact geometry without a vertical jump.

The suite also covers body selection/drag/undo with hidden GraphNode title bars, zoom-stable right-button erasing, branching from occupied inputs and existing nets, precise incompatibility reasons, component Inspector content and bit widths, Mission re-expansion with Previous/Next, Hint pan/zoom/inspection under mutation lock, frequency-only playback controls, CPU stage derivation across save/reload, the complete CPU onboarding contract, and immediate post-Official success actions.

The same suite verifies versioned workbench snapshots in memory and on disk: automatic `default`, content-seed refresh of only that default, version-1 migration, preservation of active named workbenches, Unicode naming, per-level/per-mode isolation, independent topology/positions, autosave/reload, and the explicit absence of an operation-history field. UI coverage switches between two tutorial workbenches, enters all three read-only hint stages, verifies that Stage 2 contains only the curated subcircuit components, returns to the byte-identical player snapshot, and proves that the level-3 Half Adder topology genuinely passes the official truth table without granting player completion.

## CPU prologue simulation tests

```powershell
$godotConsole = 'godot_console'
& $godotConsole --headless --path . --log-file '.godot/test-prologue-simulation.log' --script res://tests/test_prologue_simulation.gd
```

Expected success output:

```text
PASS: deterministic reusable-component, latch, register, RAM, and tiny-computer prologue tests passed
```

This suite covers the complete tutorial branch-root contract, port-width errors, zero-latency multi-junction networks, deterministic XOR/Full Adder/ALU/latch/register/RAM/CPU behavior, explicit write/hold state-boundary events, parallel RAM-cell commits, every official case or sequence, invalid alternatives, sealed-component behavior, generated-wrapper provenance, and dependency contracts.

## Campaign content registry tests

```powershell
$godotConsole = 'godot_console'
& $godotConsole --headless --path . --log-file '.godot/test-content-registry.log' --script res://tests/test_content_registry.gd
```

Expected success output:

```text
PASS: deterministic campaign registry, synthetic content extension, and validation tests passed
```

This suite validates the built-in campaign manifest, including Half Adder's CPU/arithmetic ownership, Tutorial-to-Latch independence, and selective downstream invalidation. It proves that a synthetic branch, prerequisite chain, localized level metadata, builder, and reusable reward can be registered without changing campaign UI code. It also rejects duplicate IDs, unknown branches/dependencies, dependency cycles, and ambiguous reward ownership.

## CPU prologue progression/UI tests

```powershell
$godotConsole = 'godot_console'
& $godotConsole --headless --path . --log-file '.godot/test-hardware-prologue-ui.log' --script res://tests/test_hardware_prologue_ui.gd
```

Expected success output:

```text
PASS: two-branch prologue progression, player-owned sealing, word wrappers, CPU construction, and LOAD/STORE UI tests passed
```

This suite starts each player challenge unwired, verifies the exact explicit suitable-component palette for every editable level, applies a valid visible topology through the same connection request path, runs its official Test Bench, seals it, and traverses both branches through the final bridge. It proves that XOR appears in the post-Half-Adder arithmetic levels and that the locked bridge rejects placement. It also checks topology-bound evidence, selective downstream invalidation, event-driven live analysis, storage preview/commit/reset UI, before/after state rows, parallel RAM-cell feedback aligned to displayed nodes after zoom/scroll, complete advanced-module names, and geometric non-overlap between every central name, function icon, and adjacent port label. Function-specific surfaces, a known-address cursor on the truthful two-row RAM grid, Q-only latch state output, parallel CPU component waves, and four-bit pulses on exact rendered curves remain covered.

Before solving each later level, this suite checks that stage 2 loads the explicitly curated key subcircuit, every hint component is non-draggable, stage 3 has the same canonical signature as the registered complete reference circuit, and leaving hints restores the byte-identical player workbench with an empty history. The same contract is checked for the locked LOAD/STORE bridge. Every sealing or final-bridge completion also verifies the matching localized summary overlay.

## Chapter 1 system simulation tests

```powershell
$godotConsole = 'godot_console'
& $godotConsole --headless --path . --log-file '.godot/test-system-lab-simulation.log' --script res://tests/test_system_lab_simulation.gd
```

Expected success output:

```text
PASS: deterministic 8-bit system chapter simulation, topology, DSL, and bottleneck tests passed
```

This suite verifies all five catalog entries, authored-program signature contracts, the bounded parser, exact typed topology, 8-bit wrapping, exact CPU/RAM/Bus cycle formulas, Bus2/4/8 serialization, repeat signatures, every bottleneck category, immutable aggregate receipts, fixed-test binding, controlled comparisons that reject custom programs or changes to non-compared hardware, the memory-heavy Eco → Fast reversal, and final 4/16/64 aggregation.

## Chapter 1 progression/UI tests

```powershell
$godotConsole = 'godot_console'
& $godotConsole --headless --path . --log-file '.godot/test-system-lab-ui.log' --script res://tests/test_system_lab_ui.gd
```

Expected success output:

```text
PASS: five-level system chapter map, prediction, controlled comparison, evidence reveal, exact-path animation, and diagnosis tests passed
```

This suite runs the full five-level Test-mode route through normal Apply, prediction, Test Bench, part-selection, controlled-comparison, and diagnosis boundaries. It verifies hub/prologue gates, isolated provenance/progression, map nodes, six visible routes, draft blocking, delta-based WASD without fixed key-repeat jumps or post-release drift, canvas-focus recovery after program editing, replacement/Shift/Ctrl+A selection, whole-device selection feedback, selected-group movement, fixed-slot deletion semantics, cursor-tip wire erasing, and atomic undo/redo. It also covers component movement without timing change, exact cable and active-Trace routes after non-unit zoom, pan, and component movement, CPU WAIT feedback, coexisting/minimizable windows, locked predictions, authored-workload-only progression with explicit custom-program debug results, the baseline-direction gate, Before → After history with one changed part and total/wait deltas, Trace-before-History ordering, final authored machine/program locking, 4/16/64 workload rows, receipt-bound breakdown locking, and a correct-first post-submission reveal that remains visible. Each completion must expose its localized lesson summary only through the explicit finding-review action; the final Continue action returns to the chapter map.

## Project startup smoke check

```powershell
$godotConsole = 'godot_console'
& $godotConsole --headless --path . --log-file '.godot/project-smoke.log' --quit-after 5
& $godotConsole --headless --path . --log-file '.godot/project-test-mode-smoke.log' --quit-after 5 -- --test-mode
```

Success is exit code `0` with no project parse/runtime error before the automatic quit.

The ordinary smoke must remain in Game mode with all mode/Test UI hidden and must expose the Game-only Continue/New Game entry. The second smoke proves that `--test-mode` is accepted as the developer entry and hides those player save actions. A clean QA launch may combine `--test-mode --reset-local-test-state`; do not use the reset flag when local named workbenches or Game progress must be retained.

## Windows playtest build

Install the Godot 4.7.1 Windows export templates, then run:

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\build-playtest.ps1 -GodotExecutable 'C:\path\to\Godot_v4.7.1-stable_win64.exe'
```

Success creates `build/playtest/Von-Neumann-Bottleneck.exe`, copies the friend-facing README beside it, creates `build/Von-Neumann-Bottleneck-Windows-Playtest.zip`, and prints the ZIP SHA-256. The script rejects another Godot version and fails with an export-template instruction instead of producing a partial package.

## Localization boundary tests

```powershell
$godotConsole = 'godot_console'
& $godotConsole --headless --path . --log-file '.godot/test-localization.log' --script res://tests/test_localization.gd
```

Expected success output:

```text
PASS: Chinese default, English catalog, key coverage, and locale-independent simulation tests passed
```

This suite checks every semantic localization key referenced by the current playable UI in both registered catalogs. It also proves that changing locale does not change the canonical locality or circuit trace.

## Visual playback check

The project exposes deterministic capture hooks for local visual QA:

```powershell
$godotConsole = 'godot_console'
& $godotConsole --path . --log-file '.godot/new-game-confirmation.log' --write-movie '.godot/new-game-confirmation.png' --fixed-fps 30 --quit-after 3 -- --capture-new-game
& $godotConsole --path . --log-file '.godot/chapter2-map.log' --write-movie '.godot/chapter2-map.png' --fixed-fps 30 --quit-after 3 -- --test-mode --capture-chapter2-map
& $godotConsole --path . --log-file '.godot/terminology-handbook.log' --write-movie '.godot/terminology-handbook.png' --fixed-fps 30 --quit-after 3 -- --capture-terminology
& $godotConsole --path . --log-file '.godot/chapter-options.log' --write-movie '.godot/chapter-options.png' --fixed-fps 30 --quit-after 3 -- --capture-options
& $godotConsole --path . --log-file '.godot/playtest-export.log' --write-movie '.godot/playtest-export.png' --fixed-fps 30 --quit-after 3 -- --capture-playtest-export
& $godotConsole --path . --log-file '.godot/chapter2-capstone.log' --write-movie '.godot/chapter2-capstone.png' --fixed-fps 30 --quit-after 3 -- --test-mode --capture-chapter2-capstone
& $godotConsole --path . --log-file '.godot/v02-capture.log' --write-movie '.godot/v02-demo.png' --fixed-fps 30 --quit-after 45 -- --test-mode --capture-demo
& $godotConsole --path . --log-file '.godot/v02-profiler.log' --write-movie '.godot/v02-profiler.png' --fixed-fps 30 --quit-after 2 -- --test-mode --capture-profiler
& $godotConsole --path . --log-file '.godot/v02-workspace.log' --write-movie '.godot/v02-workspace.png' --fixed-fps 30 --quit-after 2 -- --test-mode --capture-workspace
& $godotConsole --path . --log-file '.godot/program-draft.log' --write-movie '.godot/program-draft.png' --fixed-fps 30 --quit-after 2 -- --test-mode --capture-program-draft
& $godotConsole --path . --log-file '.godot/hardware-schematic.log' --write-movie '.godot/hardware-schematic.png' --fixed-fps 30 --quit-after 3 -- --capture-hardware --capture-schematic-signal
& $godotConsole --path . --log-file '.godot/official-sequence.log' --write-movie '.godot/official-sequence.png' --fixed-fps 30 --quit-after 3 -- --test-mode --capture-hardware --capture-official-sequence
& $godotConsole --path . --log-file '.godot/component-processing.log' --write-movie '.godot/component-processing.png' --fixed-fps 30 --quit-after 3 -- --capture-hardware --capture-component-processing
& $godotConsole --path . --log-file '.godot/component-placement.log' --write-movie '.godot/component-placement.png' --fixed-fps 30 --quit-after 5 -- --capture-hardware --capture-component-placement
& $godotConsole --path . --log-file '.godot/transformed-placement.log' --write-movie '.godot/transformed-placement.png' --fixed-fps 30 --quit-after 5 -- --capture-hardware --capture-transformed-placement
& $godotConsole --path . --log-file '.godot/level-completion.log' --write-movie '.godot/level-completion.png' --fixed-fps 30 --quit-after 5 -- --capture-hardware --capture-level-completion
& $godotConsole --path . --log-file '.godot/level-completion-audio.log' --write-movie '.godot/level-completion-audio.png' --fixed-fps 30 --quit-after 40 -- --capture-hardware --capture-level-completion --capture-completion-audio
& $godotConsole --path . --log-file '.godot/wiring-guides.log' --write-movie '.godot/wiring-guides.png' --fixed-fps 30 --quit-after 5 -- --capture-hardware --capture-wiring-guides
& $godotConsole --path . --log-file '.godot/selection-highlight.log' --write-movie '.godot/selection-highlight.png' --fixed-fps 30 --quit-after 5 -- --capture-hardware --capture-selection-highlight
& $godotConsole --path . --log-file '.godot/test-mode-map.log' --write-movie '.godot/test-mode-map.png' --fixed-fps 30 --quit-after 5 -- --test-mode --capture-hardware
& $godotConsole --path . --log-file '.godot/prologue-map.log' --write-movie '.godot/prologue-map.png' --fixed-fps 30 --quit-after 3 -- --capture-hardware --capture-prologue-map
& $godotConsole --path . --log-file '.godot/prologue-storage.log' --write-movie '.godot/prologue-storage.png' --fixed-fps 30 --quit-after 4 -- --capture-hardware --capture-prologue-storage
& $godotConsole --path . --log-file '.godot/prologue-cpu.log' --write-movie '.godot/prologue-cpu.png' --fixed-fps 30 --quit-after 4 -- --capture-hardware --capture-prologue-cpu
& $godotConsole --path . --log-file '.godot/workbench-hint.log' --write-movie '.godot/workbench-hint.png' --fixed-fps 30 --quit-after 3 -- --capture-hardware --capture-workbench-hint
& $godotConsole --path . --log-file '.godot/workbench-create.log' --write-movie '.godot/workbench-create.png' --fixed-fps 30 --quit-after 3 -- --capture-hardware --capture-workbench-create
& $godotConsole --path . --log-file '.godot/mission-briefing.log' --write-movie '.godot/mission-briefing.png' --fixed-fps 30 --quit-after 3 -- --capture-hardware --capture-mission-briefing
& $godotConsole --path . --log-file '.godot/mission-compact.log' --write-movie '.godot/mission-compact.png' --fixed-fps 30 --quit-after 3 -- --capture-hardware --capture-mission-compact
& $godotConsole --path . --log-file '.godot/half-adder-briefing.log' --write-movie '.godot/half-adder-briefing.png' --fixed-fps 30 --quit-after 3 -- --test-mode --capture-hardware --capture-half-adder-briefing
& $godotConsole --path . --log-file '.godot/prologue-tutorial.log' --write-movie '.godot/prologue-tutorial.png' --fixed-fps 30 --quit-after 5 -- --capture-hardware --capture-prologue-tutorial
& $godotConsole --path . --log-file '.godot/prologue-half-adder.log' --write-movie '.godot/prologue-half-adder.png' --fixed-fps 30 --quit-after 5 -- --capture-hardware --capture-prologue-half-adder
& $godotConsole --path . --log-file '.godot/prologue-full-adder.log' --write-movie '.godot/prologue-full-adder.png' --fixed-fps 30 --quit-after 5 -- --capture-hardware --capture-prologue-full-adder
& $godotConsole --path . --log-file '.godot/prologue-alu.log' --write-movie '.godot/prologue-alu.png' --fixed-fps 30 --quit-after 5 -- --capture-hardware --capture-prologue-alu
& $godotConsole --path . --log-file '.godot/prologue-latch.log' --write-movie '.godot/prologue-latch.png' --fixed-fps 30 --quit-after 5 -- --capture-hardware --capture-prologue-latch
& $godotConsole --path . --log-file '.godot/prologue-register.log' --write-movie '.godot/prologue-register.png' --fixed-fps 30 --quit-after 5 -- --capture-hardware --capture-prologue-register
& $godotConsole --path . --log-file '.godot/prologue-ram-default.log' --write-movie '.godot/prologue-ram-default.png' --fixed-fps 30 --quit-after 5 -- --capture-hardware --capture-prologue-ram-default
& $godotConsole --path . --log-file '.godot/prologue-cpu-default.log' --write-movie '.godot/prologue-cpu-default.png' --fixed-fps 30 --quit-after 5 -- --capture-hardware --capture-prologue-cpu-default
& $godotConsole --path . --log-file '.godot/component-inspector.log' --write-movie '.godot/component-inspector.png' --fixed-fps 30 --quit-after 5 -- --capture-hardware --capture-component-inspector
& $godotConsole --path . --log-file '.godot/cpu-success.log' --write-movie '.godot/cpu-success.png' --fixed-fps 30 --quit-after 5 -- --capture-hardware --capture-cpu-success
& $godotConsole --path . --log-file '.godot/system-map.log' --write-movie '.godot/system-map.png' --fixed-fps 30 --quit-after 3 -- --test-mode --capture-system-map
& $godotConsole --path . --log-file '.godot/system-workspace.log' --write-movie '.godot/system-workspace.png' --fixed-fps 30 --quit-after 3 -- --test-mode --capture-system
& $godotConsole --path . --log-file '.godot/system-run.log' --write-movie '.godot/system-run.png' --fixed-fps 30 --quit-after 7 -- --test-mode --capture-system-run
```

Inspect the New Game frame for a clear destructive confirmation, an unchecked optional Game-workbench checkbox, and copy that explicitly preserves telemetry exports and Test state. Inspect the Chapter 2 map for seven readable short investigations and clear state hierarchy. The playtest-export frame must show the final handoff with a prominent Export action and no account/upload request. The capstone frame must show the given configuration, a baseline-first evidence prompt, and locked decision controls without exposing a prescribed solution. Inspect consecutive PNG frames for single-component activation in the locality lab, parallel equal-wave activation in Hardware Foundations, a growing state stroke rather than a point or pre-lit future components, exact wire travel, RAM/Bus/Cache staging, contained side-by-side instruments, and a row-first draft that visibly requires Apply. Device processing must stay inside the actual card with no orbit or radial indicator. The Hardware schematic hook produces an `A=1 → NOT=0 → LAMP=0` settled frame for checking neutral component drawings, directional level-input geometry, lowercase English gate names, compact red/green/gray ports, player-hued bright/dim cables, and one heavy exact-path cable rather than two stacked full paths. The component-processing hook freezes NOT midway: the high input stroke must enter the real triangle, the body route uses cyan, the low output stroke is queued at the inversion bubble, and no dot, second NOT model, full cable, or halo may appear. The component-placement hook arms the first allowed gate without committing it and shows a low-opacity copy of that exact symbol at the snapped pointer position; confirm that there is no substitute card/bounding box and that the toolbar still fits at 1600×900. The completion hook shows the localized lesson modal and Continue action; the longer opt-in audio capture lets the actual procedural cue finish and should exit without an audio/RID/Object leak. The wiring-guides hook freezes a drag from A: verify the cyan source, green rings only around exact compatible inputs, the larger hovered-target halo, unchanged inner live-value colors, and a visible player-hued draft cable despite the hidden native stroke. The selection hook selects the compact `not`: its complete triangle, inversion bubble, leads, and label must be cyan with no circular selection backdrop, while the input/output ports remain red/green. The normal map hook exposes real clickable nodes on a visible arithmetic/storage fork and CPU merge; the Test-mode map must show all nine nodes enterable plus the explicit warning and temporary library. Confirm that bottom explanations fit, the Test Bench is absent, and Mission remains fully operable in its dedicated left lane without covering a node. The storage hook solves RAM, rewinds its playback monitor to the pre-write `M0=0x0`/`M1=0x0` state, and freezes the first parallel Register4 write/hold boundary on the real Register4 modules; completing playback restores the official final `M0=0x5`/`M1=0xC` state. The CPU hook must show distinct control fan-out, register latch, notched ALU, mux wedge, and two-word RAM grid surfaces; a RAM processing event highlights its known addressed row. The system-run hook must show one badge on a player-colored connection segment without drawing a capsule or a straight bridge through Bus. `--capture-row` applies and starts an Official row-first playback when comparing both valid software/hardware solutions.

The workbench-hint hook freezes tutorial hint stage 2. Confirm that the top-right control clearly shows hint progression and Return, the Mission window explains the read-only scope, only the first `A → NOT` wire is revealed, Test Bench/Components windows stay hidden, and the toolbar does not overflow at 1600×900. The official-sequence hook freezes Half Adder case 1: only its row may say Running, later rows must remain Not Run without expected outputs, and the editable playback-frequency control must fit the toolbar. The two Mission-briefing hooks show tutorial page 1 and Half Adder page 2 respectively; inspect the centered large task window, upper-left Test Bench, red-low/green-high directional `0`/`1` switches, and the complete readable four-row truth-table definition. An ordinary component-placement capture should also show the compact `Workbench: default` selector and Hint button without covering the circuit.

The system-map hook shows the complete five-node zig-zag investigation and its prerequisite state. The system-workspace hook opens Program and Profiler together to check draggable-window containment, applied-source state, line explanations, the Bus prediction, and progressive metric labels. The system-run hook freezes a Bus2 read packet: verify one settled green cable, an `0xNN 3/4` packet exactly on that cable, CPU `WAIT`, Bus `TRANSFER`, and the addressed RAM row, with no detached component model or second full wire. Manually inspect the final investigation both before and after a first diagnosis: the former must show raw 4/16/64 evidence without CPU/RAM/Bus shares, while the latter must reveal the complete breakdown.

## Verified evidence

On 2026-08-17, all five simulation/UI/localization commands above completed freshly with exit code `0` and printed their expected success lines. The project-hub startup smoke, a direct Hardware Foundations scene smoke, an English-locale startup, and the hub-to-Hardware route smoke also completed with exit code `0`. Catalog inspection found 383 referenced semantic keys and exactly 383 entries in each of the `zh_CN` and `en` catalogs, with no missing, duplicate, unused, or placeholder-mismatched entries. Rendered 1600×900 frames were inspected for the Chinese hub, Hardware Foundations, and locality workspace plus the English hub, as well as compact gate/terminal spacing, a visible movable branch node, restored topology after atomic undo, simultaneous AND/OR processing in one parallel wave, exact-path signals, coexisting floating windows, and the sealed component. Each Godot launch printed `Failed to read the root certificate store` on this Windows environment; it is a pre-existing environment warning and did not change process exit codes or test results.

Later on 2026-08-17, the schematic/free-wiring iteration again ran all five suites with exit code `0`; Hardware UI printed the updated schematic/signal/free-wiring success line. All four startup/direct-scene/English/route smokes also exited `0`. Catalog inspection then found 385 referenced keys and exactly 385 entries in both catalogs, with zero missing, duplicate, unused, or placeholder-mismatched entries. A settled 1600×900 `A=1 → NOT=0 → LAMP=0` frame was inspected for distinct AND/OR/NOT geometry, heavier exact-curve connections, green high, red low, protected Test Bench terminals, and readable Chinese interaction guidance. The same root-certificate environment warning remained the only logged error.

The subsequent signal-color correction reran all five suites and the project startup smoke with exit code `0`. Hardware UI now asserts that input/observer symbols and receiving ports stay neutral, only driven output ports expose red/green state, and full rendered connections retain their source value. A fresh 1600×900 frame confirmed the same separation visually. The Windows root-certificate warning remained non-fatal.

On 2026-08-18, the continuous-erase correction reran all five suites and the project startup smoke with exit code `0`. Hardware UI now covers a single right click, a fast one-motion crossing of a thin wire, a multi-component held-right sweep including external Test Bench terminals, removal of every incident wire, and one Undo restoring the exact pre-stroke component count and canonical topology. A fresh 1600×900 Chinese frame confirmed that the revised tutorial instruction fits without disturbing the frameless schematic. The same Windows root-certificate warning remained non-fatal.

Later on 2026-08-18, the cursor-tip precision correction reran the Hardware Foundations UI suite and project startup smoke with exit code `0`. Hardware UI now additionally proves that touching empty space 10 pixels from a connection center line does not delete it, direct cursor-tip contact does, Undo restores it, and dense path sampling still catches a fast crossing. The same Windows root-certificate warning remained non-fatal.

The tri-state live-analysis iteration then ran all five simulation/UI/localization suites and the project startup smoke freshly with exit code `0`. Circuit simulation covered deterministic low/high/high-impedance propagation, matching and conflicting multi-driver inputs, structural combinational cycles, the official Half Adder table, and sealed behavior. Hardware UI covered red/green/gray input and output ports before Run, lowercase English gate labels, short/cycle diagnostics, same-frame refresh coalescing, and no idle-frame recomputation. A rendered 1600×900 `A=1 → NOT=0 → LAMP=0` frame was inspected: component bodies remained neutral, the source/NOT/lamp ports and exact-path wires carried the expected green/red state, and every unconnected AND/OR port was gray. The pre-existing Windows root-certificate warning remained non-fatal.

Later on 2026-08-18, the default-low/editor-history iteration reran all five simulation/UI/localization suites and the project startup smoke freshly with exit code `0`. Circuit coverage distinguishes a truly unconnected low port from a connected explicit high-impedance source. Hardware UI covers Shift click/rectangle selection, group movement, selected-subgraph copy/paste with fixed Test Bench exclusion, atomic `Ctrl+Z`/`Ctrl+Y` history, the `Ctrl+Shift+Z` redo alias, redo-branch invalidation, and undoable Clear Wires. A rendered 1600×900 Chinese Hardware frame confirmed red/low untouched AND/OR ports, the settled green/red `A=1 → NOT=0 → LAMP=0` route, exact heavy wire paths, and a complete toolbar after adding Redo. The same Windows root-certificate warning remained non-fatal.

The CPU Building Prologue iteration on 2026-08-18 ran all seven simulation/UI/localization suites freshly with exit code `0`: the two preserved locality suites, base circuit suite, Hardware Foundations editor suite, new prologue simulation suite, new two-branch progression/UI suite, and localization suite all printed their expected PASS lines. Default-Chinese project startup, English startup, direct Hardware scene startup, and hub-to-Hardware routing also exited `0`. Static catalog inspection found 476 referenced semantic keys and 477 entries in each catalog, with zero missing keys, duplicates, catalog key-set differences, or Chinese/English placeholder mismatches. Fresh 1600×900 map and CPU frames were inspected for the dependency branches, session component provenance, coexisting desktop panels, word badges, distinct high-level component silhouettes, parallel feedback, and exact red/green connection curves. The CPU layout was then adjusted to place accumulator/ALU and RAM/source-selection flow more legibly; both prologue suites passed again. The Windows root-certificate warning remained the only logged error and no RID/Object leak remained in verbose prologue UI exit output.

The Storage Foundations completion later on 2026-08-18 again ran all seven suites with exit code `0`, including new assertions for visible latch HOLD feedback, explicit register boundaries, parallel RAM-cell write/hold waves, preview/commit/reset UI, chronological state monitoring, and effect alignment after GraphEdit zoom/scroll. Default-Chinese, English, direct-Hardware, and hub-route smokes all exited `0`. Static catalog inspection found 511 referenced semantic keys and 512 entries in each catalog, with zero missing keys, duplicates, catalog key-set differences, or placeholder mismatches; the sole intentionally unreferenced legacy entry remains `circuit.error.wire_endpoint_missing`. A fresh 1600×900 RAM capture was inspected at the first write boundary: both Register4 effects are aligned to their displayed nodes, one writes `0x3` while the other holds `0`, and the committed-state monitor remains at the pre-write `M0=0x0`/`M1=0x0` until the effect completes. The same Windows root-certificate warning remained non-fatal.

The prerequisite-map correction on 2026-08-18 ran all seven suites and the project startup smoke freshly with exit code `0`. Hardware Foundations UI now begins on the map, rejects entering Half Adder before the five tutorial interactions are complete, verifies the visible unlock transition, and treats a fresh unwired Half Adder as a neutral incomplete design. Prologue coverage still traverses both construction branches through CPU and LOAD/STORE. A fresh 1600×900 initial-map frame was inspected with only the wiring tutorial available and all dependent levels visibly locked. The same Windows root-certificate warning remained non-fatal.

The locked-emitter follow-up on 2026-08-18 reproduced `Attempted to free a locked object (calling or emitting)` through real level-map button signals. Container rebuilds now detach outgoing controls and use end-of-frame deletion instead of immediate `free()`. Hardware Foundations UI, prologue progression/UI, localization, and project startup then all exited `0`; log inspection found no locked-object, script-error, RID-leak, or ObjectDB-leak lines. The same Windows root-certificate warning remained non-fatal.

The extensible-content foundation later on 2026-08-18 ran all eight suites, including the new campaign content-registry contract, with exit code `0`. Default-Chinese, English, direct-Hardware, and hub-to-Hardware startup smokes also exited `0`; the registry/prologue/localization and route checks were rerun after final review. The synthetic registry test proves a new branch, level, prerequisite, builder, and reward can join without campaign-UI edits, while invalid IDs/dependencies/cycles/reward ownership fail closed. Both PO catalogs contain 516 unique matching entries with no duplicates or key-set difference. Log inspection found no parse/compile error, locked object, invalid content, RID leak, or ObjectDB leak. The known Windows root-certificate warning remained non-fatal.

The Turing-style component-placement and controls iteration later on 2026-08-18 ran all eight suites and all four default-Chinese/English/direct-Hardware/hub-route startup smokes freshly with exit code `0`. Hardware UI coverage proves that menu placement changes the authoritative circuit, remains armed for repeated use, snaps to the visible grid, and is atomic under undo/redo; it also covers select-all, cut with Test Bench protection, WASD navigation, and connected-route-node double-click selection. Both PO catalogs contain 529 unique matching entries with no duplicates, and the localization suite reports matching key coverage and locale-independent simulation. Final log scanning found no script/parse error, locked-object error, failed assertion, invalid content, RID leak, or ObjectDB leak. A 1600×900 placement capture was inspected for the complete toolbar, frameless gate symbols, and the cyan snapped guide. The known Windows root-certificate warning remained non-fatal.

The graphical-map and editor-affordance iteration later on 2026-08-18 again ran all eight suites and all four default-Chinese/English/direct-Hardware/hub-route startup smokes freshly with exit code `0`. Hardware UI coverage proves registry-derived map topology/state, exact valid/invalid target discovery, exact-path wire hover, replacement marquee selection, Shift toggle selection, and unchanged live port colors during guide rendering; prologue UI independently confirms that both post-Half-Adder branches unlock while CPU stays locked. Both PO catalogs contain 539 unique matching entries with zero duplicates or key-set difference. Fourteen current test/capture logs contained no unexpected error pattern, all local Markdown links resolved, and `git diff --check` passed. Fresh 1600×900 map and wiring-guide frames were inspected; the known Windows root-certificate warning remained non-fatal.

The global Game/Test-mode and selection-clarity iteration later on 2026-08-18 ran all eight suites and six default-Chinese/English/direct-Hardware/hub-route/Test-hub/Test-route startup smokes freshly with exit code `0`. Hardware UI proves actual selector-driven mode changes, all nine valid levels enterable, unknown IDs still rejected, final LOAD/STORE instantiation through isolated helper definitions, zero fabricated completion, and exact Game-state restoration after switching back. It also verifies the shorter `not`, complete-symbol selection color, and unchanged live port colors. Both PO catalogs contain 546 unique matching entries with zero duplicates or key-set difference. Thirty-six current final test/capture logs contained no unexpected error pattern; all local Markdown links and `git diff --check` passed. Fresh 1600×900 Game-mode selection, Test-mode hub/map, and locality-header frames were inspected. The known Windows root-certificate warning remained non-fatal.

The component-aligned animation correction on 2026-08-19 ran all eight suites plus default hub, Test-mode hub, direct Hardware Foundations, and direct Cache Locality startup smokes freshly with exit code `0`. Hardware UI now proves that component waves animate the actual NOT/AND/OR symbols while the shared overlay remains wire-only; prologue UI proves parallel RAM state boundaries highlight the real Register4 row surfaces after GraphEdit transforms; locality UI proves each processing point stays inside the displayed device rect, internal Cache events use a short lane, and no generic radial indicator exists. Fresh 1600×900 NOT, RAM, CPU, and 20-frame locality captures were inspected: no substitute component model, halo, or circular orbit remained. Final logs contained only the known non-fatal Windows root-certificate warning; local Markdown links and `git diff --check` passed.

The functional-shape, pin-animation, and single-wire follow-up on 2026-08-19 ran all eight suites together in the final source state with exit code `0`. Default hub, Test-mode hub, direct Hardware Foundations, and direct Cache Locality smokes all exited `0`. New coverage verifies directional input/output silhouettes, value-colored NOT input/output tokens, function-specific register/RAM/ALU/control surfaces, a known-address RAM cursor, Q-only latch state output, and the absence of a duplicate full-path signal layer. Fresh settled/tutorial-processing, storage, and CPU frames were inspected: cables are single centered curves, terminals remain neutral, and high-level diagrams stay on their real nodes. Final log scanning found only the known non-fatal Windows root-certificate warning; local Markdown links and `git diff --check` passed.

The independent-branch, XOR, and draggable-palette iteration on 2026-08-19 ran all eight suites freshly with exit code `0`, followed by default hub, Test-mode hub, direct Hardware Foundations, and direct Cache Locality startup smokes with exit code `0`. Circuit/prologue coverage verifies deterministic XOR truth tables and gate accounting; registry/UI coverage verifies that Tutorial independently unlocks Half Adder and SR Latch, Half Adder belongs to the CPU/arithmetic branch, replacing it cannot invalidate storage, every editable level exposes its exact explicit suitable-component set, and post-Half-Adder arithmetic palettes include XOR. Hardware UI verifies direct palette drop and click-to-repeat placement share authoritative snapped history. Fresh 1600×900 tutorial and CPU frames were inspected: the movable/minimizable Components window shows procedural tiles, leaves the automatic circuit layout readable, and its CPU scroll area exposes the bounded level supply. Final logs contained no script/parse error, failed assertion, locked-object error, invalid content, RID leak, or ObjectDB leak; `git diff --check` passed. The known Windows root-certificate warning remained non-fatal.

The named-workbench and progressive-hint iteration on 2026-08-19 again ran all eight suites freshly with exit code `0`, followed by the default hub, Test-mode hub, direct Hardware Foundations, and direct Cache Locality smokes with exit code `0`. Model/UI coverage verifies automatic `default`, Unicode naming, clean independent workbenches, per-level/per-mode isolation, component/position/wire disk round-trips, empty history after switching, and preservation of an unknown future schema without overwrite. Every current prologue level now verifies an authored stage-2 subgraph, a read-only stage-3 reference graph, and byte-identical restoration of the player's workbench; the complete Half Adder hint passes the real official truth table without granting completion. Fresh 1600×900 frames were inspected for the ordinary selector, the uncluttered hint board, and the compact centered name modal. Fresh command output contained no script/parse failure or locked-object error; the known non-fatal Windows root-certificate warning was the only reported engine error. `git diff --check` passed.

The fullscreen/responsive-desktop iteration on 2026-08-19 ran all eight suites freshly with exit code `0`, followed by the default hub, Test-mode hub, direct Hardware Foundations, and direct Cache Locality startup smokes with exit code `0`. Coverage verifies default resizable fullscreen, `expand` aspect handling, visible fullscreen controls on all three entry screens, deterministic windowed capture behavior, and complete clamping of floating pages after oversize/off-screen placement. Fresh 1600×900 and 1920×1200 frames were inspected for the hub, Hardware Foundations, and Cache Locality Lab; the taller layout gives pages additional usable height without clipping, overflow, or forced mutual exclusion. Final log scanning found only the known non-fatal Windows root-certificate warning; `git diff --check` passed.

The Chapter 1 / Waiting for Data iteration on 2026-08-19 ran all ten suites in the final source state with exit code `0`: locality simulation/UI, circuit simulation/editor UI, prologue simulation/content/progression UI, system-lab simulation/UI, and localization. Default Game mode, Test mode, English locale, the direct system scene, and the hub-to-system route then all completed fresh startup smokes with exit code `0`. Fresh 1600×900 system-map, system-workspace, and active Bus2-read frames were inspected for the six-node prerequisite path, coexisting draggable tools, exact displayed-curve packet travel, CPU `WAIT`, Bus `TRANSFER`, and addressed RAM-row feedback. Final clean-environment runs contained no script, parse, assertion, locked-object, RID, or ObjectDB errors; restricted runs can still print non-product Windows certificate/user-directory environment warnings. The chapter intentionally remains session-local and its sequential one-request timing model does not include Cache, overlap, queues, or physical wire delay.

The placement/map/completion-flow iteration later on 2026-08-19 again ran all ten suites in the final source state with exit code `0`. Default Game mode, Test mode, English locale, direct Hardware Foundations, and direct Chapter 1 startup smokes also exited `0`. Hardware UI coverage verifies the truthful low-opacity snapped component preview, repeated placement, cancellation boundaries, the map's absent Test Bench, non-overlapping operable Mission panel, tutorial completion summary, cue request, and Continue-to-map action. Prologue and system UI coverage verifies the level-specific summary for every remaining Hardware and Chapter 1 completion path. Fresh 1600×900 placement, map, and completion frames were inspected, and a 40-frame opt-in audio capture completed without RID/ObjectDB leaks. Final logs contained no script, parse, assertion, locked-object, RID, or ObjectDB errors; the known non-fatal Windows root-certificate warning remained the only engine error.

The compact-port, causal-data-flow, and player-wire-color iteration later on 2026-08-19 ran all ten suites freshly with exit code `0`, then passed default, Test-mode, direct Hardware Foundations, and direct Chapter 1 startup smokes. Hardware UI coverage verifies a 12-pixel disk inside the unchanged 24-pixel port canvas, one heavy full-path cable, presentation-only color undo/redo and branch inheritance, plus automatic source-wire → gate → destination-wire causal updates after an input change. System UI verifies saved segment colors, whole request/write/read-lane coloring, custom path hit testing, and reverse read routes below rather than through device surfaces. Fresh 1600×900 frames were inspected for the Hardware growing component/cable stroke and the Chapter 1 exact-route `0x03 3/4` badge; neither contains a detached transfer point, duplicate cable, or overlay bridge across a device. `git diff --check` passed after the runtime work. The known Windows root-certificate warning remained non-fatal.

The smooth-navigation and Chapter 1 editor-continuity iteration on 2026-08-22 ran six relevant suites in the final runtime source state with exit code `0`: circuit simulation, Hardware Foundations UI, prologue progression/UI, Chapter 1 simulation/UI, and localization. Default, Test-mode, direct Hardware Foundations, and direct Chapter 1 startup smokes also exited `0`. Hardware UI verifies that WASD no longer performs fixed key-repeat jumps, stops on release, ignores visible text entry, and resumes immediately when the canvas retakes focus. Chapter 1 UI verifies the same focus boundary plus real marquee/Shift/Ctrl+A selection, whole-device feedback, pass-through body dragging, grouped movement, fixed-slot route deletion, cursor-tip and continuous right-button erasing, session-local layout without operation history, and Ctrl+Z/Ctrl+Y/Ctrl+Shift+Z replay. A fresh 1600×900 Chapter 1 workspace capture confirmed that Undo/Redo and the existing essential tools fit without toolbar overflow. Final logs contained no script, parse, assertion, locked-object, invalid-call, RID, or ObjectDB leak errors; `git diff --check` passed. The known Windows root-certificate warning remained non-fatal.

The Chapter 2 vertical-slice iteration on 2026-08-24 ran all eleven suites in the final runtime source state with exit code `0`: locality simulation, legacy locality UI, Chapter 2 progression/UI, circuit simulation, Hardware Foundations UI, content registry, prologue simulation/UI, Chapter 1 simulation/UI, and localization. Default, Test-mode, English-locale, and direct Chapter 2 route smokes also exited `0`. Fresh 1600×900 Chinese map/capstone and English capstone frames were inspected for seven-node readability, baseline-first investigation copy, movable-window containment, and localization fit. Automated coverage confirms exact v0.2 metrics, direct-memory routes, two-pass working-set behavior, blocking, delayed Cache terminology, the capstone baseline lock, two valid capstone solutions, and all prior simulation invariants. Final logs contained no script, parse, assertion, invalid-call, RID, or ObjectDB leak errors; `git diff --check` passed.

The layered-mission, progressive-hint, and three-level Esc-navigation iteration on 2026-08-25 ran all eleven suites in the final runtime source state with exit code `0`, followed by a project startup smoke. Hardware UI now covers the three-page tutorial and Half Adder briefings, immediate four-row truth-table explanation, upper-left Test Bench, asymmetric low/high signal placeholders, one-wire tutorial hint stage 2, and CARRY-only Half Adder stage 2. Hardware, Chapter 1, and Chapter 2 UI suites each exercise `Esc` from a level to its map and again to chapter selection. Fresh 1600×900 tutorial-page-1 and Half-Adder-page-2 captures were inspected for centered readable Mission layout, unobscured upper-left Test Bench, and unclipped Chinese truth-table copy. `git diff --check` passed. The restricted Windows runs still printed the known non-product certificate warning and occasional `user://C:` directory warning; every command exited `0`.

The Mission-window consistency follow-up on 2026-08-25 ran the Hardware Foundations, hardware prologue, legacy Cache, Chapter 1, Chapter 2, and localization UI suites with exit code `0`, then passed both default and Test-mode startup smokes. Coverage verifies the shared type scale, compact centered Continue action, non-minimizable Mission windows, equal-height tool launchers, second-press close behavior, and exact position/size restoration after either launcher or title-bar close. A fresh 1600×900 Mission capture was inspected for centered hierarchy, a bottom-aligned Continue action, a close-only title bar, and matching bottom-right controls. The restricted runs again printed only the known certificate and occasional `user://C:` warnings.

The Esc-priority and chapter-options follow-up on 2026-08-25 ran the Hardware Foundations, legacy Cache, Chapter 1, Chapter 2, and localization UI suites with exit code `0`. Navigation now runs after GUI input, so an active Chapter 1 selection gesture consumes Esc without leaving its level; all three chapter suites also verify that the map-to-chapter press does not leak into the new Options overlay. Hub coverage verifies open/close toggling, handbook priority, localized Resume/fullscreen/Quit actions, and a hidden initial state. A fresh 1600×900 Chinese Options frame was inspected for modal contrast, consistent type/button sizing, visible focus, and a distinct quit action.

The Hardware Mission compact-navigation follow-up on 2026-08-26 ran the Hardware Foundations, hardware prologue, legacy Cache, Chapter 1, Chapter 2, and localization UI suites with exit code `0`, then passed default and Test-mode startup smokes. Coverage verifies the custom title action beside Close, readable compact content rather than generic minimization, exact Test Bench width, lower-left anchoring, exact expanded-geometry restoration, compact-state preservation across taskbar close/open, Previous page navigation, centered Continue, and last-page Continue entering the same compact state. Fresh 1600×900 Chinese frames were inspected for the large Half Adder page-2 navigation row and the ordinary compact tutorial Mission alongside the upper-left Test Bench.

The Esc/Handbook hierarchy correction on 2026-08-26 reran the Hardware Foundations, Chapter 1, Chapter 2, legacy UI, and localization suites with exit code `0`. All three map-to-chapter routes now consume Esc before scene removal, and their logs no longer contain the null-viewport `set_input_as_handled` failure. Handbook coverage verifies all 89 unique terms under four top-level topics and fourteen second-level directories, a maximum visible depth of three including term leaves, searchable directory paths, and the concise equal-sized lower-right Handbook button. Fresh 1600×900 Chinese handbook and Hardware-map frames were inspected for hierarchy readability and taskbar alignment.

The Hardware non-minimizable-tools follow-up on 2026-08-26 reran the Hardware Foundations UI suite and startup smoke with exit code `0`. Coverage verifies that Test Bench and Components omit title-bar minimization while retaining movement, resizing, Close, taskbar toggle, and geometry restoration. Mission keeps its dedicated readable compact action.

The Clock Period and sequential-official-test follow-up on 2026-08-26 reran Hardware Foundations, the construction prologue, Chapter 1, Chapter 2, and localization UI coverage with exit code `0`. All three playback toolbars expose the same editable `0.05–2.00` second Clock Period instead of multiplier presets. Hardware tests verify that only the active official case is revealed, future rows omit expected outputs, and sealing/completion evidence remains unavailable until every case finishes. The handbook contains the new Clock Period term.

The illustrated-Handbook follow-up on 2026-08-26 reran Hardware Foundations, Chapter 1, Chapter 2, shared UI, and localization coverage with exit code `0`. Twelve harder terms now expose a concrete worked example and one of eleven scalable in-game diagrams; simple entries omit the illustration region rather than showing empty space. Coverage opens every illustrated entry, verifies the accumulator's `3 + 2 → ACC=5` write-back flow, and checks that all diagram labels and examples exist in both registered catalogs. A fresh 1600×900 Chinese accumulator frame was inspected for readable arrows, unclipped definition text, and one continuous detail scrollbar.

The beginner mission-narrative revision on 2026-08-26 reran localization, Hardware Foundations UI, Chapter 1 UI, Chapter 2 progression/UI, and the legacy locality UI suite with exit code `0`, followed by a clean project startup smoke. Coverage verifies one-to-four authored pages per level, Previous/Continue navigation in all three chapters, a four-page Half Adder explanation that defines the truth table before using it, one shared term-link color, valid Handbook targets in both locales, and click-through selection of the exact Handbook entry. A fresh 1600×900 Chinese Half Adder page-2 frame was inspected for centered readable copy, an unclipped four-row table, visible cyan term link, compact navigation, and an unobscured upper-left Test Bench. `git diff --check` passed.

The minimal global Save/Continue iteration on 2026-08-27 ran all fourteen `tests/test_*.gd` suites with exit code `0`, including the new provenance reconciliation suite and Game/Test hub assertions. Isolated Game, `--test-mode`, and `--test-mode --reset-local-test-state` startup smokes exited `0`; the reset reported both raw playtest-state and global-save cleanup boundaries. Fresh 1600×900 Chinese hub and New Game confirmation frames were inspected for disabled fresh Continue, visible New Game, readable destructive copy, and the unchecked optional Game-workbench deletion. The Godot 4.7.1 Windows export produced a self-contained EXE and ZIP; packaged Game/Test headless starts both exited `0`. The final ZIP SHA-256 was `5B1745FE2B17A7736D1E0BB72324818AFB26B1EF80D57C0C6985CE287D787B1F`. The known Windows root-certificate warning remained non-fatal.

The Prologue Playability Rework Round 2 on 2026-08-28 reran all fourteen `tests/test_*.gd` suites in the final source state with exit code `0`. Coverage now binds the pre-CPU seeds/reference/hints to the player's saved accepted topology and coordinates; exercises precise procedural-surface component erasing, near misses, zoom/pan placement conversion, compatible net branching, read-only Hint/Official navigation, role-specific Inspector terminology, and Seal/Continue/Return success behavior; and replays the complete two-branch prologue through CPU and LOAD/STORE. Normal Windows Godot captures were inspected for the map, Tutorial, every construction level, signal states, Mission, Inspector, Hint, CPU opcode/stage guidance, fullscreen, zoom/pan placement, and the three-action success modal at 1600×900. The host reported `AppliedDPI=144` (150%). Restricted Godot runs can crash while resolving `user://`; final tests and captures therefore used one non-sandbox process at a time with project-local logs. The player's three backed-up save/workbench files were restored afterward and verified byte-for-byte by SHA-256.

## What to run after changes

- Simulation/DSL/cost/trace changes: simulation test, legacy Cache Locality UI test, Chapter 2 progression/UI test, and smoke check.
- Circuit model, Test Bench, or encapsulation changes: circuit simulation test, Hardware Foundations UI test, and smoke check.
- CPU-prologue component/level/state changes: content-registry test, both prologue tests, circuit simulation test, Hardware Foundations UI test, localization test, and smoke check.
- Hardware Foundations wiring/window/animation changes: Hardware Foundations UI test and smoke check; also run the circuit simulation test if trace or topology assumptions changed.
- Chapter 2 catalog/progression/notebook changes: content-registry test, Chapter 2 progression/UI test, localization test, and smoke check.
- UI/wiring/profiler/playback changes: the affected UI suites and smoke check; also run the simulation test if Trace assumptions changed.
- Player-facing copy or localization-boundary changes: localization test, affected progression/UI suites, and smoke check; visually inspect the Chinese default and at least one alternate-locale launch.
- Playtest event/storage/export changes: both playtest suites, all affected host UI suites, normal/Test/reset startup smokes, final export-handoff capture, Windows package build, export inspection, and `git diff --check`.
- Godot resource moves: all affected suites plus explicit `res://` and UID reference inspection.
- Documentation-only changes: inspect links, paths, whitespace, and the Git diff; runtime tests are optional unless commands or architecture claims changed.

## CI status

`.github/workflows/verify.yml` now runs the existing Python synthetic contracts and
isolated Godot suites on push/PR. The official engine is fixed to 4.7.1 and its release
checksum is checked. PR4's final run38044771067 passed152 suites plus import/user
isolation and all seven Python commands. Required-check configuration is separate
from a successful run; this document does not assert or change branch protection.
No secrets, exports or deployment run in this workflow. Native acceptance remains
separate.

Use `--suite test_chapter_workspaces --suite test_final_convergence` (repeatable) with
the isolated verifier for narrow save/settings rechecks; omit `--suite` for the full run.

## Community preparation, 2026-09-11

Run receiver/storage/community contracts with `python3 server/test_receiver.py`,
`python3 server/test_storage.py`, `python3 server/test_community.py`. These use only
synthetic local data. After the ordinary isolated import and Godot suites, run
`python3 scripts/verify-community-local.py --godot <4.7.1> --project <imported .godot copy>`.
It runs four client processes against a loopback receiver: offline summary/opinion/
score queue, restart/duplicate ACK, offline deletion, resumed confirmed deletion.
The server uses Python only; development Godot fixtures are not server-side replay.
Also rerun the legacy `verify-feedback-local.py` compatibility probe.
`test_personal_records.gd` checks that local results remain available with telemetry
off, and that record-page access does not change progression. `test_visit_summary.gd`
checks semantic counters and pre-consent visit exclusion. Native record-page, feedback
foldout, focus and display checks remain separate from these contracts.

## Isolated second-act experiments - 2026-10-02

`test_second_act_experiments` and `test_evidence_proxy` run through the normal verifier
(45 conventional suites in the final run). For playable lab input/captures use
`scripts/run-experiment.py representation --godot <4.7.1> --replay lab`; repeat with
`--locale en`. `--replay proxy --locale en` runs the bounded observation-only policy
in Test-mode blank-task fixtures, not ordinary Game progression or human playtesting.
The launcher copies/imports the project and isolates its user directory. See
[experiment instructions](../../experiments/README.md) and
[exact evidence/limits](../verification/20261002-second-act/README.md).

## Exact committed-source verification (2026-10-03)

`python3 scripts/verify-committed-project.py --godot /path/to/Godot --ref <commit>`
clones an exact local commit into an isolated detached checkout, runs all conventional
suites, records tracked SHA-256 hashes, and compares the actual imported test copy.
Only the two documented save-isolation settings may differ. Use repeatable `--suite`
for targeted checks; omit for full regression. The wrapper does not test uncommitted
edits. Its receipt verifies clean-before/after status and source identity, separately
from viewport input or native play. New conventional suites cover decoded-cache
invariants, editable plans, persistent state and an independent integration oracle.
See [depth evidence](../verification/20261002-second-act-depth/README.md).

## Candidate content verification — 2026-10-03

Conventional discovery also runs `test_representation_region`, `test_prediction_slice`,
`test_service_plan`, `test_candidate_policy` and `test_second_act_content`. These cover
multiple solutions, causal history, cost/resource conservation, byte codecs, independent
recurrence and malformed inputs. Candidate-policy tests include poisoned hidden fields,
shifted public data and finite decision budgets. Use `run-experiment.py <domain>
--godot <4.7.1> --replay candidate[-proxy] --locale en` for isolated actual viewport
input (domains: representation_region, prediction, service_plan). Unknown-answer
journals are separate from known-objective QA; neither establishes novice usability.

## Completion presentation — 2026-10-06

Use `test_completion_route`, `test_completion_presentation` and
`test_completion_service_clarity` for the new recommendation/bridge/story and
Service hierarchy. Neighboring navigation, saved review, session and affected UI
suites are selected in the completion verification record. The renderer helper
`scripts/verify-completion-presentation.gd` runs only inside an imported isolated
`VonNeumannBottleneckChecks` project. Launch it with the pinned engine's `--script`
argument, `--windowed --resolution 1280x720 -- --capture-size=1280x720`. It waits
for macOS window transitions and rejects non1280×720 captures. Its earned ending
is an explicitly injected, model-evaluated known-answer presentation fixture, not
native input or a player save. Results/captures are separate from package and human
acceptance: [completion evidence](../verification/20261006-completion/README.md).

## Earned closure follow-up, 2026-10-06

Risk-specific suites: `test_core_closure_navigation` (actual terminal model runs,
synthetic prerequisite recipes, both orders/locales, result/tree→reflection),
`test_representation_closure_navigation` (earned review and guarded continuation),
`test_completion_service_clarity` (persistent record verdict vs protected task,
minimum-window controls, canceled/failed save and deferred departure),
`test_prediction_navigation` (temporary work and leave/OS-close Cancel), and
`test_candidate_language_navigation` (shared language across workbenches).
These are automated controller/viewport checks, not a native full campaign.
Pass full `test_` stems to `verify-project.py --suite`. Native play must omit
`--capture*` arguments when verifying persistence: capture mode disables core
writes by design. Finish native processes before headless verification.

## Fixed first-screen hub — 2026-10-06

`test_hub_first_screen` checks ordinary/candidate home in both languages at1280×720
and1600×900, visible control bounds, no homepage scrolling, focus and safe recovery/
New Game behavior. The existing display checks cover the fixed home and achievements/save management.
All task selection now uses the unified map.
The homepage exposes exactly two game actions plus three utility controls; Tab,
Escape and focus restoration are checked across the page boundary.
Use the new suite's opt-in `--hub-capture` only in an isolated imported QA project
with a rendered engine and `--capture-size=1280x720`; it records sixteen home/management
PNGs. These renders do not prove native input, saved progression or novice comfort.
Relevant neighbors are completion_route, prelaunch_settings, candidate_supports,
second_act_navigation and core_closure_navigation.

## Unified candidate journey map — 2026-10-06

`test_unified_journey_navigation` uses explicitly synthetic saved recipes to check
restore-before-task-selection, per-task Representation drafts, shared Service
draft and real support-based gates, Save/Discard/Cancel and temporary Prediction
exit. `test_tree_journey_presentation` composes core40 plus the read-only5+3+3
adapter and checks actual bilingual map controls, deterministic layout and task
locating. Its `--journey-map-capture` requires an isolated rendered engine at
1280×720; ordinary fixture assertions do not establish native input. Repeat the
host suite with `--candidate-journey` in an imported isolated QA project to verify
the real opted-in path. Candidate enablement and profile binding stay production
checks, not test overrides. Relevant neighbors include task_tree/layout/presentation,
direct_task_navigation, completion_route, session stores, second_act_navigation,
prediction_navigation, core_closure_navigation and prelaunch settings.

## Candidate workbench operation layout, 2026-10-07

Use `test_prediction_workbench_presentation` and
`test_representation_workbench_presentation` through the isolated verifier. They
check actual scene/root geometry, fixed actions, long text, immutable measurements
and the existing departure guards. Representation includes all five tasks and
earned-review fixtures; these are authored fixtures, not novice play evidence.

For actual renders, use the imported isolated copy and run each script separately
with `--windowed --resolution 1280x720 -- --workbench-capture --capture-size=1280x720`.
The existing `--capture-size` path is required to bypass Retina minimum-window and
saved-window restoration; `--workbench-capture` alone is insufficient. Rendering
samples Representation's densest two-asset task rather than repeating its complete
headless matrix. PNGs go to `.godot/workbench-captures` in that isolated project.
Never use capture flags for native persistence acceptance.

## Creation playable-loop checks, 2026-10-08

New focused suites: `test_creation_condition_examples`, `test_creation_prediction_flow`,
`test_creation_input_validation`, `test_creation_playable_loop`. Use the existing
isolated verifier with repeatable `--suite` arguments. The playable-loop script also
runs with a renderer and `-- --creation-capture`; it exercises real viewport clicks
in both languages, single-variable machine comparison, causal mismatch, controlled
A/B, save/focus/replay/fork and host reopen. It uses separate locale-specific QA
session files. Do not move the main file away from its backups to reset a locale:
that correctly activates candidate recovery protection, rather than a fresh profile.

Use `verify-creation-restart.py` after engine/GUI completion for independent-process
save/fork/read. [Exact commands, retained intermediate failures and boundaries](../verification/20261008-creation-playable-loop/README.md).

## Unsupported works, Layout previews and interrupted boards — 2026-10-08

Run `test_creation_future_workbench`, `test_layout_preview_selection` and
`test_workbench_interrupted_recovery` with the isolated verifier. The first writes
real future-version QA recipes and verifies bilingual G3/Play/Focus, refused
Replay/Fork and unchanged file bytes. Its opt-in `--creation-future-work-capture`
renders four 1280×720 workbench views. Layout uses an actual official trace,
field edit and history reselection. Core uses actual Store transaction bytes and
HalfAdder truth-table verification, then ordinary GlobalSave provenance recovery;
it covers damaged/future files and conflicting archives or recovery temporaries.
These controller, renderer and fault fixtures do not establish native OS input.
Relevant neighbors: Creation workbench/state/focus, Layout UI/trace storage,
workbench write failure, GlobalSave and signature migration.

## Chapter keyboard redo — 2026-10-08

`test_chapter_redo_shortcuts` dispatches real viewport InputEventKey events after
ordinary Overlap buffer placement and Layout field editing. It checks Ctrl+Z,
Ctrl+Y and existing Ctrl+Shift+Z against exact board/design snapshots, plus bareY,
release/echo, focused text and read-only Hint protection. These synthetic viewport
events establish handler behavior, not native Windows/Mac keyboard operation.
Relevant neighbors: overlap_ui, layout_ui/navigation/recipe_sources and desktop
conventions. No new geometry or simulation changes require repeated screenshots.


## Candidate disabled-action keyboard navigation — 2026-10-09

Use `test_candidate_disabled_focus` through the isolated verifier. It dispatches
viewport Tab/Enter across Representation and Service, checking unavailable-action
skips, dynamically re-enabled actions, valid focus preservation on refresh and
continuation when the focused action becomes disabled. Final Undo/Redo stays within
its enabled reverse history action; recorded evidence is not changed.
Closure support plans are explicit validated fixtures, not native completion.
Run once with the renderer in the imported isolated project and a new data directory
for the same input checks; geometry is unchanged. Neighbors: representation closure/
edit context, Service undo/split/commission UI and completion_service_clarity.
[Exact verification and native limits](../verification/20261008-draft-and-wider-routes/wider-focus/README.md).

## Completion story keyboard boundaries, 2026-10-09

Run isolated `test_completion_route` and `test_completion_presentation` after story
focus changes. Route sends actual viewport key-down/up events for Shift-Tab,
consecutive Enter, Previous/Next boundaries and Back close in both languages.
For renderer verification, use the imported QA copy, assign a fresh independent
QA custom user directory, then run Godot `--path <QA project> --script
res://tests/test_completion_route.gd` without `--headless`. Headless fixtures and
rendered viewport input are separate from actual exported-package/native input.
[Native earned closure and full regression logs](../verification/20261009-native-region-resume/README.md).

### Terminal-only homepage regression

`test_lab_terminal_pages` checks full-screen bounds and uniform scaling at 720p, 900p, 5:4 and wide aspect ratios, and physical-pixel rendering at 1440p; F10/F8/Esc routing; docked settings; and nested reviews. Run it on a real display as well as headless: nested Window focus is explicitly NOT_RUN with the dummy renderer. `test_settings_language_input` exercises both terminal Settings and F10 using viewport input and checks language/progress continuity. `test_creation_lab_return_input` enters the protected-work journal through the visible terminal menu and preserves the saved-work bytes through the complete round trip.

Render acceptance must inspect perspective on the room-mode glass, full-screen page controls and nested confirmation boundaries, including the return to the room. Use `--capture-size=1280x720` or `1600x900` with `scripts/capture-immersive-lab.gd`; its performance JSON reports rendered wall-frame samples, separately from native input acceptance.

### Overnight presentation regressions

- `test_component_reference_design`: explicit silhouettes from the supplied
  reference, distinct MUX/decoder/ALU profiles, full-shell row continuity, centered
  name/icon clearance, family tabs and unchanged source-bound frozen sampling.
- `test_component_reference_symbols`: source/sink silhouettes, lamp/junction
  semantic hit regions and preserved logic-gate identities. These are geometry
  checks, not native pixel or user-recognition acceptance.

- `test_component_palette_parity`: compares palette and placement previews with
  visible, settled GraphEdit nodes for all 23 logic kinds, configured constants
  and two source-bound frozen shapes. Checks real indexed ports, geometry, full
  card bounds and matching footprints; no player rewards or persistence writes.

- `test_lab_terminal_confirmation`: bilingual confirmation on the physical glass,
  projected screen coordinates, root-dispatched mouse/keyboard input, clipped
  content bounds, menu cancellation and quitting from room Settings. No actual
  quit or normal player save is performed.
- `test_room_page_skin_lifecycle`: repeated apply/revert/free/resize with listener
  counts; a closed page must not retain a callback capturing its freed rule.
- `test_component_placement_flow`: four zoom levels, scroll, snap and unsnapped
  precision, immediate ghost transforms, pointer exclusion and cancellation.

- `test_component_visual_geometry`: every sampled module-row boundary and pin
  endpoint shares geometry; no simulation behavior is tested by this suite.
- `test_operation_coach_layout`: both locales at compact and wide coach sizes.
- `test_lab_navigation_soak`: repeated real terminal feature callbacks and root
  Escape, with both reduced and full motion; reports retained/orphan node counts.
  Headless frame timing is not a native FPS or visual-smoothness measurement.
- `python3 scripts/test-verify-process.py`: verifier child timeout/error handling.
  An unrecoverable `SCRIPT ERROR:` now stops only that verifier child promptly;
  the retained log and failed result are not suppressed.
- `python3 scripts/test-package-structure.py`: synthetic PE/PCK validation only.

`scripts/package-verified-playtest.py` accepts a completed, fully passed isolated
verifier run plus an already trusted official Godot 4.7.1 Windows release template.
It copies that snapshot to a fresh directory, bootstraps font imports, removes only
the verifier's temporary user-directory override, exports the existing Windows
preset and records executable/PCK hashes. It rejects partial or failed runs and
never overwrites an existing package directory. A successful export is not native
graphical acceptance or evidence that the game is competition-ready.


Finale and handbook checks:

- `test_ending_cinematic`: successful final-task Keep after UI refresh, earlier saves, empty names, failed-save rollback, legacy reload and automated history protection.
- `test_cinematics`: all four complete decoder playbacks, history, pause and recovery. Its verifier timeout is 300 seconds to accommodate full authored runtimes.
- `test_handbook_diagrams`: bilingual concept bindings and narrow/wide vector diagram text bounds; reading grants no progress.
- `test_late_handbook_access`: four workbenches, task context, Escape, settings priority, language rebuild and unchanged drafts. `--handbook-capture` saves actual frames in the isolated user directory.
- `test_learning_handbook` and `test_yi_introduction_media`: progressive concepts, quick reference, unchanged progression, three opening steps and fixed actions at small viewport sizes.

## Saved-work room presentation — 2026-10-24

Run `test_room_skin_dynamic_descendants`, `test_room_page_skin_lifecycle`, and
`test_lab_saved_work_window` with an isolated user directory. The dynamic test
hooks the actual laboratory room-origin listener before adding controls and a
real saved-work viewer. A synchronous generated-rule limit fails safely rather
than allowing an infinite deferred chain to starve the test. Independent child
Windows keep their complete themes; room styling does not cross that boundary.
The window fixture earns a valid bounded work through the real candidate APIs;
it does not claim an end-user playthrough. Native acceptance must separately
open the physical works wall, inspect both locales and popups, close/reopen the
viewer, check focus and bounded memory, and verify unchanged saved-work bytes.

## VPS staging HTTPS

Use the [feedback connectivity runbook](../distribution/feedback-connectivity.md)
to verify the exported macOS Test Edition against the isolated VPS staging receiver.
The probe requires a matching visible receipt, an SSH read-only SQLite query, and
verified deletion of that synthetic row. Loopback CI and private SSH-forwarded
HTTPS evidence have separate acceptance scopes.
