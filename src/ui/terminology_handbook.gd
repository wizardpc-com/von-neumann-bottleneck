class_name TerminologyHandbook
extends Control

const UiTypographyType = preload("res://src/ui/ui_typography.gd")
const TerminologyDiagramType = preload("res://src/ui/terminology_diagram.gd")
const PrologueCatalogType = preload("res://src/hardware_foundations/prologue_level_catalog.gd")
const SystemCatalogType = preload("res://src/system_lab/system_level_catalog.gd")
const LocalityCatalogType = preload("res://src/locality_chapter/locality_level_catalog.gd")
const SecondActTasks = preload("res://src/campaign/second_act_tasks.gd")
const CreationCatalog = preload("res://experiments/creation/catalog.gd")

# Availability follows the first playable lesson that needs the concept.
const LESSON_TERMS := {
	&"representation:mixed_scan": [&"block_representation", &"raw_rle"],
	&"representation:prepare_once": [&"online_preparation"],
	&"service:move_state": [&"persistent_state", &"dirty_writeback", &"quantization"],
	&"service:prompt_response": [&"response_latency"],
	&"prediction:regular": [&"address_prediction"],
	&"creation:C1_restore": [&"context_model", &"predictive_packet"],
	&"creation:C2_cost": [&"packet_cost"],
	&"creation:P1_commit": [&"commit_reveal"],
	&"creation:P2_memory": [&"context_history"],
	&"creation:P3_check": [&"frozen_check"],
	&"creation:G1_feedback": [&"output_feedback", &"work_recipe"],
	&"layout:fields": [&"data_layout"],
	&"layout:hot_cold": [&"field_group"],
	&"layout:relocation": [&"copy_cost"],
	&"layout:batches": [&"bounded_batch"],

	&"overlap:arrival": [&"async_transfer", &"request_queue"],
	&"overlap:buffers": [&"double_buffer"],
	&"overlap:backpressure": [&"backpressure"],
	&"overlap:prefetch": [&"prefetch"],
	&"overlap:distance": [&"prefetch_distance"],
	&"hardware:tutorial": [&"operation_wiring", &"operation_review", &"operation_navigation", &"bit_width", &"bit", &"signal", &"low_level", &"high_level", &"high_impedance", &"short_circuit", &"logic_gate", &"not_gate", &"input_output", &"port", &"wire", &"junction", &"tick", &"test_bench", &"debug_run", &"official_test", &"trace", &"clock_period", &"topology", &"truth_table"],
	&"hardware:half_adder": [&"binary", &"and_gate", &"or_gate", &"xor_gate", &"abstraction", &"encapsulation", &"half_adder", &"sum", &"carry"],
	&"hardware:full_adder": [&"full_adder", &"cin_cout"],
	&"hardware:selector": [&"multiplexer"],
	&"hardware:alu": [ &"alu", &"opcode", &"wraparound"],
	&"hardware:latch": [&"nor_gate", &"combinational_loop", &"latch", &"sr_latch", &"set_reset"],
	&"hardware:register": [&"d_q", &"register"],
	&"hardware:ram": [&"decoder", &"address_write", &"ram"],
	&"hardware:cpu": [&"cpu", &"accumulator", &"controller", &"data_path", &"load", &"store", &"immediate", &"program"],
	&"system:assembly": [&"bus", &"dsl", &"apply", &"workload", &"cycle", &"latency"],
	&"system:cpu_speed": [&"throughput", &"cpu_wait", &"profiler", &"prediction", &"baseline", &"controlled_change", &"before_after", &"deterministic"],
	&"system:bus_width": [&"bandwidth", &"serialization"],
	&"system:bottleneck": [&"bottleneck", &"hardware_cost"],
	&"locality:distant_reads": [&"data_request"],
	&"locality:nearby_storage": [&"cache", &"cache_line", &"hit", &"miss", &"fill"],
	&"locality:cache_failure": [&"evict"],
	&"locality:access_order": [&"locality", &"spatial_locality", &"temporal_locality", &"access_order", &"row_first", &"column_first"],
	&"locality:working_set": [&"working_set", &"pass", &"work_group"],
	&"locality:blocking": [&"blocking", &"tiling"],
}

const RECOMMENDED := {
	&"representation:mixed_scan": [&"block_representation", &"raw_rle"],
	&"representation:interior_hotspots": [&"block_representation", &"raw_rle"],
	&"representation:dense_sparse": [&"block_representation", &"raw_rle"],
	&"representation:prepare_once": [&"online_preparation", &"raw_rle"],
	&"representation:cross_assets": [&"block_representation", &"raw_rle", &"controlled_change"],
	&"service:move_state": [&"persistent_state", &"dirty_writeback"],
	&"service:prompt_response": [&"response_latency", &"dirty_writeback"],
	&"service:one_plan": [&"quantization", &"response_latency", &"dirty_writeback"],
	&"prediction:regular": [&"address_prediction"],
	&"prediction:changed": [&"address_prediction"],
	&"prediction:alternating": [&"address_prediction"],
	&"creation:C1_restore": [&"context_model", &"predictive_packet"],
	&"creation:C2_cost": [&"packet_cost", &"predictive_packet", &"context_model"],
	&"creation:C3_conditions": [&"packet_cost", &"context_model", &"predictive_packet"],
	&"creation:P1_commit": [&"commit_reveal", &"context_model"],
	&"creation:P2_memory": [&"context_history", &"commit_reveal", &"context_model"],
	&"creation:P3_check": [&"frozen_check", &"commit_reveal", &"context_model"],
	&"creation:G1_feedback": [&"output_feedback", &"context_model"],
	&"creation:G2_intent": [&"work_recipe", &"output_feedback", &"context_model"],
	&"creation:G3_keep": [&"work_recipe", &"output_feedback"],
	&"layout:fields": [&"data_layout"],
	&"layout:hot_cold": [&"field_group"],
	&"layout:relocation": [&"copy_cost"],
	&"layout:batches": [&"bounded_batch"],

	&"hardware:tutorial": [&"signal", &"not_gate", &"wire"],
	&"hardware:half_adder": [&"binary", &"half_adder", &"xor_gate"],
	&"hardware:full_adder": [&"full_adder", &"cin_cout", &"encapsulation"],
	&"hardware:alu": [&"bit_width", &"opcode", &"multiplexer"],
	&"hardware:latch": [&"sr_latch", &"set_reset"],
	&"hardware:register": [&"register", &"d_q"],
	&"hardware:ram": [&"decoder", &"address_write", &"ram"],
	&"hardware:cpu": [&"accumulator", &"controller", &"program"],
	&"hardware:load_store": [&"load", &"store"],
	&"hardware:selector": [&"multiplexer", &"signal"],
	&"hardware:delay": [&"register", &"d_q"],
	&"hardware:selector4": [&"multiplexer", &"signal"],
	&"hardware:parity": [&"xor_gate", &"bit"],
	&"hardware:alarm": [&"sr_latch", &"set_reset"],
	&"system:assembly": [&"bus", &"apply", &"latency"],
	&"system:cpu_speed": [&"cpu_wait", &"controlled_change", &"profiler"],
	&"system:ram_wait": [&"latency", &"cpu_wait"],
	&"system:bus_width": [&"bandwidth", &"serialization"],
	&"system:bottleneck": [&"bottleneck", &"hardware_cost"],
	&"system:read_once": [&"load", &"accumulator"],
	&"system:two_orders": [&"bottleneck", &"hardware_cost"],
	&"locality:distant_reads": [&"data_request", &"latency"],
	&"locality:nearby_storage": [&"cache", &"hit", &"miss"],
	&"locality:cache_failure": [&"evict", &"cache_line"],
	&"locality:access_order": [&"access_order", &"spatial_locality"],
	&"locality:working_set": [&"working_set", &"pass"],
	&"locality:blocking": [&"blocking", &"tiling"],
	&"locality:capstone": [&"working_set", &"blocking", &"bottleneck"],
	&"overlap:arrival": [&"async_transfer", &"bit_width"],
	&"overlap:buffers": [&"double_buffer", &"request_queue"],
	&"overlap:backpressure": [&"backpressure", &"double_buffer"],
	&"overlap:prefetch": [&"prefetch", &"request_queue"],
	&"overlap:distance": [&"prefetch_distance", &"evict"],
	&"overlap:synthesis": [&"double_buffer", &"prefetch_distance", &"bottleneck"],
}

