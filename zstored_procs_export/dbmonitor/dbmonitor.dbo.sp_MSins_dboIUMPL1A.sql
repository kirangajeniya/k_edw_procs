-- Database: dbmonitor
-- Schema: dbo
-- Procedure: sp_MSins_dboIUMPL1A

create procedure [sp_MSins_dboIUMPL1A]
    @c1 varchar(16),
    @c2 varchar(3),
    @c3 varchar(1),
    @c4 varchar(2),
    @c5 varchar(4),
    @c6 varchar(12),
    @c7 varchar(12),
    @c8 varchar(90),
    @c9 varchar(20),
    @c10 varchar(90),
    @c11 varchar(90),
    @c12 varchar(90),
    @c13 varchar(1),
    @c14 varchar(2),
    @c15 varchar(20),
    @c16 varchar(2),
    @c17 varchar(8),
    @c18 numeric(6,0),
    @c19 numeric(6,0),
    @c20 numeric(6,0),
    @c21 numeric(6,0),
    @c22 varchar(4),
    @c23 numeric(12,6),
    @c24 numeric(12,6),
    @c25 varchar(2),
    @c26 varchar(2),
    @c27 varchar(4),
    @c28 numeric(12,6),
    @c29 numeric(12,6),
    @c30 varchar(2),
    @c31 varchar(2),
    @c32 varchar(2),
    @c33 varchar(1),
    @c34 varchar(2),
    @c35 varchar(4),
    @c36 varchar(20),
    @c37 varchar(20),
    @c38 varchar(1),
    @c39 varchar(1),
    @c40 numeric(10,7),
    @c41 varchar(1),
    @c42 varchar(1),
    @c43 numeric(2,0),
    @c44 varchar(1),
    @c45 numeric(2,0),
    @c46 numeric(1,0),
    @c47 varchar(1),
    @c48 varchar(1),
    @c49 varchar(1),
    @c50 varchar(4),
    @c51 numeric(6,0),
    @c52 varchar(1),
    @c53 varchar(1),
    @c54 varchar(1),
    @c55 varchar(1),
    @c56 varchar(3),
    @c57 varchar(1),
    @c58 varchar(1),
    @c59 varchar(4),
    @c60 varchar(1),
    @c61 varchar(1),
    @c62 varchar(4),
    @c63 varchar(40),
    @c64 varchar(40),
    @c65 varchar(40),
    @c66 varchar(40),
    @c67 varchar(40),
    @c68 varchar(4),
    @c69 varchar(4),
    @c70 varchar(4),
    @c71 varchar(90),
    @c72 varchar(90),
    @c73 varchar(90),
    @c74 varchar(90),
    @c75 varchar(90),
    @c76 varchar(12),
    @c77 varchar(12),
    @c78 varchar(12),
    @c79 varchar(12),
    @c80 varchar(12),
    @c81 varchar(1),
    @c82 varchar(8),
    @c83 varchar(30),
    @c84 varchar(8),
    @c85 varchar(8),
    @c86 numeric(6,0),
    @c87 numeric(6,0),
    @c88 varchar(1),
    @c89 varchar(12),
    @c90 varchar(50),
    @c91 varchar(30),
    @c92 varchar(4),
    @c93 varchar(30),
    @c94 varchar(1),
    @c95 varchar(1),
    @c96 numeric(21,6),
    @c97 numeric(11,8),
    @c98 varchar(1),
    @c99 varchar(20),
    @c100 varchar(30),
    @c101 varchar(1),
    @c102 varchar(1),
    @c103 varchar(1),
    @c104 varchar(6),
    @c105 varchar(16),
    @c106 varchar(20),
    @c107 varchar(10),
    @c108 numeric(6,0),
    @c109 varchar(4),
    @c110 numeric(21,6),
    @c111 numeric(10,7),
    @c112 varchar(12),
    @c113 varchar(2),
    @c114 numeric(21,6),
    @c115 varchar(20),
    @c116 varchar(20),
    @c117 numeric(12,0),
    @c118 numeric(2,0),
    @c119 varchar(1),
    @c120 varchar(1),
    @c121 varchar(2),
    @c122 varchar(1),
    @c123 varchar(1),
    @c124 numeric(10,7),
    @c125 varchar(1),
    @c126 varchar(4),
    @c127 varchar(12),
    @c128 numeric(10,7),
    @c129 varchar(4),
    @c130 varchar(2),
    @c131 varchar(8),
    @c132 varchar(2),
    @c133 varchar(2),
    @c134 numeric(21,6),
    @c135 numeric(21,6),
    @c136 varchar(1),
    @c137 varchar(12),
    @c138 varchar(12),
    @c139 varchar(30),
    @c140 varchar(4),
    @c141 varchar(12),
    @c142 numeric(6,0),
    @c143 numeric(6,0),
    @c144 numeric(6,0),
    @c145 numeric(6,0),
    @c146 numeric(6,0),
    @c147 numeric(6,0),
    @c148 numeric(6,0),
    @c149 numeric(6,0),
    @c150 numeric(6,0),
    @c151 numeric(6,0),
    @c152 numeric(6,0),
    @c153 numeric(6,0),
    @c154 numeric(11,7),
    @c155 numeric(11,7),
    @c156 numeric(11,7),
    @c157 numeric(11,7),
    @c158 numeric(11,7),
    @c159 numeric(11,7),
    @c160 numeric(11,7),
    @c161 numeric(11,7),
    @c162 numeric(11,7),
    @c163 numeric(11,7),
    @c164 numeric(11,7),
    @c165 numeric(11,7),
    @c166 varchar(4),
    @c167 varchar(3),
    @c168 varchar(4),
    @c169 varchar(1),
    @c170 varchar(15),
    @c171 numeric(5,0),
    @c172 numeric(21,6),
    @c173 numeric(21,6),
    @c174 numeric(21,6),
    @c175 numeric(21,6),
    @c176 numeric(21,6),
    @c177 numeric(21,6),
    @c178 varchar(10),
    @c179 varchar(10),
    @c180 varchar(1),
    @c181 varchar(1),
    @c182 numeric(10,0),
    @c183 varchar(1),
    @c184 numeric(6,0),
    @c185 varchar(6),
    @c186 varchar(6),
    @c187 varchar(6),
    @c188 varchar(1),
    @c189 numeric(2,0),
    @c190 varchar(30),
    @c191 numeric(6,0),
    @c192 varchar(6),
    @c193 varchar(1),
    @c194 varchar(6),
    @c195 varchar(1),
    @c196 varchar(20),
    @c197 varchar(1),
    @c198 numeric(10,0),
    @c199 varchar(4),
    @c200 varchar(4),
    @c201 numeric(6,0),
    @c202 numeric(6,0),
    @c203 numeric(2,0),
    @c204 varchar(4),
    @c205 varchar(4),
    @c206 varchar(4),
    @c207 varchar(6),
    @c208 varchar(4),
    @c209 varchar(1),
    @c210 varchar(1),
    @c211 varchar(1),
    @c212 varchar(3),
    @c213 varchar(1),
    @c214 numeric(21,6),
    @c215 numeric(21,6),
    @c216 numeric(21,6),
    @c217 numeric(21,6),
    @c218 numeric(21,6),
    @c219 numeric(21,6),
    @c220 numeric(21,6),
    @c221 numeric(21,6),
    @c222 numeric(21,6),
    @c223 numeric(21,6),
    @c224 numeric(21,6),
    @c225 varchar(10),
    @c226 varchar(3),
    @c227 varchar(3),
    @c228 varchar(1),
    @c229 varchar(1),
    @c230 numeric(5,0),
    @c231 numeric(1,0),
    @c232 numeric(4,0),
    @c233 varchar(12),
    @c234 varchar(255),
    @c235 varchar(1),
    @c236 varchar(500),
    @c237 varchar(500),
    @c238 varchar(500),
    @c239 varchar(500),
    @c240 varchar(500),
    @c241 char(1),
    @c242 char(1),
    @c243 char(1),
    @c244 numeric(5,0),
    @c245 varchar(1),
    @c246 datetime2(0),
    @c247 datetime2(0),
    @c248 varchar(15)
