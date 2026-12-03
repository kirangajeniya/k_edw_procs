-- Database: dbmonitor
-- Schema: dbo
-- Procedure: sp_MSins_dboIUMPL2I

create procedure [sp_MSins_dboIUMPL2I]
    @c1 varchar(16),
    @c2 varchar(3),
    @c3 varchar(5),
    @c4 varchar(2),
    @c5 varchar(2),
    @c6 varchar(2),
    @c7 varchar(30),
    @c8 numeric(6,0),
    @c9 numeric(6,0),
    @c10 varchar(4),
    @c11 varchar(2),
    @c12 varchar(4),
    @c13 varchar(70),
    @c14 varchar(4),
    @c15 varchar(8),
    @c16 varchar(4),
    @c17 varchar(30),
    @c18 numeric(5,2),
    @c19 varchar(1),
    @c20 varchar(2),
    @c21 varchar(20),
    @c22 varchar(10),
    @c23 varchar(10),
    @c24 varchar(10),
    @c25 varchar(60),
    @c26 varchar(60),
    @c27 varchar(60),
    @c28 varchar(6),
    @c29 varchar(20),
    @c30 varchar(6),
    @c31 numeric(21,6),
    @c32 numeric(21,6),
    @c33 numeric(21,6),
    @c34 numeric(21,6),
    @c35 numeric(21,6),
    @c36 numeric(21,6),
    @c37 numeric(21,6),
    @c38 numeric(21,6),
    @c39 numeric(21,6),
    @c40 numeric(21,6),
    @c41 numeric(21,6),
    @c42 numeric(21,6),
    @c43 numeric(21,6),
    @c44 numeric(21,6),
    @c45 numeric(21,6),
    @c46 numeric(21,6),
    @c47 numeric(21,6),
    @c48 numeric(11,8),
    @c49 varchar(100),
    @c50 numeric(2,0),
    @c51 numeric(2,0),
    @c52 varchar(4),
    @c53 varchar(30),
    @c54 numeric(11,8),
    @c55 numeric(11,8),
    @c56 varchar(12),
    @c57 varchar(40),
    @c58 varchar(8),
    @c59 numeric(5,2),
    @c60 varchar(8),
    @c61 numeric(21,6),
    @c62 numeric(21,6),
    @c63 numeric(21,6),
    @c64 numeric(21,6),
    @c65 varchar(10),
    @c66 varchar(10),
    @c67 varchar(1),
    @c68 numeric(10,0),
    @c69 numeric(21,6),
    @c70 numeric(21,6),
    @c71 numeric(21,6),
    @c72 numeric(21,6),
    @c73 numeric(21,6),
    @c74 numeric(21,6),
    @c75 numeric(21,6),
    @c76 numeric(14,2),
    @c77 varchar(1),
    @c78 varchar(4),
    @c79 varchar(3),
    @c80 varchar(1),
    @c81 varchar(1),
    @c82 varchar(1),
    @c83 varchar(1),
    @c84 numeric(4,0),
    @c85 varchar(12),
    @c86 varchar(30),
    @c87 varchar(4),
    @c88 varchar(4),
    @c89 varchar(10),
    @c90 varchar(4),
    @c91 numeric(1,0),
    @c92 numeric(1,0),
    @c93 varchar(1),
    @c94 numeric(17,2),
    @c95 numeric(7,4),
    @c96 varchar(1),
    @c97 varchar(1),
    @c98 varchar(1),
    @c99 varchar(1),
    @c100 varchar(1),
    @c101 varchar(1),
    @c102 varchar(1),
    @c103 varchar(1),
    @c104 varchar(1),
    @c105 numeric(1,0),
    @c106 varchar(4),
    @c107 numeric(12,6),
    @c108 varchar(4),
    @c109 numeric(12,6),
    @c110 numeric(21,6),
    @c111 numeric(21,6),
    @c112 numeric(21,6),
    @c113 numeric(21,6),
    @c114 numeric(21,6),
    @c115 numeric(21,6),
    @c116 numeric(21,6),
    @c117 numeric(21,6),
    @c118 numeric(21,6),
    @c119 numeric(21,6),
    @c120 numeric(21,6),
    @c121 numeric(21,6),
    @c122 numeric(21,6),
    @c123 numeric(21,6),
    @c124 numeric(21,6),
    @c125 numeric(21,6),
    @c126 numeric(21,6),
    @c127 numeric(21,6),
    @c128 numeric(21,6),
    @c129 numeric(21,6),
    @c130 numeric(21,6),
    @c131 numeric(21,6),
    @c132 numeric(21,6),
    @c133 numeric(21,6),
    @c134 numeric(21,6),
    @c135 numeric(21,6),
    @c136 varchar(30),
    @c137 varchar(6)