const BACKDROP := Color("050a12", 0.78)
const PANEL := Color("111b2c")
const PANEL_DARK := Color("0b1322")
const ACCENT := Color("7fcbd6")
const GOOD := Color("7fd8a4")
const MUTED := Color("8fa3ad")
const TEXT := Color("e2ebef")
const ENTRY_BUTTON_WIDTH := 118.0

const CATEGORIES: Array[Dictionary] = [
	{"id": &"later", "key": &"terminology.category.later"},
	{"id": &"layout", "key": &"terminology.category.layout"},
	{"id": &"overlap", "key": &"terminology.category.overlap"},
	{"id": &"basics", "key": &"terminology.category.basics"},
	{"id": &"hardware", "key": &"terminology.category.hardware"},
	{"id": &"system", "key": &"terminology.category.system"},
	{"id": &"locality", "key": &"terminology.category.locality"},
]

const DIRECTORIES: Array[Dictionary] = [
	{"id": &"operations", "category": &"basics", "key": &"terminology.directory.operations", "terms": [&"operation_wiring", &"operation_review", &"operation_navigation"]},
	{"id": &"representation", "category": &"later", "key": &"terminology.directory.representation", "terms": [&"block_representation", &"raw_rle", &"online_preparation"]},
	{"id": &"service", "category": &"later", "key": &"terminology.directory.service", "terms": [&"persistent_state", &"dirty_writeback", &"response_latency", &"quantization"]},
	{"id": &"prediction", "category": &"later", "key": &"terminology.directory.prediction", "terms": [&"address_prediction"]},
	{"id": &"creation", "category": &"later", "key": &"terminology.directory.creation", "terms": [&"context_model", &"predictive_packet", &"packet_cost", &"commit_reveal", &"context_history", &"frozen_check", &"output_feedback", &"work_recipe"]},
	{"id": &"layout", "category": &"layout", "key": &"terminology.category.layout", "terms": [&"data_layout",&"field_group",&"copy_cost",&"bounded_batch"]},
	{"id": &"overlap", "category": &"overlap", "key": &"terminology.category.overlap", "terms": [&"async_transfer", &"double_buffer", &"backpressure", &"prefetch", &"prefetch_distance", &"request_queue"]},
	{"id": &"signals", "category": &"basics", "key": &"terminology.directory.signals", "terms": [&"bit_width", &"bit", &"binary", &"signal", &"low_level", &"high_level", &"high_impedance", &"short_circuit"]},
	{"id": &"logic", "category": &"basics", "key": &"terminology.directory.logic", "terms": [&"logic_gate", &"not_gate", &"and_gate", &"or_gate", &"xor_gate", &"nor_gate"]},
	{"id": &"circuit", "category": &"basics", "key": &"terminology.directory.circuit", "terms": [&"input_output", &"port", &"wire", &"junction", &"combinational_loop", &"tick", &"truth_table", &"topology"]},
	{"id": &"testing", "category": &"basics", "key": &"terminology.directory.testing", "terms": [&"test_bench", &"debug_run", &"official_test", &"trace", &"clock_period", &"abstraction", &"encapsulation"]},
	{"id": &"arithmetic", "category": &"hardware", "key": &"terminology.directory.arithmetic", "terms": [&"half_adder", &"sum", &"carry", &"full_adder", &"cin_cout"]},
	{"id": &"processing", "category": &"hardware", "key": &"terminology.directory.processing", "terms": [&"multiplexer", &"alu", &"opcode", &"decoder", &"controller", &"data_path"]},
	{"id": &"storage", "category": &"hardware", "key": &"terminology.directory.storage", "terms": [&"latch", &"sr_latch", &"set_reset", &"d_q", &"register", &"address_write", &"ram"]},
	{"id": &"computer", "category": &"hardware", "key": &"terminology.directory.computer", "terms": [&"cpu", &"bus", &"accumulator", &"load", &"store", &"immediate", &"wraparound"]},
	{"id": &"programs", "category": &"system", "key": &"terminology.directory.programs", "terms": [&"program", &"dsl", &"apply", &"workload"]},
	{"id": &"metrics", "category": &"system", "key": &"terminology.directory.metrics", "terms": [&"cycle", &"latency", &"bandwidth", &"throughput", &"serialization", &"cpu_wait"]},
	{"id": &"diagnosis", "category": &"system", "key": &"terminology.directory.diagnosis", "terms": [&"profiler", &"prediction", &"baseline", &"controlled_change", &"bottleneck", &"hardware_cost", &"before_after", &"deterministic"]},
	{"id": &"cache", "category": &"locality", "key": &"terminology.directory.cache", "terms": [&"cache", &"cache_line", &"hit", &"miss", &"evict", &"fill"]},
	{"id": &"locality", "category": &"locality", "key": &"terminology.directory.locality", "terms": [&"locality", &"spatial_locality", &"temporal_locality", &"access_order", &"row_first", &"column_first"]},
	{"id": &"optimization", "category": &"locality", "key": &"terminology.directory.optimization", "terms": [&"working_set", &"pass", &"work_group", &"blocking", &"tiling", &"data_request"]},
]

