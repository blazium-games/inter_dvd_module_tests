extends AutoworkTest

func test_groups_0_to_6_encode_eight_bytes() -> void:
	for g in range(7):
		var bytes := InterDVDInstruction.encode(g, InterDVDInstruction.SET_ASSIGN, InterDVDInstruction.CMP_EQ, 1, false, 4, false, false, InterDVDInstruction.LINK_NONE, InterDVDInstruction.DOMAIN_FPC, InterDVDInstruction.DOMAIN_FPC, 0)
		assert_eq(bytes.size(), 8)
		assert_eq(bytes[0] >> 5, g)
		assert_eq((bytes[1] >> 5) & 0x07, InterDVDInstruction.CMP_EQ)
	var nop := InterDVDInstruction.encode_nop()
	assert_eq(nop.size(), 8)
	assert_eq(nop[0], 0)

func test_set_ops_and_conditionals() -> void:
	var set_op := InterDVDInstruction.encode_set(InterDVDInstruction.SET_ADD, 3, 10, false, false)
	assert_eq(set_op.size(), 8)
	assert_eq(set_op[0] & 0x1F, InterDVDInstruction.SET_ADD)
	assert_eq(set_op[3], 3)
	assert_eq(set_op[5], 10)

	var cmp := InterDVDInstruction.encode(InterDVDInstruction.GROUP_CMP_SET_LINK, InterDVDInstruction.SET_ASSIGN, InterDVDInstruction.CMP_GT, 0, false, InterDVDInstruction.SPRM_HL_BTNN, true, true, InterDVDInstruction.LINK_PGCN, InterDVDInstruction.DOMAIN_VMG, InterDVDInstruction.DOMAIN_VMG, 2)
	assert_eq(cmp.size(), 8)
	assert_eq((cmp[1] >> 5) & 0x07, InterDVDInstruction.CMP_GT)
	assert_true((cmp[1] & 0x08) != 0)
	assert_true((cmp[1] & 0x04) != 0)

func test_link_jump_call_rsm_and_illegal_transfers() -> void:
	assert_eq(InterDVDInstruction.encode_link(InterDVDInstruction.LINK_PGCN, InterDVDInstruction.DOMAIN_VMG, InterDVDInstruction.DOMAIN_VMG, 1).size(), 8)
	assert_eq(InterDVDInstruction.encode_link(InterDVDInstruction.JUMP_TT, InterDVDInstruction.DOMAIN_FPC, InterDVDInstruction.DOMAIN_VTST, 1).size(), 8)
	assert_eq(InterDVDInstruction.encode_link(InterDVDInstruction.CALL_SS, InterDVDInstruction.DOMAIN_VTST, InterDVDInstruction.DOMAIN_VMG, 1).size(), 8)
	assert_eq(InterDVDInstruction.encode_rsm(InterDVDInstruction.DOMAIN_VMG).size(), 8)

	assert_eq(InterDVDInstruction.encode_link(InterDVDInstruction.LINK_PGCN, InterDVDInstruction.DOMAIN_VMG, InterDVDInstruction.DOMAIN_VTST, 1).size(), 0)
	assert_eq(InterDVDInstruction.encode_link(InterDVDInstruction.JUMP_VTS_TT, InterDVDInstruction.DOMAIN_VTST, InterDVDInstruction.DOMAIN_VTST, 2).size(), 8)
	assert_eq(InterDVDInstruction.encode_link(InterDVDInstruction.JUMP_TT, InterDVDInstruction.DOMAIN_VTST, InterDVDInstruction.DOMAIN_VTST, 2).size(), 0)
	assert_eq(InterDVDInstruction.encode_link(InterDVDInstruction.CALL_SS, InterDVDInstruction.DOMAIN_VMG, InterDVDInstruction.DOMAIN_VTSM, 1).size(), 0)
	assert_eq(InterDVDInstruction.encode_rsm(InterDVDInstruction.DOMAIN_VTST).size(), 0)