as
begin  
 insert into [FGEN_SG].[IUMPL2I] (
  [IUWP2_POL_NO],
  [IUWP2_POL_ENDT_NO],
  [IUWP2_ITEM_NO],
  [IUWP2_SECT_NO],
  [IUWP2_ITEM_ST],
  [IUWP2_ENDT_CD],
  [IUWP2_ENDT_DC],
  [IUWP2_ITEM_EFF_DT],
  [IUWP2_ITEM_TO_DT],
  [IUWP2_SECT_CL],
  [IUWP2_TERM],
  [IUWP2_INT_CD],
  [IUWP2_INT_DC],
  [IUWP2_BAS_RT],
  [IUWP2_POST_CD],
  [IUWP2_RSK_CAT],
  [IUWP2_RSK_BLK_CD],
  [IUWP2_EML],
  [IUWP2_CL_SCR_CD],
  [IUWP2_DEDUCT_TP],
  [IUWP2_DEDUCT],
  [IUWP2_PROMPT1],
  [IUWP2_PROMPT2],
  [IUWP2_PROMPT3],
  [IUWP2_DESC1],
  [IUWP2_DESC2],
  [IUWP2_DESC3],
  [IUWP2_MAP_REF_NO],
  [IUWP2_DECLARATION_NO],
  [IUWP2_DECL_FOR],
  [IUWP2_INCR_SI],
  [IUWP2_INCR_ADMIN_EXP],
  [IUWP2_INCR_ACT_PREM],
  [IUWP2_INCR_LIMIT],
  [IUWP2_INCR_UW_GPREM],
  [IUWP2_INCR_UW_NPREM],
  [IUWP2_INCR_AC_GPREM],
  [IUWP2_INCR_AC_NPREM],
  [IUWP2_OWN_INCR_SI],
  [IUWP2_OWN_INCR_ADMIN_EXP],
  [IUWP2_OWN_INCR_ACT_PREM],
  [IUWP2_OWN_INCR_LIMIT],
  [IUWP2_OWN_INCR_UW_GPREM],
  [IUWP2_OWN_INCR_UW_NPREM],
  [IUWP2_OWN_INCR_AC_GPREM],
  [IUWP2_OWN_INCR_AC_NPREM],
  [IUWP2_RI_RETN],
  [IUWP2_RETN_PER],
  [IUWP2_WAR],
  [IUWP2_LAST_COVG_SEQ],
  [IUWP2_MAX_SECT_NO],
  [IUWP2_COVER_CD],
  [IUWP2_COVER_CD_DC],
  [IUWP2_SH_TERM_LOADX],
  [IUWP2_SH_TERM_CANX],
  [IUWP2_OTH_INT_PTY_CD],
  [IUWP2_OTH_INT_PTY],
  [IUWP2_CATAST_CD],
  [IUWP2_EMLX],
  [IUWP2_STAT_CD],
  [IUWP2_NEW_PREM],
  [IUWP2_OWN_NEW_PREM],
  [IUWP2_CUM_SI],
  [IUWP2_OWN_CUM_SI],
  [ZS_TDAV1],
  [ZS_TDAV2],
  [IUWP2_SERV_ID],
  [IUWP2_ITEM_SYN_KEY],
  [IUWP2_UPR_AMT_OC],
  [IUWP2_UPR_AMT_BASE],
  [IUWP2_EPR_AMT_OC],
  [IUWP2_EPR_AMT_BASE],
  [IUWP2_DED_UPR_AMT_OC],
  [IUWP2_DED_UPR_AMT_BASE],
  [IUWP2_DED_EPR_AMT_OC],
  [IUWP2_DED_EPR_AMT_BASE],
  [IUWP2_UNLIMIT_SI],
  [IUWP2_DED_CODE],
  [IUWP2_PLAN_NO],
  [IUWP2_OWN_CHG_FLG],
  [IUWP2_CAR_CHG_FLG],
  [IUWP2_NCD_TRANSF],
  [IUWP2_PRORATA_BASIS],
  [IUWP2_LAST_LOAD_REC],
  [IUWP2_INS_CD],
  [IUWP2_INS_NM],
  [IUWP2_ENDT_REAS],
  [IUWP2_TERR_CD],
  [IUWP2_ZIP_CD],
  [IUWP2_CON_CD],
  [IUWP2_UNIT],
  [IUWP2_LOP],
  [IUWP2_SI_TP],
  [IUWP2_AGREE_VAL],
  [IUWP2_SELF_INS_PER],
  [IUWP2_AD_REFUND_FLG],
  [IUWP2_FLAG1],
  [IUWP2_FLAG2],
  [IUWP2_FLAG3],
  [IUWP2_FLAG4],
  [IUWP2_FLAG5],
  [IUWP2_FLAG6],
  [IUWP2_FLAG7],
  [IUWP2_FLAG8],
  [CLASS_CODE],
  [IUWP2_PREM_CURR],
  [IUWP2_PREM_CURR_RATE],
  [IUWP2_SI_CURR],
  [IUWP2_SI_CURR_RATE],
  [IUWP2_INCR_SI_BASE],
  [IUWP2_OWN_INCR_SI_BASE],
  [IUWP2_CUM_SI_BASE],
  [IUWP2_OWN_CUM_SI_BASE],
  [IUWP2_INCR_ACT_PREM_BASE],
  [IUWP2_INCR_UW_GPREM_BASE],
  [IUWP2_INCR_UW_NPREM_BASE],
  [IUWP2_INCR_AC_GPREM_BASE],
  [IUWP2_INCR_AC_NPREM_BASE],
  [IUWP2_OWN_INCR_ACT_PREM_BASE],
  [IUWP2_OWN_INCR_UW_GPREM_BASE],
  [IUWP2_OWN_INCR_UW_NPREM_BASE],
  [IUWP2_OWN_INCR_AC_GPREM_BASE],
  [IUWP2_OWN_INCR_AC_NPREM_BASE],
  [IUWP2_NEW_PREM_BASE],
  [IUWP2_OWN_NEW_PREM_BASE],
  [IUWP2_INCR_ADMIN_EXP_BASE],
  [IUWP2_INCR_LIMIT_BASE],
  [IUWP2_OWN_INCR_ADMIN_EXP_BASE],
  [IUWP2_OWN_INCR_LIMIT_BASE],
  [IUWP2_RI_RETN_BASE],
  [IUWP2_UPR_AMT_OC_BASE],
  [IUWP2_EPR_AMT_OC_BASE],
  [IUWP2_DED_UPR_AMT_OC_BASE],
  [IUWP2_DED_EPR_AMT_OC_BASE],
  [IUWP2_AGREE_VAL_BASE],
  [PLANINSMAP_ID],
  [IUWP2_ITEM_EFF_TM]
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
  @c137 ) 
end  