const TERMS: Array[Dictionary] = [
	{"id": &"packet_cost", "category": &"later", "title": &"terminology.term.packet_cost.title", "body": &"terminology.term.packet_cost.body", "example": &"terminology.term.packet_cost.example", "diagram": &"packet_cost"},
	{"id": &"context_history", "category": &"later", "title": &"terminology.term.context_history.title", "body": &"terminology.term.context_history.body", "example": &"terminology.term.context_history.example", "diagram": &"context_history"},
	{"id": &"frozen_check", "category": &"later", "title": &"terminology.term.frozen_check.title", "body": &"terminology.term.frozen_check.body", "example": &"terminology.term.frozen_check.example", "diagram": &"frozen_check"},
	{"id": &"operation_navigation", "category": &"basics", "title": &"terminology.term.operation_navigation.title", "body": &"terminology.term.operation_navigation.body", "diagram": &"operation_navigation"},
	{"id": &"operation_wiring", "category": &"basics", "title": &"terminology.term.operation_wiring.title", "body": &"terminology.term.operation_wiring.body", "diagram": &"operation_wiring"},
	{"id": &"operation_review", "category": &"basics", "title": &"terminology.term.operation_review.title", "body": &"terminology.term.operation_review.body", "diagram": &"operation_review"},
	{"id": &"block_representation", "category": &"later", "title": &"terminology.term.block_representation.title", "body": &"terminology.term.block_representation.body", "example": &"terminology.term.block_representation.example", "diagram": &"block_representation"},
	{"id": &"raw_rle", "category": &"later", "title": &"terminology.term.raw_rle.title", "body": &"terminology.term.raw_rle.body", "example": &"terminology.term.raw_rle.example", "diagram": &"raw_rle"},
	{"id": &"online_preparation", "category": &"later", "title": &"terminology.term.online_preparation.title", "body": &"terminology.term.online_preparation.body", "diagram": &"online_preparation"},
	{"id": &"persistent_state", "category": &"later", "title": &"terminology.term.persistent_state.title", "body": &"terminology.term.persistent_state.body", "diagram": &"persistent_state"},
	{"id": &"dirty_writeback", "category": &"later", "title": &"terminology.term.dirty_writeback.title", "body": &"terminology.term.dirty_writeback.body", "diagram": &"dirty_writeback"},
	{"id": &"response_latency", "category": &"later", "title": &"terminology.term.response_latency.title", "body": &"terminology.term.response_latency.body", "example": &"terminology.term.response_latency.example", "diagram": &"response_latency"},
	{"id": &"quantization", "category": &"later", "title": &"terminology.term.quantization.title", "body": &"terminology.term.quantization.body", "diagram": &"quantization"},
	{"id": &"address_prediction", "category": &"later", "title": &"terminology.term.address_prediction.title", "body": &"terminology.term.address_prediction.body", "diagram": &"address_prediction"},
	{"id": &"context_model", "category": &"later", "title": &"terminology.term.context_model.title", "body": &"terminology.term.context_model.body", "diagram": &"context_model"},
	{"id": &"predictive_packet", "category": &"later", "title": &"terminology.term.predictive_packet.title", "body": &"terminology.term.predictive_packet.body", "diagram": &"predictive_packet"},
	{"id": &"commit_reveal", "category": &"later", "title": &"terminology.term.commit_reveal.title", "body": &"terminology.term.commit_reveal.body", "diagram": &"commit_reveal"},
	{"id": &"output_feedback", "category": &"later", "title": &"terminology.term.output_feedback.title", "body": &"terminology.term.output_feedback.body", "diagram": &"output_feedback"},
	{"id": &"work_recipe", "category": &"later", "title": &"terminology.term.work_recipe.title", "body": &"terminology.term.work_recipe.body", "example": &"terminology.term.work_recipe.example", "diagram": &"work_recipe"},
	{"id": &"data_layout", "category": &"layout", "title": &"terminology.term.data_layout.title", "body": &"terminology.term.data_layout.body", "diagram": &"layout_data_layout"},
	{"id": &"field_group", "category": &"layout", "title": &"terminology.term.field_group.title", "body": &"terminology.term.field_group.body", "diagram": &"layout_field_group"},
	{"id": &"copy_cost", "category": &"layout", "title": &"terminology.term.copy_cost.title", "body": &"terminology.term.copy_cost.body", "diagram": &"layout_copy_cost"},
	{"id": &"bounded_batch", "category": &"layout", "title": &"terminology.term.bounded_batch.title", "body": &"terminology.term.bounded_batch.body", "diagram": &"layout_bounded_batch"},

	{"id": &"bit_width", "category": &"basics", "title": &"terminology.term.bit_width.title", "body": &"terminology.term.bit_width.body", "diagram": &"widths"},
	{"id": &"async_transfer", "category": &"overlap", "title": &"terminology.term.async_transfer.title", "body": &"terminology.term.async_transfer.body", "example": &"terminology.term.async_transfer.example", "diagram": &"arrival"},
	{"id": &"double_buffer", "category": &"overlap", "title": &"terminology.term.double_buffer.title", "body": &"terminology.term.double_buffer.body", "example": &"terminology.term.double_buffer.example", "diagram": &"double_buffer"},
	{"id": &"backpressure", "category": &"overlap", "title": &"terminology.term.backpressure.title", "body": &"terminology.term.backpressure.body", "diagram": &"buffer_states"},
	{"id": &"prefetch", "category": &"overlap", "title": &"terminology.term.prefetch.title", "body": &"terminology.term.prefetch.body", "diagram": &"prefetch"},
	{"id": &"prefetch_distance", "category": &"overlap", "title": &"terminology.term.prefetch_distance.title", "body": &"terminology.term.prefetch_distance.body", "diagram": &"prefetch_distance"},
	{"id": &"request_queue", "category": &"overlap", "title": &"terminology.term.request_queue.title", "body": &"terminology.term.request_queue.body", "diagram": &"queue"},

	{"id": &"bit", "category": &"basics", "title": &"terminology.term.bit.title", "body": &"terminology.term.bit.body", "diagram": &"signal"},
	{"id": &"binary", "category": &"basics", "title": &"terminology.term.binary.title", "body": &"terminology.term.binary.body", "diagram": &"binary", "example": &"terminology.term.binary.example"},
	{"id": &"signal", "category": &"basics", "title": &"terminology.term.signal.title", "body": &"terminology.term.signal.body", "diagram": &"signal", "example": &"terminology.term.signal.example"},
	{"id": &"low_level", "category": &"basics", "title": &"terminology.term.low_level.title", "body": &"terminology.term.low_level.body", "diagram": &"signal"},
	{"id": &"high_level", "category": &"basics", "title": &"terminology.term.high_level.title", "body": &"terminology.term.high_level.body", "diagram": &"signal"},
	{"id": &"high_impedance", "category": &"basics", "title": &"terminology.term.high_impedance.title", "body": &"terminology.term.high_impedance.body", "diagram": &"high_impedance"},
	{"id": &"short_circuit", "category": &"basics", "title": &"terminology.term.short_circuit.title", "body": &"terminology.term.short_circuit.body", "diagram": &"short_circuit"},
	{"id": &"logic_gate", "category": &"basics", "title": &"terminology.term.logic_gate.title", "body": &"terminology.term.logic_gate.body"},
	{"id": &"not_gate", "category": &"basics", "title": &"terminology.term.not_gate.title", "body": &"terminology.term.not_gate.body", "diagram": &"gate_not"},
	{"id": &"and_gate", "category": &"basics", "title": &"terminology.term.and_gate.title", "body": &"terminology.term.and_gate.body", "diagram": &"gate_and"},
	{"id": &"or_gate", "category": &"basics", "title": &"terminology.term.or_gate.title", "body": &"terminology.term.or_gate.body", "diagram": &"gate_or"},
	{"id": &"xor_gate", "category": &"basics", "title": &"terminology.term.xor_gate.title", "body": &"terminology.term.xor_gate.body", "diagram": &"gate_xor"},
	{"id": &"nor_gate", "category": &"basics", "title": &"terminology.term.nor_gate.title", "body": &"terminology.term.nor_gate.body", "diagram": &"gate_nor"},
	{"id": &"input_output", "category": &"basics", "title": &"terminology.term.input_output.title", "body": &"terminology.term.input_output.body"},
	{"id": &"port", "category": &"basics", "title": &"terminology.term.port.title", "body": &"terminology.term.port.body", "diagram": &"port"},
	{"id": &"wire", "category": &"basics", "title": &"terminology.term.wire.title", "body": &"terminology.term.wire.body", "diagram": &"junction", "example": &"terminology.term.junction.example"},
	{"id": &"junction", "category": &"basics", "title": &"terminology.term.junction.title", "body": &"terminology.term.junction.body", "diagram": &"junction", "example": &"terminology.term.junction.example"},
	{"id": &"combinational_loop", "category": &"basics", "title": &"terminology.term.combinational_loop.title", "body": &"terminology.term.combinational_loop.body"},
	{"id": &"tick", "category": &"basics", "title": &"terminology.term.tick.title", "body": &"terminology.term.tick.body"},
	{"id": &"truth_table", "category": &"basics", "title": &"terminology.term.truth_table.title", "body": &"terminology.term.truth_table.body", "diagram": &"truth_table"},
	{"id": &"topology", "category": &"basics", "title": &"terminology.term.topology.title", "body": &"terminology.term.topology.body"},
	{"id": &"test_bench", "category": &"basics", "title": &"terminology.term.test_bench.title", "body": &"terminology.term.test_bench.body"},
	{"id": &"debug_run", "category": &"basics", "title": &"terminology.term.debug_run.title", "body": &"terminology.term.debug_run.body"},
	{"id": &"official_test", "category": &"basics", "title": &"terminology.term.official_test.title", "body": &"terminology.term.official_test.body"},
	{"id": &"trace", "category": &"basics", "title": &"terminology.term.trace.title", "body": &"terminology.term.trace.body"},
	{"id": &"clock_period", "category": &"basics", "title": &"terminology.term.clock_period.title", "body": &"terminology.term.clock_period.body"},
	{"id": &"abstraction", "category": &"basics", "title": &"terminology.term.abstraction.title", "body": &"terminology.term.abstraction.body"},
	{"id": &"encapsulation", "category": &"basics", "title": &"terminology.term.encapsulation.title", "body": &"terminology.term.encapsulation.body"},

	{"id": &"half_adder", "category": &"hardware", "title": &"terminology.term.half_adder.title", "body": &"terminology.term.half_adder.body", "diagram": &"half_adder", "example": &"terminology.term.half_adder.example"},
	{"id": &"sum", "category": &"hardware", "title": &"terminology.term.sum.title", "body": &"terminology.term.sum.body", "diagram": &"half_adder", "example": &"terminology.term.half_adder.example"},
	{"id": &"carry", "category": &"hardware", "title": &"terminology.term.carry.title", "body": &"terminology.term.carry.body", "diagram": &"half_adder", "example": &"terminology.term.half_adder.example"},
	{"id": &"full_adder", "category": &"hardware", "title": &"terminology.term.full_adder.title", "body": &"terminology.term.full_adder.body"},
	{"id": &"cin_cout", "category": &"hardware", "title": &"terminology.term.cin_cout.title", "body": &"terminology.term.cin_cout.body"},
	{"id": &"multiplexer", "category": &"hardware", "title": &"terminology.term.multiplexer.title", "body": &"terminology.term.multiplexer.body", "example": &"terminology.term.multiplexer.example", "diagram": &"multiplexer"},
	{"id": &"alu", "category": &"hardware", "title": &"terminology.term.alu.title", "body": &"terminology.term.alu.body", "example": &"terminology.term.alu.example", "diagram": &"alu"},
	{"id": &"opcode", "category": &"hardware", "title": &"terminology.term.opcode.title", "body": &"terminology.term.opcode.body", "diagram": &"opcode", "example": &"terminology.term.opcode.example"},
	{"id": &"latch", "category": &"hardware", "title": &"terminology.term.latch.title", "body": &"terminology.term.latch.body", "diagram": &"sr_latch", "example": &"terminology.term.sr_latch.example"},
	{"id": &"sr_latch", "category": &"hardware", "title": &"terminology.term.sr_latch.title", "body": &"terminology.term.sr_latch.body", "example": &"terminology.term.sr_latch.example", "diagram": &"sr_latch"},
	{"id": &"set_reset", "category": &"hardware", "title": &"terminology.term.set_reset.title", "body": &"terminology.term.set_reset.body", "diagram": &"sr_latch", "example": &"terminology.term.sr_latch.example"},
	{"id": &"d_q", "category": &"hardware", "title": &"terminology.term.d_q.title", "body": &"terminology.term.d_q.body", "diagram": &"register", "example": &"terminology.term.register.example"},
	{"id": &"register", "category": &"hardware", "title": &"terminology.term.register.title", "body": &"terminology.term.register.body", "diagram": &"register", "example": &"terminology.term.register.example"},
	{"id": &"decoder", "category": &"hardware", "title": &"terminology.term.decoder.title", "body": &"terminology.term.decoder.body", "example": &"terminology.term.decoder.example", "diagram": &"decoder"},
	{"id": &"address_write", "category": &"hardware", "title": &"terminology.term.address_write.title", "body": &"terminology.term.address_write.body"},
	{"id": &"ram", "category": &"hardware", "title": &"terminology.term.ram.title", "body": &"terminology.term.ram.body"},
	{"id": &"cpu", "category": &"hardware", "title": &"terminology.term.cpu.title", "body": &"terminology.term.cpu.body", "diagram": &"accumulator", "example": &"terminology.term.accumulator.example"},
	{"id": &"bus", "category": &"hardware", "title": &"terminology.term.bus.title", "body": &"terminology.term.bus.body", "example": &"terminology.term.bus.example", "diagram": &"serialization"},
	{"id": &"accumulator", "category": &"hardware", "title": &"terminology.term.accumulator.title", "body": &"terminology.term.accumulator.body", "example": &"terminology.term.accumulator.example", "diagram": &"accumulator"},
	{"id": &"controller", "category": &"hardware", "title": &"terminology.term.controller.title", "body": &"terminology.term.controller.body"},
	{"id": &"data_path", "category": &"hardware", "title": &"terminology.term.data_path.title", "body": &"terminology.term.data_path.body"},
	{"id": &"load", "category": &"hardware", "title": &"terminology.term.load.title", "body": &"terminology.term.load.body"},
	{"id": &"store", "category": &"hardware", "title": &"terminology.term.store.title", "body": &"terminology.term.store.body"},
	{"id": &"immediate", "category": &"hardware", "title": &"terminology.term.immediate.title", "body": &"terminology.term.immediate.body"},
	{"id": &"wraparound", "category": &"hardware", "title": &"terminology.term.wraparound.title", "body": &"terminology.term.wraparound.body"},

	{"id": &"program", "category": &"system", "title": &"terminology.term.program.title", "body": &"terminology.term.program.body"},
	{"id": &"dsl", "category": &"system", "title": &"terminology.term.dsl.title", "body": &"terminology.term.dsl.body"},
	{"id": &"apply", "category": &"system", "title": &"terminology.term.apply.title", "body": &"terminology.term.apply.body"},
	{"id": &"workload", "category": &"system", "title": &"terminology.term.workload.title", "body": &"terminology.term.workload.body"},
	{"id": &"cycle", "category": &"system", "title": &"terminology.term.cycle.title", "body": &"terminology.term.cycle.body"},
	{"id": &"latency", "category": &"system", "title": &"terminology.term.latency.title", "body": &"terminology.term.latency.body"},
	{"id": &"bandwidth", "category": &"system", "title": &"terminology.term.bandwidth.title", "body": &"terminology.term.bandwidth.body"},
	{"id": &"throughput", "category": &"system", "title": &"terminology.term.throughput.title", "body": &"terminology.term.throughput.body"},
	{"id": &"serialization", "category": &"system", "title": &"terminology.term.serialization.title", "body": &"terminology.term.serialization.body", "example": &"terminology.term.serialization.example", "diagram": &"serialization"},
	{"id": &"cpu_wait", "category": &"system", "title": &"terminology.term.cpu_wait.title", "body": &"terminology.term.cpu_wait.body", "example": &"terminology.term.cpu_wait.example", "diagram": &"cpu_wait"},
	{"id": &"profiler", "category": &"system", "title": &"terminology.term.profiler.title", "body": &"terminology.term.profiler.body"},
	{"id": &"prediction", "category": &"system", "title": &"terminology.term.prediction.title", "body": &"terminology.term.prediction.body"},
	{"id": &"baseline", "category": &"system", "title": &"terminology.term.baseline.title", "body": &"terminology.term.baseline.body"},
	{"id": &"controlled_change", "category": &"system", "title": &"terminology.term.controlled_change.title", "body": &"terminology.term.controlled_change.body"},
	{"id": &"bottleneck", "category": &"system", "title": &"terminology.term.bottleneck.title", "body": &"terminology.term.bottleneck.body", "example": &"terminology.term.bottleneck.example", "diagram": &"bottleneck"},
	{"id": &"hardware_cost", "category": &"system", "title": &"terminology.term.hardware_cost.title", "body": &"terminology.term.hardware_cost.body"},
	{"id": &"before_after", "category": &"system", "title": &"terminology.term.before_after.title", "body": &"terminology.term.before_after.body"},
	{"id": &"deterministic", "category": &"system", "title": &"terminology.term.deterministic.title", "body": &"terminology.term.deterministic.body"},

	{"id": &"cache", "category": &"locality", "title": &"terminology.term.cache.title", "body": &"terminology.term.cache.body", "example": &"terminology.term.cache.example", "diagram": &"cache"},
	{"id": &"cache_line", "category": &"locality", "title": &"terminology.term.cache_line.title", "body": &"terminology.term.cache_line.body"},
	{"id": &"hit", "category": &"locality", "title": &"terminology.term.hit.title", "body": &"terminology.term.hit.body"},
	{"id": &"miss", "category": &"locality", "title": &"terminology.term.miss.title", "body": &"terminology.term.miss.body"},
	{"id": &"evict", "category": &"locality", "title": &"terminology.term.evict.title", "body": &"terminology.term.evict.body"},
	{"id": &"fill", "category": &"locality", "title": &"terminology.term.fill.title", "body": &"terminology.term.fill.body"},
	{"id": &"locality", "category": &"locality", "title": &"terminology.term.locality.title", "body": &"terminology.term.locality.body"},
	{"id": &"spatial_locality", "category": &"locality", "title": &"terminology.term.spatial_locality.title", "body": &"terminology.term.spatial_locality.body"},
	{"id": &"temporal_locality", "category": &"locality", "title": &"terminology.term.temporal_locality.title", "body": &"terminology.term.temporal_locality.body"},
	{"id": &"access_order", "category": &"locality", "title": &"terminology.term.access_order.title", "body": &"terminology.term.access_order.body"},
	{"id": &"row_first", "category": &"locality", "title": &"terminology.term.row_first.title", "body": &"terminology.term.row_first.body"},
	{"id": &"column_first", "category": &"locality", "title": &"terminology.term.column_first.title", "body": &"terminology.term.column_first.body"},
	{"id": &"working_set", "category": &"locality", "title": &"terminology.term.working_set.title", "body": &"terminology.term.working_set.body", "example": &"terminology.term.working_set.example", "diagram": &"working_set"},
	{"id": &"pass", "category": &"locality", "title": &"terminology.term.pass.title", "body": &"terminology.term.pass.body"},
	{"id": &"work_group", "category": &"locality", "title": &"terminology.term.work_group.title", "body": &"terminology.term.work_group.body"},
	{"id": &"blocking", "category": &"locality", "title": &"terminology.term.blocking.title", "body": &"terminology.term.blocking.body", "example": &"terminology.term.blocking.example", "diagram": &"blocking"},
	{"id": &"tiling", "category": &"locality", "title": &"terminology.term.tiling.title", "body": &"terminology.term.tiling.body"},
	{"id": &"data_request", "category": &"locality", "title": &"terminology.term.data_request.title", "body": &"terminology.term.data_request.body"},
]