as
begin  
 insert into [FGEN_SG].[IUMPL1A] (
  [IUWP1_POL_NO],
  [IUWP1_POL_ENDT_NO],
  [IUWP1_CAT_CD],
  [IUWP1_BR_CD],
  [IUWP1_PRD_CD],
  [IUWP1_ACC_CD],
  [IUWP1_CLI_CD],
  [IUWP1_NM],
  [IUWP1_TTL],
  [IUWP1_CLI_ADDR_1],
  [IUWP1_CLI_ADDR_2],
  [IUWP1_CLI_ADDR_3],
  [IUWP1_NEW_RN_IND],
  [IUWP1_RN_CD],
  [IUWP1_OLD_POL_NO],
  [IUWP1_TERM],
  [IUWP1_ST_TAB_CD],
  [IUWP1_ICP_DT],
  [IUWP1_EXP_DT],
  [IUWP1_ISS_DT],
  [IUWP1_ACC_DT],
  [IUWP1_SI_CUR],
  [IUWP1_SI_CUR_RT_HM],
  [IUWP1_SI_CUR_RT_ALT],
  [IUWP1_SI_FAC_HM],
  [IUWP1_SI_FAC_ALT],
  [IUWP1_PRM_CUR],
  [IUWP1_PRM_CUR_RT_HM],
  [IUWP1_PRM_CUR_RT_ALT],
  [IUWP1_PRM_FAC_HM],
  [IUWP1_PRM_FAC_ALT],
  [IUWP1_ENDT_CD],
  [IUWP1_POL_NO_GEN_ID],
  [IUWP1_POL_SER],
  [IUWP1_RSK_CAT],
  [IUWP1_ENQ_KEY_1],
  [IUWP1_ENQ_KEY_2],
  [IUWP1_COINS_TP],
  [IUWP1_COINS_DET],
  [IUWP1_COINS_SHARE],
  [IUWP1_DR_NOTE_ISS],
  [IUWP1_DR_NOTE_BAS],
  [IUWP1_NO_INST],
  [IUWP1_INST_OPT],
  [IUWP1_ENDT_EX_FOLLOW],
  [IUWP1_ENDT_IN_FOLLOW],
  [IUWP1_PRT_OPT],
  [IUWP1_RI_IND],
  [IUWP1_DT_OVR],
  [IUWP1_PRD_CL_GP],
  [IUWP1_EFF_DT],
  [IUWP1_FILLER_1],
  [IUWP1_FILLER_2],
  [IUWP1_FILLER_3],
  [IUWP1_FILLER_4],
  [IUWP1_FILLER_5],
  [IUWP1_FILLER_6],
  [IUWP1_FILLER_7],
  [IUWP1_FILLER_8],
  [IUWP1_FILLER_9],
  [IUWP1_FILLER_10],
  [IUWP1_FILLER_11],
  [IUWP1_ADDL_CLI_NM_1],
  [IUWP1_ADDL_CLI_NM_2],
  [IUWP1_CLI_ADDR_4],
  [IUWP1_CLI_ADDR_5],
  [IUWP1_CLI_ADDR_6],
  [IUWP1_TERR],
  [IUWP1_DOM],
  [IUWP1_BUS_TP],
  [IUWP1_OTH_INT_PTY_1],
  [IUWP1_OTH_INT_PTY_2],
  [IUWP1_OTH_INT_PTY_3],
  [IUWP1_OTH_INT_PTY_4],
  [IUWP1_OTH_INT_PTY_5],
  [IUWP1_OTH_INT_PTY_CD1],
  [IUWP1_OTH_INT_PTY_CD2],
  [IUWP1_OTH_INT_PTY_CD3],
  [IUWP1_OTH_INT_PTY_CD4],
  [IUWP1_OTH_INT_PTY_CD5],
  [IUWP1_EXTN_IND],
  [IUWP1_WK_TRM_ID],
  [IUWP1_ENT_ID],
  [IUWP1_ENT_TRM_ID],
  [IUWP1_ENT_FNC_ID],
  [IUWP1_ENT_DT],
  [IUWP1_ENT_TM],
  [IUWP1_ENT_MOD],
  [IUWP1_ORACC_CD],
  [IUWP1_ACC_REF_NO],
  [IUWP1_CLI_REF_NO],
  [IUWP1_INSTL_MODE],
  [IUWP1_POL_ENDT_TXT],
  [IUWP1_RI_MTHD],
  [IUWP1_RI_LVL],
  [IUWP1_RI_RETN],
  [IUWP1_RI_RETN_PER],
  [IUWP1_POL_CREF_TYPE],
  [IUWP1_POL_CREF_NO],
  [IUWP1_POL_WARR],
  [IUWP1_POL_TYPE],
  [IUWP1_RI_EVAL],
  [IUWP1_FAC_RQD],
  [IUWP1_EVAL_DT],
  [IUWP1_EVAL_BY],
  [IUWP1_LINK_FLD],
  [IUWP1_COV_NOTE_NO],
  [IUWP1_COV_NOTE_DT],
  [IUWP1_UWYR],
  [IUWP1_INCR_SI],
  [IUWP1_CES_X],
  [IUWP1_RI_NM_CD],
  [IUWP1_RI_TP],
  [IUWP1_ORG_SI_AMT],
  [IUWP1_DR_TXT],
  [IUWP1_DR_PR_NO],
  [IUWP1_TRANS_ID],
  [IUWP1_LAST_COVG_SEQ],
  [IUWP1_PRD_GP_CHG],
  [IUWP1_BR_GP_CHG],
  [IUWP1_POL_ST],
  [IUWP1_COINS_PREM100X],
  [IUWP1_COINS_CLAIM100X],
  [IUWP1_COINS_FEEX],
  [IUWP1_COINS_GN_IND],
  [IUWP1_COINS_CUR],
  [IUWP1_COINS_LEADER],
  [IUWP1_COINS_LEADER_SHAREX],
  [IUWP1_OLD_PRD_CD],
  [IUWP1_OLD_BR_CD],
  [IUWP1_CAMP_CD],
  [IUWP1_POL_YR],
  [IUWP1_POL_LAST_ALT_NO],
  [IUWP1_CUM_ORG_SI_AMT],
  [IUWP1_CUM_SI],
  [IUWP1_PRODUCER_TYPE],
  [IUWP1_PRODUCER_CD],
  [IUWP1_UW_CD],
  [IUWP1_DR_PART],
  [IUWP1_METH_PAY],
  [IUWP1_COLLECT_AGENT],
  [IUWP1_INST_DT_ARRAY1],
  [IUWP1_INST_DT_ARRAY2],
  [IUWP1_INST_DT_ARRAY3],
  [IUWP1_INST_DT_ARRAY4],
  [IUWP1_INST_DT_ARRAY5],
  [IUWP1_INST_DT_ARRAY6],
  [IUWP1_INST_DT_ARRAY7],
  [IUWP1_INST_DT_ARRAY8],
  [IUWP1_INST_DT_ARRAY9],
  [IUWP1_INST_DT_ARRAY10],
  [IUWP1_INST_DT_ARRAY11],
  [IUWP1_INST_DT_ARRAY12],
  [IUWP1_INST_PER_ARRAY1],
  [IUWP1_INST_PER_ARRAY2],
  [IUWP1_INST_PER_ARRAY3],
  [IUWP1_INST_PER_ARRAY4],
  [IUWP1_INST_PER_ARRAY5],
  [IUWP1_INST_PER_ARRAY6],
  [IUWP1_INST_PER_ARRAY7],
  [IUWP1_INST_PER_ARRAY8],
  [IUWP1_INST_PER_ARRAY9],
  [IUWP1_INST_PER_ARRAY10],
  [IUWP1_INST_PER_ARRAY11],
  [IUWP1_INST_PER_ARRAY12],
  [IUWP1_REASON_CD],
  [IUWP1_PLAN_NO],
  [IUWP1_DECLN_NO],
  [IUWP1_COMBINE_DEBIT_FLG],
  [IUWP1_COMBINE_DEBIT_NO],
  [IUWP1_NO_CLM],
  [IUWP1_CLM_INCURRED],
  [IUWP1_CLM_OS],
  [IUWP1_CLM_PAID],
  [IUWP1_OWN_CLM_INCURRED],
  [IUWP1_OWN_CLM_OS],
  [IUWP1_OWN_CLM_PAID],
  [ZS_TDAV1],
  [ZS_TDAV2],
  [IUWP1_GP_TP],
  [IUWP1_SERV_ID],
  [IUWP1_SYN_KEY],
  [IUWP1_COBROKER],
  [IUWP1_PROPOSAL_DT],
  [IUWP1_PROPOSAL_TM],
  [IUWP1_ICP_TM],
  [IUWP1_EXP_TM],
  [IUWP1_BILL_FLG],
  [IUWP1_NO_COPIES],
  [IUWP1_ENTRY_OPR],
  [IUWP1_ENTRY_DT],
  [IUWP1_ENTRY_TM],
  [IUWP1_ENTRY_SERV],
  [IUWP1_POST_TM],
  [IUWP1_POST_SERV],
  [IUWP1_COLLECT_AGT_REF],
  [IUWP1_MANDT_SERV],
  [IUWP1_MANDT_SYN],
  [IUWP1_1ST_PAY_MTH],
  [IUWP1_2ND_PAY_MTH],
  [IUWP1_1ST_DUE_DT],
  [IUWP1_2ND_DUE_DT],
  [IUWP1_DR_COUNT],
  [IUWP1_ENDT_REAS],
  [IUWP1_AGT_MVMT_NO],
  [IUWP1_CLI_MVMT_NO],
  [IUWP1_COLL_STOP],
  [IUWP1_DELIVERY_MODE],
  [IUWP1_SURNAME_FR],
  [IUWP1_ONLINE_RI],
  [IUWP1_ROLLOVER],
  [IUWP1_DECL_DOC_STATUS],
  [IUWP1_IDV_FLG],
  [IUWP1_CUM_ORG_SI_AMT_BASE],
  [IUWP1_CUM_SI_BASE],
  [IUWP1_CLM_INCURRED_BASE],
  [IUWP1_CLM_OS_BASE],
  [IUWP1_CLM_PAID_BASE],
  [IUWP1_OWN_CLM_INCURRED_BASE],
  [IUWP1_OWN_CLM_OS_BASE],
  [IUWP1_OWN_CLM_PAID_BASE],
  [IUWP1_RI_RETN_BASE],
  [IUWP1_INCR_SI_BASE],
  [IUWP1_ORG_SI_AMT_BASE],
  [IUWP1_QUOT_NO],
  [IUWP1_QUOT_ENDT_NO],
  [IUWP1_QUOT_OPT_NO],
  [IUWP1_ITEM_SECT_DEF_FLAG],
  [IUWP1_MTN_FLG],
  [IUWP1_MTN_DAYS],
  [GROUP_TYPE],
  [IUWP1_ACTIVE_ITEMS],
  [IUWP1_STL_TYPE],
  [IUWP1_SB_OPT],
  [IUWP1_PREM_BOOKING_ON],
  [IUWP1_DED_TXT1],
  [IUWP1_DED_TXT2],
  [IUWP1_DED_TXT3],
  [IUWP1_DED_TXT4],
  [IUWP1_DED_TXT5],
  [IUWP1_PRTY_EXIST],
  [IUWP1_CREATE_PRTY],
  [IUWP1_CP_MLADR_IM],
  [IUWFGH_TOTAL_INS_MEMB],
  [IUWP1_TRAVEL_FLAG],
  [IUWP1_MTN_FRM_DT],
  [IUWP1_MTN_TO_DT],
  [IUWP1_SUB_PRD_CD]
 ) values (
  @c1,
  @c2,
  @c3,
  @c4,
  @c5,
  @c6,
  @c7,
  @c8,
  @c9,
  @c10,
  @c11,
  @c12,
  @c13,
  @c14,
  @c15,
  @c16,
  @c17,
  @c18,
  @c19,
  @c20,
  @c21,
  @c22,
  @c23,
  @c24,
  @c25,
  @c26,
  @c27,
  @c28,
  @c29,
  @c30,
  @c31,
  @c32,
  @c33,
  @c34,
  @c35,
  @c36,
  @c37,
  @c38,
  @c39,
  @c40,
  @c41,
  @c42,
  @c43,
  @c44,
  @c45,
  @c46,
  @c47,
  @c48,
  @c49,
  @c50,
  @c51,
  @c52,
  @c53,
  @c54,
  @c55,
  @c56,
  @c57,
  @c58,
  @c59,
  @c60,
  @c61,
  @c62,
  @c63,
  @c64,
  @c65,
  @c66,
  @c67,
  @c68,
  @c69,
  @c70,
  @c71,
  @c72,
  @c73,
  @c74,
  @c75,
  @c76,
  @c77,
  @c78,
  @c79,
  @c80,
  @c81,
  @c82,
  @c83,
  @c84,
  @c85,
  @c86,
  @c87,
  @c88,
  @c89,
  @c90,
  @c91,
  @c92,
  @c93,
  @c94,
  @c95,
  @c96,
  @c97,
  @c98,
  @c99,
  @c100,
  @c101,
  @c102,
  @c103,
  @c104,
  @c105,
  @c106,
  @c107,
  @c108,
  @c109,
  @c110,
  @c111,
  @c112,
  @c113,
  @c114,
  @c115,
  @c116,
  @c117,
  @c118,
  @c119,
  @c120,
  @c121,
  @c122,
  @c123,
  @c124,
  @c125,
  @c126,
  @c127,
  @c128,
  @c129,
  @c130,
  @c131,
  @c132,
  @c133,
  @c134,
  @c135,
  @c136,
  @c137,
  @c138,
  @c139,
  @c140,
  @c141,
  @c142,
  @c143,
  @c144,
  @c145,
  @c146,
  @c147,
  @c148,
  @c149,
  @c150,
  @c151,
  @c152,
  @c153,
  @c154,
  @c155,
  @c156,
  @c157,
  @c158,
  @c159,
  @c160,
  @c161,
  @c162,
  @c163,
  @c164,
  @c165,
  @c166,
  @c167,
  @c168,
  @c169,
  @c170,
  @c171,
  @c172,
  @c173,
  @c174,
  @c175,
  @c176,
  @c177,
  @c178,
  @c179,
  @c180,
  @c181,
  @c182,
  @c183,
  @c184,
  @c185,
  @c186,
  @c187,
  @c188,
  @c189,
  @c190,
  @c191,
  @c192,
  @c193,
  @c194,
  @c195,
  @c196,
  @c197,
  @c198,
  @c199,
  @c200,
  @c201,
  @c202,
  @c203,
  @c204,
  @c205,
  @c206,
  @c207,
  @c208,
  @c209,
  @c210,
  @c211,
  @c212,
  @c213,
  @c214,
  @c215,
  @c216,
  @c217,
  @c218,
  @c219,
  @c220,
  @c221,
  @c222,
  @c223,
  @c224,
  @c225,
  @c226,
  @c227,
  @c228,
  @c229,
  @c230,
  @c231,
  @c232,
  @c233,
  @c234,
  @c235,
  @c236,
  @c237,
  @c238,
  @c239,
  @c240,
  @c241,
  @c242,
  @c243,
  @c244,
  @c245,
  @c246,
  @c247,
  @c248 ) 
end  