var standalone_entry: bool = true
var entry_button: Button
var modal: ColorRect
var title_label: Label
var subtitle_label: Label
var learning_progress: ProgressBar
var search_edit: LineEdit
var category_selector: OptionButton
var recommended_toggle: Button
var context_lesson: StringName = &"hardware:tutorial"
var diagram_controls: HBoxContainer
var diagram_step_label: Label
var diagram_isolation_label: Label
var future_toggle: Button
var term_tree: Tree
var result_count_label: Label
var detail_category_label: Label
var detail_title_label: Label
var detail_body_label: RichTextLabel
var detail_scroll_container: ScrollContainer
var detail_diagram: TerminologyDiagramType
var detail_example_heading_label: Label
var detail_example_label: RichTextLabel
var footer_label: Label
var close_button: Button
var quick_start_button: Button
var visible_term_ids: Array[StringName] = []
var visible_term_items: Dictionary = {}
var experience_notes: Dictionary = {}
var available_term_ids: Array[StringName] = []
var _later_completed_tasks: Dictionary = {}
var prologue_catalog := PrologueCatalogType.new()
var system_catalog := SystemCatalogType.new()
var locality_catalog := LocalityCatalogType.new()


static func has_term(term_id: StringName) -> bool:
	for term: Dictionary in TERMS:
		if StringName(term.get("id", &"")) == term_id:
			return true
	return false


func _ready() -> void:
	name = "TerminologyHandbook"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 900
	_build_theme()
	_build_interface()
	# The open Handbook is a reading layer: level guidance steps aside under it.
	preload("res://src/ui/guide_stage.gd").mark_blocker(modal)
	Localization.locale_changed.connect(_on_locale_changed)
	_refresh_localized_copy()
	entry_button.visible = standalone_entry


func set_lesson(chapter: String, id: String) -> void:
	context_lesson = StringName(chapter+":"+id)
	recommended_toggle.set_pressed_no_signal(true)
	future_toggle.set_pressed_no_signal(false)
	search_edit.clear()
	category_selector.select(0)


var previous_focus: Control

func open_handbook(term_id: StringName = &"") -> void:
	if not is_open(): previous_focus = get_viewport().gui_get_focus_owner()
	modal.show()
	preload("res://src/ui/ui_motion.gd").reveal(modal.get_child(0).get_child(0))
	entry_button.hide()
	if not term_id.is_empty():
		recommended_toggle.set_pressed_no_signal(false)
		search_edit.clear()
		category_selector.select(0)
	_refresh_terms(term_id)
	search_edit.grab_focus()


func close_handbook() -> void:
	modal.hide()
	entry_button.visible = standalone_entry
	if is_instance_valid(previous_focus) and previous_focus.is_visible_in_tree(): previous_focus.grab_focus()
	elif standalone_entry: entry_button.grab_focus()
	previous_focus = null


func is_open() -> bool:
	return modal != null and modal.visible


func handle_escape(event: InputEvent) -> bool:
	if not is_open() or not event is InputEventKey:
		return false
	var key_event := event as InputEventKey
	if not key_event.pressed or key_event.echo or key_event.keycode != KEY_ESCAPE:
		return false
	var playtest: Node = get_node_or_null("/root/PlaytestData")
	if playtest != null and bool(playtest.get("_feedback_visible")): return false
	close_handbook()
	return true


func _build_theme() -> void:
	var handbook_theme := Theme.new()
	handbook_theme.default_font_size = UiTypographyType.BODY_SIZE
	for control_type: String in ["Label", "Button", "LineEdit", "OptionButton", "Tree"]:
		handbook_theme.set_color("font_color", control_type, TEXT)
	handbook_theme.set_color("font_placeholder_color", "LineEdit", MUTED)
	handbook_theme.set_color("font_selected_color", "Tree", TEXT)
	handbook_theme.set_color("font_hovered_color", "Tree", TEXT)
	handbook_theme.set_constant("separation", "VBoxContainer", 12)
	handbook_theme.set_constant("separation", "HBoxContainer", 14)
	handbook_theme.set_stylebox("panel", "PanelContainer", _stylebox(PANEL, 12, 1, Color("31425f"), 18.0))
	handbook_theme.set_stylebox("normal", "Button", _stylebox(Color("26334a"), 8, 1, Color("3a4d69"), 10.0))
	handbook_theme.set_stylebox("hover", "Button", _stylebox(Color("30435f"), 8, 2, ACCENT, 10.0))
	handbook_theme.set_stylebox("pressed", "Button", _stylebox(Color("17283e"), 8, 2, ACCENT, 10.0))
	handbook_theme.set_stylebox("normal", "LineEdit", _stylebox(PANEL_DARK, 8, 1, Color("31425f"), 10.0))
	handbook_theme.set_stylebox("focus", "LineEdit", _stylebox(PANEL_DARK, 8, 2, ACCENT, 10.0))
	handbook_theme.set_stylebox("panel", "Tree", _stylebox(PANEL_DARK, 8, 1, Color("263750"), 8.0))
	handbook_theme.set_stylebox("selected", "Tree", _stylebox(Color("1d4258"), 6, 1, ACCENT, 6.0))
	handbook_theme.set_stylebox("selected_focus", "Tree", _stylebox(Color("1d4258"), 6, 2, ACCENT, 6.0))
	preload("res://src/ui/instrument_theme.gd").apply_to(handbook_theme)
	theme = handbook_theme


func _build_interface() -> void:
	entry_button = Button.new()
	entry_button.name = "TerminologyButton"
	entry_button.custom_minimum_size = Vector2(ENTRY_BUTTON_WIDTH, UiTypographyType.TOOL_BUTTON_HEIGHT)
	entry_button.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	entry_button.offset_left = -132.0
	entry_button.offset_top = -56.0
	entry_button.offset_right = -14.0
	entry_button.offset_bottom = -12.0
	entry_button.add_theme_stylebox_override("normal", _stylebox(Color("26334a"), 7, 1, Color("354866"), 10.0))
	entry_button.add_theme_stylebox_override("hover", _stylebox(Color("30435f"), 7, 1, ACCENT, 10.0))
	entry_button.add_theme_stylebox_override("pressed", _stylebox(Color("17283e"), 7, 1, ACCENT, 10.0))
	entry_button.pressed.connect(open_handbook)
	add_child(entry_button)

	modal = ColorRect.new()
	modal.name = "TerminologyModal"
	modal.color = BACKDROP
	modal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	modal.mouse_filter = Control.MOUSE_FILTER_STOP
	modal.hide()
	add_child(modal)

	var shell := preload("res://src/ui/movable_dialog_panel.gd").new()
	shell.name = "HandbookPanel"
	modal.add_child(shell)
	var shell_box := VBoxContainer.new()
	shell.add_child(shell_box)

	var header := HBoxContainer.new()
	shell_box.add_child(header)
	var heading_box := VBoxContainer.new()
	heading_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(heading_box)
	title_label = Label.new()
	title_label.add_theme_font_size_override("font_size", UiTypographyType.TITLE_SIZE)
	title_label.add_theme_font_override("font", UiTypographyType.HEADING_FONT)
	title_label.add_theme_color_override("font_color", ACCENT)
	heading_box.add_child(title_label)
	subtitle_label = Label.new()
	subtitle_label.add_theme_color_override("font_color", MUTED)
	shell_box.add_child(subtitle_label)
	title_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	subtitle_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shell.setup(heading_box, Vector2(1180, 710))
	shell.docked_column_width = 1120
	learning_progress = ProgressBar.new()
	learning_progress.name = "HandbookLearningProgress"
	learning_progress.custom_minimum_size.y = 4.0
	learning_progress.show_percentage = false
	learning_progress.mouse_filter = Control.MOUSE_FILTER_IGNORE
	learning_progress.add_theme_stylebox_override("background", preload("res://src/ui/instrument_theme.gd").panel(Color("243945"), Color.TRANSPARENT, 2))
	learning_progress.add_theme_stylebox_override("fill", preload("res://src/ui/instrument_theme.gd").panel(ACCENT, Color.TRANSPARENT, 2))
	# A narrow progress rail; no control padding or extra interactive target.
	for style_name: String in ["background", "fill"]:
		var style := learning_progress.get_theme_stylebox(style_name) as StyleBoxFlat
		style.content_margin_left = 0.0
		style.content_margin_right = 0.0
		style.content_margin_top = 0.0
		style.content_margin_bottom = 0.0
	shell_box.add_child(learning_progress)
	close_button = Button.new()
	close_button.custom_minimum_size = Vector2(150.0, 44.0)
	close_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	close_button.pressed.connect(close_handbook)
	header.add_child(close_button)
	preload("res://src/lab/lab_terminal_pages.gd").style_header(header,title_label,close_button)
	quick_start_button = Button.new()
	quick_start_button.name = "HandbookQuickStart"
	quick_start_button.pressed.connect(func() -> void: open_handbook(&"operation_wiring"))
	quick_start_button.custom_minimum_size.y = 44
	quick_start_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER

	var filter_row := HBoxContainer.new()
	shell_box.add_child(filter_row)
	filter_row.add_child(quick_start_button)
	search_edit = LineEdit.new()
	search_edit.name = "TerminologySearch"
	search_edit.clear_button_enabled = true
	search_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	search_edit.text_changed.connect(func(_text: String) -> void: _refresh_terms())
	filter_row.add_child(search_edit)
	category_selector = OptionButton.new()
	category_selector.name = "TerminologyCategory"
	category_selector.fit_to_longest_item = false
	category_selector.custom_minimum_size.x = 245.0
	category_selector.item_selected.connect(func(_index: int) -> void: _refresh_terms())
	filter_row.add_child(category_selector)
	recommended_toggle = Button.new()
	recommended_toggle.toggle_mode = true
	recommended_toggle.button_pressed = true
	recommended_toggle.toggled.connect(func(_pressed: bool) -> void: _refresh_terms())
	filter_row.add_child(recommended_toggle)
	future_toggle = Button.new()
	future_toggle.name = "HandbookFutureTopics"
	future_toggle.toggle_mode = true
	future_toggle.toggled.connect(func(_pressed: bool) -> void: _refresh_terms())
	filter_row.add_child(future_toggle)

	var content_row := HBoxContainer.new()
	content_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	shell_box.add_child(content_row)
	var list_box := VBoxContainer.new()
	list_box.custom_minimum_size.x = 355.0
	list_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content_row.add_child(list_box)
	term_tree = Tree.new()
	term_tree.name = "TerminologyEntries"
	term_tree.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	term_tree.size_flags_vertical = Control.SIZE_EXPAND_FILL
	term_tree.hide_root = true
	term_tree.select_mode = Tree.SELECT_SINGLE
	term_tree.item_selected.connect(_on_term_selected)
	list_box.add_child(term_tree)
	result_count_label = Label.new()
	result_count_label.add_theme_color_override("font_color", MUTED)
	list_box.add_child(result_count_label)

	var detail_panel := PanelContainer.new()
	detail_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	detail_panel.add_theme_stylebox_override("panel", _stylebox(PANEL_DARK, 10, 1, Color("263750"), 22.0))
	content_row.add_child(detail_panel)
	detail_scroll_container = ScrollContainer.new()
	detail_scroll_container.name = "TerminologyDetailScroll"
	detail_scroll_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail_scroll_container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	detail_scroll_container.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	detail_scroll_container.follow_focus = true
	detail_panel.add_child(detail_scroll_container)
	var detail_box := VBoxContainer.new()
	detail_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail_scroll_container.add_child(detail_box)
	detail_category_label = Label.new()
	detail_category_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail_category_label.add_theme_color_override("font_color", GOOD)
	detail_box.add_child(detail_category_label)
	detail_title_label = Label.new()
	detail_title_label.add_theme_font_size_override("font_size", UiTypographyType.TITLE_SIZE)
	detail_title_label.add_theme_font_override("font", UiTypographyType.HEADING_FONT)
	detail_title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail_box.add_child(detail_title_label)
	var divider := HSeparator.new()
	detail_box.add_child(divider)
	detail_body_label = RichTextLabel.new()
	detail_body_label.name = "TerminologyDefinition"
	detail_body_label.bbcode_enabled = false
	detail_body_label.fit_content = true
	detail_body_label.scroll_active = false
	detail_body_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail_body_label.add_theme_font_size_override("normal_font_size", UiTypographyType.BODY_SIZE)
	detail_body_label.add_theme_color_override("default_color", TEXT)
	detail_box.add_child(detail_body_label)
	detail_diagram = TerminologyDiagramType.new()
	detail_diagram.name = "TerminologyDiagram"
	detail_diagram.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail_diagram.example_changed.connect(_refresh_diagram_controls)
	detail_box.add_child(detail_diagram)
	detail_box.move_child(detail_diagram,3)
	diagram_controls = HBoxContainer.new()
	detail_box.add_child(diagram_controls)
	detail_box.move_child(diagram_controls,4)
	for direction: int in [-1,1]:
		var step_button := Button.new()
		step_button.text = "←" if direction < 0 else "→"
		step_button.custom_minimum_size = Vector2(44,36)
		step_button.pressed.connect(func() -> void:
			detail_diagram.advance_example(direction))
		diagram_controls.add_child(step_button)
	diagram_step_label = Label.new()
	diagram_step_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	diagram_step_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	diagram_controls.add_child(diagram_step_label)
	diagram_isolation_label = Label.new()
	diagram_isolation_label.name = "PracticeIsolation"
	diagram_isolation_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	diagram_isolation_label.add_theme_color_override("font_color", MUTED)
	detail_box.add_child(diagram_isolation_label)
	detail_box.move_child(diagram_isolation_label, 5)
	detail_example_heading_label = Label.new()
	detail_example_heading_label.add_theme_font_size_override("font_size", UiTypographyType.SUBTITLE_SIZE)
	detail_example_heading_label.add_theme_font_override("font", UiTypographyType.HEADING_FONT)
	detail_example_heading_label.add_theme_color_override("font_color", GOOD)
	detail_box.add_child(detail_example_heading_label)
	detail_example_label = RichTextLabel.new()
	detail_example_label.name = "TerminologyExample"
	detail_example_label.bbcode_enabled = false
	detail_example_label.fit_content = true
	detail_example_label.scroll_active = false
	detail_example_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail_example_label.add_theme_font_size_override("normal_font_size", UiTypographyType.BODY_SIZE)
	detail_example_label.add_theme_color_override("default_color", TEXT)
	detail_box.add_child(detail_example_label)

	footer_label = Label.new()
	footer_label.add_theme_color_override("font_color", MUTED)
	footer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	shell_box.add_child(footer_label)


func _refresh_localized_copy() -> void:
	quick_start_button.text = _t(&"terminology.quick_start")
	entry_button.text = _t(&"terminology.button")
	entry_button.tooltip_text = _t(&"terminology.button.tooltip")
	title_label.text = _t(&"terminology.title")
	subtitle_label.text = _t(&"terminology.subtitle")
	close_button.text = "Back · Esc" if Localization.current_locale() == "en" else "返回 · Esc"
	search_edit.placeholder_text = _t(&"terminology.search.placeholder")
	future_toggle.text = _t(&"terminology.future_topics")
	recommended_toggle.text = _t(&"terminology.recommended")
	# The ○ marks in the list explain themselves; the key stays on hover.
	footer_label.text = ""
	footer_label.tooltip_text = _t(&"terminology.footer")
	detail_example_heading_label.text = _t(&"terminology.example.title")
	var selected_category: StringName = _selected_category()
	category_selector.clear()
	category_selector.add_item(_t(&"terminology.category.all"))
	category_selector.set_item_metadata(0, &"")
	for category: Dictionary in CATEGORIES:
		category_selector.add_item(_t(category["key"]))
		category_selector.set_item_metadata(category_selector.item_count - 1, category["id"])
	for index: int in range(category_selector.item_count):
		if StringName(category_selector.get_item_metadata(index)) == selected_category:
			category_selector.select(index)
			break
	_refresh_terms()


func _refresh_terms(preferred_term_id: StringName = &"") -> void:
	_later_completed_tasks.clear()
	for task: Dictionary in TaskNavigation.journey_tasks():
		if str(task.get("domain", "")) in ["representation", "service", "prediction", "creation"]:
			_later_completed_tasks[str(task.key)] = bool(task.get("completed", false))
	if not preferred_term_id.is_empty() and not is_term_unlocked(preferred_term_id):
		future_toggle.set_pressed_no_signal(true)
	if term_tree == null:
		return
	var previous_term_id: StringName = preferred_term_id
	var previous_item: TreeItem = term_tree.get_selected()
	if previous_term_id.is_empty() and previous_item != null:
		previous_term_id = StringName(previous_item.get_metadata(0))
	var query: String = search_edit.text.strip_edges().to_lower()
	var category_id: StringName = _selected_category()
	term_tree.clear()
	visible_term_ids.clear()
	visible_term_items.clear()
	available_term_ids.clear()
	for term: Dictionary in TERMS:
		if is_term_unlocked(term["id"]):
			available_term_ids.append(term["id"])
	subtitle_label.text = _t(&"terminology.progress", [available_term_ids.size(), TERMS.size()])
	learning_progress.max_value = TERMS.size()
	learning_progress.value = available_term_ids.size()
	var root_item: TreeItem = term_tree.create_item()
	for category: Dictionary in CATEGORIES:
		var current_category_id: StringName = category["id"]
		if not category_id.is_empty() and current_category_id != category_id:
			continue
		var category_item: TreeItem
		for directory: Dictionary in DIRECTORIES:
			if StringName(directory["category"]) != current_category_id:
				continue
			var matching_terms: Array[Dictionary] = []
			for term_id: StringName in directory["terms"]:
				if recommended_toggle.button_pressed and query.is_empty() and not future_toggle.button_pressed and category_id.is_empty() and term_id not in RECOMMENDED.get(context_lesson, []):
					continue
				if term_id not in available_term_ids and not future_toggle.button_pressed and query.is_empty():
					continue
				var term: Dictionary = _term_definition(term_id)
				if term.is_empty() or not _term_matches(term, query):
					continue
				matching_terms.append(term)
			if matching_terms.is_empty():
				continue
			if category_item == null:
				category_item = term_tree.create_item(root_item)
				category_item.set_text(0, _t(category["key"]))
				category_item.set_selectable(0, false)
				category_item.set_custom_color(0, ACCENT)
				category_item.set_collapsed(false)
			var directory_item: TreeItem = term_tree.create_item(category_item)
			directory_item.set_text(0, "%s  (%d)" % [_t(directory["key"]), matching_terms.size()])
			directory_item.set_selectable(0, false)
			directory_item.set_custom_color(0, GOOD)
			directory_item.set_collapsed(query.is_empty() and not recommended_toggle.button_pressed)
			for term: Dictionary in matching_terms:
				var term_id: StringName = term["id"]
				var term_item: TreeItem = term_tree.create_item(directory_item)
				term_item.set_text(0, _t(term["title"]))
				if term_id not in available_term_ids:
					term_item.set_text(0, "○  " + _t(term["title"]))
					term_item.set_custom_color(0, MUTED)
					term_item.set_tooltip_text(0, _t(&"terminology.unlock_at", [_lesson_title(term_id)]))
				term_item.set_metadata(0, term_id)
				visible_term_ids.append(term_id)
				visible_term_items[term_id] = term_item
	if visible_term_ids.is_empty():
		result_count_label.text = _t(&"terminology.result_count", [0, TERMS.size()])
		_show_empty_detail()
		return
	result_count_label.text = _t(&"terminology.result_count", [visible_term_ids.size(), TERMS.size()])
	var selected_term_id: StringName = previous_term_id
	if not visible_term_items.has(selected_term_id):
		selected_term_id = visible_term_ids[0]
	var selected_item: TreeItem = visible_term_items[selected_term_id]
	selected_item.select(0)
	var ancestor: TreeItem = selected_item.get_parent()
	while ancestor != null and ancestor != root_item:
		ancestor.set_collapsed(false)
		ancestor = ancestor.get_parent()
	term_tree.scroll_to_item(selected_item, true)
	_show_term(selected_term_id)


func _term_matches(term: Dictionary, query: String) -> bool:
	if query.is_empty():
		return true
	if not is_term_unlocked(term["id"]):
		return query in (_t(term["title"]) + " " + String(term["id"])).to_lower()
	var directory_name: String = _directory_name_for_term(term["id"])
	var example_key := StringName(term.get("example", &""))
	var example_text: String = "" if example_key.is_empty() else _t(example_key)
	var haystack := "%s\n%s\n%s\n%s\n%s\n%s" % [
		_t(term["title"]),
		_t(term["body"]),
		example_text,
		_category_name(term["category"]),
		directory_name,
		String(term["id"]),
	]
	return query in haystack.to_lower()


func _term_definition(term_id: StringName) -> Dictionary:
	for term: Dictionary in TERMS:
		if StringName(term["id"]) == term_id:
			return term
	return {}


func _directory_name_for_term(term_id: StringName) -> String:
	for directory: Dictionary in DIRECTORIES:
		if term_id in directory["terms"]:
			return _t(directory["key"])
	return ""


func _on_term_selected() -> void:
	var selected_item: TreeItem = term_tree.get_selected()
	if selected_item == null:
		return
	var term_id := StringName(selected_item.get_metadata(0))
	if term_id.is_empty():
		return
	_show_term(term_id)


func _show_term(term_id: StringName) -> void:
	for term: Dictionary in TERMS:
		if StringName(term["id"]) != term_id:
			continue
		var category_name: String = _category_name(term["category"])
		var directory_name: String = _directory_name_for_term(term_id)
		detail_category_label.text = category_name if directory_name.is_empty() or directory_name == category_name else "%s  ·  %s" % [category_name, directory_name]
		detail_title_label.text = _t(term["title"])
		if not is_term_unlocked(term_id):
			detail_body_label.text = _t(&"terminology.locked.body", [_lesson_title(term_id)])
			detail_diagram.set_diagram(&"")
			_refresh_diagram_controls()
			detail_example_heading_label.hide()
			detail_example_label.hide()
			return
		detail_body_label.text = _t(term["body"])
		if experience_notes.has(term_id):
			detail_body_label.text += "\n\n" + String(experience_notes[term_id])
		var example_key := StringName(term.get("example", &""))
		var has_example: bool = not example_key.is_empty()
		detail_example_heading_label.visible = has_example
		detail_example_label.visible = has_example
		detail_example_label.text = _t(example_key) if has_example else ""
		detail_diagram.set_diagram(StringName(term.get("diagram", &"")))
		_refresh_diagram_controls()
		detail_scroll_container.scroll_vertical = 0
		return
	_show_empty_detail()


func _refresh_diagram_controls() -> void:
	if not is_instance_valid(diagram_controls) or not is_instance_valid(diagram_isolation_label):
		return
	diagram_controls.visible = detail_diagram.example_count() > 1 and detail_diagram.visible
	# Keep Tab inside the reading layer without skipping the diagram's practice inputs.
	var last: Control = diagram_controls.get_child(1) if diagram_controls.visible else term_tree
	term_tree.focus_next = NodePath("")
	last.focus_next = last.get_path_to(close_button)
	close_button.focus_previous = close_button.get_path_to(last)
	diagram_isolation_label.visible = (detail_diagram.has_logic_inputs() or detail_diagram.diagram_id == &"sr_latch") and detail_diagram.visible
	diagram_isolation_label.text = _t(&"terminology.practice.isolated")
	diagram_step_label.text = _t(&"terminology.diagram.step",[detail_diagram.example_step+1,detail_diagram.example_count()])
	for index: int in range(2):
		(diagram_controls.get_child(index) as Button).tooltip_text = _t(&"terminology.diagram.previous" if index == 0 else &"terminology.diagram.next")


func is_term_unlocked(term_id: StringName) -> bool:
	if not has_term(term_id):
		return false
	if GameMode.is_test_mode() or experience_notes.has(term_id):
		return true
	if String(context_lesson).get_slice(":", 0) in ["representation", "service", "prediction", "creation"] and term_id in RECOMMENDED.get(context_lesson, []):
		return true
	var lesson: String = _lesson_for_term(term_id)
	var parts: PackedStringArray = lesson.split(":")
	if parts.size() != 2:
		return false
	var level_id := StringName(parts[1])
	match parts[0]:
		"hardware":
			# ALU and RAM both require a MUX without requiring the optional selector.
			if term_id == &"multiplexer" and (prologue_catalog.is_unlocked(&"ram", GlobalSave.game_player_content.completed_levels) or prologue_catalog.is_unlocked(&"alu", GlobalSave.game_player_content.completed_levels)):
				return true
			return prologue_catalog.is_unlocked(level_id, GlobalSave.game_player_content.completed_levels)
		"system":
			return system_catalog.is_unlocked(level_id, SystemChapter.game_completed, SystemChapter.prologue_ready)
		"layout":
			return preload("res://src/layout_chapter/layout_catalog.gd").unlocked(String(level_id),LayoutChapter.completed(),LayoutChapter.chapter_unlocked())
		"overlap":
			return preload("res://src/overlap_chapter/overlap_catalog.gd").unlocked(String(level_id),OverlapChapter.completed(),OverlapChapter.chapter_unlocked(),false)
		"locality":
			return locality_catalog.is_unlocked(level_id, LocalityChapter.game_completed, bool(SystemChapter.game_completed.get(&"bottleneck", false)))
		"representation", "service", "prediction", "creation":
			var domain: String = parts[0]
			if term_id in LESSON_TERMS.get(context_lesson, []) or term_id in RECOMMENDED.get(context_lesson, []):
				return true
			return bool(_later_completed_tasks.get(domain + "/" + String(level_id), false))
	return false


func _lesson_for_term(term_id: StringName) -> String:
	for lesson: StringName in LESSON_TERMS:
		if term_id in LESSON_TERMS[lesson]:
			return String(lesson)
	return ""


func _lesson_title(term_id: StringName) -> String:
	var parts: PackedStringArray = _lesson_for_term(term_id).split(":")
	if parts.size() != 2:
		return ""
	var level_id := StringName(parts[1])
	match parts[0]:
		"layout": return preload("res://src/layout_chapter/layout_catalog.gd").title(String(level_id))
		"overlap": return _t(StringName("overlap."+String(level_id)+".title"))
		"hardware": return _t(prologue_catalog.title_key(level_id))
		"system": return _t(system_catalog.title_key(level_id))
		"locality": return _t(locality_catalog.title_key(level_id))
		"creation": return CreationCatalog.title(CreationCatalog.IDS.find(String(level_id)), Localization.current_locale() == "en")
		"representation", "service", "prediction":
			for row: Dictionary in SecondActTasks.build({}, Localization.current_locale() == "en"):
				if row.key == parts[0] + "/" + String(level_id): return str(row.title)
	return ""


func _show_empty_detail() -> void:
	detail_category_label.text = ""
	detail_title_label.text = _t(&"terminology.empty.title")
	detail_body_label.text = _t(&"terminology.empty.body")
	detail_diagram.set_diagram(&"")
	_refresh_diagram_controls()
	detail_example_heading_label.hide()
	detail_example_label.hide()


func _selected_category() -> StringName:
	if category_selector == null or category_selector.item_count == 0:
		return &""
	return StringName(category_selector.get_item_metadata(category_selector.selected))


func _category_name(category_id: StringName) -> String:
	for category: Dictionary in CATEGORIES:
		if StringName(category["id"]) == category_id:
			return _t(category["key"])
	return _t(&"terminology.category.all")


func _on_locale_changed(_locale: String) -> void:
	_refresh_localized_copy()


func _t(key: StringName, arguments: Array = []) -> String:
	return Localization.text(key, arguments)


func _stylebox(
	color: Color,
	radius: int,
	border_width: int = 0,
	border_color: Color = Color.TRANSPARENT,
	content_margin: float = 10.0
	) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.corner_radius_top_left = radius
	box.corner_radius_top_right = radius
	box.corner_radius_bottom_left = radius
	box.corner_radius_bottom_right = radius
	box.border_width_left = border_width
	box.border_width_top = border_width
	box.border_width_right = border_width
	box.border_width_bottom = border_width
	box.border_color = border_color
	box.content_margin_left = content_margin
	box.content_margin_right = content_margin
	box.content_margin_top = content_margin
	box.content_margin_bottom = content_margin
	return box
